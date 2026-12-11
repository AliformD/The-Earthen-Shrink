-- The Earthen Shrink: "never worth casting" rows for the Weapon Buffs and
-- Totems tabs.
--
-- Those tabs only show your top rank. These rows look back at the older
-- ranks you still know and say which ones have no upside left (see
-- Math/RankCheck.lua for the rule).

local _, ns = ...
local W = ns.Widgets
local f = function(...) return ns.fmt(...) end
local RC = function() return ns.RankCheck end

local WORDS = {
    imbue = { value = "+DPS while it's up", perMana = "Extra damage per mana", valueDecimals = 1, perManaDecimals = 1 },
    dmg   = { value = "Damage (full time)", perMana = "Damage per mana" },
    heal  = { value = "Healing (full time, each person)", perMana = "Healing per mana" },
    mana  = { value = "Mana back (full time)", perMana = "Mana back per mana" },
    buff  = { value = "Buff amount", perMana = "Amount × minutes per mana" },
}

-- "1, 2 and 3"
local function rankList(list)
    local s = {}
    for _, e in ipairs(list) do s[#s + 1] = tostring(e.rank.rank) end
    if #s == 1 then return s[1] end
    return table.concat(s, ", ", 1, #s - 1) .. " and " .. s[#s]
end

-- One row for one spell's group of ranks. ncols = how many columns the tab
-- has; the verdict goes in the last one.
local function groupRow(g, words, ncols, valueOf)
    local never, top = {}, nil
    for _, e in ipairs(g.entries) do
        if e.never then never[#never + 1] = e end
        if not top or e.rank.rank > top.rank.rank then top = e end
    end
    local cols = {}
    for i = 1, ncols - 1 do cols[i] = "" end
    cols[ncols] = ("skip %d"):format(#never)
    local colColors = {}
    colColors[ncols] = { 1, 0.35, 0.24 }
    return {
        icon = top.rank.icon,
        tag = "SKIP",
        name = g.spell.name,
        sub = ("|cffff5a3cRank %s: never worth casting|r · use the higher rank"):format(rankList(never)),
        cols = cols, colColors = colColors,
        tooltip = function(tt)
            tt:AddLine(g.spell.name .. ": ranks you know", 1, 1, 1)
            tt:AddLine("A rank has a reason to cast if it does more per cast, is better per mana, or is quicker. These ranks have none of those left.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            for _, e in ipairs(g.entries) do
                local v = valueOf(e)
                tt:AddDoubleLine(("Rank %d (level %s)"):format(e.rank.rank, e.rank.level or "?"),
                    ("%s · %s mana%s"):format(v and f(v, words.valueDecimals or 0) or "?", f(e.rank.mana or 0),
                        e.never and "  |cffff5a3cnever|r" or ""), 1, 0.82, 0, 1, 1, 1)
            end
            for _, e in ipairs(never) do
                tt:AddLine(" ")
                tt:AddLine("Rank " .. e.rank.rank, 1, 1, 1)
                W.AddMath(tt, RC().Lines(e, words))
            end
            W.AddNote(tt, "Only ranks you know at your level are compared. Numbers come from each rank's tooltip, with your gear and talents.")
        end,
    }
end

-- Rows for a list of groups (from RankCheck.Imbues or RankCheck.Totems).
local function rowsFor(groups, title, ncols, wordsFor, valueOf)
    local rows, any = {}, false
    for _, g in ipairs(groups) do
        if RC().Count(g.entries) > 0 then
            if not any then rows[#rows + 1] = { header = title }; any = true end
            rows[#rows + 1] = groupRow(g, wordsFor(g), ncols, valueOf)
        end
    end
    if not any and #groups > 0 then
        rows[#rows + 1] = { header = "Older ranks: every rank you know still has a use" }
    end
    return rows
end

-- Weapon Buffs tab (2 columns).
function ns.ImbueRankRows(p)
    if not RC() then return {} end
    return rowsFor(RC().Imbues(p), "Older ranks you know that are never worth casting", 2,
        function() return WORDS.imbue end,
        function(e) return e.c and e.c.dps end)
end

-- Totems tab (4 columns).
function ns.TotemRankRows(p)
    if not RC() then return {} end
    return rowsFor(RC().Totems(p), "Older totem ranks that are never worth casting", 4,
        function(g) return WORDS[g.what or "dmg"] or WORDS.dmg end,
        function(e) return e.value end)
end
