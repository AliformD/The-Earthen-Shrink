-- The Earthen Shrink: hit chance and crit chance, in one place
--
-- Angel asked: "what does Crit (1%) and Hit (1%) actually MEAN?" This file
-- holds every rule about them, so the Stat Lab, the Weapon Buffs tab and the
-- spell math all use the same numbers.
--
-- Plain words:
--   * Crit CHANCE = how often a hit is a critical hit (the big yellow number).
--     "1% crit" = one PERCENTAGE POINT, like going from 9.6% to 10.6%.
--   * Crit DAMAGE = how much bigger a crit is. Melee crits do double (+100%),
--     spell crits do one and a half (+50%). 🔶 Classic numbers.
--   * Hit chance = fewer misses. Once you never miss, more hit does nothing.
--     That point is the "hit cap". It is higher against bosses.
--
-- What we know about Forever (checked 2026-11-12):
--   * Blizzard (WoW Forever Deep Dive, Sept 2026, via method.gg and
--     rankedboost.com): melee, ranged and spell HIT are one combined stat, and
--     so is CRIT. So 1% crit or hit from gear helps melee AND spells.
--   * Whether gear says "+1% crit" or "+14 crit rating" is NOT settled: sites
--     disagree. The item reader understands both (rating needs the game to
--     tell us how much rating = 1%).
--   * Hit cap: Blizzard has not announced one. The caps below are Classic
--     numbers 🔶.
--
-- C# comparison: a static class with constants and small pure functions.

local _, ns = ...
local H = {}
ns.HitCrit = H

H.RULES = {
    -- 🔶 Classic: you miss a same-level mob 5% of the time with melee, and a
    -- boss (3 levels higher) about 9% (8% plus 1% that weapon skill hides).
    -- That is also the most melee hit that does anything ("hit cap").
    meleeMiss = { same = 5, boss = 9 },
    -- 🔶 Classic: spells miss a same-level mob 4% and a boss 17%. 1% of that
    -- can never be removed, so the useful spell hit cap is 3% / 16%.
    spellMiss = { same = 3, boss = 16 },
    spellAlwaysMiss = 1,
    -- 🔶 Classic: a mob dodges 5% of your melee attacks (from the front or back).
    dodge = 5,
    -- 🔶 Classic, Shaman: 20 Agility = 1% melee crit.
    agiPerCrit = 20,
    -- 🔶 Classic: Intellect for 1% spell crit, about 59.5 at level 60.
    intPerCrit = function(level) return 10 + 49.5 * (level / 60) end,
    -- 🔶 Flurry (Enhancement talent): after a crit, your next 3 swings are
    -- faster. Nov 2 beta notes said 6% to 30% (6% per point). The talent's
    -- own text wins if the addon can read it.
    flurryPerPoint = 6,
    flurrySwings = 3,
}

-- Who you fight. Only the Stat Lab lets you pick; other tabs use "same".
H.TARGETS = {
    same = { id = "same", name = "Same level mob", short = "same level" },
    boss = { id = "boss", name = "Boss (+3 levels)", short = "boss +3" },
}

function H.Target(p)
    local id = p and p.target or "same"
    return H.TARGETS[id] or H.TARGETS.same
end

-- Hit caps for this target: melee, spell (in %).
function H.Caps(p)
    local t = H.Target(p).id
    return H.RULES.meleeMiss[t], H.RULES.spellMiss[t]
end

-- Chance a melee swing lands (not a miss, not a dodge), 0 to 1.
function H.LandChance(p)
    local melee = H.Caps(p)
    local miss = math.max(0, melee - (p.hit or 0))
    return math.max(0, 1 - (miss + H.RULES.dodge) / 100)
end

-- Spell hit in %: the game's number, plus Maelstrom Weapon's spell hit
-- (Dec 2026 hotfix) when the game's number doesn't have it yet, or when
-- the Stat Lab tries other points. See Math/Tuning.lua.
function H.SpellHit(p)
    local extra = ns.Tuning and ns.Tuning.ExtraSpellHit(p) or 0
    return math.max(0, (p.spellHit or p.hit or 0) + extra)
end

