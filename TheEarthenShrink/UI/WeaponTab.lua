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
                r.levelSource == "guess" and " (guess)" or "")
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
                            (ns.IMBUE_FALLBACK[e.key][r.rank].source or "?") .. "). Type /es check to see what the game sent.")
                    end
                else
                    tt:AddLine("Can't calculate: " .. (e.reason or "?"), 1, 0.3, 0.2, true)
                    if r and e.reason and e.reason:find("tooltip") then
                        W.AddNote(tt, "The addon reads numbers out of the spell's tooltip text. Either the game hasn't sent the text yet (wait a few seconds), or the words are different from what we expect. Type /es check and send a screenshot of the chat so we can fix the reader.")
                    end
                end
                W.AddNote(tt, "Each buff is tested on the same simulated swings with your weapon, attack power and crit. The 14 AP = 1 DPS, miss, dodge and crit rules are old Classic rules until we test them in Forever.")
            end,
        }
    end
    return rows
end

-- The Weapon Buffs tab's three tables (Math/Setup.lua does the math):
--   1. Steady: the DPS each weapon buff + totem adds (average of many swings)
--   2. Burst, good swing: it crits and every proc goes off
--   3. Burst, best swing: all of that and every hit crits
-- Each has the same 3 columns: No totem / + WF Totem / + FT Totem.
local CHOICE_KEYS = { "none", "WFT", "FTT" }

local function choiceName(k)
    for _, c in ipairs(ns.Setup.CHOICES) do if c.key == k then return c.name end end
end

-- Tooltip for one row of the steady table.
local function steadyTip(tt, row, why, info)
    local SU = ns.Setup
    tt:AddLine(SU.Label(row, { key = "none" }) .. (row.rank and ("  (Rank " .. row.rank.rank .. ")") or ""), 1, 1, 1)
    if row.rank and row.rank.desc then tt:AddLine(row.rank.desc, 1, 0.82, 0, true) end
    local alone = row.cells.none
    if alone and alone.calc then
        tt:AddLine(" ")
        W.AddMath(tt, alone.calc.lines)
    end
    for _, k in ipairs(CHOICE_KEYS) do
        local c = row.cells[k]
        tt:AddLine(" ")
        if c then
            tt:AddDoubleLine(SU.Label(row, { key = k }, c), "+" .. f(c.dps, 1) .. " DPS", 1, 1, 1, 0.12, 1, 0)
            tt:AddDoubleLine("   Your swings", "+" .. f(c.swing, 1), 0.91, 0.89, 0.78, 1, 1, 1)
            if info.strike then tt:AddDoubleLine("   Stormstrike's weapon hit", "+" .. f(c.strike, 1), 0.91, 0.89, 0.78, 1, 1, 1) end
            if c.searing > 0 then tt:AddDoubleLine("   Searing Totem", "+" .. f(c.searing, 1), 0.91, 0.89, 0.78, 1, 1, 1) end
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
    local mw = info.maelstrom
    if mw then
        local wf = row.cells.none
        tt:AddLine(" ")
        tt:AddLine("Maelstrom Weapon", 1, 1, 1)
        tt:AddLine(("Windfury's extra attacks are melee hits too, so each one that lands has a %s%% chance to give a stack. %d stacks = a free, instant Lightning Bolt (%s damage on average). We count it as cast right away at %d stacks, none wasted."):format(
            f(mw.chance), mw.stacks, f(mw.per), mw.stacks), 1, 0.82, 0, true)
        if mw.bonus and mw.bonus > 0 then
            tt:AddLine(("That damage includes +%s%% from the %d stacks (Dec 2026 hotfix: +%s%% Lightning Bolt damage a stack)."):format(
                f(mw.bonus), mw.stacks, f(mw.dmgPerStack)), 0.6, 0.6, 0.6, true)
        end
        if wf and wf.extraHits and wf.extraHits > 0 then
            tt:AddLine(("This row with no totem: %s extra attacks land a second."):format(f(wf.extraHits, 2)), 0.6, 0.6, 0.6, true)
        end
    end
    W.AddNote(tt, "Only what the weapon buff and totem change is counted: your swings" ..
        (info.strike and " and Stormstrike's weapon hit" or "") .. (mw and ", and the extra Maelstrom bolts from Windfury's extra attacks" or "") ..
        ". Shocks, Lightning Shield and your normal Lightning Bolts do the same damage with any buff, so they're left out.")
    W.AddNote(tt, "Every number starts from the same place (no buff, no totem), so you can compare them. Windfury Totem's extra attacks get your Flametongue fire too.")
    if info.base and (info.base.flurry > 1 or info.dev) then
        W.AddNote(tt, "\"Your swings\" also counts swinging faster (Flurry: Windfury's extra attacks can crit and start it)" ..
            (info.dev and (" and more crits (Elemental Devastation: Earth Shock on %s%% of its cooldowns, plus the Maelstrom bolts)"):format(f(ns.Setup.ES_SHARE * 100)) or "") .. ".")
    end
