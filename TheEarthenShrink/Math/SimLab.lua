-- The Earthen Shrink: Stat Lab math
--
-- "What if I had 17 more Strength?" We take your real character (read from
-- the game, like every other tab), add the extra stats, and run the same
-- spell math again. Nothing is equipped and nothing changes in the game.
--
-- How extra stats turn into the numbers the math uses:

local _, ns = ...
local S = {}
ns.SimMath = S

S.RULES = {
    apPerStr = 2,             -- 1 Strength = 2 attack power for a Shaman
    -- Agility / Intellect per 1% crit: asked from the game, else the
    -- standard rule. See Math/HitCrit.lua (H.Conversions).
    manaPerInt = 15,          -- 1 Intellect = 15 mana
    -- Mental Dexterity (Enhancement talent, 3 points): attack power from
    -- Intellect. The shaman patch is live:
    -- 33% / 66% / 100% of Intellect for 1 / 2 / 3 points. The talent's own
    -- text wins when the addon can read it (see MentalDexRatio).
    mentalDexApPerInt = 1.0,     -- with all points
    -- Mental Quickness (Enhancement talent): spell damage and healing from
    -- Intellect. 30% of Intellect at max rank.
    -- We split that evenly over the ranks the game says it has (2 ranks =
    -- 15% each, 3 ranks = 10% each). The talent's own text wins when the
    -- addon can read it (see MentalQuickRatio).
    mentalQuickSpPerIntMax = 0.30,
    -- Mana back per second for 1 Spirit, OLD CLASSIC Shaman rule
    -- (Spirit ÷ 5 every 2 sec). Only used until the addon has seen your
    -- Spirit change in game and measured it (see S.RegenPerSpirit).
    regenPerSpirit = 0.1,
}

---------------------------------------------------------------------------
-- Talents the Stat Lab knows about
---------------------------------------------------------------------------
-- By default the points come from your character (read from the game).
-- You can turn a talent off ("I don't have it") or set other points to
-- test a different build. "Reset" goes back to your real talents.
--   db.simTalents[key] = { points = n or nil, off = true or nil }
-- maxFallback = the max points we use only if the game doesn't tell us.
S.TALENTS = {
    { key = "MD", name = "Mental Dexterity", what = "Intellect gives attack power",
      maxFallback = 3 },   -- 3 ranks in Forever
    { key = "MQ", name = "Mental Quickness", what = "Intellect gives spell power",
      maxFallback = 3 },   -- the game's number wins when the addon can read it
    -- Talents that change weapon buffs (both
    -- change Rockbiter). HOW MUCH is read from the talent's own text by
    -- Math/TalentMods.lua; nothing here is a typed-in number.
    { key = "EW", name = "Elemental Weapons", what = "Makes weapon buffs stronger (read from the talent text)",
      maxFallback = 3, buff = true },   -- the game's max wins when it can be read
    { key = "SW", name = "Spirit Weapons", what = "Changes weapon buffs (read from the talent text)",
      maxFallback = 3, buff = true },   -- the game's max wins when it can be read
}
S.TALENT_BY_KEY = {}
for _, t in ipairs(S.TALENTS) do S.TALENT_BY_KEY[t.key] = t end

local function talentDb(key)
    local db = ns.db()
    db.simTalents = db.simTalents or {}
    db.simTalents[key] = db.simTalents[key] or {}
    return db.simTalents[key]
end