-- Chance a spell hits, 0 to 1.
function H.SpellHitChance(p)
    local _, spell = H.Caps(p)
    local miss = math.max(0, spell - H.SpellHit(p)) + H.RULES.spellAlwaysMiss
    return math.max(0, 1 - miss / 100)
end

---------------------------------------------------------------------------
-- How much Agility / Intellect = 1% crit
---------------------------------------------------------------------------
-- We ask the game first: "how much crit does your Agility give you?" and
-- divide your Agility by it. If the game can't answer, we use the Classic
-- rule (🔶). Returns { agi, agiFromGame, int, intFromGame }.
local function effStat(i)
    local _, eff = ns.try(UnitStat, "player", i)
    return ns.clean(eff)
end

function H.Conversions(level)
    level = level or (UnitLevel and UnitLevel("player")) or 60
    local out = { agi = H.RULES.agiPerCrit, int = H.RULES.intPerCrit(level) }
    local agi = effStat(2)
    local fromAgi = ns.clean(ns.try(GetCritChanceFromAgility, "player"))
    if agi and fromAgi and fromAgi > 0.05 then out.agi, out.agiFromGame = agi / fromAgi, true end
    local int = effStat(4)
    local fromInt = ns.clean(ns.try(GetSpellCritChanceFromIntellect, "player"))
    if int and fromInt and fromInt > 0.05 then out.int, out.intFromGame = int / fromInt, true end
    return out
end

---------------------------------------------------------------------------
-- Ratings (in case Forever gear says "crit rating" instead of "%")
---------------------------------------------------------------------------
-- How much rating = 1%, read from your own rating. nil if the game has no
-- ratings or you have none yet.
local CR = { crit = { "CR_CRIT_MELEE", 9 }, hit = { "CR_HIT_MELEE", 6 } }
function H.RatingPerPercent(kind)
    local c = CR[kind]
    if not c then return nil end
    local id = _G[c[1]] or c[2]
    local rating = ns.clean(ns.try(GetCombatRating, id))
    local bonus = ns.clean(ns.try(GetCombatRatingBonus, id))
    if rating and bonus and rating > 0 and bonus > 0 then return rating / bonus end
    return nil
end

-- The % bonus your rating gives right now (0 if no ratings in this game).
function H.RatingBonus(kind)
    local c = CR[kind]
    if not c then return 0 end
    local b = ns.clean(ns.try(GetCombatRatingBonus, _G[c[1]] or c[2]))
    return (type(b) == "number" and b > 0) and b or 0
end

---------------------------------------------------------------------------
-- Where your hit comes from
---------------------------------------------------------------------------
-- Angel (2026-11-12): Dwarves get hit for free, and almost every Shaman
-- takes a Restoration talent that gives hit. We don't type those in: we
-- read every talent you have points in and every passive spell you know,
-- and keep the ones whose text says "chance to hit". The number comes from
-- that text. The TOTAL always comes from the game (GetHitModifier), so
-- even if we miss a piece here, the math still uses the right total.
local function hitPct(text)
    if type(text) ~= "string" then return nil end
    local low = text:lower()
    if not low:find("chance to hit") then return nil end
    return tonumber(low:match("chance to hit[^%d]-by (%d+%.?%d*)%%")) or 0
end

local function spellDesc(id)
    if not id then return nil end
    return ns.clean(C_Spell and ns.try(C_Spell.GetSpellDescription, id) or ns.try(GetSpellDescription, id))
end