end

-- Tooltip for one row of a burst table.
local function burstTip(tt, row, why)
    local SU = ns.Setup
    tt:AddLine(SU.Label(row, { key = "none" }) .. ": one lucky swing", 1, 1, 1)
    tt:AddLine("All the damage of ONE swing and what it sets off, if luck is on your side. Not an average: most swings are much smaller.", 1, 0.82, 0, true)
    for _, k in ipairs(CHOICE_KEYS) do
        local c = row.cells[k]
        tt:AddLine(" ")
        local b = c and c.burst
        if b then
            tt:AddLine(SU.Label(row, { key = k }), 1, 1, 1)
            W.AddMath(tt, b.lines)
            tt:AddDoubleLine("   Good swing (" .. SU.OneIn(b.goodChance) .. ")", f(b.good), 0.91, 0.89, 0.78, 0.12, 1, 0)
            tt:AddDoubleLine("   Best swing (" .. SU.OneIn(b.bestChance) .. ")", f(b.best), 0.91, 0.89, 0.78, 1, 0.5, 0)
        else
            tt:AddDoubleLine("With " .. choiceName(k), why[k] or "-", 1, 1, 1, 0.6, 0.6, 0.6)
        end
    end
    W.AddNote(tt, "Good swing: it lands and crits, and every proc goes off (Windfury Weapon, Windfury Totem, Frostbrand). The extra attacks crit at your normal chance. Best swing: every hit crits too.")
    W.AddNote(tt, "Windfury Weapon and Windfury Totem going off on the same swing is very rare, but it can happen.")
end

-- mode = "dps", "good" or "best"
local function tableRows(rows, best, why, info, mode)
    local out = {}
    -- The top cell (for the green colour and the bars).
    local top
    for i = 2, #rows do
        for _, k in ipairs(CHOICE_KEYS) do
            local c = rows[i].cells[k]
            local v = c and (mode == "dps" and c.dps or (c.burst and c.burst[mode]))
            if v and (not top or v > top.v) then top = { v = v, row = rows[i], k = k } end
        end
    end
    for i, row in ipairs(rows) do
        local isNone = row.buff == "none"
        local cols, colors = {}, {}
        local rowBest
        for j, k in ipairs(CHOICE_KEYS) do
            local c = row.cells[k]
            local v = c and (mode == "dps" and c.dps or (c.burst and c.burst[mode]))
            if mode == "dps" and isNone and k == "none" and v and v == 0 then v = nil end   -- nothing at all = nothing added
            cols[j] = v and (mode == "dps" and ("+" .. f(v, 1)) or f(v)) or "-"
            local isTop = top and top.row == row and top.k == k
            colors[j] = isTop and W.GREEN or (v and (isNone and W.GREY or W.WHITE) or W.GREY)
            if v and (not rowBest or v > rowBest.v) then rowBest = { v = v, k = k } end
        end
        local isBestRow = top and top.row == row
        local sub
        if isNone then
            sub = mode == "dps" and "The totem on its own, for reference" or "A plain swing, for reference"
        elseif not row.rank then
            sub = "Not available yet at this level"
        elseif not row.cells.none and not rowBest then
            sub = "|cffff8000" .. (row.reason or "can't test") .. "|r"
        elseif mode == "dps" then
            sub = ("Rank %d · best with %s"):format(row.rank.rank, choiceName(rowBest.k))
            if top and not isBestRow then sub = sub .. (" · %s DPS less"):format(f(top.v - rowBest.v, 1)) end
            if row.cells.none and row.cells.none.calc and row.cells.none.calc.fromFallback then sub = sub .. " · |cffff8000built-in numbers|r" end
        else
            local c = row.cells[rowBest.k]
            local ch = c.burst and (mode == "good" and c.burst.goodChance or c.burst.bestChance)
            sub = ("With %s · %s"):format(choiceName(rowBest.k), ns.Setup.OneIn(ch))
        end
        out[#out + 1] = {
            icon = isNone and 136018 or (row.rank and row.rank.icon) or ICON[row.buff],
            name = (isNone and "No weapon buff" or (row.buffName .. " Weapon")) .. (isBestRow and "  |cff1eff00(best)|r" or ""),
            nameColor = isBestRow and W.GREEN or nil,
            badge = isBestRow and mode == "dps",
            dim = isNone or not rowBest,
            sub = sub, cols = cols, colColors = colors,
            meter = not isNone and rowBest and top and top.v > 0 and math.max(0, rowBest.v) / top.v or nil,
            tooltip = function(tt)
                if mode == "dps" then steadyTip(tt, row, why, info) else burstTip(tt, row, why) end
            end,
        }
    end
    return out, top
