-- The Earthen Shrink: buffs that change your stats right now
--
-- The problem: the addon reads your stats straight from
-- the game. Those numbers include every buff you have on right now: Arcane
-- Intellect from a passing mage, a world buff, food, or WoW Forever's
-- 2-hour campfire buffs. So the Stat Lab's "Now" was really "now, with
-- today's buffs", not your gear.
--
-- What this file does:
--   1. Looks at every helpful buff on you and reads its tooltip text.
--   2. Finds the stat numbers in it ("Increases Intellect by 31",
--      "all attributes by 12", "spell damage by up to 35", "stats by 10%").
--   3. The Stat Lab can then take those stats back out, so you see your
--      numbers with gear and talents only ("Gear only").
--
-- C# picture: Read() returns a List<BuffInfo>, and Totals() adds the stats
-- of all of them into one Dictionary<string, double>.


local _, ns = ...
local B = {}
ns.BuffMath = B

-- Stat words in buff text -> the Stat Lab's stat keys.
local STAT_WORDS = {
    { "strength", "str" }, { "agility", "agi" }, { "stamina", "sta" }, { "intellect", "int" }, { "spirit", "spi" },
}
-- "All attributes" / "all stats" = these five. Stamina only shows in the
-- text (it doesn't change damage); Spirit changes your mana regen.
local ALL_STATS = { "str", "agi", "sta", "int", "spi" }
-- UnitStat index for each stat (1 Strength, 2 Agility, 3 Stamina, 4 Intellect, 5 Spirit).
local STAT_INDEX = { str = 1, agi = 2, sta = 3, int = 4, spi = 5 }

local function n(s) return tonumber(s) end

-- Reads the stat numbers out of one buff's tooltip text.
-- Returns a table like { int = 31, sp = 20 } (flat numbers) and a table of
-- percent bonuses like { str = 10, agi = 10, int = 10 } ("stats by 10%").
function B.ParseText(text)
    local flat, pct = {}, {}
    if type(text) ~= "string" or text == "" then return flat, pct end
    local low = text:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", " "):gsub("\r", ""):gsub("\n", " ")
    local function add(t, k, v) if v and v ~= 0 then t[k] = (t[k] or 0) + v end end

    -- A flat number: "<pattern>" captures it, and it must NOT be a %
    -- ("attack power by 100% of your Intellect" is a talent, not +100 AP).
    local function flatNum(sentence, ...)
        for _, pat in ipairs({ ... }) do
            local v, unit = sentence:match(pat .. "(%%?)")
            if v and unit ~= "%" then return n(v) end
        end
    end

    for sentence in (low .. ". "):gmatch("(.-)[%.;]%s") do
        -- Weapon procs ("extra attack with 104 extra attack power") are not a
        -- stat you have all the time, so leave them alone. Same for anything
        -- that's "X% of your Intellect" (talents like Mental Quickness).
        if not sentence:find("extra attack", 1, true) and not sentence:find("%% of your", 1) then
            -- All stats at once: "all attributes by 12", "stats by 10%".
            -- Forever's camp buff says "all attributes increased by 12".
            local allN, allPct = sentence:match("attributes by (%d+)(%%?)")
            if not allN then allN, allPct = sentence:match("attributes increased by (%d+)(%%?)") end
            if not allN then allN, allPct = sentence:match("stats by (%d+)(%%?)") end
            -- Kings may say "total stats of the target by 10%".
            if not allN then allN, allPct = sentence:match("total stats[%a ]- by (%d+)(%%?)") end
            if not allN then allN, allPct = sentence:match("stats increased by (%d+)(%%?)") end
            if allN then
                for _, k in ipairs(ALL_STATS) do add(allPct == "%" and pct or flat, k, n(allN)) end
            end
            -- One stat: "Increases Intellect by 31", "Strength increased by 25", "+10 Agility".
            for _, pair in ipairs(STAT_WORDS) do
                local word, key = pair[1], pair[2]
                local v, isPct = sentence:match(word .. " by (%d+)(%%?)")
                if not v then v, isPct = sentence:match(word .. " increased by (%d+)(%%?)") end
                if not v then v = sentence:match("%+(%d+) " .. word); isPct = "" end
                if v then add(isPct == "%" and pct or flat, key, n(v)) end
            end
            -- Spell power: "spell damage by up to 35", "damage and healing done by
            -- magical spells and effects by up to 23", "spell power by 20".
            local sp = flatNum(sentence, "magical spells and effects by up to (%d+)", "spell damage by up to (%d+)",
                "spell damage by (%d+)", "spell power by (%d+)", "spell power increased by (%d+)",
                "spell damage increased by (%d+)", "%+(%d+) spell power", "%+(%d+) spell damage")
            if sp then
                add(flat, "sp", sp)
                -- "Damage AND healing" lines count for healing too.
                if sentence:find("healing", 1, true) then add(flat, "heal", sp) end
            else
                add(flat, "heal", flatNum(sentence, "healing done by spells and effects by up to (%d+)",
                    "healing done by up to (%d+)", "healing by up to (%d+)", "%+(%d+) healing"))
            end
            -- Attack power: "Increases attack power by 115", "grants 140 attack power".
            add(flat, "ap", flatNum(sentence, "attack power by (%d+)", "attack power increased by (%d+)",
                "grants (%d+) attack power", "%+(%d+) attack power"))
            -- Mana every 5 sec (Blessing of Wisdom, the camp's Mana Well):
            -- "Restores 33 mana every 5 seconds", "regenerate 29 mana every 5 sec".
            add(flat, "mp5", flatNum(sentence, "(%d+) mana every 5 sec", "(%d+) mana per 5 sec", "%+(%d+) mana per 5"))
            -- Crit and hit, in %. Forever uses one crit and one hit for melee
            -- and spells, so we take the first number only.
            local crit = sentence:match("critical[%a ,]- by (%d+)%%") or sentence:match("crit[%a ]- by (%d+)%%")
            add(flat, "crit", n(crit))
            local hit = sentence:match("chance to hit[%a ,]- by (%d+)%%") or sentence:match("hit chance by (%d+)%%")
            add(flat, "hit", n(hit))
            -- Might of Stormwind / Warchief's Blessing: "maximum health by
            -- 300", "attack and casting speed by 15%". Shown in the lists;
            -- the damage math doesn't use speed or health yet.
            add(flat, "hp", flatNum(sentence, "maximum health by (%d+)", "health increased by (%d+)", "%+(%d+) health"))
            add(flat, "haste", n(sentence:match("speed by (%d+)%%") or sentence:match("speed increased by (%d+)%%")))
        end
    end
    return flat, pct
end

local function auraText(i, aura)
    local C = C_TooltipInfo
    local data
    if C and C.GetUnitAura then data = ns.try(C.GetUnitAura, "player", i, "HELPFUL") end
    if (not data or not data.lines) and C and C.GetUnitBuff then data = ns.try(C.GetUnitBuff, "player", i) end
    if (not data or not data.lines) and C and C.GetUnitBuffByAuraInstanceID and aura and aura.auraInstanceID then
        data = ns.try(C.GetUnitBuffByAuraInstanceID, "player", aura.auraInstanceID)
    end
    local parts = {}
    if data and type(data.lines) == "table" then
        -- Line 1 is the buff's name; the rest is what it does.
        for li, l in ipairs(data.lines) do
            local t = ns.clean(l.leftText)
            if li > 1 and type(t) == "string" and t ~= "" then parts[#parts + 1] = t end
        end
    end
    return table.concat(parts, " ")
end

-- Every helpful buff on you, with the stats read from it.
-- Returns a list of { name, icon, text, flat = {...}, pct = {...}, stats = bool }.
function B.Read()
    local out = {}
    local get = C_UnitAuras and (C_UnitAuras.GetAuraDataByIndex or C_UnitAuras.GetBuffDataByIndex)
    if not get then return out, true end
    for i = 1, 40 do
        local aura = C_UnitAuras.GetAuraDataByIndex and ns.try(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            or ns.try(C_UnitAuras.GetBuffDataByIndex, "player", i)
        if not aura then break end
        local name = ns.clean(aura.name)
        if type(name) == "string" then
            local text = auraText(i, aura)
            local flat, pct = B.ParseText(text)
            -- When it runs out (0 = never, like a totem aura or a passive).
            local expires, duration = tonumber(ns.clean(aura.expirationTime)), tonumber(ns.clean(aura.duration))
            local left
            if expires and expires > 0 and GetTime then left = math.max(0, expires - GetTime()) end
            local b = { name = name, icon = aura.icon, text = text, flat = flat, pct = pct,
                        stats = next(flat) ~= nil or next(pct) ~= nil, left = left, duration = duration }
            -- Forever's campfire: ONE buff, one line per camp object.
            if B.IsCamp(name, ns.clean(aura.spellId)) then b.camp = B.CampPieces(text) end
            out[#out + 1] = b
            if b.stats then B.NoteSeen(b) end
        end
    end
    return out
end

-- The stats to take OUT of profile p to get "gear only".
-- Percent buffs: your stat now = (gear + flat buffs) × (1 + %), so the part
-- the % adds is: now × % ÷ (100 + %). Taking that AND the flat buffs out
-- leaves your gear.
-- Returns add (negative numbers, ready for SimMath.Apply), the buff list,
-- and the stat buffs only.
function B.Removal(p, list)
    list = list or B.Read()
    local total, pctTotal = {}, {}
    local used = {}
    for _, b in ipairs(list) do
        if b.stats then
            used[#used + 1] = b
            for k, v in pairs(b.flat) do total[k] = (total[k] or 0) + v end
            for k, v in pairs(b.pct) do pctTotal[k] = (pctTotal[k] or 0) + v end
        end
    end
    for k, pc in pairs(pctTotal) do
        local now = p and p[k]
        if not now and STAT_INDEX[k] then
            local _, eff = ns.try(UnitStat, "player", STAT_INDEX[k])
            now = ns.clean(eff)
        end
        if now and pc > 0 then total[k] = (total[k] or 0) + now * pc / (100 + pc) end
    end
    local add = {}
    for k, v in pairs(total) do add[k] = -v end
    return add, list, used
end

-- One short line, like "Arcane Intellect +31 Int, Well Fed +12 Agi".
local LABEL = { str = "Str", agi = "Agi", sta = "Stam", int = "Int", spi = "Spirit", sp = "spell power", heal = "healing",
                ap = "AP", crit = "% crit", hit = "% hit", mp5 = "mana per 5 sec", hp = "health", haste = "% speed" }
local ORDER = { "str", "agi", "sta", "int", "spi", "sp", "heal", "ap", "crit", "hit", "mp5", "hp", "haste" }
function B.Describe(b)
    local bits = {}
    for _, k in ipairs(ORDER) do
        if b.flat[k] then
            local pctUnit = (k == "crit" or k == "hit" or k == "haste")
            bits[#bits + 1] = ("+%s%s%s"):format(ns.fmt(b.flat[k]), pctUnit and "" or " ", LABEL[k])
        end
    end
    for _, k in ipairs(ALL_STATS) do
        if b.pct[k] then bits[#bits + 1] = ("+%s%% %s"):format(ns.fmt(b.pct[k]), LABEL[k]) end
    end
    return table.concat(bits, ", ")
end

---------------------------------------------------------------------------
-- Buffs that run out soon
---------------------------------------------------------------------------
-- A short buff can fall off between two runs of the fight sim, and then
-- the second run looks worse for no reason. These are the stat buffs on
-- you with less than "within" seconds left, soonest first.
function B.EndingSoon(list, within)
    local out = {}
    for _, b in ipairs(list or {}) do
        if b.stats and b.left and b.left < within then out[#out + 1] = b end
    end
    table.sort(out, function(a, b) return a.left < b.left end)
    return out
end

-- "0:40", "2:10", "1:05:00".
function B.TimeLeft(sec)
    sec = math.max(0, math.floor((sec or 0) + 0.5))
    if sec >= 3600 then return ("%d:%02d:%02d"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60) end
    return ("%d:%02d"):format(math.floor(sec / 60), sec % 60)
end

---------------------------------------------------------------------------
-- The buff kit
---------------------------------------------------------------------------
-- A set of buffs you expect to have in a dungeon or raid, each one
-- switchable. The Stat Lab's third buff choice. "Now" = your gear only, plus the kit
-- buffs you switched on. The numbers:
--   * WHITE = seen on you in game: read from that buff's own tooltip the
--     last time you had it (saved, so it's remembered).
--   * GREY  = the standard value (highest rank) until you've had the buff.
-- web = flat numbers, webPct = percent of a stat (Blessing of Kings).
-- Stat keys are the Stat Lab's: str agi int spi sp heal ap, crit (melee
-- and spells), mcrit (melee only), scrit (spells only), dmg (% damage).
-- names = buff names it can have in game; match = a stat its tooltip must
-- have ("Well Fed" is every food). only = "melee" or "caster" (who it's for
-- in the presets); one = a group where only one can be on (one food).
-- presets: which of Solo / Dungeon / Raid start with it on: true = for
-- everyone it's for (only), "melee" / "caster" = only for that style there.
-- need = a spell key: the presets only switch it on if your level has
-- that spell (your own totem).
-- The defaults are careful, so people don't simulate with buffs they
-- didn't mean to have:
--   Solo    = only your Strength of Earth Totem (Grace of Air for a
--             Caster), if your level has it. No food.
--   Dungeon = no elixirs and no food.
B.KIT_GROUPS = {
    { id = "class", name = "Class buffs" },
    { id = "totem", name = "Totems (yours or another shaman's)" },
    { id = "use", name = "Elixirs, flasks and food" },
    { id = "camp", name = "Camp (one switch per camp object)" },
    { id = "world", name = "World buffs" },
}
local I = "Interface\\Icons\\"
local SPEED_NOTE = "The damage math counts the mana only for now: the extra attack and casting speed (haste) and the health are not in it yet, so your real damage with this buff is higher."
B.KIT = {
    { id = "bom", group = "class", name = "Blessing of Might", names = { "Blessing of Might", "Greater Blessing of Might" },
      web = { ap = 185 }, from = "Paladin", icon = I .. "Spell_Holy_FistOfJustice", only = "melee", presets = { dungeon = true, raid = true } },
    { id = "bok", group = "class", name = "Blessing of Kings", names = { "Blessing of Kings", "Greater Blessing of Kings" },
      webPct = { str = 10, agi = 10, int = 10 }, from = "Paladin", icon = I .. "Spell_Magic_MageArmor", presets = { raid = true } },
    { id = "shout", group = "class", name = "Battle Shout", web = { ap = 232 }, from = "Warrior",
      icon = I .. "Ability_Warrior_BattleShout", only = "melee", presets = { dungeon = true, raid = true } },
    { id = "motw", group = "class", name = "Mark of the Wild", names = { "Mark of the Wild", "Gift of the Wild" },
      web = { str = 12, agi = 12, int = 12, spi = 12 }, from = "Druid", icon = I .. "Spell_Nature_Regeneration", presets = { dungeon = true, raid = true } },
    { id = "ai", group = "class", name = "Arcane Intellect", names = { "Arcane Intellect", "Arcane Brilliance" },
      web = { int = 31 }, from = "Mage", icon = I .. "Spell_Holy_MagicalSentry", presets = { dungeon = true, raid = true } },
    { id = "ds", group = "class", name = "Divine Spirit", names = { "Divine Spirit", "Prayer of Spirit" },
      web = { spi = 40 }, from = "Priest", icon = I .. "Spell_Holy_DivineSpirit", only = "caster", presets = { raid = true } },
    { id = "lotp", group = "class", name = "Leader of the Pack", web = { mcrit = 3 }, from = "Feral druid",
      icon = I .. "Spell_Nature_UnyeildingStamina", only = "melee", presets = { raid = true } },
    { id = "moonkin", group = "class", name = "Moonkin Aura", web = { scrit = 3 }, from = "Balance druid",
      icon = I .. "Spell_Nature_MoonGlow", only = "caster", presets = { raid = true } },
    { id = "bow", group = "class", name = "Blessing of Wisdom", names = { "Blessing of Wisdom", "Greater Blessing of Wisdom" },
      web = { mp5 = 33 }, from = "Paladin", icon = I .. "Spell_Holy_SealOfWisdom" },
    { id = "tsa", group = "class", name = "Trueshot Aura", web = { ap = 100 }, from = "Hunter",
      icon = I .. "Ability_TrueShot", only = "melee", presets = { raid = true } },

    { id = "soe", group = "totem", name = "Strength of Earth", web = { str = 77 }, from = "Shaman totem",
      icon = I .. "Spell_Nature_EarthBindTotem", only = "melee", need = "SOE", presets = { solo = true, dungeon = true, raid = true } },
    { id = "goa", group = "totem", name = "Grace of Air", web = { agi = 77 }, from = "Shaman totem",
      icon = I .. "Spell_Nature_InvisibilityTotem", need = "GOA", presets = { solo = "caster", raid = true } },

    { id = "mongoose", group = "use", name = "Elixir of the Mongoose", web = { agi = 25, mcrit = 2 }, from = "Elixir",
      icon = I .. "INV_Potion_32", only = "melee", presets = { raid = true } },
    { id = "giants", group = "use", name = "Elixir of the Giants", web = { str = 25 }, from = "Elixir",
      icon = I .. "INV_Potion_61", only = "melee" },
    { id = "jujupower", group = "use", name = "Juju Power", web = { str = 30 }, from = "Consumable",
      icon = I .. "INV_Misc_MonsterScales_11", only = "melee", presets = { raid = true } },
    { id = "jujumight", group = "use", name = "Juju Might", web = { ap = 40 }, from = "Consumable",
      icon = I .. "INV_Misc_MonsterScales_07", only = "melee", presets = { raid = true } },
    { id = "firewater", group = "use", name = "Winterfall Firewater", web = { ap = 35 }, from = "Consumable",
      icon = I .. "INV_Potion_92", only = "melee" },
    { id = "gae", group = "use", name = "Greater Arcane Elixir", web = { sp = 35 }, from = "Elixir",
      icon = I .. "INV_Potion_25", only = "caster", presets = { raid = true } },
    { id = "fsp", group = "use", name = "Flask of Supreme Power", names = { "Supreme Power", "Flask of Supreme Power" },
      web = { sp = 150 }, from = "Flask", icon = I .. "INV_Potion_41", only = "caster", presets = { raid = true } },
    { id = "foodstr", group = "use", name = "Food: Strength", names = { "Well Fed" }, match = "str", one = "food",
      web = { str = 20 }, from = "Food (Smoked Desert Dumplings)", icon = I .. "INV_Misc_Food_64", only = "melee", presets = { raid = true } },
    { id = "foodagi", group = "use", name = "Food: Agility", names = { "Well Fed" }, match = "agi", one = "food",
      web = { agi = 10 }, from = "Food (Grilled Squid)", icon = I .. "INV_Misc_Fish_13", only = "melee" },
    { id = "foodint", group = "use", name = "Food: Intellect", names = { "Well Fed" }, match = "int", one = "food",
      web = { int = 10 }, from = "Food (Runn Tum Tuber Surprise)", icon = I .. "INV_Misc_Food_63", only = "caster", presets = { raid = true } },

    -- Forever's campfire (Camp Benefits): each camp object adds one piece,
    -- a weaker copy of a class buff. camp = the name its line starts with
    -- in the buff's tooltip ("Enchanted Lute: Armor increased by 260, ...").
    -- band = the web's value for each level step ({ from level, stats });
    -- the level 56 numbers were checked in game (Lute, First Aid Kit, Camp
    -- Chair). yields = kit buffs that replace this piece: the stronger class
    -- buff wins, and the game takes that line off the camp buff.
    -- Never in a preset: it depends on which objects your camp has.
    { id = "campfish", group = "camp", name = "Fish Bowl", camp = "Fish Bowl", from = "Camp object (Fishing)",
      webPct = { str = 8, agi = 8, sta = 8, int = 8, spi = 8 }, yields = { "bok" }, icon = I .. "INV_Misc_Fish_02" },
    { id = "campore", group = "camp", name = "Lodestone", camp = "Lodestone", from = "Camp object (Mining)", only = "melee",
      band = { { 1, { ap = 12 } }, { 12, { ap = 20 } }, { 22, { ap = 32 } }, { 32, { ap = 49 } }, { 42, { ap = 67 } }, { 52, { ap = 90 } } },
      yields = { "bom" }, icon = I .. "INV_Ore_Iron_01" },
    { id = "campwheel", group = "camp", name = "Sharpening Wheel", camp = "Sharpening Wheel", from = "Camp object (Blacksmithing)", only = "melee",
      band = { { 1, { str = 6 } }, { 24, { str = 11 } }, { 38, { str = 20 } }, { 52, { str = 34 } } },
      yields = { "soe" }, icon = I .. "INV_Stone_SharpeningStone_01" },
    { id = "campchair", group = "camp", name = "Camp Chair", camp = "Camp Chair", from = "Camp object (Skinning)",
      web = { crit = 2 }, yields = { "lotp", "moonkin" }, icon = I .. "INV_Misc_Pelt_Wolf_01" },
    { id = "campcandle", group = "camp", name = "Incense Candle", camp = "Incense Candle", from = "Camp object (Herbalism)",
      band = { { 1, { int = 2 } }, { 14, { int = 6 } }, { 28, { int = 12 } }, { 42, { int = 18 } }, { 56, { int = 25 } } },
      yields = { "ai" }, icon = I .. "INV_Misc_Candle_01" },
    { id = "camplute", group = "camp", name = "Enchanted Lute", camp = "Enchanted Lute", from = "Camp object (Enchanting)",
      band = { { 1, {} }, { 10, { str = 2, agi = 2, sta = 2, int = 2, spi = 2 } }, { 20, { str = 4, agi = 4, sta = 4, int = 4, spi = 4 } },
               { 30, { str = 7, agi = 7, sta = 7, int = 7, spi = 7 } }, { 40, { str = 9, agi = 9, sta = 9, int = 9, spi = 9 } },
               { 50, { str = 12, agi = 12, sta = 12, int = 12, spi = 12 } }, { 60, { str = 13, agi = 13, sta = 13, int = 13, spi = 13 } } },
      yields = { "motw" }, icon = I .. "INV_Enchant_EssenceMagicLarge" },
    { id = "campwell", group = "camp", name = "Mana Well", camp = "Mana Well", from = "Camp object (Alchemy)",
      band = { { 1, { mp5 = 10 } }, { 24, { mp5 = 15 } }, { 34, { mp5 = 20 } }, { 44, { mp5 = 24 } }, { 54, { mp5 = 29 } } },
      yields = { "bow" }, icon = I .. "INV_Potion_72" },
    { id = "campbanner", group = "camp", name = "Faction Banner", camp = "Faction Banner", from = "Camp object (Tailoring, your own faction)",
      band = { { 1, { spi = 14 } }, { 40, { spi = 19 } }, { 50, { spi = 27 } }, { 60, { spi = 32 } } },
      yields = { "ds" }, icon = I .. "INV_BannerPVP_01" },
    { id = "campkit", group = "camp", name = "First Aid Kit", camp = "First Aid Kit", from = "Camp object (First Aid)",
      band = { { 1, { sta = 3 } }, { 12, { sta = 8 } }, { 24, { sta = 21 } }, { 36, { sta = 34 } }, { 48, { sta = 45 } }, { 60, { sta = 56 } } },
      icon = I .. "INV_Misc_Bandage_15" },

    { id = "rallying", group = "world", name = "Rallying Cry of the Dragonslayer", web = { ap = 140, mcrit = 5, scrit = 10 },
      from = "World buff (Onyxia / Nefarian head)", icon = I .. "INV_Misc_Head_Dragon_01" },
    { id = "zandalar", group = "world", name = "Spirit of Zandalar", webPct = { str = 15, agi = 15, int = 15 },
      from = "World buff (Hakkar's heart)", icon = I .. "Ability_Creature_Poison_05" },
    { id = "songflower", group = "world", name = "Songflower Serenade", web = { str = 15, agi = 15, int = 15, crit = 5 },
      from = "World buff (Felwood)", icon = I .. "Spell_Holy_MindVision" },
    { id = "fengus", group = "world", name = "Fengus' Ferocity", web = { ap = 200 }, from = "World buff (Dire Maul)",
      icon = I .. "Spell_Nature_UndyingStrength", only = "melee" },
    { id = "slipkik", group = "world", name = "Slip'kik's Savvy", web = { scrit = 3 }, from = "World buff (Dire Maul)",
      icon = I .. "Spell_Holy_LesserHeal02", only = "caster" },
    -- Forever's city buffs (1 hour, also in every capital city since the
    -- Dec 9 hotfix). Same numbers for both factions (web, not checked in
    -- game yet). The damage math doesn't use speed (haste) or health yet,
    -- only the mana. faction = only shown to that faction.
    { id = "mightsw", group = "world", name = "Might of Stormwind", web = { hp = 300, mp5 = 10, haste = 15 },
      from = "World buff (Alliance cities)", faction = "Alliance", note = SPEED_NOTE, icon = I .. "Spell_Holy_GreaterBlessingofKings" },
    { id = "warchief", group = "world", name = "Warchief's Blessing", web = { hp = 300, mp5 = 10, haste = 15 },
      from = "World buff (Horde cities)", faction = "Horde", note = SPEED_NOTE, icon = I .. "Spell_Arcane_TeleportOrgrimmar" },
    { id = "moldar", group = "world", name = "Mol'dar's Moxie", webPct = { sta = 15 }, from = "World buff (Dire Maul)",
      icon = I .. "Spell_Nature_MassTeleport" },
    { id = "sayge", group = "world", name = "Sayge's Dark Fortune of Damage", web = { dmg = 10 },
      from = "World buff (Darkmoon Faire)", icon = I .. "INV_Misc_Orb_02" },
}
B.KIT_BY_ID = {}
for _, e in ipairs(B.KIT) do B.KIT_BY_ID[e.id] = e end

---------------------------------------------------------------------------
-- The camp buff (Forever only)
---------------------------------------------------------------------------
-- Sitting 1 min at a campfire gives ONE buff, "Camp Benefits" (spell
-- 1229741), for 1 hour (2 with the purple Violet Flames). Its tooltip,
-- as Angel's game showed it (level 56):
--   Gained the following camp benefits:
--   Enchanted Lute: Armor increased by 260, all attributes increased by 12, ...
--   First Aid Kit: Stamina increased by 45.
--   Camp Chair: Critical strike chance with all spells and attacks increased by 2%.
-- Any number of lines: a bigger campfire holds more objects.
B.CAMP_SPELL = 1229741
local function lower(s) return type(s) == "string" and s:lower() or "" end

function B.IsCamp(name, spellId)
    return tonumber(spellId) == B.CAMP_SPELL or lower(name) == "camp benefits"
end

-- The camp buff's text cut into one piece per camp object we know.
-- Returns a list of { id, name, text, flat, pct }. C# picture: find where
-- each "Name:" starts, sort those places, and cut the text between them.
function B.CampPieces(text)
    local out, low = {}, lower(text)
    local marks = {}
    for _, e in ipairs(B.KIT) do
        if e.camp then
            local at = low:find(e.camp:lower() .. ":", 1, true)
            if at then marks[#marks + 1] = { at = at, e = e } end
        end
    end
    table.sort(marks, function(a, b) return a.at < b.at end)
    for i, m in ipairs(marks) do
        local stop = marks[i + 1] and (marks[i + 1].at - 1) or #text
        local part = text:sub(m.at + #m.e.camp + 1, stop)
        local flat, pct = B.ParseText(part)
        out[#out + 1] = { id = m.e.id, name = m.e.name, text = part, flat = flat, pct = pct }
    end
    return out
end

local function myLevel()
    local level = UnitLevel and ns.try(UnitLevel, "player")
    return tonumber(ns.clean and ns.clean(level) or level) or 60
end

-- A camp piece's web value at a level (the last step at or below it).
function B.BandValue(e, level)
    local best = {}
    for _, step in ipairs(e.band or {}) do
        if level >= step[1] then best = step[2] end
    end
    return best
end

-- The kit buff (switched on) that replaces camp piece e, if any.
function B.ReplacedBy(e, state)
    for _, id in ipairs(e.yields or {}) do
        if state[id] then return B.KIT_BY_ID[id] end
    end
end

-- Your faction: "Alliance" or "Horde" (nil if the game won't say).
function B.MyFaction()
    local f = UnitFactionGroup and ns.try(UnitFactionGroup, "player")
    return type(f) == "string" and f or nil
end

-- A kit entry for the other faction (a city buff you can't get) is hidden.
function B.ForMyFaction(e)
    local mine = B.MyFaction()
    return not (e.faction and mine and e.faction ~= mine)
end

-- Which kit buffs are on you RIGHT NOW (for the left box with "On me now").
-- list = B.Read(). Returns:
--   onMe   = { [kit id] = { flat, pct, buff } } with the numbers read from
--            the buff on you (each camp object is its own piece);
--   extras = stat buffs on you that the kit doesn't know (any food that
--            isn't one of the kit's three, a trinket buff, ...).
-- Matching is by the buff's NAME, like everywhere else in this file.
function B.OnMe(list)
    local onMe, extras = {}, {}
    for _, b in ipairs(list or {}) do
        local found = false
        if b.camp then
            for _, pc in ipairs(b.camp) do
                onMe[pc.id] = { flat = pc.flat, pct = pc.pct, buff = b }
            end
            found = #b.camp > 0
        else
            local name = lower(b.name)
            for _, e in ipairs(B.KIT) do
                if not e.camp then
                    local hit = false
                    for _, nm in ipairs(e.names or { e.name }) do if lower(nm) == name then hit = true end end
                    if hit and (not e.match or b.flat[e.match]) then
                        onMe[e.id] = { flat = b.flat, pct = b.pct, buff = b }
                        found = true
                    end
                end
            end
        end
        if not found and b.stats then extras[#extras + 1] = b end
    end
    return onMe, extras
end

B.PRESETS = {
    { id = "solo", name = "Solo", tip = "Questing on your own: only your own Strength of Earth Totem (Grace of Air for Caster and Healer), once your level has it. No food: switch on what you use." },
    { id = "dungeon", name = "Dungeon", tip = "A 5-player group: the common class buffs and your totem. No elixirs or food: switch on what you use." },
    { id = "raid", name = "Raid", tip = "A full raid: every class buff, totems, elixirs, flask and food. World buffs stay off: switch on the ones you get." },
    { id = "clear", name = "Clear", tip = "Every buff off, Strength of Earth too. Then switch on only the ones you want." },
}

-- A buff seen on you with stats in its text: if it's a kit buff, remember
-- its real numbers (they win over the web numbers from then on).
function B.NoteSeen(b)
    local db = ns.db and ns.db()
    if not db then return end
    local name = lower(b.name)
    -- The camp buff: each piece is saved on its own, with your level (the
    -- numbers grow with it).
    if b.camp then
        local store = B.SeenStore(true)
        for _, pc in ipairs(b.camp) do
            if next(pc.flat) or next(pc.pct) then
                local flat, pct = {}, {}
                for k, v in pairs(pc.flat) do flat[k] = v end
                for k, v in pairs(pc.pct) do pct[k] = v end
                store[pc.id] = { flat = flat, pct = pct, name = pc.name, level = myLevel() }
            end
        end
        return
    end
    for _, e in ipairs(B.KIT) do
        local hit = false
        if not e.camp then
            for _, n in ipairs(e.names or { e.name }) do if lower(n) == name then hit = true end end
        end
        if hit and (not e.match or b.flat[e.match]) then
            local store = B.SeenStore(true)
            local flat, pct = {}, {}
            for k, v in pairs(b.flat) do flat[k] = v end
            for k, v in pairs(b.pct) do pct[k] = v end
            store[e.id] = { flat = flat, pct = pct, icon = b.icon, name = b.name }
        end
    end
end

-- The level the kit's standard (web) numbers are for: the highest rank.
B.KIT_LEVEL = 60

B.MyLevel = myLevel

-- Kit buffs seen on you, saved PER CHARACTER (an alt at level 20 must not
-- use the numbers your level 60 main saw). make = true creates the table.
function B.SeenStore(make)
    local db = ns.db()
    local key = (ns.try(UnitName, "player") or "?") .. "-" .. (ns.try(GetRealmName) or "")
    if make then
        db.kitSeenBy = db.kitSeenBy or {}
        db.kitSeenBy[key] = db.kitSeenBy[key] or {}
    end
    return db.kitSeenBy and db.kitSeenBy[key] or nil
end

-- Your own totem's number, read from the tooltip of the rank you have at
-- your level (Strength of Earth: "... strength ... by 14").
local STAT_WORD = { str = "strength", agi = "agility" }
local function ownTotemValues(e)
    if not (e.need and e.web and ns.SpellData and ns.SpellData.Best) then return nil end
    local rank = ns.SpellData.Best(e.need, myLevel())
    local desc = rank and type(rank.desc) == "string" and rank.desc:lower()
    if not desc then return nil end
    local flat = {}
    for k in pairs(e.web) do
        local word = STAT_WORD[k]
        local v = word and (tonumber(desc:match(word .. "[^%.]- by (%d+)")) or tonumber(desc:match("%+(%d+) " .. word)))
        if not v then return nil end
        flat[k] = v
    end
    return flat, rank
end

-- A kit buff's numbers: flat, pct, seen (true = from your game, white)
-- and how: "seen" (the buff was on you), "rank" (your own totem's
-- tooltip at your level) or "web" (the standard level 60 number).
function B.KitValues(e)
    local mine = B.SeenStore()
    local seen = mine and mine[e.id]
    -- Before v1.0.2 seen buffs were saved for the whole account. Those
    -- came from a max-level character, so only a max-level one uses them.
    if not seen and not e.camp and myLevel() >= B.KIT_LEVEL then seen = ns.db().kitSeen and ns.db().kitSeen[e.id] end
    -- A camp piece seen at another level: its number has changed since.
    if seen and e.band and seen.level and seen.level ~= myLevel() then seen = nil end
    if seen then return seen.flat or {}, seen.pct or {}, true, "seen" end
    -- Camp pieces: the web's number for your level.
    if e.band then return B.BandValue(e, myLevel()), e.webPct or {}, false, "level" end
    local own = ownTotemValues(e)
    if own then return own, {}, true, "rank" end
    return e.web or {}, e.webPct or {}, false, "web"
end

-- Below the kit's level the standard numbers are too high.
function B.KitLevelWarning()
    local lvl = myLevel()
    if lvl >= B.KIT_LEVEL then return nil end
    return ("You're level %d. Grey numbers are for level %d buffs: the ranks other players give you at your level are smaller, so the kit can count too much. Once a buff has been on you, its real numbers are used."):format(lvl, B.KIT_LEVEL)
end

-- Who a buff is for: "melee" (Melee style) or "caster" (Caster, Healer).
function B.KitFor(styleId) return styleId == "enh" and "melee" or "caster" end

-- Which kit buffs are on. First time: the Dungeon preset for your style.
-- B.KIT_RULES goes up when the presets change (v0.40.0: Solo and Dungeon
-- lost their elixir and food). A kit you last set with a preset button
-- (not changed by hand) is set again with the new rules.
B.KIT_RULES = 2
function B.KitState(styleId)
    local db = ns.db()
    if not db.kit then B.KitPreset("dungeon", styleId) end
    if (db.kitRules or 1) < B.KIT_RULES then
        if db.kitPreset then B.KitPreset(db.kitPreset, styleId) end
        db.kitRules = B.KIT_RULES
    end
    return db.kit
end

-- Your level has this spell (your own totems in the presets).
local function learned(key)
    if not (key and ns.SpellData and ns.SpellData.Best) then return true end
    local level = UnitLevel and ns.try(UnitLevel, "player") or 60
    return ns.SpellData.Best(key, level or 60) ~= nil
end

function B.KitPreset(id, styleId)
    local db = ns.db()
    local who = B.KitFor(styleId)
    db.kit = {}
    for _, e in ipairs(B.KIT) do
        local p = e.presets and e.presets[id]
        local forYou = (p == true and (not e.only or e.only == who)) or p == who
        -- Your own totem (Solo, Dungeon): only once your level has it. In
        -- a raid another Shaman can bring it.
        if forYou and (id == "raid" or learned(e.need)) then db.kit[e.id] = true end
    end
    db.kitPreset = id
    db.kitRules = B.KIT_RULES
end

-- Switch one on or off. Only one of a "one" group (one food).
function B.SetKit(id, on, styleId)
    local state = B.KitState(styleId)
    local e = B.KIT_BY_ID[id]
    if not e then return end
    if on and e.one then
        for _, o in ipairs(B.KIT) do if o.one == e.one then state[o.id] = nil end end
    end
    state[id] = on and true or nil
    ns.db().kitPreset = nil   -- changed by hand
end

-- The kit's stats to ADD to profile p (your gear only).
-- Percent buffs work on your stat after the flat buffs (Kings on top of
-- Mark of the Wild). Returns add (for SimMath.Apply) and the list used:
-- { entry, flat, pct, seen }.
function B.KitAdd(p, styleId)
    local state = B.KitState(styleId)
    local flat, pct, used = {}, {}, {}
    for _, e in ipairs(B.KIT) do
        if state[e.id] then
            local f, pc, seen = B.KitValues(e)
            -- A camp piece and its class buff don't stack: the class buff wins.
            local by = B.ReplacedBy(e, state)
            used[#used + 1] = { entry = e, flat = f, pct = pc, seen = seen, replacedBy = by }
            if not by then
                for k, v in pairs(f) do flat[k] = (flat[k] or 0) + v end
                for k, v in pairs(pc) do pct[k] = (pct[k] or 0) + v end
            end
        end
    end
    local add = {}
    for k, v in pairs(flat) do add[k] = v end
    for k, pc in pairs(pct) do
        local now = (p and p[k] or 0) + (flat[k] or 0)
        add[k] = (add[k] or 0) + now * pc / 100
    end
    return add, used
end

-- "+185 AP", "+10% Str, Agi, Int", "+3% spell crit".
local KIT_LABEL = { str = "Str", agi = "Agi", sta = "Stam", int = "Int", spi = "Spirit", sp = "spell power", heal = "healing",
    ap = "AP", crit = "% crit", mcrit = "% melee crit", scrit = "% spell crit", dmg = "% damage", hit = "% hit",
    mp5 = "mana per 5 sec", hp = "health", haste = "% speed" }
local KIT_ORDER = { "str", "agi", "sta", "int", "spi", "ap", "sp", "heal", "crit", "mcrit", "scrit", "hit", "dmg", "mp5", "hp", "haste" }
function B.KitText(flat, pct)
    local bits = {}
    for _, k in ipairs(KIT_ORDER) do
        local v = flat and flat[k]
        if v then
            local pctUnit = KIT_LABEL[k]:sub(1, 1) == "%"
            bits[#bits + 1] = ("+%s%s%s"):format(ns.fmt(v), pctUnit and "" or " ", KIT_LABEL[k])
        end
    end
    local ps, first = {}, nil
    for _, k in ipairs({ "str", "agi", "sta", "int", "spi" }) do
        if pct and pct[k] then ps[#ps + 1] = KIT_LABEL[k]; first = first or pct[k] end
    end
    if #ps == 5 then ps = { "all stats" } end
    if first then bits[#bits + 1] = ("+%s%% %s"):format(ns.fmt(first), table.concat(ps, ", ")) end
    return table.concat(bits, ", ")
end