-- Passive spells in your spell book (racials are in the first tab).
local function bookSpells()
    local out = {}
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookItemInfo then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        for line = 1, (ns.try(C_SpellBook.GetNumSpellBookSkillLines) or 0) do
            local info = ns.try(C_SpellBook.GetSpellBookSkillLineInfo, line)
            if type(info) == "table" and info.itemIndexOffset then
                for i = info.itemIndexOffset + 1, info.itemIndexOffset + (info.numSpellBookItems or 0) do
                    local it = ns.try(C_SpellBook.GetSpellBookItemInfo, i, bank)
                    if type(it) == "table" and it.spellID then out[#out + 1] = { name = it.name, id = it.spellID, sub = it.subName } end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        for tab = 1, (ns.try(GetNumSpellTabs) or 0) do
            local _, _, offset, num = ns.try(GetSpellTabInfo, tab)
            for i = (offset or 0) + 1, (offset or 0) + (num or 0) do
                local name, sub, id = ns.try(GetSpellBookItemName, i, BOOKTYPE_SPELL or "spell")
                if name then out[#out + 1] = { name = name, id = id, sub = sub } end
            end
        end
    end
    return out
end

-- Returns { total, parts = { { name, pct, kind, text } }, other }.
-- kind = "talent", "racial/passive", "rating", "gear and other".
function H.HitSources(p)
    local parts, seen, sum = {}, {}, 0
    for _, t in ipairs(ns.Talents and ns.Talents.Owned and ns.Talents.Owned() or {}) do
        local text = ns.Talents.Description(t.name)
        local pct = hitPct(text)
        if pct and not seen[t.name] then
            seen[t.name] = true
            parts[#parts + 1] = { name = ("%s (%d/%s)"):format(t.name, t.rank, t.max or "?"), pct = pct, kind = "talent", text = text }
            sum = sum + pct
        end
    end
    for _, s in ipairs(bookSpells()) do
        local text = spellDesc(s.id)
        local pct = hitPct(text)
        if pct and not seen[s.name] then
            seen[s.name] = true
            parts[#parts + 1] = { name = s.name, pct = pct, kind = "racial/passive", text = text }
            sum = sum + pct
        end
    end
    local hp = p and p.hitParts or {}
    if (hp.rating or 0) > 0 then
        parts[#parts + 1] = { name = "Hit rating on gear", pct = hp.rating, kind = "rating" }
        sum = sum + hp.rating
    end
    local total = p and p.hit or 0
    local other = total - sum
    return { total = total, parts = parts, other = other }
end

---------------------------------------------------------------------------
-- Racials (Angel, 2026-12-07: "make sure racials that affect combat stats
-- are detected")
---------------------------------------------------------------------------
-- Read from your spell book like talents are: every spell whose sub-text
-- says "Racial" (Forever shows "Racial" and "Racial Passive"). What each one
-- does comes from its own text. Angel's Dwarf (export, 2026-12-06):
--   Artisan's Precision: "Increases your chance to hit with all spells and
--     attacks by 1%."  (already inside the game's hit number)
--   Big Game Hunter: "Damage dealt versus Beasts increased by 5%."
--   Stoneform: 10% less physical damage taken for 8 sec (no damage change)
-- If the spell book gives nothing, RACE_BACKUP names what web guides say
-- (marked "web") so the row isn't empty. 🔶 Not checked in game.
H.RACE_BACKUP = {
    Dwarf = { { name = "Artisan's Precision", what = "+1% hit, spells and attacks" },
              { name = "Big Game Hunter", what = "+5% damage vs Beasts" } },
    Orc = { { name = "Blood Fury", what = "+10% attack and spell power for 15 sec (2 min cooldown)" } },
    Troll = { { name = "Berserking", what = "+10% attack and casting speed for 15 sec (3 min cooldown)" } },
    Tauren = { { name = "Endurance", what = "+5% health" } },
}

-- What a racial does, in a few words, from its text.
function H.RacialEffect(text)
    if type(text) ~= "string" then return nil end
    local low = text:lower()
    local hit = hitPct(text)
    if hit and hit > 0 then return ("+%s%% hit"):format(ns.fmt(hit)), { hit = hit } end
    local beast = tonumber(low:match("versus beasts increased by (%d+%.?%d*)%%") or low:match("against beasts by (%d+%.?%d*)%%"))
    if beast then return ("+%s%% damage vs Beasts"):format(ns.fmt(beast)), { beast = beast } end
    local haste = tonumber(low:match("speed by (%d+%.?%d*)%%"))
    if haste then return ("+%s%% speed"):format(ns.fmt(haste)), { haste = haste } end
    local power = tonumber(low:match("attack power[^%d]-by (%d+%.?%d*)%%"))
    if power then return ("+%s%% attack power"):format(ns.fmt(power)), { power = power } end
    local hp = tonumber(low:match("health by (%d+%.?%d*)%%"))
    if hp then return ("+%s%% health"):format(ns.fmt(hp)), { health = hp } end
    return "no damage change", {}
end

local racialCache, racialTime
-- Returns a list of { name, text, what, fx, source = "game" or "web" }.
function H.Racials()
    local now = GetTime and ns.try(GetTime) or 0
    if racialCache and racialTime and now - racialTime < 30 then return racialCache end
    local out = {}
    for _, s in ipairs(bookSpells()) do
        if type(s.sub) == "string" and s.sub:lower():find("racial") then
            local text = spellDesc(s.id)
            local what, fx = H.RacialEffect(text)
            out[#out + 1] = { name = s.name, text = text, what = what or "?", fx = fx or {}, source = "game" }
        end
    end
    if #out == 0 then
        local race = UnitRace and select(2, ns.try(UnitRace, "player"))
        for _, r in ipairs(H.RACE_BACKUP[race or ""] or {}) do
            out[#out + 1] = { name = r.name, what = r.what, fx = {}, source = "web" }
        end
    end
    racialCache, racialTime = out, now
    return out
end

-- Read the spell book again next time (new spells learned, or a test).
function H.ResetRacials() racialCache = nil end
if ns.on then ns.on("SPELLS_CHANGED", function() racialCache = nil end) end

-- Big Game Hunter's % (read from your spell book), or 0.
function H.BeastBonus()
    for _, r in ipairs(H.Racials()) do
        if r.fx and r.fx.beast then return r.fx.beast end
    end
    return 0
end

---------------------------------------------------------------------------
-- Flurry
---------------------------------------------------------------------------
-- Returns { points, pct = attack speed per proc (%), fromText } or nil.
-- p (optional) = a profile with talentPoints (Stat Lab, inspect); else yours.
-- The text for that many points comes from Data/TalentData.lua (before
-- v0.21 the game's rank 1 text was read, so 5/5 counted as 6%, not 30%).
function H.Flurry(p)
    local points
    if p and p.talentPoints then points = p.talentPoints["Flurry"] end
    if points == nil then points = ns.Talents and ns.Talents.Rank("Flurry") end
    if not points or points <= 0 then return nil end
    local text = ns.Talents.Description("Flurry", points)
    local pct = text and tonumber(text:lower():match("attack speed by (%d+)%%"))
    if pct then return { points = points, pct = pct, fromText = true } end
    return { points = points, pct = points * H.RULES.flurryPerPoint }
end

-- How much faster you swing on average with Flurry, as a multiplier (1 =
-- no change). uptime = chance at least one of your last 3 swings crit.
-- Same, but for a given crit chance and with extra attacks counted
-- (Angel, 2026-12-01): Windfury's extra attacks can crit too, and each crit
-- starts Flurry. So a swing "starts Flurry" if the swing crits OR one of
-- the extra attacks it gives crits.
-- procs = list of { chance = %, attacks = n } (Windfury Weapon/Totem),
-- land = chance a hit lands. Returns factor, flurry info, uptime.
-- 🔶 Classic rule, not tested in Forever: we don't count extra attacks
-- using up Flurry charges.
function H.FlurryFactorWith(p, critPct, procs, land)
    local fl = H.Flurry(p)
    if not fl then return 1, nil, 0 end
    local c = math.max(0, math.min(1, (critPct or 0) / 100))
    local noCrit = 1 - c
    for _, pr in ipairs(procs or {}) do
        if pr.chance then
            noCrit = noCrit * (1 - (land or 1) * pr.chance / 100 * (1 - (1 - c) ^ (pr.attacks or 1)))
        end
    end
    local uptime = 1 - noCrit ^ H.RULES.flurrySwings
    return 1 + uptime * fl.pct / 100, fl, uptime
end

function H.FlurryFactor(p)
    local fl = H.Flurry(p)
    if not fl then return 1, nil end
    local c = math.min(1, (p.meleeCrit or 0) / 100)
    local uptime = 1 - (1 - c) ^ H.RULES.flurrySwings
    fl.uptime = uptime
    return 1 + uptime * fl.pct / 100, fl
end
