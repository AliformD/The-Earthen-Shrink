-- The Earthen Shrink: buffs that change your stats right now
--
-- The problem (Angel, 2026-11-29): the addon reads your stats straight from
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
--
-- 🔶 Unverified, to check in game: the exact words Forever uses in buff
-- tooltips (campfire buffs especially). /es buffs prints what was read.

local _, ns = ...
local B = {}
ns.BuffMath = B

-- Stat words in buff text -> the Stat Lab's stat keys.
local STAT_WORDS = {
    { "strength", "str" }, { "agility", "agi" }, { "intellect", "int" },
}
local ALL_STATS = { "str", "agi", "int" }
-- UnitStat index for each stat (1 = Strength, 2 = Agility, 4 = Intellect).
local STAT_INDEX = { str = 1, agi = 2, int = 4 }

local function n(s) return tonumber(s) end

-- Reads the stat numbers out of one buff's tooltip text.
-- Returns a table like { int = 31, sp = 20 } (flat numbers) and a table of
-- percent bonuses like { str = 10, agi = 10, int = 10 } ("stats by 10%").
function B.ParseText(text)
    local flat, pct = {}, {}
    if type(text) ~= "string" or text == "" then return flat, pct end
    local low = text:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", " "):gsub("\n", " ")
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
            local allN, allPct = sentence:match("attributes by (%d+)(%%?)")
            if not allN then allN, allPct = sentence:match("stats by (%d+)(%%?)") end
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
                "spell damage by (%d+)", "spell power by (%d+)", "%+(%d+) spell power", "%+(%d+) spell damage")
            if sp then
                add(flat, "sp", sp)
                -- "Damage AND healing" lines count for healing too.
                if sentence:find("healing", 1, true) then add(flat, "heal", sp) end
            else
                add(flat, "heal", flatNum(sentence, "healing done by spells and effects by up to (%d+)",
                    "healing done by up to (%d+)", "healing by up to (%d+)", "%+(%d+) healing"))
            end
            -- Attack power: "Increases attack power by 115", "grants 140 attack power".
            add(flat, "ap", flatNum(sentence, "attack power by (%d+)", "grants (%d+) attack power", "%+(%d+) attack power"))
            -- Crit and hit, in %. Forever uses one crit and one hit for melee
            -- and spells, so we take the first number only.
            local crit = sentence:match("critical[%a ,]- by (%d+)%%") or sentence:match("crit[%a ]- by (%d+)%%")
            add(flat, "crit", n(crit))
            local hit = sentence:match("chance to hit[%a ,]- by (%d+)%%") or sentence:match("hit chance by (%d+)%%")
            add(flat, "hit", n(hit))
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
            out[#out + 1] = { name = name, icon = aura.icon, text = text, flat = flat, pct = pct,
                              stats = next(flat) ~= nil or next(pct) ~= nil }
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
local LABEL = { str = "Str", agi = "Agi", int = "Int", sp = "spell power", heal = "healing", ap = "AP",
                crit = "% crit", hit = "% hit" }
local ORDER = { "str", "agi", "int", "sp", "heal", "ap", "crit", "hit" }
function B.Describe(b)
    local bits = {}
    for _, k in ipairs(ORDER) do
        if b.flat[k] then
            local pctUnit = (k == "crit" or k == "hit")
            bits[#bits + 1] = ("+%s%s%s"):format(ns.fmt(b.flat[k]), pctUnit and "" or " ", LABEL[k])
        end
    end
    for _, k in ipairs(ALL_STATS) do
        if b.pct[k] then bits[#bits + 1] = ("+%s%% %s"):format(ns.fmt(b.pct[k]), LABEL[k]) end
    end
    return table.concat(bits, ", ")
end

-- /es buffs: what the addon read from your buffs, to check it in game.
function B.Print()
    local list, noApi = B.Read()
    if noApi then ns.say("|cffff4a3acan't read buffs on this client.|r") return end
    if #list == 0 then ns.say("no buffs on you right now.") return end
    for _, b in ipairs(list) do
        if b.stats then
            ns.say(("%s: |cff1eff00%s|r"):format(b.name, B.Describe(b)))
        else
            ns.say(("%s: |cff999999no stats found|r %s"):format(b.name, b.text ~= "" and ("(" .. b.text .. ")") or "(no tooltip text)"))
        end
    end
end
