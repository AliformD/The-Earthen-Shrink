-- The Earthen Shrink: fight log (v0.43.0, Angel 2026-12-08)
--
-- Angel: "I don't want to build a DPS tracker within the Earthen Shrink.
-- But if it had a way to compare actual damage on a mob versus simulation,
-- that would be interesting. Or even if I could just export and then you
-- do the comparison."
--
-- So this is NOT a damage meter: no window, no bars. It's OFF until you
-- type /es log on. Then, each time a fight ends, it:
--   1. reads the game's own damage meter (Forever lets addons read it once
--      combat is over; during combat the numbers are hidden),
--   2. works out what the addon's real-fight sim expected for a fight of
--      that length (50 quick fights),
--   3. saves both into the addon's saved file, and says one line in chat.
-- After 10 or 20 kills, the saved file (WTF\Account\...\SavedVariables\
-- TheEarthenShrink.lua) has everything needed to see which part of the
-- math is off.
--
-- Forever gives addons no combat log, so the meter is the only source.
-- C_DamageMeter (Blizzard's API, as ForeverMeter uses it in Forever):
--   GetAvailableCombatSessions() -> { { sessionID, name, durationSeconds } }
--   GetCombatSessionFromID(id, type) / FromType(sessionType, type)
--     -> { totalAmount, durationSeconds, combatSources = { { sourceGUID,
--          name, totalAmount, isLocalPlayer } } }
--   GetCombatSessionSourceFromID(id, type, guid) / FromType(...)
--     -> { combatSpells = { { spellID, totalAmount, overkillAmount,
--          combatSpellDetails = { unitName, isPet } } } }
-- Everything is wrapped in "try", so if Forever names something
-- differently nothing breaks: the log just says what it couldn't read.
--
-- C# picture: a small class that listens to two events (combat starts,
-- combat ends) and appends one record to a List<Fight> that's saved to disk.

local _, ns = ...
local L = {}
ns.FightLog = L

L.MAX = 100           -- fights kept (oldest go first)
L.TRIES = 5           -- times to ask the meter after combat (numbers can stay hidden a moment)
L.WAIT = 1.5          -- seconds between tries
L.PREDICT_FIGHTS = 50 -- quick sim fights for "what the addon expected"

local f = function(...) return ns.fmt(...) end

function L.Store()
    local db = ns.db()
    if type(db.fightLog) ~= "table" then db.fightLog = {} end
    local s = db.fightLog
    if type(s.fights) ~= "table" then s.fights = {} end
    return s
end

function L.On() return L.Store().on == true end

---------------------------------------------------------------------------
-- Reading the game's meter
---------------------------------------------------------------------------
local function secret(v) return issecretvalue and issecretvalue(v) end

local function damageType()
    return (Enum and Enum.DamageMeterType and Enum.DamageMeterType.DamageDone) or 0
end
local function currentType()
    return (Enum and Enum.DamageMeterSessionType and Enum.DamageMeterSessionType.Current) or 1
end

local function spellName(id)
    if not id or secret(id) then return nil end
    local n = C_Spell and ns.try(C_Spell.GetSpellName, id)
    if not n and C_Spell then
        local info = ns.try(C_Spell.GetSpellInfo, id)
        n = type(info) == "table" and info.name or nil
    end
    if not n and GetSpellInfo then n = ns.try(GetSpellInfo, id) end
    if secret(n) then return nil end
    return n
end

