-- The Earthen Shrink: weapon buff (imbue) math
--
-- How it works (Angel's idea): pretend you swing your main-hand weapon 50
-- times with your real attack power, weapon and crit. Work out the damage
-- with no weapon buff, then with each buff, and see which adds the most.
--
-- We use the AVERAGE of those 50 swings (for example: 20% Windfury chance on
-- 50 swings = 10 procs). A random roll would give a different answer every
-- time you open the window, so the average is fairer for comparing.
--
-- The buff numbers (attack power, fire damage, proc chance) come from the
-- game's own tooltip. Rules marked 🔶 are old Classic rules, not yet
-- tested in Forever.

local _, ns = ...
local M = {}
ns.ImbueMath = M

M.RULES = {
    apPerDps = 14,          -- 🔶 14 attack power = +1 weapon DPS
    -- Miss, dodge and hit cap rules live in Math/HitCrit.lua now.
    meleeCritBonus = 1.0,   -- 🔶 a melee crit does +100% damage
    spellCritBonus = 0.5,   -- 🔶 a fire/frost crit does +50% damage
    ftRefSpeed = 4.0,       -- 🔶 Flametongue tooltip max = a 4.0 speed weapon
    fbPPM = 9,              -- 🔶 Frostbrand procs about 9 times a minute (if its tooltip has no %)
    fbCoef = 0,             -- 🔶 share of Frost spell power Frostbrand adds (unknown, so 0)
    -- ✅ Flametongue Weapon gets about 10% of your Fire spell power on each
    --    hit. Angel measured it in game (2026-11-12) by swapping gear and
    --    reading the tooltip. A saved SP Test result for it still wins.
    ftCoef = 0.10,
}

M.ORDER = { "RB", "FT", "FB", "WF" }
M.SHORT = { RB = "Rockbiter", FT = "Flametongue", FB = "Frostbrand", WF = "Windfury" }

local function db() return ns.db() end

local function landChance(p) return ns.HitCrit.LandChance(p) end

-- The numbers for one rank: from the tooltip, or the built-in list if the
-- tooltip couldn't be read. Returns data, fromFallback.
local function imbueData(key, rank)
    if not rank then return nil end
    if rank.imbue then return rank.imbue, false end
    local fb = ns.IMBUE_FALLBACK and ns.IMBUE_FALLBACK[key] and ns.IMBUE_FALLBACK[key][rank.rank]
    if fb and rank.talent and rank.talent.power ~= 1 then
        -- Built-in numbers were seen on Angel's tooltip, so they get the
        -- same talent change as a tooltip would.
        local c = {}
        for k, v in pairs(fb) do c[k] = v end
        for _, k in ipairs({ "ap", "min", "max" }) do if c[k] then c[k] = c[k] * rank.talent.power end end
        return c, true
    end
    if fb then return fb, true end
    return nil
end

-- M.override: which totem to count. The Weapon Buffs tab and the "best
-- setup" comparer (Math/Setup.lua) set this for a moment to try each one:
--   { wfTotem = true } or { ftTotem = true }
-- nil = no Air or Fire buff totem (the weapon buff on its own).
-- There are no settings for this any more: the rules are known now (game
-- released), and only YOUR damage counts.
M.override = nil
local function totemOn(name)
    return M.override and M.override[name] and true or false
end

-- Windfury Totem in your group: its proc numbers, or nil + why not.
function M.TotemProc(p)
    if not totemOn("wfTotem") then return nil, "off" end
    local rank = ns.SpellData.Best("WFT", p.level or 1, p)
    if not rank then return nil, "Windfury Totem isn't available at this level" end
    if not rank.imbue then return nil, "couldn't read the Windfury Totem tooltip" end
    return { chance = rank.imbue.chance, attacks = rank.imbue.attacks, ap = rank.imbue.ap, name = "Windfury Totem", rank = rank }
end

-- Flametongue: fire damage on each hit for one rank (weapon "FT" or totem
-- "FTT"). Takes the spell power already in the tooltip out, then adds
-- spell power back with your SP Test result (or the setting for the weapon).
-- Returns perHit (before crits), coef, tested, lines.
function M.FlametonguePerHit(key, im, p)
    local R, set, w, f = M.RULES, db(), p.weapon, ns.fmt
    -- 🔶 The tooltip shows a range for fast to slow weapons. We scale the
    -- top number by your weapon speed.
    local perHit = im.min == im.max and im.max or im.max * w.speed / R.ftRefSpeed
    local best = ns.SpellData.Best(key, p.level or 1)
    local tested = best and ns.CoefTest and ns.CoefTest.Saved(key, best.rank).proc
    local coef = tested and tested.coef or (key == "FT" and R.ftCoef) or 0
    local sp = p.sp and p.sp.Fire or 0
    local inTip = (set.tooltipIncludesSpellPower and best and best.spRead or 0) * coef
    local base = math.max(0, perHit - inTip)
    local L = {}
    L[#L + 1] = { "Fire damage (tooltip)", f(im.min, 1) .. " to " .. f(im.max, 1) }
    if im.min ~= im.max then
        L[#L + 1] = ("%s × %s speed ÷ %s = %s fire per hit"):format(f(im.max, 1), f(w.speed, 2), f(R.ftRefSpeed, 1), f(perHit, 1))
    end
    L[#L + 1] = { "Spell power bonus " .. (tested and "|cff1eff00(your SP Test)|r" or key == "FT" and "(measured in game)" or "|cffff8000(not known)|r"),
        ("%s × %s%% = +%s"):format(f(sp), f(coef * 100, 1), f(sp * coef, 1)) }
    return base + sp * coef, coef, tested, L
end

-- Flametongue Totem in your group: fire per hit, or nil + why not.
function M.FtTotem(p)
    if not totemOn("ftTotem") then return nil, "off" end
    local rank = ns.SpellData.Best("FTT", p.level or 1, p)
    if not rank then return nil, "Flametongue Totem isn't available at this level" end
    if not (rank.imbue and rank.imbue.min) then return nil, "couldn't read the Flametongue Totem tooltip" end
    if not (p.weapon and p.weapon.speed) then return nil, "no weapon found" end
    local per, coef, tested, lines = M.FlametonguePerHit("FTT", rank.imbue, p)
    return { perHit = per, rank = rank, coef = coef, tested = tested, lines = lines }
end

---------------------------------------------------------------------------
-- One swing
---------------------------------------------------------------------------

-- Expected damage of ONE main-hand swing (including any extra attacks it
-- gives you), with a buff described as:
--   buff.ap     extra attack power (Rockbiter)
--   buff.onHit  extra damage on every hit that lands (Flametongue, Frostbrand)
--   buff.procs  list of { chance = %, attacks = n, ap = bonus AP } (Windfury)
function M.Swing(p, ctx, buff)
    local R, w = M.RULES, p.weapon
    local avgW = (w.min + w.max) / 2
    local land, crit = ctx.land, ctx.crit

    -- One hit, on average (counts misses and crits).
    local function hit(extraAP)
        local ap = ctx.ap + (buff.ap or 0) + (extraAP or 0)
        return land * ((avgW + ap / R.apPerDps * w.speed) * crit + (buff.onHit or 0))
    end

    local normal = hit(0)
    local extra = 0
    for _, pr in ipairs(buff.procs or {}) do
        -- 🔶 Only a hit that lands can proc. Extra attacks can't proc again.
        extra = extra + land * (pr.chance / 100) * pr.attacks * hit(pr.ap)
    end
    return normal + extra, normal, extra
end

-- "In 50 swings you'll usually get between 6 and 14 procs."
local function luckRange(swings, land, chance)
    local n, c = swings * land, chance / 100
    local mean, sd = n * c, math.sqrt(n * c * (1 - c))
    return math.max(0, math.floor(mean - 1.645 * sd)), math.ceil(mean + 1.645 * sd), mean
end

---------------------------------------------------------------------------
-- Totems in your group
---------------------------------------------------------------------------
-- The rules (✅ Angel, in game; settled now the game has released):
--   * Windfury Totem stacks with Windfury Weapon, and Flametongue Totem
--     stacks with Flametongue Weapon (the totem adds on top of the buff).
--   * But a player only gets ONE of Windfury Totem or Flametongue Totem,
--     even with both on the ground. The one placed LAST (by anyone) replaces
--     the other's buff. So we always test one totem at a time.

-- Adds one totem plan to a copy of the buff. use = "WFT" or "FTT".
-- Returns the new buff and the explanation line (or nil if it can't add).
local function addTotem(ctx, key, buff, use)
    local f = ns.fmt
    local b = { ap = buff.ap, onHit = buff.onHit, procs = {} }
    for i, pr in ipairs(buff.procs or {}) do b.procs[i] = pr end
    if use == "FTT" then
        b.onHit = (b.onHit or 0) + ctx.ftTotemHit
        return b, { "Flametongue Totem" .. (key == "FT" and " (stacks)" or ""), "+" .. f(ctx.ftTotem.perHit, 1) .. " fire per hit" }
    elseif use == "WFT" then
        b.procs[#b.procs + 1] = ctx.totem
        return b, { "Windfury Totem" .. (key == "WF" and " (stacks)" or ""),
            ("%s%% chance, %s extra attack%s"):format(f(ctx.totem.chance), f(ctx.totem.attacks), ctx.totem.attacks == 1 and "" or "s") }
    end
    return b
end

-- Damage of one swing with this buff AND the group's totems.
-- key = weapon buff key, or nil for "no weapon buff". L = lines to add to.
-- Returns damage per swing, and which totem was counted ("WFT"/"FTT"/nil).
function M.WithTotems(p, ctx, key, buff, L)
    local options = {}
    if ctx.totem then options[#options + 1] = "WFT" end
    if ctx.ftTotem then options[#options + 1] = "FTT" end
    if #options == 0 then return M.Swing(p, ctx, buff), nil end
    -- Both down for real: the last one dropped is the only one that counts.
    local live = ctx.bothTotems and ns.TotemTracker and ns.TotemTracker.wastedNow
    if live then options = { live.activeKey } end
    local best, bestUse, bestLine
    for _, use in ipairs(options) do
        local b, line = addTotem(ctx, key, buff, use)
        local dmg = M.Swing(p, ctx, b)
        if not best or dmg > best then best, bestUse, bestLine = dmg, use, line end
    end
    if L then
        if bestLine then L[#L + 1] = bestLine end
        if ctx.bothTotems then
            local name = bestUse == "WFT" and "Windfury Totem" or "Flametongue Totem"
            L[#L + 1] = live
                and ("|cffff4a3aBoth Windfury and Flametongue Totem are on: you only get one.|r Counted: %s (you dropped it last, so its buff overwrote the other)."):format(name)
                or ("|cffff4a3aBoth Windfury and Flametongue Totem are on: you only get one.|r Counted: %s (the better one here; the totem dropped last wins, so drop this one last)."):format(name)
        end
    end
    return best, bestUse
end

---------------------------------------------------------------------------
-- Compare all buffs
---------------------------------------------------------------------------

-- Returns a list of { key, name, rank, calc, reason }, best first.
-- calc = { dps, perSwing, total, lines, short, fromFallback }
function M.Compare(p)
    local R, f, set = M.RULES, ns.fmt, db()
    local w = p.weapon
    local list = {}
    local swings = set.swings or 50
    local haveWeapon = w and w.min and w.speed

    local ctx
    if haveWeapon then
        ctx = { land = landChance(p), crit = 1 + (p.meleeCrit or 0) / 100 * R.meleeCritBonus, ap = p.ap or 0 }
        ctx.fireCrit = 1 + (p.spellCrit or 0) / 100 * R.spellCritBonus
        ctx.seconds = swings * w.speed
        -- Rockbiter already on the weapon? Its attack power is inside your
        -- stats, so take it out or every buff would get it for free.
        -- We take out YOUR tooltip number (no profile given), because that's
        -- what the game added to your attack power. An inspected player's
        -- attack power is worked out from gear, so it has no Rockbiter in it.
        if p.imbueNow == "RB" and p.source ~= "inspect" then
            local rb = imbueData("RB", ns.SpellData.Best("RB", p.level or 1))
            if rb and rb.ap then ctx.ap = math.max(0, ctx.ap - rb.ap); ctx.removedRB = rb.ap end
        end
        ctx.totem, ctx.totemWhy = M.TotemProc(p)
        ctx.ftTotem, ctx.ftTotemWhy = M.FtTotem(p)
        ctx.ftTotemHit = ctx.ftTotem and ctx.ftTotem.perHit * ctx.fireCrit or 0
        ctx.bothTotems = ctx.totem ~= nil and ctx.ftTotem ~= nil
        -- No weapon buff: the swing with the group's totem(s) only.
        ctx.base = M.WithTotems(p, ctx, nil, { procs = {} })
    end
    M.lastCtx = ctx

    for _, key in ipairs(M.ORDER) do
        local spell = ns.RANKS_BY_KEY[key]
        -- With p's talents, not just yours (see Math/TalentMods.lua).
        local rank = ns.SpellData.Best(key, p.level or 1, p)
        local e = { key = key, name = spell.name, rank = rank }
        local data, fromFallback = imbueData(key, rank)
        if not rank then
            e.reason = "not learned at this level"
        elseif not data then
            e.reason = "couldn't read the numbers in its tooltip"
        elseif not haveWeapon then
            e.reason = "no weapon found"
        else
            e.calc = M.CalcOne(key, data, p, ctx)
            e.calc.fromFallback = fromFallback
            if rank.talent and #rank.talent.lines > 0 then
                if math.abs(rank.talent.power - 1) > 1e-9 then
                    for _, l in ipairs(e.calc.lines) do
                        if type(l) == "table" and type(l[1]) == "string" then l[1] = l[1]:gsub("%(tooltip%)", "(after talents)") end
                    end
                end
                for i, l in ipairs(rank.talent.lines) do table.insert(e.calc.lines, i, l) end
                e.calc.talent = rank.talent
            end
        end
        list[#list + 1] = e
    end
    table.sort(list, function(a, b)
        local da, db_ = a.calc and a.calc.dps or -1, b.calc and b.calc.dps or -1
        return da > db_
    end)
    return list
end

-- Builds the buff, runs the swing math and writes the explanation lines.
function M.CalcOne(key, im, p, ctx)
    local R, f, set, w = M.RULES, ns.fmt, db(), p.weapon
    local swings = set.swings or 50
    local buff = { procs = {} }
    local L = {}
    local short, plain, spPerDps

    if key == "RB" then
        buff.ap = im.ap
        L[#L + 1] = { "Attack power (tooltip)", "+" .. f(im.ap) }
        short = ("+%sAP"):format(f(im.ap))
        plain = ("+%s attack power"):format(f(im.ap))

    elseif key == "FT" then
        local perHit, coef, tested, lines = M.FlametonguePerHit("FT", im, p)
        buff.onHit = perHit * ctx.fireCrit
        for _, l in ipairs(lines) do L[#L + 1] = l end
        if im.sp then L[#L + 1] = { "Also gives spell power (spells only)", "+" .. f(im.sp) } end
        short = ("%.1f fire/hit"):format(perHit)
        plain = ("%s fire per hit"):format(f(perHit))
        -- How much 1 more spell power adds (for "needs +N spell power").
        spPerDps = coef > 0 and coef * ctx.fireCrit * ctx.land / w.speed or nil

    elseif key == "FB" then
        local chance = im.chance or (R.fbPPM * w.speed / 60 * 100)
        local per = (im.min + im.max) / 2 + (p.sp and p.sp.Frost or 0) * R.fbCoef
        buff.onHit = chance / 100 * per * ctx.fireCrit
        L[#L + 1] = { "Frost damage (tooltip)", f(im.min, 1) .. (im.min ~= im.max and (" to " .. f(im.max, 1)) or "") }
        L[#L + 1] = { "Proc chance" .. (im.chance and " (tooltip)" or " |cffff8000(guess)|r"), f(chance, 1) .. "%" }
        short = ("%.0f%% x %.0f frost"):format(chance, per)
        plain = ("%s frost on %s%% of hits"):format(f(per), f(chance))
    end

    if key == "WF" then
        buff.procs[#buff.procs + 1] = { chance = im.chance, attacks = im.attacks, ap = im.ap }
        L[#L + 1] = { "Proc chance (tooltip)", f(im.chance) .. "%" }
        L[#L + 1] = { "Extra attacks", f(im.attacks) .. (im.attacksGuessed and " (guess)" or "") }
        L[#L + 1] = { "Bonus AP on extra attacks", "+" .. f(im.ap) }
        short = ("%d%% x%d +%dAP"):format(im.chance, im.attacks, im.ap)
        plain = ("%s%% chance of %s extra attacks"):format(f(im.chance), f(im.attacks))
    end

    -- The group's totems (see M.WithTotems for the rules).
    local per = M.WithTotems(p, ctx, key, buff, L)
    local c = { lines = L }
    c.perSwing = per - ctx.base
    c.total = c.perSwing * swings
    c.dps = c.perSwing / w.speed
    c.short = short
    c.plain = plain          -- for the chat message: "+141 attack power"
    c.spPerDps = spPerDps    -- Flametongue: DPS from 1 more spell power

    L[#L + 1] = ("%d swings (%s sec): no buff %s dmg, with %s %s dmg"):format(
        swings, f(ctx.seconds), f(ctx.base * swings), M.SHORT[key], f(per * swings))
    L[#L + 1] = { "Extra damage over " .. swings .. " swings", "+" .. f(c.total) }
    L[#L + 1] = { "Extra per swing", "+" .. f(c.perSwing, 1) }
    if key == "WF" then
        local lo, hi, mean = luckRange(swings, ctx.land, im.chance)
        L[#L + 1] = ("Average %s procs in %d swings. Real fights: usually %d to %d, so luck matters."):format(
            f(mean, 1), swings, lo, hi)
    end
    return c
end

M.Data = imbueData   -- also used by Math/Setup.lua

---------------------------------------------------------------------------
-- Burst: one lucky swing
---------------------------------------------------------------------------
-- Angel's idea: the averages above say which buff wins over many swings,
-- but Windfury can "clobber" someone in one moment. So for one swing we
-- also work out:
--   good = the swing lands and crits, and every proc goes off (Windfury
--          Weapon, Windfury Totem, Frostbrand). The extra attacks land and
--          crit at your normal chances, like they would on average.
--   best = all of that AND every hit crits (extra attacks, fire too).
-- Both include the plain weapon damage, so it's "how big is the number".
-- key = weapon buff ("RB", "FT", "FB", "WF" or nil = none), im = its
-- numbers (M.Data), use = totem: "WFT", "FTT" or nil.
-- Returns { good, best, goodChance, bestChance, procs = n extra attacks, lines }.
function M.Burst(p, ctx, key, im, use)
    local R, w, f = M.RULES, p.weapon, ns.fmt
    local avgW = (w.min + w.max) / 2
    local critM, fireCritM = 1 + R.meleeCritBonus, 1 + R.spellCritBonus
    local critC = math.min(1, (p.meleeCrit or 0) / 100)
    local fireC = math.min(1, (p.spellCrit or 0) / 100)
    local buffAP = (key == "RB" and im and im.ap) or 0
    local function raw(extraAP) return avgW + (ctx.ap + buffAP + (extraAP or 0)) / R.apPerDps * w.speed end

    -- Fire or frost on every hit (Flametongue Weapon / Totem), and on a
    -- chance (Frostbrand: in a burst moment we say it went off).
    local fire, fireNames = 0, {}
    if key == "FT" and im then
        fire = fire + M.FlametonguePerHit("FT", im, p); fireNames[#fireNames + 1] = "Flametongue"
    end
    if use == "FTT" and ctx.ftTotem then
        fire = fire + ctx.ftTotem.perHit; fireNames[#fireNames + 1] = "Flametongue Totem"
    end
    local frost, frostChance = 0, 1
    if key == "FB" and im then
        frostChance = (im.chance or (R.fbPPM * w.speed / 60 * 100)) / 100
        frost = (im.min + im.max) / 2 + (p.sp and p.sp.Frost or 0) * R.fbCoef
    end

    -- Extra attacks that can go off on this swing.
    local procs = {}
    if key == "WF" and im then procs[#procs + 1] = { name = "Windfury Weapon", chance = im.chance, attacks = im.attacks, ap = im.ap } end
    if use == "WFT" and ctx.totem then procs[#procs + 1] = { name = "Windfury Totem", chance = ctx.totem.chance, attacks = ctx.totem.attacks, ap = ctx.totem.ap } end

    -- The first swing: crits in both.
    local first = raw(0) * critM
    local good = first + fire * ctx.fireCrit + frost * ctx.fireCrit
    local best = first + (fire + frost) * fireCritM
    -- How often: the swing lands and crits, every proc goes off...
    local goodChance = ctx.land * critC * (frost > 0 and frostChance or 1)
    -- ...and for "best", every extra hit lands and crits too.
    local bestChance = goodChance * ((fire + frost > 0) and fireC or 1)
    local extra = 0
    local L = {}
    L[#L + 1] = { "Swing (crit)", f(first) }
    if fire > 0 then L[#L + 1] = { table.concat(fireNames, " + ") .. " fire", f(fire, 1) .. " (" .. f(fire * fireCritM, 1) .. " if it crits)" } end
    if frost > 0 then L[#L + 1] = { "Frostbrand goes off", f(frost, 1) .. " frost (" .. f(frost * fireCritM, 1) .. " if it crits)" } end
    for _, pr in ipairs(procs) do
        local one = raw(pr.ap)
        -- Extra attacks get the fire too (and Frostbrand's chance).
        good = good + pr.attacks * ctx.land * (one * ctx.crit + (fire + frost * frostChance) * ctx.fireCrit)
        best = best + pr.attacks * (one * critM + (fire + frost) * fireCritM)
        extra = extra + pr.attacks
        goodChance = goodChance * pr.chance / 100
        local each = ctx.land * critC * ((fire + frost > 0) and fireC or 1) * (frost > 0 and frostChance or 1)
        bestChance = bestChance * pr.chance / 100 * each ^ pr.attacks
        L[#L + 1] = { pr.name .. " goes off", ("%s extra attack%s, %s each (%s if it crits)"):format(
            f(pr.attacks), pr.attacks == 1 and "" or "s", f(one), f(one * critM)) }
    end
    return { good = good, best = best, goodChance = goodChance, bestChance = bestChance, procs = extra, lines = L }
end

---------------------------------------------------------------------------
-- Weapon buff + ONE totem (the Weapon Buffs tab's table)
---------------------------------------------------------------------------
-- For every weapon buff: the DPS it adds to your swings on its own, with
-- Windfury Totem, and with Flametongue Totem. All three are measured from
-- the same start (no weapon buff, no totem), so they can be compared.
-- Returns a list in M.ORDER:
--   { key, name, rank, reason, alone, wft, ftt }  (each = { dps, calc } or nil)
-- and why each totem couldn't be tested: { WFT = "...", FTT = "..." }.
function M.Pairings(p)
    local plain = M.Compare(p)
    local ctx0 = M.lastCtx
    local out, byKey, why = {}, {}, {}
    for _, key in ipairs(M.ORDER) do
        for _, e in ipairs(plain) do
            if e.key == key then
                local row = { key = key, name = e.name, rank = e.rank, reason = e.reason }
                if e.calc then row.alone = { dps = e.calc.dps, calc = e.calc } end
                out[#out + 1] = row
                byKey[key] = row
            end
        end
    end
    if not (ctx0 and p.weapon and p.weapon.speed and p.weapon.speed > 0) then return out, why end
    for _, t in ipairs({ { use = "WFT", flag = "wfTotem", field = "wft" }, { use = "FTT", flag = "ftTotem", field = "ftt" } }) do
        M.override = { [t.flag] = true }
        local ok, list = pcall(M.Compare, p)
        local ctx = M.lastCtx
        M.override = nil
        local have = ok and ctx and (t.use == "WFT" and ctx.totem or ctx.ftTotem)
        if not have then
            why[t.use] = ok and ctx and (t.use == "WFT" and ctx.totemWhy or ctx.ftTotemWhy) or "couldn't test it"
        else
            -- The totem alone, with no weapon buff.
            byKey.none = byKey.none or { key = "none" }
            byKey.none[t.field] = { dps = (ctx.base - ctx0.base) / p.weapon.speed }
            for _, e in ipairs(list) do
                local row = byKey[e.key]
                if row and e.calc then
                    -- e.calc.dps is on top of the totem; add the totem's part back.
                    local total = (e.calc.perSwing + ctx.base - ctx0.base) / p.weapon.speed
                    row[t.field] = { dps = total, calc = e.calc }
                end
            end
        end
    end
    -- Put the plain numbers back (Compare remembers its last run).
    pcall(M.Compare, p)
    return out, why, byKey.none
end

---------------------------------------------------------------------------
-- Settings: /es swings
---------------------------------------------------------------------------

-- Old commands for things that are settled now. They just say so.
local GONE = {
    wftotem = "Windfury Totem is tested by itself on the Weapon Buffs tab now, so there's nothing to switch.",
    fttotem = "Flametongue Totem is tested by itself on the Weapon Buffs tab now, so there's nothing to switch.",
    wfstack = "Settled: Windfury Totem always stacks with Windfury Weapon.",
    ftstack = "Settled: Flametongue Totem always stacks with Flametongue Weapon.",
    ftcoef = "Settled: Flametongue Weapon uses the share you measured in game (about 10% of Fire spell power).",
}

function M.Slash(msg)
    local set = db()
    local cmd, arg = msg:match("^(%a+)%s*(.-)$")
    if GONE[cmd] then
        ns.say(GONE[cmd])
    elseif cmd == "swings" then
        local v = tonumber(arg)
        if v and v >= 10 and v <= 1000 then set.swings = math.floor(v) end
        ns.say("swings simulated: " .. (set.swings or 50))
    end
    ns.refresh("settings")
end
