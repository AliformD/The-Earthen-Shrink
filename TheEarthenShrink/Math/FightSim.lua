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
-- The real fight (v0.43.0, Melee style)
---------------------------------------------------------------------------
-- Angel (2026-12-08): "the add on is probably pretty good at estimating
-- damage. But it may not be understanding how a fight typically breaks
-- out." So for Melee, the sim now PLAYS the fight in steps of 0.1 sec,
-- the way Angel plays it, instead of spreading the average over it:
--
--   0 sec       Flame Shock from range. The fight's clock starts here
--               (the game's damage meter starts at your first hit too).
--   run in      1 to 3 sec while the mob runs to you (the Run in setting).
--               Ranged spells can still go out; no swings, no Stormstrike.
--   in range    Auto attack from the first moment. Then, whenever the
--               global cooldown is free, the first of:
--                 1. Stormstrike, when it's ready (its cooldown, or sooner
--                    when a dodge or parry resets it: Improved Stormstrike)
--                 2. Lightning Bolt, at 5 Maelstrom stacks (free, instant)
--                 3. a shock, when the shared shock cooldown is ready:
--                    Flame Shock if its burn has run out AND the fight has
--                    a whole burn left (Angel's rule: 12 sec burn in a 20
--                    sec fight = only one Flame Shock; 25 sec = two);
--                    otherwise Earth Shock.
--   Stormstrike's buff (+20% on your next Lightning Bolt or Earth Shock,
--   12 sec) goes to whichever of those comes first. The bolt comes before
--   the shock, so it usually gets it.
--   Flame Shock's burn ticks every 3 sec; ticks after the mob dies are lost.
--   Maelstrom stacks left at the end carry into the next fight (the buff
--   lasts 30 sec and you pull the next mob soon after).
--
-- How big each hit is comes from the math (each part's DPS x how often),
-- so the sim and the math agree on the size of a hit; the sim decides how
-- MANY hits a real fight has time for.
--
-- C# picture: Line() is a for loop over time steps with a few "next ready
-- at" fields (like a tiny game loop), and one System.Random per part.

FS.STEP = 0.1         -- seconds per step
FS.TICK = 3           -- 🔶 Flame Shock burn: one tick every 3 sec (Classic)
FS.BUFF_SECS = 12     -- Stormstrike's buff lasts 12 sec (its Forever tooltip)
local PRESSED = { SS = true, ES = true, FlS = true, MWLB = true }

-- Your mix -> what the real-fight sim needs. nil if it isn't a melee mix
-- (then the plain sim above is used).
function FS.LineKit(res, q)
    local style = res.style and res.style.id
    if style ~= "enh" then return nil end
    local dice = FS.PartsToDice(res, q)
    if not dice.melee then return nil end
    local byKey = {}
    for _, p in ipairs(res.parts or {}) do byKey[p.key] = p end
    local k = { dice = dice, periodic = {}, names = {}, gcd = (ns.SpellMath and ns.SpellMath.RULES.gcd) or 1.5 }
    for _, key in ipairs(dice) do
        local p, d = byKey[key], dice[key]
        k.names[key] = p.name
        if PRESSED[key] then
            -- One cast WITHOUT Stormstrike's buff (the sim adds the buff
            -- itself, on the casts that really get it).
            local plain = p.dps - (p.strikeBuff or 0) * (p.mult or 1)
            local perCast = math.max(0, plain * d.every)
            local critPart = 1 + d.crit * (d.critX - 1)
            if key == "FlS" then
                d.instShare = p.instShare or 1
                d.dotSec = p.dotSec or 12
                local per = d.chance * d.land * (d.instShare * critPart + (1 - d.instShare))
                d.base = per > 0 and perCast / per or 0
            else
                local per = d.chance * d.land * critPart
                d.base = per > 0 and perCast / per or 0
            end
            d.cd = p.cd
            d.resetRate = p.resetRate
            k[key] = d
        else
            k.periodic[#k.periodic + 1] = key
        end
    end
    k.shockCd = (byKey.FlS and byKey.FlS.cd) or (byKey.ES and byKey.ES.cd) or 6
    k.strikePct = res.strikeBuff and res.strikeBuff.pct or 0
    local mw = res.maelstrom
    if k.MWLB and mw and mw.chance then
        -- Maelstrom stacks: each landed Stormstrike rolls once; the rest of
        -- your melee hits (swings, Windfury extra attacks) are rolled on
        -- each swing, so on average it's the math's hits a sec.
        local ssHits = k.SS and (k.SS.land / math.max(0.1, k.SS.every)) or 0
        local perSwing = math.max(0, (mw.hitsPerSec or 0) - ssHits) * dice.melee.every
        k.mw = { chance = mw.chance / 100, stacks = mw.stacks or 5, perSwing = perSwing }
    end
    return k
end

-- One real fight. segs = { { till, kit }, ... } (kit from LineKit),
-- runIn = sec before you're in melee range, carry = Maelstrom stacks you
-- start with. Returns DPS, total, damage per part, stacks left, and how
-- many times each button was pressed.
function FS.Line(segs, fight, seed, runIn, carry)
    runIn = math.min(runIn or 0, fight)
    local rng = {}
    local function dice(key)
        local r = rng[key]
        if not r then r = FS.Dice(seed * 7919 + hash(key)); rng[key] = r end
        return r
    end
    -- Rolls one hit: landed?, damage, crit?. Always 4 numbers (same dice
    -- for Now and Try).
    local function roll(key, d)
        local r = dice(key)
        local u1, u2, u3, u4 = r(), r(), r(), r()
        if not d then return false, 0, false end
        if u1 < d.chance and u2 < d.land then
            return true, d.base * (1 + d.spread * (2 * u3 - 1)), u4 < d.crit
        end
        return false, 0, false
    end
    local parts, total, casts = {}, 0, {}
    local function cast(key) casts[key] = (casts[key] or 0) + 1 end
    local function deal(key, dmg)
        if dmg and dmg > 0 then
            parts[key] = (parts[key] or 0) + dmg
            total = total + dmg
        end
    end

    local si = 1
    local first = segs[1].kit
    local nxt = {}
    for _, key in ipairs(first.periodic) do
        local d = first.dice[key]
        if key == "melee" or key == "imbue" then
            nxt[key] = runIn                       -- first swing as you arrive
        else
            nxt[key] = runIn + dice(key .. "#start")() * d.every
        end
    end
    local stacks = carry or 0
    local gcdFree, shockReady, ssReady, fsEnd, fsCasts = 0, 0, runIn, -1, 0
    local buffUntil = -1
    local dots = {}
    local steps = math.floor(fight / FS.STEP + 0.5)
    local eps = 1e-6

    local function gainStacks(k, rolls)
        if not k.mw then return end
        local r = dice("stack")
        local whole = math.floor(rolls)
        local n = whole + ((r() < rolls - whole) and 1 or 0)
        for _ = 1, n do
            if r() < k.mw.chance then stacks = math.min(k.mw.stacks, stacks + 1) end
        end
    end
    local function buffed(t, dmg)
        if t <= buffUntil + eps then
            buffUntil = -1
            return dmg * (1 + first.strikePct / 100)
        end
        return dmg
    end

    for i = 0, steps - 1 do
        local t = i * FS.STEP
        while segs[si + 1] and t >= segs[si].till do si = si + 1 end
        local k = segs[si].kit

        -- Swings, weapon buff, totem, shield: on their own clocks.
        for _, key in ipairs(first.periodic) do
            while nxt[key] <= t + eps do
                local d = k.dice[key]
                local landed, dmg, crit = roll(key, d)
                if crit then dmg = dmg * d.critX end
                deal(key, dmg)
                if key == "melee" then gainStacks(k, k.mw and k.mw.perSwing or 0) end
                nxt[key] = nxt[key] + ((d and d.every) or first.dice[key].every)
            end
        end
        -- Flame Shock burn ticks.
        for j = #dots, 1, -1 do
            if dots[j].at <= t + eps then deal("FlS", dots[j].dmg); table.remove(dots, j) end
        end

        -- Buttons you press, when the global cooldown is free.
        if t + eps >= gcdFree then
            local inRange = t + eps >= runIn
            if inRange and k.SS and t + eps >= ssReady then
                local d = k.SS
                cast("SS")
                local landed, dmg, crit = roll("SS", d)
                if crit then dmg = dmg * d.critX end
                deal("SS", dmg)
                if landed then
                    buffUntil = t + FS.BUFF_SECS
                    gainStacks(k, 1)
                end
                ssReady = t + (d.cd or 8)
                local rate = d.resetRate or 0
                if rate > 0 then
                    local wait = -math.log(math.max(1e-9, dice("reset")())) / rate
                    if wait < (d.cd or 8) then ssReady = t + math.max(first.gcd, wait) end
                end
                gcdFree = t + first.gcd
            elseif k.MWLB and k.mw and stacks >= k.mw.stacks then
                local d = k.MWLB
                cast("MWLB")
                local _, dmg, crit = roll("MWLB", d)
                if crit then dmg = dmg * d.critX end
                deal("MWLB", buffed(t, dmg))
                stacks = 0
                gcdFree = t + first.gcd
            elseif (k.FlS or k.ES) and t + eps >= shockReady then
                local fsOk = k.FlS and t + eps >= fsEnd
                    and (fsCasts == 0 or fight - t + eps >= k.FlS.dotSec)
                if fsOk then
                    local d = k.FlS
                    cast("FlS")
                    local landed, dmg, crit = roll("FlS", d)
                    if landed then
                        local inst = dmg * d.instShare
                        if crit then inst = inst * d.critX end
                        deal("FlS", inst)
                        local ticks = math.max(1, math.floor(d.dotSec / FS.TICK + 0.5))
                        local per = dmg * (1 - d.instShare) / ticks
                        for j = 1, ticks do dots[#dots + 1] = { at = t + j * d.dotSec / ticks, dmg = per } end
                    end
                    fsEnd = t + d.dotSec
                    fsCasts = fsCasts + 1
                    shockReady = t + first.shockCd
                    gcdFree = t + first.gcd
                elseif k.ES then
                    local d = k.ES
                    cast("ES")
                    local _, dmg, crit = roll("ES", d)
                    if crit then dmg = dmg * d.critX end
                    deal("ES", buffed(t, dmg))
                    shockReady = t + first.shockCd
                    gcdFree = t + first.gcd
                end
            end
        end
    end
    return total / fight, total, parts, stacks, casts
end

-- Average real fights, all at once (the fight log uses it after each fight
-- to say what the addon expected for that fight's length).
-- Returns { dps, total, parts = { key = damage }, names }.
function FS.Predict(res, q, fight, runIn, n)
    local kit = FS.LineKit(res, q)
    if not kit then return nil end
    n = n or 50
    local segs = { { till = 1e9, kit = kit } }
    local sum, parts, carry = 0, {}, 0
    for i = 1, n do
        local _, tot, pt
        _, tot, pt, carry = FS.Line(segs, fight, 1 + i, runIn, carry)
        sum = sum + tot
        for key, v in pairs(pt) do parts[key] = (parts[key] or 0) + v end
    end
    for key, v in pairs(parts) do parts[key] = v / n end
    return { total = sum / n, dps = sum / n / fight, parts = parts, names = kit.names }
end

---------------------------------------------------------------------------
-- A run: 100 fights of Now and Try, a few each frame
---------------------------------------------------------------------------
-- job = { now = segs, try = segs, fight = seconds, fights = 100, seed }
-- After FS.Step: job.done, job.now / job.try = { sum, min, max, list }.
-- opts.runIn = seconds of run in (real-fight sim only). Segs made with
-- kits (LineKit) play real fights; segs made with dice use the plain sim.
function FS.NewJob(nowSegs, trySegs, fight, opts)
    opts = opts or {}
    return {
        nowSegs = nowSegs, trySegs = trySegs, fight = fight,
        fights = opts.fights or FS.FIGHTS, seed = opts.seed or 1,
        runIn = opts.runIn or 0, line = nowSegs[1] and nowSegs[1].kit ~= nil,
        i = 0, done = false,
        now = { sum = 0, list = {}, parts = {}, carry = 0 }, try = { sum = 0, list = {}, parts = {}, carry = 0 },
    }
end

local function add(st, v, parts)
    st.sum = st.sum + v
    st.list[#st.list + 1] = v
    st.min = st.min and math.min(st.min, v) or v
    st.max = st.max and math.max(st.max, v) or v
    for key, dmg in pairs(parts or {}) do st.parts[key] = (st.parts[key] or 0) + dmg end
end

local function oneFight(job, segs, st, seed)
    if job.line then
        local dps, _, parts, carry = FS.Line(segs, job.fight, seed, job.runIn, st.carry)
        st.carry = carry
        return dps, parts
    end
    return (FS.Fight(segs, job.fight, seed))
end

-- Works out n more fights. Returns true when the run is finished.
function FS.Step(job, n)
    for _ = 1, n or FS.PER_FRAME do
        if job.i >= job.fights then break end
        job.i = job.i + 1
        local seed = job.seed + job.i
        add(job.now, oneFight(job, job.nowSegs, job.now, seed))
        add(job.try, oneFight(job, job.trySegs, job.try, seed))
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
            -- Damage per part in an average fight (like the meter's rows).
            for key, v in pairs(st.parts) do st.parts[key] = v / math.max(1, #st.list) end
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
