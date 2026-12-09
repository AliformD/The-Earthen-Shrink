-- The Earthen Shrink: damage math for spells
--
-- Base damage, mana cost and cast time come from the game's tooltips.
-- The rules marked 🔶 are OLD CLASSIC rules. They are placeholders until we
-- can test them in Forever, and they're kept in one place (RULES) so they're
-- easy to change.

local _, ns = ...
local M = {}
ns.SpellMath = M

M.RULES = {
    gcd = 1.5,                -- 🔶 global cooldown for spells, in seconds
    -- Spell hit chance and hit cap: see Math/HitCrit.lua.
    spellCritBonus = 0.5,     -- 🔶 a spell crit does +50% damage
    -- 🔶 How much of your spell power a spell gets ("coefficient"):
    --    cast time ÷ 3.5 for normal spells (instant spells count as 1.5 sec),
    --    duration ÷ 15 for damage over time,
    --    and half as much for spells that hit many enemies.
    directBase = 3.5, dotBase = 15, aoeFactor = 0.5,
    -- ✅ v0.44.0: NO low-rank penalty in Forever (Forever combat logs,
    --    WoWSims evidence note EV-0246). Start 0 = never applies.
    lowLevelPenaltyStart = 0, lowLevelPenaltyPerLevel = 0.0375,
    -- ✅ Earth, Flame and Frost Shock share ONE 6 sec cooldown (Angel, in
    --    game). Math/Rotation.lua has the same number for the Stat Lab.
    shockCooldown = 6,
    -- ✅ Stormstrike: 8 sec cooldown since the shaman patch (Angel, in game
    --    2026-11-13). Used only when the tooltip doesn't say.
    strikeCooldown = 8,
}

-- The shocks (they share one cooldown).
M.SHOCKS = { ES = true, FlS = true, FrS = true }

---------------------------------------------------------------------------
-- How often can you really cast it?
---------------------------------------------------------------------------
-- "DPS" in this addon means: the damage per second you get if you cast this
-- spell every time it's ready. That is the slowest of these three:
--   * its cast time (or the 1.5 sec global cooldown for instant spells),
--   * its cooldown (all shocks share one 6 sec cooldown, Stormstrike 8 sec),
--   * how long its damage over time lasts. Casting Flame Shock again before
--     it runs out just replaces the old one, so the last ticks are lost.
--     🔶 That's how it worked in Classic; not tested in Forever yet.
-- Returns the seconds, plus a word for why: "cast", "cooldown" or "dot".
function M.RepeatTime(spell, rank, castTime)
    local R = M.RULES
    local cd = rank.cooldown
    if not cd and M.SHOCKS[spell.key] then cd = R.shockCooldown end
    if not cd and spell.kind == "strike" then cd = R.strikeCooldown end
    local dotSec = rank.dmg and rank.dmg.dot and rank.dmg.dotSec or 0
    local every, why = castTime, "cast"
    if (cd or 0) > every then every, why = cd, "cooldown" end
    if dotSec > every then every, why = dotSec, "dot" end
    return every, why, cd, rank.cooldown ~= nil
end

-- Seconds for a tooltip: "12" instead of "12.0", but "2.5" stays "2.5".
function M.Secs(v)
    if math.abs(v - math.floor(v + 0.5)) < 0.05 then return ns.fmt(v) end
    return ns.fmt(v, 1)
end

-- One line that says why a spell can't be cast more often (for tooltips).
function M.RepeatReason(spell, c)
    local f = M.Secs
    if c.everyWhy == "dot" then
        return ("It burns for %s sec. Casting it again sooner just replaces it, so: once every %s sec |TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t"):format(M.Secs(c.every), M.Secs(c.every))
    elseif c.everyWhy == "cooldown" then
        if M.SHOCKS[spell.key] then
            return ("All shocks share one %s sec cooldown, so: once every %s sec"):format(M.Secs(c.cooldown), M.Secs(c.every))
        end
        return ("%s sec cooldown%s, so: once every %s sec"):format(M.Secs(c.cooldown), c.cooldownFromGame and "" or " (tooltip didn't say)", M.Secs(c.every))
    end
    return ("No cooldown: once every %s sec (%s)"):format(M.Secs(c.every), (c.time > ns.SpellMath.RULES.gcd) and "its cast time" or "the global cooldown")
