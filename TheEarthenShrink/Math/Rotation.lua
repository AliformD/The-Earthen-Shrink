-- The Earthen Shrink: your whole damage (or healing) in one number
--
-- Angel's idea: when you fight you use a MIX of things: weapon swings, your
-- weapon buff, Stormstrike, shocks, a fire totem, Lightning Shield, maybe
-- Lightning Bolt. A stat is only "good" if it raises the TOTAL of that mix.
--
-- So this file:
--   1. Works out the DPS of each part of your mix ("Rotation").
--   2. Adds them up into one total.
--   3. Stat weights: adds a little of one stat, sees how much the TOTAL goes
--      up, and compares that with what Strength does.
--
-- What is a stat weight? It's "how much 1 point of this stat is worth,
-- counted in Strength". If Agility = 0.8, then 10 Agility does about the
-- same for your total damage as 8 Strength. It is ONE number per stat
-- because it already counts everything that stat does (Intellect: spell
-- power from Mental Quickness, attack power from Mental Dexterity, spell
-- crit, and mana).
--
-- C# comparison: like a static class of pure functions. Profile in, numbers
-- out. Nothing here touches the game except the saved settings.
--
-- Rules marked 🔶 are OLD CLASSIC rules or our own guesses, not tested in
-- Forever yet. They're all in RULES so they're easy to change.

local _, ns = ...
local R = {}
ns.Rotation = R

R.RULES = {
    -- Earth / Frost / Flame Shock share one 6 sec cooldown (Angel, in game
    -- 2026-11-12): one shock OR the other every 6 sec, never both.
    shockCooldown = 6,
    -- Stormstrike cooldown if its tooltip doesn't say. The shaman patch is
    -- live (Angel, in game 2026-11-13): 8 sec.
    strikeCooldown = 8,
    -- Lightning Shield: see Math/Spells.lua CalcShield. One cast = 3 balls,
    -- one pops each time the mob hits you (how often: /es swing). In the
    -- mix we count ONE cast per fight: you put it up, the mob knocks the
    -- balls off, and you don't recast mid-fight (a recast with balls left
    -- costs full mana for only a top-up).
    -- 🔶 How long your fire totem lasts, if its tooltip doesn't say.
    totemDuration = 55,
    -- Water Shield: "Only one globe will activate every few seconds."
    -- (guess) "a few" = 3 sec. Change here when we know.
    waterGlobeGap = 3,
    -- Stamina gives no damage, so it can't be measured like the others.
    -- Our estimate: worth a quarter of your main stat. Low enough that it
    -- never beats a damage stat, high enough to pick the tougher item when
    -- two items are close. This is a judgement call, not game data.
    staminaShare = 0.25,
}

-- Play styles: what's in the mix, and which stat counts as 1.0.
R.STYLES = {
    { id = "enh",   name = "Melee (Enhancement)",   short = "Melee",  base = "str",  unit = "DPS" },
    { id = "ele",   name = "Caster (Elemental)",    short = "Caster", base = "sp",   unit = "DPS" },
    { id = "resto", name = "Healer (Restoration)",  short = "Healer", base = "heal", unit = "HPS" },
}
R.STYLE_BY_ID = {}
for _, s in ipairs(R.STYLES) do R.STYLE_BY_ID[s.id] = s end

function R.Style()
    local id = ns.db().simStyle
    return R.STYLE_BY_ID[id] or R.STYLES[1]
end

-- How long a fight lasts, in seconds. Longer fights = mana matters more.
-- Each enemy has its own length (Angel, 2026-12-07):
--   same level mob: 10 sec to 1 min (solo mobs die in 10 to 30 sec)
--   raid boss:      30 sec to 5 min
-- db.simFight = same level, db.simFightBoss = raid boss.
R.FIGHT = {
    same = { min = 10, max = 60,  step = 5,  default = 20,  key = "simFight" },
    boss = { min = 30, max = 300, step = 15, default = 120, key = "simFightBoss" },
}
-- Old names (the same level range), kept for other code.
R.FIGHT_MIN, R.FIGHT_MAX, R.FIGHT_STEP = R.FIGHT.same.min, R.FIGHT.same.max, R.FIGHT.same.step

function R.Enemy() return ns.db().simTarget == "boss" and "boss" or "same" end
function R.FightRange(enemy) return R.FIGHT[enemy or R.Enemy()] end

function R.FightSeconds(enemy)
    local r = R.FightRange(enemy)
    local v = tonumber(ns.db()[r.key]) or r.default
    return math.max(r.min, math.min(r.max, v))
end

function R.SetFightSeconds(v, enemy)
    local r = R.FightRange(enemy)
    ns.db()[r.key] = math.max(r.min, math.min(r.max, tonumber(v) or r.default))
end