-- Everything about one talent for the Stat Lab:
--   real   = your points, read from the game (nil if the addon can't tell)
--   max    = most points it can have (from the game, else maxFallback)
--   points = the points the Stat Lab uses now (0 when turned off)
--   set    = the points you picked (or real), even while turned off
--   on     = the "I have it" tick
--   changed = true if you changed anything from your real talents
function S.Talent(key)
    local t = S.TALENT_BY_KEY[key]
    local real, max = nil, nil
    if ns.Talents then real, max = ns.Talents.Rank(t.name) end
    -- Same points the spell math uses, if this way of asking didn't work.
    if real == nil and ns.TalentMods then real = (ns.TalentMods.RealPoints() or {})[t.name] end
    local maxFromGame = max ~= nil and max > 0
    local data = ns.TALENT_DATA_BY_NAME and ns.TALENT_DATA_BY_NAME[t.name]
    if not maxFromGame and data then max, maxFromGame = data.max, true end
    max = maxFromGame and max or t.maxFallback
    local d = talentDb(key)
    -- Settings from v0.9 (a tick box and a number) carry over once, but
    -- only if the game doesn't tell us your real talents.
    local db = ns.db()
    if real == nil and not d.migrated then
        d.migrated = true
        if key == "MD" and db.simMentalDex then d.points = max end
        if key == "MQ" and type(db.simMentalQuick) == "number" then d.points = db.simMentalQuick end
    end
    local set = d.points or real or 0
    set = math.max(0, math.min(max, set))
    local on = not d.off and set > 0
    return {
        key = key, name = t.name, what = t.what, real = real, max = max, maxFromGame = maxFromGame,
        set = set, on = on, points = on and set or 0,
        changed = (d.points ~= nil and d.points ~= real) or (d.off ~= nil and set > 0),
    }
end

-- Tick "I have it" on or off.
function S.SetTalentOn(key, on)
    local d = talentDb(key)
    local info = S.Talent(key)
    if on then
        d.off = nil
        if info.set == 0 then d.points = 1 end     -- ticking it with 0 points means at least 1
    else
        d.off = true
    end
end

-- Pick the points (the slider). 0 points also clears the tick.
function S.SetTalentPoints(key, n)
    local d = talentDb(key)
    d.points = math.floor(n + 0.5)
    d.off = nil
end

-- Back to the talents your character really has.
function S.ResetTalents()
    local db = ns.db()
    db.simTalents = db.simTalents or {}
    for _, t in ipairs(S.TALENTS) do db.simTalents[t.key] = { migrated = true } end
    db.simTalentPts = {}
end

---------------------------------------------------------------------------
-- Any talent (the Stat Lab "Talents" view)
---------------------------------------------------------------------------
-- The four talents in S.TALENTS (MD, MQ, EW, SW) keep their own settings
-- (db.simTalents). Every other talent: db.simTalentPts[name] = points
-- you picked to try (nil = your real points).
local KEY_BY_NAME = {}
for _, t in ipairs(S.TALENTS) do KEY_BY_NAME[t.name] = t.key end

-- Returns { name, real, max, points, changed } for any talent name.
function S.AnyTalent(name)
    if KEY_BY_NAME[name] then
        local t = S.Talent(KEY_BY_NAME[name])
        return { name = name, real = t.real, max = t.max, points = t.points, changed = t.changed, key = t.key }
    end
    local data = ns.TALENT_DATA_BY_NAME and ns.TALENT_DATA_BY_NAME[name]
    local real = (ns.TalentMods and ns.TalentMods.RealPoints() or {})[name]
    local max = data and data.max or 1
    local picked = (ns.db().simTalentPts or {})[name]
    local points = math.max(0, math.min(max, picked or real or 0))
    return { name = name, real = real, max = max, points = points, changed = picked ~= nil and picked ~= (real or 0) }
end

-- Try n points in a talent (nil = back to your real points).
function S.SetAnyTalent(name, n)
    if KEY_BY_NAME[name] then
        S.SetTalentPoints(KEY_BY_NAME[name], n or (S.Talent(KEY_BY_NAME[name]).real or 0))
        return
    end
    local db = ns.db()
    db.simTalentPts = db.simTalentPts or {}
    db.simTalentPts[name] = n
end

---------------------------------------------------------------------------
-- Talent rows (the Talents list on the left)
---------------------------------------------------------------------------
-- A row shows one talent: a short key ("MD") = one of the 4 talents with
-- their own settings (S.TALENTS), a name = any other talent.
-- Short "what it does" for some talents (shown when hovering a row).
S.TALENT_WHAT = {
    ["Concussion"] = "Lightning Bolt, Chain Lightning and Earth Shock hit harder",
    ["Call of Thunder"] = "More crit on Lightning Bolt and Chain Lightning, and they cost half the mana",
    ["Lightning Overload"] = "Lightning Bolt and Chain Lightning sometimes cast a free half-damage copy",
    ["Elemental Fury"] = "Spell crits hit much harder",
    ["Purification"] = "All your heals are stronger",
    ["Healing Way"] = "Healing Wave heals more",
    ["Tidal Mastery"] = "More crit on your heals",
    ["Water Shield"] = "Mana back when you're hit or a spell crits",
}

-- One talent row. Same fields as S.Talent: name, what, real, max,
-- set, on, points, changed, plus key (only for the 4 in S.TALENTS).
function S.SlotTalent(entry)
    if S.TALENT_BY_KEY[entry] then return S.Talent(entry) end
    local a = S.AnyTalent(entry)
    local data = ns.TALENT_DATA_BY_NAME and ns.TALENT_DATA_BY_NAME[entry]
    return {
        name = entry, what = S.TALENT_WHAT[entry] or "", real = a.real, max = a.max, maxFromGame = data ~= nil,
        set = a.points, on = a.points > 0, points = a.points, changed = a.changed,
    }
end

-- The slider on a row.
function S.SetSlotPoints(entry, n)
    if S.TALENT_BY_KEY[entry] then return S.SetTalentPoints(entry, n) end
    n = math.floor((tonumber(n) or 0) + 0.5)
    local real = S.AnyTalent(entry).real or 0
    S.SetAnyTalent(entry, n ~= real and n or nil)
end

-- The tick box on a row: off = 0 points, on = your points (at least 1).
function S.SetSlotOn(entry, on)
    if S.TALENT_BY_KEY[entry] then return S.SetTalentOn(entry, on) end
    local a = S.AnyTalent(entry)
    if on then
        S.SetSlotPoints(entry, (a.real and a.real > 0) and a.real or 1)
    else
        S.SetSlotPoints(entry, 0)
    end
end

---------------------------------------------------------------------------
-- Every talent a spec can reach (docs/talent-map.md)
---------------------------------------------------------------------------
-- "the addon should show more than just four talent
-- points" - also the ones you COULD take. From the talent map: 7 rows per tree, each row needs 5 more points in that
-- tree, the capstone costs 31 points, and the 20 points left over reach
-- row 4 of another tree at most.
-- Row of each talent in its tree (1 = top, 7 = capstone).
S.TALENT_ROW = {
    -- Elemental
    ["Convection"] = 1, ["Concussion"] = 1,
    ["Elemental Devastation"] = 2, ["Reverberation"] = 2, ["Elemental Alacrity"] = 2, ["Call of Flame"] = 2,
    ["Elemental Focus"] = 3, ["Elemental Warding"] = 3,
    ["Trial by Fire"] = 4, ["Eye of the Storm"] = 4, ["Earthbound"] = 4,
    ["Elemental Reach"] = 5, ["Call of Thunder"] = 5, ["Lightning Overload"] = 5,
    ["Elemental Fury"] = 6, ["Lightning Mastery"] = 7,
    -- Enhancement
    ["Earth's Grasp"] = 1, ["Thundering Strikes"] = 1, ["Ancestral Knowledge"] = 1,
    ["Guardian Totems"] = 2, ["Mental Dexterity"] = 2, ["Improved Lightning Shield"] = 2,
    ["Elemental Weapons"] = 3, ["Shamanistic Focus"] = 3, ["Anticipation"] = 3,
    ["Toughness"] = 4, ["Flurry"] = 4, ["Stormstrike"] = 4, ["Improved Ghost Wolf"] = 4,
    ["Spirit Weapons"] = 5, ["Mental Quickness"] = 5, ["Improved Stormstrike"] = 5,
    ["Maelstrom Weapon"] = 6, ["Rage of the Farseer"] = 7,
    -- Restoration
    ["Improved Healing Wave"] = 1, ["Tidal Focus"] = 1,
    ["Mindfulness"] = 2, ["Natural Grace"] = 2, ["Totemic Focus"] = 2, ["Improved Reincarnation"] = 2,
    ["Ancestral Healing"] = 3, ["Healing Focus"] = 3, ["Water Shield"] = 3,
    ["Tidal Mastery"] = 4, ["Restorative Totems"] = 4, ["Mana Tide Totem"] = 4,
    ["Healing Way"] = 5, ["Nature's Swiftness"] = 5,
    ["Purification"] = 6, ["Riptide"] = 7,
}
S.CAPSTONE = { Elemental = "Lightning Mastery", Enhancement = "Rage of the Farseer", Restoration = "Riptide" }
S.STYLE_TREE = { ele = "Elemental", enh = "Enhancement", resto = "Restoration" }
S.TREE_STYLE = { Elemental = "ele", Enhancement = "enh", Restoration = "resto" }
S.POINTS_PER_ROW = 5

-- Talents that change the numbers for each play style, main tree first,
-- then what the spare points can reach in the other trees (rows 1-4).
-- Only talents the Stat Lab math really uses are listed.
S.SPEC_TALENTS = {
    enh = {
        "Thundering Strikes", "Ancestral Knowledge", "Mental Dexterity", "Improved Lightning Shield",
        "Elemental Weapons", "Shamanistic Focus", "Flurry", "Spirit Weapons", "Mental Quickness",
        "Improved Stormstrike", "Maelstrom Weapon", "Rage of the Farseer",
        "Convection", "Concussion", "Elemental Devastation", "Reverberation", "Call of Flame", "Elemental Focus",
        "Tidal Focus", "Mindfulness", "Totemic Focus", "Water Shield",
    },
    ele = {
        "Convection", "Concussion", "Reverberation", "Elemental Alacrity", "Call of Flame", "Elemental Focus",
        "Call of Thunder", "Lightning Overload", "Elemental Fury", "Lightning Mastery",
        "Thundering Strikes", "Ancestral Knowledge", "Improved Lightning Shield", "Shamanistic Focus",
        "Tidal Focus", "Mindfulness", "Totemic Focus", "Water Shield",
    },
    resto = {
        "Improved Healing Wave", "Tidal Focus", "Mindfulness", "Totemic Focus", "Water Shield",
        "Tidal Mastery", "Mana Tide Totem", "Healing Way", "Purification",
        "Thundering Strikes", "Ancestral Knowledge",
    },
}

function S.SpecTalents(styleId)
    styleId = styleId or (ns.Rotation and ns.Rotation.Style().id) or "enh"
    local out = {}
    for _, name in ipairs(S.SPEC_TALENTS[styleId] or S.SPEC_TALENTS.enh) do
        -- Only talents this game has (a patch could rename one).
        if not ns.TALENT_DATA_BY_NAME or ns.TALENT_DATA_BY_NAME[name] then out[#out + 1] = name end
    end
    return out
end

function S.TreeOf(name)
    local d = ns.TALENT_DATA_BY_NAME and ns.TALENT_DATA_BY_NAME[name]
    return d and d.tree
end

-- Points per tree for a points map: { Elemental = 0, Enhancement = 34, ... }.
function S.TreePoints(points)
    local t = { Elemental = 0, Enhancement = 0, Restoration = 0 }
    for name, n in pairs(points or {}) do
        local tree = S.TreeOf(name)
        if tree and t[tree] and (n or 0) > 0 then t[tree] = t[tree] + n end
    end
    return t
end

-- Talent points a character has at this level (1 a level from 10: your
-- export showed 42 at level 51, so 51 at 60).
function S.PointsAtLevel(level)
    return math.max(0, math.min(51, (level or 60) - 9))
end

-- Points you really have in game: spent, plus unspent if the game says
-- (0 if it won't say).
function S.RealPointsSpent()
    local total = 0
    for _, t in ipairs(ns.Talents and ns.Talents.Owned and ns.Talents.Owned() or {}) do
        total = total + (t.rank or 0)
    end
    local unspent = UnitCharacterPoints and ns.clean(ns.try(UnitCharacterPoints, "player"))
    if type(unspent) == "number" and unspent > 0 then total = total + unspent end
    return total
end

-- Points this character can spend. Usually PointsAtLevel, but an account
-- perk (a "legacy" point) lets some characters start talents at level 5,
-- so if you have really spent more, that many are allowed too.
-- Only for YOUR level (a check for another level uses the formula alone).
function S.PointsAllowed(level)
    local base = S.PointsAtLevel(level)
    local mine = UnitLevel and ns.try(UnitLevel, "player")
    if level and mine and level ~= mine then return base end
    return math.min(51, math.max(base, S.RealPointsSpent()))
end

-- The level a character first can put a point in this talent, or nil if
-- the addon doesn't know its row. A talent in row r needs 5 x (r - 1)
-- points above it, plus the point itself; the first point comes at level
-- 10 (earlier with the account perk: then the extra points count too).
function S.TalentNeedLevel(name, level)
    local row = S.TALENT_ROW[name]
    if not row then return nil end
    local need = S.POINTS_PER_ROW * (row - 1) + 1
    local extra = level and (S.PointsAllowed(level) - S.PointsAtLevel(level)) or 0
    return math.max(1, need + 9 - extra)
end

-- Could this build really exist? Returns spent, allowed, and a list of
-- problems in plain words (empty = fine).
function S.BuildCheck(points, level)
    local problems = {}
    local spent = 0
    for _, n in pairs(points or {}) do spent = spent + math.max(0, n or 0) end
    local allowed = S.PointsAllowed(level)
    if spent > allowed then
        problems[#problems + 1] = ("%d points used, but level %d only has %d"):format(spent, level or 60, allowed)
    end
    -- Rows: a talent in row r needs 5 x (r - 1) points in that tree's rows above it.
    local above = {}
    for name, n in pairs(points or {}) do
        local tree, row = S.TreeOf(name), S.TALENT_ROW[name]
        if tree and row and (n or 0) > 0 then
            above[tree] = above[tree] or {}
            above[tree][row] = (above[tree][row] or 0) + n
        end
    end
    for name, n in pairs(points or {}) do
        local tree, row = S.TreeOf(name), S.TALENT_ROW[name]
        if tree and row and row > 1 and (n or 0) > 0 then
            local need, have = S.POINTS_PER_ROW * (row - 1), 0
            for r = 1, row - 1 do have = have + ((above[tree] or {})[r] or 0) end
            if have < need then
                problems[#problems + 1] = ("%s (row %d) needs %d points above it in %s, this build has %d"):format(name, row, need, tree, have)
            end
        end
    end
    table.sort(problems)
    return spent, allowed, problems
end

-- Which spec a points map is: the tree whose capstone they have, else the
-- tree with the most points (a Shaman with only 5 points, all in
-- Restoration, counts as Restoration).
-- Returns style id ("enh"/"ele"/"resto") or nil with no points, the tree
-- name, and points per tree.
function S.SpecOf(points)
    local per = S.TreePoints(points)
    for tree, cap in pairs(S.CAPSTONE) do
        if ((points or {})[cap] or 0) > 0 then return S.TREE_STYLE[tree], tree, per, true end
    end
    local bestTree, bestN = nil, 0
    for _, tree in ipairs({ "Enhancement", "Elemental", "Restoration" }) do
        if per[tree] > bestN then bestTree, bestN = tree, per[tree] end
    end
    if not bestTree then return nil, nil, per, false end
    return S.TREE_STYLE[bestTree], bestTree, per, false
end

-- The points the Stat Lab uses now (your real ones plus anything you tried).
function S.TryPoints() return S.TalentOpts().talentPoints end

-- True if you changed any talent in the Stat Lab.
function S.AnyTalentChanged()
    for name in pairs(ns.db().simTalentPts or {}) do
        if S.AnyTalent(name).changed then return true end
    end
    for _, t in ipairs(S.TALENTS) do if S.Talent(t.key).changed then return true end end
    return false
end

-- Talent options like TalentOpts, with one talent set to n points.
function S.TalentOptsWith(name, n)
    local o = S.TalentOpts()
    local pts = {}
    for k, v in pairs(o.talentPoints) do pts[k] = v end
    pts[name] = n
    o.talentPoints = pts
    if name == "Mental Dexterity" then o.mentalDex = n end
    if name == "Mental Quickness" then o.mentalQuick = n end
    return o
end

-- Attack power per Intellect from ONE point of Mental Dexterity. From the
-- talent's own text if we can read it, otherwise the rule above.
-- Returns ratio per point, source.
-- From the game's text for the top rank (Data/TalentData.lua): "...equal to 100% of your Intellect" over 3 ranks = 1/3 per
-- point. Returns ratio per point, or nil if that file doesn't have it.
local function ratioFromData(name)
    local d = ns.TALENT_DATA_BY_NAME and ns.TALENT_DATA_BY_NAME[name]
    local top = d and d.ranks[#d.ranks]
    local pct = top and tonumber(top:lower():match("(%d+)%% of your intellect"))
    if pct and #d.ranks > 0 then return pct / 100 / #d.ranks end
    return nil
end

function S.MentalDexRatio()
    local fromData = ratioFromData("Mental Dexterity")
    if fromData then return fromData, "talent" end
    local info = S.Talent("MD")
    local text = ns.Talents and ns.Talents.Description("Mental Dexterity")
    local pct = text and tonumber(text:lower():match("(%d+)%% of your intellect"))
    if pct then
        -- The text may show any one rank, so we read which SET of numbers
        -- it is: 50/100/150 (now) or 33/66/100 (after the patch).
        if pct == 33 or pct == 66 then return 1 / 3, "talent" end
        if pct == 50 or pct == 150 then return 0.5, "talent" end
        if pct == 100 and info.real == 2 then return 0.5, "talent" end
        if pct == 100 and info.real == 3 then return 1 / 3, "talent" end
        -- Any other number: the text shows one rank. If it's a whole
        -- step of the rule (like 33 of 100), use it per point.
        local k = info.max and info.max > 0 and math.floor(pct / (S.RULES.mentalDexApPerInt * 100 / info.max) + 0.5)
        if k and k >= 1 and k <= info.max then return pct / 100 / k, "talent" end
    end
    return S.RULES.mentalDexApPerInt / info.max, "rule"
end

-- Spell power per Intellect from ONE point of Mental Quickness. Same idea:
-- the talent's text if we can read it, else 30% at max rank split evenly.
-- Returns ratio per point, source.
function S.MentalQuickRatio()
    local fromData = ratioFromData("Mental Quickness")
    if fromData then return fromData, "talent" end
    local info = S.Talent("MQ")
    local maxPct = S.RULES.mentalQuickSpPerIntMax * 100
    local step = maxPct / info.max
    local text = ns.Talents and ns.Talents.Description("Mental Quickness")
    local pct = text and tonumber(text:lower():match("(%d+)%% of your intellect"))
    if pct then
        -- The text shows one rank. Which one? The one whose number fits.
        local k = math.floor(pct / step + 0.5)
        if k >= 1 and k <= info.max and math.abs(pct - k * step) <= 1 then return pct / 100 / k, "talent" end
        -- It doesn't fit the 30% rule. Trust the game: count it as your rank.
        if info.real and info.real > 0 then return pct / 100 / info.real, "talent" end
    end
    return step / 100, "rule"
end

-- Points in each talent that the Stat Lab uses right now.
-- talentPoints = every talent's points (your real ones, with the Stat Lab
-- changes on top). Spells and weapon buffs use it, so "Real" and the tick
-- boxes change Rockbiter and co. too (Math/TalentMods.lua).
function S.TalentOpts()
    local points = {}
    for name, n in pairs(ns.TalentMods and ns.TalentMods.RealPoints() or {}) do points[name] = n end
    for name, n in pairs(ns.db().simTalentPts or {}) do points[name] = S.AnyTalent(name).points end
    for _, t in ipairs(S.TALENTS) do points[t.name] = S.Talent(t.key).points end
    return { mentalDex = S.Talent("MD").points, mentalQuick = S.Talent("MQ").points, talentPoints = points }
end

-- The stats you can add. Order = order of the sliders.
S.STATS = {
    { key = "str",  label = "Strength",       min = -60, max = 120, step = 1 },
    { key = "agi",  label = "Agility",        min = -60, max = 120, step = 1 },
    { key = "int",  label = "Intellect",      min = -60, max = 120, step = 1 },
    { key = "sp",   label = "Spell Power",    min = -60, max = 150, step = 1 },
    { key = "heal", label = "Healing",        min = -60, max = 150, step = 1 },
    { key = "ap",   label = "Attack Power",   min = -100, max = 300, step = 2 },
    { key = "crit", label = "Crit chance",    min = -5, max = 10, step = 1, unit = "%",
      tip = "Extra chance to land a critical hit, in percentage points: +1 here takes you from 9.6% to 10.6%. In Forever gear crit counts for melee AND spells." },
    { key = "hit",  label = "Hit chance",     min = -5, max = 10, step = 1, unit = "%",
      tip = "Extra chance to hit (fewer misses), in percentage points. In Forever gear hit counts for melee AND spells. Past the hit cap it does nothing (see the Weights view)." },
}

function S.Empty()
    local add = {}
    for _, st in ipairs(S.STATS) do add[st.key] = 0 end
    add.spi = 0     -- no slider (no room), but items and the weights use it
    return add
end

---------------------------------------------------------------------------
-- Mana coming back during a fight (Spirit, Mindfulness, Improved Stormstrike)
---------------------------------------------------------------------------
-- Mindfulness lets 50% of your mana regen keep going
-- while you cast, and with Improved Stormstrike too it's 100%. Then
-- Spirit keeps working in a fight, so it's worth more.
--
-- How much 1 Spirit gives: the addon MEASURES it on your character. Every
-- time it reads your stats it saves (Spirit, mana regen). When your Spirit
-- changes (a buff, a new item) and nothing else did, the change in regen
-- divided by the change in Spirit is the real Forever number. Until then
-- it uses the standard rule (RULES.regenPerSpirit).

function S.LearnRegen(p)
    if not (p and p.regenBase and p.spi and p.int and p.level) then return end
    local db = ns.db()
    db.regenSamples = db.regenSamples or {}
    local list = db.regenSamples
    local last = list[#list]
    if last and last.level == p.level and last.int == p.int and last.spi == p.spi then return end
    list[#list + 1] = { level = p.level, int = p.int, spi = p.spi, base = p.regenBase }
    while #list > 12 do table.remove(list, 1) end
end

-- Mana per second from 1 Spirit. Returns the number and where it came
-- from: "measured" (your own character) or "rule" (standard rule).
function S.RegenPerSpirit(level, int)
    local list = ns.db().regenSamples or {}
    for i = #list, 2, -1 do
        local a = list[i]
        if a.level == level and (int == nil or a.int == int) then
            for j = i - 1, 1, -1 do
                local b = list[j]
                if b.level == a.level and b.int == a.int and math.abs(a.spi - b.spi) >= 3 then
                    local slope = (a.base - b.base) / (a.spi - b.spi)
                    if slope > 0 and slope < 2 then return slope, "measured" end
                end
            end
        end
    end
    return S.RULES.regenPerSpirit, "rule"
end

-- Mana back per second WHILE FIGHTING for profile q.
-- Returns a table: perSec (nil if we can't tell), share (0 to 1 of your
-- normal regen that keeps going), from (talents that give it), and how.
--   * You, talents as they are: the game's own number (GetManaRegen).
--   * Stat Lab: that number, changed by the extra Spirit and by any
--     talent change (more share = more of your normal regen).
--   * Inspected players: the game won't tell us their regen, so nil.
function S.CombatRegen(q)
    local TM = ns.TalentMods
    local out = { share = 0, from = {} }
    if not TM then return out end
    local shareMine = TM.RegenShare(nil)
    out.share, out.from = TM.RegenShare(q.talentPoints)
    local origBase = q.regenBase and (q.regenBase - (q.regenAdd or 0)) or nil
    if not origBase then out.how = "unknown"; return out end
    local extra = (q.regenAdd or 0) * out.share
    if q.regenCasting then
        out.perSec = math.max(0, q.regenCasting + (out.share - shareMine) * origBase + extra)
        out.how = "game"
        -- The game's own share, to show (and check the talent text with).
        out.gameShare = origBase > 0 and q.regenCasting / origBase or nil
    else
        out.perSec = math.max(0, origBase * out.share + extra)
        out.how = "talents"
    end
    -- Mana every 5 sec added or taken out in the Stat Lab (see S.Apply).
    if (q.mp5Add or 0) ~= 0 then out.perSec = math.max(0, out.perSec + q.mp5Add / 5) end
    out.base = q.regenBase
    return out
end

-- Lines that explain your mana regen (for tooltips).
function S.RegenLines(p)
    local f, L = ns.fmt, {}
    local r = S.CombatRegen(p)
    if not p.regenBase then
        L[#L + 1] = "Mana regen: the game didn't tell us (GetManaRegen)."
        return L, r
    end
    L[#L + 1] = { "Mana back when not casting", f(p.regenBase, 2) .. " a sec" }
    if p.regenCasting then
        L[#L + 1] = { "Mana back while casting (game)", ("%s a sec (%s%%)"):format(f(p.regenCasting, 2),
            f(p.regenBase > 0 and p.regenCasting / p.regenBase * 100 or 0)) }
    end
    local names = {}
    for _, t in ipairs(r.from) do names[#names + 1] = ("%s %d (%s%%)"):format(t.talent, t.points, f(t.pct)) end
    L[#L + 1] = { "Talents that keep regen going", #names > 0 and table.concat(names, ", ") or "none" }
    local per, src = S.RegenPerSpirit(p.level, p.int)
    L[#L + 1] = { "1 Spirit", ("%s mana a sec (%s)"):format(f(per, 3),
        src == "measured" and "measured on your character" or "standard rule; measured once your Spirit changes") }
    return L, r
end

-- Returns a copy of profile p with the extra stats in "add".
-- weapon = a different main-hand weapon to use (from an item you tried on).
-- Also returns a list of lines saying where each change came from.
-- Ancestral Knowledge for S.Apply. Returns a copy of add with the
-- Intellect change it really gives, and info { now, real, pct } (or nil).
function S.AncestralKnowledge(p, add, opts, note)
    local TM = ns.TalentMods
    if not TM then return add, nil end
    local name = "Ancestral Knowledge"
    local pts = (opts and opts.talentPoints) or p.talentPoints or TM.RealPoints() or {}
    local real = (p.realTalentPoints or p.talentPoints or TM.RealPoints() or {})[name] or 0
    local now = pts[name] or 0
    local pat = "intellect by (%d+)%%"
    local pctNow, pctReal = TM.RankNumber(name, now, pat), TM.RankNumber(name, real, pat)
    if pctNow == 0 and pctReal == 0 then return add, nil end
    local out = {}
    for k, v in pairs(add) do out[k] = v end
    local gearInt = add.int or 0
    local extra = gearInt * pctNow / 100
    -- Points changed in the Stat Lab: your Intellect without the talent,
    -- times the new %.
    local fromChange = 0
    if now ~= real and p.int then
        fromChange = p.int / (1 + pctReal / 100) * (pctNow - pctReal) / 100
    end
    out.int = gearInt + extra + fromChange
    local f = ns.fmt
    if note and extra ~= 0 then
        note(("%s Intellect + %s%% (Ancestral Knowledge %d) = %s Intellect"):format(f(gearInt), f(pctNow), now, f(gearInt + extra, 1)))
    end
    if note and fromChange ~= 0 then
        note(("Ancestral Knowledge %d -> %d points: your Intellect %s%s"):format(real, now, fromChange > 0 and "+" or "", f(fromChange, 1)))
    end
    return out, { now = now, real = real, pct = pctNow }
end

function S.Apply(p, add, opts)
    opts = opts or {}
    local R, L = S.RULES, p.level or 60
    local q = {}
    for k, v in pairs(p) do q[k] = v end
    local why = {}
    local function note(s) why[#why + 1] = s end
    local f = ns.fmt

    -- Ancestral Knowledge: "Increases your Intellect by 2/4/6/8/10%".
    -- Your Intellect from the game already has it, so it is NOT added to
    -- that again. Only Intellect the Stat Lab adds (sliders, items, stat
    -- weights) gets the extra %, and if you change its points in the Sim
    -- Lab, the Intellect you already have goes up or down to match.
    add, q.ancestral = S.AncestralKnowledge(p, add, opts, note)

    -- Your Strength / Agility / Intellect with the changes.
    for _, k in ipairs({ "str", "agi", "int" }) do
        if p[k] then q[k] = p[k] + (add[k] or 0) end
    end

    -- Mental Quickness: Intellect also gives spell damage and healing.
    local mq = opts.mentalQuick or 0
    local mqPer = S.MentalQuickRatio()
    local spFromInt = (add.int or 0) * mqPer * mq
    -- Talent points changed in the Stat Lab: the Intellect you ALREADY have
    -- gives more or less too (2/2 -> 1/2 takes half of it away).
    -- Assumes the game's spell power number already has your real
    -- Mental Quickness in it.
    local mqReal = S.Talent("MQ").real
    if opts.mentalQuick ~= nil and mqReal and mq ~= mqReal and p.int then
        local d = p.int * mqPer * (mq - mqReal)
        spFromInt = spFromInt + d
        note(("Mental Quickness %d -> %d points: %s Intellect × %s%% × %d = %s spell power and healing"):format(
            mqReal, mq, f(p.int), f(mqPer * 100, 1), mq - mqReal, f(d, 1)))
    end
    q.sp = {}
    for school, v in pairs(p.sp or {}) do q.sp[school] = math.max(0, v + (add.sp or 0) + spFromInt) end
    q.source = "sim"
    -- Talents for spells and buffs (nil = your real talents).
    q.talentPoints = opts.talentPoints or p.talentPoints
    -- The talents already inside the game's numbers (yours, or theirs).
    q.realTalentPoints = p.realTalentPoints or p.talentPoints or (ns.TalentMods and ns.TalentMods.RealPoints())
    if (add.int or 0) ~= 0 and mq > 0 then
        note(("%s Intellect × %s%% × %d (Mental Quickness) = %s spell power and healing"):format(
            f(add.int), f(mqPer * 100, 1), mq, f((add.int or 0) * mqPer * mq, 1)))
    end

    local apFromStr = (add.str or 0) * R.apPerStr
    local md = tonumber(opts.mentalDex) or 0
    local mdRatio = S.MentalDexRatio() * md
    local apFromInt = (add.int or 0) * mdRatio
    -- Same idea for Mental Dexterity points changed in the Stat Lab.
    local mdReal = S.Talent("MD").real
    if opts.mentalDex ~= nil and mdReal and md ~= mdReal and p.int then
        local per = S.MentalDexRatio()
        local d = p.int * per * (md - mdReal)
        apFromInt = apFromInt + d
        note(("Mental Dexterity %d -> %d points: %s Intellect × %s × %d = %s attack power"):format(
            mdReal, md, f(p.int), f(per, 2), md - mdReal, f(d, 1)))
    end
    q.ap = math.max(0, (p.ap or 0) + apFromStr + apFromInt + (add.ap or 0))
    if apFromStr ~= 0 then note(("%s Strength × %s = %s attack power"):format(f(add.str), f(R.apPerStr), f(apFromStr))) end
    if (add.int or 0) ~= 0 and md > 0 then note(("%s Intellect × %s (Mental Dexterity, %d points) = %s attack power"):format(f(add.int), f(mdRatio, 2), md, f((add.int or 0) * mdRatio))) end

    local conv = ns.HitCrit.Conversions(L)
    q.target = ns.db().simTarget or "same"
    local critFromAgi = (add.agi or 0) / conv.agi
    -- add.mcrit / add.scrit = melee-only / spell-only crit (used by the stat weights)
    q.meleeCrit = math.max(0, (p.meleeCrit or 0) + critFromAgi + (add.crit or 0) + (add.mcrit or 0))
    if critFromAgi ~= 0 then note(("%s Agility ÷ %s = %s%% melee crit"):format(f(add.agi), f(conv.agi, 1), f(critFromAgi, 2))) end

    -- Dodge and parry: with Improved Stormstrike each dodge or
    -- parry can reset Stormstrike, so they add damage. add.dodge and
    -- add.parry are percentage points (the stat weights use them).
    -- Agility gives dodge too (a Shaman gets the same Agility per 1% dodge
    -- as per 1% melee crit).
    local dodgeFromAgi = (add.agi or 0) / conv.agi
    q.dodge = math.max(0, (p.dodge or 0) + dodgeFromAgi + (add.dodge or 0))
    q.parry = math.max(0, (p.parry or 0) + (add.parry or 0))
    q.parryAdd = add.parry or 0   -- only counts if you can parry (Rotation.StrikeEvery)
    if dodgeFromAgi ~= 0 then
        note(("%s Agility ÷ %s = %s%% dodge"):format(f(add.agi), f(conv.agi, 1), f(dodgeFromAgi, 2)))
    end

    local intPerCrit = conv.int
    local critFromInt = (add.int or 0) / intPerCrit
    q.spellCrit = math.max(0, (p.spellCrit or 0) + critFromInt + (add.crit or 0) + (add.scrit or 0))
    if critFromInt ~= 0 then note(("%s Intellect ÷ %s = %s%% spell crit"):format(f(add.int), f(intPerCrit, 1), f(critFromInt, 2))) end

    local manaFromInt = (add.int or 0) * R.manaPerInt
    q.mana = math.max(0, (p.mana or 0) + manaFromInt)
    if manaFromInt ~= 0 then note(("%s Intellect × %s = %s mana"):format(f(add.int), f(R.manaPerInt), f(manaFromInt))) end

    -- Spirit: more mana back (see S.CombatRegen). Only if the game told us
    -- your regen to begin with.
    if p.spi then q.spi = p.spi + (add.spi or 0) end
    if (add.spi or 0) ~= 0 and p.regenBase then
        local per, src = S.RegenPerSpirit(p.level, p.int)
        q.regenAdd = add.spi * per
        q.regenBase = p.regenBase + q.regenAdd
        note(("%s Spirit × %s = %s mana a sec when not casting (%s)"):format(f(add.spi), f(per, 3), f(q.regenAdd, 2),
            src == "measured" and "measured" or "standard rule"))
    end

    -- Mana every 5 sec (Blessing of Wisdom, the camp's Mana Well): it keeps
    -- going while you cast, so all of it counts in a fight. The game's
    -- regen already has what you wear now, so only the change is kept.
    if (add.mp5 or 0) ~= 0 then
        q.mp5Add = (p.mp5Add or 0) + add.mp5
        note(("%s mana every 5 sec = %s mana a sec, casting or not"):format(f(add.mp5), f(add.mp5 / 5, 2)))
    end

    q.hit = (p.hit or 0) + (add.hit or 0)
    q.spellHit = (p.spellHit or 0) + (add.hit or 0)

    -- Talents that raise crit or hit for everything. The game's crit and
    -- hit numbers already have YOUR points in them, so only a change in
    -- the Stat Lab moves them (Thundering Strikes 5 -> 3 = -2% crit).
    --   Thundering Strikes: "critical strike with all spells and attacks by 5%"
    --   Tidal Focus: "... and improves your chance to hit by 5%"
    local try, real = q.talentPoints, q.realTalentPoints
    if try and real and ns.TalentMods then
        local function delta(name, pattern)
            local a = ns.TalentMods.RankNumber(name, try[name] or 0, pattern)
            local b = ns.TalentMods.RankNumber(name, real[name] or 0, pattern)
            return a - b, try[name] or 0, real[name] or 0
        end
        local dc, tn, rn = delta("Thundering Strikes", "attacks by (%d+%.?%d*)%%")
        if dc ~= 0 then
            q.meleeCrit = math.max(0, q.meleeCrit + dc)
            q.spellCrit = math.max(0, q.spellCrit + dc)
            note(("Thundering Strikes %d -> %d points: %s%% crit (melee and spells)"):format(rn, tn, f(dc, 1)))
        end
        local dh
        dh, tn, rn = delta("Tidal Focus", "chance to hit by (%d+%.?%d*)%%")
        if dh ~= 0 then
            q.hit = q.hit + dh
            q.spellHit = q.spellHit + dh
            note(("Tidal Focus %d -> %d points: %s%% hit"):format(rn, tn, f(dh, 1)))
        end
    end
    q.healing = math.max(0, (p.healing or 0) + (add.heal or 0) + spFromInt)
    -- "+10% damage" (buff kit: Sayge's Dark Fortune). Rotation.Total uses it.
    if (add.dmg or 0) ~= 0 then
        q.dmgPct = (p.dmgPct or 0) + add.dmg
        note(("+%s%% damage from a buff"):format(f(add.dmg)))
    end
    if opts.weapon and opts.weapon.min then q.weapon = opts.weapon end
    -- Weapon DPS (used by the stat weights): +1 DPS = + speed damage per hit.
    if (add.wdps or 0) ~= 0 and q.weapon and q.weapon.speed then
        local w = {}
        for k, v in pairs(q.weapon) do w[k] = v end
        w.min, w.max = w.min + add.wdps * w.speed, w.max + add.wdps * w.speed
        q.weapon = w
    end
    return q, why
end

-- Plain melee swings with your main-hand weapon (no weapon buff).
function S.Melee(p)
    local w = p.weapon
    if not (w and w.min and w.speed and w.speed > 0) then return nil end
    local IR = ns.ImbueMath.RULES
    local c = {}
    c.avg = (w.min + w.max) / 2 + (p.ap or 0) / IR.apPerDps * w.speed
    c.land = ns.HitCrit.LandChance(p)
    c.critMult = 1 + (p.meleeCrit or 0) / 100 * IR.meleeCritBonus
    c.expected = c.avg * c.critMult * c.land
    c.dps = c.expected / w.speed
    return c
end

---------------------------------------------------------------------------
-- Items: which slot an item goes in, and what changes if you wear it
---------------------------------------------------------------------------

-- Equip location -> the slot(s) it can go in.
S.SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
S.SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt", [5] = "Chest", [6] = "Waist", [7] = "Legs",
    [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring 1", [12] = "Ring 2", [13] = "Trinket 1",
    [14] = "Trinket 2", [15] = "Back", [16] = "Main Hand", [17] = "Off Hand", [18] = "Relic",
}

function S.SlotsFor(link)
    local loc
    if C_Item and C_Item.GetItemInfoInstant then
        loc = select(4, ns.try(C_Item.GetItemInfoInstant, link))
    end
    return loc and S.SLOTS[loc], loc
end

-- Item stat keys that map onto a slider. Spell power lines in this era say
-- "damage and healing", so they move both the Spell Power and Healing sliders.
local ITEM_TO_SLIDER = { str = { "str" }, agi = { "agi" }, int = { "int" }, spi = { "spi" }, sp = { "sp", "heal" }, heal = { "heal" },
                         ap = { "ap" }, crit = { "crit" }, hit = { "hit" } }

-- new = stats of the item you're trying, old = the item it would replace.
-- Returns the slider values, and the weapon to use if it's a main-hand weapon.
function S.ItemDelta(new, old, slot)
    local add = S.Empty()
    for k, sliders in pairs(ITEM_TO_SLIDER) do
        local d = (new[k] or 0) - (old[k] or 0)
        for _, key in ipairs(sliders) do add[key] = add[key] + d end
    end
    local weapon
    if slot == 16 and new.wMin then
        weapon = { min = new.wMin, max = new.wMax, speed = new.wSpeed, name = new.name }
    end
    -- Crit / hit RATING (if Forever gear has it): turn into % if the game
    -- tells us how much rating = 1%, else show it as a note.
    local other = {}
    for _, k in ipairs({ "crit", "hit" }) do
        local d = (new[k .. "Rating"] or 0) - (old[k .. "Rating"] or 0)
        if d ~= 0 then
            local per = ns.HitCrit.RatingPerPercent(k)
            if per then
                add[k] = add[k] + d / per
            else
                other[#other + 1] = ("%s%d %s rating (can't turn into %% yet)"):format(d > 0 and "+" or "", d, k)
            end
        end
    end
    -- Stats that don't change damage, shown as a note.
    local dSta = (new.sta or 0) - (old.sta or 0)
    if dSta ~= 0 then other[#other + 1] = (dSta > 0 and "+" or "") .. dSta .. " Stamina" end
    return add, weapon, other
end

---------------------------------------------------------------------------
-- Test set: many test items at once, one per
-- slot. Like a C# Dictionary<int slot, Item>.
---------------------------------------------------------------------------

-- The slots in the Stat Lab's slot row, in character-sheet order (the
-- shirt is left out: it has no stats). A small gap goes before SET_GAP.
S.SET_ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
S.SET_GAP = { [10] = true, [16] = true }

function S.IsTwoHand(loc) return loc == "INVTYPE_2HWEAPON" end

-- Lines of an item the math can't turn into numbers:
-- "Use:" effects, "Chance on hit:" procs, set bonuses, and "Equip:" lines
-- that aren't a plain stat. The addon doesn't go online or keep an item
-- database, so it can't know how often a proc happens. It just says so.
-- Returns a list like { { text = "Chance on hit: ...", kind = "proc" } }.
function S.UncountedLines(lines)
    local out = {}
    for _, l in ipairs(lines or {}) do
        local low = l:lower()
        local kind
        if low:find("^use:") then kind = "use"
        elseif low:find("^chance on hit:") then kind = "proc"
        elseif low:find("^%(%d+%) set:") then kind = "set"
        elseif low:find("^equip:") then
            local got = ns.Profile.ReadItemLines({ l })
            if next(got) == nil then kind = "equip" end
        end
        if kind then out[#out + 1] = { text = l, kind = kind } end
    end
    return out
end

local function addInto(t, s)
    for k, v in pairs(s or {}) do
        if type(v) == "number" then t[k] = (t[k] or 0) + v end
    end
end

-- set  = { [slot] = { new = item stats, loc = "INVTYPE_..." } }
-- worn = function(slot) -> stats of what you wear there, link, loc
-- Returns one table:
--   add     = slider values for the whole set (same as one item today)
--   weapon  = the test Main Hand weapon, if it has damage
--   other   = notes like "+12 Stamina"
--   per     = per[slot] = { add = ..., other = ... } (for tooltips)
--   off     = off[17] = true when a two-hand test weapon takes your
--             off hand off (its stats leave the numbers)
--   blocked = blocked[17] = true when you wear a two-hander and test a
--             shield with no one-hand weapon (can't wear both: not counted)
function S.SetDelta(set, worn)
    local newSum, oldSum = {}, {}
    local r = { per = {}, off = {}, blocked = {} }
    local mh = set[16]
    if set[17] and not mh then
        local _, _, wornLoc = worn(16)
        if S.IsTwoHand(wornLoc) then r.blocked[17] = true end
    end
    for slot, e in pairs(set) do
        if not r.blocked[slot] then
            local old = worn(slot)
            addInto(newSum, e.new)
            addInto(oldSum, old)
            local add, _, other = S.ItemDelta(e.new, old, slot)
            r.per[slot] = { add = add, other = other }
        end
    end
    if mh and S.IsTwoHand(mh.loc) and not set[17] then
        local old = worn(17)
        if old and next(old) then
            r.off[17] = true
            addInto(oldSum, old)
            local add, _, other = S.ItemDelta({}, old, 17)
            r.per[17] = { add = add, other = other }
        end
    end
    r.add, r.weapon, r.other = S.ItemDelta(newSum, oldSum, nil)
    if mh and mh.new.wMin then
        r.weapon = { min = mh.new.wMin, max = mh.new.wMax, speed = mh.new.wSpeed, name = mh.new.name }
    end
    return r
end
