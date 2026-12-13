-- The Earthen Shrink: "never worth casting" ranks
--
-- When you learn a new rank, some of your OLD
-- ranks have no upside left. A rank still has a reason to exist if it has
-- at least ONE of these:
--   * more per cast (damage, healing, or what the buff gives),
--   * better per mana,
--   * a quicker cast (your time: its cast time, or the global cooldown).
-- If another rank you know is at least as good on all three, and really
-- better on at least one, the old rank is "never worth casting".
--
-- (In maths this is called being "dominated": something else beats it or
-- ties it on every count. It's like comparing two phones: if one is cheaper,
-- faster AND has a better camera, there's no reason to buy the other.)
--
-- Only ranks you know right now are compared, so the answer changes as you
-- level: a rank can be good at level 20 and "never" at level 26.
--
-- "About the same" per mana uses the same 3% rule as "best per mana"
-- (SpellMath.RULES.perManaTie, PR #16). So 1.43 vs 1.41 per mana counts as
-- a tie, and the rank that hits harder wins.

local _, ns = ...
local M = {}
ns.RankCheck = M

M.RULES = {
    timeTie = 0.05,   -- seconds: cast times closer than this count as the same
    better = 0.005,   -- 0.5%: smaller differences don't count as "better"
}

local function perManaTie()
    return (ns.SpellMath and ns.SpellMath.RULES.perManaTie) or 0.03
end

-- Is rank o at least as good as rank e on every count, and better on one?
-- a and b are { value, perMana, time } for o and e.
function M.Beats(a, b)
    local R = M.RULES
    if a.value < b.value then return false end
    if a.perMana < b.perMana * (1 - perManaTie()) then return false end
    if a.time > b.time + R.timeTie then return false end
    return a.value > b.value * (1 + R.better)
        or a.perMana > b.perMana * (1 + R.better)
        or a.time < b.time - R.timeTie
end

-- Marks e.never on every entry that some other known rank of the same
-- spell beats. Entries are tables with { spell, rank, locked }.
--   get(e) returns value, perMana, time (or nil if we can't work it out).
--   fisher(e, by) (optional) returns true if this rank still has one use:
--     fishing for Clearcasting (see M.HasElementalFocus).
-- e.never = { by = the better entry, me = {...}, them = {...}, fisher = bool }
function M.Mark(entries, get, fisher)
    local nums, byKey = {}, {}
    for _, e in ipairs(entries) do
        e.never = nil
        if not e.locked then
            local v, pm, t = get(e)
            if v and pm and t and v > 0 then
                nums[e] = { value = v, perMana = pm, time = t }
                local k = e.spell.key
                byKey[k] = byKey[k] or {}
                table.insert(byKey[k], e)
            end
        end
    end
    for _, list in pairs(byKey) do
        for _, e in ipairs(list) do
            local by
            for _, o in ipairs(list) do
                if o ~= e and M.Beats(nums[o], nums[e]) then
                    -- If several ranks beat it, point at the one that does the most.
                    if not by or nums[o].value > nums[by].value then by = o end
                end
            end
            if by then
                e.never = { by = by, me = nums[e], them = nums[by] }
                e.never.fisher = fisher and fisher(e, by) or false
            end
        end
    end
end

-- How many ranks in a list are "never worth casting".
function M.Count(entries)
    local n = 0
    for _, e in ipairs(entries) do if e.never then n = n + 1 end end
    return n
end

---------------------------------------------------------------------------
-- Elemental Focus (Clearcasting)
---------------------------------------------------------------------------
-- Elemental Focus (Elemental talent): a damage spell has a 10%
-- chance to make your NEXT damage spell free. The chance is per cast, not
-- per mana, so a cheap rank is a cheap "lottery ticket": cast it, and if
-- Clearcasting comes up, spend it on a big spell like Chain Lightning.
-- That's a real use, so with this talent a cheaper rank is not flagged as
-- "never" (it gets its own label instead).

function M.ElementalFocusPoints(p)
    local pts = (p and p.talentPoints) or (ns.TalentMods and ns.TalentMods.RealPoints()) or {}
    return pts["Elemental Focus"] or 0
end

function M.HasElementalFocus(p) return M.ElementalFocusPoints(p) > 0 end

-- The fisher test for the Spells tab: you have the talent, it's a damage
-- spell, and it costs less mana than the rank that beats it.
function M.SpellFisher(p)
    if not M.HasElementalFocus(p) then return nil end
    return function(e, by)
        return e.spell.kind == "spell" and (e.rank.mana or 0) < (by.rank.mana or 0)
    end
end

---------------------------------------------------------------------------
-- Text for rows and tooltips
---------------------------------------------------------------------------

local RED, GOLD = "|cffff5a3c", "|cffffd100"

-- Short label for the row (after "Rank 3 · 2.5 sec cast").
function M.Label(e)
    if not e.never then return nil end
    if e.never.fisher then return GOLD .. "only to fish for Clearcasting|r" end
    return RED .. ("Rank %d does as well or better"):format(e.never.by.rank.rank) .. "|r"
end

-- Tooltip lines that explain why.
-- words = { value = "Damage per cast", perMana = "Damage per mana",
--           valueDecimals = 0, perManaDecimals = 2 }
function M.Lines(e, words)
    local n = e.never
    if not n then return {} end
    local f = ns.fmt
    words = words or {}
    local vd, pd = words.valueDecimals or 0, words.perManaDecimals or 2
    local me, them = n.me, n.them
    local mine, theirs = "Rank " .. e.rank.rank, "Rank " .. n.by.rank.rank
    local L = {}
    if n.fisher then
        L[#L + 1] = GOLD .. "Only worth it to fish for Clearcasting.|r"
    else
        L[#L + 1] = RED .. "Another rank you know does as well or better.|r"
    end
    L[#L + 1] = ("%s is at least as good on every count:"):format(theirs)
    local pmNote = ""
    if them.perMana < me.perMana then
        pmNote = (" (within %s%%, counts as the same)"):format(f(perManaTie() * 100))
    end
    L[#L + 1] = { words.value or "Per cast", ("%s: %s, %s: %s"):format(mine, f(me.value, vd), theirs, f(them.value, vd)) }
    L[#L + 1] = { words.perMana or "Per mana", ("%s vs %s%s"):format(f(me.perMana, pd), f(them.perMana, pd), pmNote) }
    L[#L + 1] = { "Your time", ("%s sec vs %s sec"):format(ns.SpellMath.Secs(me.time), ns.SpellMath.Secs(them.time)) }
    if n.fisher then
        L[#L + 1] = ("You have Elemental Focus: each damage spell has a 10%% chance to make your next one free. %s costs less, so it's a cheaper way to try for that. Only do it when you have time to spare, and spend the free cast on a big spell."):format(mine)
    else
        L[#L + 1] = ("So %s usually gives you more for your button. Most players put %s on their bars."):format(theirs, theirs)
        L[#L + 1] = ("%s can still help when you don't have %s mana left for %s."):format(mine, f(n.by.rank.mana or 0), theirs)
    end
    return L
end

---------------------------------------------------------------------------
-- Weapon buffs and totems (their tabs only show your top rank)
---------------------------------------------------------------------------

-- "for 5 min" / "Lasts 30 sec" in a tooltip, in seconds (nil if not found).
local function duration(desc)
    if not desc then return nil end
    local lower = desc:lower()
    local m = lower:match("(%d+) min")
    if m then return tonumber(m) * 60 end
    local s = lower:match("lasts (%d+) sec") or lower:match("for (%d+) sec")
    return tonumber(s)
end
M.Duration = duration

local DEFAULT_BUFF_SECONDS = 300   -- used only to compare ranks when a tooltip has no time

-- Every rank of one spell you know right now, with talents for profile p.
local function knownRanks(key, p)
    local out = {}
    for _, r in ipairs(ns.SpellData.Ranks(key)) do
        if r.level and r.level <= (p.level or 0) then
            out[#out + 1] = ns.TalentMods and ns.TalentMods.AdjustRank(r, p) or r
        end
    end
    return out
end

-- Weapon buffs: what each rank you know adds, with your gear.
-- Returns a list of groups { spell, entries = { {spell, rank, c, dur} } }.
function M.Imbues(p)
    local IM = ns.ImbueMath
    if not (IM and p.weapon and p.weapon.min and p.weapon.speed) then return {} end
    IM.Compare(p)            -- sets up IM.lastCtx (your swing with no buff)
    local ctx = IM.lastCtx
    if not ctx then return {} end
    local groups = {}
    for _, key in ipairs(IM.ORDER) do
        local spell = ns.RANKS_BY_KEY[key]
        local ranks = knownRanks(key, p)
        if spell and #ranks >= 2 then
            local g = { spell = spell, entries = {} }
            for _, rank in ipairs(ranks) do
                local data = rank.imbue or (ns.IMBUE_FALLBACK and ns.IMBUE_FALLBACK[key] and ns.IMBUE_FALLBACK[key][rank.rank])
                local c = data and rank.mana and rank.mana > 0 and IM.CalcOne(key, data, p, ctx) or nil
                g.entries[#g.entries + 1] = { spell = spell, rank = rank, c = c, dur = duration(rank.desc) }
            end
            M.Mark(g.entries, function(e)
                if not e.c then return nil end
                local secs = e.dur or DEFAULT_BUFF_SECONDS
                -- Per cast = the extra DPS while it's up. Per mana = the
                -- extra damage over the whole buff, for each mana it cost.
                return e.c.dps, e.c.dps * secs / e.rank.mana, ns.SpellMath.RULES.gcd
            end)
            groups[#groups + 1] = g
        end
    end
    return groups
end

-- What one totem rank gives over its full time (damage, healing, mana or
-- buff amount), or nil if we can't read it.
local function totemValue(spell, rank, p)
    local t = rank.totem
    local TR = ns.TotemMath.RULES
    if spell.totem == "dmg" or spell.totem == "aoe" then
        if not (t and t.min and t.duration) then return nil end
        local every = t.interval or (spell.totem == "dmg" and TR.searingInterval or TR.magmaInterval)
        return ns.TotemMath.Pulse(spell, rank, p) * math.floor(t.duration / every), "dmg"
    elseif spell.totem == "heal" then
        if not (t and t.min and t.duration) then return nil end
        return t.min * math.floor(t.duration / (t.interval or 2)), "heal"
    elseif spell.totem == "mana" then
        if not (t and t.mana and t.duration) then return nil end
        local per = t.manaIsPercent and (p.mana or 0) * t.mana / 100 or t.mana
        return per * math.floor(t.duration / (t.interval or 2)), "mana"
    elseif spell.totem == "buff" then
        -- Buff totems: the number that grows with rank (attack power for
        -- Windfury Totem, fire for Flametongue Totem, else the first number
        -- in the tooltip that isn't a % or a range or a time).
        local amount
        if rank.imbue then amount = rank.imbue.ap or rank.imbue.max end
        if not amount and rank.desc then
            local d = rank.desc:lower():gsub("lasts %d+ %a+", ""):gsub("%d+ yards", ""):gsub("%d+%%", "")
            amount = tonumber(d:match("(%d+)"))
        end
        if not amount then return nil end
        return amount, "buff"
    end
end

-- Totems: same idea, per totem.
function M.Totems(p)
    if not ns.TotemMath then return {} end
    local groups = {}
    for _, spell in ipairs(ns.RANKS) do
        if spell.kind == "totem" then
            local ranks = knownRanks(spell.key, p)
            if #ranks >= 2 then
                local g = { spell = spell, entries = {} }
                for _, rank in ipairs(ranks) do
                    local v, what = totemValue(spell, rank, p)
                    g.what = g.what or what
                    g.entries[#g.entries + 1] = { spell = spell, rank = rank, value = v,
                        dur = rank.totem and rank.totem.duration or duration(rank.desc) }
                end
                M.Mark(g.entries, function(e)
                    if not (e.value and e.rank.mana and e.rank.mana > 0) then return nil end
                    -- Buff totems: amount × how long it lasts, per mana.
                    local perMana = e.value / e.rank.mana
                    if spell.totem == "buff" then perMana = e.value * (e.dur or DEFAULT_BUFF_SECONDS) / 60 / e.rank.mana end
                    return e.value, perMana, ns.TotemMath.RULES.totemGcd
                end)
                groups[#groups + 1] = g
            end
        end
    end
    return groups
end
