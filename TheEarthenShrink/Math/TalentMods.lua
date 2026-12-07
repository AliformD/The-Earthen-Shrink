-- The Earthen Shrink: talents that change your spell tooltips
--
-- The problem (Angel found it while inspecting someone, 2026-11-12):
-- the game writes YOUR talents into YOUR spell tooltips. With Elemental
-- Weapons, your Rockbiter tooltip already shows the bigger number. The addon
-- reads tooltips, so without this file it gave that bigger number to every
-- player you inspect, even a low level Shaman who doesn't have the talent.
--
-- The fix, in three steps:
--   1. Read every talent's own text (from the game) and find the ones that
--      say "makes <a spell we use> X% stronger" or "X% cheaper".
--   2. Take YOUR talents out of the tooltip number: 29 ÷ 1.14 = 25.4.
--      That's the number with no talents at all.
--   3. Put the talents of the character we're working out back in:
--        you            -> your real talents (so nothing changes for you)
--        Stat Lab "Try"  -> the talents you ticked on the left
--        inspected      -> their talents, if the game lets us read them;
--                          otherwise "unknown, counted as none" (shown)
--
-- C# picture: think of it as  value / myMultiplier * theirMultiplier.
--
-- 🔶 Unverified, to check in game:
--   * that a talent's text shows the total for the points you have (so
--     "14%" with 2 points = 7% per point). With 0 points we assume the text
--     shows 1 point.
--   * that two talents on the same spell add up (+14% and +10% = +24%).
--   * spell power inside a tooltip is multiplied by the talent too. We
--     divide the whole number, which is right if the talent works that way.

local _, ns = ...
local TM = {}
ns.TalentMods = TM

-- Words in talent text -> the addon's spell keys. Longer names first, so
-- "Flametongue Totem" isn't also read as "Flametongue" (Weapon).
-- group = true: a word for a whole group of spells ("your totems",
-- "your healing spells"). See TM.GROUP_GAP below.
TM.HEALS = { "HW", "LHW", "CH", "RT" }
TM.DAMAGE = { "LB", "CL", "ES", "FlS", "FrS", "FN", "LS" }
TM.NAMES = {
    { "lesser healing wave", { "LHW" } },
    { "healing stream totem", { "HST" } },
    { "mana spring totem", { "MST" } },
    { "mana tide totem", { "MTT" } },
    { "flametongue totem", { "FTT" } },
    { "windfury totem", { "WFT" } },
    { "searing totem", { "ST" } },
    { "magma totem", { "MT" } },
    { "lightning shield", { "LS" } },
    { "chain lightning", { "CL" } },
    { "lightning bolt", { "LB" } },
    { "healing wave", { "HW" } },
    { "earth shock", { "ES" } },
    { "flame shock", { "FlS" } },
    { "frost shock", { "FrS" } },
    { "chain heal", { "CH" } },
    { "fire nova", { "FN" } },
    { "stormstrike", { "SS" } },
    { "riptide", { "RT" } },
    -- Call of Flame: "your Fire Totems" = the fire totems that do damage.
    { "fire totems", { "ST", "MT" } },
    { "healing stream", { "HST" } },   -- "your Mana Spring and Healing Stream Totems"
    { "mana spring", { "MST" } },
    { "mana tide", { "MTT" } },
    { "searing", { "ST" } },        -- "your Searing and Magma Totems"
    { "magma", { "MT" } },
    { "rockbiter", { "RB" } },
    { "flametongue", { "FT" } },
    { "frostbrand", { "FB" } },
    { "windfury", { "WF" } },
    { "weapon imbue", { "RB", "FT", "FB", "WF" } },
    { "weapon enchant", { "RB", "FT", "FB", "WF" } },
    { "shock", { "ES", "FlS", "FrS" } },
    -- Groups. Resto talents talk about "your healing spells" and "your
    -- totems" (Angel, 2026-11-29: Resto has talents that make totems and
    -- heals cheaper or faster, plus Purification and Tidal Mastery).
    { "healing spells", TM.HEALS, group = true },
    { "healing spell", TM.HEALS, group = true },
    { "lightning spells", { "LB", "CL" }, group = true },
    -- Elemental Fury: "your Fire, Frost, and Nature spells" = every
    -- damage spell the addon works out.
    { "fire, frost, and nature spells", TM.DAMAGE, group = true },
    { "totems", "TOTEMS", group = true },
    { "totem", "TOTEMS", group = true },
}

-- "Magma Totems" or "Healing Stream Totems": the group word "totems"
-- right after a totem's name belongs to that name, so it's not read as
-- "all your totems". A group word this close (in letters) to the name
-- before it is skipped.
TM.GROUP_GAP = 8