end

-- The switches: what the comparison counts (click a row to change it).
local function switchRows(info, refresh)
    local SU = ns.Setup
    local strikeOn, searingOn, mwOn = SU.CountStrike(), SU.CountSearing(), SU.CountMaelstrom()
    local dev, b0 = info.dev, info.base
    local extra = {}
    if b0 and b0.flurry and b0.flurry > 1 then
        extra[#extra + 1] = {
            icon = "Interface\\Icons\\Ability_GhoulFrenzy", name = "Flurry: counted",
            nameColor = W.GREEN,
            sub = ("no buff: %s%% faster swings · Windfury's extra attacks can crit and start it too"):format(f((b0.flurry - 1) * 100, 1)),
            cols = { "", "", "" },
            tooltip = function(tt)
                tt:AddLine("Flurry", 1, 1, 1)
                tt:AddLine("Every melee crit makes your next 3 swings faster. Windfury's extra attacks can crit too, so with Windfury you start Flurry more often and swing faster. That's in \"Your swings\" on each row.", 1, 0.82, 0, true)
                tt:AddLine(("Your melee crit: %s%% (read from the game, so Thundering Strikes is in it)."):format(f(b0.crit - b0.devCrit, 1)), 0.6, 0.6, 0.6, true)
                W.AddNote(tt, "Classic rule, not tested in Forever: extra attacks using up Flurry charges isn't counted.")
            end,
        }
    end
    if dev then
        extra[#extra + 1] = {
            icon = "Interface\\Icons\\Spell_Fire_ElementalDevastation", name = ("Elemental Devastation: +%s%% melee crit"):format(f(b0 and b0.devCrit or 0, 1)),
            nameColor = W.GREEN,
            sub = ("no buff · Earth Shock on %s%% of cooldowns%s"):format(f(ns.Setup.ES_SHARE * 100), mwOn and info.maelstrom and " + Maelstrom bolts" or ""),
            cols = { "", "", "" },
            tooltip = function(tt)
                tt:AddLine("Elemental Devastation", 1, 1, 1)
                tt:AddLine(("When a direct damage spell crits, you get +%s%% melee crit for %s sec."):format(f(dev.pct), f(dev.dur)), 1, 0.82, 0, true)
                tt:AddLine(("Counted: Earth Shock on about %s%% of its cooldowns (every %s sec; you hold back a bit to save mana), plus your free Maelstrom bolts. Spell crit %s%%."):format(
                    f(ns.Setup.ES_SHARE * 100), f(dev.esCd or 6), f(dev.spellCrit * 100, 1)), 1, 0.82, 0, true)
                tt:AddLine("Windfury gives more Maelstrom bolts, so more spell crits, so more melee crit (and more Flurry). Hover a row to see its number.", 1, 0.82, 0, true)
            end,
        }
    end
    local list = {
        { header = "What's counted (click to change)" },
        {
            icon = "Interface\\Icons\\Ability_Shaman_Stormstrike", name = "Stormstrike's weapon hit: " .. (strikeOn and "on" or "off"),
            nameColor = strikeOn and W.GREEN or W.GREY,
            sub = strikeOn and (info.strike and ("one more weapon hit every %s sec"):format(f(info.strike.cd)) or ("|cffff8000" .. (info.strikeWhy or "") .. "|r"))
                or "only your auto-attack swings",
            cols = { "", "", "" },
            onClick = function() ns.db().setupStrike = not strikeOn; refresh() end,
            tooltip = function(tt)
                tt:AddLine("Stormstrike's weapon hit", 1, 1, 1)
                tt:AddLine("Stormstrike hits with your weapon, so the weapon buff changes it: Rockbiter's attack power makes it bigger, and Flametongue fire and Windfury can go off on it like on a normal swing.", 1, 0.82, 0, true)
                tt:AddLine("Only what the BUFF adds to Stormstrike is counted, not Stormstrike's own damage (that's the same with any buff).", 1, 0.82, 0, true)
                tt:AddLine("On: counted (you press Stormstrike on cooldown). Off: only your auto-attack swings. Click to switch. Also: /es stormstrike", 0.6, 0.6, 0.6, true)
                W.AddNote(tt, "Flametongue and Windfury going off on Stormstrike is an old Classic rule, not tested in Forever yet.")
            end,
        },
        {
            icon = "Interface\\Icons\\Spell_Fire_SearingTotem", name = "Searing Totem: " .. (searingOn and "on" or "off"),
            nameColor = searingOn and W.GREEN or W.GREY,
            sub = searingOn and (info.searing and ("+%s DPS next to Windfury Totem or no totem"):format(f(info.searing.dps, 1)) or ("|cffff8000" .. (info.searingWhy or "") .. "|r"))
                or "not counted (solo you often skip it)",
            cols = { "", "", "" },
            onClick = function() ns.db().setupSearing = not searingOn; refresh() end,
            tooltip = function(tt)
                tt:AddLine("Searing Totem", 1, 1, 1)
                tt:AddLine("Searing Totem does the same damage with any weapon buff. It only matters here because Flametongue Totem takes your Fire totem spot: with Windfury Totem or no totem you could ALSO drop Searing.", 1, 0.82, 0, true)
                tt:AddLine("Off (the default): not counted. Good for solo leveling, when it costs too much mana for short fights. On: added to the No totem and Windfury Totem columns, for long fights and groups. Click to switch. Also: /es searing", 0.6, 0.6, 0.6, true)
                W.AddNote(tt, "Totem mana isn't counted.")
            end,
        },
        {
            icon = "Interface\\Icons\\Spell_Nature_Lightning", name = "Extra Maelstrom bolts: " .. (mwOn and "on" or "off"),
            nameColor = mwOn and W.GREEN or W.GREY,
            sub = mwOn and (info.maelstrom and ("Windfury's extra attacks give stacks · %s%% a hit, %d stacks = free bolt"):format(f(info.maelstrom.chance), info.maelstrom.stacks)
                or ("|cffff8000" .. (info.maelstromWhy or "") .. "|r")) or "not counted",
            cols = { "", "", "" },
            onClick = function() ns.db().setupMaelstrom = not mwOn; refresh() end,
            tooltip = function(tt)
                tt:AddLine("Extra Maelstrom bolts", 1, 1, 1)
                tt:AddLine("Windfury Weapon and Windfury Totem give you extra attacks. Each extra attack is a melee hit, so it can give a Maelstrom Weapon stack. More stacks means more free, instant Lightning Bolts.", 1, 0.82, 0, true)
                tt:AddLine("Only the EXTRA bolts are counted. The bolts your normal swings give you are the same with any buff, so they're left out.", 1, 0.82, 0, true)
                tt:AddLine("On (the default): counted, as if you cast Lightning Bolt as soon as you have 5 stacks and never waste one. Off: not counted. Click to switch. Also: /es maelstrom", 0.6, 0.6, 0.6, true)
                W.AddNote(tt, "The chance per hit comes from your talent text. \"Based on weapon speed\" isn't tested in Forever yet.")
            end,
        },
    }
    for _, r in ipairs(extra) do list[#list + 1] = r end
    return list
end

-- Strength of Earth (Angel, 2026-12-03): the same steady table WITH the
-- totem down, plus a summary of how much it changes. The main table is
-- without it, because it costs mana and you don't always drop it.
local function earthRows(both)
    local SU = ns.Setup
    local out = {}
    local e, w0, w1 = both.earth, both.without, both.with
    if not e then
        out[#out + 1] = { header = "With Strength of Earth Totem" }
        out[#out + 1] = { icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem", name = "Can't add Strength of Earth",
            sub = "|cffff8000" .. (both.earthWhy or "?") .. "|r", dim = true, cols = { "", "", "" } }
        return out
    end
    if not (w1 and w1.best and w0.best) then return out end
    out[#out + 1] = { header = ("Steady, WITH Strength of Earth Totem down (+%s Strength = +%s attack power)"):format(f(e.str), f(e.ap)) }
    local b0, b1 = w0.best, w1.best
    local same = b0.row.buff == b1.row.buff and b0.choice.key == b1.choice.key
    out[#out + 1] = {
        icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem",
        name = same and "Strength of Earth: same best setup" or "|cffff8000Strength of Earth changes the best setup|r",
        nameColor = same and W.GREEN or nil,
        sub = ("Without: %s +%s · With: %s +%s DPS"):format(SU.Short(b0), f(b0.cell.dps, 1), SU.Short(b1), f(b1.cell.dps, 1)),
        cols = { "", "", "" },
        tooltip = function(tt)
            tt:AddLine("Strength of Earth Totem", 1, 1, 1)
            tt:AddLine(("It gives +%s Strength, which is +%s attack power for a Shaman."):format(f(e.str), f(e.ap)), 1, 0.82, 0, true)
            tt:AddLine("More attack power makes every hit bigger. Rockbiter's bonus stays the same, but Windfury's extra attacks grow with your attack power, so Strength of Earth helps Windfury a bit more.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            tt:AddDoubleLine("Best without it", SU.Short(b0) .. "  +" .. f(b0.cell.dps, 1), 1, 1, 1, 1, 1, 1)
            tt:AddDoubleLine("Best with it", SU.Short(b1) .. "  +" .. f(b1.cell.dps, 1), 1, 1, 1, 0.12, 1, 0)
            tt:AddLine(" ")
            tt:AddLine(e.active and ("It's down right now, so its %s attack power was taken out of your stats for the WITHOUT table."):format(f(e.ap))
                or "It isn't down right now, so its attack power was added for the WITH table.", 0.6, 0.6, 0.6, true)
            tt:AddLine(e.fromBuff and "Strength read from the buff on you." or ("Strength read from your Strength of Earth Totem tooltip (rank %s)."):format(e.rank and e.rank.rank or "?"), 0.6, 0.6, 0.6, true)
            tt:AddLine("The DPS the totem adds to your OTHER damage (Stormstrike's own hit, shocks) isn't counted here: this tab is only about weapon buffs.", 0.6, 0.6, 0.6, true)
            W.AddNote(tt, "1 Strength = 2 attack power is the Classic rule for Shamans, not tested in Forever yet.")
        end,
    }
    local rowsWith = tableRows(w1.rows, w1.best, w1.why, w1.info, "dps")
    for i, r in ipairs(rowsWith) do
        local row = w1.rows[i]
        if row and row.buff ~= "none" then
            -- How much more this buff's best cell is with the totem.
            local more
            for _, k in ipairs(CHOICE_KEYS) do
                local c1, c0 = row.cells[k], SU.Cell(w0, row.buff, k)
                if c1 and c0 and (not more or c1.dps - c0.dps > more) then more = c1.dps - c0.dps end
            end
            if more and r.sub then r.sub = r.sub .. (" · |cff1eff00+%s|r with the totem"):format(f(more, 1)) end
        end
        out[#out + 1] = r
    end
    return out
end

-- All of the comparison's rows. Returns rows, best (for the chip).
function ns.SetupRows(p, refresh)
    local SU = ns.Setup
    local both = SU.CompareEarth(p)
    local rows, best, why, info = both.without.rows, both.without.best, both.without.why, both.without.info
    local out = {}
    if #rows == 0 or not best then
        out[#out + 1] = { header = "Weapon buff + totem" }
        out[#out + 1] = { name = "Can't compare yet", sub = (why and (why.all or why.WFT)) or "nothing learned yet", dim = true, cols = { "-", "-", "-" } }
        return out, best
    end
    local counted = "your swings" .. (info.strike and " + Stormstrike hit" or "") .. (info.searing and " + Searing Totem" or "") .. (info.maelstrom and " + Maelstrom bolts" or "")
    local earth = both.earth
    out[#out + 1] = { header = "Steady, WITHOUT Strength of Earth: DPS the weapon buff + totem add (" .. counted .. ")" }
    for _, r in ipairs((tableRows(rows, best, why, info, "dps"))) do out[#out + 1] = r end
    for _, r in ipairs(earthRows(both)) do out[#out + 1] = r end
    out[#out + 1] = { header = "Burst: a good swing (it crits, every proc goes off)" }
    for _, r in ipairs((tableRows(rows, best, why, info, "good"))) do out[#out + 1] = r end
    out[#out + 1] = { header = "Burst: the best swing (every hit crits too)" }
    for _, r in ipairs((tableRows(rows, best, why, info, "best"))) do out[#out + 1] = r end
    for _, r in ipairs(switchRows(info, refresh)) do out[#out + 1] = r end
    for _, k in ipairs({ "WFT", "FTT" }) do
        if why[k] then out[#out + 1] = { name = "|cff9d9d9dNot tested:|r " .. why[k], dim = true, cols = { "", "", "" } } end
    end
    return out, best
end

-- The totem rules, as one info row (nothing to click any more).
function ns.TotemRuleRow()
    return {
        icon = "Interface\\Icons\\Spell_Nature_Windfury", name = "Totem rules (confirmed in game)",
        sub = "Each totem stacks with its own weapon buff · you only get ONE of Windfury or Flametongue Totem",
        cols = { "", "", "" },
        tooltip = function(tt)
            tt:AddLine("How the totems work with weapon buffs", 1, 1, 1)
            tt:AddLine("Windfury Totem stacks with Windfury Weapon, and Flametongue Totem stacks with Flametongue Weapon.", 1, 0.82, 0, true)
            tt:AddLine("You can drop both totems, but you only get the buff of ONE: the one placed last (by you or another Shaman) replaces the other. So the addon tests one totem at a time.", 1, 0.82, 0, true)
            tt:AddLine("Only your own damage is counted. In a party, Windfury Totem is the one to use: no other class has lots of spell power and auto attacks.", 1, 0.82, 0, true)
            W.AddNote(tt, "Flametongue Weapon uses about 10% of your Fire spell power on each hit (you measured it with the tooltips).")
        end,
    }
end

-- Rows showing the numbers the math used, so you can check them.
-- Each one has its own icon, says whether it's exact or an estimate, and
-- explains in the tooltip which weapon buff it matters for.
local STAT_INFO = {
    weapon = { icon = "Interface\\Icons\\INV_Axe_04", tip = "Your main-hand weapon. Its speed matters most: slow weapons get more from Windfury and Flametongue per hit." },
    ap     = { icon = "Interface\\Icons\\Ability_Warrior_BattleShout", tip = "Attack power. Every 14 adds 1 DPS. Windfury's extra attacks use it, so more AP makes Windfury better." },
    mcrit  = { icon = "Interface\\Icons\\Ability_CriticalStrike", tip = "Melee crit chance. Makes Rockbiter and Windfury hits crit more often." },
    scrit  = { icon = "Interface\\Icons\\Spell_Nature_StormReach", tip = "Spell crit chance. Flametongue's fire damage uses this one." },
    hit    = { icon = "Interface\\Icons\\Ability_Marksmanship", tip = "Hit chance from gear and talents lowers your miss chance (the game's own number). Every buff here only works on hits that land. This tab uses a same-level mob; the Sim Lab can switch to a boss." },
    sp     = { icon = "Interface\\Icons\\Spell_Nature_Lightning", tip = "Spell power. Used by your spells, and by Flametongue's fire if your SP Test (or the setting) says it scales. For another player it's the spell power on their gear, plus Mental Quickness if their talents can be read." },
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
                if est then W.AddNote(tt, "We can't read another player's stats, so this is worked out from their gear and level with old Classic rules.") end
            end,
        }
    end
    add("weapon", w.name or "Main hand", w.min and (f(w.min) .. " - " .. f(w.max) .. " @ " .. f(w.speed or 0, 2)) or "none")
    add("ap", "Attack power", f(p.ap or 0), "ap")
    add("mcrit", "Melee crit", f(p.meleeCrit or 0, 2) .. "%", "meleeCrit")
    add("scrit", "Spell crit", f(p.spellCrit or 0, 2) .. "%", "spellCrit")
    add("hit", "Hit chance bonus (gear + talents)", f(p.hit or 0) .. "%")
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
    -- else (or the Sim Lab) the math swaps in their talents.
    local TM = ns.TalentMods
    if TM then
        local text, state = TM.Summary(p)
        local mine = p.source ~= "inspect" and p.source ~= "sim"
        rows[#rows + 1] = {
            icon = "Interface\\Icons\\Spell_Nature_RockBiter", name = "Talents that change buffs and spells",
            sub = (state == "warn" and "|cffff8000" or "|cff1eff00") .. (mine and "already in your tooltips" or p.source == "inspect" and "their talents" or "Sim Lab talents") .. "|r · " .. text,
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
                W.AddNote(tt, "|TInterface\\RaidFrame\\ReadyCheck-Waiting:0|t How much each talent does is read from the talent's own text. /es talents prints what the addon read.")
            end,
        }
    end
    return rows
end

local COLS = {
    { title = "No totem", width = 62 },
    { title = "+WF Totem", width = 70 },
    { title = "+FT Totem", width = 70 },
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width)
    for _, c in ipairs(page.chips) do c:SetParent(page) end
    page.list = W.List(page, width, 330, COLS)
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("Buff")

    page.note = W.Text(page, "GameFontDisableSmall", nil, "LEFT")
    page.note:SetPoint("BOTTOMLEFT", 0, 4)
    page.note:SetPoint("RIGHT", -170, 0)
    page.note:SetText("Hover a row for the math. We assume you bought the highest rank for your level.")

    page.post = W.Button(page, "Post to chat", 150)
    page.post:SetPoint("BOTTOMRIGHT", 0, 0)
    page.post:SetScript("OnClick", function()
        if page.message then ns.Chat.OpenInChatBox(page.message) end
    end)
end

function T.Update(page)
    local p = ns.Profile.Player()
    local rows = {}
    -- Weapon buff + totem: steady DPS and burst.
    local setupRows, best = ns.SetupRows(p, function() T.Update(page) end)
    for _, r in ipairs(setupRows) do rows[#rows + 1] = r end
    -- For "Post to chat": without and with Strength of Earth.
    local SU = ns.Setup
    local earth = SU.Earth(p)
    local list = ns.ImbueMath.Compare((SU.WithEarth(p, false, earth)))
    local listWith = earth and ns.ImbueMath.Compare((SU.WithEarth(p, true, earth))) or nil
    ns.ImbueMath.Compare(p)
    local ctx = ns.ImbueMath.lastCtx
    if ctx and ctx.removedRB then
        rows[#rows + 1] = { header = ("Rockbiter is on now: took its %d AP out of your stats for the test"):format(ctx.removedRB) }
    end
    -- Older ranks you know that have no upside left (UI/RankRows.lua).
    for _, r in ipairs(ns.ImbueRankRows and ns.ImbueRankRows(p) or {}) do rows[#rows + 1] = r end
    rows[#rows + 1] = { header = "Rules" }
    rows[#rows + 1] = ns.TotemRuleRow()
    for _, r in ipairs(ns.ProfileRows(p)) do
        if r.cols then r.cols = { "", "", r.cols[2] }; r.colColors = r.colColors and { nil, nil, r.colColors[2] } end
        rows[#rows + 1] = r
    end

    page.chips[1]:Set("Level", tostring(p.level))
    page.chips[2]:Set("Best setup", best and ns.Setup.Short(best) .. " (+" .. f(best.cell.dps, 1) .. " DPS)" or "-",
        best and W.GREEN or nil)
    local w = p.weapon
    page.chips[3]:Set("Main hand", w and w.min and (f(w.min) .. "-" .. f(w.max) .. " @ " .. f(w.speed or 0, 2)) or "no weapon")
    page.list:SetRows(rows)

    page.message = ns.Chat.Build(p, list, listWith)
    if page.message then page.post:Enable() else page.post:Disable() end
end
