-- The Earthen Shrink: the December 2026 Shaman class tuning
--
-- Blizzard's class tuning post, December 2026:
--   * Call of Thunder: ALSO makes Lightning Bolt and Chain Lightning cost
--     50% less mana.
--   * Lightning Mastery: cooldown 2 min (was 3 min).
--   * Maelstrom Weapon: ALSO +1/3/5/7/9% spell hit (by talent rank). The
--     5/5 tooltip: "reduce the cast time and Mana cost of your next
--     Lightning Bolt spell by 20% and to increase its damage by 15%.
--     Stacks up to 5 times." Both numbers are per stack (5 x 20% = free
--     and instant), so at 5/5 the bolt cast at 5 stacks does +75%.
--
-- The rule for every number here: what YOUR game says wins. These are only
-- the fallbacks for when the game can't tell us:
--   * Mana costs come from your spell tooltips, so they change by
--     themselves when the hotfix is live.
--   * Lightning Mastery's cooldown is asked from the game first.
--   * Spell hit: the game's own spell hit number already has Maelstrom's
--     hit in it, so we must not add it again.
--
-- C# comparison: a static class with constants and a few small methods.

local _, ns = ...
local T = {}
ns.Tuning = T

-- Fallback numbers from the patch notes.
T.MW_HIT = { 1, 3, 5, 7, 9 }   -- spell hit % for 1..5 points
T.MW_BOLT_PER_STACK = { 3, 6, 9, 12, 15 } -- bolt damage % per stack, by rank
T.LM_CD = 120                  -- Lightning Mastery: 2 min (was 180)
T.FARSEER_CD = 180             -- Rage of the Farseer: 3 min (unchanged)
T.COT_COST = 50                -- Call of Thunder: 50% cheaper LB and CL

local function rankNum(name, n, pattern)
    if not ns.TalentMods then return 0, false end
    return ns.TalentMods.RankNumber(name, n, pattern)
end

---------------------------------------------------------------------------
-- Maelstrom Weapon
---------------------------------------------------------------------------
-- Spell hit for n points (0 = none).
function T.MaelstromHit(n)
    n = tonumber(n) or 0
    if n <= 0 then return 0 end
    local v = rankNum("Maelstrom Weapon", n, "hit with spells by (%d+%.?%d*)%%")
    if v and v > 0 then return v end
    return T.MW_HIT[math.min(n, #T.MW_HIT)]
end

-- Lightning Bolt damage % per Maelstrom stack (for n points).
function T.MaelstromBoltPerStack(n)
    n = tonumber(n) or 0
    if n <= 0 then return 0 end
    local v = rankNum("Maelstrom Weapon", n, "increase its damage by (%d+%.?%d*)%%")
    if v and v > 0 then return v end
    return T.MW_BOLT_PER_STACK[math.min(n, #T.MW_BOLT_PER_STACK)]
end

-- The Maelstrom changes are live, so the game's own spell hit number
-- already has your Maelstrom hit in it. Kept as a function so the callers
-- stay simple.
function T.MaelstromLive() return true, "live since the December 2026 class tuning" end

function T.Reset() end

-- Spell hit to ADD on top of profile p's spell hit number:
--   what p's Maelstrom points give, minus what the game already counted.
--   * You: the game already counts YOUR points.
--   * Stat Lab: your game number, so take your points out, put theirs in.
--   * Inspect: built from their gear only, so nothing is in it yet.
function T.ExtraSpellHit(p)
    if not ns.TalentMods then return 0 end
    local n = ns.TalentMods.PointsIn("Maelstrom Weapon", p)
    local want = T.MaelstromHit(n)
    local have = 0
    if not (p and p.source == "inspect") then
        local real = ns.TalentMods.RealPointsIn("Maelstrom Weapon", p)
        if real > 0 and T.MaelstromLive() then have = T.MaelstromHit(real) end
    end
    return want - have
end

---------------------------------------------------------------------------
-- Cooldowns you press
---------------------------------------------------------------------------
-- A talent's cooldown in seconds: the game's number if it gives one,
-- else the fallback. Returns seconds, and true if it came from the game.
function T.Cooldown(name, fallback)
    local id = ns.Talents and ns.Talents.SpellID and ns.Talents.SpellID(name)
    local ms = id and GetSpellBaseCooldown and ns.clean(ns.try(GetSpellBaseCooldown, id))
    if ms and ms > 1000 then return ms / 1000, true end
    return fallback, false
end

-- How many seconds of a fight a cooldown is up, if you press it at the
-- start and again every time it comes back.
function T.UpSeconds(dur, cd, fight)
    fight = math.max(1, fight or 1)
    if not cd or cd <= 0 then return math.min(dur, fight) end
    local up, t = 0, 0
    while t < fight do
        up = up + math.min(dur, fight - t)
        t = t + cd
    end
    return up
end
