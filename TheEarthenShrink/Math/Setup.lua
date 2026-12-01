-- The Earthen Shrink: best weapon buff + totem setup
--
-- Angel's question: "If I run around the world with Rockbiter, Windfury or
-- Flametongue Weapon, which one adds the most to my damage?"
--
-- So this ONLY counts what the weapon buff and the Air/Fire buff totem
-- change:
--   * your auto-attack swings (and the extra attacks Windfury gives you)
--   * Stormstrike's weapon hit (switch, on by default). Stormstrike hits
--     with your weapon, so Rockbiter's attack power makes it bigger, and
--     (🔶 Classic rule, not tested in Forever) Flametongue fire and
--     Windfury can go off on it like on a swing.
--   * Searing Totem (switch, OFF by default). It does the same damage
--     whatever buff you use, but Flametongue Totem takes the Fire spot, so
--     it only fits next to Windfury Totem or no totem. Solo, it often isn't
--     worth its mana, so it's off unless you switch it on.
--   * More Maelstrom bolts (switch, on by default; needs the Maelstrom
--     Weapon talent). Angel (2026-12-01): Windfury's extra attacks are
--     melee hits too, so each one can give a Maelstrom stack. More stacks
--     = more free, instant Lightning Bolts. We assume you cast the bolt as
--     soon as you have 5 stacks and never waste one. Only the EXTRA bolts
--     that the buff/totem's extra attacks give are counted, not the bolts
--     your normal swings give (those are the same with any buff).
-- Earth Shock, Flame Shock, Lightning Shield and your normal Lightning
-- Bolts are NOT counted: they do the same damage whichever buff you pick.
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

-- The switches. Stormstrike on unless switched off, Searing off unless on.
function SU.CountStrike() return db().setupStrike ~= false end
function SU.CountSearing() return db().setupSearing == true end
function SU.CountMaelstrom() return db().setupMaelstrom ~= false end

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