end

-- Works out the spell power coefficient for one rank with the old Classic
-- rules (🔶). M.Coefficients below uses your own test result instead, if
-- you saved one on the Spell Power Test tab.
-- ✅ v0.44.0: the coefficients in Forever's game files (build 1.60.1.71309,
-- read by WoWSims Forever, MIT license). They win over the Classic rule.
-- dotTick = share per 3 sec tick, so a longer Flame Shock (Call of Flame)
-- gets more. Angel's own Spell Power Test (2026-11-12) got Flame Shock
-- 0.208 + 0.094 a tick: a match.
M.GAME_COEF = {
    LB = { direct = 0.714 }, CL = { direct = 0.714 },
    ES = { direct = 0.386 }, FrS = { direct = 0.386 },
    FlS = { direct = 0.214, dotTick = 0.10, tickEvery = 3 },
}
function M.RuleCoefficients(spell, rank)
    local R = M.RULES
    local g = M.GAME_COEF[spell.key]
    if g then
        local d = rank.dmg or {}
        local directC = (d.min and d.max and d.max > 0) and (g.direct or 0) or 0
        local dotC = (d.dot and d.dotSec and g.dotTick) and g.dotTick * d.dotSec / (g.tickEvery or 3) or 0
        return directC, dotC, 1
    end
    local cast = math.max(rank.cast or 0, R.gcd)
    local d = rank.dmg or {}
    local directC = (d.min and d.max and d.max > 0) and cast / R.directBase or 0
    local dotC = (d.dot and d.dotSec) and d.dotSec / R.dotBase or 0
    if directC > 0 and dotC > 0 then
        -- 🔶 Classic rule for spells that do both (like Flame Shock)
        local sum = directC + dotC
        directC, dotC = directC * directC / sum, dotC * dotC / sum
    end
    if spell.aoe then directC, dotC = directC * R.aoeFactor, dotC * R.aoeFactor end
    local penalty = 1
    if rank.level and rank.level < R.lowLevelPenaltyStart then
        penalty = 1 - (R.lowLevelPenaltyStart - rank.level) * R.lowLevelPenaltyPerLevel
    end
    return directC * penalty, dotC * penalty, penalty
end

-- The coefficient the rest of the addon uses. Returns direct, dot, penalty,
-- and where each number came from ("test" = you measured it in Forever,
-- "rule" = old Classic rule).
function M.Coefficients(spell, rank)
    local directC, dotC, penalty = M.RuleCoefficients(spell, rank)
    local g = M.GAME_COEF[spell.key] and "game" or "rule"
    local src = { direct = g, dot = g }
    local saved = ns.CoefTest and ns.CoefTest.Saved(spell.key, rank.rank) or {}
    if saved.direct and directC > 0 then
        directC, src.direct = saved.direct.coef, "test"
    end
    if saved.tick and dotC > 0 then
        dotC, src.dot = saved.tick.total, "test"
    end
    -- A tested number already has any low-rank penalty "baked in".
    if src.direct == "test" or src.dot == "test" then penalty = 1 end
    return directC, dotC, penalty, src
end

-- Crit chance (in %) for one spell: the game's number plus talents that
-- only touch some spells (Tidal Mastery on heals, for example). Those
-- aren't in the game's crit number. See Math/TalentMods.lua.
function M.SpellCrit(rank, profile)
    local extra = rank and rank.talent and rank.talent.crit or 0
    return math.max(0, (profile.spellCrit or 0) + extra), extra
end

