-- The Earthen Shrink: best weapon buff + totem setup
--
-- Angel's question: "If I run around the world with Rockbiter, Windfury or
-- Flametongue Weapon, which one adds the most to my damage?"
--
-- So this ONLY counts what the weapon buff and the Air/Fire buff totem
-- change:
--   * your auto-attack swings (and the extra attacks Windfury gives you)
--   * Stormstrike's weapon hit (always counted). Stormstrike hits
--     with your weapon, so Rockbiter's attack power makes it bigger, and
--     (🔶 Classic rule, not tested in Forever) Flametongue fire and
--     Windfury can go off on it like on a swing.
--   * NOT Searing Totem (Angel, 2026-12-07): it does the same damage
--     whatever buff you use, so it's left out.
--   * More Maelstrom bolts (always counted; needs the Maelstrom
--     Weapon talent). Angel (2026-12-01): Windfury's extra attacks are
--     melee hits too, so each one can give a Maelstrom stack. More stacks
--     = more free, instant Lightning Bolts. We assume you cast the bolt as
--     soon as you have 5 stacks and never waste one. Only the EXTRA bolts
--     that the buff/totem's extra attacks give are counted, not the bolts
--     your normal swings give (those are the same with any buff).
--   * Flurry (if you have it): Windfury's extra attacks can crit too, and
--     every crit starts Flurry, so you swing faster.
--   * Elemental Devastation (if you have it): Earth Shock (about 70% of
--     its cooldowns) and the Maelstrom bolts crit, which gives melee crit.
--     Windfury = more bolts = a bit more melee crit.
-- Earth Shock, Flame Shock, Lightning Shield and your normal Lightning
-- Bolts' own damage is NOT counted: it's the same whichever buff you pick.
--
-- The totem rules (✅ Angel, in game; settled now the game has released):
--   * Windfury Totem stacks with Windfury Weapon (totem = 1 extra attack,
--     weapon = 2), and Flametongue Totem stacks with Flametongue Weapon.
--   * A player only gets ONE of Windfury Totem / Flametongue Totem. The one
--     placed last (by anyone) replaces the other. So three choices:
--     no totem, Windfury Totem, Flametongue Totem.
--
-- For every buff × totem we work out:
--   dps   = steady damage added (the average over many swings), measured
--           from the same start: no weapon buff and no totem.
--   burst = one lucky swing (Math/Imbues.lua, M.Burst): "good" and "best".
--
-- C# comparison: a static class with one method that loops over two lists
-- (buffs × choices) and returns the results in a table.

local _, ns = ...
local SU = {}
ns.Setup = SU

local f = function(...) return ns.fmt(...) end
local function db() return ns.db() end

-- The three choices (= the three number columns on the Weapon Buffs tab).
SU.CHOICES = {
    { key = "none", name = "No totem" },
    { key = "WFT",  flag = "wfTotem", name = "Windfury Totem" },
    { key = "FTT",  flag = "ftTotem", name = "Flametongue Totem" },
}

-- No switches any more (Angel, 2026-12-07, v0.37.0): Stormstrike's weapon
-- hit and the extra Maelstrom bolts are always counted (you press
-- Stormstrike on cooldown), and Searing Totem never is (it does the same
-- damage with any weapon buff). Old saved settings are just ignored.
function SU.CountStrike() return true end
function SU.CountSearing() return false end
function SU.CountMaelstrom() return true end