-- How many times the enemy hits YOU in a minute (Angel, 2026-12-07: "it
-- should be a slider because sometimes you will get almost none"). Each
-- hit pops one Lightning Shield ball, can set off a Water Shield globe,
-- and a dodge or parry can reset Stormstrike (Improved Stormstrike).
--   same level mob: starts at its swing speed (/es swing, 2 sec = 30)
--   raid boss: starts at 0 (the tank takes the hits)
-- db.simHits = same level, db.simHitsBoss = raid boss (nil = the start value).
R.HITS_MAX = 60
function R.HitsPerMin(q)
    local boss = (q and q.target or R.Enemy()) == "boss"
    local v = tonumber(ns.db()[boss and "simHitsBoss" or "simHits"])
    if not v then
        v = boss and 0 or 60 / math.max(0.5, ns.SpellMath.EnemySwing())
    end
    return math.max(0, math.min(R.HITS_MAX, v))
end

function R.SetHitsPerMin(v, enemy)
    local boss = (enemy or R.Enemy()) == "boss"
    ns.db()[boss and "simHitsBoss" or "simHits"] = math.max(0, math.min(R.HITS_MAX, tonumber(v) or 0))
end

-- Enemy armor (v0.43.0, Angel 2026-12-08: "the addon's DPS is higher than
-- my real DPS"). Mobs wear armor, and armor takes a share off PHYSICAL
-- damage: your weapon swings, Windfury and Rockbiter hits, Windfury Totem's
-- extra attack and Stormstrike. Spells (shocks, Lightning Bolt, Searing
-- Totem, Flametongue fire, Lightning Shield) go through untouched.
-- The number is the share taken off, in %.
--
-- v0.44.0: "auto" by default = the game's own numbers.
--   * Creature armor by mob level, from Forever's game files (build
--     1.60.1.71309, via WoWSims Forever, MIT): level 56 = 3348 armor.
--   * Share taken off = armor / (armor + 400 + 85 x YOUR level). That
--     formula fits Forever combat logs (WoWSims evidence note EV-0256).
--   Level 57 you vs a level 55 mob = about 39%.
-- Angel's fight log (2026-12-08, 73 solo fights) backs it: the old 25%
-- guess left the sim too high on every physical part.
-- A number you click in the Stat Lab still wins (db.simArmor / simArmorBoss);
-- clicking past the top goes back to auto (nil).
R.CREATURE_ARMOR = {
    20, 21, 46, 82, 126, 180, 245, 322, 412, 518,             -- 1-10
    545, 580, 615, 650, 685, 721, 756, 791, 826, 861,         -- 11-20
    897, 932, 967, 1002, 1037, 1072, 1108, 1142, 1177, 1212,  -- 21-30
    1247, 1283, 1317, 1353, 1387, 1494, 1607, 1724, 1849, 1980, -- 31-40
    2117, 2262, 2414, 2574, 2742, 2798, 2853, 2907, 2963, 3018, -- 41-50
    3072, 3128, 3183, 3237, 3292, 3348, 3402, 3457, 3512, 3566, -- 51-60
    3622, 3677, 3731,                                          -- 61-63
}
R.ARMOR = {
    same = { key = "simArmor" },
    boss = { key = "simArmorBoss" },
    max = 60, step = 5,
}
-- Mob level the math uses: q.targetLevel if given (the fight log knows
-- the real one), raid boss = your level + 3, else your level.
function R.MobLevel(q)
    local me = (q and q.level) or (UnitLevel and UnitLevel("player")) or 60
    if q and q.targetLevel and q.targetLevel > 0 then return q.targetLevel end
    if (q and q.target or R.Enemy()) == "boss" then return me + 3 end
    return me
end
function R.AutoArmorCut(q)
    local me = (q and q.level) or (UnitLevel and UnitLevel("player")) or 60
    local lvl = math.max(1, math.min(#R.CREATURE_ARMOR, R.MobLevel(q)))
    local a = R.CREATURE_ARMOR[lvl]
    return a / (a + 400 + 85 * me) * 100, a, lvl
end
-- Returns the % and true if it's auto.
function R.ArmorCut(q)
    local boss = (q and q.target or R.Enemy()) == "boss"
    local a = boss and R.ARMOR.boss or R.ARMOR.same
    local v = tonumber(ns.db()[a.key])
    if not v or (q and q.targetLevel) then return (R.AutoArmorCut(q)), true end
    return math.max(0, math.min(R.ARMOR.max, v)), false
end
-- v = nil goes back to auto.
function R.SetArmorCut(v, enemy)
    local a = (enemy or R.Enemy()) == "boss" and R.ARMOR.boss or R.ARMOR.same
    ns.db()[a.key] = v and math.max(0, math.min(R.ARMOR.max, tonumber(v) or 0)) or nil
end

-- Parry (v0.44.0). Forever mobs DO parry you (Forever combat logs, WoWSims
-- evidence notes EV-0010 and EV-0033), but only from the FRONT. Solo you
-- always stand in front, so a share of your physical hits is parried.
-- How big that share is hasn't been measured in Forever: 5% is Classic's
-- number for a same-level mob (a GUESS). Raid boss: 0 (you stand behind).
-- db.simParry changes it (0 = off).
R.PARRY = { default = 5, key = "simParry", max = 15, step = 1 }
function R.ParryCut(q)
    if (q and q.target or R.Enemy()) == "boss" then return 0 end
    local v = tonumber(ns.db()[R.PARRY.key]) or R.PARRY.default
    return math.max(0, math.min(R.PARRY.max, v))
end
function R.SetParryCut(v)
    ns.db()[R.PARRY.key] = math.max(0, math.min(R.PARRY.max, tonumber(v) or R.PARRY.default))
end
-- Is this part physical damage (so armor counts)?
function R.IsPhysical(p)
    if p.kind ~= "melee" then return false end
    if p.key == "imbue" then return p.imbueKey == "WF" or p.imbueKey == "RB" end
    return true
end

-- Run in (v0.43.0, Angel 2026-12-08): "I flame shock them from a
-- distance and run up to them ... maybe one to three seconds, because the
-- mob runs towards me." Seconds from your first Flame Shock (the fight's
-- clock starts there) until you can swing. Only the fight sim uses it.
-- Same level mob: 2 sec to start (0 to 5). Raid boss: 0 (you're already there).
R.RUN_IN = { default = 2, min = 0, max = 5, step = 0.5, key = "simRunIn" }
function R.RunIn(q)
    if (q and q.target or R.Enemy()) == "boss" then return 0 end
    local v = tonumber(ns.db()[R.RUN_IN.key]) or R.RUN_IN.default
    return math.max(R.RUN_IN.min, math.min(R.RUN_IN.max, v))
end
function R.SetRunIn(v)
    ns.db()[R.RUN_IN.key] = math.max(R.RUN_IN.min, math.min(R.RUN_IN.max, tonumber(v) or R.RUN_IN.default))
end

-- Racials that add damage vs one creature type (read from your spell
-- book): Dwarf Big Game Hunter and Troll Beast Slaying (+5% vs Beasts),
-- Windshaper Skyborne Elemental Insight (+5% vs Elementals). Counts when the
-- enemy type switch under the DPS view is on (db.simBeast, its old name)
-- and the enemy isn't a raid boss. Returns the % (0 = nothing) and the
-- racial ({ pct, kind, name }).
function R.BeastBonus(q)
    if not ns.db().simBeast then return 0 end
    if (q and q.target or R.Enemy()) == "boss" then return 0 end
    if q and q.source == "inspect" then return 0 end   -- your racial, not theirs
    local v = ns.HitCrit and ns.HitCrit.VsBonus and ns.HitCrit.VsBonus()
    return v and v.pct or 0, v
end

---------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------

local f = function(...) return ns.fmt(...) end

local function gcd() return ns.SpellMath.RULES.gcd end

-- The tooltip number already has your spell power in it (Forever does
-- that). Take that part out, then add the spell power of the profile we're
-- testing, so the sliders change it.
local function withSpellPower(avg, rank, coef, sp)
    local inTip = ns.db().tooltipIncludesSpellPower and (rank.spRead or 0) or 0
    return math.max(0, avg - inTip * coef) + (sp or 0) * coef
end

local function spellHitChance(q) return ns.HitCrit.SpellHitChance(q) end

-- rank (optional) = an adjusted rank, so Elemental Fury counts.
local function spellCritMult(q, rank)
    return 1 + (q.spellCrit or 0) / 100 * ns.SpellMath.CritBonus(rank)
end

-- A coefficient from your SP Test if you saved one, else a rule.
local function testedCoef(key, rank, part, rule)
    local saved = ns.CoefTest and ns.CoefTest.Saved(key, rank.rank)[part]
    if saved then return saved.coef, true end
    return rule, false
end

-- q's talents, not just yours (see Math/TalentMods.lua)
local function best(key, q) return ns.SpellData.Best(key, q.level or 1, q) end

-- Points in a talent for q (Stat Lab changes included), the points already
-- inside the game's numbers, and a number from that talent's own text.
local function pts(q, name) return ns.TalentMods and ns.TalentMods.PointsIn(name, q) or 0 end
local function realPts(q, name) return ns.TalentMods and ns.TalentMods.RealPointsIn(name, q) or 0 end
local function rankNum(name, n, pattern)
    if not ns.TalentMods then return 0 end
    return (ns.TalentMods.RankNumber(name, n, pattern))
end

---------------------------------------------------------------------------
-- Cooldowns you press (Rage of the Farseer, Lightning Mastery)
---------------------------------------------------------------------------
-- The Stat Lab "Cooldowns" switch. Off (the default): a normal fight, no
-- big cooldowns. On: you press them at the start of this fight (and again
-- whenever they come back, in a long fight). Rage of the Farseer comes back
-- every 3 min, Lightning Mastery every 2 min (Dec 2026 hotfix; was 3 min).
-- The cooldown is asked from the game first (Math/Tuning.lua).
function R.CooldownsOn() return ns.db().simCooldowns == true end

-- Rage of the Farseer: "Increases your attack speed by 30% for 25 sec."
-- 3 min cooldown. Returns nil, or { pct, dur, uptime, factor } where
-- factor = how much faster you swing on average over the whole fight.
-- ✅ Angel (in game, 2026-12-07): it stacks with Flurry, so the two
-- multiply.
function R.Farseer(q, fight)
    if not R.CooldownsOn() then return nil end
    local n = pts(q, "Rage of the Farseer")
    if n <= 0 then return nil end
    local pct = rankNum("Rage of the Farseer", n, "attack speed by (%d+)%%")
    local dur = rankNum("Rage of the Farseer", n, "for (%d+) sec")
    if pct <= 0 then pct = 30 end
    if dur <= 0 then dur = 25 end
    local T = ns.Tuning
    local cd = T and T.Cooldown("Rage of the Farseer", T.FARSEER_CD) or 180
    local up = math.min(1, (T and T.UpSeconds(dur, cd, fight) or dur) / math.max(1, fight))
    return { pct = pct, dur = dur, uptime = up, factor = 1 + pct / 100 * up,
        line = ("Rage of the Farseer: +%s%% attack speed for %s of the %s sec fight"):format(f(pct), f(math.min(dur, fight)), f(fight)) }
end

-- Lightning Mastery: "reducing the cast time of your Lightning Bolt spell
-- by 0.5 sec ... Lasts 15 sec." Returns nil, or { sec, dur, uptime }.
function R.LightningMastery(q, fight)
    if not R.CooldownsOn() then return nil end
    local n = pts(q, "Lightning Mastery")
    if n <= 0 then return nil end
    local sec = rankNum("Lightning Mastery", n, "by (%d+%.?%d*) sec")
    local dur = rankNum("Lightning Mastery", n, "lasts (%d+) sec")
    if sec <= 0 then sec = 0.5 end
    if dur <= 0 then dur = 15 end
    -- Cooldown: 2 min since the Dec 2026 hotfix (was 3). The game's own
    -- number wins if it gives one.
    local T = ns.Tuning
    local cd = T and T.Cooldown("Lightning Mastery", T.LM_CD) or 120
    local up = T and T.UpSeconds(dur, cd, fight) or dur
    return { sec = sec, dur = dur, cd = cd, uptime = math.min(1, up / math.max(1, fight)) }
end

-- Racial cooldowns (Cooldowns switch on), v0.40.0. From your spell book,
-- or web guides if it doesn't list them (🔶 not checked in Forever):
--   Blood Fury (Orc): "+10% attack power and spell power for 15 sec",
--     2 min cooldown.
--   Berserking (Troll): "+10% attack and casting speed for 10 sec",
--     3 min cooldown.
-- Pressed at the start of the fight and each time they come back, like
-- the talents above. Returns nil, or { power = { name, pct, spell, dur,
-- cd, uptime, line }, speed = { name, pct, dur, cd, uptime, factor, line } }.
local WEB_CD = { ["Blood Fury"] = 120, ["Berserking"] = 180 }
function R.RacialCooldowns(q, fight)
    if not R.CooldownsOn() then return nil end
    if q and q.source == "inspect" then return nil end   -- your racials, not theirs
    local H = ns.HitCrit
    local rc = H and H.RacialCooldowns and H.RacialCooldowns() or {}
    if not (rc.power or rc.speed) then return nil end
    fight = math.max(1, fight or R.FightSeconds())
    local T = ns.Tuning
    local out = {}
    local function upOf(fx, name)
        local dur = fx.dur or 10
        local cd = fx.cd or WEB_CD[name] or 180
        local up = math.min(1, (T and T.UpSeconds(dur, cd, fight) or dur) / fight)
        return dur, cd, up
    end
    if rc.power then
        local fx = rc.power.fx
        local dur, cd, up = upOf(fx, rc.power.name)
        out.power = { name = rc.power.name, pct = fx.cdPower, spell = fx.cdSpell, dur = dur, cd = cd, uptime = up,
            web = rc.power.source == "web",
            line = ("%s: +%s%% attack power%s for %s of the %s sec fight"):format(rc.power.name, f(fx.cdPower),
                fx.cdSpell and " and spell power" or "", f(math.min(dur, fight)), f(fight)) }
    end
    if rc.speed then
        local fx = rc.speed.fx
        local dur, cd, up = upOf(fx, rc.speed.name)
        out.speed = { name = rc.speed.name, pct = fx.cdSpeed, dur = dur, cd = cd, uptime = up, factor = 1 + fx.cdSpeed / 100 * up,
            web = rc.speed.source == "web",
            line = ("%s: +%s%% attack and casting speed for %s of the %s sec fight"):format(rc.speed.name, f(fx.cdSpeed),
                f(math.min(dur, fight)), f(fight)) }
    end
    return out
end

-- Blood Fury on average over the fight: a copy of q with that much more
-- attack power (and spell power). Damage goes up in a straight line with
-- attack power, so the average is the same as working out both halves.
function R.WithPowerCooldown(q, power)
    if not (power and power.pct and power.uptime > 0) then return q end
    local share = power.pct / 100 * power.uptime
    local c = setmetatable({ ap = (q.ap or 0) * (1 + share) }, { __index = q })
    if power.spell then
        local sp = {}
        for school, v in pairs(q.sp or {}) do sp[school] = (tonumber(v) or 0) * (1 + power.spell / 100 * power.uptime) end
        c.sp = sp
    end
    return c
end

-- Everything that makes you swing faster for a while (Rage of the
-- Farseer, Berserking), multiplied together. nil if nothing.
local function speedUpOf(farseer, racial)
    local sp = racial and racial.speed
    if not (farseer or sp) then return nil end
    return { factor = (farseer and farseer.factor or 1) * (sp and sp.factor or 1),
        lines = { farseer and farseer.line or (sp and sp.line) or "", (farseer and sp) and sp.line or "" } }
end

---------------------------------------------------------------------------
-- How often you Stormstrike
---------------------------------------------------------------------------
-- Improved Stormstrike: "Stormstrike's cooldown has a 50/100% chance to
-- reset each time you Dodge or Parry." So when a mob attacks you, every
-- dodge or parry can give you Stormstrike back early. Your dodge and parry
-- come from the game (Anticipation and Spirit Weapons are already in them).
--
-- The math: resets come at  rate = (mob attacks a sec) x (dodge + parry)
-- x (reset chance). The time until the next Stormstrike is whichever comes
-- first: the 8 sec cooldown, or a reset. On average that's
--   (1 - e^(-8 x rate)) / rate   seconds.
-- 🔶 Assumes the mob is hitting YOU the whole fight (solo play), and that
-- you press Stormstrike right after a reset.
-- Returns { cd, every, chance, dodge, parry, swing, rate } or nil.
function R.StrikeEvery(q)
    local rank = best("SS", q)
    if not rank then return nil end
    local cd = rank.cooldown or R.RULES.strikeCooldown
    local out = { cd = cd, every = cd, chance = 0 }
    local n = pts(q, "Improved Stormstrike")
    local chance = rankNum("Improved Stormstrike", n, "cooldown has a (%d+)%% chance to reset")
    if chance <= 0 then return out end
    out.chance = chance
    -- Dodge, with Anticipation points changed in the Stat Lab.
    local pat = "dodge by an additional (%d+)%%"
    local dodge = (q.dodge or 0) + rankNum("Anticipation", pts(q, "Anticipation"), pat)
        - rankNum("Anticipation", realPts(q, "Anticipation"), pat)
    -- Parry: a Shaman only parries with Spirit Weapons. Taken away in the
    -- Stat Lab = no parry. Added in the Stat Lab = 🔶 5% (Classic's base).
    -- parryAdd = parry added in the Stat Lab (the stat weights): it only
    -- counts if you can parry (v0.40.0).
    local parryAdd = q.parryAdd or 0
    local parry = (q.parry or 0) - parryAdd
    local swNow, swReal = pts(q, "Spirit Weapons"), realPts(q, "Spirit Weapons")
    if swNow <= 0 and swReal > 0 then parry = 0 end
    if swNow > 0 and swReal <= 0 and parry <= 0 then parry = 5 end
    if parry > 0 or swNow > 0 then parry = parry + parryAdd end
    dodge, parry = math.max(0, dodge), math.max(0, parry)
    local hitsPerSec = R.HitsPerMin(q) / 60
    local swing = hitsPerSec > 0 and 1 / hitsPerSec or nil
    local rate = hitsPerSec * (dodge + parry) / 100 * chance / 100
    out.dodge, out.parry, out.swing, out.rate = dodge, parry, swing, rate
    if rate > 0 then
        out.every = math.max(gcd(), (1 - math.exp(-cd * rate)) / rate)
    end
    return out
end

---------------------------------------------------------------------------
-- The parts of your mix
---------------------------------------------------------------------------
-- Each part: { key, name, icon, dps, mana = mana per second, usesMana,
--              every = seconds between uses, lines = math for the tooltip,
--              kind = "melee" / "spell" / "heal" }

-- The weapon buff the mix uses: opts.imbueKey, or (not given) the one
-- that adds the most on its own.
local function pickImbue(list, opts)
    local pick
    for _, e in ipairs(list) do
        if e.calc and (e.key == opts.imbueKey or (not opts.imbueKey and not pick)) then pick = e end
    end
    return pick
end

-- Flurry (if you have it): crits make your next swings faster, so crit
-- also means MORE swings. Windfury's extra attacks (the weapon buff and
-- Windfury Totem) can crit too, and start Flurry like a swing: the same
-- rule as the Weapon Buffs tab (v0.40.0). Returns the speed factor (1 =
-- no Flurry) and the Flurry info (uptime filled in).
local function flurryWith(q, ctx, pick)
    local procs = {}
    if ctx.totem and ctx.totem.chance then procs[#procs + 1] = ctx.totem end
    local im = pick and pick.key == "WF" and pick.rank and pick.rank.imbue
    if im and im.chance then procs[#procs + 1] = { chance = im.chance, attacks = im.attacks or 2 } end
    local factor, fl, up = ns.HitCrit.FlurryFactorWith(q, q.meleeCrit or 0, procs, ctx.land)
    if fl then fl.uptime = up end
    return factor, fl, #procs > 0
end

-- Weapon swings and the weapon buff. imbueKey = the buff to use (so a
-- stat that changes which buff is best doesn't jump the numbers).
-- speedUp = { factor, lines }: big cooldowns that make you swing faster
-- (Rage of the Farseer, Berserking), when the Cooldowns switch is on.
local function meleeParts(q, opts, out, speedUp, strike)
    local IM = ns.ImbueMath
    if not (q.weapon and q.weapon.min and q.weapon.speed and q.weapon.speed > 0) then return end
    local list = IM.Compare(q)
    local ctx = IM.lastCtx
    if not ctx then return end
    local pick = pickImbue(list, opts)
    local flurry0, fl, withExtra = flurryWith(q, ctx, pick)
    local flurry = flurry0 * (speedUp and speedUp.factor or 1)
    local swingDps = ctx.base / q.weapon.speed * flurry
    -- For the fight sim (Math/FightSim.lua): a real swing comes every
    -- speed ÷ Flurry sec, and its damage moves around in the weapon's range.
    local w = q.weapon
    local wAvg = (w.min + w.max) / 2 + (q.ap or 0) / IM.RULES.apPerDps * w.speed
    local spread = wAvg > 0 and (w.max - w.min) / 2 / wAvg or 0
    local swingEvery = w.speed / math.max(0.01, flurry)
    out[#out + 1] = {
        key = "melee", name = "Weapon swings", kind = "melee",
        simEvery = swingEvery, roll = { land = ctx.land, spread = spread },
        icon = ns.try(GetInventoryItemTexture, "player", 16) or "Interface\\Icons\\INV_Axe_04",
        dps = swingDps, mana = 0, every = q.weapon.speed,
        lines = {
            ("One swing every %s sec, %s%% land, crits counted"):format(f(q.weapon.speed, 2), f(ctx.land * 100)),
            ctx.totem and "Includes Windfury Totem" or "",
            ctx.ftTotem and "Includes Flametongue Totem fire on each hit" or "",
            fl and ("Flurry %d: +%s%% speed, on %s%% of the time = %s× swings%s%s"):format(fl.points, f(fl.pct),
                f(fl.uptime * 100), f(flurry0, 3), withExtra and " (Windfury extra attacks can crit too)" or "",
                fl.fromText and "" or " |TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t") or "",
            speedUp and speedUp.lines[1] or "",
            speedUp and speedUp.lines[2] or "",
            { "DPS", f(swingDps, 1) },
        },
    }
    if pick then
        -- Sim: Windfury only goes off on some swings (its chance); the
        -- others add to every swing. Flametongue's fire crits like a spell.
        local im = pick.rank and pick.rank.imbue
        local proc = (pick.key == "WF" and im and im.chance) and im.chance / 100 or nil
        local dps = pick.calc.dps * flurry
        local lines = pick.calc.lines
        -- v0.44.0: Windfury Weapon also goes off on Stormstrike (game files:
        -- it procs on melee abilities). Its 1.5 sec lockout ("ICD") means a
        -- Stormstrike right after a swing that already procced gets nothing.
        if proc and strike and strike.every and strike.every > 0 then
            local lockout = proc * math.min(1, 1.5 / swingEvery)
            local fromSS = pick.calc.dps * q.weapon.speed / strike.every * (1 - lockout)
            dps = dps + fromSS
            lines = {}
            for _, l in ipairs(pick.calc.lines or {}) do lines[#lines + 1] = l end
            table.insert(lines, math.max(1, #lines), ("Also on Stormstrike (every %s sec, 1.5 sec lockout counted): +%s DPS"):format(f(strike.every, 1), f(fromSS, 1)))
        end
        out[#out + 1] = {
            key = "imbue", name = pick.name, kind = "melee", imbueKey = pick.key,
            simEvery = swingEvery, proc = proc,
            roll = { land = ctx.land, spread = pick.key == "WF" and spread or 0.1, critKind = pick.key == "FT" and "spell" or nil },
            icon = pick.rank and pick.rank.icon, dps = dps, mana = 0, every = q.weapon.speed,
            lines = lines,
            sub = pick.key == "FT" and "weapon buff · fire uses spell crit" or "weapon buff",
        }
    end
end

-- Stormstrike: a weapon hit every cooldown.
local function strikePart(q, out, strike)
    local spell, rank = ns.RANKS_BY_KEY.SS, best("SS", q)
    if not rank then return end
    local c = ns.SpellMath.CalcStrike(spell, rank, q)
    local melee = ns.SimMath.Melee(q)
    if not (c and melee) then return end
    strike = strike or R.StrikeEvery(q)
    local cd = rank.cooldown or R.RULES.strikeCooldown
    local every = strike and strike.every or cd
    local per = c.expected * melee.land
    local resetLine = ""
    if strike and strike.rate and strike.rate > 0 then
        resetLine = ("Improved Stormstrike: you dodge %s%% + parry %s%%, mob hits every %s sec (/es swing), %s%% reset chance = a reset every %s sec, so Stormstrike every %s sec instead of %s"):format(
            f(strike.dodge, 1), f(strike.parry, 1), f(strike.swing, 1), f(strike.chance), f(1 / strike.rate), f(every, 1), f(cd))
    end
    out[#out + 1] = {
        key = "SS", name = "Stormstrike", kind = "melee", icon = rank.icon,
        roll = { land = melee.land, spread = q.weapon.max and (q.weapon.max - q.weapon.min) / 2 / math.max(1, c.normal) or 0 },
        dps = per / every, mana = rank.mana / every, usesMana = true, every = every, gcd = true,
        cd = cd, resetRate = strike and strike.rate or 0,
        sub = every < cd - 0.05 and ("every %s sec (cooldown resets)"):format(f(every, 1)) or nil,
        lines = {
            ("%s%% weapon damage, %s%% land = %s per use"):format(f(c.pct * 100), f(melee.land * 100), f(per, 1)),
            ("Cooldown %s sec%s"):format(f(cd), rank.cooldown and "" or " |TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t (tooltip didn't say)"),
            resetLine,
            { "DPS", f(per / every, 1) },
        },
    }
end

-- Maelstrom Weapon: "When you deal damage with a melee attack, you have a
-- 37/43/49/56/62% chance (based on weapon speed) to reduce the cast time
-- and Mana cost of your next Lightning Bolt spell by 20%. Stacks up to 5
-- times." 5 stacks x 20% = an instant Lightning Bolt for no mana.
-- Angel (2026-11-29): Lightning Bolt is only cast at 5 stacks, never for
-- mana. So: one free bolt for every 5 stacks.
-- Dec 2026 hotfix: each stack ALSO gives that bolt more damage: 3/6/9/12/15%
-- a stack by talent rank, so at 5/5 the bolt at 5 stacks does +75%.
-- (The +1..9% spell hit is in HitCrit.SpellHit.)
-- No tooltip can show the +75% (it depends on your stacks), so it's
-- always added here. See Math/Tuning.lua.
--
-- Melee attacks that land a second: your swings (faster with Flurry and
-- Rage of the Farseer), Windfury extra attacks, and Stormstrike.
-- Stacks left over at the end of a fight carry into the next one (the
-- buff lasts 30 sec), so over many fights it averages out to this.
-- 🔶 "based on weapon speed": we use the % as the chance per hit. Not
-- tested in game yet (count your stacks in one minute of fighting).
local function meleeHitsPerSec(q, opts, speedUp, strike)
    local w = q.weapon
    if not (w and w.min and w.speed and w.speed > 0) then return 0 end
    local IM = ns.ImbueMath
    local list = IM.Compare(q)
    local ctx = IM.lastCtx
    if not ctx then return 0 end
    local pick = pickImbue(list, opts)
    local speed = flurryWith(q, ctx, pick) * (speedUp and speedUp.factor or 1)
    local swings = speed / w.speed
    -- Extra attacks per swing that can give a stack: Windfury Weapon's.
    -- v0.44.0: Windfury Totem's extra attack gives NO Maelstrom stack
    -- (Forever combat logs, WoWSims evidence note EV-0009), so it's left out.
    -- Windfury Weapon also procs off Stormstrike (game files: it procs on
    -- melee abilities too), so a Stormstrike can bring 2 more hits.
    local extra = 0
    local im = pick and pick.key == "WF" and pick.rank and pick.rank.imbue
    if im and im.chance then extra = extra + ctx.land * im.chance / 100 * (im.attacks or 2) end
    local hits = swings * ctx.land * (1 + extra)
    if strike and strike.every and strike.every > 0 then hits = hits + ctx.land / strike.every * (1 + extra) end
    return hits, swings, extra, ctx.land
end

-- The free bolt itself: talent rank, chance per hit, stacks needed and
-- how much one bolt does. Also used by the Weapon Buffs tab (Setup.lua):
-- Windfury's extra attacks are extra melee hits, so more stacks.
-- Returns nil + why if this character can't get free bolts.
function R.MaelstromBolt(q)
    local n = pts(q, "Maelstrom Weapon")
    if n <= 0 then return nil, "no Maelstrom Weapon talent" end
    local chance = rankNum("Maelstrom Weapon", n, "(%d+)%% chance")
    local perStack = rankNum("Maelstrom Weapon", n, "spell by (%d+)%%")
    if chance <= 0 then return nil, "couldn't read the talent" end
    if perStack <= 0 then perStack = 20 end
    local stacks = math.ceil(100 / perStack - 1e-9)
    local spell, rank = ns.RANKS_BY_KEY.LB, best("LB", q)
    local c = rank and ns.SpellMath.Calc(spell, rank, q)
    if not c then return nil, "Lightning Bolt not learned" end
    local T = ns.Tuning
    local dmgPerStack = T and T.MaelstromBoltPerStack(n) or 0
    local bonus = dmgPerStack * stacks
    local per = c.expected * (1 + bonus / 100)
    return { points = n, chance = chance, perStack = perStack, stacks = stacks, per = per, plain = c.expected,
        bonus = bonus, dmgPerStack = dmgPerStack, rank = rank, calc = c }
end

local function maelstromPart(q, out, opts, speedUp, strike)
    local mw = R.MaelstromBolt(q)
    if not mw then return nil end
    local n, chance, perStack, stacks, rank, c = mw.points, mw.chance, mw.perStack, mw.stacks, mw.rank, mw.calc
    local per = mw.per
    local hits, swings, extra = meleeHitsPerSec(q, opts, speedUp, strike)
    if hits <= 0 then return nil end
    local stackRate = hits * chance / 100
    local every = stacks / stackRate
    local fight = (opts and opts.fight) or R.FightSeconds()
    out[#out + 1] = {
        key = "MWLB", name = "Lightning Bolt (Maelstrom)", kind = "spell", icon = rank.icon,
        dps = per / every, mana = 0, usesMana = false, every = every, gcd = true, per = per,
        sub = ("free and instant at %d stacks, about every %s sec"):format(stacks, f(every, 1)),
        lines = {
            ("Maelstrom Weapon %d: %s%% chance a stack on each melee hit; %d stacks = %s%% faster and cheaper = instant and free"):format(
                n, f(chance), stacks, f(stacks * perStack)),
            ("%s melee hits land a sec (swings, Windfury extra attacks, Stormstrike) x %s%% = %s stacks a sec"):format(
                f(hits, 2), f(chance), f(stackRate, 2)),
            ("%d stacks x %s%% = +%s%% bolt damage (Dec 2026 hotfix): %s becomes %s"):format(
                stacks, f(mw.dmgPerStack), f(mw.bonus), f(c.expected, 1), f(per, 1)),
            ("Spell hit with Maelstrom Weapon: %s%% (misses counted)"):format(f(ns.HitCrit.SpellHit(q), 1)),
            ("So a free Lightning Bolt every %s sec: %s per bolt (crits and misses counted)"):format(f(every, 1), f(per, 1)),
            ("In a %s sec fight that's about %s bolts. Stacks left at the end carry into your next fight."):format(f(fight), f(fight / every, 1)),
            "Costs no mana, so running low on mana never cuts it.",
            "|TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t The chance per hit is from the talent text. \"Based on weapon speed\" isn't tested yet.",
            { "DPS", f(per / every, 1) },
        },
    }
    return { points = n, chance = chance, stacks = stacks, hitsPerSec = hits, every = every, per = per }
end

-- Stormstrike: "increase the damage you deal to the target with your next
-- Lightning Bolt, Chain Lightning, or Earth Shock spell by 20% for 12 sec."
-- Every Stormstrike gives ONE buffed spell. You spend it on the bigger hit
-- when you can (Earth Shock is usually bigger than Lightning Bolt). When
-- Stormstrike comes faster than those spells (resets!), the extra buffs
-- are wasted: a new Stormstrike replaces the old buff.
local BUFFED = { ES = true, MWLB = true, LB = true, CL = true }
function R.StrikeBuff(q, parts, strike)
    if not (strike and strike.every and strike.every > 0) then return nil end
    local hasSS
    for _, p in ipairs(parts) do if p.key == "SS" then hasSS = true end end
    if not hasSS then return nil end
    local pct = rankNum("Stormstrike", 1, "spell by (%d+)%%")
    if pct <= 0 then pct = 20 end
    local list = {}
    for _, p in ipairs(parts) do
        if BUFFED[p.key] and p.every and p.every > 0 and p.per then list[#list + 1] = p end
    end
    table.sort(list, function(a, b) return a.per > b.per end)
    local left = 1 / strike.every
    local info = { pct = pct, perSec = left, used = {} }
    for _, p in ipairs(list) do
        local rate = 1 / p.every
        local used = math.min(left, rate)
        if used > 0 then
            local add = used * p.per * pct / 100
            p.dps = p.dps + add
            p.strikeBuff = add
            table.insert(p.lines, #p.lines, ("Stormstrike +%s%%: %s%% of these casts get it = +%s DPS"):format(
                f(pct), f(used / rate * 100), f(add, 1)))
            local last = p.lines[#p.lines]
            if type(last) == "table" and last[1] == "DPS" then p.lines[#p.lines] = { "DPS", f(p.dps, 1) } end
            info.used[#info.used + 1] = { name = p.name, share = used / rate, dps = add }
            left = left - used
        end
    end
    info.wasted = left * strike.every
    return info
end

-- Shocks share one cooldown. Flame Shock goes out once per its duration
-- (you don't reapply it early); the other shock casts are Earth Shock.
local function shockParts(q, out)
    local M = ns.SpellMath
    local es, esRank = ns.RANKS_BY_KEY.ES, best("ES", q)
    local fs, fsRank = ns.RANKS_BY_KEY.FlS, best("FlS", q)
    local cd = (esRank and esRank.cooldown) or (fsRank and fsRank.cooldown)
    if not cd then
        -- The tooltip didn't say: the rule, plus talents (Reverberation).
        local TM = ns.TalentMods
        cd = math.max(1, R.RULES.shockCooldown + (TM and TM.Sum("ES", "cd", TM.PointsFor(q)) or 0))
    end
    local useFS = ns.db().simUseFlameShock ~= false
    local fsEvery
    local fsc = useFS and fsRank and M.Calc(fs, fsRank, q)
    if fsc then
        fsEvery = math.max(cd, (fsRank.dmg and fsRank.dmg.dotSec) or 12)
        out[#out + 1] = {
            key = "FlS", name = "Flame Shock", kind = "spell", icon = fsRank.icon,
            dps = fsc.expected / fsEvery, mana = fsRank.mana / fsEvery, usesMana = true, every = fsEvery, gcd = true,
            -- For the fight sim: the shared cooldown, how long the burn
            -- lasts, and the share of the damage that lands right away.
            cd = cd, dotSec = (fsRank.dmg and fsRank.dmg.dotSec) or 12,
            instShare = ((fsc.instant or 0) + (fsc.overTime or 0)) > 0 and (fsc.instant or 0) / ((fsc.instant or 0) + (fsc.overTime or 0)) or 1,
            sub = ("once every %s sec (hit + over time)"):format(f(fsEvery)),
            lines = {
                ("Hit + over time = %s per cast (crits and misses counted)"):format(f(fsc.expected, 1)),
                ("Cast once every %s sec, when it runs out"):format(f(fsEvery)),
                { "DPS", f(fsc.expected / fsEvery, 1) },
            },
        }
    end
    -- The "Earth Shock" switch in the Stat Lab: off = save the mana (you
    -- only use Flame Shock, or no shock at all).
    local useES = ns.db().simUseEarthShock ~= false
    local esc = useES and esRank and M.Calc(es, esRank, q)
    if esc then
        local rate = 1 / cd - (fsEvery and 1 / fsEvery or 0)
        if rate > 0 then
            out[#out + 1] = {
                key = "ES", name = "Earth Shock", kind = "spell", icon = esRank.icon,
                dps = esc.expected * rate, mana = esRank.mana * rate, usesMana = true, every = 1 / rate, gcd = true,
                per = esc.expected, cd = cd,
                sub = ("every %s sec (the shock cooldown%s)"):format(f(1 / rate, 1), fsEvery and " not used by Flame Shock" or ""),
                lines = {
                    ("%s per cast (crits and misses counted)"):format(f(esc.expected, 1)),
                    ("All shocks share one %s sec cooldown"):format(f(cd)),
                    { "DPS", f(esc.expected * rate, 1) },
                },
            }
        end
    end
end

-- Lightning Shield: one cast per fight. Balls pop each time the mob hits
-- you, so a short fight vs a slow mob may not use all 3.
local function shieldPart(q, out, opts)
    local rank = best("LS", q)
    local sh = rank and rank.shield
    if not (sh and rank.mana) then return end
    local coef, tested = testedCoef("LS", rank, "direct", ns.SpellMath.RULES.shieldCoef)
    local per = withSpellPower(sh.dmg, rank, coef, q.sp and q.sp.Nature) * spellCritMult(q, rank)
    local charges = sh.charges or 3
    local fight = (opts and opts.fight) or R.FightSeconds()
    -- Balls that go off = hits on you (the slider). The shield lasts 10 min,
    -- so balls left over at the end of a fight are used in the next one:
    -- on average every "charges" balls cost one cast.
    local perMin = R.HitsPerMin(q)
    local balls = perMin * fight / 60
    local dmg = per * balls
    local casts = balls / charges
    out[#out + 1] = {
        key = "LS", name = "Lightning Shield", kind = "spell", icon = rank.icon,
        -- Sim: one ball each time you're hit; balls always land.
        simEvery = perMin > 0 and 60 / perMin or nil, roll = { land = 1 },
        dps = dmg / fight, mana = rank.mana * casts / fight, usesMana = true, every = fight, gcd = true,
        sub = balls > 0 and ("%s hits on you a min · %s balls a fight"):format(f(perMin), f(balls, 1))
            or "nothing hits you, so no damage",
        lines = {
            ("One cast: %d balls × %s = %s damage for %s mana"):format(charges, f(per, 1), f(per * charges), f(rank.mana)),
            ("Hits on you: %s a min (the slider under DPS), so in %s sec %s balls go off = %s damage"):format(
                f(perMin), f(fight), f(balls, 1), f(dmg)),
            ("Every %d balls cost one cast: %s casts = %s mana a fight"):format(charges, f(casts, 2), f(rank.mana * casts)),
            ("Spell power share per ball %s%s"):format(f(coef, 2), tested and " (your test)" or " |TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t"),
            { "DPS", f(dmg / fight, 1) },
        },
    }
end

---------------------------------------------------------------------------
-- Which shield: Lightning Shield or Water Shield
---------------------------------------------------------------------------
-- Only one Elemental Shield can be on you at a time (Water Shield's own
-- text). db.simShield: nil = pick for you (Water Shield if you have the
-- talent and you're a Caster or Healer, else Lightning Shield),
-- "water", "lightning" or "off" = what you clicked under the DPS view.
function R.HasWaterShield(q) return pts(q, "Water Shield") > 0 end

-- The shield on you right now ("water", "lightning" or nil). The last one
-- seen is remembered (db.simShieldSeen), so it still counts after it runs
-- out. Angel (2026-12-05): an Enhancement shaman can choose Water Shield
-- too ("I'm choosing to use that in combat over Lightning Shield").
function R.ShieldOnYou()
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local function has(name)
            local a = ns.try(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
            return a ~= nil
        end
        local seen = (has("Water Shield") and "water") or (has("Lightning Shield") and "lightning") or nil
        if seen then ns.db().simShieldSeen = seen end
    end
    return ns.db().simShieldSeen
end

-- Which shield the math uses: what you clicked in the mix, else the one
-- you have on (or had on last), else Water Shield for Casters and Healers
-- and Lightning Shield for Melee. Inspected players: by their spec.
function R.ShieldChoice(q, style)
    style = style or R.Style()
    local inspect = q and q.source == "inspect"
    local pick = not inspect and ns.db().simShield or nil
    if pick == "off" then return "off" end
    if not R.HasWaterShield(q) then return "lightning" end
    if inspect then return style.id == "enh" and "lightning" or "water" end
    if pick == "water" or pick == "lightning" then return pick end
    local on = R.ShieldOnYou()
    if on then return on end
    return style.id == "enh" and "lightning" or "water"
end

-- Water Shield (Restoration talent), from its text in Forever:
-- "3 globes of water. When a spell, melee, or ranged attack hits the caster
-- or when one of the caster's spells gets a critical result, 2% of maximum
-- mana is restored to the caster, expending one water globe. Only one
-- globe will activate every few seconds. Lasts 10 min."
-- It costs no mana (the tooltip shows none), so we count that you recast
-- it when the globes are gone. Globes in one fight = whichever is fewest:
--   the times something sets one off (mob hits on you + your spell crits),
--   or one every few seconds (RULES.waterGlobeGap, a guess).
-- Returns nil, or { mana, globes, perGlobe, hits, crits, gap }.
local CRITS = { LB = true, CL = true, ES = true, FlS = true, FrS = true, MWLB = true, LS = true, HW = true }
function R.WaterShield(q, parts, fight, style)
    if R.ShieldChoice(q, style) ~= "water" then return nil end
    local pct = rankNum("Water Shield", 1, "(%d+%.?%d*)%% of maximum mana")
    if pct <= 0 then pct = 2 end
    local perGlobe = (q.mana or 0) * pct / 100
    local hits = R.HitsPerMin(q) * fight / 60
    local crits = 0
    local critChance = math.min(1, (q.spellCrit or 0) / 100)
    for _, p in ipairs(parts) do
        if CRITS[p.key] and p.every and p.every > 0 then
            local c = critChance
            if p.kind == "spell" then c = c * spellHitChance(q) end
            crits = crits + fight / p.every * c
        end
    end
    local gap = R.RULES.waterGlobeGap
    local globes = math.min(hits + crits, math.floor(fight / gap) + 1)
    return { mana = globes * perGlobe, globes = globes, perGlobe = perGlobe, pct = pct,
        hits = hits, crits = crits, gap = gap }
end

-- Your fire totem. opts.fireTotem picks it: "ST" (Searing), "MT" (Magma,
-- hits opts.targets enemies), "FTT" / "none" (no damage totem; Flametongue
-- Totem is already in your weapon swings). Not given: Searing.
local function totemPart(q, out, opts)
    local which = opts and opts.fireTotem
    if not which then which = "ST" end
    if which ~= "ST" and which ~= "MT" then return end
    local rank = best(which, q)
    local t = rank and rank.totem
    if not (t and t.min and rank.mana) then return end
    local TM = ns.TotemMath and ns.TotemMath.RULES or {}
    -- v0.44.0: game-file coefficients (Searing 0.017, Magma 0.033) instead
    -- of the 0.08 guess, and Searing attacks every 2.425 sec (Forever combat
    -- logs, WoWSims evidence note EV-0011) whatever its tooltip says.
    local coef, tested = testedCoef(which, rank, "totem", (which == "MT" and TM.magmaCoef or TM.searingCoef) or TM.totemCoef or 0.08)
    local interval = which == "ST" and TM.searingLogged or t.interval or (which == "MT" and TM.magmaInterval or TM.searingInterval) or 2.5
    local per = withSpellPower((t.min + t.max) / 2, rank, coef, q.sp and q.sp.Fire) * spellCritMult(q, rank) * spellHitChance(q)
    local targets = which == "MT" and math.max(1, (opts and opts.targets) or 1) or 1
    local dur = t.duration or R.RULES.totemDuration
    local name = which == "MT" and "Magma Totem" or "Searing Totem"
    out[#out + 1] = {
        key = which, name = name, kind = "spell", icon = rank.icon,
        dps = per * targets / interval, mana = rank.mana / dur, usesMana = true, every = interval,
        sub = ("%s every %s sec%s"):format(which == "MT" and "pulses" or "attacks", f(interval, 1),
            targets > 1 and (" · " .. targets .. " enemies") or ""),
        lines = {
            ("%s per %s (spell power share %s%s)"):format(f(per, 1), which == "MT" and "enemy per pulse" or "attack", f(coef, 2), tested and ", your test" or " |TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t"),
            targets > 1 and ("× %d enemies in range"):format(targets) or "",
            ("Recast every %s sec for %s mana"):format(f(dur), f(rank.mana)),
            { "DPS", f(per * targets / interval, 1) },
        },
    }
end

-- Chain Lightning in the Caster mix (the "Chain Lightning" switch, on by
-- default). From its Forever tooltip: 2.5 sec cast, 6 sec cooldown, hits 3
-- targets, each jump 30% less. Lightning Mastery (Cooldowns switch on)
-- removes the cooldown for 15 sec, so then you cast whichever of Chain
-- Lightning and the faster Lightning Bolt does more damage per second of
-- casting. Enemies = the Enemies button (Spells tab, /es aoe 3).
function R.UseChainLightning() return ns.db().simUseChainLightning ~= false end

local function chainCalc(q, opts)
    if not R.UseChainLightning() then return nil end
    local spell, rank = ns.RANKS_BY_KEY.CL, best("CL", q)
    local c = rank and ns.SpellMath.Calc(spell, rank, q)
    if not c then return nil end
    local n = (opts and opts.targets) or ns.SpellMath.Enemies()
    c = ns.SpellMath.ApplyEnemies(spell, rank, c, n)
    local cd = (c.cooldown and c.cooldown > 0) and c.cooldown or 6
    return c, rank, cd, n
end

-- Lightning Bolt in all the time the other spells leave free (and Chain
-- Lightning every time its cooldown is up, see above).
local function boltPart(q, out, opts, castUp)
    local spell, rank = ns.RANKS_BY_KEY.LB, best("LB", q)
    local c = rank and ns.SpellMath.Calc(spell, rank, q)
    if not c then return end
    local busy = 0
    for _, p in ipairs(out) do if p.gcd and p.every then busy = busy + gcd() / p.every end end
    local free = math.max(0, 1 - busy)
    -- Lightning Mastery (Cooldowns switch on): faster bolts for 15 sec.
    local lm = R.LightningMastery(q, (opts and opts.fight) or R.FightSeconds())
    local u = lm and lm.uptime or 0
    local lbFast = lm and math.max(gcd(), c.time - lm.sec) or c.time

    -- Chain Lightning: casts a second, outside and inside Lightning Mastery.
    local cl, clRank, clCd, enemies = chainCalc(q, opts)
    local clNormal, clLM = 0, 0
    local clWinsInLM = false
    if cl then
        clNormal = math.min(1 / clCd, free / cl.time)
        clWinsInLM = lm ~= nil and (cl.expected / cl.time > c.expected / lbFast)
        clLM = clWinsInLM and free / cl.time or clNormal
    end
    local clRate = (1 - u) * clNormal + u * clLM
    -- Lightning Bolt fills what's left.
    local lbNormal = math.max(0, free - clNormal * (cl and cl.time or 0)) / c.time
    local lbLM = math.max(0, free - clLM * (cl and cl.time or 0)) / lbFast
    local rate = (1 - u) * lbNormal + u * lbLM
    local avgTime = rate > 0 and ((1 - u) * lbNormal * c.time + u * lbLM * lbFast) / rate or c.time
    -- Berserking (Troll, Cooldowns switch): faster casts while it's up, so
    -- more bolts in the same free time.
    if castUp and castUp.factor then
        rate = rate * castUp.factor
        avgTime = avgTime / castUp.factor
    end
    local lmLine = ""
    if lm then
        lmLine = ("Lightning Mastery: %s sec faster casts for %s%% of the fight = %s sec on average"):format(f(lm.sec, 1), f(lm.uptime * 100), f(avgTime, 2))
    end
    local shareLB = rate * avgTime
    if cl and clRate > 0 then
        local clMana = (cl.mana or clRank.mana or 0)
        local shareCL = clRate * cl.time
        out[#out + 1] = {
            key = "CL", name = "Chain Lightning", kind = "spell", icon = clRank.icon,
            dps = cl.expected * clRate, mana = clMana * clRate, usesMana = true, every = 1 / clRate,
            per = cl.expected,
            sub = ("every %s sec%s%s"):format(f(1 / clRate, 1),
                enemies > 1 and (" · " .. enemies .. " enemies") or "",
                clWinsInLM and " · no cooldown in Lightning Mastery" or ""),
            lines = {
                ("%s per cast%s (crits and misses counted), %s sec cast"):format(f(cl.expected, 1),
                    enemies > 1 and (" on " .. enemies .. " enemies") or "", f(cl.time, 1)),
                ("%s sec cooldown: cast every time it's ready"):format(f(clCd)),
                clWinsInLM and ("In Lightning Mastery (no cooldown) it does more per second than Lightning Bolt, so you cast only Chain Lightning for %s%% of the fight"):format(f(u * 100)) or "",
                ("Cast in %s%% of your time"):format(f(shareCL * 100)),
                "Switch it off in your mix to save mana for Lightning Bolt.",
                { "DPS", f(cl.expected * clRate, 1) },
            },
        }
    end
    out[#out + 1] = {
        key = "LB", name = "Lightning Bolt", kind = "spell", icon = rank.icon,
        dps = c.expected * rate, mana = rank.mana * rate, usesMana = true, every = rate > 0 and 1 / rate or nil,
        per = c.expected,
        sub = ("in the %s%% of time %s leave free"):format(f(shareLB * 100), cl and "shocks and Chain Lightning" or "shocks"),
        lines = {
            ("%s per cast, %s sec cast"):format(f(c.expected, 1), f(c.time, 1)),
            lmLine,
            castUp and castUp.line or "",
            ("Cast in %s%% of your time"):format(f(shareLB * 100)),
            { "DPS", f(c.expected * rate, 1) },
        },
    }
end

-- Healing Wave all the time (your highest rank).
local function healPart(q, out)
    local spell, rank = ns.RANKS_BY_KEY.HW, best("HW", q)
    local c = rank and ns.SpellMath.CalcHeal(spell, rank, q)
    if not c then return end
    out[#out + 1] = {
        key = "HW", name = "Healing Wave", kind = "heal", icon = rank.icon,
        dps = c.hps, mana = rank.mana / c.time, usesMana = true, every = c.time,
        sub = "cast over and over",
        lines = {
            ("%s healing per cast (crits counted), %s sec cast"):format(f(c.expected, 1), f(c.time, 1)),
            { "HPS", f(c.hps, 1) },
        },
    }
end

---------------------------------------------------------------------------
-- Elemental talents that change how the mix works
---------------------------------------------------------------------------

-- Elemental Devastation (Elemental tree, taken by many Enhancement
-- shamans): "Your Critical Strikes with direct damage spells increase your
-- chance to get a Critical Strike with melee attacks by 3/6/9% for 10 sec."
-- How often is the buff up? It's up if ANY direct damage spell crit in the
-- last 10 sec. With n direct spell casts in 10 sec, each critting with
-- chance c:  uptime = 1 - (1 - c)^n.
-- So with this talent, spell crit also raises your melee crit, and it is
-- worth more in the stat weights.
-- Returns a copy of q with the extra melee crit, and info (or q, nil).
local DIRECT = { ES = true, FlS = true, FrS = true, LB = true, CL = true, MWLB = true }
function R.Devastation(q, spells)
    local TM = ns.TalentMods
    if not TM then return q, nil end
    local pct, m, n = TM.Special("_devastation", q)
    if pct <= 0 then return q, nil end
    local dur = (m and m.dur) or 10
    local perSec = 0
    for _, p in ipairs(spells) do
        if DIRECT[p.key] and p.every and p.every > 0 then perSec = perSec + 1 / p.every end
    end
    local c = math.min(1, (q.spellCrit or 0) / 100) * spellHitChance(q)
    local casts = perSec * dur
    local uptime = casts > 0 and (1 - (1 - c) ^ casts) or 0
    local extra = pct * uptime
    local qm = {}
    for k, v in pairs(q) do qm[k] = v end
    qm.meleeCrit = (q.meleeCrit or 0) + extra
    local info = { pct = pct, points = n, uptime = uptime, extra = extra, casts = casts, dur = dur }
    info.line = ("Elemental Devastation %d: +%s%% melee crit, up %s%% of the time (%s direct spells in %s sec, %s%% spell crit) = +%s%% melee crit"):format(
        n, f(pct), f(uptime * 100), f(casts, 1), f(dur), f(c * 100, 1), f(extra, 1))
    return qm, info
end

-- Elemental Focus: "a 10% chance to enter a Clearcasting state after
-- casting any Fire, Frost, or Nature damage spell. ... reduces the mana
-- cost of your next damage spell by 100%." So about 1 in 10 of your damage
-- spells is free: their mana is cut by 10%. Spending the free cast on a big
-- spell (Chain Lightning, Earth Shock) saves even more; we count the
-- average spell, so this is the safe number.
local FOCUS = { ES = true, FlS = true, FrS = true, LB = true, CL = true, FN = true }
function R.ElementalFocus(q, parts)
    local TM = ns.TalentMods
    if not TM then return nil end
    local pct, m, n = TM.Special("_clearcast", q)
    if pct <= 0 then return nil end
    local share = math.min(1, pct / 100)
    local saved = 0
    for _, p in ipairs(parts) do
        if FOCUS[p.key] and p.mana and p.mana > 0 then
            saved = saved + p.mana * share
            p.mana = p.mana * (1 - share)
            if p.lines then
                table.insert(p.lines, #p.lines, ("Elemental Focus: %s%% of these casts are free (Clearcasting)"):format(f(pct)))
            end
        end
    end
    return { pct = pct, points = n, savedPerSec = saved }
end

---------------------------------------------------------------------------
-- Mana Tide Totem
---------------------------------------------------------------------------
-- Angel (2026-11-29): a Resto talent gives you Mana Tide Totem, which
-- gives a big chunk of mana when you drop it. How much comes from its
-- tooltip. Returns nil if this character doesn't have it.
-- { gain = mana it gives, cost = its mana cost, net = gain - cost, rank }
function R.ManaTide(q)
    if q.talentPoints and (q.talentPoints["Mana Tide Totem"] or 0) <= 0 then return nil end
    local rank = ns.SpellData.Best("MTT", q.level or 60, q)
    local t = rank and rank.totem
    if not (t and t.mana) then return nil end
    local perTick = t.manaIsPercent and (q.mana or 0) * t.mana / 100 or t.mana
    local ticks = (t.duration and t.interval and t.interval > 0) and math.floor(t.duration / t.interval + 0.5) or 1
    local out = { rank = rank, perTick = perTick, ticks = ticks, cost = rank.mana or 0 }
    out.gain = perTick * ticks
    out.net = out.gain - out.cost
    return out
end

---------------------------------------------------------------------------
-- The total
---------------------------------------------------------------------------

-- q = a profile (your real one, or one with the Stat Lab changes).
-- opts.imbueKey = which weapon buff to count (nil = the best one on its own).
-- opts.setup = { buff = "WF", totem = "WFT" / "FTT" / "none" }: the weapon
--   buff AND its Air/Fire buff totem (v0.40.0, the Stat Lab: the Weapon
--   Buffs tab's best setup, or the one you picked). The totem is counted in
--   your swings (Windfury Totem's extra attacks, Flametongue Totem's fire).
--   Flametongue Totem is a Fire totem, so it takes Searing Totem's place.
-- Returns { total, parts, unit, manaNeed, manaHave, manaFactor, style }.
local TOTEM_FLAG = { WFT = "wfTotem", FTT = "ftTotem" }
local totalInner
function R.Total(q, opts)
    opts = opts or {}
    local setup = opts.setup
    if not setup then return totalInner(q, opts) end
    -- A copy, so the caller's opts don't change.
    local o = {}
    for k, v in pairs(opts) do o[k] = v end
    if setup.buff and setup.buff ~= "none" then o.imbueKey = setup.buff end
    if setup.totem == "FTT" and not o.fireTotem then o.fireTotem = "FTT" end
    local IM = ns.ImbueMath
    local prev = IM.override
    local flag = TOTEM_FLAG[setup.totem]
    IM.override = flag and { [flag] = true } or nil
    local ok, res = pcall(totalInner, q, o)
    IM.override = prev
    if not ok then error(res, 0) end
    res.setup = setup
    return res
end

function totalInner(q, opts)
    local style = opts.style or R.Style()
    local parts = {}
    local dev, farseer, strike, maelstrom, strikeBuff
    -- Racial cooldowns (Cooldowns switch): Blood Fury = more attack and
    -- spell power for the whole mix, Berserking = faster swings and casts.
    local racialCd = style.id ~= "resto" and R.RacialCooldowns(q, opts.fight or R.FightSeconds()) or nil
    if racialCd and racialCd.power then q = R.WithPowerCooldown(q, racialCd.power) end
    if style.id == "enh" then
        -- Spells first: Elemental Devastation turns their crits into melee
        -- crit, so the swings need to know how often you crit with spells.
        local fightLen = opts.fight or R.FightSeconds()
        farseer = R.Farseer(q, fightLen)
        local speedUp = speedUpOf(farseer, racialCd)
        strike = R.StrikeEvery(q)
        local spells = {}
        shockParts(q, spells)
        if R.ShieldChoice(q, style) == "lightning" then shieldPart(q, spells, opts) end
        totemPart(q, spells, opts)
        -- Free Lightning Bolts from Maelstrom Weapon (needs your melee
        -- speed, so it's worked out with your crit before Devastation).
        maelstrom = maelstromPart(q, spells, opts, speedUp, strike)
        local qm
        qm, dev = R.Devastation(q, spells)
        meleeParts(qm, opts, parts, speedUp, strike)
        strikePart(qm, parts, strike)
        for _, p in ipairs(spells) do parts[#parts + 1] = p end
        if dev and parts[1] and parts[1].key == "melee" then
            table.insert(parts[1].lines, #parts[1].lines, dev.line)
        end
        strikeBuff = R.StrikeBuff(q, parts, strike)
    elseif style.id == "ele" then
        shockParts(q, parts)
        if R.ShieldChoice(q, style) == "lightning" then shieldPart(q, parts, opts) end
        totemPart(q, parts, opts)
        boltPart(q, parts, opts, racialCd and racialCd.speed)
    else
        healPart(q, parts)
    end
    local focus = R.ElementalFocus(q, parts)
    local water = R.WaterShield(q, parts, opts.fight or R.FightSeconds(), style)

    -- Mana: can you keep this up for the whole fight? If not, every part
    -- that costs mana gets cut down to what your mana bar pays for.
    -- Mana that comes back WHILE you fight counts too: your normal regen
    -- times the share your talents keep going (Mindfulness, Improved
    -- Stormstrike; see SimMath.CombatRegen). 🔶 Mana Spring isn't counted.
    local fight = opts.fight or R.FightSeconds()
    local perSec = 0
    for _, p in ipairs(parts) do perSec = perSec + (p.mana or 0) end
    local res = { parts = parts, unit = style.unit, style = style, fight = fight, devastation = dev, focus = focus, water = water,
        farseer = farseer, strike = strike, maelstrom = maelstrom, strikeBuff = strikeBuff, racialCd = racialCd }
    local regen = ns.SimMath and ns.SimMath.CombatRegen(q) or { share = 0, from = {} }
    res.regenInfo = regen
    res.regen = regen.perSec or 0
    res.regenInFight = res.regen * fight
    res.manaNeed = perSec * fight
    res.manaBar = q.mana or 0
    -- Water Shield: mana back from its globes in this fight.
    res.waterInFight = water and water.mana or 0
    res.manaHave = res.manaBar + res.regenInFight + res.waterInFight
    res.manaFactor = res.manaNeed > 0 and math.min(1, res.manaHave / res.manaNeed) or 1
    res.spendPerSec = perSec
    -- Mana Tide Totem (Resto talent): a big chunk of mana when you drop
    -- it. Its cooldown is long, so it isn't counted in one short fight;
    -- it's added to "how long until you run out" below instead.
    res.tide = R.ManaTide(q)
    -- Fighting non-stop from a full mana bar: how long until it's empty?
    -- nil = never (your regen pays for everything).
    -- Everything that comes back a second while fighting (regen + Water
    -- Shield), for "how long until you run out".
    res.backPerSec = res.regen + res.waterInFight / fight
    local net = perSec - res.backPerSec
    if net > 1e-9 then
        res.oom = (res.manaBar + (res.tide and res.tide.net or 0)) / net
    end
    -- Big Game Hunter (Dwarf), Beast Slaying (Troll), Elemental Insight
    -- (Skyborne): more damage vs one creature type, on every damage part.
    local beast, vs = R.BeastBonus(q)
    res.beast, res.vs = beast, vs
    -- "+10% damage" buffs (Sayge's Dark Fortune, from the buff kit).
    local dmgPct = q.dmgPct or 0
    res.dmgPct = dmgPct
    -- Enemy armor on physical damage (v0.43.0).
    local armor, armorAuto = 0, false
    if style.id ~= "resto" then armor, armorAuto = R.ArmorCut(q) end
    local parry = style.id ~= "resto" and R.ParryCut(q) or 0
    res.armor, res.armorAuto, res.parry = armor, armorAuto, parry
    local total = 0
    for _, p in ipairs(parts) do
        -- Everything that multiplies this part after its own math, so the
        -- fight sim can work back to one cast (p.mult).
        p.mult = 1
        if armor > 0 and R.IsPhysical(p) then
            p.dps = p.dps * (1 - armor / 100)
            p.mult = p.mult * (1 - armor / 100)
            if p.lines then table.insert(p.lines, #p.lines, ("Enemy armor: -%s%% (physical damage, %s)"):format(f(armor, 1),
                armorAuto and "game's armor for the mob's level" or "your number")) end
        end
        if parry > 0 and R.IsPhysical(p) then
            p.dps = p.dps * (1 - parry / 100)
            p.mult = p.mult * (1 - parry / 100)
            if p.lines then table.insert(p.lines, #p.lines, ("Parried from the front: -%s%% |TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t guess"):format(f(parry))) end
        end
        if beast > 0 and p.kind ~= "heal" then p.mult = p.mult * (1 + beast / 100) end
        if dmgPct ~= 0 and p.kind ~= "heal" then p.mult = p.mult * (1 + dmgPct / 100) end
        if p.usesMana then p.mult = p.mult * res.manaFactor end
        if beast > 0 and p.kind ~= "heal" then
            p.dps = p.dps * (1 + beast / 100)
            if p.lines then table.insert(p.lines, #p.lines, ("%s: +%s%% vs %ss"):format(vs and vs.name or "Racial", f(beast), vs and vs.kind or "Beast")) end
        end
        if dmgPct ~= 0 and p.kind ~= "heal" then
            p.dps = p.dps * (1 + dmgPct / 100)
            if p.lines then table.insert(p.lines, #p.lines, ("Damage buff: +%s%%"):format(f(dmgPct))) end
        end
        p.fullDps = p.dps
        if p.usesMana then p.dps = p.dps * res.manaFactor end
        total = total + p.dps
    end
    res.total = total
    return res
end

---------------------------------------------------------------------------
-- Stat weights
---------------------------------------------------------------------------
-- step = how much we add to measure it (bigger steps smooth out rounding).
-- pawn = the stat name Pawn uses in its scale strings. 🔶 Taken from Pawn's
-- Classic-era scale format; not checked in Forever (we don't know if Pawn
-- even runs there yet).
R.WEIGHTS = {
    { key = "str",  label = "Strength",        step = 10, pawn = "Strength",
      icon = "Interface\\Icons\\Spell_Nature_Strength" },
    { key = "agi",  label = "Agility",         step = 10, pawn = "Agility",
      icon = "Interface\\Icons\\Ability_Rogue_Sprint" },
    { key = "int",  label = "Intellect",       step = 10, pawn = "Intellect",
      icon = "Interface\\Icons\\Spell_Holy_MagicalSentry" },
    { key = "sp",   label = "Spell Power",     step = 10, pawn = "SpellDamage",
      icon = "Interface\\Icons\\Spell_Nature_StarFall" },
    { key = "heal", label = "Healing",         step = 10, pawn = "Healing",
      icon = "Interface\\Icons\\Spell_Nature_HealingTouch" },
    { key = "ap",   label = "Attack Power",    step = 20, pawn = "Ap",
      icon = "Interface\\Icons\\Ability_Warrior_BattleShout" },
    { key = "crit", label = "Crit chance (per 1%)", step = 1,  pawn = "CritRating", percent = true,
      icon = "Interface\\Icons\\Ability_CriticalStrike" },
    { key = "hit",  label = "Hit chance (per 1%)",  step = 1,  pawn = "HitRating", percent = true,
      icon = "Interface\\Icons\\Ability_Marksmanship" },
    { key = "wdps", label = "Weapon DPS",      step = 2,  pawn = "Dps",
      icon = "Interface\\Icons\\INV_Sword_04" },
    -- Dodge and parry (v0.40.0, Angel): damage stats for a Shaman with
    -- Improved Stormstrike, because each one can reset Stormstrike. Only
    -- when something hits you (the Hits on you slider). 🔶 Pawn names from
    -- its Classic-era format, not checked in Forever.
    { key = "dodge", label = "Dodge (per 1%)", step = 1, pawn = "DodgeRating", percent = true,
      icon = "Interface\\Icons\\Ability_Rogue_Feint" },
    { key = "parry", label = "Parry (per 1%)", step = 1, pawn = "ParryRating", percent = true,
      icon = "Interface\\Icons\\Ability_Parry" },
    -- Spirit: only counts when mana runs short in a fight, and then only
    -- the part of your regen that keeps going while you fight.
    { key = "spi",  label = "Spirit",          step = 10, pawn = "Spirit",
      icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem" },
    { key = "sta",  label = "Stamina",         pawn = "Stamina", estimate = true,
      icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
}

-- Adds "amount" of stat "key" to profile p (with the Stat Lab's rules).
local function plus(p, baseAdd, key, amount, opts)
    local a = {}
    for k, v in pairs(baseAdd or {}) do a[k] = v end
    a[key] = (a[key] or 0) + amount
    return (ns.SimMath.Apply(p, a, opts))
end

-- How much the total goes up for 1 point of each stat, and that number in
-- "main stat" units (Strength for melee, Spell Power for casters, Healing
-- for healers).
-- p = your real profile, add = the Stat Lab sliders (weights are measured
-- WITH your changes), opts = Stat Lab options (talents, tried weapon),
-- setup = the weapon buff + totem to use (see R.Total), nil = the best
-- weapon buff on its own.
-- Returns { rows = { [key] = { gain, weight, ... } }, base, style, total }.
function R.Weights(p, add, opts, setup)
    local style = R.Style()
    local q = ns.SimMath.Apply(p, add or {}, opts)
    local now = R.Total(q, { style = style, setup = setup })
    -- Keep the same weapon buff for every test, so a buff switch doesn't
    -- make one stat look huge.
    local imbueKey
    for _, part in ipairs(now.parts) do if part.imbueKey then imbueKey = part.imbueKey end end
    local topts = { style = style, imbueKey = imbueKey, setup = setup }
    local base = R.Total(q, topts).total

    local out = { rows = {}, style = style, total = base, now = now }
    for _, w in ipairs(R.WEIGHTS) do
        if w.step then
            local t = R.Total(plus(p, add, w.key, w.step, opts), topts)
            local gain = (t.total - base) / w.step
            -- Where the gain comes from, part by part (for the tooltip).
            local byPart = {}
            for i, part in ipairs(t.parts) do
                local before = now.parts[i] and now.parts[i].key == part.key and now.parts[i].dps or 0
                local d = (part.dps - before) / w.step
                if math.abs(d) > 1e-6 then byPart[#byPart + 1] = { name = part.name, gain = d } end
            end
            out.rows[w.key] = { def = w, gain = gain, byPart = byPart, manaFactor = t.manaFactor,
                regenGain = (t.regen - now.regen) / w.step, oom = t.oom, oomNow = now.oom,
                regenKnown = now.regenInfo.how ~= "unknown" }
        end
    end
    -- Melee crit only and spell crit only, for the detail tooltip.
    for _, k in ipairs({ "mcrit", "scrit" }) do
        local t = R.Total(plus(p, add, k, 1, opts), topts)
        out.rows[k] = { gain = t.total - base }
    end

    local unit = out.rows[style.base] and out.rows[style.base].gain or 0
    out.unitGain = unit
    for _, r in pairs(out.rows) do
        r.weight = unit > 1e-9 and r.gain / unit or nil
    end
    -- Stamina: no damage, so our estimate (see RULES.staminaShare).
    out.rows.sta = { def = R.WEIGHTS[#R.WEIGHTS], weight = unit > 1e-9 and R.RULES.staminaShare or nil, estimate = true }
    return out
end

---------------------------------------------------------------------------
-- Copy-ready text
---------------------------------------------------------------------------

local function round2(x) return math.floor(x * 100 + 0.5) / 100 end

-- A Pawn scale string, like:
--   ( Pawn: v1: "Earthen Shrink Melee": Strength=1, Agility=0.62, ... )
-- Stats worth 0 are left out.
function R.PawnString(w)
    local parts = {}
    for _, def in ipairs(R.WEIGHTS) do
        local r = w.rows[def.key]
        local v = r and r.weight and round2(r.weight)
        if v and v > 0 then parts[#parts + 1] = ("%s=%s"):format(def.pawn, ns.fmt(v, 2)) end
    end
    return ('( Pawn: v1: "Earthen Shrink %s": %s )'):format(w.style.short, table.concat(parts, ", "))
end

-- A plain list for any other addon, or for writing down.
function R.PlainList(w)
    local parts = {}
    for _, def in ipairs(R.WEIGHTS) do
        local r = w.rows[def.key]
        if r and r.weight then parts[#parts + 1] = ("%s %s"):format(def.label, ns.fmt(round2(r.weight), 2)) end
    end
    return table.concat(parts, ", ")
end