-- How much extra a crit does for this rank: +50% normally, more with
-- Elemental Fury (its text: "increases the critical strike damage bonus
-- ... by 100%", so +50% becomes +100%). rank = a rank from AdjustRank.
function M.CritBonus(rank)
    local extra = rank and rank.talent and rank.talent.critDmg or 0
    return M.RULES.spellCritBonus * (1 + extra / 100)
end

-- Everything about one spell rank for one character.
-- Returns nil if the game didn't give us enough to calculate.
function M.Calc(spell, rank, profile)
    rank = ns.TalentMods and ns.TalentMods.AdjustRank(rank, profile) or rank
    if not rank or not rank.dmg or not rank.mana or rank.mana <= 0 then return nil end
    local R, d = M.RULES, rank.dmg
    local sp = (profile.sp and profile.sp[spell.school or "Nature"]) or 0
    local directC, dotC, penalty, src = M.Coefficients(spell, rank)

    local avgBase = (d.min + d.max) / 2
    local dotBase = d.dot or 0
    -- If the tooltip already has your spell power in it, take that part out
    -- first, so it isn't counted twice (and the Stat Lab can change it).
    local inTip = ns.db().tooltipIncludesSpellPower and (rank.spRead or 0) or 0
    avgBase = math.max(0, avgBase - inTip * directC)
    if d.dot then dotBase = math.max(0, dotBase - inTip * dotC) end
    local direct = avgBase + sp * directC
    local dot = d.dot and (dotBase + sp * dotC) or 0
    local hit = ns.HitCrit.SpellHitChance(profile)
    local critMult = 1 + M.SpellCrit(rank, profile) / 100 * M.CritBonus(rank)

    local c = {}
    c.sp, c.directC, c.dotC, c.penalty, c.coefSource = sp, directC, dotC, penalty, src
    c.rankUsed = rank     -- with this character's talents (Math/TalentMods.lua)
    c.inTip = inTip
    c.avgBase, c.direct, c.dot, c.hit, c.critMult = avgBase, direct, dot, hit, critMult
    c.instant = direct * critMult * hit                 -- lands right away
    c.overTime = dot * hit                              -- dots don't crit (🔶)
    c.expected = c.instant + c.overTime
    c.time = math.max(rank.cast or 0, R.gcd)            -- YOUR time: cast or global cooldown
    c.every, c.everyWhy, c.cooldown, c.cooldownFromGame = M.RepeatTime(spell, rank, c.time)
    c.mana = rank.mana
    c.dpm = c.expected / rank.mana
    c.dps = c.expected / c.every                        -- cast every time it's ready
    c.dpsCasting = c.expected / c.time                  -- per second you spend casting it
    c.manaPct = profile.mana and profile.mana > 0 and rank.mana / profile.mana * 100 or nil
    c.castsPerBar = profile.mana and math.floor(profile.mana / rank.mana) or nil
    c.dmgPerBar = c.castsPerBar and c.castsPerBar * c.expected or nil
    return c
end

-- Lines of math for a tooltip. Each entry is { label, value } or a plain string.
function M.Explain(spell, rank, c)
    local f = ns.fmt
    rank = c.rankUsed or rank
    local d = rank.dmg
    local lines = {}
    -- Talents: your tooltip has YOUR talents in it; these lines say what
    -- the math changed for this character's talents.
    for _, l in ipairs(rank.talent and rank.talent.lines or {}) do lines[#lines + 1] = l end
    local base = d.min == d.max and f(d.min) or (f(d.min) .. " to " .. f(d.max))
    lines[#lines + 1] = { rank.talent and math.abs(rank.talent.power - 1) > 1e-9 and "Damage (after talents)" or "Damage (tooltip)", base }
    if (c.inTip or 0) > 0 then
        lines[#lines + 1] = ("The tooltip already has your %s spell power in it, so %s is taken out first."):format(
            f(c.inTip), f(c.inTip * c.directC, 1))
    end
    local src = c.coefSource or {}
    local function tag(s) return s == "test" and " (your Forever test)" or s == "game" and " (Forever game files)" or " (old Classic rule)" end
    if c.sp > 0 and c.directC > 0 then
        lines[#lines + 1] = ("%s avg + %s spell power × %s%s = %s"):format(f(c.avgBase, 1), f(c.sp), f(c.directC, 3), tag(src.direct), f(c.direct, 1))
    end
    if d.dot then
        lines[#lines + 1] = { ("Over %s sec"):format(f(d.dotSec)), f(c.dot, 1) }
        if c.sp > 0 and c.dotC > 0 then
            lines[#lines + 1] = ("Over time: %s spell power × %s%s"):format(f(c.sp), f(c.dotC, 3), tag(src.dot))
        end
    end
    -- Crits: a normal hit, a crit, and the average of the two for your crit chance.
    if c.direct > 0 then
        lines[#lines + 1] = { "Normal hit", f(c.direct, 1) }
        local cb = M.CritBonus(c.rankUsed)
        lines[#lines + 1] = { ("Crit hit (+%s%% |TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t)"):format(f(cb * 100)), f(c.direct * (1 + cb), 1) }
        lines[#lines + 1] = ("Average with your crit chance: × %s, and × %s%% chance to hit"):format(f(c.critMult, 3), f(c.hit * 100))
    else
        lines[#lines + 1] = ("× %s%% chance to hit"):format(f(c.hit * 100))
    end
    if d.dot then
        lines[#lines + 1] = { "Lands right away", f(c.instant, 1) }
        lines[#lines + 1] = { ("Then over %s sec"):format(f(d.dotSec)), ("%s (%s a sec)"):format(f(c.overTime, 1), f(c.overTime / d.dotSec, 1)) }
        lines[#lines + 1] = "The part over time can't crit (|TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t old Classic rule)."
    end
    lines[#lines + 1] = { "Average per cast", f(c.expected, 1) }
    lines[#lines + 1] = ("%s ÷ %s mana = %s damage per mana"):format(f(c.expected, 1), f(c.mana), f(c.dpm, 2))
    -- DPS: how often you can really cast it.
    lines[#lines + 1] = M.RepeatReason(spell, c)
    lines[#lines + 1] = ("DPS: %s ÷ %s sec = %s"):format(f(c.expected, 1), M.Secs(c.every), f(c.dps, 1))
    if c.every > c.time + 0.05 then
        lines[#lines + 1] = ("It only takes %s sec of your time. The other %s sec are free for other spells."):format(
            M.Secs(c.time), M.Secs(c.every - c.time))
    end
    -- Burst: damage per second of YOUR time (the Burst column).
    lines[#lines + 1] = ("Burst: %s ÷ %s sec of your time = %s"):format(f(c.expected, 1), M.Secs(c.time), f(c.dpsCasting, 1))
    if c.time > M.RULES.gcd + 0.05 then
        lines[#lines + 1] = "While you cast it, your weapon doesn't swing (|TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t old Classic rule)."
    end
    if c.penalty < 1 then
        lines[#lines + 1] = ("Low rank: gets only %s%% of spell power (old Classic rule, not tested yet)"):format(f(c.penalty * 100))
    end
    if c.aoeLines then
        lines[#lines + 1] = " "
        for _, l in ipairs(c.aoeLines) do lines[#lines + 1] = l end
        lines[#lines + 1] = { ("Average per cast, %d enemies"):format(c.enemies), f(c.expected, 1) }
        lines[#lines + 1] = ("Per mana %s, DPS %s (all enemies together)"):format(f(c.dpm, 2), f(c.dps, 1))
    elseif spell.aoe then
        lines[#lines + 1] = "Per enemy hit. Change the enemies with the button at the bottom."
    end
    return lines
end

---------------------------------------------------------------------------
-- Enemies: spells that hit more than one enemy
---------------------------------------------------------------------------
-- One setting for the whole addon: how many enemies are in the fight. The
-- Spells tab has a button for it (/es aoe 3 too). The Weapon Buffs tab's
-- best setup uses it for Magma Totem.
M.MAX_ENEMIES = 5
function M.Enemies() return math.max(1, math.min(M.MAX_ENEMIES, math.floor(tonumber(ns.db().enemies) or 1))) end
function M.SetEnemies(n)
    ns.db().enemies = math.max(1, math.min(M.MAX_ENEMIES, math.floor(tonumber(n) or 1)))
    ns.refresh("settings")
end

-- 🔶 Chain Lightning: used only if its tooltip doesn't say. Old Classic
-- rules: 3 targets in all, each jump does 30% less than the one before.
M.RULES.chainTargets = 3
M.RULES.chainJumpLoss = 0.30

-- Reads Chain Lightning's jump rules from its tooltip text.
-- Returns targets, loss (0.3 = 30%), fromGame.
function M.ChainRules(rank)
    local d = rank and rank.desc or ""
    local targets = tonumber(d:match("(%d+) total targets") or d:match("[Aa]ffects (%d+) ") or d:match("up to (%d+) ")) or nil
    local loss = tonumber(d:match("[Ee]ach jump reduces the damage by (%d+)%%") or d:match("(%d+)%% less damage") or "")
    return targets or M.RULES.chainTargets, loss and loss / 100 or M.RULES.chainJumpLoss, targets ~= nil and loss ~= nil
end

-- How many "single hits" one cast is worth on n enemies.
-- Returns mult, hits (enemies really hit), lines for the tooltip.
-- nil for spells that only ever hit one enemy.
function M.AoeHits(spell, rank, n)
    local f = ns.fmt
    if spell.key == "CL" then
        local maxT, loss, fromGame = M.ChainRules(rank)
        local hits = math.min(n, maxT)
        local mult, each, L = 0, 1, {}
        local parts = {}
        for i = 1, hits do
            mult = mult + each
            parts[#parts + 1] = f(each * 100) .. "%"
            each = each * (1 - loss)
        end
        L[#L + 1] = ("%d enemies: hits %d (%s) = %s× one hit"):format(n, hits, table.concat(parts, " + "), f(mult, 2))
        L[#L + 1] = ("Up to %d targets, each jump %s%% less%s"):format(maxT, f(loss * 100),
            fromGame and " (from the tooltip)" or " (|TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t tooltip didn't say, old Classic rule)")
        return mult, hits, L
    elseif spell.aoe or spell.key == "MT" then
        return n, n, { ("Hits every enemy near it: %d enemies = %d× the damage"):format(n, n) }
    end
    return nil
end

-- Changes a calc (from M.Calc) to n enemies. Keeps the one-enemy numbers
-- in c.single so breakpoints can still compare per enemy.
function M.ApplyEnemies(spell, rank, c, n)
    if not c then return c end
    local mult, hits, lines = M.AoeHits(spell, rank, n)
    if not mult then return c end
    c.single = { expected = c.expected, dpm = c.dpm, dps = c.dps, dpsCasting = c.dpsCasting }
    c.enemies, c.hits, c.aoeMult, c.aoeLines = n, hits, mult, lines
    c.expected = c.expected * mult
    c.dpm = c.dpm * mult
    c.dps = c.dps * mult
    if c.dpsCasting then c.dpsCasting = c.dpsCasting * mult end
    if c.dmgPerBar then c.dmgPerBar = c.dmgPerBar * mult end
    return c
end

---------------------------------------------------------------------------
-- "Useful" ranks
---------------------------------------------------------------------------
-- A low rank can have great damage per mana but tiny DPS (nobody really casts
-- Lightning Bolt Rank 1). A rank only counts for "best per mana" when its
-- output per second is at least this share of the spell's best rank you have.
M.RULES.usefulShare = 0.5

-- Marks c.useful on every calc in a list of { spell, rank, c, locked }.
function M.MarkUseful(entries, field)
    field = field or "dps"
    local top = {}
    for _, e in ipairs(entries) do
        if e.c and not e.locked then
            local k = e.spell.key
            top[k] = math.max(top[k] or 0, e.c[field] or 0)
        end
    end
    for _, e in ipairs(entries) do
        if e.c then
            e.c.useful = not e.locked and (e.c[field] or 0) >= (top[e.spell.key] or 0) * M.RULES.usefulShare
        end
    end
end

---------------------------------------------------------------------------
-- Picking "best per mana" (with a tie rule)
---------------------------------------------------------------------------
-- Two ranks can be almost tied on per mana (Flame Shock R3 2.913 vs R4 2.908).
-- Then the one that does more per cast is the better pick: you get far more
-- out of each global cooldown for the same efficiency. So any rank within
-- this share of the top per-mana number counts as a tie.
M.RULES.perManaTie = 0.03   -- 3%

-- entries: list of { spell, rank, c }. field: "dpm" or "hpm".
-- ok(e): optional filter (true = may be picked).
-- Returns the entry with the most per cast among the (near-)tied best.
function M.PickBestPerMana(entries, field, ok)
    local top = 0
    for _, e in ipairs(entries) do
        if e.c and e.c.useful and (not ok or ok(e)) then top = math.max(top, e.c[field] or 0) end
    end
    if top <= 0 then return nil end
    local floor = top * (1 - M.RULES.perManaTie)
    local best
    for _, e in ipairs(entries) do
        if e.c and e.c.useful and (not ok or ok(e)) and (e.c[field] or 0) >= floor then
            if not best or (e.c.expected or 0) > (best.c.expected or 0) then best = e end
        end
    end
    return best
end

---------------------------------------------------------------------------
-- Healing spells
---------------------------------------------------------------------------
M.RULES.healCritBonus = 0.5   -- 🔶 a heal crit heals +50%

function M.CalcHeal(spell, rank, p)
    rank = ns.TalentMods and ns.TalentMods.AdjustRank(rank, p) or rank
    if not rank or not rank.heal or not rank.mana or rank.mana <= 0 then return nil end
    local R, h = M.RULES, rank.heal
    local cast = math.max(rank.cast or 0, R.gcd)
    local coef = cast / R.directBase
    if rank.level and rank.level < R.lowLevelPenaltyStart then
        coef = coef * (1 - (R.lowLevelPenaltyStart - rank.level) * R.lowLevelPenaltyPerLevel)
    end
    -- Forever's tooltips already include your healing bonus. Take that part
    -- out first, then add the healing of the profile we're working out, so
    -- the Stat Lab's Healing slider changes it (it didn't before v0.10).
    local inTip = ns.db().tooltipIncludesSpellPower and (rank.healRead or p.healingNow or 0) or 0
    local bonus = p.healing or 0
    local c = { coef = coef, bonus = bonus, inTip = inTip, time = cast, mana = rank.mana, rankUsed = rank }
    c.avgBase = math.max(0, (h.min + h.max) / 2 - inTip * coef)
    c.crit, c.critFromTalents = M.SpellCrit(rank, p)
    c.expected = (c.avgBase + bonus * coef) * (1 + c.crit / 100 * R.healCritBonus) + (h.hot or 0)
    c.hpm = c.expected / rank.mana
    c.hps = c.expected / cast
    c.manaPct = p.mana and p.mana > 0 and rank.mana / p.mana * 100 or nil
    return c
end

---------------------------------------------------------------------------
-- Lightning Shield and Stormstrike
---------------------------------------------------------------------------
M.RULES.shieldCoef = 0.267    -- ✅ v0.44.0 game files (WoWSims Forever): share of spell power per Lightning Shield ball
M.RULES.enemySwing = 2.0      -- 🔶 seconds between a mob's hits, if not set

-- How often the mob hits you (each hit pops one ball). /es swing changes it.
function M.EnemySwing()
    local v = tonumber(ns.db().enemySwing)
    if not v or v <= 0 then v = M.RULES.enemySwing end
    return v
end

-- Lightning Shield (Angel, in game 2026-11-12 and 2026-11-29):
-- * Every cast gives you exactly 3 balls (never more).
-- * Each time something hits you, one ball strikes it and goes away.
-- * Casting it again while balls are left only tops you back up to 3,
--   but you pay the full mana. So the most you can get for one cast is
--   3 balls, and only if you let all 3 go off before you recast.
-- * The buff lasts 10 min, so it's mostly worth it with spare mana, or
--   when you'll have time to drink / regen before the next fight.
-- So we treat it as: one press = up to 3 balls of damage for its mana.
-- How FAST that damage comes depends on how fast the mob swings at you.
function M.CalcShield(spell, rank, p)
    rank = ns.TalentMods and ns.TalentMods.AdjustRank(rank, p) or rank
    if not rank or not rank.shield or not rank.mana or rank.mana <= 0 then return nil end
    local R, sh = M.RULES, rank.shield
    local sp = ns.db().tooltipIncludesSpellPower and 0 or ((p.sp and p.sp.Nature) or 0)
    local c = { mana = rank.mana, charges = sh.charges or 3 }
    c.perCharge = (sh.dmg + sp * R.shieldCoef) * (1 + M.SpellCrit(rank, p) / 100 * M.CritBonus(rank))
    c.expected = c.perCharge * c.charges       -- the most one press can do
    c.dpm = c.expected / rank.mana
    c.time = R.gcd
    -- DPS: one ball every time the mob hits you.
    c.swing = M.EnemySwing()
    c.every = c.swing
    c.dps = c.perCharge / c.swing
    c.lasts = c.charges * c.swing               -- seconds until all balls are gone
    c.manaPct = p.mana and p.mana > 0 and rank.mana / p.mana * 100 or nil
    return c
end

-- Shield DPS for a few mob swing speeds (for the tooltips).
M.SHIELD_SWINGS = { 1.5, 2.0, 2.5, 3.0 }
function M.ShieldSwingLines(c)
    local L = { "How fast the damage comes depends on how fast the mob hits you:" }
    for _, s in ipairs(M.SHIELD_SWINGS) do
        L[#L + 1] = { ("Mob hits every %s sec"):format(ns.fmt(s, 1)),
            ("%s DPS, all %d balls gone in %s sec"):format(ns.fmt(c.perCharge / s, 1), c.charges, ns.fmt(c.charges * s, 1)) }
    end
    return L
end

-- Stormstrike weapon damage share. Used only if the tooltip doesn't give a %.
-- 1.0 = 100%. The shaman patch is live (Angel, in game 2026-11-13):
-- Stormstrike is 100% weapon damage with an 8 sec cooldown. The tooltip
-- still wins when the addon can read it.
M.RULES.strikePct = 1.0

-- Stormstrike: one weapon hit. (Its +20% on your next shock or bolt is not added here.)
function M.CalcStrike(spell, rank, p)
    rank = ns.TalentMods and ns.TalentMods.AdjustRank(rank, p) or rank
    if not rank or not rank.mana or rank.mana <= 0 then return nil end
    local w = p.weapon
    if not (w and w.min and w.speed) then return nil end
    local IR = ns.ImbueMath.RULES
    local pct = rank.strikePct or M.RULES.strikePct
    local weaponAvg = (w.min + w.max) / 2
    -- ✅ v0.44.0: Stormstrike uses NORMALIZED attack power (Forever game
    -- files, via WoWSims Forever): a fixed speed by weapon kind, not your
    -- weapon's real speed. Two-hander 3.3, dagger 1.7, other one-hander 2.4.
    -- Guessed from the speed when the weapon kind isn't known.
    local norm = w.normSpeed or (w.speed >= 2.9 and 3.3) or (w.speed <= 1.8 and 1.7) or 2.4
    local apPart = (p.ap or 0) / IR.apPerDps * norm
    local hit = (weaponAvg + apPart) * pct
    local c = { mana = rank.mana, time = M.RULES.gcd, pct = pct, pctFromGame = rank.strikePct ~= nil }
    c.weaponAvg, c.apPart, c.speed, c.ap, c.normSpeed = weaponAvg, apPart, w.speed, p.ap or 0, norm
    c.normal = hit                                          -- a hit that doesn't crit
    c.crit = hit * (1 + IR.meleeCritBonus)                  -- a crit (🔶 +100%)
    c.critChance = p.meleeCrit or 0
    c.critMult = 1 + c.critChance / 100 * IR.meleeCritBonus
    c.expected = hit * c.critMult                           -- the average of the two
    c.every, c.everyWhy, c.cooldown, c.cooldownFromGame = M.RepeatTime(spell, rank, c.time)
    c.dpm = c.expected / rank.mana
    c.dps = c.expected / c.every                            -- used every time it's ready
    c.dpsCasting = c.expected / c.time
    c.manaPct = p.mana and p.mana > 0 and rank.mana / p.mana * 100 or nil
    return c
end

-- Stormstrike's bonus: "+20% damage to your next Lightning Bolt, Chain
-- Lightning or Earth Shock for 12 sec". Used only if the tooltip doesn't say.
M.RULES.strikeBonus = 0.20

-- What that bonus is worth, if your next spell is your best Earth Shock.
-- Earth Shock is the one an Enhancement shaman really casts after
-- Stormstrike: the bonus lasts 12 sec and shocks are ready every 6 sec,
-- so there's always time for one.
-- Returns nil if you don't know Earth Shock yet (or it can't be read).
-- The Stat Lab doesn't use this; it only changes the Spells tab.
function M.StrikeBonus(rank, p)
    local pct, fromGame = M.RULES.strikeBonus, false
    local n = rank and rank.desc and rank.desc:match("by (%d+)%%")
    if n then pct, fromGame = tonumber(n) / 100, true end
    local spell = ns.RANKS_BY_KEY and ns.RANKS_BY_KEY.ES
    if not spell then return nil end
    local best, bestRank
    for _, r in ipairs(ns.SpellData.Ranks("ES")) do
        if not (r.level and r.level > (p.level or 0)) then
            local c = M.Calc(spell, r, p)
            if c and (not best or c.expected > best.expected) then best, bestRank = c, r end
        end
    end
    if not best then return nil end
    return {
        pct = pct, fromGame = fromGame,
        shock = best.expected, shockRank = bestRank.rank,
        value = best.expected * pct,
    }
end

---------------------------------------------------------------------------
-- Reference numbers: "the best you'd get from a normal spell"
---------------------------------------------------------------------------

-- Best damage per mana from a useful single-target damage rank you have.
function M.BestDamageRef(p)
    local entries = {}
    for _, key in ipairs({ "LB", "CL", "ES", "FlS", "FrS", "LvB" }) do
        local spell = ns.RANKS_BY_KEY[key]
        for _, rank in ipairs(ns.SpellData.Ranks(key)) do
            local locked = rank.level and rank.level > p.level
            entries[#entries + 1] = { spell = spell, rank = rank, c = M.Calc(spell, rank, p), locked = locked }
        end
    end
    M.MarkUseful(entries, "dps")
    return M.PickBestPerMana(entries, "dpm")
end

-- Best healing per mana from a useful heal rank you have.
function M.BestHealRef(p)
    local entries = {}
    for _, key in ipairs({ "HW", "LHW", "CH", "RT" }) do
        local spell = ns.RANKS_BY_KEY[key]
        for _, rank in ipairs(ns.SpellData.Ranks(key)) do
            local locked = rank.level and rank.level > p.level
            entries[#entries + 1] = { spell = spell, rank = rank, c = M.CalcHeal(spell, rank, p), locked = locked }
        end
    end
    M.MarkUseful(entries, "hps")
    return M.PickBestPerMana(entries, "hpm")
end
