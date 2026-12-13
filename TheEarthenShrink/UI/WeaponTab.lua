-- The Earthen Shrink: Weapon Buffs tab
--
-- Which weapon buff + totem adds the most to YOUR hits (Math/Setup.lua):
-- steady DPS (the average of many swings) and burst (one lucky swing).
-- Other spells aren't counted: they do the same damage with any buff.
-- Rules that are settled (game released) are not settings any more.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.weapon = T

local ICON = { RB = 136086, FT = 135814, FB = "Interface\\Icons\\Spell_Frost_FrostBrand", WF = 136018 }   -- fallback icons if the game has none
local f = function(...) return ns.fmt(...) end

-- Rows for the buff comparison. Shared with the Inspect tab.
function ns.ImbueRows(p, list)
    local swings = ns.db().swings or 75
    local rows = { { header = ("Weapon buffs: %d simulated swings, highest rank for level %s"):format(swings, p.level or "?") } }
    local top = list[1] and list[1].calc and list[1].calc.dps or 0
    for i, e in ipairs(list) do
        local c, r = e.calc, e.rank
        local best = i == 1 and c ~= nil
        local sub
        if r then
            sub = ("Rank %d · level %s%s"):format(r.rank, r.level or "?",
                r.levelSource == "guess" and " (usual level)" or "")
            if c then
                sub = sub .. (" · +%s dmg in %d swings"):format(f(c.total), swings)
                if c.fromFallback then sub = sub .. " · |cffff8000built-in numbers|r" end
            end
        else
            sub = "Not available yet at this level"
        end
        if r and not c then sub = sub .. " · |cffff8000" .. (e.reason or "") .. "|r" end
        rows[#rows + 1] = {
            icon = (r and r.icon) or ICON[e.key],
            name = e.name .. (best and "  |cff1eff00(best)|r" or ""),
            sub = sub,
            cols = { c and ("+" .. f(c.perSwing, 1)) or "-", c and ("+" .. f(c.dps, 1)) or "-" },
            colColors = { nil, best and W.GREEN or W.WHITE },
            meter = c and top > 0 and math.max(0, c.dps) / top or nil,
            dim = not c,
            tooltip = function(tt)
                tt:AddLine(e.name .. (r and ("  (Rank " .. r.rank .. ")") or ""), 1, 1, 1)
                if r and r.desc then tt:AddLine(r.desc, 1, 0.82, 0, true) end
                tt:AddLine(" ")
                if c then
                    W.AddMath(tt, c.lines)
                    tt:AddLine(" ")
                    tt:AddDoubleLine("DPS added", "+" .. f(c.dps, 1), 1, 0.82, 0, 0.12, 1, 0)
                    if c.fromFallback then
                        W.AddNote(tt, "The game didn't give us this tooltip's text, so these numbers are the built-in ones (" ..
                            (ns.IMBUE_FALLBACK[e.key][r.rank].source or "?") .. ").")
                    end
                else
                    tt:AddLine("Can't calculate: " .. (e.reason or "?"), 1, 0.3, 0.2, true)
                    if r and e.reason and e.reason:find("tooltip") then
                        W.AddNote(tt, "The addon reads numbers out of the spell's tooltip text. The game sends it a few seconds after you log in; if this stays, please report it on the addon's page.")
                    end
                end
                W.AddNote(tt, "Each buff runs on the same simulated swings with your weapon, attack power and crit. 14 attack power = 1 weapon DPS; miss, dodge and crit use the standard rules.")
            end,
        }
    end
    return rows
end

-- The Weapon Buffs tab: one row per weapon
-- buff, best first, and two columns: the DPS it adds with Windfury Totem
-- and with Flametongue Totem. Strength of Earth Totem is counted as down.
-- Everything else (no totem, burst, Flurry, the rules, talents) is in the
-- row's tooltip. Math/Setup.lua does the math.
--   * one row: does a free earth slot (no Strength of Earth) change the best?
--   * one row: how much attack power or spell power changes the best buff.
local CHOICE_KEYS = { "none", "WFT", "FTT" }
local COL_KEYS = { "WFT", "FTT" }   -- the two number columns

local function choiceName(k)
    for _, c in ipairs(ns.Setup.CHOICES) do if c.key == k then return c.name end end
end

local SHORT_TOTEM = { none = "no totem", WFT = "WF Totem", FTT = "FT Totem" }

