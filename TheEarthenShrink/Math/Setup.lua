-- The Earthen Shrink: best weapon buff + totem setup
--
-- Which weapon buff and which Air/Fire totems give YOU the most damage?
--
-- The rules (✅ Angel, in game; settled now the game has released):
--   * Windfury Totem stacks with Windfury Weapon, Flametongue Totem stacks
--     with Flametongue Weapon (the totem adds on top of the buff).
--   * A player only gets ONE of Windfury Totem / Flametongue Totem, even if
--     both are on the ground. The one placed last (by anyone) replaces the
--     other. So there are three choices:
--       - Windfury Totem (Air): your Fire spot is free for Searing Totem
--         (one enemy) or Magma Totem (many enemies).
--       - Flametongue Totem: uses the Fire spot, so no Searing or Magma.
--       - Neither: just Searing or Magma in the Fire spot.
--
-- Only your own damage counts. (For a party, Windfury Totem is always the
-- better one: no other class has much spell power AND auto attacks.)
--
-- How we test it: for every weapon buff and every choice we run the Sim
-- Lab's full damage mix (Math/Rotation.lua: swings, buff, Stormstrike,
-- shocks, Lightning Shield, fire totem) and compare the totals.
-- The number of enemies is the one you set on the Spells tab (/es aoe 3).
--
-- C# comparison: a static class with one method that loops over two lists
-- (buffs × choices) and returns the results in a table.

local _, ns = ...
local SU = {}
ns.Setup = SU

local f = function(...) return ns.fmt(...) end

-- The three choices (= the three number columns on the Weapon Buffs tab).
SU.CHOICES = {
    { key = "none", air = nil,   name = "No Windfury or Flametongue Totem" },
    { key = "WFT",  air = "WFT", name = "Windfury Totem" },
    { key = "FTT",  fire = "FTT", name = "Flametongue Totem" },
}

-- Enemies in the fight: one setting for the whole addon (Spells tab).
function SU.Targets() return ns.SpellMath.Enemies() end

local function learned(key, q)
    return ns.SpellData.Best(key, q.level or 1, q) ~= nil
end

-- One run of the whole damage mix. Returns the result, or nil.
local function run(q, key, choice, fire, targets)
    local IM, R = ns.ImbueMath, ns.Rotation
    IM.override = { wfTotem = choice.air == "WFT", ftTotem = choice.fire == "FTT" }
    local ok, res = pcall(R.Total, q, { style = R.STYLE_BY_ID.enh, imbueKey = key, fireTotem = fire, targets = targets })
    IM.override = nil
    if not ok then return nil end
    for _, part in ipairs(res.parts) do if part.imbueKey == key then return res end end
    return nil
end

