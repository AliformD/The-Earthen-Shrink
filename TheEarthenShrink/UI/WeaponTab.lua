-- The Earthen Shrink: Weapon Buffs tab
--
-- Top: your whole damage mix with each weapon buff and each totem choice
-- (Math/Setup.lua). Then the DPS each weapon buff + ONE totem adds to your
-- swings, tested on 50 simulated swings (Math/Imbues.lua, M.Pairings).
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
    local swings = ns.db().swings or 50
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

-- Weapon buff + ONE totem, measured on your swings only.
-- Columns: Neither / + WF Totem / + FT Totem (DPS added to your swings).
local CHOICE_COLS = { { field = "alone", name = "no totem" }, { field = "wft", name = "Windfury Totem" }, { field = "ftt", name = "Flametongue Totem" } }

function ns.PairingRows(p)
    local IM = ns.ImbueMath
    local list, why, none = IM.Pairings(p)
    local rows = { { header = "DPS added to your swings: weapon buff + one totem (you only get one of the two)" } }
    -- The best cell in the whole table.
    local top
    for _, e in ipairs(list) do
        for _, c in ipairs(CHOICE_COLS) do
            local v = e[c.field]
            if v and (not top or v.dps > top.dps) then top = { dps = v.dps, e = e, c = c } end
        end
    end
    -- Totems on their own, with no weapon buff (for reference).
    if none and (none.wft or none.ftt) then
        rows[#rows + 1] = {
            icon = 136018, name = "No weapon buff", dim = true,
            sub = "The totem on its own",
            cols = { "-", none.wft and ("+" .. f(none.wft.dps, 1)) or "-", none.ftt and ("+" .. f(none.ftt.dps, 1)) or "-" },
            colColors = { W.GREY, W.GREY, W.GREY },
            tooltip = function(tt)
                tt:AddLine("A totem with no weapon buff", 1, 1, 1)
                tt:AddLine("What each totem adds to your swings by itself. The rows below add a weapon buff on top.", 1, 0.82, 0, true)
            end,
        }
    end
    for _, e in ipairs(list) do
        local r = e.rank
        local cols, colors = {}, {}
        local rowBest
        for i, c in ipairs(CHOICE_COLS) do
            local v = e[c.field]
            cols[i] = v and ("+" .. f(v.dps, 1)) or "-"
            colors[i] = (top and top.e == e and top.c == c) and W.GREEN or (v and W.WHITE or W.GREY)
            if v and (not rowBest or v.dps > rowBest.v.dps) then rowBest = { v = v, c = c } end
        end
        local isBest = top and top.e == e
        local sub
        if not r then sub = "Not available yet at this level"
        elseif not e.alone then sub = "|cffff8000" .. (e.reason or "?") .. "|r"
        else
            sub = ("Rank %d · best with %s"):format(r.rank, rowBest.c.name)
            if e.alone.calc.fromFallback then sub = sub .. " · |cffff8000built-in numbers|r" end
        end
        rows[#rows + 1] = {
            icon = (r and r.icon) or ICON[e.key],
            name = e.name .. (isBest and "  |cff1eff00(best)|r" or ""),
            nameColor = isBest and W.GREEN or nil,
            sub = sub, cols = cols, colColors = colors, dim = not e.alone,
            meter = rowBest and top and top.dps > 0 and math.max(0, rowBest.v.dps) / top.dps or nil,
            tooltip = function(tt)
                tt:AddLine(e.name .. (r and ("  (Rank " .. r.rank .. ")") or ""), 1, 1, 1)
                if r and r.desc then tt:AddLine(r.desc, 1, 0.82, 0, true) end
                if not e.alone then
                    tt:AddLine("Can't calculate: " .. (e.reason or "?"), 1, 0.3, 0.2, true)
                    return
                end
                tt:AddLine(" ")
                W.AddMath(tt, e.alone.calc.lines)
                tt:AddLine(" ")
                for _, c in ipairs(CHOICE_COLS) do
                    local v = e[c.field]
                    tt:AddDoubleLine("With " .. c.name, v and ("+" .. f(v.dps, 1) .. " DPS") or (why[c.field == "wft" and "WFT" or "FTT"] or "-"),
                        1, 0.82, 0, v and 1 or 0.6, v and 1 or 0.6, v and 1 or 0.6)
                end
                W.AddNote(tt, "Every number starts from the same place (no buff, no totem), so you can compare them. Windfury Totem's extra attacks get your Flametongue fire too, and Flametongue Totem's fire is added to Windfury's extra attacks.")
                W.AddNote(tt, "The 14 AP = 1 DPS, miss, dodge and crit rules are old Classic rules until we test them in Forever.")
            end,
        }
    end
    return rows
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
    -- The whole damage mix first: it's the real answer.
    local best
    if ns.Setup then
        local setupRows
        setupRows, best = ns.Setup.Rows(p)
        for _, r in ipairs(setupRows) do rows[#rows + 1] = r end
    end
    for _, r in ipairs(ns.PairingRows(p)) do rows[#rows + 1] = r end
    local list = ns.ImbueMath.Compare(p)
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
    page.chips[2]:Set("Best setup", best and ns.Setup.Short(best) .. " (" .. f(best.cell.total, 0) .. " DPS)" or "-",
        best and W.GREEN or nil)
    local w = p.weapon
    page.chips[3]:Set("Main hand", w and w.min and (f(w.min) .. "-" .. f(w.max) .. " @ " .. f(w.speed or 0, 2)) or "no weapon")
    page.list:SetRows(rows)

    page.message = ns.Chat.Build(p, list)
    if page.message then page.post:Enable() else page.post:Disable() end
end
