-- The Earthen Shrink: totem timer and log
--
-- Every time you put a totem down, this file starts its own stopwatch and
-- writes down what happened to that totem:
--   * how long it really stayed down before it ran out, was replaced by
--     another totem of the same element, was destroyed, or you died/zoned,
--   * for Mana Spring Totem: how many mana ticks you really got (so you can
--     see if you stayed in range), and if it paid back its own mana cost.
--
-- How the game tells us things (all of these exist in Forever's function
-- list, build 69893; whether they give real numbers IN COMBAT is untested):
--   1. "UNIT_SPELLCAST_SUCCEEDED": you cast a spell. If it's a totem, the
--      stopwatch starts. (The same event the Windfury sound uses.)
--   2. "PLAYER_TOTEM_UPDATE" + GetTotemInfo(slot): the game's own totem
--      timer (the little icons under your portrait). It tells us when a
--      totem appears or disappears, and how long it lasts.
--   3. "UNIT_POWER_UPDATE" + UnitPower: your mana went up. If it went up by
--      exactly the amount Mana Spring gives, we count that as one tick.
--   4. C_UnitAuras.GetAuraDataBySpellName: is there a "Mana Spring" buff on
--      you? (We don't know yet if Forever shows one. If yes, we time it.)
-- Forever can hide numbers in combat ("secret values"). When that happens
-- we just skip that piece of information instead of guessing.
--
-- C# comparison: T is like a static class. "active" is a Dictionary<string,
-- Record> from element ("Water") to the totem that is down right now.

local _, ns = ...
local T = {}
ns.TotemTracker = T

T.debug = false          -- /es totemtest switches on chat messages for every step
T.KEEP = 50              -- how many drops we remember per totem

local active = {}        -- active["Water"] = the record of the totem down right now
local slotOf = {}        -- slotOf["Water"] = 3 (learned from the game, not assumed)
local lastMana           -- your mana the last time we looked (to see how much it went up)
local lastManaAt         -- and when (GetTime)

local function note(msg)
    if T.debug then ns.say("|cff9d9d9d[totem test]|r " .. msg) end
end

-- Saved history: db.totemLog["MST"] = { record, record, ... } newest last.
local function log(key)
    local db = ns.db()
    db.totemLog = db.totemLog or {}
    db.totemLog[key] = db.totemLog[key] or {}
    return db.totemLog[key]
end

---------------------------------------------------------------------------
-- Which totem is it?
---------------------------------------------------------------------------

-- "Mana Spring Totem III" -> the Mana Spring Totem spell from Data/Ranks.lua.
-- The game may add the rank to the name, so we check how the name STARTS.
local function totemSpellFromName(name)
    if type(name) ~= "string" or name == "" then return nil end
    local best
    for _, s in ipairs(ns.RANKS) do
        if s.kind == "totem" and name:sub(1, #s.name) == s.name then
            if not best or #s.name > #best.name then best = s end
        end
    end
    return best
end
T.SpellFromName = totemSpellFromName

-- The rank you cast: the one with this spell ID, or else your best rank.
local function rankFor(spell, spellID)
    local ranks = ns.SpellData.Ranks(spell.key)
    for _, r in ipairs(ranks) do
        if spellID and r.id == spellID then return r end
    end
    -- We don't know which rank (for example the totem came from Call of the
    -- Elements). Take the highest rank you really know whose tooltip we could
    -- read. Before v0.26.0 we took "highest rank for your level", which can
    -- be a rank you haven't bought yet: then we had no tick amount at all.
    local best
    for _, r in ipairs(ranks) do
        if r.known and r.totem and (not best or (r.rank or 0) > (best.rank or 0)) then best = r end
    end
    return best or ns.SpellData.Best(spell.key, UnitLevel("player") or 1)
end

-- Your mana right now, or nil if the game hides it.
local function mana()
    return ns.clean(ns.try(UnitPower, "player", 0))
end
local function maxMana()
    return ns.clean(ns.try(UnitPowerMax, "player", 0))
end

---------------------------------------------------------------------------
-- Start and stop the stopwatch
---------------------------------------------------------------------------

-- How a drop ended, in words for the window.
T.REASONS = {
    ranout = "ran its full time",
    replaced = "replaced by another totem",
    gone = "disappeared early (killed, or you went far away)",
    recalled = "Totemic Recall",
    died = "you died",
    zoned = "you changed zone",
}

---------------------------------------------------------------------------
-- Wasted totem warning
---------------------------------------------------------------------------
-- Since the shaman patch (Angel, in game 2026-11-13) a player only gets ONE
-- of Windfury Totem or Flametongue Totem, even with both on the ground. The
-- game still lets you drop both, but the totem you drop LAST overwrites the
-- other one's buff (Angel, in game 2026-11-13). Both stay on the floor, so
-- the older one is wasted mana (for you and for your party). We warn once
-- each time this happens, and again if you re-drop and the active one
-- changes.
-- 🔶 We only see YOUR totems, not another Shaman's in your group.

local wastedShownFor = nil   -- key of the active totem we last warned about

local NAME = { WFT = "Windfury Totem", FTT = "Flametongue Totem" }

-- Returns nil, or:
--   { active = "Windfury Totem" (dropped last: its buff is the one you have),
--     drop = "Flametongue Totem" (the wasted one), activeKey = "WFT",
--     best = the one we'd keep, bestIsActive = true/false, why = "..." }
function T.Wasted()
    local air, fire = active.Air, active.Fire
    if not (air and fire and air.key == "WFT" and fire.key == "FTT") then return nil end
    -- Last one dropped wins (the newer start time).
    local activeKey = (fire.start or 0) > (air.start or 0) and "FTT" or "WFT"
    local wastedKey = activeKey == "FTT" and "WFT" or "FTT"
    -- Which one we'd keep: the one that matches your weapon buff stacks with it.
    local now
    if ns.Profile and ns.Profile.Player then
        local ok, p = pcall(ns.Profile.Player)
        now = ok and p and p.imbueNow
    end
    local bestKey, why
    if now == "FT" then
        bestKey, why = "FTT", "it stacks with your Flametongue Weapon"
    else
        bestKey = "WFT"
        why = now == "WF" and "it stacks with your Windfury Weapon, and frees your Fire spot for Searing or Magma Totem"
            or "it frees your Fire spot for Searing or Magma Totem"
    end
    return {
        activeKey = activeKey, active = NAME[activeKey], drop = NAME[wastedKey],
        best = NAME[bestKey], bestIsActive = bestKey == activeKey, why = why,
        -- kept for older code: the one to keep
        keep = NAME[bestKey],
    }
end

local function checkWasted()
    local w = T.Wasted()
    T.wastedNow = w      -- the Totems tab reads this (cheap) every frame
    if not w then wastedShownFor = nil return end
    if wastedShownFor == w.activeKey or ns.db().wastedWarn == false then return end
    wastedShownFor = w.activeKey
    local msg = ("Windfury Totem and Flametongue Totem are both down, but you only get one buff: the totem dropped last wins. Active now: %s. Wasted: %s."):format(w.active, w.drop)
    if w.bestIsActive then
        msg = msg .. (" Good choice (%s). Swap %s for another totem."):format(w.why, w.drop)
    else
        msg = msg .. (" Better: %s, because %s. Drop %s again to get its buff back, then swap %s for another totem."):format(w.best, w.why, w.best, w.drop)
    end
    ns.say("|cffff4a3a" .. msg .. "|r")
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, ("Wasted totem: %s is overwritten by %s"):format(w.drop, w.active), 1, 0.3, 0.2)
    end
end
T.CheckWasted = checkWasted

function T.WastedSlash(arg)
    local db = ns.db()
    if arg == "on" then db.wastedWarn = true elseif arg == "off" then db.wastedWarn = false else db.wastedWarn = db.wastedWarn == false end
    wastedShownFor = nil
    ns.say("wasted totem warning: " .. (db.wastedWarn ~= false and "|cff1eff00on|r" or "|cffff4a3aoff|r") .. ". Change with /es wastedwarn on|off.")
    checkWasted()
end

local function finish(el, reason)
    local rec = active[el]
    if not rec then return end
    active[el] = nil
    rec.lived = math.max(0, GetTime() - rec.start)
    if rec.duration and rec.lived > rec.duration then rec.lived = rec.duration end
    rec.reason = reason
    rec.start = nil   -- GetTime() means nothing after a restart, so don't save it
    rec.paidByTime = rec.payoffSec and rec.lived >= rec.payoffSec or nil
    rec.paidByTicks = rec.payoffTicks and rec.ticks >= rec.payoffTicks or nil
    local list = log(rec.key)
    list[#list + 1] = rec
    while #list > T.KEEP do table.remove(list, 1) end
    note(("%s ended: %s after %.1f sec, %d ticks, +%d mana"):format(rec.name, reason, rec.lived, rec.ticks, rec.gained))
    checkWasted()
    ns.refresh("totemlog")
end

---------------------------------------------------------------------------
-- Totem buffs (v0.28.0): is the buff of this totem on you right now?
---------------------------------------------------------------------------
-- Forever hides your mana from addons, but it shows totem buffs on you
-- (Angel's log: a "Mana Spring" buff while in range). So for every totem
-- that gives a buff, we time how long its buff was really on you.
-- The buff's name is not always the totem's name ("Mana Spring Totem" gives
-- "Mana Spring"), so we try the totem name, then the name without "Totem",
-- then look through all your buffs for one that has that name in it. The
-- name we find is remembered (db.totemBuffName) for next time.

-- Totems that give you a buff (damage totems like Searing don't).
local BUFF_KINDS = { buff = true, mana = true, heal = true }
T.BUFF_KINDS = BUFF_KINDS

local function auraByName(name)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return nil end
    return ns.clean(ns.try(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL"))
end

local lastScan = {}   -- lastScan[key] = GetTime() of the last full buff scan

local function findBuff(rec)
    local db = ns.db()
    db.totemBuffName = db.totemBuffName or {}
    local known = db.totemBuffName[rec.key]
    if known and auraByName(known) then return true end
    local base = rec.name:gsub(" Totem$", "")
    for _, n in ipairs({ rec.name, base }) do
        if n ~= known and auraByName(n) then db.totemBuffName[rec.key] = n return true end
    end
    -- Look through all buffs, at most once a second per totem (it's slower).
    local now = GetTime()
    if lastScan[rec.key] and now - lastScan[rec.key] < 1 then return false end
    lastScan[rec.key] = now
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return false end
    for i = 1, 40 do
        local a = ns.clean(ns.try(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL"))
        if not a then break end
        local n = ns.clean(a.name)
        if type(n) == "string" and n:find(base, 1, true) then
            db.totemBuffName[rec.key] = n
            note(("%s gives the buff \"%s\""):format(rec.name, n))
            return true
        end
    end
    return false
end
T.FindBuff = findBuff

---------------------------------------------------------------------------
-- Totemic Recall log (v0.28.0)
---------------------------------------------------------------------------
-- Every Totemic Recall: when, which totems came back, how much of their time
-- was left, and about how much mana you got back (25% of their cost, see
-- Math/Totems.lua RULES.recallRefund).

function T.LogRecall()
    local db = ns.db()
    db.recallLog = db.recallLog or {}
    local refundPct = ns.TotemMath and ns.TotemMath.RULES and ns.TotemMath.RULES.recallRefund or 0.25
    local e = { when = time and time() or nil, totems = {}, refund = 0 }
    for _, rec in pairs(active) do
        local age = GetTime() - rec.start
        local left = rec.duration and math.max(0, rec.duration - age) or nil
        e.totems[#e.totems + 1] = { name = rec.name, left = left and math.floor(left + 0.5) or nil }
        e.refund = e.refund + (rec.cost or 0) * refundPct
    end
    e.refund = math.floor(e.refund + 0.5)
    table.sort(e.totems, function(a, b) return a.name < b.name end)
    local L = db.recallLog
    L[#L + 1] = e
    while #L > T.KEEP do table.remove(L, 1) end
    note(("Totemic Recall: %d totems back, about %d mana back"):format(#e.totems, e.refund))
    return e
end

-- Lines for a tooltip about your Totemic Recall use.
function T.RecallLines()
    local L = ns.db().recallLog or {}
    if #L == 0 then return { "No Totemic Recall logged yet. Use it when you're done with your totems to get some mana back." } end
    local f = ns.fmt
    local refund, withTotems = 0, 0
    for _, e in ipairs(L) do
        refund = refund + (e.refund or 0)
        if #(e.totems or {}) > 0 then withTotems = withTotems + 1 end
    end
    local out = {
        { "Totemic Recall used", tostring(#L) .. (#L >= T.KEEP and (" (last " .. T.KEEP .. ")") or "") },
        { "Mana back (about)", f(refund) .. " total, " .. f(refund / #L, 0) .. " each time" },
    }
    if withTotems < #L then
        out[#out + 1] = { "Used with no totems down", tostring(#L - withTotems) }
    end
    local last = L[#L]
    local names = {}
    for _, t in ipairs(last.totems or {}) do names[#names + 1] = t.name:gsub(" Totem$", "") .. (t.left and (" (" .. t.left .. "s left)") or "") end
    out[#out + 1] = { "Last time", #names > 0 and table.concat(names, ", ") or "no totems down" }
    return out
end

local function start(spell, rank, how, gameStart, gameDuration)
    local el = spell.element
    local old = active[el]
    if old then finish(el, "replaced") end
    local t = rank and rank.totem or {}
    local rec = {
        key = spell.key, name = spell.name, rank = rank and rank.rank,
        icon = rank and rank.icon,
        start = GetTime(), when = time and time() or nil,
        gameStart = gameStart,
        -- Duration: the game's totem timer first, then the tooltip ("Lasts ...").
        duration = gameDuration or t.duration,
        durationFrom = gameDuration and "game timer" or (t.duration and "tooltip") or nil,
        cost = rank and rank.mana,
        ticks = 0, gained = 0, auraSec = 0, fullSec = 0, hiddenSec = 0,
        how = how,
        isMana = spell.totem == "mana" or nil,
        buffKind = BUFF_KINDS[spell.totem] or nil,
    }
    if spell.totem == "mana" and t.mana then
        rec.perTick = t.manaIsPercent and (maxMana() or 0) * t.mana / 100 or t.mana
        rec.interval = t.interval   -- nil if the tooltip doesn't say; we don't guess here
        if rec.cost and rec.perTick and rec.perTick > 0 then
            rec.payoffTicks = math.ceil(rec.cost / rec.perTick)
            if rec.interval then rec.payoffSec = rec.payoffTicks * rec.interval end
        end
    end
    active[el] = rec
    lastMana, lastManaAt = mana(), GetTime()
    note(("%s started (found by: %s). Lasts %s sec (%s)."):format(spell.name, how,
        tostring(rec.duration or "?"), rec.durationFrom or "unknown"))
    T.EnsureTicker()
    checkWasted()
    ns.refresh("totemlog")
    return rec
end

---------------------------------------------------------------------------
-- 1. You cast a spell
---------------------------------------------------------------------------

ns.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
    if unit ~= "player" then return end
    local id = ns.clean(spellID)
    if not id then return end
    local name = ns.clean(ns.try(C_Spell and C_Spell.GetSpellName, id))
    if not name then return end
    if name == "Totemic Recall" then
        T.LogRecall()
        for el in pairs(active) do finish(el, "recalled") end
        return
    end
    local spell = totemSpellFromName(name)
    if not spell then return end
    -- The game's totem timer may have told us a moment before the cast did.
    local rec = active[spell.element]
    if rec and rec.key == spell.key and rec.how == "totem timer" and GetTime() - rec.start < 1 then
        rec.how = "totem timer + your cast"
        return
    end
    start(spell, rankFor(spell, id), "your cast")
end)

---------------------------------------------------------------------------
-- 2. The game's own totem timer
---------------------------------------------------------------------------

-- Reads one totem slot. Returns nil if the game hides it (secret value).
local function readSlot(slot)
    local have, name, startTime, duration = ns.try(GetTotemInfo, slot)
    have, name = ns.clean(have), ns.clean(name)
    startTime, duration = ns.clean(startTime), ns.clean(duration)
    if have == nil and name == nil then return nil end
    return { have = have and name ~= nil and name ~= "", name = name, start = startTime, duration = duration }
end

ns.on("PLAYER_TOTEM_UPDATE", function(slot)
    slot = ns.clean(slot)
    if type(slot) ~= "number" then return end
    local info = readSlot(slot)
    if not info then note("totem slot " .. slot .. " changed, but the game hid the details.") return end
    note(("totem slot %d: %s"):format(slot, info.have and (tostring(info.name) .. ", " .. tostring(info.duration) .. " sec") or "empty"))

    if info.have then
        local spell = totemSpellFromName(info.name)
        if not spell then return end
        slotOf[spell.element] = slot
        local rec = active[spell.element]
        local dur = (type(info.duration) == "number" and info.duration > 0) and info.duration or nil
        if rec and rec.key == spell.key and (not rec.gameStart or not info.start or math.abs(rec.gameStart - info.start) < 0.5) then
            -- Same totem we already started from your cast: take the game's numbers.
            rec.gameStart = info.start
            if dur then rec.duration, rec.durationFrom = dur, "game timer" end
            return
        end
        -- A totem we didn't see you cast (or a new one on top of the old one).
        start(spell, rankFor(spell), "totem timer", info.start, dur)
    else
        -- The slot is empty now: whatever was there is gone.
        for el, s in pairs(slotOf) do
            if s == slot and active[el] then
                local rec = active[el]
                local age = GetTime() - rec.start
                if age < 0.3 then return end   -- the old totem leaving as the new one lands
                finish(el, (rec.duration and age >= rec.duration - 1) and "ranout" or "gone")
            end
        end
    end
end)

ns.on("PLAYER_DEAD", function() for el in pairs(active) do finish(el, "died") end end)
ns.on("PLAYER_ENTERING_WORLD", function() for el in pairs(active) do finish(el, "zoned") end end)

---------------------------------------------------------------------------
-- 3. Mana ticks
---------------------------------------------------------------------------

-- Forever gives addons no combat log, so we can't read "Mana Spring gave
-- you 4 mana" directly. Instead we watch your mana number: every time it
-- goes up, we look at HOW MUCH it went up.
--
-- A gain counts as a Mana Spring tick when the extra mana is the totem's
-- amount. "Extra" because the totem tick often lands at the same moment as
-- your normal mana regen, so the game shows one bigger jump (4 + 15 = 19).
-- We know your normal regen from GetManaRegen (mana per second), so we try:
--   * the gain on its own              (tick came alone)
--   * the gain minus 2 sec of regen    (tick came with a normal regen tick)
--   * the gain minus regen since the last change (smooth regen)
-- The amount may be up to 25% more than the tooltip says (Restorative
-- Totems talent), so anything from the tooltip amount to +30% counts.
-- And Mana Spring only ticks once per 2 sec, so two "ticks" closer than
-- that are one tick and one normal regen.

local function regenPerSec()
    local base, casting = ns.try(GetManaRegen)
    base, casting = tonumber(ns.clean(base)) or 0, tonumber(ns.clean(casting)) or 0
    return math.max(base, casting)
end

-- Is "extra" mana (after taking away regen) one Mana Spring tick?
local function looksLikeTick(extra, perTick)
    return extra >= perTick * 0.95 - 1 and extra <= perTick * 1.3 + 1
end

-- Mana recorder (v0.26.1). While a mana totem is down, every mana change
-- the addon sees is written to db.manaLog (last 150), so after a /reload we
-- can read exactly what the game told the addon. /es manatest prints it.
local function anyManaTotem()
    for _, rec in pairs(active) do if rec.isMana then return rec end end
end

local function rawMana()
    -- What UnitPower really gives back, without hiding secrets: "secret",
    -- "nil", "error" or the number.
    if type(UnitPower) ~= "function" then return "missing" end
    local ok, v = pcall(UnitPower, "player", 0)
    if not ok then return "error" end
    if issecretvalue and issecretvalue(v) then return "secret" end
    if v == nil then return "nil" end
    return v
end
T.rawMana = rawMana

local function record(source, value, up)
    -- Only while /es manatest record is on (v0.27.0: we know the answer now).
    if not T.recording then return end
    local rec = anyManaTotem()
    local db = ns.db()
    db.manaLog = db.manaLog or {}
    local L = db.manaLog
    L[#L + 1] = {
        t = math.floor((GetTime() - (rec and rec.start or 0)) * 100 + 0.5) / 100,
        src = source, mana = value, up = up,
        combat = InCombatLockdown and InCombatLockdown() and true or nil,
    }
    while #L > 150 do table.remove(L, 1) end
end
T.record = record

local function onPower(unit, powerType, source)
    if unit ~= "player" then return end
    if powerType and ns.clean(powerType) and ns.clean(powerType) ~= "MANA" then return end
    local now = mana()
    local t = GetTime()
    if anyManaTotem() then
        local raw = rawMana()
        record(source or "event " .. tostring(ns.clean(powerType) or "?"), raw,
            (type(raw) == "number" and lastMana) and (raw - lastMana) or nil)
    end
    if not now then
        -- The game hides your mana right now (combat): we can't see ticks.
        for _, rec in pairs(active) do if rec.isMana then rec.manaHidden = true end end
        lastMana = nil
        return
    end
    local before, beforeAt = lastMana, lastManaAt
    lastMana, lastManaAt = now, t
    if not before then return end
    local up = now - before
    if up <= 0 then return end
    local regen = regenPerSec()
    local dt = beforeAt and (t - beforeAt) or 2
    local full = maxMana()
    for _, rec in pairs(active) do
        if rec.perTick and rec.perTick > 0 and not rec.tickByBuff then
            local gap = rec.lastTickAt and (t - rec.lastTickAt) or math.huge
            local minGap = (rec.interval or 2) * 0.6
            local extra
            for _, guess in ipairs({ 0, regen * 2, regen * math.min(dt, 2) }) do
                if looksLikeTick(up - guess, rec.perTick) then extra = up - guess break end
            end
            -- The last tick can top you up to full mana, then it's smaller.
            local toppedUp = not extra and full and now >= full and up < rec.perTick * 1.3
            if (extra or toppedUp) and gap >= minGap then
                rec.ticks = rec.ticks + 1
                rec.gained = rec.gained + (extra or up)
                rec.lastTickAt = t
                if extra then rec.seenPerTick = math.floor(extra + 0.5) end
                note(("%s tick %d: +%d mana (regen guess %.1f/sec)"):format(rec.name, rec.ticks, up, regen))
            else
                note(("mana +%d: not a %s tick (wanted about %d extra, regen %.1f/sec%s)"):format(
                    up, rec.name, rec.perTick, regen, gap < minGap and ", too soon after the last tick" or ""))
            end
        end
    end
end
ns.on("UNIT_POWER_UPDATE", function(u, p) onPower(u, p, "UNIT_POWER_UPDATE") end)
ns.on("UNIT_POWER_FREQUENT", function(u, p) onPower(u, p, "UNIT_POWER_FREQUENT") end)
T.onPower = onPower

---------------------------------------------------------------------------
-- Stopwatch: runs only while a totem is down. Ends totems that ran out,
-- checks for the Mana Spring buff, and moves the bars in the window.
---------------------------------------------------------------------------

local ticker = CreateFrame("Frame")
T.ticker = ticker   -- so the test file can run it by hand
local acc, step = 0, 0.1
local function onUpdate(_, elapsed)
    acc = acc + (elapsed or step)
    if acc < step then return end
    local dt = acc
    acc = 0
    local now = GetTime()
    local any = false
    local full = maxMana()
    local cur = mana()
    -- Backup for missing events: if your mana changed and no event told us,
    -- count it here (same rules as above).
    if cur and lastMana and cur ~= lastMana and anyManaTotem() then onPower("player", nil, "poll") end
    if cur and not lastMana then lastMana, lastManaAt = cur, now end
    for el, rec in pairs(active) do
        any = true
        local age = now - rec.start
        -- 4. Is this totem's buff on you? (Only totems that give a buff.)
        local aura, aurasHidden = false, false
        if rec.buffKind then
            aura = findBuff(rec)
            if aura then rec.auraSec = (rec.auraSec or 0) + dt; rec.auraSeen = true end
            -- Can the addon see buffs right now? (Forever can hide them in combat.)
            aurasHidden = C_Secrets and C_Secrets.ShouldAurasBeSecret and ns.clean(ns.try(C_Secrets.ShouldAurasBeSecret)) or false
            if aurasHidden and not aura then rec.auraHiddenSec = (rec.auraHiddenSec or 0) + dt end
            rec.buffChecked = (rec.buffChecked or 0) + dt
        end
        if rec.perTick then
            -- v0.27.0: count ticks from the buff. Forever hides your mana
            -- number from addons (Angel's /es manatest: UnitPower is secret,
            -- even out of combat), but it does show a "Mana Spring" buff
            -- while you're in the totem's range. The totem gives mana every
            -- 2 sec after it lands: at each of those moments, if the buff is
            -- on you, that's one tick you got.
            local every = rec.interval or 2
            local pulse = math.floor(age / every)
            rec.pulse = rec.pulse or 0
            if pulse > rec.pulse then
                for _ = rec.pulse + 1, pulse do
                    if aura then
                        rec.ticks = rec.ticks + 1
                        rec.gained = rec.gained + rec.perTick
                        rec.tickByBuff = true
                    elseif aurasHidden then
                        rec.missedHidden = (rec.missedHidden or 0) + 1
                    end
                end
                rec.pulse = pulse
            end
            if full and cur and cur >= full then rec.fullSec = rec.fullSec + dt end
            if not cur then rec.hiddenSec = rec.hiddenSec + dt end
        end
        if rec.duration and age >= rec.duration + 0.5 then
            finish(el, "ranout")
        elseif not rec.duration and age > 600 then
            finish(el, "gone")   -- safety: never keep one forever
        end
    end
    if T.onTick then pcall(T.onTick) end
    for _, fn in ipairs(T.tickFns) do pcall(fn) end
    if not any then ticker:SetScript("OnUpdate", nil) end
end

-- Anything that wants to move with the stopwatch (the Totems tab, the
-- small Totem mode window) adds itself here: T.OnTick(function() ... end).
T.tickFns = {}
function T.OnTick(fn) table.insert(T.tickFns, fn) end

function T.EnsureTicker()
    ticker:SetScript("OnUpdate", onUpdate)
end

---------------------------------------------------------------------------
-- For the window
---------------------------------------------------------------------------

-- The totem down right now for an element, with time used and time left.
function T.Active(el)
    local rec = active[el]
    if not rec then return nil end
    local age = GetTime() - rec.start
    return rec, age, rec.duration and math.max(0, rec.duration - age) or nil
end

-- Averages over the saved drops of one totem (nil if none yet).
function T.Summary(key)
    local list = log(key)
    if #list == 0 then return nil end
    local s = { n = #list, lived = 0, full = 0, paidTime = 0, paidTicks = 0, withPayoff = 0,
                ticks = 0, gained = 0, spent = 0, tickDrops = 0, reasons = {}, list = list }
    s.buffSec, s.buffLived, s.buffDrops = 0, 0, 0
    for _, r in ipairs(list) do
        s.lived = s.lived + (r.lived or 0)
        -- Buff time: only drops where we looked for the buff (v0.28.0, or
        -- Mana Spring since v0.13 which always looked).
        if r.buffChecked or r.auraSeen or (r.key == "MST" and r.auraSec) then
            s.buffDrops = s.buffDrops + 1
            s.buffSec = s.buffSec + (r.auraSec or 0)
            s.buffLived = s.buffLived + (r.lived or 0)
        end
        if r.reason == "ranout" then s.full = s.full + 1 end
        s.reasons[r.reason or "?"] = (s.reasons[r.reason or "?"] or 0) + 1
        if r.payoffTicks then
            s.withPayoff = s.withPayoff + 1
            if r.paidByTime then s.paidTime = s.paidTime + 1 end
            if r.paidByTicks then s.paidTicks = s.paidTicks + 1 end
            s.ticks = s.ticks + (r.ticks or 0)
            s.gained = s.gained + (r.gained or 0)
            s.spent = s.spent + (r.cost or 0)
            if (r.ticks or 0) > 0 then s.tickDrops = s.tickDrops + 1 end
        end
        s.duration = r.duration or s.duration
        s.payoffSec, s.payoffTicks, s.perTick, s.interval, s.cost =
            r.payoffSec or s.payoffSec, r.payoffTicks or s.payoffTicks, r.perTick or s.perTick, r.interval or s.interval, r.cost or s.cost
    end
    s.avgLived = s.lived / s.n
    -- If we never saw a single tick, tick counting probably doesn't work
    -- (hidden mana, always full mana, or ticks merged with normal regen).
    s.ticksWork = s.tickDrops > 0
    return s
end

local function pct(a, b) return b > 0 and math.floor(a / b * 100 + 0.5) or 0 end

-- One short line for the window, like:
-- "12 drops: up 17.3 sec on average (of 22) · paid off 7 of 12 (58%) · +412 mana back for 360 spent"
function T.ShortLine(key)
    local s = T.Summary(key)
    if not s then return nil end
    local f = ns.fmt
    local out = ("%d drop%s: up %s sec on average"):format(s.n, s.n == 1 and "" or "s", f(s.avgLived, 1))
    if s.duration then out = out .. " (of " .. f(s.duration) .. ")" end
    if s.withPayoff > 0 then
        local paid = s.ticksWork and s.paidTicks or s.paidTime
        out = out .. (" · paid off %d of %d (%d%%)"):format(paid, s.withPayoff, pct(paid, s.withPayoff))
        if s.ticksWork then out = out .. (" · +%s mana back for %s spent"):format(f(s.gained), f(s.spent)) end
    else
        out = out .. (" · ran full time %d of %d (%d%%)"):format(s.full, s.n, pct(s.full, s.n))
    end
    return out
end

-- Lines for a tooltip (W.AddMath style: strings, or { left, right } pairs).
function T.TooltipLines(key)
    local s = T.Summary(key)
    if not s then return { "No drops logged yet. Put this totem down and the addon starts its own timer." } end
    local f = ns.fmt
    local L = {}
    L[#L + 1] = { "Drops logged", tostring(s.n) .. (s.n >= T.KEEP and (" (last " .. T.KEEP .. ")") or "") }
    L[#L + 1] = { "Average time it stayed down", f(s.avgLived, 1) .. " sec" .. (s.duration and (" of " .. f(s.duration)) or "") }
    L[#L + 1] = { "Ran its full time", ("%d of %d (%d%%)"):format(s.full, s.n, pct(s.full, s.n)) }
    if s.buffDrops > 0 then
        if s.buffSec > 0 then
            L[#L + 1] = { "You had its buff", ("%d%% of the time (%d drops)"):format(pct(s.buffSec, s.buffLived), s.buffDrops) }
        else
            L[#L + 1] = { "You had its buff", "never seen" }
            L[#L + 1] = "If this stays at never, Forever doesn't show a buff for this totem."
        end
    end
    if s.reasons.recalled then
        L[#L + 1] = { "Picked up with Totemic Recall", ("%d of %d"):format(s.reasons.recalled, s.n) }
    end
    if s.withPayoff > 0 then
        L[#L + 1] = " "
        L[#L + 1] = { "Mana cost", f(s.cost) }
        L[#L + 1] = { "Mana per tick", f(s.perTick, 1) .. (s.interval and (" every " .. f(s.interval, 1) .. " sec") or " (tooltip didn't say how often)") }
        L[#L + 1] = { "Pays off after", ("%d ticks%s"):format(s.payoffTicks, s.payoffSec and (" = " .. f(s.payoffSec, 1) .. " sec") or "") }
        L[#L + 1] = { "Stayed down long enough", ("%d of %d (%d%%)"):format(s.paidTime, s.withPayoff, pct(s.paidTime, s.withPayoff)) }
        if s.ticksWork then
            L[#L + 1] = { "You really got enough ticks", ("%d of %d (%d%%)"):format(s.paidTicks, s.withPayoff, pct(s.paidTicks, s.withPayoff)) }
            L[#L + 1] = { "Mana back / mana spent", f(s.gained) .. " / " .. f(s.spent) }
            L[#L + 1] = "Fewer ticks than time means you were out of range, or the game hid your buffs in combat."
        else
            L[#L + 1] = "|cffff8000No ticks counted yet.|r Ticks are counted from the Mana Spring buff on you (from v0.27.0). Older drops show 0 because Forever hides your mana number from addons."
        end
    end
    L[#L + 1] = " "
    L[#L + 1] = "Last drops (newest first):"
    for i = #s.list, math.max(1, #s.list - 7), -1 do
        local r = s.list[i]
        local right = f(r.lived or 0, 1) .. " sec"
        if (r.buffChecked or r.auraSeen) and (r.lived or 0) > 0 then
            right = right .. (" · buff %d%%"):format(pct(r.auraSec or 0, r.lived))
        end
        if r.payoffTicks then
            right = right .. (" · %d ticks"):format(r.ticks or 0)
            local paid = (s.ticksWork and r.paidByTicks) or (not s.ticksWork and r.paidByTime)
            right = right .. (paid and " |cff1eff00paid|r" or " |cffff4a3anot paid|r")
        end
        L[#L + 1] = { T.REASONS[r.reason] or tostring(r.reason), right }
    end
    return L
end

function T.Clear(key)
    local db = ns.db()
    if key then (db.totemLog or {})[key] = nil else db.totemLog = {} end
    ns.refresh("totemlog")
end

-- /es manatest: what can the addon see of your mana right now?
function T.ManaTest(arg)
    local db = ns.db()
    if arg == "clear" then db.manaLog = {} ns.say("mana log cleared.") return end
    if arg == "record" then
        T.recording = not T.recording
        ns.say("mana recorder " .. (T.recording and "on (until /reload)." or "off."))
        return
    end
    local function show(label, fn, ...)
        if type(fn) ~= "function" then return label .. ": missing" end
        local ok, v = pcall(fn, ...)
        if not ok then return label .. ": error" end
        if issecretvalue and issecretvalue(v) then return label .. ": secret" end
        return label .. ": " .. tostring(v)
    end
    local S = C_Secrets or {}
    local lines = {
        show("UnitPower", UnitPower, "player", 0),
        show("UnitPowerMax", UnitPowerMax, "player", 0),
        show("UnitPowerMissing", UnitPowerMissing, "player", 0),
        show("ShouldUnitPowerBeSecret", S.ShouldUnitPowerBeSecret, "player", 0),
        show("in combat", InCombatLockdown),
        show("regen", GetManaRegen),
    }
    db.manaProbe = { when = time and time() or nil, lines = lines }
    ns.say("mana test: " .. table.concat(lines, ", "))
    local L = db.manaLog or {}
    ns.say(("mana log: %d changes saved while a Mana Spring was down (newest last):"):format(#L))
    for i = math.max(1, #L - 14), #L do
        local e = L[i]
        ns.say(("  %.1fs %s mana %s%s%s"):format(e.t or 0, tostring(e.src), tostring(e.mana),
            e.up and (" (+" .. e.up .. ")") or "", e.combat and " combat" or ""))
    end
end

function T.Slash(arg)
    if arg == "clear" then
        T.Clear()
        ns.say("totem log cleared.")
        return
    end
    T.debug = not T.debug
    ns.say("totem test mode " .. (T.debug and "|cff1eff00on|r. Drop a totem and watch the chat. Type /es totemtest again to stop." or "|cffff4a3aoff|r."))
    if T.debug then
        ns.say("  totem timer (GetTotemInfo): " .. (type(GetTotemInfo) == "function" and "found" or "|cffff4a3amissing|r")
            .. ", buff check: " .. ((C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) and "found" or "|cffff4a3amissing|r")
            .. ", mana now: " .. tostring(mana() or "hidden"))
    end
end
