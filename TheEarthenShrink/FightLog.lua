-- The Earthen Shrink: fight log (v0.43.0, Angel 2026-12-08; v0.44.0 adds
-- the cast timeline, fears and debuffs, party flag and duplicate check)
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

L.MAX = 300           -- fights kept (oldest go first). v0.44.0: was 100
L.MAX_EVENTS = 150    -- timeline lines kept per fight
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
    local out = { total = me.totalAmount, secs = session.durationSeconds, spells = {}, overkill = 0, session = id }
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
function L.Predict(secs, targetLevel)
    local Ro, FS = ns.Rotation, ns.FightSim
    if not (Ro and FS and ns.Profile) or not secs or secs <= 0 then return nil end
    local p = ns.Profile.Player()
    p.target = "same"
    -- v0.44.0: the real mob's level, for its armor.
    if type(targetLevel) == "number" and targetLevel > 0 then p.targetLevel = targetLevel end
    local style = Ro.Style()
    local tab = ns.Tabs and ns.Tabs.simlab
    local setup, best
    if tab and tab.SetupFor then setup, best = tab.SetupFor(style) end
    -- v0.44.0: the weapon buff that's REALLY on your weapon, not the best
    -- one (Angel's log 2026-12-08 had Windfury on, the sim used Rockbiter).
    local now = p.imbueNow
    if now and best and best.byBuff and best.byBuff[now] then
        local e = best.byBuff[now]
        setup = { buff = e.buff, totem = e.totem }
    end
    local res = Ro.Total(p, { style = style, fight = secs, setup = setup })
    local out = { style = style.id, math = res.total * secs, armor = res.armor, parry = res.parry, runIn = Ro.RunIn(p),
        imbueNow = now,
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

---------------------------------------------------------------------------
-- v0.44.0: what happened DURING the fight
---------------------------------------------------------------------------
-- Angel (2026-12-08): "it would be cool if there was a way for you to see
-- me playing the game and see if I was making a mistake". And: Plaguebats
-- fear you, and some mobs put diseases on you that lower attack power.
-- So while the log is on, each fight also keeps:
--   casts   = every spell you cast, with the second it went off
--             ("t" = seconds after the fight started)
--   fails   = presses the game said no to ("Spell is not ready yet",
--             "Out of range", ...), from the red error text
--   control = times you lost control (feared, stunned...), with how long
--   debuffs = names of the debuffs that were on you during the fight
--   buffs   = names of your buffs when the fight started
--   group   = how many people were in your group (0 = solo)
-- Addons can't see your keyboard, only what the game did with a press.
-- Anything Forever hides from addons in combat is just left out.
local function now() return GetTime and GetTime() or 0 end
local function sinceStart(cur) return math.floor((now() - (cur.start or 0)) * 10 + 0.5) / 10 end

local function auraNames(filter)
    local out, seen = {}, {}
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return out end
    for i = 1, 40 do
        local a = ns.try(get, "player", i, filter)
        if type(a) ~= "table" then break end
        local n = ns.clean(a.name)
        if n and not seen[n] then seen[n] = true; out[#out + 1] = n end
    end
    return out
end

local function addEvent(cur, list, e)
    cur[list] = cur[list] or {}
    if #cur[list] < L.MAX_EVENTS then cur[list][#cur[list] + 1] = e end
end

ns.on("PLAYER_REGEN_DISABLED", function()
    if not L.On() then return end
    local inGroup = IsInGroup and ns.try(IsInGroup)
    L.cur = { start = now(), target = readTarget(),
        at = date and date("%Y-%m-%d %H:%M") or nil, level = UnitLevel and UnitLevel("player") or nil,
        group = inGroup and (ns.clean(ns.try(GetNumGroupMembers)) or 2) or 0,
        buffs = auraNames("HELPFUL"), debuffSeen = {}, casts = {}, fails = {}, control = {} }
    for _, n in ipairs(auraNames("HARMFUL")) do L.cur.debuffSeen[n] = true end
    for _, c in ipairs(L.recent) do
        local t = c.at - L.cur.start
        if t >= -2 then addEvent(L.cur, "casts", { t = math.floor(t * 10 + 0.5) / 10, id = c.id, name = c.name }) end
    end
    L.recent = {}
end)

-- Every spell you cast (the game says it went off).
-- The pull (your Flame Shock from range) can go off a moment BEFORE the
-- game says combat started, so the last 2 sec of casts are kept and
-- added to the fight with a time of 0 or less.
L.recent = {}
ns.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
    if unit ~= "player" or not L.On() then return end
    local id = ns.clean(spellID)
    local name = id and ns.clean(ns.try(C_Spell and C_Spell.GetSpellName, id)) or nil
    local cur = L.cur
    if cur then
        addEvent(cur, "casts", { t = sinceStart(cur), id = id, name = name or "?" })
    else
        local r = L.recent
        r[#r + 1] = { at = now(), id = id, name = name or "?" }
        while #r > 5 do table.remove(r, 1) end
    end
end)

-- Presses the game said no to: the red text in the middle of the screen.
ns.on("UI_ERROR_MESSAGE", function(_, msg)
    local cur = L.cur
    if not cur then return end
    msg = ns.clean(msg)
    if type(msg) ~= "string" then return end
    -- The same message twice within half a second = one held key.
    local last = cur.fails[#cur.fails]
    local t = sinceStart(cur)
    if last and last.msg == msg and t - last.t < 0.5 then last.n = (last.n or 1) + 1; return end
    addEvent(cur, "fails", { t = t, msg = msg })
end)
ns.on("UNIT_SPELLCAST_FAILED", function(unit, _, spellID)
    local cur = L.cur
    if not cur or unit ~= "player" then return end
    local id = ns.clean(spellID)
    local name = id and ns.clean(ns.try(C_Spell and C_Spell.GetSpellName, id)) or nil
    addEvent(cur, "fails", { t = sinceStart(cur), msg = "failed", name = name })
end)

-- Feared, stunned, silenced...: the game's "loss of control" list.
local function readControl()
    local cur = L.cur
    if not cur then return end
    local LC = C_LossOfControl
    if not LC then return end
    local n = ns.clean(ns.try(LC.GetActiveLossOfControlDataCount)) or 0
    for i = 1, n do
        local d = ns.try(LC.GetActiveLossOfControlData, i)
        if type(d) == "table" then
            local key = tostring(ns.clean(d.spellID) or "?") .. ":" .. tostring(ns.clean(d.startTime) or "?")
            cur.controlSeen = cur.controlSeen or {}
            if not cur.controlSeen[key] then
                cur.controlSeen[key] = true
                addEvent(cur, "control", { t = sinceStart(cur), what = ns.clean(d.displayText) or ns.clean(d.locType) or "?",
                    secs = ns.clean(d.duration), spell = ns.clean(d.spellID) and ns.clean(ns.try(C_Spell and C_Spell.GetSpellName, d.spellID)) or nil })
            end
        end
    end
end
ns.on("LOSS_OF_CONTROL_ADDED", readControl)
ns.on("LOSS_OF_CONTROL_UPDATE", readControl)

-- Debuffs on you (diseases, curses...), names only.
ns.on("UNIT_AURA", function(unit)
    local cur = L.cur
    if not cur or unit ~= "player" then return end
    local t = now()
    if cur.auraAt and t - cur.auraAt < 0.5 then return end   -- not more than twice a second
    cur.auraAt = t
    for _, n in ipairs(auraNames("HARMFUL")) do cur.debuffSeen[n] = true end
end)

-- Builds the record and saves it. tries = times asked so far.
function L.Finish(cur, tries)
    tries = tries or 1
    local meter, why, hidden = L.ReadMeter()
    if not meter and hidden and tries < L.TRIES then
        C_Timer.After(L.WAIT, function() L.Finish(cur, tries + 1) end)
        return
    end
    local rec = { at = cur.at, level = cur.level, target = cur.target, ourSecs = cur.secs,
        group = cur.group, buffs = cur.buffs, casts = cur.casts, fails = cur.fails, control = cur.control }
    local debuffs = {}
    for n in pairs(cur.debuffSeen or {}) do debuffs[#debuffs + 1] = n end
    table.sort(debuffs)
    rec.debuffs = debuffs
    -- Seconds you weren't in control (fears and stuns can overlap a bit;
    -- this just adds them up).
    local lost = 0
    for _, c in ipairs(cur.control or {}) do lost = lost + (tonumber(c.secs) or 0) end
    rec.controlSecs = lost
    local s = L.Store()
    if meter then
        rec.secs, rec.total, rec.overkill, rec.spells, rec.session = meter.secs, meter.total, meter.overkill, meter.spells, meter.session
        -- v0.44.0: the meter sometimes hands back the fight BEFORE this one
        -- (Angel's log 2026-12-08 had the same fight saved twice). Same
        -- meter fight id, or the exact same damage = not a new fight.
        local prev = s.fights[#s.fights]
        if prev and prev.total and ((rec.session and prev.session == rec.session)
            or (prev.total == rec.total and prev.secs == rec.secs)) then
            rec.error, rec.dupe = "the meter gave the same fight as last time", true
            rec.total, rec.spells, rec.secs = nil, nil, nil
        end
    else
        rec.error = why
    end
    local secs = (rec.secs and rec.secs > 0) and rec.secs or cur.secs
    local ok, pred = pcall(L.Predict, secs, cur.target and cur.target.level)
    if ok then rec.sim = pred else rec.simError = tostring(pred) end
    s.fights[#s.fights + 1] = rec
    while #s.fights > L.MAX do table.remove(s.fights, 1) end
    s.count = (s.count or 0) + 1
    L.Say(rec, s.count)
end

function L.Say(rec, n)
    local who = rec.target and rec.target.name or "fight"
    local notes = {}
    if (rec.group or 0) > 0 then notes[#notes + 1] = "in a group" end
    if (rec.controlSecs or 0) > 0 then notes[#notes + 1] = ("%s sec not in control"):format(f(rec.controlSecs, 1)) end
    if #notes > 0 then who = who .. " (" .. table.concat(notes, ", ") .. ")" end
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
    if rec.casts then
        local bits = {}
        for i, c in ipairs(rec.casts) do
            if i <= 12 then bits[#bits + 1] = ("%s %s"):format(f(c.t, 1), c.name or "?") end
        end
        if #bits > 0 then print("   casts: " .. table.concat(bits, ", ") .. (#rec.casts > 12 and ", ..." or "")) end
        if rec.fails and #rec.fails > 0 then print(("   %d press%s the game said no to"):format(#rec.fails, #rec.fails == 1 and "" or "es")) end
        if rec.debuffs and #rec.debuffs > 0 then print("   debuffs on you: " .. table.concat(rec.debuffs, ", ")) end
    end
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
    elseif arg == "skip" then
        -- v0.44.0: "that one doesn't count" (a messy pull, a death...).
        local last = s.fights[#s.fights]
        if not last then ns.say("no fights saved yet.") return end
        last.skip = not last.skip
        ns.say(("last fight (%s) %s."):format(last.target and last.target.name or "?",
            last.skip and "marked: doesn't count" or "counts again"))
    elseif arg == "last" or arg:match("^last%s") then
        local n = math.max(1, math.min(10, tonumber(arg:match("^last%s+(%d+)")) or 1))
        if #s.fights == 0 then ns.say("no fights saved yet. /es log on, then kill something.") return end
        for i = math.max(1, #s.fights - n + 1), #s.fights do L.PrintFight(s.fights[i], i) end
    else
        local real, sim, secs, k = 0, 0, 0, 0
        for _, r in ipairs(s.fights) do
            if r.total and r.secs and r.sim and r.sim.total and not r.skip and (r.group or 0) == 0 then
                real, sim, secs, k = real + r.total, sim + r.sim.total, secs + r.secs, k + 1
            end
        end
        ns.say(("fight log is %s, %d fight%s saved (%d logged in all; it keeps the newest %d)."):format(s.on and "|cff1eff00on|r" or "|cffff4a3aoff|r",
            #s.fights, #s.fights == 1 and "" or "s", s.count or #s.fights, L.MAX))
        if k > 0 then
            ns.say(("over %d solo fights: real %s DPS, the sim expected %s DPS (%s%%)."):format(k, f(real / secs), f(sim / secs), f(real / sim * 100)))
        end
        ns.say("/es log on | off | last | last 5 | skip (last fight doesn't count) | clear")
    end
end
