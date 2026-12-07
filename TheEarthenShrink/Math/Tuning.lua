-- The Earthen Shrink: the December 2026 Shaman class tuning
--
-- Blizzard's class tuning post (Angel pasted it, 2026-12-04). Hotfixes go
-- live "today (Dec 4) and Monday Dec 7", and the post doesn't say which
-- day is the Shaman one:
--   * Call of Thunder: ALSO makes Lightning Bolt and Chain Lightning cost
--     50% less mana.
--   * Lightning Mastery: cooldown 2 min (was 3 min).
--   * Maelstrom Weapon: ALSO +1/3/5/7/9% spell hit (by talent rank), and
--     each Maelstrom stack makes the next Lightning Bolt do 3/6/9/12/15%
--     more damage (by talent rank). Angel's 5/5 tooltip (live 2026-12-05):
--     "reduce the cast time and Mana cost of your next Lightning Bolt spell
--     by 20% and to increase its damage by 15%. Stacks up to 5 times."
--     Both numbers are per stack (5 x 20% = free and instant), so at 5/5
--     the bolt cast at 5 stacks does +75%.
--
-- The rule for every number here: what YOUR game says wins. These are only
-- the fallbacks for when the game can't tell us:
--   * Mana costs come from your spell tooltips, so they change by
--     themselves when the hotfix is live.
--   * Lightning Mastery's cooldown is asked from the game first.
--   * Spell hit: once the hotfix is live, the game's own spell hit number
--     already has Maelstrom's hit in it, so we must not add it again. See
--     T.MaelstromLive below for how we tell.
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
T.SHAMAN_DAY = "Dec 4 or Mon Dec 7"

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

-- Is the Maelstrom hotfix in YOUR game yet? Returns live (true/false) and
-- a short "how we know" for the tooltips and /es tuning.
--   1. The game's own talent text: the new text talks about spell hit.
--   2. The game's numbers: your spell hit is higher than your melee hit
--      by about the Maelstrom amount (in Forever they are one stat, so
--      only a spell-only bonus makes them differ).
--   3. Can't tell: before Monday Dec 7 we guess "not yet", after it "yes".
T.cache = nil
function T.MaelstromLive()
    if T.cache then return T.cache.live, T.cache.how end
    local text = ns.Talents and ns.Talents.GameDescription and ns.Talents.GameDescription("Maelstrom Weapon")
    if type(text) == "string" and text ~= "" then
        local lower = text:lower()
        local live = lower:find("hit", 1, true) ~= nil
        -- Only remember an answer that came from the game itself.
        T.cache = { live = live, how = live and "the game's talent text has spell hit" or "the game's talent text doesn't have spell hit yet" }
        return T.cache.live, T.cache.how
    end
    local real = ns.TalentMods and ns.TalentMods.RealPointsIn("Maelstrom Weapon") or 0
    local want = T.MaelstromHit(real)
    local spell = ns.clean and ns.clean(ns.try(GetSpellHitModifier))
    local melee = ns.clean and ns.clean(ns.try(GetHitModifier))
    if want > 0 and spell and melee and spell <= 30 then
        if spell - melee >= want - 0.01 then return true, "your spell hit is higher than your melee hit" end
    end
    local today = date and date("%Y%m%d") or "20261207"
    if today >= "20261207" then return true, "guessed: it should be live by Dec 7" end
    return false, "guessed: not live yet (goes live " .. T.SHAMAN_DAY .. ")"
end

function T.Reset() T.cache = nil end

-- Spell hit to ADD on top of profile p's spell hit number:
--   what p's Maelstrom points give, minus what the game already counted.
--   * You: the game counts YOUR points once the hotfix is live.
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

---------------------------------------------------------------------------
-- /es tuning: is each change in your game yet?
---------------------------------------------------------------------------
local function yesNo(b) return b and "|cff1eff00yes|r" or "|cffff8000not yet|r" end

function T.Print()
    T.Reset()
    local TL = ns.Talents
    ns.say("Shaman class tuning (hotfix " .. T.SHAMAN_DAY .. "):")
    local cot = TL and TL.GameDescription and TL.GameDescription("Call of Thunder")
    if cot then
        ns.say(" Call of Thunder 50% cheaper Lightning Bolt and Chain Lightning, in your game: " .. yesNo(cot:lower():find("mana", 1, true) ~= nil))
    else
        ns.say(" Call of Thunder: couldn't read the game's text (no points, or not learned)")
    end
    local lm, fromGame = T.Cooldown("Lightning Mastery", T.LM_CD)
    ns.say((" Lightning Mastery cooldown: %s sec (%s)"):format(ns.fmt(lm), fromGame and "from the game" or "patch notes"))
    local live, how = T.MaelstromLive()
    ns.say(" Maelstrom Weapon spell hit and bolt damage per stack, in your game: " .. yesNo(live) .. " (" .. how .. ")")
    local real = ns.TalentMods and ns.TalentMods.RealPointsIn("Maelstrom Weapon") or 0
    if real > 0 then
        ns.say((" Your Maelstrom Weapon %d: +%s%% spell hit, Maelstrom bolt at 5 stacks +%s%% damage"):format(real,
            ns.fmt(T.MaelstromHit(real)), ns.fmt(T.MaelstromBoltPerStack(real) * 5)))
    end
    ns.say(" Talent texts were checked against the live tooltips on Dec 5.")
end