-- Maelstrom Weapon: { chance, stacks, per = one bolt's damage, ... } or nil + why.
function SU.Maelstrom(q)
    if not SU.CountMaelstrom() then return nil, "switched off" end
    return ns.Rotation.MaelstromBolt(q)
end

-- Stormstrike: how many weapon hits it adds per second (nil + why if not).
function SU.Strike(q)
    if not SU.CountStrike() then return nil, "switched off" end
    local rank = ns.SpellData.Best("SS", q.level or 1, q)
    if not rank then return nil, "not learned" end
    local cd = rank.cooldown or ns.Rotation.RULES.strikeCooldown
    return { rate = 1 / cd, cd = cd, rank = rank, cdFromGame = rank.cooldown ~= nil }
end

-- Searing Totem's damage per second (nil + why if not counted).
function SU.Searing(q)
    if not SU.CountSearing() then return nil, "switched off" end
    local dps, rank = ns.TotemMath.SearingDps(q)
    if not dps then return nil, "not learned" end
    return { dps = dps * ns.HitCrit.SpellHitChance(q), rank = rank }
end

-- Elemental Devastation (Angel, 2026-12-01): "Your Critical Strikes with
-- direct damage spells increase your chance to get a Critical Strike with
-- melee attacks by 3/6/9% for 10 sec." The direct damage spells here:
--   * Earth Shock, pressed on about 70% of its cooldowns (SU.ES_SHARE:
--     you hold back a bit to save mana in long fights). Shocks share one
--     cooldown, so Flame/Frost Shock aren't counted on top.
--   * The free Maelstrom bolts (if that switch is on).
-- Windfury gives more bolts, so it gets a little more melee crit, which
-- also means more Flurry.
SU.ES_SHARE = 0.7

-- { pct, dur, points, esPerSec, spellCrit } or nil + why.
function SU.Devastation(q)
    local TM = ns.TalentMods
    if not TM then return nil, "no talent data" end
    local pct, m, n = TM.Special("_devastation", q)
    if not pct or pct <= 0 then return nil, "no Elemental Devastation talent" end
    local es = ns.SpellData.Best("ES", q.level or 1, q)
    local cd = es and (es.cooldown or 6) or nil
    local land = ns.HitCrit.SpellHitChance(q)
    return {
        pct = pct, dur = (m and m.dur) or 10, points = n,
        esPerSec = cd and SU.ES_SHARE / cd or 0, esCd = cd,
        spellCrit = math.min(1, (q.spellCrit or 0) / 100) * land,
    }
end

-- Extra melee crit (in %) from Devastation, for this many bolts a second.
local function devCrit(dev, boltsPerSec)
    if not dev then return 0, 0 end
    local casts = (dev.esPerSec + boltsPerSec) * dev.dur
    local uptime = casts > 0 and (1 - (1 - dev.spellCrit) ^ casts) or 0
    return dev.pct * uptime, uptime
end

-- Strength of Earth Totem (Angel, 2026-12-03): "it's expensive to use,
-- but ideally you'd have it down all the time, and it's important to see
-- how different your damage is without it." So the main tables are worked
-- out WITHOUT it, and a second table shows the same setups WITH it.
-- It matters here because Strength = attack power, and attack power makes
-- Windfury's extra attacks bigger while Rockbiter's bonus stays the same.
--   * The Strength comes from your Strength of Earth tooltip (highest rank
--     for your level), or from the buff itself if it's on you right now.
--   * 🔶 1 Strength = 2 attack power for a Shaman (Classic rule, the same
--     one the Stat Lab uses). Not tested in Forever.
--   * If the totem is down right now, its attack power is already in your
--     stats: we take it out for the "without" numbers.
SU.AP_PER_STR = 2

-- Reads "... by 25." out of Strength of Earth's tooltip.
function SU.EarthStr(desc)
    if type(desc) ~= "string" then return nil end
    local low = desc:lower()
    return tonumber(low:match("strength[^%.]- by (%d+)")) or tonumber(low:match("%+(%d+) strength"))
end

-- { str, ap, rank, active, fromBuff } or nil + why.
-- q.earthActive (true/false) can be set by a caller; for you it's read
-- from your buffs, for an inspected player it's "no" (their attack power
-- is worked out from gear, so it has no totem in it).
function SU.Earth(q)
    local rank = ns.SpellData.Best("SOE", q.level or 1, q)
    local str = rank and SU.EarthStr(rank.desc)
    local active, fromBuff = q.earthActive, false
    if active == nil and q.source ~= "inspect" and q.source ~= "sim" and ns.BuffMath then
        local ok, list = pcall(ns.BuffMath.Read)
        if ok and type(list) == "table" then
            for _, b in ipairs(list) do
                if type(b.name) == "string" and b.name:find("^Strength of Earth") then
                    active = true
                    if b.flat and b.flat.str then str, fromBuff = b.flat.str, true end
                end
            end
        end
    end
    if not rank and not fromBuff then return nil, "Strength of Earth Totem isn't available at this level" end
    if not str then return nil, "couldn't read the Strength of Earth tooltip" end
    return { str = str, ap = str * SU.AP_PER_STR, rank = rank, active = active and true or false, fromBuff = fromBuff }
