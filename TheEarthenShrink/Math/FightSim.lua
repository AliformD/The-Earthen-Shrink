-- The Earthen Shrink: simulated fights (Stat Lab, DPS view)
--
-- The rest of the Stat Lab is MATH: one perfect average fight, worked out
-- in an instant. Real fights are lucky or unlucky: a swing misses, a bolt
-- crits, Windfury goes off three times in a row, the fight ends just
-- before your next Stormstrike.
--
-- This file plays out 100 fights (Angel, 2026-12-07) and rolls the dice
-- for every single swing and cast:
--   * does it happen? (Windfury's chance on each swing)
--   * does it land?   (miss, dodge)
--   * does it crit?
--   * how much?       (somewhere in the weapon's or spell's damage range)
-- WHAT you do and how often is the same plan as the math (your mix on the
-- DPS view), so on average the sim and the math agree; the sim adds the
-- luck. The answer: your average, your worst fight and your best fight.
--
-- "Same dice" for Now and Try: fight 7 of "Now" and fight 7 of "Try" use
-- the same random numbers, so the difference between them is your change,
-- not luck.
--
-- Short buffs (Angel: "they could fall off in between two tests"): a buff
-- with less time left than the fight is only counted until it runs out.
--
-- C# picture: Dice(res) turns each part of your mix into a small class
-- { Every, Chance, Land, Crit, CritX, Base, Spread }, and Fight() is a loop
-- over the seconds of one fight with a seeded System.Random.
--
-- Nothing here runs when you log in or open the window: only when you
-- click "Run 100 fights", a few fights each frame so the game never stalls.

local _, ns = ...
local FS = {}
ns.FightSim = FS

FS.FIGHTS = 100       -- fights per run
FS.PER_FRAME = 4      -- fights (Now + Try) worked out each frame

---------------------------------------------------------------------------
-- Dice that give the same numbers every time for the same seed
---------------------------------------------------------------------------
-- The "minimal standard" generator: seed × 16807, keep what's left after
-- dividing by 2^31 - 1. Lua numbers are doubles, which hold that exactly.
-- (math.random can't be given its own seed per fight in the game.)
function FS.Dice(seed)
    local s = math.floor(math.abs(seed or 1)) % 2147483646 + 1
    return function()
        s = (s * 16807) % 2147483647
        return s / 2147483647
    end
end

-- A number from a part's key ("melee", "SS", "LB"), so each part of your
-- mix has its own dice.
local function hash(key)
    local h = 0
    for i = 1, #key do h = (h * 31 + key:byte(i)) % 1000003 end
    return h
end

---------------------------------------------------------------------------
-- Your mix -> dice for each part
---------------------------------------------------------------------------
-- res = Rotation.Total(q). Each part has its DPS (what the math says) and
-- how often it happens. Here we add how it lands and crits, and then work
-- out the damage of one normal hit so that the AVERAGE of all the dice is
-- exactly the math's DPS.
function FS.PartsToDice(res, q)
    local H, IR = ns.HitCrit, ns.ImbueMath and ns.ImbueMath.RULES or {}
    local SR = ns.SpellMath and ns.SpellMath.RULES or {}
    local meleeX = 1 + (IR.meleeCritBonus or 1)
    local spellX = 1 + (SR.spellCritBonus or 0.5)
    local out = {}
    for _, p in ipairs(res.parts or {}) do
        local every = p.simEvery or p.every
        if p.dps and p.dps > 0 and every and every > 0 then
            local roll = p.roll or {}
            local d = { key = p.key, name = p.name, kind = p.kind, every = every, chance = p.proc or 1 }
            local critKind = roll.critKind or (p.kind == "melee" and "melee" or "spell")
            if p.kind == "melee" then
                d.land = roll.land or (H.LandChance and H.LandChance(q)) or 1
            elseif p.kind == "heal" then
                d.land = 1
            else
                d.land = roll.land or (H.SpellHitChance and H.SpellHitChance(q)) or 1
            end
            if critKind == "melee" then
                d.crit, d.critX = math.min(1, (q.meleeCrit or 0) / 100), roll.critX or meleeX
            else
                d.crit, d.critX = math.min(1, (q.spellCrit or 0) / 100), roll.critX or spellX
            end
            d.spread = math.max(0, math.min(0.9, roll.spread or 0.1))
            local perEvent = d.chance * d.land * (1 + d.crit * (d.critX - 1))
            -- What one normal hit does, so the dice average out to the math.
            d.base = perEvent > 0 and p.dps * every / perEvent or 0
            d.mean = p.dps
            out[p.key] = d
            out[#out + 1] = p.key
        end
    end
    return out
end

---------------------------------------------------------------------------
-- One fight
---------------------------------------------------------------------------
-- segs = the dice for each stretch of the fight, from the start:
--   { { till = 40, dice = <with Battle Shout> }, { till = 1e9, dice = <without> } }
-- (one stretch if no buff runs out). seed = this fight's number.
-- Every event uses 4 numbers from its part's dice, ALWAYS, so Now and Try
-- stay in step even when one of them has a part the other doesn't.
-- Returns damage per second, and total damage.
function FS.Fight(segs, fight, seed)
    local keys, seen = {}, {}
    for _, sg in ipairs(segs) do
        for _, k in ipairs(sg.dice) do
            if not seen[k] then seen[k] = true; keys[#keys + 1] = k end
        end
    end
    local total = 0
    for _, key in ipairs(keys) do
        local r = FS.Dice(seed * 7919 + hash(key))
        -- First time it happens: somewhere in its first gap (the math's
        -- average counts part of a cast at the end of a fight, too).
        local first
        for _, sg in ipairs(segs) do first = first or sg.dice[key] end
        local t = r() * first.every
        local si = 1
        while t < fight do
            while segs[si + 1] and t >= segs[si].till do si = si + 1 end
            local d = segs[si].dice[key]
            local u1, u2, u3, u4 = r(), r(), r(), r()
            if d then
                if u1 < d.chance and u2 < d.land then
                    local dmg = d.base * (1 + d.spread * (2 * u3 - 1))
                    if u4 < d.crit then dmg = dmg * d.critX end
                    total = total + dmg
                end
                t = t + d.every
            else
                t = t + first.every   -- gone in this stretch (its buff ran out)
            end
        end
    end
    return total / fight, total
end

---------------------------------------------------------------------------
-- A run: 100 fights of Now and Try, a few each frame
---------------------------------------------------------------------------
-- job = { now = segs, try = segs, fight = seconds, fights = 100, seed }
-- After FS.Step: job.done, job.now / job.try = { sum, min, max, list }.
function FS.NewJob(nowSegs, trySegs, fight, opts)
    opts = opts or {}
    return {
        nowSegs = nowSegs, trySegs = trySegs, fight = fight,
        fights = opts.fights or FS.FIGHTS, seed = opts.seed or 1,
        i = 0, done = false,
        now = { sum = 0, list = {} }, try = { sum = 0, list = {} },
    }
end

local function add(st, v)
    st.sum = st.sum + v
    st.list[#st.list + 1] = v
    st.min = st.min and math.min(st.min, v) or v
    st.max = st.max and math.max(st.max, v) or v
end

-- Works out n more fights. Returns true when the run is finished.
function FS.Step(job, n)
    for _ = 1, n or FS.PER_FRAME do
        if job.i >= job.fights then break end
        job.i = job.i + 1
        local seed = job.seed + job.i
        add(job.now, (FS.Fight(job.nowSegs, job.fight, seed)))
        add(job.try, (FS.Fight(job.trySegs, job.fight, seed)))
    end
    if job.i >= job.fights then
        job.done = true
        for _, st in ipairs({ job.now, job.try }) do
            st.avg = st.sum / math.max(1, #st.list)
            -- The middle 80% of fights: 10th and 90th of 100, sorted.
            local s = {}
            for i, v in ipairs(st.list) do s[i] = v end
            table.sort(s)
            st.low = s[math.max(1, math.floor(#s * 0.1 + 0.5))]
            st.high = s[math.max(1, math.floor(#s * 0.9 + 0.5))]
        end
        -- How often Try beat Now in the same fight (same dice).
        local wins = 0
        for i, v in ipairs(job.try.list) do if v > job.now.list[i] then wins = wins + 1 end end
        job.tryWins = wins
    end
    return job.done
end

-- Runs a job a few fights each frame. onStep(job) after every frame,
-- onDone(job) at the end. Returns the frame (tests drive it by hand).
function FS.Start(job, onStep, onDone)
    FS.frame = FS.frame or CreateFrame("Frame")
    local fr = FS.frame
    FS.job = job
    fr:SetScript("OnUpdate", function(self)
        if FS.job ~= job then self:SetScript("OnUpdate", nil) return end
        local ok, done = pcall(FS.Step, job, FS.PER_FRAME)
        if not ok then
            job.error = tostring(done)
            job.done = true
            done = true
        end
        if onStep then onStep(job) end
        if done then
            self:SetScript("OnUpdate", nil)
            FS.job = nil
            if onDone then onDone(job) end
        end
    end)
    return fr
end

function FS.Running() return FS.job ~= nil end

function FS.Stop()
    FS.job = nil
    if FS.frame then FS.frame:SetScript("OnUpdate", nil) end
end