-- Runs every weapon buff × choice. q = a profile (your real one).
-- Returns:
--   rows = list (in weapon buff order) of
--          { buff = "WF", buffName, rank, cells = { none = cell, WFT = cell, FTT = cell } }
--          cell = { total = DPS, res = R.Total result, fire = "ST"/"MT"/nil }
--   best = { row, choice, cell } (the highest total)
--   why  = { WFT = "not learned" ... } for choices that couldn't be tested
function SU.Compare(q)
    local IM = ns.ImbueMath
    local targets = SU.Targets()
    local rows, why = {}, {}
    if not (q.weapon and q.weapon.min and q.weapon.speed) then return rows, nil, { all = "no weapon found" } end

    -- Fire totems to try in a free Fire spot. Magma only with 2+ enemies.
    local fires = {}
    if learned("ST", q) then fires[#fires + 1] = "ST" end
    if targets >= 2 and learned("MT", q) then fires[#fires + 1] = "MT" end
    if #fires == 0 then fires[1] = "none" end

    if not learned("WFT", q) then why.WFT = "Windfury Totem not learned" end
    if not learned("FTT", q) then why.FTT = "Flametongue Totem not learned" end

    local best
    for _, key in ipairs(IM.ORDER) do
        local rank = ns.SpellData.Best(key, q.level or 1, q)
        if rank then
            local row = { buff = key, buffName = IM.SHORT[key], rank = rank, cells = {} }
            for _, choice in ipairs(SU.CHOICES) do
                if not why[choice.key] then
                    local cell
                    for _, fire in ipairs(choice.fire and { choice.fire } or fires) do
                        local res = run(q, key, choice, fire, targets)
                        if res and (not cell or res.total > cell.total) then
                            cell = { total = res.total, res = res, fire = (fire == "ST" or fire == "MT") and fire or nil }
                        end
                    end
                    row.cells[choice.key] = cell
                    if cell and (not best or cell.total > best.cell.total) then best = { row = row, choice = choice, cell = cell } end
                end
            end
            rows[#rows + 1] = row
        end
    end
    IM.override = nil
    -- Put the normal numbers back (Compare remembers its last run).
    pcall(IM.Compare, q)
    return rows, best, why
end

local FIRE_NAME = { ST = "Searing Totem", MT = "Magma Totem" }

-- "Windfury Weapon + Windfury Totem + Searing Totem"
function SU.Label(row, choice, cell)
    local t = row.buffName .. " Weapon"
    if choice.key ~= "none" then t = t .. " + " .. choice.name end
    if cell and cell.fire then t = t .. " + " .. FIRE_NAME[cell.fire] end
    return t
end

-- Short text for the chip at the top: "Windfury + WF Totem"
function SU.Short(best)
    if not best then return nil end
    local t = { none = "", WFT = " + WF Totem", FTT = " + FT Totem" }
    return best.row.buffName .. t[best.choice.key]
end

---------------------------------------------------------------------------
-- Rows for the Weapon Buffs tab (3 number columns: Neither, WF, FT)
---------------------------------------------------------------------------
function SU.Rows(p)
    local W = ns.Widgets
    local rows, best, why = SU.Compare(p)
    local targets = SU.Targets()
    local out = { { header = ("Your whole damage mix (DPS) · %s · change enemies on the Spells tab"):format(
        targets > 1 and (targets .. " enemies") or "1 enemy") } }
    if #rows == 0 or not best then
        out[#out + 1] = { name = "Can't compare yet", sub = (why and (why.all or why.WFT)) or "nothing learned yet", dim = true, cols = { "-", "-", "-" } }
        return out, best
    end
    local top = best.cell.total
    for _, row in ipairs(rows) do
        local cols, colors = {}, {}
        local rowBest
        for i, choice in ipairs(SU.CHOICES) do
            local cell = row.cells[choice.key]
            cols[i] = cell and f(cell.total, 1) or "-"
            local isBest = best.row == row and best.choice == choice
            colors[i] = isBest and W.GREEN or (cell and W.WHITE or W.GREY)
            if cell and (not rowBest or cell.total > rowBest.cell.total) then rowBest = { choice = choice, cell = cell } end
        end
        local isBestRow = best.row == row
        out[#out + 1] = {
            icon = row.rank and row.rank.icon,
            name = row.buffName .. " Weapon" .. (isBestRow and "  |cff1eff00(best)|r" or ""),
            nameColor = isBestRow and W.GREEN or nil,
            badge = isBestRow,
            sub = rowBest and (isBestRow and ("Best: " .. SU.Label(row, rowBest.choice, rowBest.cell))
                or ("Best with it: %s · %s DPS less"):format(rowBest.choice.name, f(top - rowBest.cell.total, 1))) or "can't test",
            cols = cols, colColors = colors,
            meter = rowBest and top > 0 and math.max(0, rowBest.cell.total) / top or nil,
            tooltip = function(tt)
                tt:AddLine(row.buffName .. " Weapon: your whole damage mix", 1, 1, 1)
                tt:AddLine("Same math as the Sim Lab's Total view, with each totem choice.", 1, 0.82, 0, true)
                for _, choice in ipairs(SU.CHOICES) do
                    local cell = row.cells[choice.key]
                    tt:AddLine(" ")
                    if cell then
                        tt:AddDoubleLine(SU.Label(row, choice, cell), f(cell.total, 1) .. " DPS", 1, 1, 1, 0.12, 1, 0)
                        for _, part in ipairs(cell.res.parts) do
                            tt:AddDoubleLine("   " .. part.name, f(part.dps, 1), 0.91, 0.89, 0.78, 1, 1, 1)
                        end
                    else
                        tt:AddDoubleLine(choice.name, why[choice.key] or "-", 1, 1, 1, 0.6, 0.6, 0.6)
                    end
                end
                W.AddNote(tt, "Flametongue Totem takes your Fire spot, so no Searing or Magma Totem with it. Magma Totem is only tried with 2 or more enemies. Totem mana isn't counted. Maelstrom Weapon's free Lightning Bolts are in the Sim Lab melee mix.")
            end,
        }
    end
    for _, k in ipairs({ "WFT", "FTT" }) do
        if why[k] then out[#out + 1] = { name = "|cff9d9d9dNot tested:|r " .. why[k], dim = true, cols = { "", "", "" } } end
    end
    return out, best
end

---------------------------------------------------------------------------
-- /es setup (chat), /es aoe N
---------------------------------------------------------------------------
function SU.Slash(msg)
    local cmd, arg = msg:match("^(%a+)%s*(.-)$")
    local n = tonumber(arg)
    if cmd == "aoe" and n then ns.SpellMath.SetEnemies(n) end
    if cmd == "groupmelee" then ns.say("Party melee isn't counted any more: only your own damage is.") end
    local p = ns.Profile.Player()
    local rows, best = SU.Compare(p)
    if not best then ns.say("best setup: can't compare yet.") return end
    local targets = SU.Targets()
    ns.say(("best setup (%s):"):format(targets > 1 and (targets .. " enemies") or "1 enemy"))
    local all = {}
    for _, row in ipairs(rows) do
        for _, choice in ipairs(SU.CHOICES) do
            local cell = row.cells[choice.key]
            if cell then all[#all + 1] = { label = SU.Label(row, choice, cell), total = cell.total } end
        end
    end
    table.sort(all, function(a, b) return a.total > b.total end)
    for i = 1, math.min(5, #all) do
        ns.say(("  %d. %s: %s DPS"):format(i, all[i].label, f(all[i].total, 1)))
    end
    ns.refresh("settings")
end