-- Runs every weapon buff × totem choice. q = a profile (your real one).
-- Returns:
--   rows = list: first "none" (no weapon buff), then RB, FT, FB, WF
--          { buff = key or "none", buffName, rank, reason, cells = { none = cell, WFT = cell, FTT = cell } }
--          cell = { dps, swing, strike, searing, maelstrom, extraHits, burst = M.Burst result, calc }
--          maelstrom = DPS from the extra free bolts, extraHits = extra
--          attacks that land a second (they're what give the extra stacks)
--   best = { row, choice, cell } (highest steady DPS added, a weapon buff row)
--   why  = { WFT = "...", FTT = "..." } for totems that couldn't be tested
--   info = { strike, strikeWhy, searing, searingWhy, maelstrom, maelstromWhy, flurry }
function SU.Compare(q)
    local IM = ns.ImbueMath
    local rows, why = {}, {}
    local w = q.weapon
    if not (w and w.min and w.speed and w.speed > 0) then return rows, nil, { all = "no weapon found" }, {} end

    local info = {}
    info.strike, info.strikeWhy = SU.Strike(q)
    info.searing, info.searingWhy = SU.Searing(q)
    info.maelstrom, info.maelstromWhy = SU.Maelstrom(q)
    -- Flurry (if you have it) makes you swing more often.
    info.flurry = ns.HitCrit.FlurryFactor(q)
    local swingsPerSec = info.flurry / w.speed
    local strikeRate = info.strike and info.strike.rate or 0

    IM.override = nil
    local ok0 = pcall(IM.Compare, q)
    local ctx0 = IM.lastCtx
    if not (ok0 and ctx0) then return rows, nil, { all = "couldn't work it out" }, info end

    local byKey = {}
    local none = { buff = "none", buffName = "No weapon buff", cells = {} }
    rows[1] = none
    for _, key in ipairs(IM.ORDER) do
        local row = { buff = key, buffName = IM.SHORT[key], rank = ns.SpellData.Best(key, q.level or 1, q), cells = {} }
        rows[#rows + 1] = row
        byKey[key] = row
    end

    -- procs = the extra-attack chances on this setup (Windfury Weapon,
    -- Windfury Totem). Each swing (and Stormstrike, if counted) that lands
    -- can set one off, and each extra attack that lands can give a stack.
    local function cell(gain, choice, burst, calc, procs, land)
        local c = { swing = gain * swingsPerSec, strike = gain * strikeRate, burst = burst, calc = calc }
        c.searing = (choice.key ~= "FTT" and info.searing) and info.searing.dps or 0
        local perHit = 0
        for _, pr in ipairs(procs or {}) do
            if pr.chance then perHit = perHit + land * pr.chance / 100 * (pr.attacks or 1) * land end
        end
        c.extraHits = perHit * (swingsPerSec + strikeRate)
        local mw = info.maelstrom
        c.maelstrom = mw and c.extraHits * mw.chance / 100 / mw.stacks * mw.per or 0
        c.boltsPerMin = mw and c.extraHits * mw.chance / 100 / mw.stacks * 60 or 0
        c.dps = c.swing + c.strike + c.searing + c.maelstrom
        return c
    end

    for _, choice in ipairs(SU.CHOICES) do
        IM.override = choice.flag and { [choice.flag] = true } or nil
        local ok, list = pcall(IM.Compare, q)
        local ctx = IM.lastCtx
        IM.override = nil
        local have = ok and ctx and (choice.key == "none" or (choice.key == "WFT" and ctx.totem) or (choice.key == "FTT" and ctx.ftTotem))
        if not have then
            why[choice.key] = ok and ctx and (choice.key == "WFT" and ctx.totemWhy or ctx.ftTotemWhy) or "couldn't test it"
        else
            local use = choice.key ~= "none" and choice.key or nil
            local totemProcs = (choice.key == "WFT" and ctx.totem) and { ctx.totem } or {}
            -- The totem on its own (no weapon buff).
            none.cells[choice.key] = cell(ctx.base - ctx0.base, choice, IM.Burst(q, ctx, nil, nil, use), nil, totemProcs, ctx.land)
            for _, e in ipairs(list) do
                local row = byKey[e.key]
                if row then
                    row.reason = e.reason
                    if e.calc then
                        local im = IM.Data(e.key, e.rank)
                        local procs = { totemProcs[1] }
                        if e.key == "WF" and im then procs[#procs + 1] = { chance = im.chance, attacks = im.attacks or 2 } end
                        -- e.calc.perSwing is on top of the totem; add the totem's part back.
                        row.cells[choice.key] = cell(e.calc.perSwing + ctx.base - ctx0.base, choice,
                            im and IM.Burst(q, ctx, e.key, im, use), e.calc, procs, ctx.land)
                    end
                end
            end
        end
    end
    -- Put the plain numbers back (Compare remembers its last run).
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
    if cmd == "searing" then
        set.setupSearing = (arg == "on") or (arg ~= "off" and not SU.CountSearing())
        ns.say("Searing Totem in the weapon buff comparison: " .. (SU.CountSearing() and "|cff1eff00on|r" or "off"))
    end
    if cmd == "stormstrike" then
        set.setupStrike = (arg == "on") or (arg ~= "off" and not SU.CountStrike())
        ns.say("Stormstrike hits in the weapon buff comparison: " .. (SU.CountStrike() and "|cff1eff00on|r" or "off"))
    end
    if cmd == "maelstrom" then
        set.setupMaelstrom = (arg == "on") or (arg ~= "off" and not SU.CountMaelstrom())
        ns.say("Extra Maelstrom bolts in the weapon buff comparison: " .. (SU.CountMaelstrom() and "|cff1eff00on|r" or "off"))
    end
    local p = ns.Profile.Player()
    local rows, best, _, info = SU.Compare(p)
    if not best then ns.say("best setup: can't compare yet.") ns.refresh("settings") return end
    ns.say(("best setup (DPS your weapon buff + totem add%s%s%s):"):format(
        SU.CountStrike() and ", Stormstrike hits counted" or "", SU.CountSearing() and ", Searing Totem counted" or "",
        info and info.maelstrom and ", extra Maelstrom bolts counted" or ""))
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
    ns.refresh("settings")
end