end

-- A copy of q with Strength of Earth on (on = true) or off (on = false).
-- Returns the copy and the attack power it added (or took away).
function SU.WithEarth(q, on, earth)
    earth = earth or SU.Earth(q)
    if not earth then return q, 0 end
    local delta = 0
    if on and not earth.active then delta = earth.ap end
    if not on and earth.active then delta = -earth.ap end
    if delta == 0 then return q, 0 end
    return setmetatable({ ap = math.max(0, (q.ap or 0) + delta) }, { __index = q }), delta
end

-- Runs every weapon buff × totem choice. q = a profile (your real one).
-- Returns:
--   rows = list: first "none" (no weapon buff), then RB, FT, FB, WF
--          { buff = key or "none", buffName, rank, reason, cells = { none = cell, WFT = cell, FTT = cell } }
--          cell = { dps, swing, strike, searing, maelstrom, extraHits, boltsPerMin,
--                   flurry (speed factor), flurryUp, devCrit, crit, burst = M.Burst result, calc }
--          swing = what your auto attacks gain (bigger hits AND, with
--          Flurry/Devastation, more of them). maelstrom = DPS from the
--          extra free bolts. extraHits = extra attacks that land a second.
--   best = { row, choice, cell } (highest steady DPS added, a weapon buff row)
--   why  = { WFT = "...", FTT = "..." } for totems that couldn't be tested
--   info = { strike, strikeWhy, searing, searingWhy, maelstrom, maelstromWhy,
--            dev, devWhy, base = the no buff/no totem cell's numbers }
--
-- Every cell is worked out on its own, because Windfury changes how often
-- you crit (Devastation) and how fast you swing (Flurry):
--   1. start from your melee crit
--   2. swing speed with Flurry (crits from swings AND extra attacks)
--   3. melee hits a second -> Maelstrom bolts a second
--   4. bolts + Earth Shock -> Devastation -> more melee crit -> back to 2
-- Three rounds is plenty (the numbers stop moving).
function SU.Compare(q)
    local IM, H = ns.ImbueMath, ns.HitCrit
    local rows, why = {}, {}
    local w = q.weapon
    if not (w and w.min and w.speed and w.speed > 0) then return rows, nil, { all = "no weapon found" }, {} end

    local info = {}
    info.strike, info.strikeWhy = SU.Strike(q)
    info.searing, info.searingWhy = SU.Searing(q)
    info.maelstrom, info.maelstromWhy = SU.Maelstrom(q)
    info.dev, info.devWhy = SU.Devastation(q)
    local strikeRate = info.strike and info.strike.rate or 0
    local mw, dev = info.maelstrom, info.dev
    local crit0 = q.meleeCrit or 0

    -- One IM.Compare run at a given melee crit with a totem (flag) on.
    -- Returns ok, list, ctx.
    local function runAt(critPct, flag)
        local qc = setmetatable({ meleeCrit = critPct }, { __index = q })
        IM.override = flag and { [flag] = true } or nil
        local ok, list = pcall(IM.Compare, qc)
        local ctx = IM.lastCtx
        IM.override = nil
        return ok and ctx and true or false, list, ctx, qc
    end

    -- The whole cell, worked out round by round (see above).
    -- key = weapon buff key or nil, choice = SU.CHOICES entry.
    local function solve(key, choice)
        local extra, last = 0, nil
        for _ = 1, 3 do
            local ok, list, ctx, qc = runAt(crit0 + extra, choice.flag)
            if not ok then return nil end
            local e
            if key then for _, x in ipairs(list) do if x.key == key then e = x end end end
            if key and not (e and e.calc) then return nil, e end
            local procs = {}
            if choice.key == "WFT" and ctx.totem then
                procs[#procs + 1] = setmetatable({ isTotem = true }, { __index = ctx.totem })
            end
            local im = e and IM.Data(e.key, e.rank)
            if key == "WF" and im then procs[#procs + 1] = { chance = im.chance, attacks = im.attacks or 2 } end
            local fl, _, up = H.FlurryFactorWith(qc, crit0 + extra, procs, ctx.land)
            local sps = fl / w.speed
            -- v0.44.0: Windfury Totem's extra attack gives NO Maelstrom
            -- stack (Forever combat logs, WoWSims evidence note EV-0009).
            -- Windfury Weapon's do. So two counts: all extra hits (for the
            -- table) and the ones that can give a stack.
            local perHit, perHitMW = 0, 0
            for _, pr in ipairs(procs) do
                if pr.chance then
                    local n = ctx.land * pr.chance / 100 * (pr.attacks or 1) * ctx.land
                    perHit = perHit + n
                    if not pr.isTotem then perHitMW = perHitMW + n end
                end
            end
            local hits = (sps + strikeRate) * ctx.land
            local extraHits = perHit * (sps + strikeRate)
            local bolts = mw and (hits + perHitMW * (sps + strikeRate)) * mw.chance / 100 / mw.stacks or 0
            last = {
                ctx = ctx, e = e, im = im, qc = qc, procs = procs,
                perSwing = ctx.base + (e and e.calc.perSwing or 0),
                sps = sps, flurry = fl, flurryUp = up, extraHits = extraHits,
                bolts = bolts, crit = crit0 + extra, devCrit = extra,
            }
            local nextExtra = devCrit(dev, bolts)
            if math.abs(nextExtra - extra) < 1e-4 then break end
            extra = nextExtra
        end
        return last
    end

    -- The starting point: no weapon buff, no totem.
    local b0 = solve(nil, SU.CHOICES[1])
    if not b0 then return rows, nil, { all = "couldn't work it out" }, info end
    info.base = b0
    info.flurry = b0.flurry

    local byKey = {}
    local none = { buff = "none", buffName = "No weapon buff", cells = {} }
    rows[1] = none
    for _, key in ipairs(IM.ORDER) do
        local row = { buff = key, buffName = IM.SHORT[key], rank = ns.SpellData.Best(key, q.level or 1, q), cells = {} }
        rows[#rows + 1] = row
        byKey[key] = row
    end

    local function cell(r, choice, burst)
        local c = { burst = burst, calc = r.e and r.e.calc, flurry = r.flurry, flurryUp = r.flurryUp,
            devCrit = r.devCrit, crit = r.crit, extraHits = r.extraHits }
        c.swing = r.perSwing * r.sps - b0.perSwing * b0.sps
        c.strike = (r.perSwing - b0.perSwing) * strikeRate
        c.searing = (choice.key ~= "FTT" and info.searing) and info.searing.dps or 0
        c.boltsPerMin = (r.bolts - b0.bolts) * 60
        c.maelstrom = mw and (r.bolts - b0.bolts) * mw.per or 0
        c.dps = c.swing + c.strike + c.searing + c.maelstrom
        return c
    end

    for _, choice in ipairs(SU.CHOICES) do
        local ok, list, ctx = runAt(crit0, choice.flag)
        local have = ok and (choice.key == "none" or (choice.key == "WFT" and ctx.totem) or (choice.key == "FTT" and ctx.ftTotem))
        if not have then
            why[choice.key] = ok and (choice.key == "WFT" and ctx.totemWhy or ctx.ftTotemWhy) or "couldn't test it"
        else
            local use = choice.key ~= "none" and choice.key or nil
            -- The totem on its own (no weapon buff).
            local r = solve(nil, choice)
            if r then none.cells[choice.key] = cell(r, choice, IM.Burst(r.qc, r.ctx, nil, nil, use)) end
            for _, e in ipairs(list) do
                local row = byKey[e.key]
                if row then
                    row.reason = e.reason
                    if e.calc then
                        local rr = solve(e.key, choice)
                        if rr then
                            row.cells[choice.key] = cell(rr, choice, rr.im and IM.Burst(rr.qc, rr.ctx, e.key, rr.im, use))
                        end
                    end
                end
            end
        end
    end
    -- Put the plain numbers back (Compare remembers its last run).
    IM.override = nil
    pcall(IM.Compare, q)

    local best
    for i = 2, #rows do
        local row = rows[i]
        for _, choice in ipairs(SU.CHOICES) do
            local c = row.cells[choice.key]
            if c and (not best or c.dps > best.cell.dps) then best = { row = row, choice = choice, cell = c } end
        end
    end
    return rows, best, why, info
end

-- Both ways: without Strength of Earth (the main tables) and with it.
-- Returns {
--   without = { rows, best, why, info },
--   with    = { rows, best, why, info } or nil (no Strength of Earth),
--   earth   = SU.Earth result or nil, earthWhy, delta = AP taken out for
--             "without" (negative if the totem is down right now) }
function SU.CompareEarth(q)
    local earth, earthWhy = SU.Earth(q)
    local out = { earth = earth, earthWhy = earthWhy }
    local q0, d0 = SU.WithEarth(q, false, earth)
    local r, b, w, i = SU.Compare(q0)
    out.without = { rows = r, best = b, why = w, info = i }
    out.delta = d0
    if earth then
        local q1 = SU.WithEarth(q, true, earth)
        local r1, b1, w1, i1 = SU.Compare(q1)
        out.with = { rows = r1, best = b1, why = w1, info = i1 }
    end
    -- Leave the plain numbers (your stats as they are now) in IM.lastCtx.
    pcall(ns.ImbueMath.Compare, q)
    return out
end

-- The same cell in the other table: rows match by buff, cells by choice.
function SU.Cell(set, buff, choiceKey)
    if not set then return nil end
    for _, row in ipairs(set.rows or {}) do
        if row.buff == buff then return row.cells[choiceKey] end
    end
end

-- What it takes to change the best weapon buff (Angel, 2026-12-07):
-- "how much attack power, gaining or losing, would change the best buff,
-- and what that new best would be", and the same for spell power (more
-- spell power makes Flametongue's fire bigger).
--
-- How: run the same comparison again with more (or less) attack power or
-- spell power. Take bigger and bigger steps (25, 50, 100 ... 1600) until a
-- different weapon buff wins, then halve the gap until it's within 1 point
-- (at most 12 times). Nothing changes your real stats: each try is a copy.
--
-- C# comparison: a binary search, like Array.BinarySearch, but the "array"
-- is the comparison run at each amount of attack power.
SU.TIP_STEPS = { 25, 50, 100, 200, 400, 800, 1600 }
SU.TIP_HALVINGS = 12   -- stops early once it's within 1 point

-- A copy of q with d more attack power or spell power (never below 0).
function SU.Shifted(q, stat, d)
    if stat == "ap" then
        return setmetatable({ ap = math.max(0, (q.ap or 0) + d) }, { __index = q })
    end
    local sp = {}
    for school, v in pairs(q.sp or {}) do sp[school] = math.max(0, (tonumber(v) or 0) + d) end
    return setmetatable({ sp = sp }, { __index = q })
end

-- Your amount of the stat right now.
function SU.StatNow(q, stat)
    if stat == "ap" then return q.ap or 0 end
    local sp = q.sp or {}
    return sp.Nature or sp.Fire or 0
end

local function bestAt(q, stat, d)
    local ok, _, best = pcall(SU.Compare, SU.Shifted(q, stat, d))
    return ok and best or nil
end

-- Looks one way (dir = 1 more, -1 less). Returns { delta, best } or nil
-- if the best buff stays the same all the way.
local function search(q, stat, dir, buff)
    local now = SU.StatNow(q, stat)
    local prev = 0
    for _, step in ipairs(SU.TIP_STEPS) do
        local d = dir * step
        if dir < 0 and now + d < 0 then d = -now end
        if d == prev then break end
        local b = bestAt(q, stat, d)
        if b and b.row.buff ~= buff then
            local lo, hi, hiBest = prev, d, b
            for _ = 1, SU.TIP_HALVINGS do
                if math.abs(hi - lo) <= 1 then break end
                local mid = (lo + hi) / 2
                local bm = bestAt(q, stat, mid)
                if bm and bm.row.buff ~= buff then hi, hiBest = mid, bm else lo = mid end
            end
            -- Round away from zero, so the amount really is enough.
            local n = dir > 0 and math.ceil(hi) or -math.ceil(-hi)
            return { delta = n, best = hiBest }
        end
        prev = d
        if dir < 0 and now + d <= 0 then break end
    end
    return nil
end

-- Returns {
--   best = the best now (from SU.Compare),
--   ap = { now, up = { delta, best } or nil, down = ... },
--   sp = { now, up = ..., down = ... },
--   max = the biggest step looked at (1600) }
-- or nil if nothing could be compared. q = the profile the tab shows
-- (Strength of Earth down). Remembers the last answer for the same stats,
-- because it runs the comparison about 30 to 60 times.
local cache = {}
function SU.Tipping(q)
    local _, best = SU.Compare(q)
    if not best then return nil end
    local w = q.weapon or {}
    local sp = q.sp or {}
    local key = table.concat({ tostring(q.level), tostring(q.ap), tostring(sp.Nature), tostring(sp.Fire), tostring(sp.Frost),
        tostring(q.meleeCrit), tostring(q.spellCrit), tostring(q.hit), tostring(w.min), tostring(w.max), tostring(w.speed),
        best.row.buff, best.choice.key, ("%.2f"):format(best.cell.dps) }, "|")
    if cache.key == key and cache.value then return cache.value end
    local buff = best.row.buff
    local out = { best = best, max = SU.TIP_STEPS[#SU.TIP_STEPS] }
    for _, stat in ipairs({ "ap", "sp" }) do
        out[stat] = { now = SU.StatNow(q, stat), up = search(q, stat, 1, buff), down = search(q, stat, -1, buff) }
    end
    -- Put the plain numbers back (Compare remembers its last run).
    ns.ImbueMath.override = nil
    pcall(ns.ImbueMath.Compare, q)
    cache.key, cache.value = key, out
    return out
end

-- The Weapon Buffs tab's answer, for the Stat Lab (Angel, 2026-12-07:
-- "they should always agree"). Same math as the tab: your real stats, every
-- weapon buff with every Air/Fire buff totem, Strength of Earth down.
-- p = your real profile (ns.Profile.Player()).
-- Returns nil (no weapon / nothing learned) or {
--   best   = { buff, name, totem, totemName, dps, short },
--   byBuff = { WF = { buff, name, totem, totemName, dps, short }, RB = ..., ... }
--            (each buff with ITS best totem),
--   order  = buff keys, best first,
--   earthDown = true if Strength of Earth was counted as down }
-- totem = "WFT", "FTT" or "none". Remembered for the same stats (the tab
-- and the Stat Lab both ask on every redraw).
SU.BEST_KEEP = 10   -- seconds a remembered answer stays good
local bestCache = {}
function SU.BestSetup(p)
    local w = p.weapon or {}
    local sp = p.sp or {}
    local TM = ns.TalentMods
    local key = table.concat({ tostring(p.level), tostring(p.ap), tostring(sp.Nature), tostring(sp.Fire), tostring(sp.Frost),
        tostring(p.meleeCrit), tostring(p.spellCrit), tostring(p.hit), tostring(w.min), tostring(w.max), tostring(w.speed),
        tostring(p.imbueNow), tostring(p.target), tostring(TM and TM.cache) }, "|")
    local now = GetTime and ns.try(GetTime) or 0
    if bestCache.key == key and bestCache.at and now - bestCache.at < SU.BEST_KEEP then return bestCache.value end
    local prevOverride = ns.ImbueMath.override
    local ok, both = pcall(SU.CompareEarth, p)
    ns.ImbueMath.override = prevOverride
    local out
    local set = ok and (both.with or both.without)
    if set and set.best then
        local short = { none = "", WFT = " + WF Totem", FTT = " + FT Totem" }
        local function entry(row, choice, cell)
            return { buff = row.buff, name = row.buffName, totem = choice.key, totemName = choice.key ~= "none" and choice.name or nil,
                dps = cell.dps, short = row.buffName .. short[choice.key] }
        end
        out = { byBuff = {}, order = {}, earthDown = both.with ~= nil }
        for i = 2, #set.rows do
            local row = set.rows[i]
            local top
            for _, choice in ipairs(SU.CHOICES) do
                local c = row.cells[choice.key]
                if c and (not top or c.dps > top.dps) then top = entry(row, choice, c) end
            end
            if top then out.byBuff[row.buff] = top; out.order[#out.order + 1] = row.buff end
        end
        table.sort(out.order, function(a, b) return out.byBuff[a].dps > out.byBuff[b].dps end)
        out.best = entry(set.best.row, set.best.choice, set.best.cell)
    end
    bestCache.key, bestCache.at, bestCache.value = key, now, out
    return out
end
function SU.ResetBest() bestCache.key = nil end

-- "Windfury Weapon + Windfury Totem + Searing Totem"
function SU.Label(row, choice, cell)
    local t = row.buff == "none" and "No weapon buff" or (row.buffName .. " Weapon")
    if choice.key ~= "none" then
        local name = choice.name
        for _, c in ipairs(SU.CHOICES) do if c.key == choice.key then name = c.name end end
        t = t .. " + " .. name
    end
    if cell and cell.searing and cell.searing > 0 then t = t .. " + Searing Totem" end
    return t
end

-- Short text for the chip at the top: "Windfury + WF Totem"
function SU.Short(best)
    if not best then return nil end
    local t = { none = "", WFT = " + WF Totem", FTT = " + FT Totem" }
    return best.row.buffName .. t[best.choice.key]
end

-- "about 1 in 25 swings"
function SU.OneIn(chance)
    if not chance or chance <= 0 then return "never" end
    local n = 1 / chance
    if n < 1.5 then return "almost every swing" end
    if n >= 100000 then return "less than 1 in 100,000 swings" end
    if n >= 1000 then return ("about 1 in %s swings"):format(f(math.floor(n / 100 + 0.5) * 100)) end
    return ("about 1 in %s swings"):format(f(n))
end

---------------------------------------------------------------------------
-- /es setup (chat), /es searing, /es stormstrike, /es maelstrom, /es aoe N
---------------------------------------------------------------------------
function SU.Slash(msg)
    local cmd, arg = msg:match("^(%a+)%s*(.-)$")
    local n = tonumber(arg)
    local set = db()
    if cmd == "aoe" and n then ns.SpellMath.SetEnemies(n) end
    if cmd == "groupmelee" then ns.say("Party melee isn't counted any more: only your own damage is.") end
    if cmd == "searing" or cmd == "stormstrike" or cmd == "maelstrom" then
        ns.say("That switch is gone (v0.37.0): Stormstrike's weapon hit and the extra Maelstrom bolts are always counted, Searing Totem never is (it does the same damage with any weapon buff).")
    end
    local p = ns.Profile.Player()
    local both = SU.CompareEarth(p)
    local main = both.with or both.without
    local rows, best = main.rows, main.best
    if not best then ns.say("best setup: can't compare yet.") ns.refresh("settings") return end
    ns.say(("best setup%s (DPS your weapon buff + totem add, Stormstrike hits and extra Maelstrom bolts counted):"):format(
        both.with and ", with Strength of Earth down" or ""))
    local all = {}
    for i = 2, #rows do
        local row = rows[i]
        for _, choice in ipairs(SU.CHOICES) do
            local cell = row.cells[choice.key]
            if cell then all[#all + 1] = { label = SU.Label(row, choice, cell), cell = cell } end
        end
    end
    table.sort(all, function(a, b) return a.cell.dps > b.cell.dps end)
    for i = 1, math.min(5, #all) do
        local c = all[i].cell
        ns.say(("  %d. %s: +%s DPS · burst %s good, %s best"):format(i, all[i].label, f(c.dps, 1),
            c.burst and f(c.burst.good) or "-", c.burst and f(c.burst.best) or "-"))
    end
    local e, ob = both.earth, both.with and both.without.best
    if e and ob then
        ns.say(("without Strength of Earth (earth slot free, -%s AP): best is %s, +%s DPS."):format(
            f(e.ap), SU.Label(ob.row, ob.choice, ob.cell), f(ob.cell.dps, 1)))
    elseif both.earthWhy then
        ns.say("Strength of Earth: " .. both.earthWhy)
    end
    ns.refresh("settings")
end