-- Every totem key (read from Data/Ranks.lua the first time it's needed).
local totemKeys
local function keysOf(list)
    if list ~= "TOTEMS" then return list end
    if not totemKeys then
        totemKeys = {}
        for _, spell in ipairs(ns.RANKS or {}) do
            if spell.kind == "totem" then totemKeys[#totemKeys + 1] = spell.key end
        end
    end
    return totemKeys
end

-- Words that mean the % is NOT about damage, attack power or mana cost
-- (so we leave it alone): cooldowns, threat and so on.
local IGNORE = { "cooldown", "duration", "threat", "range", "radius",
                 "chance", "parry", "dodge", "resist", "pushback", "interrupt", "slow" }
local POWER = { "damage", "attack power", "effect", "bonus", "heal", "increas", "improv" }

local function hasAny(s, words)
    for _, w in ipairs(words) do if s:find(w, 1, true) then return true end end
    return false
end

local function cleanText(s)
    if type(s) ~= "string" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", " ")
    return s
end

-- Reads one talent's text. Returns a list of mods and a list of spell keys
-- it mentions without a number we could read. Each mod is one of:
--   { key = "RB", kind = "power", pct = 14 }   stronger by 14%
--   { key = "ES", kind = "cost",  pct = 4 }    4% cheaper
--   { key = "HW", kind = "time",  sec = -0.1 } cast time 0.1 sec shorter
--   { key = "HW", kind = "crit",  pct = 1 }    +1% crit chance
--   { key = "_regen", kind = "regen", pct = 50 } 50% of your mana regen
--                                       keeps going while casting
--   { key = "ES", kind = "cd", sec = -1 }    cooldown 1 sec shorter
--   { key = "FlS", kind = "dur", sec = 9 }   lasts 9 sec longer (Call of Flame)
--   { key = "LB", kind = "critdmg", pct = 100 } crits do 100% more extra
--                                       damage (Elemental Fury: +50% -> +100%)
--   { key = "LB", kind = "proc", pct = 15 }  15% more damage on average
--                                       from a free extra hit (Lightning
--                                       Overload: 30% chance of half damage)
--   { key = "_devastation", kind = "meleecrit", pct = 9, sec = 10 }
--                                       a spell crit gives +9% melee crit
--                                       for 10 sec (Elemental Devastation)
--   { key = "_clearcast", kind = "clearcast", pct = 10 } 10% chance after
--                                       a damage spell that the next one is
--                                       free (Elemental Focus)
function TM.ParseText(text)
    text = cleanText(text)
    local found, unread = {}, {}
    if not text then return found, unread end
    local lower = text:lower()
    for sentence in (lower .. ". "):gmatch("(.-)%.%s") do
        -- Mana regeneration while casting (Mindfulness, Improved
        -- Stormstrike). Not tied to a spell, so it has its own key.
        if sentence:find("regenerat", 1, true) and sentence:find("casting", 1, true) then
            local chance, gain = sentence:match("(%d+%.?%d*)%% chance to gain (%d+%.?%d*)%% mana regenerat")
            if chance then
                -- Improved Stormstrike (Forever): "When you Stormstrike, you
                -- have a 50/100% chance to gain 50% mana regeneration while
                -- casting spells for 15 sec". Stormstrike every 8 sec keeps
                -- a 15 sec buff up, so we count chance x 50% as always on
                -- (Angel, 2026-11-29: Mindfulness + Improved Stormstrike =
                -- 100%).
                found[#found + 1] = { key = "_regen", kind = "regen", pct = tonumber(chance) * tonumber(gain) / 100 }
            else
                local num = sentence:match("(%d+%.?%d*)%%")
                if num then found[#found + 1] = { key = "_regen", kind = "regen", pct = tonumber(num) } end
            end
        end
        -- Elemental Devastation: "Your Critical Strikes with direct damage
        -- spells increase your chance to get a Critical Strike with melee
        -- attacks by 9% for 10 sec."
        if sentence:find("critical strike with melee", 1, true) and sentence:find("spells", 1, true) then
            local num = sentence:match("by (%d+%.?%d*)%%")
            local sec = sentence:match("for (%d+%.?%d*) sec")
            if num then found[#found + 1] = { key = "_devastation", kind = "meleecrit", pct = tonumber(num), dur = tonumber(sec) or 10 } end
        end
        -- Elemental Focus: "a 10% chance to enter a Clearcasting state".
        if sentence:find("clearcasting", 1, true) and sentence:find("chance", 1, true) then
            local num = sentence:match("(%d+%.?%d*)%% chance")
            if num then found[#found + 1] = { key = "_clearcast", kind = "clearcast", pct = tonumber(num) } end
        end
        -- Lightning Overload: "a 30% chance to cast a second, similar
        -- spell ... that causes half damage". On average that's 30% x half
        -- = 15% more damage, for free. Counted on top of the tooltip.
        local overload = sentence:find("second", 1, true) and sentence:find("half damage", 1, true)
        -- Find every spell name, longest first. Each found name is blanked
        -- out so a shorter name can't match the same words again.
        local work, hits = sentence, {}
        for _, pair in ipairs(TM.NAMES) do
            local start = 1
            while true do
                local a, b = work:find(pair[1], start, true)
                if not a then break end
                -- Only whole words: "totem" must not match inside "totemic".
                local after = work:sub(b + 1, b + 1)
                if after:match("%a") and not (after == "s" and not work:sub(b + 2, b + 2):match("%a")) then
                    start = b + 1
                else
                    hits[#hits + 1] = { pos = a, stop = b, keys = keysOf(pair[2]), group = pair.group }
                    work = work:sub(1, a - 1) .. ("#"):rep(b - a + 1) .. work:sub(b + 1)
                    start = b + 1
                end
            end
        end
        table.sort(hits, function(x, y) return x.pos < y.pos end)
        -- Drop a group word that belongs to the name just before it.
        local kept = {}
        for _, h in ipairs(hits) do
            local prev = kept[#kept]
            -- A group word only counts after "your", "all" or "of"
            -- ("the mana cost of your totems"). "your Strength of Earth
            -- and Grace of Air Totems" is about two totems, not all of them.
            local before = sentence:sub(1, h.pos - 1):match("(%a+)%s*$")
            local generic = before == "your" or before == "all" or before == "of"
            if not (h.group and ((prev and not prev.group and h.pos - prev.stop <= TM.GROUP_GAP) or not generic)) then kept[#kept + 1] = h end
        end
        hits = kept
        if overload then
            local num = sentence:match("(%d+%.?%d*)%% chance")
            for _, h in ipairs(hits) do
                for _, k in ipairs(h.keys) do
                    if num then found[#found + 1] = { key = k, kind = "proc", pct = tonumber(num) / 2 } end
                end
            end
            hits = {}
        end
        local segStart = 1
        for i, h in ipairs(hits) do
            -- The first number after the name is its number ("... Rockbiter
            -- Weapon by 7%, your Flametongue Weapon by 5%"). Cast time
            -- talents say seconds instead ("by 0.1 sec").
            local pa, pb, num = sentence:find("(%d+%.?%d*)%%", h.stop + 1)
            local sa, sb, snum = sentence:find("(%d+%.?%d*) sec", h.stop + 1)
            local useSec = sa and (not pa or sa < pa)
            if useSec then pa, pb, num = sa, sb, snum end
            if not pa then
                for _, k in ipairs(h.keys) do unread[#unread + 1] = k end
            else
                -- The words that describe this number: from the end of the
                -- last number to the end of this one.
                local seg = sentence:sub(segStart, pb)
                -- "Rockbiter and Flametongue by 10%": both names share the
                -- number, so the next name keeps the same words.
                local nextHit = hits[i + 1]
                if not nextHit or nextHit.pos > pb then segStart = pb + 1 end
                -- "a 70% chance to not lose casting time" (Eye of the Storm,
                -- Healing Focus): the number is a CHANCE, not more damage.
                -- Before v0.34 these were read as "+70% damage/healing".
                local isChance = sentence:sub(pb + 1, pb + 12):match("^%s*chance") ~= nil
                local isCast = seg:find("cast", 1, true) and seg:find("time", 1, true)
                local less = seg:find("reduc", 1, true) or seg:find("decreas", 1, true)
                local v = tonumber(num)
                local mod
                if isChance then
                    mod = nil
                elseif useSec then
                    if isCast then mod = { kind = "time", sec = less and -v or v }
                    elseif seg:find("cooldown", 1, true) and not seg:find("duration", 1, true) then mod = { kind = "cd", sec = less and -v or v }
                    -- "increases the duration of your Flame Shock spell by
                    -- 9 sec" (Call of Flame): a longer damage over time.
                    elseif seg:find("duration", 1, true) then
                        -- The verb right before "the duration" decides (Trial
                        -- by Fire: "reduces its cooldown ..., and increases
                        -- the duration of your Magma Totem by 20 sec").
                        local verb = seg:match("(%a+) the duration") or ""
                        local shorter = verb:find("^reduc") or verb:find("^decreas")
                        mod = { kind = "dur", sec = shorter and -v or v }
                    end
                elseif seg:find("critical", 1, true) and seg:find("damage bonus", 1, true) then
                    mod = { kind = "critdmg", pct = less and -v or v }
                elseif seg:find("cost", 1, true) then
                    mod = { kind = "cost", pct = v }
                elseif isCast then
                    -- "cast time reduced by 10%": as a share of the cast.
                    mod = { kind = "time", timePct = less and -v or v }
                elseif seg:find("critical", 1, true) and seg:find("chance", 1, true) then
                    mod = { kind = "crit", pct = less and -v or v }
                elseif not hasAny(seg, IGNORE) and not seg:find("critical", 1, true) and hasAny(sentence, POWER) then
                    mod = { kind = "power", pct = less and -v or v }
                end
                if mod then
                    for _, k in ipairs(h.keys) do
                        local m = { key = k }
                        for f, x in pairs(mod) do m[f] = x end
                        found[#found + 1] = m
                    end
                end
            end
        end
        -- "... of your Lightning Bolt and Chain Lightning spells by 5% and
        -- reduces THEIR Mana cost by 50%" (Call of Thunder, Dec 2026): a
        -- second number with no spell name, about the same spells.
        if #hits > 0 then
            local rest = sentence:sub(segStart)
            local a, b, num = rest:find("their[^%%]-(%d+%.?%d*)%%")
            if a then
                local seg, v = rest:sub(a, b), tonumber(num)
                local mod
                if seg:find("cost", 1, true) then mod = { kind = "cost", pct = v }
                elseif seg:find("critical", 1, true) and seg:find("chance", 1, true) then mod = { kind = "crit", pct = v } end
                if mod then
                    for _, h in ipairs(hits) do
                        for _, k in ipairs(h.keys) do
                            local m = { key = k }
                            for f, x in pairs(mod) do m[f] = x end
                            found[#found + 1] = m
                        end
                    end
                end
            end
        end
    end
    return found, unread
end

-- The number a mod changes, whatever its kind (pct, or sec for cast time).
local function amount(m)
    return m.sec or m.timePct or m.pct or 0
end
TM.Amount = amount

---------------------------------------------------------------------------
-- Your talents (read once, again when talents or spells change)
---------------------------------------------------------------------------

TM.cache = nil

-- Reads one talent into c.mods. With the game's text for every rank
-- (Data/TalentData.lua) each mod gets byRank = { rank 1 total, rank 2
-- total, ... }, so uneven steps like 17% / 33% / 50% come out exact.
-- Without it we only have one text and assume it shows `textPoints`.
local function addTalent(c, name, max, text, textPoints, byRankTexts)
    local found, unread = TM.ParseText(text)
    local perRank
    if byRankTexts then
        perRank = {}
        for r, t in ipairs(byRankTexts) do perRank[r] = (TM.ParseText(t)) end
    end
    for i, m in ipairs(found) do
        local byRank
        if perRank then
            byRank = {}
            for r = 1, #perRank do
                local other = perRank[r][i]
                -- Same mod on every rank (same spell, same kind), else skip.
                byRank[r] = (other and other.key == m.key and other.kind == m.kind) and amount(other) or nil
            end
            if #byRank ~= #perRank then byRank = nil end
        end
        local total = byRank and byRank[#byRank] or amount(m)
        local points = byRank and #byRank or textPoints
        c.mods[m.key] = c.mods[m.key] or {}
        table.insert(c.mods[m.key], { talent = name, kind = m.kind, perPoint = total / points,
            byRank = byRank, dur = m.dur,
            textPct = total, textPoints = points, max = max, text = text,
            fromData = byRank ~= nil, sec = m.sec ~= nil, timePct = m.timePct ~= nil })
    end
    for _, k in ipairs(unread) do
        c.unread[k] = c.unread[k] or {}
        c.unread[k][name] = text
    end
end

-- Talents that have their own math in Math/Rotation.lua, so the general
-- text reader must not ALSO read them. Maelstrom Weapon's "reduce the cast
-- time and Mana cost of your next Lightning Bolt spell by 20%" is per
-- stack, not "Lightning Bolt is always 20% cheaper".
TM.OWN_MATH = { ["Maelstrom Weapon"] = true }

local function scan()
    local c = { mods = {}, unread = {}, real = nil }
    local TL = ns.Talents
    local list = TL and TL.List and TL.List("player")
    if not list then c.cantRead = true end
    c.real = list and {} or nil
    local done = {}
    for _, t in ipairs(list or {}) do
        c.real[t.name] = (c.real[t.name] or 0) + (t.rank or 0)
    end
    -- 1. Every talent we have the text for each rank of (from /es export).
    --    Talents you press (Stormstrike, Lightning Mastery...) are skipped:
    --    their numbers are a short effect, not always on. (Before v0.21,
    --    Stormstrike's "+20% on your next Lightning Bolt" was wrongly read
    --    as always on.)
    for _, d in ipairs(ns.TALENT_DATA or {}) do
        done[d.name] = true
        if not d.active and not TM.OWN_MATH[d.name] and d.ranks[#d.ranks] and d.ranks[#d.ranks] ~= "" then
            addTalent(c, d.name, d.max, d.ranks[#d.ranks], d.max, d.ranks)
        end
    end
    -- 2. Any other talent the game lists (new after a patch): the game's
    --    own text. 🔶 It may be the rank 1 text whatever your points.
    for _, t in ipairs(list or {}) do
        if not done[t.name] then
            done[t.name] = true
            local text = TL.GameDescription and TL.GameDescription(t.name) or TL.Description(t.name)
            if text then addTalent(c, t.name, t.max, text, math.max(1, t.rank or 0)) end
        end
    end
    return c
end

function TM.Data()
    if not TM.cache then TM.cache = scan() end
    return TM.cache
end

function TM.Reset() TM.cache = nil end

-- Your real points: { [talent name] = points }, or nil if unreadable.
function TM.RealPoints()
    return TM.Data().real
end

-- Talents that change one spell: list of { talent, kind, perPoint, ... }.
function TM.ModsFor(key)
    return TM.Data().mods[key] or {}
end

-- Every talent the addon found that changes a spell or buff it uses.
-- Returns a sorted list of names.
function TM.TalentNames()
    local seen, out = {}, {}
    for _, list in pairs(TM.Data().mods) do
        for _, m in ipairs(list) do
            if not seen[m.talent] then seen[m.talent] = true; out[#out + 1] = m.talent end
        end
    end
    table.sort(out)
    return out
end

-- The talent points the math should use for profile p.
--   p.talentPoints = a map (inspected player, Stat Lab), else your own.
local function pointsFor(p)
    if p and p.talentPoints then return p.talentPoints end
    return TM.RealPoints() or {}
end

-- Adds up one kind of change for one spell and points map: the % (or
-- seconds, for cast time) from every talent that has points.
-- which = "sec" or "timePct" picks one of the two cast time kinds.
function TM.Sum(key, kind, points, which)
    local sum = 0
    for _, m in ipairs(TM.ModsFor(key)) do
        if m.kind == kind and (not which or m[which]) then sum = sum + TM.ModValue(m, points[m.talent] or 0) end
    end
    return sum
end

-- What one mod gives for n points: the game's own number for that rank
-- when we have it, else per point x points.
function TM.ModValue(m, n)
    n = n or 0
    if n <= 0 then return 0 end
    if m.byRank then return m.byRank[math.min(n, #m.byRank)] or 0 end
    return m.perPoint * n
end

-- The talent points for profile p (yours if p has none).
function TM.PointsFor(p) return pointsFor(p) end

-- Extra crit DAMAGE (in %, on top of the normal crit bonus) for one spell
-- (Elemental Fury). 100 means the crit bonus is doubled.
function TM.CritDamage(key, p)
    return TM.Sum(key, "critdmg", pointsFor(p))
end

-- Cooldown change in seconds for one spell (Reverberation: shocks -1 sec).
-- 🔶 We don't know yet if the game's tooltip already shows the shorter
-- cooldown. We assume it shows the normal one (like cast time talents,
-- yours are taken out first, so it's right either way for you).
function TM.CooldownDelta(key, p)
    return TM.Sum(key, "cd", pointsFor(p)) - TM.Sum(key, "cd", TM.RealPoints() or {})
end

-- Duration change in seconds for one spell's damage over time (Call of
-- Flame: Flame Shock +9 sec), theirs minus yours.
function TM.DurationDelta(key, p)
    return TM.Sum(key, "dur", pointsFor(p)) - TM.Sum(key, "dur", TM.RealPoints() or {})
end

-- One special talent (Elemental Devastation, Elemental Focus) for profile
-- p: returns the value for their points and the mod, or 0.
function TM.Special(key, p)
    local pts = pointsFor(p)
    for _, m in ipairs(TM.ModsFor(key)) do
        local n = pts[m.talent] or 0
        if n > 0 then return TM.ModValue(m, n), m, n end
    end
    return 0
end

-- Multiplier for one spell and points map. kind "power" adds, "cost"
-- takes away (Convection-style "mana cost reduced by 8%").
function TM.Multiplier(key, kind, points)
    local sum = TM.Sum(key, kind, points)
    if kind == "cost" then return math.max(0, 1 - sum / 100) end
    return math.max(0, 1 + sum / 100)
end

-- How profile p's numbers compare with your tooltip, for one spell.
-- Returns powerRatio, costRatio.
function TM.Ratio(key, p)
    local real = TM.RealPoints() or {}
    local them = pointsFor(p)
    local function r(kind)
        local mine = TM.Multiplier(key, kind, real)
        if mine <= 0 then return 1 end
        return TM.Multiplier(key, kind, them) / mine
    end
    return r("power"), r("cost")
end

-- Cast time for profile p. The game's cast time already has YOUR cast
-- time talents in it (🔶 that's how Classic showed it), so we take yours
-- out and put theirs in:  tooltip - (yours) + (theirs).
-- Returns the new cast time and the change in seconds.
function TM.CastTime(key, cast, p)
    if not cast then return cast, 0 end
    local real, them = TM.RealPoints() or {}, pointsFor(p)
    local base = cast - TM.Sum(key, "time", real, "sec")
    local pctMine = 1 + TM.Sum(key, "time", real, "timePct") / 100
    if pctMine > 0 then base = base / pctMine end
    local out = (base + TM.Sum(key, "time", them, "sec")) * (1 + TM.Sum(key, "time", them, "timePct") / 100)
    out = math.max(0, out)
    return out, out - cast
end

-- Extra crit chance (in %) from talents for one spell. Tooltips and the
-- game's crit number don't include talents that only touch some spells
-- (like Tidal Mastery on heals), so this is added on top. 🔶
function TM.CritBonus(key, p)
    return TM.Sum(key, "crit", pointsFor(p))
end

-- Share of your mana regeneration that keeps going while you cast
-- (0 to 1), from talents like Mindfulness and Improved Stormstrike.
-- Angel, in game 2026-11-29: Mindfulness = 50%, and with Improved
-- Stormstrike too it's 100%. HOW MUCH comes from the talent text.
-- points = a points map (nil = your real talents).
-- Returns the share, and a list of { talent, points, pct } that gave it.
function TM.RegenShare(points)
    points = points or TM.RealPoints() or {}
    local sum, from = 0, {}
    for _, m in ipairs(TM.ModsFor("_regen")) do
        local n = points[m.talent] or 0
        if n > 0 then
            local v = TM.ModValue(m, n)
            sum = sum + v
            from[#from + 1] = { talent = m.talent, points = n, pct = v }
        end
    end
    return math.min(1, math.max(0, sum / 100)), from
end

local function describe(key, points)
    local parts = {}
    for _, m in ipairs(TM.ModsFor(key)) do
        local n = points[m.talent] or 0
        if n > 0 then
            local v = TM.ModValue(m, n)
            local what
            if m.kind == "time" and m.sec then
                what = ("%s%s sec cast"):format(v >= 0 and "+" or "", ns.fmt(v, 2))
            elseif m.kind == "time" then
                what = ("%s%s%% cast time"):format(v >= 0 and "+" or "", ns.fmt(v, 1))
            elseif m.kind == "crit" then
                what = ("%s%s%% crit"):format(v >= 0 and "+" or "", ns.fmt(v, 1))
            elseif m.kind == "cost" then
                what = ("-%s%% mana"):format(ns.fmt(v, 1))
            elseif m.kind == "critdmg" then
                what = ("+%s%% crit damage bonus"):format(ns.fmt(v, 0))
            elseif m.kind == "proc" then
                what = ("+%s%% from extra hits"):format(ns.fmt(v, 1))
            elseif m.kind == "cd" then
                what = ("%s%s sec cooldown"):format(v >= 0 and "+" or "", ns.fmt(v, 1))
            elseif m.kind == "dur" then
                what = ("%s%s sec longer"):format(v >= 0 and "+" or "", ns.fmt(v, 1))
            else
                what = ("%s%s%%"):format(v >= 0 and "+" or "", ns.fmt(v, 1))
            end
            parts[#parts + 1] = ("%s %d (%s)"):format(m.talent, n, what)
        end
    end
    return #parts > 0 and table.concat(parts, ", ") or "none"
end

local function scaled(t, fields, by)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = v end
    for _, k in ipairs(fields) do
        if type(c[k]) == "number" then c[k] = c[k] * by end
    end
    return c
end

-- A copy of one spell rank with profile p's talents instead of yours.
-- Returns the same rank if no talent touches this spell.
function TM.AdjustRank(rank, p)
    if not rank or not p or rank.talent then return rank end
    local mods = TM.ModsFor(rank.key)
    local unread = TM.Data().unread[rank.key]
    if #mods == 0 and not unread and not p.talentsUnknown then return rank end
    local power, cost = TM.Ratio(rank.key, p)
    -- Extra free hits (Lightning Overload) are never in a tooltip, so only
    -- the character's own points count, on top.
    local proc = TM.Sum(rank.key, "proc", pointsFor(p))
    power = power * (1 + proc / 100)
    local c = {}
    for k, v in pairs(rank) do c[k] = v end
    c.imbue = scaled(rank.imbue, { "ap", "min", "max" }, power)
    c.dmg = scaled(rank.dmg, { "min", "max", "dot" }, power)
    c.totem = scaled(rank.totem, { "min", "max", "mana" }, power)
    c.shield = scaled(rank.shield, { "dmg" }, power)
    c.heal = scaled(rank.heal, { "min", "max", "hot" }, power)
    if rank.mana then c.mana = rank.mana * cost end
    local castDelta = 0
    if rank.cast then c.cast, castDelta = TM.CastTime(rank.key, rank.cast, p) end
    local crit = TM.CritBonus(rank.key, p)
    local critDmg = TM.CritDamage(rank.key, p)
    local cdDelta = TM.CooldownDelta(rank.key, p)
    if rank.cooldown and math.abs(cdDelta) > 1e-9 then c.cooldown = math.max(0, rank.cooldown + cdDelta) end
    -- Longer damage over time (Call of Flame: Flame Shock +9 sec). Same
    -- ticks, so more of them: the over-time damage grows with the time.
    -- Yours are taken out first, like cooldowns. (guess: the game's
    -- tooltip shows the normal length; right for you either way)
    local durDelta = TM.DurationDelta(rank.key, p)
    if c.dmg and c.dmg.dot and c.dmg.dotSec and c.dmg.dotSec > 0 and math.abs(durDelta) > 1e-9 then
        local newSec = math.max(1, c.dmg.dotSec + durDelta)
        c.dmg = scaled(c.dmg, { "dot" }, newSec / c.dmg.dotSec)
        c.dmg.dotSec = newSec
    end

    local real = TM.RealPoints() or {}
    local them = pointsFor(p)
    local info = { power = power, cost = cost, castDelta = castDelta, crit = crit, critDmg = critDmg, proc = proc,
        cdDelta = cdDelta, durDelta = durDelta, unknown = p.talentsUnknown, lines = {} }
    local L = info.lines
    if #mods > 0 then
        L[#L + 1] = { "Your tooltip includes your talents", describe(rank.key, real) }
        local who = p.source == "inspect" and ((p.name or "Their") .. "'s talents")
            or p.source == "sim" and "Stat Lab talents" or "Talents used"
        L[#L + 1] = { who, p.talentsUnknown and "|cffff8000unknown, counted as none|r" or describe(rank.key, them) }
        if math.abs(power - 1) > 1e-9 then L[#L + 1] = { "So the numbers are multiplied by", ns.fmt(power, 3) } end
        if math.abs(cost - 1) > 1e-9 then L[#L + 1] = { "Mana cost multiplied by", ns.fmt(cost, 3) } end
        if math.abs(castDelta) > 1e-9 then
            L[#L + 1] = { "Cast time", ("%s sec (%s%s sec)"):format(ns.fmt(c.cast, 2), castDelta > 0 and "+" or "", ns.fmt(castDelta, 2)) }
        end
        if math.abs(crit) > 1e-9 then L[#L + 1] = { "Extra crit chance from talents", ("+%s%%"):format(ns.fmt(crit, 1)) } end
        if math.abs(critDmg) > 1e-9 then L[#L + 1] = { "Crits hit harder (talents)", ("+%s%% crit bonus"):format(ns.fmt(critDmg, 0)) } end
        if math.abs(proc) > 1e-9 then L[#L + 1] = { "Free extra hits (talents)", ("+%s%% damage on average"):format(ns.fmt(proc, 1)) } end
        if math.abs(cdDelta) > 1e-9 then L[#L + 1] = { "Cooldown change (talents)", ("%s%s sec"):format(cdDelta > 0 and "+" or "", ns.fmt(cdDelta, 1)) } end
        if math.abs(durDelta) > 1e-9 then L[#L + 1] = { "Lasts longer (talents)", ("%s%s sec"):format(durDelta > 0 and "+" or "", ns.fmt(durDelta, 1)) } end
        L[#L + 1] = "Talent numbers come from the game's text for each rank (your /es export)."
    end
    if unread then
        local names = {}
        for n in pairs(unread) do names[#names + 1] = n end
        table.sort(names)
        L[#L + 1] = ("|cffff8000%s mentions this spell, but the addon couldn't read how much it changes it. The numbers may still include it.|r"):format(table.concat(names, ", "))
    end
    c.talent = info
    return c
end

-- One short line for the "Numbers used" lists: which talents the math uses.
function TM.Summary(p)
    local names = TM.TalentNames()
    if TM.Data().cantRead then return "couldn't read your talents", "warn" end
    if p.talentsUnknown then return "couldn't read their talents: counted as none", "warn" end
    local them = pointsFor(p)
    local parts = {}
    for _, n in ipairs(names) do
        if (them[n] or 0) > 0 then parts[#parts + 1] = n .. " " .. them[n] end
    end
    if #names == 0 then return "no talent found that changes these spells", "ok" end
    return #parts > 0 and table.concat(parts, ", ") or "none of: " .. table.concat(names, ", "), "ok"
end

---------------------------------------------------------------------------
-- A number from one talent's own text, for the points someone has
---------------------------------------------------------------------------
-- Uses the game's text for that exact rank (Data/TalentData.lua), so
-- 3 points of Ancestral Knowledge reads "by 6%", not the rank 1 "2%".
--   name    = talent name, n = points (0 or nil gives 0)
--   pattern = a Lua pattern with one number capture, like "by (%d+)%%"
-- Returns the number (0 if no points or not found), and true if it came
-- from the game's text.
function TM.RankNumber(name, n, pattern)
    n = tonumber(n) or 0
    if n <= 0 then return 0, false end
    for _, d in ipairs(ns.TALENT_DATA or {}) do
        if d.name == name then
            local text = d.ranks[math.min(n, #d.ranks)]
            local v = text and tonumber(text:lower():match(pattern))
            return v or 0, v ~= nil
        end
    end
    return 0, false
end

-- Points in one talent for profile p (Stat Lab / inspect), and your real
-- points (or their real ones when inspecting).
function TM.PointsIn(name, p)
    return (pointsFor(p))[name] or 0
end
function TM.RealPointsIn(name, p)
    local real = (p and p.realTalentPoints) or TM.RealPoints() or {}
    return real[name] or 0
end

-- Talents whose text /es talents prints, to check against the game.
TM.CHECK_TEXTS = { "Elemental Weapons", "Spirit Weapons", "Improved Lightning Shield", "Mindfulness",
    "Improved Stormstrike", "Tidal Mastery", "Purification", "Restorative Totems", "Mana Tide Totem",
    "Totemic Focus", "Tidal Focus", "Improved Healing Wave", "Healing Focus" }

-- /es talents: what the addon read from your talents, to check it.
function TM.Print()
    TM.Reset()
    local d = TM.Data()
    if d.cantRead then
        ns.say("|cffff8000couldn't read your talents|r, so tooltip numbers are used as they are (with your talents in them).")
        return
    end
    local any = false
    local keys = {}
    for key in pairs(d.mods) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local list = d.mods[key]
        local spell = ns.RANKS_BY_KEY[key]
        local what = key == "_regen" and "mana regen while casting" or (spell and spell.name or key)
        for _, m in ipairs(list) do
            any = true
            local per
            if m.kind == "time" and m.sec then per = ("cast time %s%s sec"):format(m.perPoint >= 0 and "+" or "", ns.fmt(m.perPoint, 2))
            elseif m.kind == "time" then per = ("cast time %s%s%%"):format(m.perPoint >= 0 and "+" or "", ns.fmt(m.perPoint, 2))
            elseif m.kind == "cost" then per = ("mana cost -%s%%"):format(ns.fmt(m.perPoint, 2))
            elseif m.kind == "crit" then per = ("crit chance %s%s%%"):format(m.perPoint >= 0 and "+" or "", ns.fmt(m.perPoint, 2))
            elseif m.kind == "regen" then per = ("+%s%%"):format(ns.fmt(m.perPoint, 2))
            else per = ("%s%s%%"):format(m.perPoint >= 0 and "+" or "", ns.fmt(m.perPoint, 2)) end
            ns.say(("%s %d point(s): %s %s per point (text says %s%s for %d point(s))"):format(
                m.talent, (d.real or {})[m.talent] or 0, what, per,
                ns.fmt(m.textPct, 2), m.sec and " sec" or "%", m.textPoints))
        end
    end
    for key, names in pairs(d.unread) do
        for name, text in pairs(names) do
            ns.say(("|cffff8000%s mentions %s but no %% was read:|r %s"):format(name, key, text))
        end
    end
    if not any then ns.say("no talent found that changes the spells or weapon buffs the addon uses.") end
    -- The texts Angel asked about (2026-11-12 and 2026-11-29), so they can
    -- be checked against the game in one go.
    for _, name in ipairs(TM.CHECK_TEXTS) do
        local text = ns.Talents.Description(name)
        if text or name == "Elemental Weapons" or name == "Spirit Weapons" then
            ns.say(("%s %d point(s) text: |cffaaaaaa%s|r"):format(name, (d.real or {})[name] or 0, text or "(the game didn't give us its text)"))
        end
    end
    -- Mana regen as the game reports it (Mindfulness, Improved Stormstrike, Spirit).
    if ns.SimMath and ns.SimMath.RegenLines then
        for _, l in ipairs(ns.SimMath.RegenLines(ns.Profile.Player())) do
            ns.say(type(l) == "table" and (l[1] .. ": " .. l[2]) or l)
        end
    end
end

ns.on("SPELLS_CHANGED", TM.Reset)
ns.on("SPELLS_CHANGED", function() if ns.Tuning then ns.Tuning.Reset() end end)
ns.on("PLAYER_TALENT_UPDATE", TM.Reset)
ns.on("TRAIT_CONFIG_UPDATED", TM.Reset)
ns.on("CHARACTER_POINTS_CHANGED", TM.Reset)