-- The best cell of a row: { k, c } or nil.
local function rowBest(row)
    local b
    for _, k in ipairs(CHOICE_KEYS) do
        local c = row.cells[k]
        if c and (not b or c.dps > b.c.dps) then b = { k = k, c = c } end
    end
    return b
end

-- Tooltip for one weapon buff row: all the math for each setup.
local function buffTip(tt, row, set, p)
    local SU = ns.Setup
    local why, info = set.why, set.info
    tt:AddLine(SU.Label(row, { key = "none" }) .. (row.rank and ("  (Rank " .. row.rank.rank .. ")") or ""), 1, 1, 1)
    if row.rank and row.rank.desc then tt:AddLine(row.rank.desc, 1, 0.82, 0, true) end
    local alone = row.cells.none
    if alone and alone.calc then
        tt:AddLine(" ")
        W.AddMath(tt, alone.calc.lines)
    end
    -- Steady DPS for each totem choice.
    for _, k in ipairs(CHOICE_KEYS) do
        local c = row.cells[k]
        tt:AddLine(" ")
        if c then
            local label = SU.Label(row, { key = k }, c) .. (k == "none" and " alone (no totem)" or "")
            tt:AddDoubleLine(label, "+" .. f(c.dps, 1) .. " DPS", 1, 1, 1, 0.12, 1, 0)
            tt:AddDoubleLine("   Your swings", "+" .. f(c.swing, 1), 0.91, 0.89, 0.78, 1, 1, 1)
            if info.strike then tt:AddDoubleLine("   Stormstrike's weapon hit", "+" .. f(c.strike, 1), 0.91, 0.89, 0.78, 1, 1, 1) end
            if c.maelstrom > 0 then
                tt:AddDoubleLine(("   More Maelstrom bolts (+%s a minute)"):format(f(c.boltsPerMin, 1)), "+" .. f(c.maelstrom, 1), 0.91, 0.89, 0.78, 1, 1, 1)
            end
            local b0 = info.base
            if b0 and c.flurry and c.flurry > 1 then
                tt:AddDoubleLine("   Flurry: you swing faster by", ("%s%% (no buff: %s%%)"):format(f((c.flurry - 1) * 100, 1), f((b0.flurry - 1) * 100, 1)), 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
            end
            if b0 and info.dev then
                tt:AddDoubleLine("   Elemental Devastation: melee crit", ("+%s%% (no buff: +%s%%)"):format(f(c.devCrit, 1), f(b0.devCrit, 1)), 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
            end
        else
            tt:AddDoubleLine("With " .. choiceName(k), why[k] or "-", 1, 1, 1, 0.6, 0.6, 0.6)
        end
    end
    -- The totem on its own: where every number starts from.
    local none = set.rows[1]
    if none and none.buff == "none" then
        local parts = {}
        for _, k in ipairs(COL_KEYS) do
            local c = none.cells[k]
            if c then parts[#parts + 1] = SHORT_TOTEM[k] .. " +" .. f(c.dps, 1) end
        end
        if #parts > 0 then
            tt:AddLine(" ")
            tt:AddLine("The totem on its own, no weapon buff: " .. table.concat(parts, ", ") .. " DPS. Already in the numbers above.", 0.6, 0.6, 0.6, true)
        end
    end
    -- One lucky swing (the old Burst tables).
    local any = false
    for _, k in ipairs(CHOICE_KEYS) do
        local c = row.cells[k]
        local b = c and c.burst
        if b then
            if not any then
                tt:AddLine(" ")
                tt:AddLine("One lucky swing (not an average: most swings are much smaller)", 1, 1, 1)
                any = true
            end
            tt:AddDoubleLine(("   Good swing, %s (%s)"):format(SHORT_TOTEM[k], SU.OneIn(b.goodChance)), f(b.good), 0.91, 0.89, 0.78, 0.12, 1, 0)
            tt:AddDoubleLine(("   Best swing, %s (%s)"):format(SHORT_TOTEM[k], SU.OneIn(b.bestChance)), f(b.best), 0.91, 0.89, 0.78, 1, 0.5, 0)
        end
    end
    if any then
        W.AddNote(tt, "Good swing: it lands and crits, and every proc goes off (Windfury Weapon, Windfury Totem, Frostbrand). Best swing: every hit crits too.")
    end
    local mw = info.maelstrom
    if mw then
        tt:AddLine(" ")
        tt:AddLine("Maelstrom Weapon", 1, 1, 1)
        tt:AddLine(("Windfury's extra attacks are melee hits too, so each one that lands has a %s%% chance to give a stack. %d stacks = a free, instant Lightning Bolt (%s damage on average). We count it as cast right away at %d stacks, none wasted."):format(
            f(mw.chance), mw.stacks, f(mw.per), mw.stacks), 1, 0.82, 0, true)
        if mw.bonus and mw.bonus > 0 then
            tt:AddLine(("That damage includes +%s%% from the %d stacks (Dec 2026 hotfix: +%s%% Lightning Bolt damage a stack)."):format(
                f(mw.bonus), mw.stacks, f(mw.dmgPerStack)), 0.6, 0.6, 0.6, true)
        end
    end
    W.AddNote(tt, "Only what the weapon buff and totem change is counted: your swings" ..
        (info.strike and " and Stormstrike's weapon hit" or "") .. (mw and ", and the extra Maelstrom bolts from Windfury's extra attacks" or "") ..
        ". Shocks, Lightning Shield, Searing Totem and your normal Lightning Bolts do the same damage with any buff, so they're left out.")
    W.AddNote(tt, "Totem rules (confirmed in game): Windfury Totem stacks with Windfury Weapon, Flametongue Totem with Flametongue Weapon. You only get ONE of Windfury or Flametongue Totem: the one placed last wins.")
    if info.base and (info.base.flurry > 1 or info.dev) then
        W.AddNote(tt, "\"Your swings\" also counts swinging faster (Flurry: Windfury's extra attacks can crit and start it)" ..
            (info.dev and (" and more crits (Elemental Devastation: Earth Shock on %s%% of its cooldowns, plus the Maelstrom bolts)"):format(f(ns.Setup.ES_SHARE * 100)) or "") .. ".")
    end
    local TM = ns.TalentMods
    if TM and p then
        local ok, text = pcall(TM.Summary, p)
        if ok and text then W.AddNote(tt, "Talents used: " .. text .. ". The full list is on Stat Lab, Talents.") end
    end
    if alone and alone.calc and alone.calc.fromFallback and row.rank then
        W.AddNote(tt, "The game didn't give us this tooltip's text, so these numbers are the built-in ones.")
    end
end

-- The weapon buff rows, best first. Returns rows, top = { row, k, v }.
local function buffRows(set, p)
    local rows = {}
    for i = 2, #set.rows do rows[#rows + 1] = set.rows[i] end
    -- Sort: best DPS first, rows that can't be worked out last (keep their order).
    for i, row in ipairs(rows) do row._order = i; row._best = rowBest(row) end
    table.sort(rows, function(a, b)
        local va, vb = a._best and a._best.c.dps, b._best and b._best.c.dps
        if va and vb then
            if va ~= vb then return va > vb end
            return a._order < b._order
        end
        if va or vb then return va ~= nil end
        return a._order < b._order
    end)
    local top = rows[1] and rows[1]._best and { row = rows[1], k = rows[1]._best.k, v = rows[1]._best.c.dps } or nil
    local out = {}
    for _, row in ipairs(rows) do
        local rb = row._best
        local isBest = top and top.row == row
        local cols, colors = {}, {}
        for j, k in ipairs(COL_KEYS) do
            local c = row.cells[k]
            cols[j] = c and ("+" .. f(c.dps, 1)) or "-"
            colors[j] = (isBest and top.k == k) and W.GREEN or (c and W.WHITE or W.GREY)
        end
        local sub
        if not row.rank then
            sub = "Not available yet at this level"
        elseif not rb then
            sub = "|cffff8000" .. (row.reason or "can't test") .. "|r"
        else
            sub = ("Rank %d · best with %s"):format(row.rank.rank, SHORT_TOTEM[rb.k])
            if top and not isBest then sub = sub .. (" · %s DPS behind"):format(f(top.v - rb.c.dps, 1)) end
            if row.cells.none and row.cells.none.calc and row.cells.none.calc.fromFallback then sub = sub .. " · |cffff8000built-in numbers|r" end
        end
        out[#out + 1] = {
            icon = (row.rank and row.rank.icon) or ICON[row.buff],
            name = row.buffName .. " Weapon" .. (isBest and "  |cff1eff00(best)|r" or ""),
            nameColor = isBest and W.GREEN or nil,
            badge = isBest,
            dim = not rb,
            sub = sub, cols = cols, colColors = colors,
            meter = rb and top and top.v > 0 and math.max(0, rb.c.dps) / top.v or nil,
            tooltip = function(tt) buffTip(tt, row, set, p) end,
        }
    end
    return out, top
end

-- One row: does a free earth slot (no Strength of Earth) change the best?
local function earthRow(both)
    local SU = ns.Setup
    local e = both.earth
    local icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem"
    if not e then
        return { icon = icon, name = "Strength of Earth not counted", dim = true,
            sub = "|cffff8000" .. (both.earthWhy or "?") .. "|r", cols = { "", "" } }
    end
    local w0, w1 = both.without, both.with
    if not (w1 and w1.best and w0 and w0.best) then return nil end
    local b0, b1 = w0.best, w1.best
    local sameBuff = b0.row.buff == b1.row.buff
    local same = sameBuff and b0.choice.key == b1.choice.key   -- same buff AND totem
    -- the row just says it plainly; the why and the
    -- numbers are in the tooltip.
    local name, sub, color
    if sameBuff then
        name = "Earth Totem buff does not adjust best weapon buff"
        color = W.GREEN
    else
        name = ("|cffff8000Earth Totem buff adjusts best weapon buff: %s without it|r"):format(b0.row.buffName)
    end
    return {
        icon = icon, name = name, nameColor = color, sub = sub, cols = { "", "" },
        tooltip = function(tt)
            tt:AddLine("Strength of Earth Totem", 1, 1, 1)
            if sameBuff then
                tt:AddLine(("Its attack power isn't enough to change which buff wins: %s is best with it (+%s DPS) and without it (+%s DPS)."):format(
                    b1.row.buffName, f(b1.cell.dps, 1), f(b0.cell.dps, 1)), 1, 1, 1, true)
            else
                tt:AddLine(("Its attack power changes which buff wins: %s with it (+%s DPS), %s without it (+%s DPS)."):format(
                    b1.row.buffName, f(b1.cell.dps, 1), b0.row.buffName, f(b0.cell.dps, 1)), 1, 0.5, 0, true)
            end
            tt:AddLine(("The numbers above count it as down: +%s Strength, which is +%s attack power for a Shaman."):format(f(e.str), f(e.ap)), 1, 0.82, 0, true)
            tt:AddLine("This row shows the best if you use your earth slot for something else. Rockbiter's bonus stays the same, but Windfury's extra attacks grow with your attack power, so Strength of Earth helps Windfury a bit more.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            tt:AddDoubleLine("Best with it", SU.Short(b1) .. "  +" .. f(b1.cell.dps, 1), 1, 1, 1, 0.12, 1, 0)
            tt:AddDoubleLine("Best without it", SU.Short(b0) .. "  +" .. f(b0.cell.dps, 1), 1, 1, 1, same and 0.12 or 1, same and 1 or 0.5, 0)
            tt:AddLine(" ")
            tt:AddLine("Each buff without it (its best totem):", 1, 1, 1)
            for i = 2, #w0.rows do
                local row = w0.rows[i]
                local rb = rowBest(row)
                if rb then
                    local c1 = SU.Cell(w1, row.buff, rb.k)
                    tt:AddDoubleLine("   " .. row.buffName .. " + " .. SHORT_TOTEM[rb.k],
                        ("+%s%s"):format(f(rb.c.dps, 1), c1 and (" (with it +%s)"):format(f(c1.dps, 1)) or ""), 0.91, 0.89, 0.78, 1, 1, 1)
                end
            end
            tt:AddLine(" ")
            tt:AddLine(e.active and ("It's down right now, so its %s attack power was taken out of your stats for the numbers without it."):format(f(e.ap))
                or "It isn't down right now, so its attack power was added for the main numbers.", 0.6, 0.6, 0.6, true)
            tt:AddLine(e.fromBuff and "Strength read from the buff on you." or ("Strength read from your Strength of Earth Totem tooltip (rank %s)."):format(e.rank and e.rank.rank or "?"), 0.6, 0.6, 0.6, true)
            W.AddNote(tt, "For a Shaman, 1 Strength = 2 attack power.")
        end,
    }
end

-- "+163 attack power: Rockbiter"
local function tipText(t, what)
    return ("%s%s %s: %s"):format(t.delta > 0 and "+" or "", f(t.delta), what, t.best.row.buffName)
end

-- One row: how much attack power or spell power changes the best buff.
local function tippingRow(q)
    local SU = ns.Setup
    local ok, tip = pcall(SU.Tipping, q)
    if not ok or not tip then return nil end
    local parts = {}
    for _, s in ipairs({ { "ap", "attack power" }, { "sp", "spell power" } }) do
        local t = tip[s[1]]
        if t.up then parts[#parts + 1] = tipText(t.up, s[2]) end
        if t.down then parts[#parts + 1] = tipText(t.down, s[2]) end
    end
    local sub = #parts > 0 and table.concat(parts, " · ")
        or ("No change within %s attack power or spell power, more or less"):format(f(tip.max))
    return {
        icon = "Interface\\Icons\\Ability_Warrior_BattleShout",
        name = "Attack power or spell power needed to change the best buff",
        sub = sub, cols = { "", "" },
        tooltip = function(tt)
            local b = tip.best
            tt:AddLine("What would change the best weapon buff?", 1, 1, 1)
            tt:AddLine(("Best now: %s, +%s DPS. The addon ran the same comparison again with more and with less attack power or spell power, to find where a different weapon buff wins."):format(
                SU.Short(b), f(b.cell.dps, 1)), 1, 0.82, 0, true)
            for _, s in ipairs({ { "ap", "Attack power" }, { "sp", "Spell power" } }) do
                local t = tip[s[1]]
                tt:AddLine(" ")
                tt:AddDoubleLine(s[2], "you have " .. f(t.now), 1, 1, 1, 1, 1, 1)
                for _, dir in ipairs({ "up", "down" }) do
                    local x = t[dir]
                    local word = dir == "up" and "   More" or "   Less"
                    if x then
                        tt:AddDoubleLine(("%s: %s%s (at %s)"):format(word, x.delta > 0 and "+" or "", f(x.delta), f(math.max(0, t.now + x.delta))),
                            ("%s +%s DPS"):format(SU.Short(x.best), f(x.best.cell.dps, 1)), 0.91, 0.89, 0.78, 0.12, 1, 0)
                    elseif dir == "up" then
                        tt:AddDoubleLine(word .. (": up to +%s"):format(f(tip.max)), "same best buff", 0.91, 0.89, 0.78, 0.6, 0.6, 0.6)
                    else
                        tt:AddDoubleLine(word .. (": down to %s"):format(f(math.max(0, t.now - tip.max))), "same best buff", 0.91, 0.89, 0.78, 0.6, 0.6, 0.6)
                    end
                end
            end
            W.AddNote(tt, "Everything else stays the same (Strength of Earth down, your crit, hit and weapon). Spell power is added to every school, like spell power gear. The amount is rounded up, so it's enough to make the change.")
            W.AddNote(tt, "More spell power makes Flametongue's fire (and the free Maelstrom bolts) bigger. More attack power makes Windfury's extra attacks bigger.")
        end,
    }
end

-- All of the comparison's rows. Returns rows, best (for the chip).
-- refresh isn't used any more (no switches); kept so old callers still work.
function ns.SetupRows(p, refresh)
    local SU = ns.Setup
    local both = SU.CompareEarth(p)
    local set = both.with or both.without
    local q = both.with and SU.WithEarth(p, true, both.earth) or SU.WithEarth(p, false, both.earth)
    local out = {}
    if #set.rows == 0 or not set.best then
        out[#out + 1] = { header = "Weapon buff + totem" }
        out[#out + 1] = { name = "Can't compare yet", sub = (set.why and (set.why.all or set.why.WFT)) or "nothing learned yet", dim = true, cols = { "-", "-" } }
        return out, set.best
    end
    out[#out + 1] = { header = both.with and "DPS each weapon buff + totem adds (Strength of Earth down)" or "DPS each weapon buff + totem adds" }
    local rows = buffRows(set, p)
    for _, r in ipairs(rows) do out[#out + 1] = r end
    for _, k in ipairs(COL_KEYS) do
        if set.why[k] then out[#out + 1] = { name = "|cff9d9d9dCan't compare:|r " .. set.why[k], dim = true, cols = { "", "" } } end
    end
    out[#out + 1] = { header = "What could change it" }
    local er = earthRow(both)
    if er then out[#out + 1] = er end
    local tr = tippingRow(q)
    if tr then out[#out + 1] = tr end
    -- Put the plain numbers back for anything that reads ImbueMath.lastCtx.
    pcall(ns.ImbueMath.Compare, p)
    return out, set.best
end

-- Rows showing the numbers the math used, so you can check them.
-- Each one has its own icon, says whether it's exact or an estimate, and
-- explains in the tooltip which weapon buff it matters for.
local STAT_INFO = {
    weapon = { icon = "Interface\\Icons\\INV_Axe_04", tip = "Your main-hand weapon. Its speed matters most: slow weapons get more from Windfury and Flametongue per hit." },
    ap     = { icon = "Interface\\Icons\\Ability_Warrior_BattleShout", tip = "Attack power. Every 14 adds 1 DPS. Windfury's extra attacks use it, so more AP makes Windfury better." },
    mcrit  = { icon = "Interface\\Icons\\Ability_CriticalStrike", tip = "Melee crit chance. Makes Rockbiter and Windfury hits crit more often." },
    scrit  = { icon = "Interface\\Icons\\Spell_Nature_StormReach", tip = "Spell crit chance. Flametongue's fire damage uses this one." },
    hit    = { icon = "Interface\\Icons\\Ability_Marksmanship", tip = "Hit chance from gear, talents and racials (like the Dwarf Artisan's Precision) lowers your miss chance (the game's own number). Every buff here only works on hits that land. This tab uses a same-level mob; the Stat Lab can switch to a boss." },
    sp     = { icon = "Interface\\Icons\\Spell_Nature_Lightning", tip = "Spell power. Used by your spells, and by Flametongue's fire (10% of your Fire spell power). For another player it's the spell power on their gear, plus Mental Quickness if their talents can be read." },
    mana   = { icon = "Interface\\Icons\\INV_Potion_76", tip = "Your mana pool. The Spell Efficiency tab uses it for '% of mana' and 'casts per mana bar'." },
}

function ns.ProfileRows(p)
    local w = p.weapon or {}
    local rows = { { header = "Numbers used" } }
    local function add(key, name, value, estKey)
        local info = STAT_INFO[key]
        local est = estKey and p.estimated and p.estimated[estKey]
        local icon = info.icon
        if key == "weapon" and p.unit then
            icon = ns.try(GetInventoryItemTexture, p.unit, 16) or icon
        end
        rows[#rows + 1] = {
            icon = icon, name = name,
            sub = est and "|cffff8000estimate|r · from gear and level" or "|cff1eff00exact|r · read from the game",
            cols = { "", value },
            tooltip = function(tt)
                tt:AddDoubleLine(name, value, 1, 1, 1, 1, 1, 1)
                tt:AddLine(info.tip, 1, 0.82, 0, true)
                if est then W.AddNote(tt, "We can't read another player's stats, so this is worked out from their gear and level.") end
            end,
        }
    end
    add("weapon", w.name or "Main hand", w.min and (f(w.min) .. " - " .. f(w.max) .. " @ " .. f(w.speed or 0, 2)) or "none")
    add("ap", "Attack power", f(p.ap or 0), "ap")
    add("mcrit", "Melee crit", f(p.meleeCrit or 0, 2) .. "%", "meleeCrit")
    add("scrit", "Spell crit", f(p.spellCrit or 0, 2) .. "%", "spellCrit")
    add("hit", "Hit chance bonus (talents + racial + gear)", f(p.hit or 0) .. "%")
    add("sp", "Spell power", f(p.sp and p.sp.Nature or 0), "sp")
    if p.source == "inspect" then
        local r = rows[#rows]
        r.sub = p.mentalQuick == nil and "|cffff8000from gear only|r · couldn't read their talents"
            or (p.mentalQuick > 0 and ("|cffff8000estimate|r · %s from gear + %s from Intellect (Mental Quickness %d)"):format(
                f(p.spFromGear or 0), f(p.spFromInt or 0, 1), p.mentalQuick)
            or "|cff1eff00from gear|r · no Mental Quickness")
    end
    add("mana", "Max mana", f(p.mana or 0), "mana")
    -- Talents: your tooltips already have YOUR talents in them. For someone
    -- else (or the Stat Lab) the math swaps in their talents.
    local TM = ns.TalentMods
    if TM then
        local text, state = TM.Summary(p)
        local mine = p.source ~= "inspect" and p.source ~= "sim"
        rows[#rows + 1] = {
            icon = "Interface\\Icons\\Spell_Nature_RockBiter", name = "Talents that change buffs and spells",
            sub = (state == "warn" and "|cffff8000" or "|cff1eff00") .. (mine and "already in your tooltips" or p.source == "inspect" and "their talents" or "Stat Lab talents") .. "|r · " .. text,
            cols = { "", state == "warn" and "?" or "ok" },
            colColors = { nil, state == "warn" and W.ORANGE or W.GREEN },
            tooltip = function(tt)
                tt:AddLine("Talents that change buffs and spells", 1, 1, 1)
                tt:AddLine("Talents like Elemental Weapons make Rockbiter (and others) stronger, and the game writes that into YOUR tooltips. So the addon takes your talents out of the tooltip number, then puts in the talents of the character it's working out.", 1, 0.82, 0, true)
                tt:AddLine(" ")
                tt:AddLine("Used here: " .. text, 1, 1, 1, true)
                if p.talentsUnknown then
                    W.AddNote(tt, "The game didn't give us their talents, so we count none. If they have Elemental Weapons, their real numbers are higher.")
                end
                W.AddNote(tt, "How much each talent does is read from the talent's own text.")
            end,
        }
    end
    return rows
end

local COLS = {
    { title = "+WF Totem", width = 80 },
    { title = "+FT Totem", width = 80 },
}

-- The page's Help button (UI/Window.lua).
T.HELP = {
    "Each row is a weapon buff. The two columns show how much damage per second it adds with Windfury Totem down, or with Flametongue Totem down.",
    "",
    "The tick marks the one with the most damage. The green box at the top says the same.",
    "Strength of Earth Totem is counted as down. The row under the buffs says if it changes the answer.",
    "Your stats for this page are on the Stat Lab, Stats.",
    "",
    "Hover any row to see the math. Post to chat puts the answer in your chat box.",
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width, 2)
    for _, c in ipairs(page.chips) do c:SetParent(page) end
    page.list = W.List(page, width, 330, COLS)
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("Buff")

    page.note = W.Text(page, "GameFontDisableSmall", nil, "LEFT")
    page.note:SetPoint("BOTTOMLEFT", 0, 4)
    page.note:SetPoint("RIGHT", -170, 0)
    page.note:SetText("Hover a row for the math. Strength of Earth counted as down. Your stats: Stat Lab, Stats.")

    page.post = W.Button(page, "Post to chat", 150)
    page.post:SetPoint("BOTTOMRIGHT", 0, 0)
    page.post:SetScript("OnClick", function()
        if page.message then ns.Chat.OpenInChatBox(page.message) end
    end)
end

function T.Update(page)
    local p = ns.Profile.Player()
    local rows = {}
    -- Weapon buff + totem rows, the earth slot row and the "what changes
    -- the best buff" row.
    local setupRows, best = ns.SetupRows(p)
    for _, r in ipairs(setupRows) do rows[#rows + 1] = r end
    -- For "Post to chat": with Strength of Earth down, like the tab.
    local SU = ns.Setup
    local earth = SU.Earth(p)
    local listWith = earth and ns.ImbueMath.Compare((SU.WithEarth(p, true, earth))) or nil
    local list = listWith or ns.ImbueMath.Compare((SU.WithEarth(p, false, earth)))
    ns.ImbueMath.Compare(p)
    local ctx = ns.ImbueMath.lastCtx
    if ctx and ctx.removedRB then
        rows[#rows + 1] = { header = ("Rockbiter is on now: took its %d AP out of your stats for the test"):format(ctx.removedRB) }
    end
    -- Older ranks you know that have no upside left (UI/RankRows.lua).
    for _, r in ipairs(ns.ImbueRankRows and ns.ImbueRankRows(p) or {}) do rows[#rows + 1] = r end

    page.chips[1]:Set("Level", tostring(p.level))
    page.chips[2]:Set("Use this", best and ns.Setup.Short(best) .. " (+" .. f(best.cell.dps, 1) .. " DPS)" or "-",
        best and W.GREEN or nil)
    local w = p.weapon
    page.chips[3]:Set("Main hand", w and w.min and (f(w.min) .. "-" .. f(w.max) .. " @ " .. f(w.speed or 0, 2)) or "no weapon")
    page.list:SetRows(rows)

    page.message = ns.Chat.Build(p, list, nil, listWith and "SoE down" or nil)
    if page.message then page.post:Enable() else page.post:Disable() end
end