-- The last fight from the meter. Returns a table, or nil + why.
-- { secs, total, overkill, spells = { { id, name, amount, overkill } } }
function L.ReadMeter()
    local DM = C_DamageMeter
    if not DM then return nil, "this client has no damage meter for addons" end
    local dtype = damageType()
    -- The newest saved fight, by its id (falls back to "current").
    local id
    local list = ns.try(DM.GetAvailableCombatSessions)
    if type(list) == "table" and #list > 0 then
        local last = list[#list]
        id = type(last) == "table" and ns.clean(last.sessionID) or nil
    end
    local session
    if id then session = ns.try(DM.GetCombatSessionFromID, id, dtype) end
    if type(session) ~= "table" then session = ns.try(DM.GetCombatSessionFromType, currentType(), dtype); id = nil end
    if type(session) ~= "table" then return nil, "the meter gave nothing" end
    local me
    for _, src in ipairs(session.combatSources or {}) do
        if type(src) == "table" and src.isLocalPlayer then me = src end
    end
    if not me then return nil, "you aren't in the meter's last fight" end
    if secret(me.totalAmount) or secret(session.durationSeconds) then return nil, "hidden", true end
    local out = { total = me.totalAmount, secs = session.durationSeconds, spells = {}, overkill = 0 }
    local guid = ns.clean(me.sourceGUID) or ns.try(UnitGUID, "player")
    local src
    if id then src = ns.try(DM.GetCombatSessionSourceFromID, id, dtype, guid) end
    if type(src) ~= "table" then src = ns.try(DM.GetCombatSessionSourceFromType, currentType(), dtype, guid) end
    if type(src) == "table" then
        for _, sp in ipairs(src.combatSpells or {}) do
            if type(sp) == "table" and not secret(sp.totalAmount) then
                local name = spellName(sp.spellID) or ("spell " .. tostring(ns.clean(sp.spellID) or "?"))
                local det = sp.combatSpellDetails
                if type(det) == "table" and det.isPet and det.unitName and not secret(det.unitName) then
                    name = ("%s (%s)"):format(name, det.unitName)
                end
                local ok = ns.clean(sp.overkillAmount) or 0
                out.spells[#out.spells + 1] = { id = ns.clean(sp.spellID), name = name, amount = sp.totalAmount, overkill = ok }
                out.overkill = out.overkill + ok
            end
        end
        table.sort(out.spells, function(a, b) return a.amount > b.amount end)
    end
    return out
end

---------------------------------------------------------------------------
-- What the addon expected for this fight
---------------------------------------------------------------------------
function L.Predict(secs)
    local Ro, FS = ns.Rotation, ns.FightSim
    if not (Ro and FS and ns.Profile) or not secs or secs <= 0 then return nil end
    local p = ns.Profile.Player()
    p.target = "same"
    local style = Ro.Style()
    local tab = ns.Tabs and ns.Tabs.simlab
    local setup = tab and tab.SetupFor and tab.SetupFor(style) or nil
    local res = Ro.Total(p, { style = style, fight = secs, setup = setup })
    local out = { style = style.id, math = res.total * secs, armor = res.armor, runIn = Ro.RunIn(p),
        setup = setup and (setup.buff .. "+" .. setup.totem) or nil }
    local pr = FS.Predict(res, p, secs, out.runIn, L.PREDICT_FIGHTS)
    if pr then
        out.total, out.parts = pr.total, {}
        for key, v in pairs(pr.parts) do out.parts[pr.names[key] or key] = math.floor(v + 0.5) end
    else
        out.total = out.math
    end
    -- Your stats, so we can tell later what the addon knew.
    local w = p.weapon or {}
    out.stats = { level = p.level, ap = p.ap, meleeCrit = p.meleeCrit, spellCrit = p.spellCrit, hit = p.hit,
        sp = p.sp and p.sp.Nature or nil, wMin = w.min, wMax = w.max, wSpeed = w.speed }
    return out
end

---------------------------------------------------------------------------
-- Combat starts / ends
---------------------------------------------------------------------------
local function readTarget()
    local t = {}
    if not (UnitExists and ns.try(UnitExists, "target")) then return t end
    t.name = ns.clean(ns.try(UnitName, "target"))
    t.level = ns.clean(ns.try(UnitLevel, "target"))
    t.class = ns.clean(ns.try(UnitClassification, "target"))
    t.type = ns.clean(ns.try(UnitCreatureType, "target"))
    return t
end

ns.on("PLAYER_REGEN_DISABLED", function()
    if not L.On() then return end
    L.cur = { start = GetTime and GetTime() or 0, target = readTarget(),
        at = date and date("%Y-%m-%d %H:%M") or nil, level = UnitLevel and UnitLevel("player") or nil }
end)

-- Builds the record and saves it. tries = times asked so far.
function L.Finish(cur, tries)
    tries = tries or 1
    local meter, why, hidden = L.ReadMeter()
    if not meter and hidden and tries < L.TRIES then
        C_Timer.After(L.WAIT, function() L.Finish(cur, tries + 1) end)
        return
    end
    local rec = { at = cur.at, level = cur.level, target = cur.target, ourSecs = cur.secs }
    if meter then
        rec.secs, rec.total, rec.overkill, rec.spells = meter.secs, meter.total, meter.overkill, meter.spells
    else
        rec.error = why
    end
    local secs = (rec.secs and rec.secs > 0) and rec.secs or cur.secs
    local ok, pred = pcall(L.Predict, secs)
    if ok then rec.sim = pred else rec.simError = tostring(pred) end
    local s = L.Store()
    s.fights[#s.fights + 1] = rec
    while #s.fights > L.MAX do table.remove(s.fights, 1) end
    s.count = (s.count or 0) + 1
    L.Say(rec, #s.fights)
end

function L.Say(rec, n)
    local who = rec.target and rec.target.name or "fight"
    if rec.total and rec.secs and rec.secs > 0 then
        local sim = rec.sim and rec.sim.total
        ns.say(("fight log #%d: %s, %s damage in %s sec = %s DPS%s"):format(n, who, f(rec.total), f(rec.secs, 1),
            f(rec.total / rec.secs), sim and (" (the sim expected %s)"):format(f(sim / rec.secs)) or ""))
    else
        ns.say(("fight log #%d: %s, couldn't read the damage meter (%s). Saved the fight time anyway."):format(
            n, who, tostring(rec.error or "?")))
    end
end

ns.on("PLAYER_REGEN_ENABLED", function()
    local cur = L.cur
    L.cur = nil
    if not (cur and L.On()) then return end
    cur.secs = (GetTime and GetTime() or 0) - (cur.start or 0)
    -- Give the meter a moment to close the fight.
    C_Timer.After(L.WAIT, function() L.Finish(cur, 1) end)
end)

---------------------------------------------------------------------------
-- /es log
---------------------------------------------------------------------------
-- Groups the meter's rows the way the addon splits your damage.
local GROUPS = {
    { match = { "^Attack$", "Windfury Totem", "Rockbiter" }, name = "Swings (+ Windfury Totem)", keys = { "Weapon swings" } },
    { match = { "^Windfury Weapon" }, name = "Windfury Weapon", keys = { "Windfury Weapon" } },
    { match = { "^Flametongue" }, name = "Flametongue", keys = { "Flametongue Weapon" } },
    { match = { "^Stormstrike" }, name = "Stormstrike", keys = { "Stormstrike" } },
    { match = { "^Lightning Bolt" }, name = "Lightning Bolt", keys = { "Lightning Bolt (Maelstrom)", "Lightning Bolt" } },
    { match = { "^Earth Shock" }, name = "Earth Shock", keys = { "Earth Shock" } },
    { match = { "^Flame Shock" }, name = "Flame Shock", keys = { "Flame Shock" } },
    { match = { "Searing Totem", "Magma Totem" }, name = "Fire totem", keys = { "Searing Totem", "Magma Totem" } },
    { match = { "^Lightning Shield" }, name = "Lightning Shield", keys = { "Lightning Shield" } },
}

local function groupOf(name)
    for i, g in ipairs(GROUPS) do
        for _, m in ipairs(g.match) do if name:find(m) then return i end end
    end
end

-- Real vs sim, part by part, for one saved fight.
function L.Compare(rec)
    local rows, used = {}, {}
    for i, g in ipairs(GROUPS) do rows[i] = { name = g.name, real = 0, sim = 0 } end
    local other = { name = "Other", real = 0, sim = 0 }
    for _, sp in ipairs(rec.spells or {}) do
        local gi = groupOf(sp.name or "")
        local row = gi and rows[gi] or other
        row.real = row.real + (sp.amount or 0)
    end
    local parts = rec.sim and rec.sim.parts or {}
    for i, g in ipairs(GROUPS) do
        for _, k in ipairs(g.keys) do
            if parts[k] then rows[i].sim = rows[i].sim + parts[k]; used[k] = true end
        end
    end
    for k, v in pairs(parts) do if not used[k] then other.sim = other.sim + v end end
    local out = {}
    for _, r in ipairs(rows) do if r.real > 0 or r.sim > 0 then out[#out + 1] = r end end
    if other.real > 0 or other.sim > 0 then out[#out + 1] = other end
    return out
end

function L.PrintFight(rec, n)
    L.Say(rec, n)
    if not rec.spells then return end
    print("   part: real / the sim expected")
    for _, r in ipairs(L.Compare(rec)) do
        print(("   %s: %s / %s"):format(r.name, f(r.real), f(r.sim)))
    end
end

function L.Slash(arg)
    arg = arg or ""
    local s = L.Store()
    if arg == "on" then
        s.on = true
        ns.say("fight log |cff1eff00on|r. After each fight it saves your real damage from the game's meter, and what the sim expected. /es log off to stop.")
    elseif arg == "off" then
        s.on = false
        ns.say("fight log |cffff4a3aoff|r. Saved fights are kept (/es log clear removes them).")
    elseif arg == "clear" then
        s.fights = {}
        ns.say("fight log cleared.")
    elseif arg == "last" or arg:match("^last%s") then
        local n = math.max(1, math.min(10, tonumber(arg:match("^last%s+(%d+)")) or 1))
        if #s.fights == 0 then ns.say("no fights saved yet. /es log on, then kill something.") return end
        for i = math.max(1, #s.fights - n + 1), #s.fights do L.PrintFight(s.fights[i], i) end
    else
        local real, sim, secs, k = 0, 0, 0, 0
        for _, r in ipairs(s.fights) do
            if r.total and r.secs and r.sim and r.sim.total then
                real, sim, secs, k = real + r.total, sim + r.sim.total, secs + r.secs, k + 1
            end
        end
        ns.say(("fight log is %s, %d fight%s saved."):format(s.on and "|cff1eff00on|r" or "|cffff4a3aoff|r", #s.fights, #s.fights == 1 and "" or "s"))
        if k > 0 then
            ns.say(("over %d fights: real %s DPS, the sim expected %s DPS (%s%%)."):format(k, f(real / secs), f(sim / secs), f(real / sim * 100)))
        end
        ns.say("/es log on | off | last | last 5 | clear")
    end
end
