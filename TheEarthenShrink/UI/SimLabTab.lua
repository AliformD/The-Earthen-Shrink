-- The Earthen Shrink: Stat Lab tab
--
-- Try stats without wearing them. Move a slider ("+17 Strength") or put
-- items in the test set at the top (one per gear slot), and see
-- how hard each spell would hit next to what it hits for now.
--
-- Getting an item into the box (while the Stat Lab is open):
--   * Shift-click any item: in your bags, on your character, a link in chat,
--     or in a loot-list addon. (Shift-click is the same click that puts a
--     link in chat, so it works anywhere the game lets you link an item.)
--   * Or pick the item up and drop it on a slot.
-- Each item's stats are compared with what you wear in that slot, and the
-- sliders are set to the whole set's difference.
--
-- Layout (simple on purpose):
--   Top:   the test set row, then how you play (Melee / Caster / Healer), the
--          enemy, the buffs and the fight length.
--   Left:  three modes: the stat sliders, every talent (with Real), or the
--          buff kit.
--   Right: five buttons pick ONE view at a time:
--          Stats   = your stats now and with your changes
--          DPS     = everything you do in a fight added up, now vs. with
--                    your changes (the number to compare gear with), and
--                    100 simulated fights
--          Weights = one weight per stat, plus copy-ready text for Pawn
--          Spells, Talents.
-- The weapon buff in all of it is the Weapon Buffs tab's best setup, or
-- the one you pick under the DPS view.

local _, ns = ...
local W = ns.Widgets
local T = {}
-- The left box is as tall as it was with 4 talent rows under the sliders
-- (those rows went away in v0.40.0; the Talents list has them all).
T.TALENT_ROWS = 4
ns.Tabs = ns.Tabs or {}
ns.Tabs.simlab = T
local f = function(...) return ns.fmt(...) end

T.add = nil          -- the slider values, like { str = 17, int = 0, ... }
T.set = {}           -- the test set, one item per slot (see T.LoadItem)
T.metric = 1         -- which number the list shows (see METRICS)

local EMPTY_SLOT = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"

-- What the list can show. heal = the field for healing spells.
local METRICS = {
    { name = "Per cast",   dmg = "expected", heal = "expected", melee = "expected", decimals = 0 },
    { name = "Per mana",   dmg = "dpm",      heal = "hpm",      melee = nil,        decimals = 2 },
    { name = "Per second", dmg = "dps",      heal = "hps",      melee = "dps",      decimals = 1 },
}

-- Spells shown in the list, in this order. Each one uses your highest rank.
local SPELL_KEYS = { "LB", "CL", "ES", "FlS", "FrS", "LvB", "SS", "HW", "LHW", "CH" }

local function calc(spell, rank, p)
    local M = ns.SpellMath
    if spell.kind == "spell" then return M.Calc(spell, rank, p) end
    if spell.kind == "strike" then return M.CalcStrike(spell, rank, p) end
    if spell.kind == "heal" then return M.CalcHeal(spell, rank, p) end
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------

local buildStyleButtons   -- made further down

-- Fight length for the top bar: "Fight [-] 2:00 [+]" (v0.40.0; it was a
-- slider whose bar was too small to use). Its range follows the enemy:
-- 10 sec to 1 min vs a same level mob, 30 sec to 5 min vs a raid boss
--. T.FightRange() moves it when you switch.
local function buildFightStepper(parent)
    local r = ns.Rotation.FightRange()
    local opts = {
        label = "Fight", min = r.min, max = r.max, step = r.step,
        labelWidth = 30, valueWidth = 46,
        format = function(v) return T.FightText(v) end,
        onChange = function(v)
            ns.Rotation.SetFightSeconds(v)
            if T.page then T.Update(T.page) end
        end,
        tooltip = function(tt)
            local fr = ns.Rotation.FightRange()
            local boss = ns.Rotation.Enemy() == "boss"
            tt:AddLine("Fight length", 1, 1, 1)
            tt:AddLine(("How long one fight lasts: %s to %s %s, in steps of %s. In a longer fight your mana can run out, so Intellect (more mana) is worth more."):format(
                T.FightText(fr.min), T.FightText(fr.max), boss and "against a raid boss" or "against a same level mob", T.FightText(fr.step)), 1, 0.82, 0, true)
            tt:AddLine("Each enemy keeps its own length.", 0.91, 0.89, 0.78, true)
            W.AddNote(tt, "Mana you get back while fighting (Spirit, with Mindfulness / Improved Stormstrike, Water Shield) is counted. Mana Spring isn't yet.")
        end,
    }
    local row = W.Stepper(parent, opts)
    row.fightOpts = opts
    return row
end

-- "45 sec", "2 min", "2:30".
function T.FightText(v)
    v = tonumber(v) or 0
    if v < 60 then return ns.fmt(v) .. " sec" end
    local m, sec = math.floor(v / 60), v % 60
    if sec == 0 then return m .. " min" end
    return ("%d:%02d"):format(m, sec)
end

-- Moves the fight stepper to the range (and step) of the enemy you picked.
function T.FightRange(page)
    local r = ns.Rotation.FightRange()
    page.fight.fightOpts.step = r.step
    page.fight:SetRange(r.min, r.max)
    page.fight:Set(ns.Rotation.FightSeconds(), false)
end

-- A row of buttons that work like one switch: the one picked stays lit.
-- list = { { id, label, width, tip }, ... }, onPick(id).
local function buildSwitch(parent, list, onPick, tipTitle)
    local btns = {}
    local prev
    for _, it in ipairs(list) do
        local b = W.Button(parent, it.label, it.width)
        b:SetHeight(20)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) end
        b:SetScript("OnClick", function() onPick(it.id) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if type(it.tip) == "function" then it.tip(GameTooltip)
            else
                GameTooltip:AddLine((tipTitle and (tipTitle .. ": ") or "") .. it.label, 1, 1, 1)
                if it.tip then GameTooltip:AddLine(it.tip, 1, 0.82, 0, true) end
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        btns[it.id] = b
        btns[#btns + 1] = b
        prev = b
    end
    return btns
end

-- Lights the picked button of a switch.
local function lightSwitch(btns, id)
    for k, b in pairs(btns) do
        if type(k) == "string" then
            if k == id then b:LockHighlight() else b:UnlockHighlight() end
        end
    end
end

-- The top bar:
--   row 1 = the test set: one small button per gear slot, a summary,
--           Clear set (v0.42.0; was one item box)
--   row 2 = the fight: Melee / Caster / Healer, Same level / Raid boss,
--           With buffs / Gear only, Fight length
local function buildItemBox(page, width)
    local box = W.Panel(page)
    box:SetSize(width, 52)
    box:SetPoint("TOPLEFT", 0, 0)
    page.itemBox = box

    -- Row 1: the test set. One small button per gear slot, in
    -- character-sheet order. Grey = what you wear, green frame = a test
    -- item, orange = comes off (or can't be worn with the rest).
    local label = W.Text(box, "GameFontNormalSmall", nil, "LEFT")
    label:SetText("Test set")
    label:SetPoint("TOPLEFT", 8, -10)

    -- Dropping an item: the game calls OnReceiveDrag, or OnClick if you
    -- click while holding it.
    local function takeFromCursor(slot)
        local kind, _, link = ns.try(GetCursorInfo)
        if kind == "item" and link then
            ClearCursor()
            T.LoadItem(link, nil, slot)
            return true
        end
    end
    page.slotButtons = {}
    local x = 58
    for _, slot in ipairs(ns.SimMath.SET_ORDER) do
        if ns.SimMath.SET_GAP[slot] then x = x + 6 end
        local b = CreateFrame("Button", nil, box)
        b:SetSize(22, 22)
        b:SetPoint("TOPLEFT", x, -4)
        x = x + 24
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b.border = b:CreateTexture(nil, "BACKGROUND")
        b.border:SetAllPoints()
        b.border:SetColorTexture(0.23, 0.25, 0.29, 1)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 2, -2)
        b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexture(EMPTY_SLOT)
        -- Orange "?" = this item has an effect the addon can't count.
        b.mark = W.Text(b, "GameFontNormalSmall", nil, "RIGHT")
        b.mark:SetPoint("TOPRIGHT", 1, 2)
        b.mark:SetText("?")
        b.mark:SetTextColor(1, 0.54, 0.24)
        -- Yellow dot = fits two slots (right-click moves it).
        b.dot = b:CreateTexture(nil, "OVERLAY")
        b.dot:SetSize(5, 5)
        b.dot:SetPoint("BOTTOMRIGHT", -1, 1)
        b.dot:SetColorTexture(1, 0.82, 0, 1)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.15)
        b:SetScript("OnReceiveDrag", function() takeFromCursor(slot) end)
        b:SetScript("OnClick", function(_, mouse)
            if takeFromCursor(slot) then return end
            if not T.set[slot] then return end
            if mouse == "RightButton" then T.MoveSlot(slot) else T.RemoveSlot(slot) end
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
            T.SlotTooltip(GameTooltip, slot)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        page.slotButtons[slot] = b
    end

    -- Row 1, right side: Clear set.
    page.clear = W.Button(box, "Clear set", 64)
    page.clear:SetHeight(20)
    page.clear:SetPoint("TOPRIGHT", -8, -5)
    page.clear:SetScript("OnClick", function() T.Clear() end)

    -- Row 1: a short summary of the set (hover it for every number).
    page.setSummary = W.OneLine(W.Text(box, "GameFontDisableSmall", nil, "LEFT"))
    page.setSummary:SetPoint("LEFT", box, "TOPLEFT", x + 6, -15)
    page.setSummary:SetPoint("RIGHT", page.clear, "LEFT", -6, 0)
    local hot = CreateFrame("Frame", nil, box)
    hot:SetPoint("TOPLEFT", x + 2, -3)
    hot:SetPoint("BOTTOMRIGHT", page.clear, "BOTTOMLEFT", -4, -2)
    hot:EnableMouse(true)
    hot:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        T.SetTooltip(GameTooltip)
        GameTooltip:Show()
    end)
    hot:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Row 2: the fight. Left to right: how you play, enemy, buffs, length.
    -- Each group of buttons has a small label in front, so you can tell
    -- what it switches.
    local function groupLabel(text, width, anchor, gap)
        local t = W.Text(box, "GameFontDisableSmall", nil, "LEFT")
        t:SetText(text)
        t:SetWidth(width)
        t:SetTextColor(0.66, 0.68, 0.71)
        if anchor then t:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
        else t:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 8, 7) end
        return t
    end
    local playLbl = groupLabel("Play", 24)
    page.styleButtons = buildStyleButtons(box, 46)
    local prev
    for _, st in ipairs(ns.Rotation.STYLES) do
        local b = page.styleButtons[st.id]
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0)
        else b:SetPoint("LEFT", playLbl, "RIGHT", 2, 0) end
        prev = b
    end
    local enemyLbl = groupLabel("Enemy", 34, prev, 6)
    page.enemyButtons = buildSwitch(box, {
        { id = "same", label = "Same level", width = 66, tip = function(tt) T.TargetTooltip(tt, "same") end },
        { id = "boss", label = "Raid boss", width = 60, tip = function(tt) T.TargetTooltip(tt, "boss") end },
    }, function(id) T.SetTarget(id) end)
    page.enemyButtons.same:SetPoint("LEFT", enemyLbl, "RIGHT", 2, 0)
    -- Buffs: what's on you now, gear only, or the buff kit.
    local buffLbl = groupLabel("Buffs", 30, page.enemyButtons.boss, 6)
    page.buffButtons = buildSwitch(box, {
        { id = "with", label = "On me now", width = 60, tip = function(tt) T.BuffTooltip(tt, T.buffInfo, "with") end },
        { id = "gear", label = "Gear only", width = 56, tip = function(tt) T.BuffTooltip(tt, T.buffInfo, "gear") end },
        { id = "kit", label = "Buff kit", width = 50, tip = function(tt) T.BuffTooltip(tt, T.buffInfo, "kit") end },
    }, function(id) T.SetBuffs(id) end)
    page.buffButtons.with:SetPoint("LEFT", buffLbl, "RIGHT", 2, 0)
    page.fight = buildFightStepper(box)
    page.fight:SetPoint("BOTTOMRIGHT", -8, 3)

    -- Make each button as wide as its words (v1.0.1). The widths above are
    -- only a first guess: the game's font can come out wider, and then the
    -- words spill off the button ("On me now" ran into "Gear only").
    page.rowLabels = { playLbl, enemyLbl, buffLbl }
    page.rowGroups = {
        { page.styleButtons.enh, page.styleButtons.ele, page.styleButtons.resto },
        { page.enemyButtons.same, page.enemyButtons.boss },
        { page.buffButtons.with, page.buffButtons.gear, page.buffButtons.kit },
    }
    T.FitFightRow(page)
    -- The font may not be ready the first time, so measure again on show.
    box:HookScript("OnShow", function() T.FitFightRow(page) end)
end

-- How wide a piece of text really is on screen, or nil if the game can't
-- tell us yet.
local function textWidth(fs)
    if not fs or not fs.GetStringWidth then return nil end
    local w = fs:GetStringWidth()
    if type(w) ~= "number" or w <= 0 then return nil end
    return math.ceil(w)
end

-- Sizes the row-2 buttons and labels to fit their words. Room on the left
-- of the Fight stepper is shared out: each button gets its words plus some
-- space on each side (14 at most, 4 at least if the row is tight).
function T.FitFightRow(page)
    if not page or not page.rowGroups or not page.fight then return end
    local labelW, textW, count = 0, 0, 0
    local measured = {}
    for _, lbl in ipairs(page.rowLabels) do
        local w = textWidth(lbl)
        if w then lbl:SetWidth(w + 2) end
        labelW = labelW + (w and (w + 2) or (lbl:GetWidth() or 30))
    end
    for _, group in ipairs(page.rowGroups) do
        for _, b in ipairs(group) do
            local w = textWidth(b.GetFontString and b:GetFontString())
            measured[b] = w
            textW = textW + (w or (b:GetWidth() or 50))
            count = count + 1
        end
    end
    -- Room = left edge (8) to the Fight stepper, less the gaps: 2 after
    -- each label, 2 between buttons, 6 in front of the next label, and 8
    -- before Fight.
    local boxW = page.itemBox and page.itemBox:GetWidth()
    if type(boxW) ~= "number" or boxW <= 0 then boxW = ns.UI.CONTENT_W end
    local room = boxW - 8 - (page.fight:GetWidth() or 122) - 8 - 8
    local gaps = 3 * 2 + (count - 3) * 2 + 2 * 6
    local pad = math.floor((room - labelW - textW - gaps) / count)
    pad = math.max(4, math.min(14, pad))
    for b, w in pairs(measured) do
        if w then b:SetWidth(w + pad) end
    end
end

-- A small "Melee / Caster / Healer" style picker: three buttons, the one
-- you picked stays lit.
-- The caller places them (they sit in the top bar now).
function buildStyleButtons(panel, bw)
    local btns = {}
    for _, st in ipairs(ns.Rotation.STYLES) do
        local b = W.Button(panel, st.short, bw)
        b:SetHeight(20)
        b:SetScript("OnClick", function()
            ns.db().simStyle = st.id
            T.Update(T.page)
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(st.name, 1, 1, 1)
            local what = {
                enh = "Your mix: weapon swings, weapon buff, Stormstrike, shocks, Lightning Shield and Searing Totem. Stat weights are counted in Strength (1 Strength = 1.00).",
                ele = "Your mix: shocks, Lightning Shield, Searing Totem, and Lightning Bolt in all the time left. Stat weights are counted in Spell Power (1 Spell Power = 1.00).",
                resto = "Your mix: Healing Wave over and over. Stat weights are counted in Healing (1 Healing = 1.00).",
            }
            GameTooltip:AddLine(what[st.id], 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        btns[st.id] = b
    end
    return btns
end

-- One talent row of the Talents list: a tick box ("I have it"), a points
-- slider, and "2/3".
-- getEntry() = the talent this row shows right now (a short key like "MD",
-- or a talent name), or nil for an empty row.
local function buildTalentRow(panel, getEntry, y)
    local S = ns.SimMath
    local slotEntry = function() return getEntry() end
    local row
    row = W.StatSlider(panel, 280, {
        label = "", min = 0, max = 5, step = 1, compact = true,
        labelInset = 22, labelWidth = 118, valueWidth = 34,
        format = function(v)
            local entry = slotEntry()
            local info = entry and S.SlotTalent(entry)
            if not info then return "" end
            local col = info.on and "|cff1eff00" or "|cff999999"
            return col .. ns.fmt(v) .. "/" .. info.max .. "|r"
        end,
        onChange = function(v)
            local entry = slotEntry()
            if not entry then return end
            S.SetSlotPoints(entry, v)
            T.Update(T.page)
        end,
        tooltip = function(tt) T.TalentTooltip(tt, slotEntry()) end,
    })
    row:SetPoint("TOPLEFT", 10, y)
    local cb = W.Create("CheckButton", nil, row, { "UICheckButtonTemplate", "ChatConfigCheckButtonTemplate" })
    cb:SetSize(20, 20)
    cb:SetPoint("LEFT", -2, 0)
    cb:SetScript("OnClick", function(self)
        local entry = slotEntry()
        if entry then S.SetSlotOn(entry, self:GetChecked() and true or false) end
        T.Update(T.page)
    end)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        T.TalentTooltip(GameTooltip, slotEntry())
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.check = cb
    return row
end

-- Tooltip for a talent that isn't one of the short-key talents (Mental
-- Dexterity etc.): what it does, your points, and the game's own text for
-- the points used.
function T.AnyTalentTooltip(tt, name)
    local S = ns.SimMath
    local info = S.SlotTalent(name)
    tt:AddLine(info.name, 1, 1, 1)
    if info.what ~= "" then tt:AddLine(info.what, 1, 0.82, 0, true) end
    tt:AddLine(" ")
    if info.real ~= nil then
        tt:AddDoubleLine("Your character has", info.real .. "/" .. info.max .. " points", 1, 0.82, 0, 1, 1, 1)
    else
        tt:AddLine("The addon couldn't read your talents, so set your points here.", 1, 0.5, 0, true)
    end
    tt:AddDoubleLine("The Stat Lab uses", info.points .. " points", 1, 0.82, 0, info.changed and 0.12 or 1, 1, info.changed and 0 or 1)
    local data = ns.TALENT_DATA_BY_NAME and ns.TALENT_DATA_BY_NAME[name]
    if data then
        local r = math.max(1, math.min(#data.ranks, info.points > 0 and info.points or 1))
        tt:AddLine(("Rank %d: %s"):format(r, data.ranks[r]), 0.91, 0.89, 0.78, true)
        local row = S.TALENT_ROW[name]
        tt:AddLine(row and ("%s tree, row %d (needs %d points above it in %s)."):format(data.tree, row, (row - 1) * S.POINTS_PER_ROW, data.tree)
            or ("%s tree."):format(data.tree), 0.6, 0.6, 0.6, true)
    end
    W.AddNote(tt, "Tick = you have it. Slider = how many points. Try points you don't have to see what they'd add; \"Real\" goes back to your own talents.")
end

function T.TalentTooltip(tt, key)
    local S = ns.SimMath
    if not key then return end
    if not S.TALENT_BY_KEY[key] then return T.AnyTalentTooltip(tt, key) end
    local info = S.Talent(key)
    tt:AddLine(info.name, 1, 1, 1)
    tt:AddLine(info.what, 1, 0.82, 0, true)
    tt:AddLine(" ")
    if info.real ~= nil then
        tt:AddDoubleLine("Your character has", info.real .. "/" .. info.max .. " points", 1, 0.82, 0, 1, 1, 1)
    else
        tt:AddLine("The addon couldn't read your talents, so set your points here.", 1, 0.5, 0, true)
    end
    tt:AddDoubleLine("The Stat Lab uses", info.points .. " points", 1, 0.82, 0, info.changed and 0.12 or 1, 1, info.changed and 0 or 1)
    if S.TALENT_BY_KEY[key].buff then
        T.BuffTalentLines(tt, info.name)
    elseif key == "MD" then
        local per, src = S.MentalDexRatio()
        tt:AddLine(("Each point: 1 Intellect = %s attack power (%s)."):format(ns.fmt(per, 2),
            src == "talent" and "read from the talent's text" or "100% at max rank"), 0.91, 0.89, 0.78, true)
    else
        local per, src = S.MentalQuickRatio()
        tt:AddLine(("Each point: spell damage and healing = %s%% of your Intellect (%s)."):format(
            ns.fmt(per * 100, 1), src == "talent" and "read from the talent's text" or "30% at max rank"), 0.91, 0.89, 0.78, true)
    end
    if not info.maxFromGame then
        tt:AddLine(("Max %d points; the game's number is used when the addon can read it."):format(info.max), 0.6, 0.6, 0.6, true)
    end
    W.AddNote(tt, "Tick = you have it. Slider = how many points. Change them to test a different build; \"Real\" goes back to your character's talents.")
end

-- What a weapon buff talent does, as the addon read it from the game.
function T.BuffTalentLines(tt, name)
    local TM = ns.TalentMods
    local found = false
    for _, key in ipairs({ "RB", "FT", "FB", "WF", "WFT", "FTT", "ST", "MT", "ES", "FlS", "FrS", "LB", "CL", "LS", "HW", "LHW", "CH", "HST", "MST", "FN" }) do
        for _, m in ipairs(TM.ModsFor(key)) do
            if m.talent == name then
                found = true
                local spell = ns.RANKS_BY_KEY[key]
                tt:AddDoubleLine((spell and spell.name or key) .. (m.kind == "cost" and " mana cost" or ""),
                    ("%s%s%% per point"):format(m.perPoint >= 0 and "+" or "", ns.fmt(m.perPoint, 2)), 0.91, 0.89, 0.78, 1, 1, 1)
            end
        end
    end
    if found then
        tt:AddLine("Read from the game's text for each rank.", 0.6, 0.6, 0.6, true)
    else
        tt:AddLine("The addon couldn't read a % for this talent from the game, so changing it does nothing here.", 1, 0.5, 0, true)
    end
end

-- Colours for each tree (label of a talent you have points in).
local TREE_COLOR = {
    Elemental = { 0.45, 0.72, 1 }, Enhancement = { 1, 0.82, 0 }, Restoration = { 0.35, 1, 0.45 },
}
local TREE_SHORT = { Elemental = "Ele", Enhancement = "Enh", Restoration = "Resto" }

-- "Talents" mode: points used, a Real button, and as many talent rows as
-- fit, with Prev / Next when your style has more talents than rows.
function T.BuildTalentList(page, box, top, bottom)
    local S = ns.SimMath
    local info = CreateFrame("Frame", nil, box)
    info:SetSize(212, 16)
    info:SetPoint("TOPLEFT", 10, top)
    info.text = W.OneLine(W.Text(info, "GameFontHighlightSmall", nil, "LEFT"))
    info.text:SetPoint("LEFT", 0, 0)
    info.text:SetWidth(212)
    info:EnableMouse(true)
    info:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        T.BuildTooltip(GameTooltip)
        GameTooltip:Show()
    end)
    info:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.talentInfo = info

    local real = W.Button(box, "Real", 64)
    real:SetHeight(18)
    real:SetPoint("TOPRIGHT", -6, -4)
    real:SetScript("OnClick", function()
        if ns.TalentMods then ns.TalentMods.Reset() end   -- read them from the game again
        S.ResetTalents()
        T.Update(page)
    end)
    real:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Back to your real talents", 1, 1, 1)
        GameTooltip:AddLine("Undo every talent you tried here and load the points your character really has. Weapon buffs, totems and spells go back to what your own tooltips say.", 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    real:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.talentListReal = real

    local first = top - 20
    local count = math.max(1, math.floor((first - bottom) / 22) - 1)
    page.talentList = {}
    page.talentOffset = 0
    for i = 1, count do
        page.talentList[i] = buildTalentRow(box, function()
            return S.SpecTalents()[(page.talentOffset or 0) + i]
        end, first - (i - 1) * 22)
    end

    -- Prev / Next and "1-11 of 22".
    local navY = first - count * 22 - 2
    local prev = W.Button(box, "Prev", 50)
    prev:SetHeight(18)
    prev:SetPoint("TOPLEFT", 10, navY)
    local nextB = W.Button(box, "Next", 50)
    nextB:SetHeight(18)
    nextB:SetPoint("TOPRIGHT", -6, navY)
    local pos = W.Text(box, "GameFontDisableSmall", nil, "CENTER")
    pos:SetPoint("LEFT", prev, "RIGHT", 4, 0)
    pos:SetPoint("RIGHT", nextB, "LEFT", -4, 0)
    local function move(d)
        local total = #S.SpecTalents()
        page.talentOffset = math.max(0, math.min(math.max(0, total - count), (page.talentOffset or 0) + d * count))
        T.Update(page)
    end
    prev:SetScript("OnClick", function() move(-1) end)
    nextB:SetScript("OnClick", function() move(1) end)
    page.talentPrev, page.talentNext, page.talentPos = prev, nextB, pos
end

-- Hover text for "Points used": per tree, and anything that makes the
-- build impossible in game.
function T.BuildTooltip(tt)
    local S = ns.SimMath
    local pts = S.TryPoints()
    local level = UnitLevel and UnitLevel("player") or 60
    local spent, allowed, problems = S.BuildCheck(pts, level)
    local per = S.TreePoints(pts)
    local style = select(1, S.SpecOf(pts))
    tt:AddLine("Talent points in this build", 1, 1, 1)
    tt:AddDoubleLine("Used", ("%d of %d (level %d)"):format(spent, allowed, level), 1, 0.82, 0, 1, 1, 1)
    for _, tree in ipairs({ "Elemental", "Enhancement", "Restoration" }) do
        local c = TREE_COLOR[tree]
        tt:AddDoubleLine(tree, tostring(per[tree]), c[1], c[2], c[3], 1, 1, 1)
    end
    if style then
        local name = ns.Rotation.STYLE_BY_ID[style] and ns.Rotation.STYLE_BY_ID[style].name or style
        tt:AddLine(("This build plays as: %s"):format(name), 0.91, 0.89, 0.78, true)
    end
    if #problems > 0 then
        tt:AddLine(" ")
        tt:AddLine("This build couldn't exist in game:", 1, 0.5, 0)
        for _, pr in ipairs(problems) do tt:AddLine("- " .. pr, 1, 0.5, 0, true) end
    end
    W.AddNote(tt, "Each row of a tree needs 5 more points in that tree. The bottom talent (row 7) needs 30 points above it. The list shows the talents your play style's math uses: your main tree, plus rows 1 to 4 of the other trees (what 20 spare points can reach).")
end

local function buildSliders(page, top, height)
    local panel = W.Panel(page)
    panel:SetSize(300, height)
    panel:SetPoint("TOPLEFT", 0, top)

    -- Modes for this box: "Stats" = the stat
    -- sliders; "Talents" = EVERY talent
    -- your play style can reach, also the ones you haven't taken.
    local outer = panel
    local statsBox = CreateFrame("Frame", nil, outer)
    statsBox:SetAllPoints(outer)
    local talentsBox = CreateFrame("Frame", nil, outer)
    talentsBox:SetAllPoints(outer)
    -- "Buffs" = the buff kit's switches.
    local kitBox = CreateFrame("Frame", nil, outer)
    kitBox:SetAllPoints(outer)
    page.statsBox, page.talentsBox, page.kitBox = statsBox, talentsBox, kitBox
    page.modeButtons = {}
    local MODE_TIPS = {
        stats = "Change your stats with the sliders.",
        talents = "Every talent your play style can reach, also ones you haven't taken. Try points and see the total change.",
        buffs = "With Buffs = On me now: the buffs on you right now (Kings, world buffs, the campfire). With Buff kit: raid and dungeon buffs you can switch on and off.",
    }
    for i, m in ipairs({ { id = "stats", label = "Stats" }, { id = "talents", label = "Talents" }, { id = "buffs", label = "Buffs" } }) do
        local b = W.Button(outer, m.label, 70)
        b:SetHeight(18)
        b:SetPoint("TOPLEFT", 8 + (i - 1) * 74, -4)
        b:SetScript("OnClick", function()
            ns.db().simLeftMode = m.id
            T.Update(page)
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(m.label, 1, 1, 1)
            GameTooltip:AddLine(MODE_TIPS[m.id], 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        page.modeButtons[m.id] = b
    end
    panel = statsBox

    local reset = W.Button(panel, "Reset", 64)
    reset:SetHeight(18)
    reset:SetPoint("TOPRIGHT", -6, -4)
    reset:SetScript("OnClick", function() T.Clear() end)

    page.sliders = {}
    for i, st in ipairs(ns.SimMath.STATS) do
        local row = W.StatSlider(panel, 280, {
            label = st.label, min = st.min, max = st.max, step = st.step, unit = st.unit, compact = true,
            onChange = function(v)
                T.add[st.key] = v
                T.Update(page)
            end,
            tooltip = st.tip and function(tt)
                tt:AddLine(st.label, 1, 1, 1)
                tt:AddLine(st.tip, 1, 0.82, 0, true)
            end or nil,
        })
        row:SetPoint("TOPLEFT", 10, -24 - (i - 1) * 22)
        page.sliders[st.key] = row
    end

    -- The 4 talent rows that were here are gone: the
    -- Talents button shows every talent, with the Real button. One grey
    -- line says where they went.
    local y = -24 - #ns.SimMath.STATS * 22 - 2
    local hint = W.Text(panel, "GameFontDisableSmall", nil, "LEFT")
    hint:SetPoint("TOPLEFT", 10, y - 4)
    hint:SetWidth(280)
    hint:SetText("Talents: click Talents above to try other points. Its Real button puts your own talents back.")
    page.talentHint = hint

    -- The "Talents" mode: a list of every talent your style can reach.
    -- The box keeps the height it had with the 4 rows, so the talent list
    -- and the buff kit keep their room.
    local bottom = y - 15 - T.TALENT_ROWS * 22
    T.BuildTalentList(page, talentsBox, -26, bottom)
    local outerH = -bottom + 8
    outer:SetHeight(outerH)
    T.BuildKit(page, kitBox, outerH)
end

---------------------------------------------------------------------------
-- The buff kit (left box, "Buffs")
---------------------------------------------------------------------------
-- Start from: Solo / Dungeon / Raid, then a list you click to switch each
-- buff on or off. Touching it picks "Buff kit" in the top bar.
function T.BuildKit(page, box, height)
    local B = ns.BuffMath
    local label = W.Text(box, "GameFontNormalSmall", nil, "LEFT")
    label:SetPoint("TOPLEFT", 10, -30)
    label:SetText("Start from")
    label:SetTextColor(0.6, 0.6, 0.6)
    page.kitPresets = {}
    local prev
    -- Solo / Dungeon / Raid, and Clear (every buff off).
    local WIDTH = { solo = 44, dungeon = 60, raid = 44, clear = 46 }
    for _, pr in ipairs(B.PRESETS) do
        local b = W.Button(box, pr.name, WIDTH[pr.id] or 50)
        b:SetHeight(18)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", pr.id == "clear" and 10 or 4, 0) else b:SetPoint("LEFT", label, "RIGHT", 8, 0) end
        b:SetScript("OnClick", function() T.KitPreset(pr.id) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(pr.id == "clear" and "Clear the buff kit" or ("Start from: " .. pr.name), 1, 1, 1)
            GameTooltip:AddLine(pr.tip, 1, 0.82, 0, true)
            if pr.id ~= "clear" then
                GameTooltip:AddLine("Only buffs that help your play style are switched on. Change any of them after.", 0.91, 0.89, 0.78, true)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        page.kitPresets[pr.id] = b
        prev = b
    end
    page.kitInfo = W.OneLine(W.Text(box, "GameFontDisableSmall", nil, "LEFT"))
    page.kitInfo:SetPoint("TOPLEFT", 10, -50)
    page.kitInfo:SetWidth(280)
    page.kitList = W.List(box, 288, math.max(120, height - 70), { { title = "", width = 28 } })
    page.kitList.frame:SetPoint("TOPLEFT", 6, -64)
    page.kitList:SetNameTitle("Click a buff to switch it")
end

local function kitChanged()
    -- Touching the kit means you want to see it: pick "Buff kit".
    ns.db().simBuffs = "kit"
    if T.page then T.Update(T.page) end
end

function T.KitPreset(id)
    ns.BuffMath.KitPreset(id, ns.Rotation.Style().id)
    kitChanged()
end

function T.KitToggle(id)
    local B = ns.BuffMath
    local state = B.KitState(ns.Rotation.Style().id)
    B.SetKit(id, not state[id], ns.Rotation.Style().id)
    kitChanged()
end

-- The rows of the kit list.
-- "On me now" (v1.0.6): the left box lists the buffs that are on you
-- right now, matched to the kit's names, with the numbers read from the
-- buff itself. Angel had Blessing of Kings and Might of Stormwind on and
-- the list still showed the saved kit, which looked like they were missed.
function T.OnMeRows(styleId)
    local B = ns.BuffMath
    local onMe, extras = B.OnMe(B.Read())
    local rows, count = {}, 0
    local GREEN = W.GREEN
    local function tipLines(tt, name, flat, pct, from, note, buff)
        tt:AddLine(name, 1, 1, 1)
        local gives = B.KitText(flat, pct)
        tt:AddDoubleLine("Gives", gives ~= "" and gives or "no stats read", 1, 0.82, 0, 1, 1, 1)
        if from then tt:AddDoubleLine("From", from, 1, 0.82, 0, 0.91, 0.89, 0.78) end
        if buff and buff.left then tt:AddDoubleLine("Time left", B.TimeLeft(buff.left), 1, 0.82, 0, 1, 1, 1) end
        tt:AddLine("On you right now. With Buffs = On me now, \"Now\" already has it: the game's own numbers include it.", 0.12, 1, 0, true)
        if gives == "" then
            tt:AddLine("The addon couldn't read any stat numbers from this buff's tooltip, so Gear only can't take it out. Please send a screenshot of its tooltip.", 1, 0.5, 0, true)
        end
        if note then tt:AddLine(note, 1, 0.5, 0, true) end
        tt:AddLine("To try buffs you don't have, pick Buff kit in the top bar.", 0.6, 0.6, 0.6, true)
    end
    for _, g in ipairs(B.KIT_GROUPS) do
        local header = false
        for _, e in ipairs(B.KIT) do
            local m = e.group == g.id and onMe[e.id]
            if m then
                if not header then rows[#rows + 1] = { header = g.name }; header = true end
                count = count + 1
                local gives = B.KitText(m.flat, m.pct)
                rows[#rows + 1] = {
                    icon = (m.buff and m.buff.icon) or e.icon, name = e.name, nameColor = W.WHITE,
                    sub = gives ~= "" and gives or "|cffff8000no stats read from its tooltip|r",
                    cols = { "on me" }, colColors = { GREEN },
                    tooltip = function(tt) tipLines(tt, e.name, m.flat, m.pct, e.from, e.note, m.buff) end,
                }
            end
        end
    end
    if #extras > 0 then
        rows[#rows + 1] = { header = "Other buffs on you" }
        for _, b in ipairs(extras) do
            count = count + 1
            rows[#rows + 1] = {
                icon = b.icon, name = b.name, nameColor = W.WHITE,
                sub = B.Describe(b), cols = { "on me" }, colColors = { GREEN },
                tooltip = function(tt) tipLines(tt, b.name, b.flat, b.pct, nil, nil, b) end,
            }
        end
    end
    if count == 0 then
        rows[#rows + 1] = { name = "No buffs that change your stats", nameColor = { 0.6, 0.6, 0.6 },
            sub = "Buffs like Kings, a world buff or the campfire show here when they're on you.", cols = { "" }, dim = true }
    end
    return rows, count
end

function T.KitRows(styleId)
    local B = ns.BuffMath
    if T.BuffMode() == "with" then return (T.OnMeRows(styleId)) end
    local state = B.KitState(styleId)
    local who = B.KitFor(styleId)
    local rows = {}
    for _, g in ipairs(B.KIT_GROUPS) do
        rows[#rows + 1] = { header = g.name }
        for _, e in ipairs(B.KIT) do
            if e.group == g.id and B.ForMyFaction(e) then
                local flat, pct, seen, how = B.KitValues(e)
                local on = state[e.id] and true or false
                -- With "On me now" or "Gear only" the kit isn't used: a
                -- switched-on buff shows "saved" in grey, not a green "on".
                local used = T.BuffMode() == "kit"
                local seenInfo = how == "seen" and ((B.SeenStore() or {})[e.id] or (ns.db().kitSeen or {})[e.id]) or nil
                local low = B.KitLevelWarning() ~= nil
                local forYou = not e.only or e.only == who
                local by = on and B.ReplacedBy(e, state)
                local gives = B.KitText(flat, pct)
                if gives == "" then gives = "no stats for damage" end
                rows[#rows + 1] = {
                    icon = (seenInfo and seenInfo.icon) or e.icon, name = e.name,
                    nameColor = seen and W.WHITE or { 0.6, 0.6, 0.6 },
                    sub = by and ("replaced by " .. by.name) or (gives .. (seen and "" or ((low and not e.band) and " · level 60" or " · web"))),
                    cols = { on and (used and "on" or "saved") or "off" },
                    colColors = { (on and used) and W.GREEN or W.GREY },
                    dim = not (on and used),
                    onClick = function() T.KitToggle(e.id) end,
                    tooltip = function(tt)
                        tt:AddLine(e.name, 1, 1, 1)
                        tt:AddDoubleLine("Gives", B.KitText(flat, pct), 1, 0.82, 0, 1, 1, 1)
                        tt:AddDoubleLine("From", e.from or "", 1, 0.82, 0, 0.91, 0.89, 0.78)
                        if how == "rank" then
                            tt:AddLine("Your own totem: the numbers are from the tooltip of the rank you have at your level.", 0.12, 1, 0, true)
                        elseif seen then
                            tt:AddLine("Seen on you in game: these numbers were read from its own tooltip.", 0.12, 1, 0, true)
                        elseif e.camp then
                            tt:AddLine("Web value for your level. The next time your Camp Benefits buff has this object, the addon reads its numbers from your game and this turns white.", 1, 0.5, 0, true)
                        else
                            tt:AddLine("Standard value (highest rank). The next time you have this buff, the addon reads its numbers from your game and this turns white.", 1, 0.5, 0, true)
                            if low then tt:AddLine(B.KitLevelWarning(), 1, 0.5, 0, true) end
                        end
                        if e.camp then
                            tt:AddLine("Part of the Camp Benefits buff: sit 1 min at a campfire with this object placed near it. Lasts 1 hour (2 hours with Violet Flames).", 0.91, 0.89, 0.78, true)
                            local names = {}
                            for _, id in ipairs(e.yields or {}) do names[#names + 1] = B.KIT_BY_ID[id].name end
                            if #names > 0 then
                                tt:AddLine(("Doesn't stack with %s: the stronger class buff wins and takes this piece off the camp buff."):format(table.concat(names, " or ")), 0.91, 0.89, 0.78, true)
                            end
                            if by then tt:AddLine(("Counts as nothing now: %s is switched on too."):format(by.name), 1, 0.5, 0, true) end
                        end
                        if e.note then tt:AddLine(e.note, 1, 0.5, 0, true) end
                        if e.one then tt:AddLine("Only one food at a time: switching this on switches the other food off.", 0.91, 0.89, 0.78, true) end
                        if not forYou then tt:AddLine("Mostly for the other play style, so the presets leave it off.", 0.6, 0.6, 0.6, true) end
                        if on and not used then
                            tt:AddLine("Switched on in your kit, but not used right now: Buffs in the top bar is not set to Buff kit. Clicking a buff here picks Buff kit.", 1, 0.5, 0, true)
                        end
                        tt:AddLine(on and "On. Click to switch it off." or "Off. Click to switch it on.", 0.6, 0.6, 0.6)
                    end,
                }
            end
        end
    end
    return rows
end

-- Hover text of the "Buff kit" button and the line under the list.
function T.KitTooltip(tt, info)
    local B = ns.BuffMath
    local styleId = ns.Rotation.Style().id
    tt:AddLine("Buff kit", 1, 1, 1)
    tt:AddLine("\"Now\" is your gear only, plus the raid and dungeon buffs you switch on in the left box (Buffs). Good for \"what will I do in the raid?\" without having the buffs right now.", 1, 0.82, 0, true)
    tt:AddLine(" ")
    local state = B.KitState(styleId)
    local any = false
    for _, e in ipairs(B.KIT) do
        if state[e.id] then
            any = true
            local flat, pct, seen = B.KitValues(e)
            local by = B.ReplacedBy(e, state)
            tt:AddDoubleLine("   " .. e.name, by and ("replaced by " .. by.name) or B.KitText(flat, pct),
                seen and 1 or 0.6, seen and 1 or 0.6, seen and 1 or 0.6, 1, 1, 1)
        end
    end
    if not any then tt:AddLine("No kit buffs switched on yet.", 0.6, 0.6, 0.6, true) end
    if B.KitLevelWarning() then
        tt:AddLine(" ")
        tt:AddLine(B.KitLevelWarning(), 1, 0.5, 0, true)
    end
    if info and info.mode == "kit" and info.kitWhy and #info.kitWhy > 0 then
        tt:AddLine(" ")
        tt:AddLine("What that adds", 1, 0.82, 0)
        for _, l in ipairs(info.kitWhy) do tt:AddLine(l, 0.91, 0.89, 0.78, true) end
    end
    W.AddNote(tt, "White = seen on you in game (numbers from its tooltip). Grey = web number, not checked in Forever yet. Windfury and Flametongue Totem are on the Weapon Buffs tab, not in the kit.")
end

-- The views on the right. cols = the column titles for that view.
-- Stats first: it's what the tab opens on. "total" is
-- the DPS view (its id stays "total" so saved settings keep working).
-- The "Buffs" view (best weapon buff) is gone since v0.40.0: the Weapon
-- Buffs tab does it, and the Stat Lab uses that tab's answer.
-- The page's Help button (UI/Window.lua).
T.HELP = {
    "Try stats, gear and talents before you use them, and see how your numbers change.",
    "",
    "Top bar: shift-click items (bags, chat, loot lists) or drop them on a slot to try them. The line next to the slots says if they are worth it.",
    "Play, Enemy, Buffs and Fight set the fight the numbers are for.",
    "",
    "Left box: Stats (sliders), Talents (try other points, Real puts yours back) or Buffs (the buff kit).",
    "Right: Stats, DPS, Weights, Spells or Talents. Now = you today. With it = with your changes.",
    "",
    "Hover any row to see the math.",
}

local VIEWS = {
    { id = "stats",  label = "Stats",   title = "Your stats",                  cols = { "Now", "With it", "Change" },
      note = "Hover a stat to see where it comes from." },
    { id = "total",  label = "DPS",     title = "Your damage per second",      cols = { "Now", "With it", "Change" },
      note = "Everything you do in a fight, added up. Hover a row for the math." },
    { id = "weights", label = "Weights", title = "Stat weights",               cols = { "", "Per point", "Weight" },
      note = "How much 1 point adds. Tags show caps. Copy them at the bottom." },
    { id = "spells", label = "Spells",  title = "Your spells (highest rank)",  cols = { "Now", "With it", "Change" },
      note = "Try = with your changes. Hover a row for the math." },
    { id = "talents", label = "Talents", title = "What each talent is worth",  cols = { "Points", "All pts", "Per pt" },
      note = "Click a talent to try one more point (it goes back to 0 after max)." },
}
local VIEW_BY_ID = {}
for _, v in ipairs(VIEWS) do VIEW_BY_ID[v.id] = v end

function T.View()
    local id = ns.db().simView
    return VIEW_BY_ID[id] and id or "stats"
end

function T.SetView(id)
    if not VIEW_BY_ID[id] then return end
    ns.db().simView = id
    if T.page then T.Update(T.page) end
end

-- The bar under the DPS view: your mix switches, the shield, and how often
-- you get hit. Two lines of small buttons.
T.MIX_H = 50
local function buildMixBar(page, x, width)
    local bar = CreateFrame("Frame", nil, page)
    bar:SetSize(width, T.MIX_H)
    page.mixBar = bar
    -- Line 1: switches (filled in by T.UpdateMix: which ones depends on style).
    page.mixButtons = {}
    for i = 1, 6 do
        local b = W.Button(bar, "", 74)
        b:SetHeight(20)
        -- Small text, so five switches fit in one line.
        if b.SetNormalFontObject and GameFontNormalSmall then
            b:SetNormalFontObject(GameFontNormalSmall)
            b:SetHighlightFontObject(GameFontHighlightSmall)
            b:SetDisabledFontObject(GameFontDisableSmall)
        end
        if i == 1 then b:SetPoint("TOPLEFT", 0, 0)
        else b:SetPoint("LEFT", page.mixButtons[i - 1], "RIGHT", 2, 0) end
        b:SetScript("OnClick", function(self) if self.entry then self.entry.click() end end)
        b:SetScript("OnEnter", function(self)
            if not self.entry then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            self.entry.tip(GameTooltip)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        page.mixButtons[i] = b
    end
    -- Line 2: Shield Lightning / Water / Off, and hits on you a minute.
    page.shieldButtons = buildSwitch(bar, {
        { id = "lightning", label = "Lightning", width = 62, tip = function(tt) T.ShieldTooltip(tt, "lightning") end },
        { id = "water", label = "Water", width = 48, tip = function(tt) T.ShieldTooltip(tt, "water") end },
        { id = "off", label = "Off", width = 34, tip = function(tt) T.ShieldTooltip(tt, "off") end },
    }, function(id) T.SetShield(id) end)
    page.shieldButtons.lightning:SetPoint("BOTTOMLEFT", 0, 2)
    -- Water stays hoverable when greyed out (no talent), to say why.
    for _, b in ipairs(page.shieldButtons) do
        if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
    end
    page.hits = W.StatSlider(bar, width - 152, {
        label = "Hits on you", min = 0, max = ns.Rotation.HITS_MAX, step = 1, compact = true,
        labelWidth = 66, valueWidth = 40,
        format = function(v) return ns.fmt(v) .. "/min" end,
        onChange = function(v)
            ns.Rotation.SetHitsPerMin(v)
            if T.page then T.Update(T.page) end
        end,
        tooltip = function(tt) T.HitsTooltip(tt) end,
    })
    page.hits:SetPoint("BOTTOMRIGHT", 0, 1)
    bar:SetPoint("TOPLEFT", page.list.frame, "BOTTOMLEFT", 0, -2)
    bar:Hide()
end

function T.Build(page)
    local width = ns.UI.CONTENT_W
    T.page = page
    T.add = T.add or ns.SimMath.Empty()
    buildItemBox(page, width)
    buildSliders(page, -58, 368)

    -- "2. See what changes": one button per view.
    local x, right = 308, width - 308
    page.viewButtons = {}
    local bw = (right - (#VIEWS - 1) * 4) / #VIEWS
    for i, v in ipairs(VIEWS) do
        local b = W.Button(page, v.label, bw)
        b:SetPoint("TOPLEFT", x + (i - 1) * (bw + 4), -58)
        b:SetScript("OnClick", function() T.SetView(v.id) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(v.label, 1, 1, 1)
            GameTooltip:AddLine(v.note, 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        page.viewButtons[v.id] = b
    end

    page.list = W.List(page, right, 312, {
        { title = "Now", width = 54 }, { title = "With it", width = 54 }, { title = "Change", width = 56 },
    })
    page.list.frame:SetPoint("TOPLEFT", x, -86)
    page.listX = x
    buildMixBar(page, x, right)

    page.metric = W.Button(page, "", 150)
    page.metric:SetPoint("BOTTOMRIGHT", 0, 0)
    page.metric:SetScript("OnClick", function()
        T.metric = T.metric % #METRICS + 1
        T.Update(page)
    end)
    -- One grey line under the list: what "Now" means (buffs, enemy) and a
    -- hint for the view. Hover it for the buff details. (It used to be two
    -- rows on top of every list.)
    local hot = CreateFrame("Frame", nil, page)
    hot:SetPoint("TOPLEFT", page.list.frame, "BOTTOMLEFT", 0, -2)
    hot:SetPoint("RIGHT", 0, 0)
    hot:SetHeight(18)
    hot:EnableMouse(true)
    hot:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        T.BuffTooltip(GameTooltip, T.buffInfo)
        GameTooltip:AddLine(" ")
        T.TargetTooltip(GameTooltip)
        local kind, armor, def = ns.Rotation.ArmorFlag({ target = ns.db().simTarget or "same" })
        if kind and ns.Rotation.Style().id ~= "resto" then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(("Enemy armor: you set %s%%, the default for your level is %s%%."):format(f(armor, 1), f(def, 1)),
                1, kind == "far" and 0.25 or 0.5, kind == "far" and 0.25 or 0, true)
            if kind == "far" then GameTooltip:AddLine("That's far from real mobs, so melee DPS can be wrong. Change it on the DPS view (Enemy armor row).", 1, 0.25, 0.25, true) end
        end
        GameTooltip:Show()
    end)
    hot:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.noteHot = hot
    page.note = W.OneLine(W.Text(page, "GameFontHighlightSmall", nil, "LEFT"))
    page.note:SetTextColor(0.78, 0.8, 0.83)
    page.keepNote = true   -- this one stays: it says what "Now" means
    page.note:SetPoint("BOTTOMLEFT", page.list.frame, "BOTTOMLEFT", 0, -20)
    page.note:SetPoint("RIGHT", 0, 0)
    -- The saved test set comes back a moment after the page is built.
    C_Timer.After(1, function() T.RestoreSet() end)
end

-- The window got more room (right / bottom edge): the top bar and the
-- list on the right stretch; the stats box on the left stays as it is.
function T.Resize(page, w, h)
    local width = ns.UI.CONTENT_W + w
    page.itemBox:SetWidth(width)
    T.FitFightRow(page)
    local right = width - page.listX
    page.extraH = h
    page.list:Resize(right, page.list.baseH + h - (page.mixShown and T.MIX_H or 0))
    page.mixBar:SetWidth(right)
    page.hits:SetWidth(right - 152)
    local bw = (right - (#VIEWS - 1) * 4) / #VIEWS
    for i, v in ipairs(VIEWS) do
        local b = page.viewButtons[v.id]
        b:SetWidth(bw)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", page.listX + (i - 1) * (bw + 4), -58)
    end
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------

-- The test set: one test item per slot.
-- T.set[slot] = { link, new (its stats), loc (where it's worn), slots
-- (where it fits), notes (effects the addon can't count) }.
-- T.setInfo = the set added up (see SimMath.SetDelta).

-- Saved per character, so /reload and logging out keep it.
local function savedSet()
    local db = ns.db()
    db.simTestSet = db.simTestSet or {}
    local key = (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
    db.simTestSet[key] = db.simTestSet[key] or {}
    return db.simTestSet[key]
end

local function saveSet()
    local s = savedSet()
    for k in pairs(s) do s[k] = nil end
    for slot, e in pairs(T.set) do s[slot] = e.link end
end

local function itemId(link) return link and tonumber(link:match("item:(%d+)")) end

-- What you wear in a slot: stats, link, and where it's worn.
local function worn(slot)
    local st, link = ns.Profile.ItemStats("player", slot)
    local loc = link and select(2, ns.SimMath.SlotsFor(link))
    return st or {}, link, loc
end

function T.Clear()
    T.set = {}
    T.setError = nil
    saveSet()
    T.ApplySet()
end

function T.RemoveSlot(slot)
    T.set[slot] = nil
    T.setError = nil
    saveSet()
    T.ApplySet()
end

-- Rings, trinkets and one-hand weapons: move to the other slot of the
-- pair (swaps if the other one has a test item too).
function T.MoveSlot(slot)
    local e = T.set[slot]
    if not (e and e.slots and #e.slots > 1) then return end
    local other = e.slots[1] == slot and e.slots[2] or e.slots[1]
    T.set[slot], T.set[other] = T.set[other], e
    saveSet()
    T.ApplySet()
end

-- Reads an item link and puts it in the test set. The game may not have
-- the item loaded yet (an item you've never seen), so it asks and tries
-- again. slot = where it was dropped (nil = pick the slot for you).
function T.LoadItem(link, tries, slot)
    tries = tries or 6
    local new, loaded = ns.Profile.LinkStats(link)
    if not loaded and tries > 0 then
        local id = itemId(link)
        if id and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        C_Timer.After(0.3, function() T.LoadItem(link, tries - 1, slot) end)
        return
    end
    local S = ns.SimMath
    local slots, loc = S.SlotsFor(link)
    new.name = link:match("%[(.-)%]")
    T.setError = nil
    if not slots then
        T.setError = (new.name or "That item") .. " can't be worn, so there's nothing to test."
        if T.page then T.Update(T.page) end
        return
    end
    -- Which slot: where you dropped it if it fits there, else the first
    -- slot of the pair with no test item yet, else the first one.
    local pick
    for _, s in ipairs(slots) do if s == slot then pick = s end end
    if not pick then
        for _, s in ipairs(slots) do
            if not pick and not T.set[s] then pick = s end
        end
        pick = pick or slots[1]
    end
    -- You can't wear a two-hander and something in the off hand.
    if pick == 16 and S.IsTwoHand(loc) and T.set[17] then
        T.setError = "Two-hand weapon: the off hand test item came out."
        T.set[17] = nil
    elseif pick == 17 and T.set[16] and S.IsTwoHand(T.set[16].loc) then
        T.setError = "Off hand: the two-hand test weapon came out."
        T.set[16] = nil
    end
    local lines = ns.Profile.LinesOf and ns.Profile.LinesOf(C_TooltipInfo and C_TooltipInfo.GetHyperlink
        and ns.try(C_TooltipInfo.GetHyperlink, link)) or {}
    T.set[pick] = { link = link, new = new, loc = loc, slots = slots, notes = S.UncountedLines(lines) }
    saveSet()
    T.ApplySet()
end

-- Adds up the whole set and sets the sliders (like one item did before).
function T.ApplySet()
    T.set = T.set or {}
    T.setInfo = ns.SimMath.SetDelta(T.set, worn)
    T.add = T.setInfo.add
    if T.page then T.Update(T.page) end
end

-- The weapon the math uses: the test Main Hand weapon, or nil (yours).
function T.SetWeapon() return T.setInfo and T.setInfo.weapon end

function T.SetCount()
    local n = 0
    for _ in pairs(T.set or {}) do n = n + 1 end
    return n
end

-- After a /reload: put the saved set back (the game may need a moment
-- to load the items, LoadItem waits for them).
function T.RestoreSet()
    local saved = {}
    for slot, link in pairs(savedSet()) do saved[slot] = link end
    for slot, link in pairs(saved) do
        if type(slot) == "number" and type(link) == "string" then T.LoadItem(link, nil, slot) end
    end
end

-- Your own gear changed: what the test items replace changed too.
ns.on("PLAYER_EQUIPMENT_CHANGED", function()
    if T.set and next(T.set) then T.ApplySet() end
end)

local STAT_NAMES = {
    { "str", "Strength" }, { "agi", "Agility" }, { "int", "Intellect" }, { "spi", "Spirit" },
    { "ap", "Attack power" }, { "sp", "Spell power" }, { "heal", "Healing" },
    { "crit", "Crit", "%" }, { "hit", "Hit", "%" },
}

-- Stat lines for one item (or the whole set): "+14 Strength".
local function statLines(tt, add, other)
    local any = false
    for _, st in ipairs(STAT_NAMES) do
        local v = add and add[st[1]] or 0
        -- Spell power lines also move Healing: show Healing only if it's different.
        if st[1] == "heal" and math.abs(v - (add.sp or 0)) < 0.005 then v = 0 end
        if math.abs(v) >= 0.005 then
            any = true
            local col = v > 0 and W.GREEN or { 1, 0.29, 0.23 }
            tt:AddDoubleLine("   " .. st[2], (v > 0 and "+" or "") .. f(v, st[3] and 1 or 0) .. (st[3] or ""),
                0.91, 0.89, 0.78, col[1], col[2], col[3])
        end
    end
    for _, o in ipairs(other or {}) do any = true; tt:AddLine("   " .. o, 0.91, 0.89, 0.78) end
    if not any then tt:AddLine("   No stat changes.", 0.6, 0.6, 0.6) end
end

local UNCOUNTED_WHY = "The addon reads plain stats from the tooltip. It can't tell how often a proc happens, how big it is, or how you'd use a Use: effect, and it doesn't go online or keep an item database. So this item may be worth more than the numbers show."

local function uncountedLines(tt, notes)
    if not notes or #notes == 0 then return end
    tt:AddLine(" ")
    tt:AddLine("Not counted (the addon can't work these out):", 1, 0.54, 0.24)
    for _, n in ipairs(notes) do
        tt:AddLine("   " .. n.text .. (n.kind == "set" and " (set bonus)" or ""), 0.91, 0.89, 0.78, true)
    end
    tt:AddLine(UNCOUNTED_WHY, 0.6, 0.6, 0.6, true)
end

-- Hovering one slot button in the test set row.
function T.SlotTooltip(tt, slot)
    local S = ns.SimMath
    local name = S.SLOT_NAMES[slot] or "?"
    local e = T.set and T.set[slot]
    local info = T.setInfo or { per = {}, off = {}, blocked = {} }
    local _, wornLink = worn(slot)
    if e then
        if tt.SetHyperlink then pcall(tt.SetHyperlink, tt, e.link) end
        tt:AddLine(" ")
        tt:AddLine("Instead of your " .. name .. ": " .. (wornLink or "(empty)"), 1, 0.82, 0, true)
        if itemId(e.link) and itemId(e.link) == itemId(wornLink) then
            tt:AddLine("You already wear this item, so nothing changes.", 0.6, 0.6, 0.6, true)
        elseif info.blocked[slot] then
            tt:AddLine("Not counted: you wear a two-hand weapon. A shield or off hand item needs a one-hand weapon, so put one in the test set's Main Hand too.", 1, 0.54, 0.24, true)
        else
            local per = info.per[slot]
            statLines(tt, per and per.add, per and per.other)
            if slot == 16 and info.weapon then
                tt:AddDoubleLine("   Weapon", ("%s - %s @ %s"):format(f(info.weapon.min), f(info.weapon.max), f(info.weapon.speed or 0, 2)),
                    0.91, 0.89, 0.78, 1, 1, 1)
            end
        end
        uncountedLines(tt, e.notes)
        tt:AddLine(" ")
        tt:AddLine("Click: take it out of the test set.", 0.6, 0.6, 0.6)
        if e.slots and #e.slots > 1 then
            local other = e.slots[1] == slot and e.slots[2] or e.slots[1]
            tt:AddLine("Right-click: move it to " .. (S.SLOT_NAMES[other] or "the other slot") .. ".", 0.6, 0.6, 0.6)
        end
    elseif info.off[slot] then
        tt:AddLine(name .. ": comes off", 1, 0.54, 0.24)
        tt:AddLine("The two-hand test weapon takes " .. (wornLink or "it") .. " off, so its stats leave the test numbers.", 0.91, 0.89, 0.78, true)
        local per = info.per[slot]
        if per then statLines(tt, per.add, per.other) end
    else
        tt:AddLine(name, 1, 1, 1)
        tt:AddLine("You wear: " .. (wornLink or "(empty)"), 0.91, 0.89, 0.78, true)
        tt:AddLine("Shift-click an item (bags, chat, loot lists), or drop one here, to test it in this slot.", 1, 0.82, 0, true)
    end
end

-- Hovering the summary: the whole set added up.
function T.SetTooltip(tt)
    local n = T.SetCount()
    tt:AddLine("Test set", 1, 1, 1)
    if n == 0 then
        tt:AddLine("Shift-click items while the Stat Lab is open (bags, chat, loot lists), or drop them on a slot. You can test a whole set at once: every view and the 100-fight sim use all of it.", 1, 0.82, 0, true)
        return
    end
    tt:AddLine(("%d test item%s instead of what you wear:"):format(n, n == 1 and "" or "s"), 1, 0.82, 0)
    local info = T.setInfo or {}
    statLines(tt, info.add or {}, info.other)
    if info.weapon then
        tt:AddDoubleLine("   Main hand weapon", ("%s - %s @ %s"):format(f(info.weapon.min), f(info.weapon.max), f(info.weapon.speed or 0, 2)),
            0.91, 0.89, 0.78, 1, 1, 1)
    end
    local notes = {}
    for _, slot in ipairs(ns.SimMath.SET_ORDER) do
        local e = T.set[slot]
        for _, nt in ipairs(e and e.notes or {}) do notes[#notes + 1] = nt end
    end
    uncountedLines(tt, notes)
    tt:AddLine(" ")
    tt:AddLine("The sliders show the set added up. You can still move them on top.", 0.6, 0.6, 0.6, true)
end

-- In a stat row's tooltip: which test items move this stat.
local SOURCE_KEY = { str = "str", agi = "agi", int = "int", spi = "spi", ap = "ap", sp = "sp", heal = "heal",
                     crit = "crit", hit = "hit", mana = "int" }
function T.TestSources(tt, src)
    local k = SOURCE_KEY[src]
    local info = T.setInfo
    if not (k and info and T.SetCount() > 0) then return end
    local lines, sum = {}, 0
    for _, slot in ipairs(ns.SimMath.SET_ORDER) do
        local per = info.per[slot]
        local v = per and per.add[k] or 0
        if math.abs(v) >= 0.005 then
            local e = T.set[slot]
            local nm = e and (e.new.name or "?") or ((ns.SimMath.SLOT_NAMES[slot] or "?") .. " (comes off)")
            lines[#lines + 1] = { nm, v }
            sum = sum + v
        end
    end
    if #lines == 0 then return end
    tt:AddLine(" ")
    tt:AddLine(src == "mana" and "Test set (Intellect)" or "Test set", 0.12, 1, 0)
    for _, l in ipairs(lines) do
        local col = l[2] > 0 and W.GREEN or { 1, 0.29, 0.23 }
        tt:AddDoubleLine("   " .. l[1], (l[2] > 0 and "+" or "") .. f(l[2], (k == "crit" or k == "hit") and 1 or 0), 0.91, 0.89, 0.78, col[1], col[2], col[3])
    end
    if #lines > 1 then tt:AddDoubleLine("   Total", (sum > 0 and "+" or "") .. f(sum, (k == "crit" or k == "hit") and 1 or 0), 1, 0.82, 0, 1, 1, 1) end
end

-- Shift-clicking an item anywhere in the game while the Stat Lab is open.
-- Both of these game functions run on a shift-click; the time check stops
-- one click from loading the item twice.
local lastLink, lastTime = nil, 0
local function onLinkClick(link)
    if type(link) ~= "string" or not link:find("|Hitem:") then return end
    if not (ns.UI.IsShowing and ns.UI.IsShowing("simlab")) then return end
    local now = GetTime and GetTime() or 0
    if link == lastLink and now - lastTime < 0.3 then return end
    lastLink, lastTime = link, now
    T.LoadItem(link)
end

if hooksecurefunc then
    if HandleModifiedItemClick then
        hooksecurefunc("HandleModifiedItemClick", function(link)
            if (IsModifiedClick and IsModifiedClick("CHATLINK")) or (IsShiftKeyDown and IsShiftKeyDown()) then
                onLinkClick(link)
            end
        end)
    end
    if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", onLinkClick) end
end

---------------------------------------------------------------------------
-- Update
---------------------------------------------------------------------------

-- Buffs: "With buffs" (what the game shows right now) or "Gear only"
-- (buffs like Arcane Intellect, food, world buffs and campfires taken out).
-- a third choice, "Buff kit" = gear only plus the raid and
-- dungeon buffs you switch on (left box, Buffs).
function T.BuffMode()
    local m = ns.db().simBuffs
    return (m == "gear" or m == "kit") and m or "with"
end
-- Gear only AND Buff kit take the buffs on you out first.
function T.GearOnly() return T.BuffMode() ~= "with" end

function T.SetTarget(id)
    ns.db().simTarget = (id == "boss") and "boss" or "same"
    if T.page then
        T.FightRange(T.page)
        T.Update(T.page)
    end
end

function T.ToggleTarget()
    T.SetTarget(ns.db().simTarget == "boss" and "same" or "boss")
end

-- id = the button hovered ("same" / "boss"), nil = what's picked now.
function T.TargetTooltip(tt, id)
    local boss = (id or ns.db().simTarget) == "boss"
    tt:AddLine("Enemy: " .. (boss and "Raid boss (+3 levels)" or "Same level mob"), 1, 1, 1)
    if boss then
        tt:AddLine("Bosses are 3 levels higher than you, so you miss them more and the hit cap is higher. You aren't the tank, so it starts with 0 hits on you (Lightning Shield does nothing). Fights: 30 sec to 5 min.", 1, 0.82, 0, true)
    else
        tt:AddLine("A mob your level. It hits you (Lightning Shield balls, Water Shield globes). Fights: 10 sec to 1 min.", 1, 0.82, 0, true)
    end
    tt:AddLine("Changes every number in the Stat Lab (Now and Try), not other tabs.", 0.91, 0.89, 0.78, true)
    W.AddNote(tt, "Miss chances: melee 5% (same level) / 9% (boss), spells 3% / 16% you can remove, plus 1% that always misses.")
end

function T.SetBuffs(mode)
    ns.db().simBuffs = (mode == "gear" or mode == "kit") and mode or "with"
    -- The kit's switches are in the left box: show them.
    -- On me now shows the buffs on you there (v1.0.6).
    if mode == "kit" or mode == "with" then ns.db().simLeftMode = "buffs" end
    if T.page then T.Update(T.page) end
end

function T.ToggleBuffs()
    local nextMode = { with = "gear", gear = "kit", kit = "with" }
    T.SetBuffs(nextMode[T.BuffMode()])
end

-- Shield switch: Lightning / Water / Off.
function T.SetShield(id)
    ns.db().simShield = id
    if T.page then T.Update(T.page) end
end

function T.ShieldTooltip(tt, id)
    local names = { lightning = "Lightning Shield", water = "Water Shield", off = "No shield" }
    tt:AddLine("Shield: " .. names[id], 1, 1, 1)
    if id == "lightning" then
        tt:AddLine("Damage each time something hits you: one ball per hit (the Hits on you slider). No hits, no damage.", 1, 0.82, 0, true)
    elseif id == "water" then
        tt:AddLine("No damage. Mana back each time you're hit, or when one of your SPELLS crits (the game's text says spells), one globe every few seconds. More mana means longer fights.", 1, 0.82, 0, true)
        if T.page and not ns.Rotation.HasWaterShield(T.lastQ) then
            tt:AddLine("You don't have the Water Shield talent (Restoration). Try it on the Talents list on the left.", 1, 0.5, 0, true)
        end
    else
        tt:AddLine("No shield in your mix: no damage, no mana back, and no mana spent on it.", 1, 0.82, 0, true)
    end
    tt:AddLine("Only one Elemental Shield can be on you at a time.", 0.91, 0.89, 0.78, true)
end

function T.HitsTooltip(tt)
    local boss = ns.Rotation.Enemy() == "boss"
    tt:AddLine("Hits on you per minute", 1, 1, 1)
    tt:AddLine("How often the enemy hits YOU. Each hit pops one Lightning Shield ball, can give a Water Shield globe, and a dodge or parry can reset Stormstrike (Improved Stormstrike).", 1, 0.82, 0, true)
    tt:AddLine(boss and "Raid boss: starts at 0, because the tank takes the hits. Raise it for a fight where you get hit (cleaves, adds)."
        or ("Same level mob: starts at its swing speed (one hit every %s sec = %s a min, change it in Settings). Lower it when you kill mobs before they reach you."):format(
            ns.fmt(ns.SpellMath.EnemySwing(), 1), ns.fmt(60 / ns.SpellMath.EnemySwing())), 0.91, 0.89, 0.78, true)
    tt:AddLine("Each enemy keeps its own number.", 0.6, 0.6, 0.6, true)
end

-- Your real talents, for taking buffs out (or putting kit buffs in).
function T.RealOpts()
    local S = ns.SimMath
    return { mentalDex = S.Talent("MD").real or 0, mentalQuick = S.Talent("MQ").real or 0 }
end

-- Your real character for the "Now" column. Returns the profile and info
-- about the buffs: { gear = bool, used = stat buffs, list = all buffs, why }.
function T.Baseline()
    local db = ns.db()
    local S = ns.SimMath
    local p = ns.Profile.Player()
    -- Same target as "Try" (Stat Lab apply sets it too), so a boss target
    -- doesn't make every spell look 10% worse with no changes.
    p.target = db.simTarget or "same"
    local mode = T.BuffMode()
    local info = { gear = mode ~= "with", mode = mode, used = {}, list = {}, why = {} }
    if not ns.BuffMath then return p, info end
    local removal, list, used = ns.BuffMath.Removal(p)
    info.list, info.used = list, used
    local real = T.RealOpts()
    if info.gear and next(removal) then
        -- Take the buff stats out with the same rules as the sliders, and
        -- your REAL talents (so Mental Quickness etc. lose the right amount).
        local g, why = S.Apply(p, removal, real)
        g.source, g.talentPoints = p.source, p.talentPoints
        info.why = why
        p = g
    end
    if mode == "kit" then
        -- Buff kit: your gear, plus the kit buffs that are switched on.
        local add, kitUsed = ns.BuffMath.KitAdd(p, ns.Rotation.Style().id)
        info.kit = kitUsed
        if next(add) then
            local g, why = S.Apply(p, add, real)
            g.source, g.talentPoints = p.source, p.talentPoints
            info.kitWhy = why
            p = g
        end
    end
    return p, info
end

-- Tooltip for the buff button and the buff row.
function T.BuffTooltip(tt, info, mode)
    info = info or { used = {}, list = {}, why = {} }
    mode = mode or info.mode or (info.gear and "gear" or "with")
    if mode == "kit" then return T.KitTooltip(tt, info) end
    local gear = mode == "gear"
    tt:AddLine(gear and "Gear only" or "On me now", 1, 1, 1)
    if gear then
        tt:AddLine("\"Now\" is your gear and talents only. Buffs you have on right now are taken out, so your numbers don't change when a buff runs out.", 1, 0.82, 0, true)
    else
        tt:AddLine("\"Now\" is exactly what the game shows right now, buffs included. The fight sim keeps a copy of your stats from when you press Run, so a buff that runs out doesn't change the next run.", 1, 0.82, 0, true)
    end
    tt:AddLine(" ")
    if #info.used == 0 then
        tt:AddLine("No buff on you changes your stats right now.", 0.6, 0.6, 0.6, true)
    else
        tt:AddLine(gear and "Taken out" or "Buffs counted in your stats", 1, 0.82, 0)
        for _, b in ipairs(info.used) do
            if b.camp and #b.camp > 0 then
                -- The camp buff: one line per camp object it holds.
                tt:AddLine("   " .. b.name, 0.91, 0.89, 0.78)
                for _, pc in ipairs(b.camp) do
                    local d = ns.BuffMath.Describe(pc)
                    tt:AddDoubleLine("      " .. pc.name, d ~= "" and d or "no stats for damage", 0.91, 0.89, 0.78, 1, 1, 1)
                end
            else
                tt:AddDoubleLine("   " .. b.name, ns.BuffMath.Describe(b), 0.91, 0.89, 0.78, 1, 1, 1)
            end
        end
        if gear and info.gear and #info.why > 0 then
            tt:AddLine(" ")
            tt:AddLine("What that takes away", 1, 0.82, 0)
            for _, l in ipairs(info.why) do tt:AddLine(l, 0.91, 0.89, 0.78, true) end
        end
    end
    local other = {}
    for _, b in ipairs(info.list) do if not b.stats then other[#other + 1] = b.name end end
    if #other > 0 then
        tt:AddLine(" ")
        tt:AddLine("No stats found in: " .. table.concat(other, ", "), 0.6, 0.6, 0.6, true)
    end
    tt:AddLine(" ")
    tt:AddLine("Your buff kit switches are kept, but not used while this is picked. They come back when you pick Buff kit.", 0.91, 0.89, 0.78, true)
    W.AddNote(tt, "Stats are read from each buff's text.")
end

-- One line under the list that says what "Now" means (it used to be two
-- rows on top of every list). Hover the line for the details.
function T.ContextText(info, p)
    local bits = {}
    if info and info.mode == "kit" then
        local n = #(info.kit or {})
        bits[#bits + 1] = ("Now = gear + buff kit (%d buff%s)"):format(n, n == 1 and "" or "s")
    elseif info and info.gear then
        local n = #info.used
        bits[#bits + 1] = n > 0 and ("Now = gear only, %d buff%s taken out"):format(n, n == 1 and "" or "s") or "Now = gear only"
    else
        bits[#bits + 1] = ("Now = with your buffs (%d)"):format(info and #info.used or 0)
    end
    bits[#bits + 1] = (p and p.target == "boss") and "vs raid boss" or "vs same level"
    if T.setup then bits[#bits + 1] = T.setup.short end
    -- Your own enemy armor number: say so where every view shows it (v1.0.6).
    local kind, armor, def = nil, nil, nil
    if ns.Rotation.Style().id ~= "resto" then kind, armor, def = ns.Rotation.ArmorFlag(p) end
    if kind == "far" then
        table.insert(bits, 1, ("|cffff4040Armor %s%% (default %s%%): DPS may be wrong|r"):format(f(armor, 1), f(def, 1)))
    elseif kind then
        table.insert(bits, 1, ("|cffff8000Armor %s%% (yours)|r"):format(f(armor, 1)))
    end
    return table.concat(bits, ", ")
end

local function change(now, try, decimals)
    if not now or not try then return "", nil end
    local d = try - now
    if math.abs(d) < 0.0005 then return "-", W.GREY end
    local col = d > 0 and W.GREEN or { 1, 0.29, 0.23 }
    if now ~= 0 then
        local pct = d / now * 100
        if math.abs(pct) < 0.05 then return (d > 0 and "+" or "-") .. "0.1%", col end  -- tiny, but not zero
        return (d > 0 and "+" or "") .. f(pct, 1) .. "%", col
    end
    return (d > 0 and "+" or "") .. f(d, decimals), col
end

local function addWhy(tt, why)
    if #why == 0 then return end
    tt:AddLine(" ")
    tt:AddLine("Where the change comes from", 1, 0.82, 0)
    for _, l in ipairs(why) do tt:AddLine(l, 0.91, 0.89, 0.78, true) end
end

local function updateItemBox(page)
    local info = T.setInfo or { per = {}, off = {}, blocked = {} }
    local noteCount = 0
    for slot, b in pairs(page.slotButtons) do
        local e = T.set[slot]
        local icon, border, alpha, grey = nil, { 0.23, 0.25, 0.29 }, 0.55, true
        if e then
            local id = itemId(e.link)
            icon = id and C_Item and C_Item.GetItemIconByID and ns.try(C_Item.GetItemIconByID, id) or 134400
            border, alpha, grey = info.blocked[slot] and { 1, 0.54, 0.24 } or { 0.24, 0.86, 0.35 }, 1, false
            noteCount = noteCount + #(e.notes or {})
        else
            icon = ns.try(GetInventoryItemTexture, "player", slot)
            if info.off[slot] then border, alpha = { 1, 0.54, 0.24 }, 0.35 end
        end
        b.icon:SetTexture(icon or EMPTY_SLOT)
        if b.icon.SetDesaturated then b.icon:SetDesaturated(grey) end
        b.icon:SetAlpha(alpha)
        b.border:SetColorTexture(border[1], border[2], border[3], 1)
        b.mark:SetShown(e ~= nil and #(e.notes or {}) > 0)
        b.dot:SetShown(e ~= nil and e.slots ~= nil and #e.slots > 1)
    end
    local n = T.SetCount()
    local txt
    if T.setError then
        txt = "|cffff8a3d" .. T.setError .. "|r"
    elseif n == 0 then
        txt = "Shift-click items (bags, chat, loot lists) or drop them on a slot."
    else
        local bits = {}
        for _, st in ipairs({ { "str", "Str" }, { "agi", "Agi" }, { "int", "Int" }, { "sp", "SP" }, { "ap", "AP" } }) do
            local v = info.add and info.add[st[1]] or 0
            if math.abs(v) >= 0.5 then bits[#bits + 1] = st[2] .. " " .. (v > 0 and "+" or "") .. f(v) end
        end
        if info.weapon then bits[#bits + 1] = "new weapon" end
        txt = ("|cff3ddc5a%d test item%s|r"):format(n, n == 1 and "" or "s")
        if #bits > 0 then txt = txt .. ": " .. table.concat(bits, ", ") end
        if noteCount > 0 then txt = txt .. (" |cffff8a3d(%d not counted)|r"):format(noteCount) end
    end
    -- The answer first: does the change help? (T.answer, set in T.Update.)
    if T.answer and not T.setError then
        local a = T.answer
        local d = a.with - a.now
        local word = d > 0.05 and "|cff3ddc5aworth it|r" or d < -0.05 and "|cffff8a3dworse|r" or "no change"
        local sign = d >= 0 and "+" or ""
        local head = ("%s %s%s %s"):format(word, sign, f(d, 1), a.unit)
        txt = n > 0 and (head .. " · " .. txt) or ("Your changes: " .. head)
    end
    page.setSummary:SetText(txt)
end

---------------------------------------------------------------------------
-- View: Spells
---------------------------------------------------------------------------

local function spellRows(p, q, why, metric)
    local rows = {}
    local dec = metric.decimals
    for _, key in ipairs(SPELL_KEYS) do
        local spell = ns.RANKS_BY_KEY[key]
        local rank = spell and ns.SpellData.Best(key, p.level)
        if rank then
            local a, b = calc(spell, rank, p), calc(spell, rank, q)
            local field = spell.kind == "heal" and metric.heal or metric.dmg
            local va, vb = a and a[field], b and b[field]
            local ch, chCol = change(va, vb, dec)
            rows[#rows + 1] = {
                icon = rank.icon, name = spell.name,
                sub = "Rank " .. rank.rank .. (spell.kind == "heal" and " · healing" or ""),
                cols = { va and f(va, dec) or "?", vb and f(vb, dec) or "?", ch },
                colColors = { W.GREY, W.WHITE, chCol },
                tooltip = function(tt)
                    tt:AddDoubleLine(spell.name, "Rank " .. rank.rank, 1, 1, 1, 0.6, 0.6, 0.6)
                    if not (a and b) then
                        tt:AddLine("The addon couldn't read this spell's numbers from the game.", 1, 0.3, 0.2, true)
                        return
                    end
                    tt:AddDoubleLine("Now", f(a.expected, 1) .. (spell.kind == "heal" and " healing" or " damage") .. " per cast",
                        1, 0.82, 0, 1, 1, 1)
                    tt:AddDoubleLine("With the changes", f(b.expected, 1) .. " per cast", 1, 0.82, 0, 0.12, 1, 0)
                    if spell.kind == "spell" then
                        tt:AddLine(" ")
                        tt:AddLine("The math with the changes", 1, 0.82, 0)
                        W.AddMath(tt, ns.SpellMath.Explain(spell, rank, b))
                    end
                    addWhy(tt, why)
                    W.AddNote(tt, "Spell numbers come from the game's tooltip. Stats turn into crit, mana and attack power with the standard Shaman rules.")
                end,
            }
        end
    end

    -- White hits with your main-hand weapon.
    local ma, mb = ns.SimMath.Melee(p), ns.SimMath.Melee(q)
    if ma or mb then
        local field = metric.melee
        local va, vb = field and ma and ma[field], field and mb and mb[field]
        local ch, chCol = change(va, vb, dec)
        local weaponIcon = ns.try(GetInventoryItemTexture, "player", 16)
        rows[#rows + 1] = {
            icon = weaponIcon, name = "Melee swing",
            sub = T.SetWeapon() and "With the test set's weapon" or "Main hand, no weapon buff",
            cols = { va and f(va, dec) or "-", vb and f(vb, dec) or "-", field and ch or "" },
            colColors = { W.GREY, W.WHITE, chCol },
            tooltip = function(tt)
                tt:AddLine("Melee swing", 1, 1, 1)
                tt:AddLine("One normal hit with your main-hand weapon, counting misses, dodges and crits.", 1, 0.82, 0, true)
                for _, pair in ipairs({ { "Now", ma }, { "With the changes", mb } }) do
                    local c = pair[2]
                    if c then
                        tt:AddLine(" ")
                        tt:AddLine(pair[1], 1, 0.82, 0)
                        W.AddMath(tt, {
                            ("%s average hit × %s crit × %s%% land = %s per swing"):format(f(c.avg, 1), f(c.critMult, 3), f(c.land * 100), f(c.expected, 1)),
                            { "DPS", f(c.dps, 1) },
                        })
                    end
                end
                addWhy(tt, why)
                W.AddNote(tt, "Weapon buffs are on the DPS view (and the Weapon Buffs tab). 14 attack power = 1 DPS, 5% miss, 5% dodge.")
            end,
        }
    end
    return rows
end

---------------------------------------------------------------------------
-- The weapon buff
---------------------------------------------------------------------------
-- the Stat Lab picked Rockbiter while the Weapon Buffs
-- tab picked Windfury, and "they should always agree". The Stat Lab used
-- to rank the buffs on their own, with no totem. Now it asks the Weapon
-- Buffs tab's math (Setup.BestSetup: the buff AND its Air/Fire totem,
-- Strength of Earth down, Stormstrike, Maelstrom, Flurry) and uses that.
-- The old "Buffs" view is gone: it was a weaker copy of that tab.
--
-- You can also pick a buff yourself (no Rockbiter in a dungeon, for the
-- threat): one saved setting, db.weaponPick = nil (best), "WF", "RB", "FT"
-- or "FB". Each buff comes with its own best totem. Melee only.
T.WEAPON_ORDER = { "WF", "RB", "FT", "FB" }

-- The setup the Stat Lab uses for this style, and the Weapon Buffs math's
-- answer: returns setup (or nil), best (Setup.BestSetup result or nil).
function T.SetupFor(style)
    if not (style and style.id == "enh") then return nil, nil end
    local SU = ns.Setup
    if not (SU and SU.BestSetup) then return nil, nil end
    local best = SU.BestSetup(ns.Profile.Player())
    if not best then return nil, nil end
    local pick = ns.db().weaponPick
    local e = pick and best.byBuff[pick] or best.best
    return { buff = e.buff, totem = e.totem, short = e.short, name = e.name, dps = e.dps,
        picked = pick ~= nil and best.byBuff[pick] ~= nil, isBest = e.buff == best.best.buff }, best
end

-- Click: the next buff (Windfury, Rockbiter, Flametongue, Frostbrand),
-- then back to the best. Buffs you can't use are skipped.
function T.CycleWeapon()
    local _, best = T.SetupFor(ns.Rotation.Style())
    local db = ns.db()
    local list = {}
    for _, k in ipairs(T.WEAPON_ORDER) do if best and best.byBuff[k] then list[#list + 1] = k end end
    local now = db.weaponPick
    local nextPick
    if not now then
        nextPick = list[1]
    else
        for i, k in ipairs(list) do if k == now then nextPick = list[i + 1] end end
    end
    db.weaponPick = nextPick   -- nil = back to the best
    if T.page then T.Update(T.page) end
end

-- The button's text: "Best: Windfury", or the buff you picked (orange
-- when it isn't the best, so you see it at a glance).
function T.WeaponLabel(setup)
    if not setup then return "Weapon buff" end
    if not setup.picked then return "Best: " .. setup.name end
    return setup.isBest and setup.name or ("|cffff8000" .. setup.name .. "|r")
end

function T.WeaponTooltip(tt, setup, best)
    tt:AddLine("Weapon buff: " .. (setup and (setup.picked and setup.name or ("Best (" .. setup.name .. ")")) or "none"), 1, 1, 1)
    if not (setup and best) then
        tt:AddLine("No weapon buff to count yet (no weapon, or none learned).", 0.6, 0.6, 0.6, true)
        return
    end
    tt:AddLine(("Counted everywhere in the Stat Lab (DPS, Weights, Stats, the fight sim): %s."):format(setup.short), 1, 0.82, 0, true)
    tt:AddLine("Best = what the Weapon Buffs tab picks for you: each buff with its best totem, Strength of Earth down. Click to pick one yourself (for example no Rockbiter in a dungeon, for the threat): Windfury, Rockbiter, Flametongue, Frostbrand, then back to the best.", 0.91, 0.89, 0.78, true)
    tt:AddLine(" ")
    tt:AddLine("DPS each one adds (Weapon Buffs math)", 1, 0.82, 0)
    for _, k in ipairs(best.order) do
        local e = best.byBuff[k]
        local mark = (k == best.best.buff) and "  (best)" or ""
        local on = k == setup.buff
        tt:AddDoubleLine((on and "> " or "   ") .. e.short .. mark, "+" .. f(e.dps, 1),
            on and 0.12 or 0.91, on and 1 or 0.89, on and 0 or 0.78, 1, 1, 1)
    end
    if setup.picked and not setup.isBest then
        tt:AddLine(("You picked %s: %s DPS less than the best, by the Weapon Buffs math."):format(setup.name,
            f(best.best.dps - setup.dps, 1)), 1, 0.5, 0, true)
    end
    if setup.totem == "FTT" then
        tt:AddLine("Flametongue Totem is a Fire totem, so Searing Totem isn't in your mix with it.", 0.6, 0.6, 0.6, true)
    end
    W.AddNote(tt, "The Weapon Buffs tab uses your real stats as they are now, so this pick doesn't change when you move a slider.")
end

---------------------------------------------------------------------------
-- View: Total (everything you do in a fight, added up)
---------------------------------------------------------------------------

local RED = { 1, 0.29, 0.23 }

-- "+0.4" / "-1.2" with a colour, for small numbers where % would mislead.
local function diff(now, try, decimals)
    if not now or not try then return "", nil end
    local d = try - now
    if math.abs(d) < 0.05 then return "-", W.GREY end
    return (d > 0 and "+" or "") .. f(d, decimals or 1), d > 0 and W.GREEN or RED
end

-- The "Talents" view: every talent the math knows about, with how much
-- your total goes up from it. "All pts" = with every point vs. with none,
-- the rest of your build as it is in the Stat Lab. Click a row to try a
-- point more.
local TREE_ICON = {
    Elemental = "Interface\\Icons\\Spell_Nature_Lightning",
    Enhancement = "Interface\\Icons\\Spell_Nature_LightningShield",
    Restoration = "Interface\\Icons\\Spell_Nature_MagicImmunity",
}
-- Talents the math uses that the text reader doesn't list as "mods".
local ALSO = { "Mental Dexterity", "Mental Quickness", "Flurry", "Water Shield" }

function T.TalentNames()
    local seen, out = {}, {}
    local function add(n) if n and not seen[n] then seen[n] = true; out[#out + 1] = n end end
    for _, n in ipairs(ns.TalentMods.TalentNames()) do add(n) end
    for _, n in ipairs(ALSO) do add(n) end
    return out
end

local function talentRows(p, q, why, opts)
    local Ro, S = ns.Rotation, ns.SimMath
    local style = Ro.Style()
    local function total(name, n)
        local o = S.TalentOptsWith(name, n)
        o.weapon = opts.weapon
        local qq = S.Apply(p, T.add, o)
        return Ro.Total(qq, { style = style, setup = T.setup }).total
    end
    local list = {}
    local level = UnitLevel and UnitLevel("player") or 60
    for _, name in ipairs(T.TalentNames()) do
        local info = S.AnyTalent(name)
        local data = ns.TALENT_DATA_BY_NAME and ns.TALENT_DATA_BY_NAME[name]
        local none, all = total(name, 0), total(name, info.max)
        local now = total(name, info.points)
        -- Too low a level for this talent's row (and no points in it):
        -- it goes to the bottom, tagged with the level it needs.
        local needLevel = S.TalentNeedLevel and S.TalentNeedLevel(name, level)
        if needLevel and (needLevel <= level or (info.real or 0) > 0 or info.points > 0) then needLevel = nil end
        list[#list + 1] = { name = name, info = info, data = data, worth = all - none, now = now, none = none, all = all, needLevel = needLevel }
    end
    table.sort(list, function(a, b)
        if (a.needLevel ~= nil) ~= (b.needLevel ~= nil) then return a.needLevel == nil end
        if a.needLevel and b.needLevel and a.needLevel ~= b.needLevel then return a.needLevel < b.needLevel end
        if math.abs(a.worth - b.worth) > 1e-6 then return a.worth > b.worth end
        return a.name < b.name
    end)
    local rows = {}
    rows[#rows + 1] = { header = ("%s · how much each talent adds to your %s"):format(style.name, style.unit) }
    local zeroHeader, laterHeader = false, false
    for _, e in ipairs(list) do
        local info, data = e.info, e.data
        if e.needLevel and not laterHeader then
            laterHeader, zeroHeader = true, true
            rows[#rows + 1] = { header = ("Not yet: needs a higher level (you're %d)"):format(level) }
        elseif math.abs(e.worth) < 0.05 and not zeroHeader then
            zeroHeader = true
            rows[#rows + 1] = { header = "No change to this mix (" .. style.short .. ")" }
        end
        local text = data and data.ranks[math.max(1, math.min(#data.ranks, info.points > 0 and info.points or 1))] or ns.Talents.Description(e.name, math.max(1, info.points))
        local ptsCol = info.changed and W.GREEN or (info.points > 0 and W.WHITE or W.GREY)
        local worthTxt = math.abs(e.worth) < 0.05 and "-" or ((e.worth > 0 and "+" or "") .. f(e.worth, 1))
        local per = info.max > 0 and e.worth / info.max or 0
        rows[#rows + 1] = {
            icon = TREE_ICON[data and data.tree or ""] or 134400, name = e.name,
            nameColor = info.points > 0 and W.WHITE or W.GREY,
            sub = (data and data.tree or "Talent") .. (info.changed and (" · |cff1eff00trying " .. info.points .. "|r, you have " .. (info.real or 0)) or "")
                .. (e.needLevel and (" · |cffff8000needs level " .. e.needLevel .. "|r") or ""),
            cols = { info.points .. "/" .. info.max, worthTxt, math.abs(per) < 0.05 and "-" or f(per, 1) },
            colColors = { ptsCol, math.abs(e.worth) < 0.05 and W.GREY or (e.worth > 0 and W.GREEN or RED), W.GREY },
            onClick = function()
                local n = info.points + 1
                if n > info.max then n = 0 end
                S.SetAnyTalent(e.name, n)
                T.Update(T.page)
            end,
            tooltip = function(tt)
                tt:AddLine(e.name, 1, 1, 1)
                if text then tt:AddLine(text, 1, 0.82, 0, true) end
                tt:AddLine(" ")
                if e.needLevel then
                    tt:AddLine(("You can put a point here from level %d (its row needs %d points above it in %s)."):format(
                        e.needLevel, S.POINTS_PER_ROW * ((S.TALENT_ROW[e.name] or 1) - 1), data and data.tree or "its tree"), 1, 0.5, 0, true)
                end
                tt:AddDoubleLine("Your character has", (info.real or 0) .. "/" .. info.max, 1, 0.82, 0, 1, 1, 1)
                tt:AddDoubleLine("The Stat Lab uses", info.points .. "/" .. info.max, 1, 0.82, 0, info.changed and 0.12 or 1, 1, info.changed and 0 or 1)
                tt:AddDoubleLine(("%s with 0 points"):format(style.unit), f(e.none, 1), 1, 0.82, 0, 1, 1, 1)
                tt:AddDoubleLine(("%s with all %d points"):format(style.unit, info.max), f(e.all, 1), 1, 0.82, 0, 1, 1, 1)
                if info.points > 0 and info.points < info.max then
                    tt:AddDoubleLine(("%s with %d points"):format(style.unit, info.points), f(e.now, 1), 1, 0.82, 0, 1, 1, 1)
                end
                if math.abs(e.worth) < 0.05 then
                    tt:AddLine("Doesn't change the " .. style.name .. " mix. It may still help another style, or do something the Stat Lab doesn't count (threat, defense, utility).", 0.6, 0.6, 0.6, true)
                end
                W.AddNote(tt, "Click: try one more point (back to 0 after max). \"Real\" on the left goes back to your own talents.")
            end,
        }
    end
    return rows
end

-- The switches in the bar under the DPS view (they used to be rows at the
-- bottom of the list). Each: { label, on, click, tip }.
function T.MixEntries(q, style)
    local Ro = ns.Rotation
    local list = {}
    local function upd() if T.page then T.Update(T.page) end end
    -- The weapon buff (melee only): the best setup, or the one you picked.
    if style.id == "enh" then
        local setup, best = T.SetupFor(style)
        list[#list + 1] = { label = T.WeaponLabel(setup), on = true, weapon = true,
            click = function() T.CycleWeapon() end,
            tip = function(tt) T.WeaponTooltip(tt, setup, best) end }
    end
    if style.id == "ele" then
        local clOn = Ro.UseChainLightning()
        list[#list + 1] = { label = "Chain Lightning", on = clOn,
            click = function() ns.db().simUseChainLightning = not clOn; upd() end,
            tip = function(tt)
                tt:AddLine("Chain Lightning in your mix: " .. (clOn and "on" or "off"), 1, 1, 1)
                tt:AddLine("On: Chain Lightning every time its cooldown is up, Lightning Bolt the rest of the time. With Lightning Mastery (Cooldowns on) its cooldown is gone, so it's cast all the time while that's up if it does more per second. Off: only Lightning Bolt, which costs much less mana.", 1, 0.82, 0, true)
                tt:AddLine(("Enemies: %d (Enemies button on the Spells tab, or Settings)."):format(ns.SpellMath.Enemies()), 0.91, 0.89, 0.78, true)
            end }
    end
    if style.id ~= "resto" then
        local on = ns.db().simUseFlameShock ~= false
        list[#list + 1] = { label = "Flame Shock", on = on,
            click = function() ns.db().simUseFlameShock = not on; upd() end,
            tip = function(tt)
                tt:AddLine("Flame Shock in your mix: " .. (on and "on" or "off"), 1, 1, 1)
                tt:AddLine("On: Flame Shock goes out once and again when it runs out; the other shock casts are Earth Shock. Off: only Earth Shock. Click to switch.", 1, 0.82, 0, true)
            end }
        local esOn = ns.db().simUseEarthShock ~= false
        list[#list + 1] = { label = "Earth Shock", on = esOn,
            click = function() ns.db().simUseEarthShock = not esOn; upd() end,
            tip = function(tt)
                tt:AddLine("Earth Shock in your mix: " .. (esOn and "on" or "off (saving mana)"), 1, 1, 1)
                tt:AddLine("On: Earth Shock every time the shock cooldown is free. Off: you skip it to save mana. Switch it and look at the total and the mana line to see what it costs you.", 1, 0.82, 0, true)
                tt:AddLine("Stormstrike's +20% goes on your biggest spell: Earth Shock when it's on, otherwise your free Maelstrom Lightning Bolt.", 0.91, 0.89, 0.78, true)
            end }
        local cdOn = Ro.CooldownsOn()
        list[#list + 1] = { label = "Cooldowns", on = cdOn,
            click = function() ns.db().simCooldowns = not cdOn; upd() end,
            tip = function(tt) T.CooldownsTooltip(tt, cdOn) end }
    end
    -- The enemy type for your racial: Beast (Dwarf Big Game Hunter, Troll
    -- Beast Slaying) or Elemental (Windshaper Skyborne Elemental Insight).
    -- Only shown if your race has one. The saved switch keeps its old name
    -- (db.simBeast).
    local vs = ns.HitCrit.VsBonus and ns.HitCrit.VsBonus()
    if vs and style.id ~= "resto" then
        local on = ns.db().simBeast == true
        local boss = (q and q.target) == "boss"
        local EXAMPLES = { Beast = "wolves, bears, cats, raptors and so on", Elemental = "fire, water, earth and air elementals" }
        list[#list + 1] = { label = vs.kind, on = on and not boss,
            click = function() ns.db().simBeast = not on; upd() end,
            tip = function(tt)
                tt:AddLine(("The enemy is a %s: %s"):format(vs.kind, on and "yes" or "no"), 1, 1, 1)
                tt:AddLine(("%s (your racial): +%s%% damage vs %ss. Handy for questing: %s."):format(vs.name, f(vs.pct), vs.kind,
                    EXAMPLES[vs.kind] or ("any " .. vs.kind:lower())), 1, 0.82, 0, true)
                if boss then tt:AddLine("Not counted vs a raid boss.", 1, 0.5, 0, true) end
                if vs.source == "web" then W.AddNote(tt, "Standard value: your spell book didn't list it.") end
            end }
    end
    return list
end

-- What the Cooldowns switch counts: your big talent cooldowns and your
-- racial ones (Blood Fury, Berserking).
function T.CooldownsTooltip(tt, cdOn)
    local Ro = ns.Rotation
    local q = T.lastQ or {}
    tt:AddLine("Big cooldowns (2 and 3 min): " .. (cdOn and "on" or "off"), 1, 1, 1)
    tt:AddLine("On: you press your big cooldowns at the start of this fight (and again each time they come back, in a long fight). Off shows a normal fight: in solo play they're up for one fight in every few.", 1, 0.82, 0, true)
    tt:AddLine(" ")
    local any = false
    local function line(name, what, have)
        any = any or have
        tt:AddDoubleLine("   " .. name, have and what or "not yours", have and 0.91 or 0.5, have and 0.89 or 0.5, have and 0.78 or 0.5,
            have and 1 or 0.5, have and 1 or 0.5, have and 1 or 0.5)
    end
    local TM = ns.TalentMods
    local function has(name) return TM and TM.PointsIn(name, q) > 0 end
    line("Rage of the Farseer", "+30% attack speed, 25 sec, every 3 min", has("Rage of the Farseer"))
    line("Lightning Mastery", "faster Lightning Bolts, 15 sec, every 2 min", has("Lightning Mastery"))
    local rc = ns.HitCrit.RacialCooldowns and ns.HitCrit.RacialCooldowns() or {}
    for _, r in ipairs({ rc.power, rc.speed }) do
        line(r.name .. " (racial)", r.what .. (r.source == "web" and " (web)" or ""), true)
    end
    if not any then tt:AddLine("None of these are yours (or in the talents you're trying), so the switch changes nothing.", 0.6, 0.6, 0.6, true) end
    tt:AddLine("Rage of the Farseer stacks with Flurry (you checked in game), so both speed-ups count.", 0.91, 0.89, 0.78, true)
    if rc.power or rc.speed then
        W.AddNote(tt, "Racial numbers come from your spell book when it lists them, or the standard values. The time they're up comes from their cooldown.")
    end
end

-- Fills the bar under the DPS view. Each button gets a share of the width
-- that fits its text (the weapon buff's text is the longest).
local function plainLen(text)
    return #((text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
function T.UpdateMix(page, q, style)
    local entries = T.MixEntries(q, style)
    local n = #entries
    local w = page.mixBar:GetWidth() or 384
    local room = w - math.max(0, n - 1) * 2
    local weights, sum = {}, 0
    for i, e in ipairs(entries) do
        weights[i] = plainLen(e.label) + 6
        sum = sum + weights[i]
    end
    for i, b in ipairs(page.mixButtons) do
        local e = entries[i]
        b.entry = e
        b:SetShown(e ~= nil)
        if e then
            b:SetWidth(math.floor(room * weights[i] / sum))
            b:SetText(e.on and e.label or ("|cff888888" .. e.label .. "|r"))
            if e.on then b:LockHighlight() else b:UnlockHighlight() end
        end
    end
    local Ro = ns.Rotation
    local pick = Ro.ShieldChoice(q, style)
    lightSwitch(page.shieldButtons, pick)
    if Ro.HasWaterShield(q) then page.shieldButtons.water:Enable() else page.shieldButtons.water:Disable() end
    page.hits:Set(Ro.HitsPerMin(q), false)
end

---------------------------------------------------------------------------
-- Simulated fights: the top of the DPS view
---------------------------------------------------------------------------
-- "one row that adds it all up and shows dps average
-- using the rotation ... Maybe calculate about 50 to 100 fights and
-- average it", only when you press a button.
--
-- T.snap = a copy of your stats from when you pressed Run ("On me now"
-- only), so a buff that runs out between two runs doesn't change them.
-- "Read again" takes a new copy. T.sim = the last run and what it was for.

T.WARN_SECS = 180   -- warn when a buff on you ends within 3 min

local function copyProfile(p)
    local c = {}
    for k, v in pairs(p) do c[k] = v end
    c.target = ns.db().simTarget or "same"
    return c
end

local function clockNow()
    local ok, t = pcall(date, "%H:%M")
    return ok and t or "?"
end

-- Takes a copy of "Now" (your stats with the buffs on you right now).
function T.TakeSnap(p, info)
    local short = {}
    for _, b in ipairs(info.used or {}) do
        if b.left then short[#short + 1] = b end
    end
    T.snap = { p = copyProfile(p), at = GetTime and GetTime() or 0, clock = clockNow(), short = short,
        names = #(info.used or {}) }
end

-- The copy to use, or nil (Gear only and Buff kit don't need one: buffs
-- on you are taken out anyway).
function T.Snap(info)
    if (info and info.mode or T.BuffMode()) ~= "with" then return nil end
    return T.snap
end

-- "On me now": the stat buffs that run out before the fight ends, soonest
-- first (from the copy of your stats when there is one).
function T.ShortEnds(info, fight)
    local ends = {}
    if (info and info.mode or "with") ~= "with" then return ends end
    local snap = T.Snap(info)
    local list = snap and snap.short
    if not list then
        list = {}
        for _, b in ipairs(info.used or {}) do if b.left then list[#list + 1] = b end end
    end
    for _, b in ipairs(list) do if b.left < fight then ends[#ends + 1] = b end end
    table.sort(ends, function(x, y) return x.left < y.left end)
    return ends
end

-- Everything a run needs: the dice for Now and Try, stretch by stretch
-- (a short buff runs out partway: from then on, without it).
function T.SimInputs(p, info, opts, style)
    local S, Ro, FS = ns.SimMath, ns.Rotation, ns.FightSim
    local snap = T.Snap(info)
    local base = snap and copyProfile(snap.p) or p
    local fight = Ro.FightSeconds()
    local ends = T.ShortEnds(info, fight)
    local nowSegs, trySegs = {}, {}
    local gone = {}
    local first
    for k = 0, #ends do
        local pk = base
        if k > 0 then
            gone[#gone + 1] = ends[k]
            local removal = ns.BuffMath.Removal(base, gone)
            pk = S.Apply(base, removal, T.RealOpts())
            pk.source, pk.talentPoints = base.source, base.talentPoints
        end
        local qk = S.Apply(pk, T.add, opts)
        local a = Ro.Total(pk, { style = style, fight = fight, setup = T.setup })
        local b = Ro.Total(qk, { style = style, fight = fight, setup = T.setup })
        first = first or { a = a, b = b }
        local till = ends[k + 1] and ends[k + 1].left or 1e9
        -- Melee: the real-fight sim plays your opener and
        -- rotation; the other styles use the plain dice.
        nowSegs[#nowSegs + 1] = { till = till, dice = FS.PartsToDice(a, pk), kit = FS.LineKit(a, pk) }
        trySegs[#trySegs + 1] = { till = till, dice = FS.PartsToDice(b, qk), kit = FS.LineKit(b, qk) }
    end
    return nowSegs, trySegs, fight, ends, first
end

-- A short "what was this run for" string. When it changes, the last run is
-- out of date. The math totals change with every slider, item, talent,
-- switch, enemy and fight length, so they're a good fingerprint.
function T.SimSig(style, fight, a, b, ends)
    local bits = {}
    for _, e in ipairs(ends or {}) do bits[#bits + 1] = ("%s@%d"):format(e.name, math.floor(e.left)) end
    local setup = T.setup and (T.setup.buff .. "+" .. T.setup.totem) or "-"
    return ("%s|%s|%d|%.3f|%.3f|%s|%s|%s|%.1f"):format(style.id, ns.db().simTarget or "same", fight, a.total, b.total,
        T.BuffMode(), table.concat(bits, ","), setup, ns.Rotation.RunIn())
end

-- Click: run 100 fights (a few each frame).
function T.RunSim()
    local FS = ns.FightSim
    if not FS or FS.Running() then return end
    local p, info = T.Baseline()
    if info.mode == "with" and not T.snap then T.TakeSnap(p, info) end
    local style = ns.Rotation.Style()
    T.setup, T.bestSetup = T.SetupFor(style)
    local opts = ns.SimMath.TalentOpts()
    opts.weapon = T.SetWeapon()
    local nowSegs, trySegs, fight, ends, first = T.SimInputs(p, info, opts, style)
    local job = FS.NewJob(nowSegs, trySegs, fight, { seed = 1, runIn = ns.Rotation.RunIn(p) })
    T.sim = { job = job, names = nowSegs[1] and nowSegs[1].kit and nowSegs[1].kit.names, sig = T.SimSig(style, fight, first.a, first.b, ends), fight = fight, ends = ends,
        unit = style.unit, mathNow = first.a.total, mathTry = first.b.total, snapClock = T.snap and info.mode == "with" and T.snap.clock }
    local function redraw()
        if T.page and T.View() == "total" then T.Update(T.page) end
    end
    -- Progress: redraw every 5th frame (the whole tab is worked out again).
    local frames = 0
    local function step()
        frames = frames + 1
        if frames % 5 == 0 then redraw() end
    end
    FS.Start(job, step, redraw)
    redraw()
end

-- "Read again": a new copy of your stats and buffs.
function T.ReadAgain()
    local p, info = T.Baseline()
    T.TakeSnap(p, info)
    if T.page then T.Update(T.page) end
end

-- The rows at the top of the DPS view.
function T.SimRows(p, q, opts, style, info)
    local FS, B = ns.FightSim, ns.BuffMath
    local rows = {}
    if not FS then return rows end
    local unit = style.unit
    local fight = ns.Rotation.FightSeconds()
    local enemy = p.target == "boss" and "raid boss" or "same level"
    rows[#rows + 1] = { header = ("Simulated %s · %d fights of %s vs %s"):format(unit, FS.FIGHTS, T.FightText(fight), enemy) }

    -- Is the last run still for what you see? (With "On me now", the copy
    -- of your stats is what counts, not buffs running out since.)
    local sim = T.sim
    local fresh = false
    if sim and sim.job.done and not sim.job.error then
        local snap = T.Snap(info)
        local sig
        if snap then
            local base = copyProfile(snap.p)
            local a = ns.Rotation.Total(base, { style = style, setup = T.setup })
            local b = ns.Rotation.Total(ns.SimMath.Apply(base, T.add, opts), { style = style, setup = T.setup })
            sig = T.SimSig(style, fight, a, b, T.ShortEnds(info, fight))
        else
            sig = T.SimSig(style, fight, ns.Rotation.Total(p, { style = style, setup = T.setup }), ns.Rotation.Total(q, { style = style, setup = T.setup }),
                T.ShortEnds(info, fight))
        end
        fresh = sig == sim.sig
    end

    local dice = "Interface\\Icons\\INV_Misc_Dice_01"
    local function tip(tt)
        tt:AddLine(("Simulated %s: %d fights"):format(unit, FS.FIGHTS), 1, 1, 1)
        if style.id == "enh" then
            tt:AddLine(("Plays out 100 real fights, a tenth of a second at a time: Flame Shock from range starts the clock, %s sec to run in, then auto attack, Stormstrike when ready, Lightning Bolt at 5 Maelstrom stacks, and a shock when the shock cooldown is ready. Flame Shock again only if the fight has a whole burn left, otherwise Earth Shock."):format(f(ns.Rotation.RunIn(p), 1)), 1, 0.82, 0, true)
            tt:AddLine("Every hit rolls the dice: does it land, does it crit, how much. The math below spreads everything over the whole fight, so the sim is lower on short fights.", 0.91, 0.89, 0.78, true)
        else
            tt:AddLine("Plays out 100 fights and rolls the dice for every swing and cast: does it land, does it crit, how much (the damage range), and does Windfury go off. What you cast and how often is the same plan as the math below, so on average the two agree; the sim shows the luck.", 1, 0.82, 0, true)
        end
        tt:AddLine("Now and Try use the same dice in each fight, so the difference is your change, not luck. A run always uses the same 100 sets of dice.", 0.91, 0.89, 0.78, true)
        local job = sim and sim.job
        if job and job.done and not job.error then
            tt:AddLine(" ")
            tt:AddDoubleLine("", "Now   /   Try", 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Average", ("%s   /   %s"):format(f(job.now.avg, 1), f(job.try.avg, 1)), 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Worst fight", ("%s   /   %s"):format(f(job.now.min, 1), f(job.try.min, 1)), 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Best fight", ("%s   /   %s"):format(f(job.now.max, 1), f(job.try.max, 1)), 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Middle 80% of fights", ("%s-%s   /   %s-%s"):format(f(job.now.low, 1), f(job.now.high, 1), f(job.try.low, 1), f(job.try.high, 1)), 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("The math (no luck)", ("%s   /   %s"):format(f(sim.mathNow, 1), f(sim.mathTry, 1)), 1, 0.82, 0, 0.91, 0.89, 0.78)
            if math.abs(job.try.avg - job.now.avg) > 0.05 then
                tt:AddLine(("Try did better in %d of %d fights."):format(job.tryWins or 0, job.fights), 0.91, 0.89, 0.78, true)
            end
            for _, b in ipairs(sim.ends or {}) do
                tt:AddLine(("%s ran out %s sec into each fight: counted until then."):format(b.name, f(b.left)), 1, 0.5, 0, true)
            end
            if sim.snapClock then tt:AddLine(("Your stats as copied at %s."):format(sim.snapClock), 0.6, 0.6, 0.6, true) end
            -- Damage per part in an average fight: lines up with the rows
            -- of the game's damage meter (Now).
            if sim.names and next(job.now.parts) then
                tt:AddLine(" ")
                tt:AddLine(("Damage in an average %s fight (Now), like the damage meter:"):format(T.FightText(sim.fight)), 1, 0.82, 0, true)
                local list = {}
                for key, v in pairs(job.now.parts) do list[#list + 1] = { key = key, v = v } end
                table.sort(list, function(x, y) return x.v > y.v end)
                local sum = 0
                for _, e in ipairs(list) do sum = sum + e.v end
                for _, e in ipairs(list) do
                    tt:AddDoubleLine("   " .. (sim.names[e.key] or e.key), ("%s  (%s%%)"):format(f(e.v, 0), f(sum > 0 and e.v / sum * 100 or 0, 1)), 0.91, 0.89, 0.78, 1, 1, 1)
                end
                tt:AddDoubleLine("   Total", f(sum, 0), 1, 0.82, 0, 1, 1, 1)
            end
        end
        W.AddNote(tt, "Mana works like the math: if you run out, every spell is cut down by the share your mana can't pay for. Nothing is worked out until you click.")
    end

    if sim and sim.job.error then
        rows[#rows + 1] = { icon = dice, name = "The sim hit an error", nameColor = { 1, 0.29, 0.23 },
            sub = sim.job.error, cols = { "", "", "" }, onClick = function() T.RunSim() end, tooltip = tip }
    elseif sim and not sim.job.done then
        local job = sim.job
        local n = math.max(1, job.i)
        rows[#rows + 1] = { icon = dice, name = ("Running... %d of %d fights"):format(job.i, job.fights),
            sub = "a few fights each frame, so the game doesn't stall",
            cols = { f(job.now.sum / n, 1), f(job.try.sum / n, 1), "" }, colColors = { W.GREY, W.GREY, W.GREY }, tooltip = tip }
    elseif sim and sim.job.done then
        local job = sim.job
        local ch, chCol = change(job.now.avg, job.try.avg, 1)
        if fresh then
            rows[#rows + 1] = { icon = dice, name = ("Simulated %s"):format(unit), nameColor = W.WHITE,
                badge = job.try.avg > job.now.avg + 0.05,
                sub = ("worst fight %s · best fight %s"):format(f(job.try.min, 1), f(job.try.max, 1)),
                cols = { f(job.now.avg, 1), f(job.try.avg, 1), ch }, colColors = { W.GREY, W.WHITE, chCol },
                onClick = function() T.RunSim() end, tooltip = tip }
        else
            rows[#rows + 1] = { icon = dice, name = ("Simulated %s (out of date)"):format(unit), nameColor = { 1, 0.5, 0 },
                sub = "You changed something. Click to run again.",
                cols = { f(job.now.avg, 1), f(job.try.avg, 1), "" }, colColors = { W.GREY, W.GREY, W.GREY },
                dim = true, onClick = function() T.RunSim() end, tooltip = tip }
        end
    else
        rows[#rows + 1] = { icon = dice, name = ("Run %d fights"):format(FS.FIGHTS), nameColor = W.GOLD,
            sub = "Rolls the dice for every swing and cast. Click to start.",
            cols = { "", "", "" }, onClick = function() T.RunSim() end, tooltip = tip }
    end

    -- Real fight settings: run in and enemy armor. Click to
    -- change (goes round).
    local Ro = ns.Rotation
    if style.id == "enh" and p.target ~= "boss" then
        local runIn = Ro.RunIn(p)
        -- No Flame Shock yet (low level): you pull with something else.
        local hasFS = ns.SpellData.Best("FlS", p.level or (UnitLevel and UnitLevel("player")) or 60) ~= nil
        rows[#rows + 1] = { icon = "Interface\\Icons\\Ability_Rogue_Sprint", name = ("Run in: %s sec"):format(f(runIn, 1)),
            sub = (hasFS and "From your first Flame Shock" or "From your first pull") .. " until you can swing. Click to change.", cols = { "", "", "" },
            onClick = function()
                local v = runIn + Ro.RUN_IN.step
                if v > Ro.RUN_IN.max + 1e-9 then v = Ro.RUN_IN.min end
                Ro.SetRunIn(v)
                if T.page then T.Update(T.page) end
            end,
            tooltip = function(tt)
                tt:AddLine("Run in", 1, 1, 1)
                tt:AddLine(hasFS and "You Flame Shock from range, then the mob runs to you. That usually takes 1 to 3 seconds."
                    or "You pull from range (no Flame Shock yet at your level), then the mob runs to you. That usually takes 1 to 3 seconds.", 1, 0.82, 0, true)
                tt:AddLine("The fight's clock starts at that Flame Shock, like the damage meter. Until the mob reaches you there are no swings and no Stormstrike. Only the sim uses this; the math below doesn't.", 0.91, 0.89, 0.78, true)
                tt:AddLine(("Click: +%s sec (%s to %s, then back to %s)."):format(f(Ro.RUN_IN.step, 1), f(Ro.RUN_IN.min), f(Ro.RUN_IN.max), f(Ro.RUN_IN.min)), 0.6, 0.6, 0.6, true)
            end }
    end
    if style.id ~= "resto" then
        local armor, auto = Ro.ArmorCut(p)
        local def, mobArmor, mobLvl = Ro.AutoArmorCut(p)
        local flag = Ro.ArmorFlag(p)
        local sub
        if auto then
            sub = ("Default: the game's armor for a level %d mob (%s). Click to set your own."):format(mobLvl, f(mobArmor))
        elseif flag == "far" then
            sub = ("|cffff4040Your own number, far from the %s%% default for a level %d mob. DPS may be wrong.|r"):format(f(def, 1), mobLvl)
        else
            sub = ("|cffff8000Your own number (default %s%% for a level %d mob). Click to change.|r"):format(f(def, 1), mobLvl)
        end
        rows[#rows + 1] = { icon = "Interface\\Icons\\INV_Shield_06",
            name = ("Enemy armor: -%s%% physical damage%s"):format(f(armor, 1), auto and "" or " (yours)"),
            nameColor = (flag == "far" and { 1, 0.25, 0.25 }) or (flag and { 1, 0.5, 0 }) or nil,
            sub = sub, cols = { "", "", "" },
            onClick = function()
                Ro.SetArmorCut(Ro.NextArmorCut(p), p.target)
                if T.page then T.Update(T.page) end
            end,
            tooltip = function(tt)
                tt:AddLine("Enemy armor", 1, 1, 1)
                tt:AddLine("Mobs wear armor. It takes a share off your PHYSICAL damage: weapon swings, Windfury and Rockbiter hits, Windfury Totem's extra attack and Stormstrike. Shocks, Lightning Bolt, Searing Totem, Flametongue fire and Lightning Shield go through untouched.", 1, 0.82, 0, true)
                tt:AddLine(("Auto: the armor Forever's game files give a level %d mob (%s), and the share it takes off a level %d attacker: armor / (armor + 400 + 85 x your level). Raid boss = your level + 3."):format(mobLvl, f(mobArmor), p.level or 0), 0.91, 0.89, 0.78, true)
                tt:AddLine("The default follows YOUR level: a mob your level has about 29% at levels 10 to 35, then it climbs to about 39% from level 45 to 60.", 0.91, 0.89, 0.78, true)
                if not auto then
                    tt:AddLine(("You set %s%%. The default for a level %d mob is %s%%."):format(f(armor, 1), mobLvl, f(def, 1)),
                        flag == "far" and 1 or 1, flag == "far" and 0.25 or 0.5, flag == "far" and 0.25 or 0, true)
                    if flag == "far" then
                        tt:AddLine("That's far from what mobs really have, so melee DPS here can be quite wrong. Fine for a what-if test; click round to get back to the default.", 1, 0.25, 0.25, true)
                    end
                end
                tt:AddLine(("Click: %s%% steps up to %s%%, then 0%%, and back to the default after a full round."):format(f(Ro.ARMOR.step), f(Ro.ARMOR.max)), 0.6, 0.6, 0.6, true)
            end }
        local parry = Ro.ParryCut(p)
        rows[#rows + 1] = { icon = "Interface\\Icons\\Ability_Parry", name = ("Parried from the front: -%s%% physical damage"):format(f(parry)),
            sub = p.target == "boss" and "Raid boss: you stand behind it, so 0." or "Solo you face the mob. Click to change.", cols = { "", "", "" },
            onClick = function()
                local v = parry + Ro.PARRY.step
                if v > Ro.PARRY.max + 1e-9 then v = 0 end
                Ro.SetParryCut(v)
                if T.page then T.Update(T.page) end
            end,
            tooltip = function(tt)
                tt:AddLine("Mobs parry", 1, 1, 1)
                tt:AddLine("Forever mobs parry your swings and Stormstrikes when you stand in front of them (Forever combat logs, via WoWSims Forever). Solo you always do. In a group, get behind the mob: then nothing is parried.", 1, 0.82, 0, true)
                W.AddNote(tt, "5% is the default for a mob your level. Click to set your own.")
                tt:AddLine(("Click: +%s%% (up to %s%%, then back to 0)."):format(f(Ro.PARRY.step), f(Ro.PARRY.max)), 0.6, 0.6, 0.6, true)
            end }
    end

    -- "On me now": the copy of your stats, and buffs about to run out.
    if (info and info.mode) == "with" then
        local snap = T.snap
        if snap then
            rows[#rows + 1] = { icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", name = ("Stats copied at %s"):format(snap.clock),
                sub = "Runs use this copy. Click to read your stats and buffs again.", cols = { "", "", "" },
                onClick = function() T.ReadAgain() end,
                tooltip = function(tt)
                    tt:AddLine("Your stats, copied when you pressed Run", 1, 1, 1)
                    tt:AddLine("A short buff can run out between two runs, and then the second run looks worse for no reason. So the sim keeps this copy (with the buffs you had then) until you click here to read again.", 1, 0.82, 0, true)
                    tt:AddLine(("%d buff%s with stats were on you."):format(snap.names or 0, snap.names == 1 and "" or "s"), 0.91, 0.89, 0.78, true)
                end }
        end
        local soon = B and B.EndingSoon(info.list, T.WARN_SECS) or {}
        if #soon > 0 then
            local bits = {}
            for i, b in ipairs(soon) do
                if i <= 2 then bits[#bits + 1] = ("%s in %s"):format(b.name, B.TimeLeft(b.left)) end
            end
            local more = #soon > 2 and (" and %d more"):format(#soon - 2) or ""
            rows[#rows + 1] = { icon = soon[1].icon or 134400, name = "Runs out soon: " .. table.concat(bits, ", ") .. more,
                nameColor = { 1, 0.5, 0 },
                sub = snap and "The sim keeps your copy. Click to read again once it's gone."
                    or "The sim takes a copy when you click Run, so the next run stays fair.",
                cols = { "", "", "" }, onClick = snap and function() T.ReadAgain() end or nil,
                tooltip = function(tt)
                    tt:AddLine("Buffs that run out soon", 1, 1, 1)
                    for _, b in ipairs(soon) do
                        tt:AddDoubleLine("   " .. b.name, B.TimeLeft(b.left) .. " left", 0.91, 0.89, 0.78, 1, 0.5, 0)
                    end
                    tt:AddLine("A buff with less time left than the fight is only counted in the sim until it runs out.", 1, 0.82, 0, true)
                    tt:AddLine("Want numbers that never change? Pick Gear only or Buff kit in the top bar.", 0.91, 0.89, 0.78, true)
                end }
        end
    end
    return rows
end

local function totalRows(p, q, why, opts)
    local Ro = ns.Rotation
    local style = Ro.Style()
    local a, b = Ro.Total(p, { style = style, setup = T.setup }), Ro.Total(q, { style = style, setup = T.setup })
    local unit = style.unit
    local rows = T.SimRows(p, q, opts, style, T.buffInfo)
    rows[#rows + 1] = { header = ("%s · the math, %s fight%s"):format(style.name, T.FightText(b.fight),
        T.setup and (" · " .. T.setup.short) or "") }

    -- The answer first: one number for everything.
    local ch, chCol = change(a.total, b.total, 1)
    -- Melee vs spells, so you can see "weaker swings, stronger spells".
    local groups = {}
    local function addTo(res, slot)
        for _, part in ipairs(res.parts) do
            local g = part.kind == "melee" and "Melee" or part.kind == "heal" and "Healing" or "Spells"
            groups[g] = groups[g] or { 0, 0 }
            groups[g][slot] = groups[g][slot] + part.dps
        end
    end
    addTo(a, 1); addTo(b, 2)
    local bits = {}
    for _, g in ipairs({ "Melee", "Spells", "Healing" }) do
        local v = groups[g]
        if v then
            local d = v[2] - v[1]
            local col = math.abs(d) < 0.05 and "|cff999999" or (d > 0 and "|cff1eff00" or "|cffff4a3a")
            bits[#bits + 1] = ("%s %s%s|r"):format(g, col, math.abs(d) < 0.05 and "same" or ((d > 0 and "+" or "") .. f(d, 1)))
        end
    end
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\Spell_Nature_Lightning", badge = b.total > a.total + 0.05,
        name = (unit == "HPS" and "HPS" or "DPS") .. " from the math, all together",
        nameColor = W.WHITE, sub = table.concat(bits, " · "),
        cols = { f(a.total, 1), f(b.total, 1), ch }, colColors = { W.GREY, W.WHITE, chCol },
        tooltip = function(tt)
            tt:AddLine("Your total " .. unit, 1, 1, 1)
            tt:AddLine("Every part of your mix below, added up. This is the number to look at when you compare gear: if it goes up, the item is better for you, even if one part (like your swings) goes down.", 1, 0.82, 0, true)
            tt:AddLine("Worked out with math in an instant: a perfect average fight, with no lucky or unlucky rolls.", 0.91, 0.89, 0.78, true)
            tt:AddLine(" ")
            tt:AddDoubleLine("Now", f(a.total, 1) .. " " .. unit, 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("With your changes", f(b.total, 1) .. " " .. unit, 1, 0.82, 0, 0.12, 1, 0)
            for g, v in pairs(groups) do
                tt:AddDoubleLine("  " .. g, f(v[1], 1) .. " -> " .. f(v[2], 1), 0.91, 0.89, 0.78, 1, 1, 1)
            end
            addWhy(tt, why)
        end,
    }

    -- Each part of the mix.
    rows[#rows + 1] = { header = "Where it comes from" }
    local byKey = {}
    for _, part in ipairs(a.parts) do byKey[part.key] = part end
    for _, part in ipairs(b.parts) do
        local old = byKey[part.key]
        local dch, dcol = diff(old and old.dps, part.dps, 1)
        local share = b.total > 0 and part.dps / b.total * 100 or 0
        rows[#rows + 1] = {
            icon = part.icon, name = part.name,
            sub = ("%s%% of your total"):format(f(share)),
            cols = { old and f(old.dps, 1) or "-", f(part.dps, 1), dch }, colColors = { W.GREY, W.WHITE, dcol },
            tooltip = function(tt)
                tt:AddLine(part.name, 1, 1, 1)
                if part.sub then tt:AddLine(part.sub, 1, 0.82, 0, true) end
                W.AddMath(tt, part.lines)
                if part.usesMana and b.manaFactor < 1 then
                    tt:AddLine(("Mana runs out: only %s%% of this fits in the fight."):format(f(b.manaFactor * 100)), 1, 0.5, 0, true)
                end
                addWhy(tt, why)
                W.AddNote(tt, "Spell numbers come from your tooltips. Misses and crits use the standard rules.")
            end,
        }
    end
    if #b.parts == 0 then
        rows[#rows + 1] = { icon = 134400, name = "Nothing to add up yet", sub = "The addon couldn't read your weapon or spells.", cols = { "", "", "" } }
    end

    -- Mana for the whole fight.
    local short = b.manaFactor < 1
    rows[#rows + 1] = { header = "Mana" }
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\Spell_Shadow_ManaBurn", name = short and "You run out of mana" or "Enough mana for the fight",
        nameColor = short and { 1, 0.5, 0 } or W.GREEN,
        sub = ("needs %s, you have %s"):format(f(b.manaNeed), f(b.manaHave)),
        cols = { f(a.manaFactor * 100) .. "%", f(b.manaFactor * 100) .. "%", "" }, colColors = { W.GREY, W.WHITE, W.GREY },
        tooltip = function(tt)
            tt:AddLine("Mana for one fight", 1, 1, 1)
            tt:AddLine("The % is how much of your spell casting your mana pays for. Under 100% means spells get cut down, and more Intellect (mana) or Spirit (mana back) helps.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            tt:AddDoubleLine("Mana needed", f(b.manaNeed), 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Your mana bar", f(b.manaBar or b.manaHave), 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine(("Mana back in %s sec of fighting"):format(f(b.fight)), ("%s (%s a sec)"):format(f(b.regenInFight or 0), f(b.regen or 0, 2)), 1, 0.82, 0, 1, 1, 1)
            if b.water then
                local w = b.water
                tt:AddDoubleLine("Water Shield in this fight", ("+%s (%s globes × %s)"):format(f(w.mana), f(w.globes, 1), f(w.perGlobe)), 1, 0.82, 0, 1, 1, 1)
                tt:AddLine(("Globes go off when the mob hits you (%s times) or a spell of yours crits (%s times), but only one every %s sec. It costs no mana, so we count that you recast it when it's empty."):format(
                    f(w.hits, 1), f(w.crits, 1), f(w.gap)), 0.91, 0.89, 0.78, true)
                W.AddNote(tt, "The tooltip says \"one globe every few seconds\": counted as one every 3 sec.")
            end
            tt:AddLine(" ")
            W.AddMath(tt, (ns.SimMath.RegenLines(q)))
            W.AddNote(tt, "Mana Spring isn't counted yet. Change the fight length in the top bar.")
        end,
    }
    -- Fighting non-stop: how long until the mana bar is empty?
    local function oomText(t) return t.oom and (f(t.oom) .. " sec") or "never" end
    local och, ocol = diff(a.oom or 1e9, b.oom or 1e9, 0)
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem", name = "Fighting non-stop, you run out after",
        sub = b.oom and ("you spend %s a sec, get back %s a sec"):format(f(b.spendPerSec, 1), f(b.backPerSec or b.regen, 2))
            or "your mana comes back as fast as you spend it",
        cols = { oomText(a), oomText(b), (a.oom and b.oom) and och or "" }, colColors = { W.GREY, W.WHITE, ocol },
        tooltip = function(tt)
            tt:AddLine("How long you can keep going", 1, 1, 1)
            tt:AddLine("Starting with full mana and doing your mix without a break: how long until you're out. This is where Spirit (with Mindfulness / Improved Stormstrike) shows up the most.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            tt:AddDoubleLine("Mana bar", f(b.manaBar or 0), 1, 0.82, 0, 1, 1, 1)
            if b.tide then
                tt:AddDoubleLine("Mana Tide Totem (once)", ("+%s (%s × %d, minus %s to cast)"):format(f(b.tide.net), f(b.tide.perTick), b.tide.ticks, f(b.tide.cost)), 1, 0.82, 0, 1, 1, 1)
            end
            tt:AddDoubleLine("Spent a sec", f(b.spendPerSec or 0, 1), 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Back a sec while fighting", f(b.regen or 0, 2), 1, 0.82, 0, 1, 1, 1)
            if b.water then
                tt:AddDoubleLine("Water Shield a sec", f(b.waterInFight / b.fight, 2), 1, 0.82, 0, 1, 1, 1)
            end
            if b.oom then
                tt:AddLine(("%s ÷ (%s - %s) = %s sec"):format(f((b.manaBar or 0) + (b.tide and b.tide.net or 0)), f(b.spendPerSec, 1), f(b.backPerSec or b.regen, 2), f(b.oom)), 0.91, 0.89, 0.78, true)
            end
            W.AddNote(tt, "Mana Spring isn't counted yet.")
        end,
    }

    return rows
end

---------------------------------------------------------------------------
-- View: Stat weights
---------------------------------------------------------------------------

local BASE_LABEL = { str = "Strength", sp = "Spell Power", heal = "Healing" }

-- Short "where it comes from" text: the biggest parts.
local function topParts(byPart)
    local list = {}
    for _, x in ipairs(byPart or {}) do if x.gain > 0 then list[#list + 1] = x end end
    table.sort(list, function(a, b) return a.gain > b.gain end)
    local names = {}
    for i = 1, math.min(3, #list) do names[#names + 1] = list[i].name end
    return #names > 0 and ("from " .. table.concat(names, ", ")) or "does nothing for your mix"
end

-- Plain words for what each stat does.
local WHAT = {
    str = "Strength gives attack power (2 per Strength): every melee hit, Stormstrike and Windfury.",
    agi = "Agility gives melee crit (20 Agility = 1%). It doesn't help spells.",
    int = "Intellect does several things at once: more mana, spell crit, spell power (Mental Quickness) and attack power (Mental Dexterity). All of them are in this one number.",
    sp = "Spell power makes shocks, Lightning Shield, totems, Lightning Bolt and Flametongue fire hit harder.",
    heal = "Healing makes your heals bigger. Items that say \"damage and healing\" give you this AND Spell Power; Pawn counts both.",
    ap = "Attack power: every melee hit, Stormstrike and the weapon buffs (14 attack power = 1 weapon DPS).",
    crit = "Crit CHANCE: how often a hit is a critical hit. Blizzard says Forever combines melee and spell crit, so 1% from gear helps both.",
    hit = "Hit CHANCE: fewer misses. Blizzard says Forever combines melee and spell hit, so 1% from gear helps both. It also means more Windfury procs, because only a hit that lands can proc.",
    wdps = "The DPS number on a weapon. Only counts for your main hand.",
    dodge = "Dodge: with Improved Stormstrike each dodge can reset Stormstrike's cooldown, so you Stormstrike more often (more damage, more Maelstrom stacks). Only counts while something hits you (Hits on you, under the DPS view). Agility and Anticipation give dodge.",
    parry = "Parry: a Shaman can only parry with Spirit Weapons. With Improved Stormstrike each parry can reset Stormstrike's cooldown, so you Stormstrike more often. Only counts while something hits you (Hits on you, under the DPS view).",
    spi = "Spirit gives mana back. Normally almost none of it works while you fight, but Mindfulness and Improved Stormstrike let it keep going (both together = 100%). It only adds damage when your mana runs short in the fight; its bigger value is fighting longer before you have to drink.",
}

-- One short line for the Dodge and Parry rows: why it does nothing, or
-- what it adds to.
function T.AvoidWeightSub(key, q, r)
    local whyNot = T.AvoidWhyNot(key, q)
    if whyNot then return "no damage: " .. whyNot end
    return "resets Stormstrike, " .. topParts(r.byPart)
end

-- One short line for the Spirit row: how much mana it gives while fighting.
local function spiritSub(r)
    if not r.regenGain then return nil end
    if not r.regenKnown then return "the game didn't tell us your mana regen" end
    if r.regenGain <= 1e-9 then return "no mana back while fighting (no Mindfulness-type talent)" end
    return ("+10 Spirit = +%s mana a sec while fighting"):format(ns.fmt(r.regenGain * 10, 2))
end

---------------------------------------------------------------------------
-- Crit chance and hit chance, explained ("what does Crit (1%) mean?")
---------------------------------------------------------------------------

-- The short grey line under the Crit chance / Hit chance rows.
function T.CritHitSub(key, q)
    local H = ns.HitCrit
    if key == "crit" then
        local c = H.Conversions(q.level)
        return ("1%% = about %s Agility or %s Intellect"):format(f(c.agi), f(c.int))
    elseif key == "hit" then
        local melee, spell = H.Caps(q)
        return ("you have %s%% · cap %s%% melee, %s%% spells"):format(f(q.hit or 0, 1), f(melee), f(spell))
    end
end

-- Extra hover lines for the two "per 1%" rows.
function T.PercentNote(tt, key, q)
    local H = ns.HitCrit
    tt:AddLine(" ")
    tt:AddLine("\"1%\" means one PERCENTAGE POINT of chance (like 9.6% to 10.6%), not one point on an item. So you can't compare this number with 1 Intellect or 1 Strength by eye.", 0.4, 0.8, 1, true)
    if key == "dodge" or key == "parry" then
        tt:AddLine(" ")
        tt:AddDoubleLine("Your " .. key .. " now", f(q[key] or 0, 2) .. "%", 1, 0.82, 0, 1, 1, 1)
        tt:AddDoubleLine("Hits on you a minute", f(ns.Rotation.HitsPerMin(q)), 1, 0.82, 0, 1, 1, 1)
        return
    end
    if key == "crit" then
        local c = H.Conversions(q.level)
        tt:AddDoubleLine("1% melee crit from Agility", f(c.agi, 1) .. " Agility", 1, 0.82, 0, 1, 1, 1)
        tt:AddDoubleLine("1% spell crit from Intellect", f(c.int, 1) .. " Intellect", 1, 0.82, 0, 1, 1, 1)
        tt:AddLine(c.agiFromGame and c.intFromGame and "|cff1eff00Both read from the game.|r"
            or "Standard Shaman rule (the game didn't give a number).", 1, 1, 1, true)
    else
        local melee, spell = H.Caps(q)
        tt:AddDoubleLine("Your hit now", f(q.hit or 0, 1) .. "%", 1, 0.82, 0, 1, 1, 1)
        local mwHit = ns.Tuning and ns.Tuning.MaelstromHit(ns.TalentMods.PointsIn("Maelstrom Weapon", q)) or 0
        if mwHit > 0 then
            tt:AddDoubleLine("Your spell hit now (with Maelstrom Weapon +" .. f(mwHit) .. "%)", f(H.SpellHit(q), 1) .. "%", 1, 0.82, 0, 1, 1, 1)
        end
        tt:AddDoubleLine("Melee hit cap (" .. H.Target(q).short .. ")", f(melee) .. "%", 1, 0.82, 0, 1, 1, 1)
        tt:AddDoubleLine("Spell hit cap (" .. H.Target(q).short .. ")", f(spell) .. "%", 1, 0.82, 0, 1, 1, 1)
        tt:AddLine("Past a cap, more hit does nothing there, so this weight drops.", 0.91, 0.89, 0.78, true)
    end
end

-- The "Hit and crit" rows under the weights.
function T.CritHitRows(rows, w, q, real)
    local H = ns.HitCrit
    local target = H.Target(q)
    local melee, spell = H.Caps(q)
    local hit = q.hit or 0
    rows[#rows + 1] = { header = "Hit and crit, explained (hover)" }

    rows[#rows + 1] = {
        icon = "Interface\\Icons\\Ability_Hunter_SniperShot", name = "Target: " .. target.name,
        sub = "click to switch same level / boss", cols = { "", "", "switch" }, colColors = { nil, nil, W.GOLD },
        onClick = function() T.ToggleTarget() end,
        tooltip = function(tt)
            tt:AddLine("Who you're fighting", 1, 1, 1)
            tt:AddLine("Bosses are 3 levels higher than you, so you miss them more and the hit cap is higher. This changes every number in the Stat Lab, not other tabs.", 1, 0.82, 0, true)
            W.AddNote(tt, "Miss chances: melee 5% (same level) / 9% (boss), spells 3% / 16% you can remove, plus 1% that always misses.")
        end,
    }

    local function capLine(name, cap)
        if hit >= cap then return name .. " capped", W.GREEN end
        return ("%s %s%% more to cap"):format(name, f(cap - hit, 1)), W.WHITE
    end
    local mText = capLine("melee", melee)
    local sText = capLine("spells", spell)
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\Ability_Marksmanship", name = ("Hit: you have %s%%, cap %s%% / %s%%"):format(f(hit, 1), f(melee), f(spell)),
        sub = mText .. " · " .. sText .. "", cols = { "", "", "" },
        tooltip = function(tt)
            tt:AddLine("Hit chance and the hit cap", 1, 1, 1)
            tt:AddLine("Every attack can miss. Hit from gear, talents and your race takes misses away, 1% at a time. When you have enough that you never miss, you're \"hit capped\" and more hit does nothing.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            -- Where your real hit comes from (read from the game).
            local src = ns.HitCrit.HitSources(real)
            tt:AddDoubleLine("Your hit, from the game (all sources)", f(src.total, 1) .. "%", 1, 0.82, 0, 1, 1, 1)
            for _, part in ipairs(src.parts) do
                tt:AddDoubleLine("   " .. part.name .. " · " .. part.kind, "+" .. f(part.pct, 1) .. "%", 0.91, 0.89, 0.78, 1, 1, 1)
            end
            if math.abs(src.other) >= 0.05 then
                tt:AddDoubleLine("   gear and anything else", (src.other > 0 and "+" or "") .. f(src.other, 1) .. "%", 0.91, 0.89, 0.78, 1, 1, 1)
            end
            if #src.parts == 0 then
                tt:AddLine("   (couldn't find a talent or racial that mentions hit; the total above is still the game's own number)", 0.6, 0.6, 0.6, true)
            end
            if math.abs(hit - src.total) >= 0.05 then
                tt:AddDoubleLine("   with your Stat Lab change", f(hit, 1) .. "%", 0.91, 0.89, 0.78, 0.4, 0.8, 1)
            end
            tt:AddDoubleLine("Melee cap vs " .. target.short, f(melee) .. "%", 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Spell cap vs " .. target.short, f(spell) .. "%", 1, 0.82, 0, 1, 1, 1)
            tt:AddLine(" ")
            tt:AddLine("That's why hit can be worth a lot now and almost nothing later: the Hit chance weight above already counts how far you are from the caps.", 0.91, 0.89, 0.78, true)
            tt:AddLine("Dodges (5%) are not misses: hit doesn't remove them.", 0.91, 0.89, 0.78, true)
            W.AddNote(tt, "Forever replaces weapon skill with Expertise (not counted here).")
        end,
    }

    local fl = select(2, H.FlurryFactor(q))
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\Ability_CriticalStrike", name = "Crit chance vs crit damage",
        sub = ("melee crit %s%% · spell crit %s%%"):format(f(q.meleeCrit or 0, 2), f(q.spellCrit or 0, 2)),
        cols = { "", "", "" },
        tooltip = function(tt)
            local c = H.Conversions(q.level)
            tt:AddLine("Crit chance vs crit damage", 1, 1, 1)
            tt:AddLine("Crit CHANCE is how OFTEN a hit is a critical hit. Crit DAMAGE is how BIG a critical hit is. Gear in Forever gives crit chance. Nothing here changes crit damage.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            tt:AddDoubleLine("Melee crit does", "double (+100%)", 1, 0.82, 0, 1, 1, 1)
            tt:AddDoubleLine("Spell crit does", "1.5× (+50%)", 1, 0.82, 0, 1, 1, 1)
            tt:AddLine(" ")
            tt:AddLine("Where crit chance comes from:", 1, 1, 1)
            tt:AddDoubleLine("   Agility gives melee crit", ("%s Agility = 1%%"):format(f(c.agi, 1)), 0.91, 0.89, 0.78, 1, 1, 1)
            tt:AddDoubleLine("   Intellect gives spell crit", ("%s Intellect = 1%%"):format(f(c.int, 1)), 0.91, 0.89, 0.78, 1, 1, 1)
            tt:AddDoubleLine("   Gear crit gives both", "1% = 1%", 0.91, 0.89, 0.78, 1, 1, 1)
            tt:AddLine(" ")
            tt:AddLine(("So 1%% crit from gear is worth a lot more than 1 Intellect, but you'd need about %s Intellect to get the same 1%% spell crit, and those %s Intellect also give mana, attack power and spell power. Per POINT, Intellect still wins."):format(f(c.int), f(c.int)), 0.91, 0.89, 0.78, true)
            if fl then
                tt:AddLine(" ")
                tt:AddLine(("Flurry %d: after a melee crit your next 3 swings are %s%% faster, so crit also means more swings (counted)."):format(fl.points, f(fl.pct)), 0.4, 0.8, 1, true)
            else
                tt:AddLine(" ")
                tt:AddLine("No Flurry found in your talents. If you take Flurry, crit gets worth more (faster swings after a crit).", 0.6, 0.6, 0.6, true)
            end
            W.AddNote(tt, (c.agiFromGame and c.intFromGame) and "Agility/Intellect numbers read from the game. Crits do ×2 (melee) / ×1.5 (spells)."
                or "Agility/Intellect per 1% use the standard Shaman rule. Crits do ×2 (melee) / ×1.5 (spells).")
        end,
    }
end

-- Cap tag for each stat on the Weights view: is the
-- stat near a point where more of it stops helping? Returns the tag text,
-- its colour code, and a longer line for the tooltip.
local NO_CAP = {
    str = "Strength only gives attack power: there's no cap.",
    int = "Intellect gives mana, spell crit and (with your talents) attack and spell power: no cap.",
    sp = "Spell power never caps.",
    heal = "Healing never caps.",
    ap = "Attack power never caps.",
    wdps = "Weapon damage never caps.",
    spi = "Spirit never caps; it only matters when mana runs short.",
}
function T.CapTag(key, q)
    local H = ns.HitCrit
    if NO_CAP[key] then return "no cap", "|cff1eff00", NO_CAP[key] end
    if key == "dodge" or key == "parry" then
        if T.AvoidWhyNot(key, q) then return nil end   -- does nothing now: the sub says why
        return "no cap", "|cff1eff00", "No cap that matters here: each 1% is another chance to reset Stormstrike."
    end
    if key == "sta" then return "no damage", "|cff999999", "Stamina is health, not damage." end
    if key == "agi" or key == "crit" then
        return "cap far away", "|cff1eff00", ("Crit only stops helping when crits would push out normal hits, far above anything gear gives. You have %s%% melee crit and %s%% spell crit."):format(
            f(q.meleeCrit or 0, 1), f(q.spellCrit or 0, 1))
    end
    if key == "hit" then
        local melee, spell = H.Caps(q)
        local mh, sh = q.hit or 0, H.SpellHit(q)
        local mLeft, sLeft = melee - mh, spell - sh
        local line = ("You have %s%% melee hit (cap %s%%) and %s%% spell hit (cap %s%%) vs %s."):format(
            f(mh, 1), f(melee), f(sh, 1), f(spell), H.Target(q).short)
        if mLeft <= 0 and sLeft <= 0 then return "over the cap", "|cffff6a5a", line .. " Both are capped: more hit does nothing." end
        if math.min(mLeft > 0 and mLeft or 99, sLeft > 0 and sLeft or 99) <= 1 then return "near the cap", "|cffffd060", line end
        local left = mLeft > 0 and mLeft or sLeft
        return ("%s%% to cap"):format(f(left, 1)), "|cffffffff", line
    end
    return nil
end

local function weightRows(p, q, opts)
    local Ro = ns.Rotation
    local w = Ro.Weights(p, T.add, opts, T.setup)
    T.lastWeights = w
    local style = w.style
    local unit = style.unit
    local base = BASE_LABEL[style.base]
    local rows = {}
    rows[#rows + 1] = { header = ("Counted in %s: 1 %s = 1.00"):format(base, base) }
    if not (w.unitGain and w.unitGain > 1e-9) then
        rows[#rows + 1] = { icon = 134400, name = "Can't work out weights yet",
            sub = ("%s does nothing for your %s mix"):format(base, style.short:lower()), cols = { "", "", "" } }
    end
    local list = {}
    for _, def in ipairs(Ro.WEIGHTS) do
        local r = w.rows[def.key]
        if r then list[#list + 1] = { def = def, r = r } end
    end
    -- Highest weight first, Stamina (an estimate) last.
    table.sort(list, function(a, b)
        if a.r.estimate ~= b.r.estimate then return not a.r.estimate end
        return (a.r.weight or -1) > (b.r.weight or -1)
    end)
    for _, x in ipairs(list) do
        local def, r = x.def, x.r
        local weight = r.weight
        local isBase = def.key == style.base
        local tag, tagCol, tagLine = T.CapTag(def.key, q)
        local sub = r.estimate and "no damage; our estimate (hover)" or T.CritHitSub(def.key, q)
            or (def.key == "spi" and spiritSub(r)) or ((def.key == "dodge" or def.key == "parry") and T.AvoidWeightSub(def.key, q, r))
            or topParts(r.byPart)
        if tag and not r.estimate then sub = tagCol .. tag .. "|r · " .. sub end
        local row = {
            icon = def.icon, name = def.label,
            nameColor = isBase and W.WHITE or nil,
            sub = sub,
            cols = { "", r.estimate and "-" or (f(r.gain, 3) .. " " .. unit), weight and f(weight, 2) or "?" },
            colColors = { W.GREY, W.GREY, r.estimate and W.ORANGE or ((weight or 0) > 0.005 and W.GREEN or W.GREY) },
            meter = weight and math.max(0, math.min(1, weight)) or 0,
        }
        row.tooltip = function(tt)
            tt:AddDoubleLine(def.label, weight and ("weight " .. f(weight, 2)) or "", 1, 1, 1, 0.12, 1, 0)
            if r.estimate then
                tt:AddLine("Stamina gives health (15 per point after the first 20), not damage, so the addon can't measure it like the others.", 1, 0.82, 0, true)
                tt:AddLine(("We set it to %s of %s: low enough that it never beats a damage stat, high enough to pick the tougher item when two items are close. You can change it in your own Pawn scale."):format(
                    f(Ro.RULES.staminaShare, 2), base), 0.91, 0.89, 0.78, true)
                return
            end
            tt:AddLine(WHAT[def.key] or "", 1, 0.82, 0, true)
            if tag then
                tt:AddLine(" ")
                tt:AddLine(tagCol .. "Cap: " .. tag .. "|r", 1, 1, 1)
                tt:AddLine(tagLine, 0.91, 0.89, 0.78, true)
            end
            if def.percent then T.PercentNote(tt, def.key, q) end
            tt:AddLine(" ")
            tt:AddDoubleLine(def.percent and ("1%% %s adds"):format((def.label:gsub(" %(per 1%%%)", ""))) or ("1 %s adds"):format(def.label),
                f(r.gain, 3) .. " " .. unit, 1, 0.82, 0, 1, 1, 1)
            for _, bp in ipairs(r.byPart or {}) do
                tt:AddDoubleLine("   " .. bp.name, (bp.gain > 0 and "+" or "") .. f(bp.gain, 3), 0.91, 0.89, 0.78, 1, 1, 1)
            end
            tt:AddDoubleLine(("1 %s adds"):format(base), f(w.unitGain or 0, 3) .. " " .. unit, 1, 0.82, 0, 1, 1, 1)
            if weight then
                tt:AddLine(("%s ÷ %s = %s"):format(f(r.gain, 3), f(w.unitGain, 3), f(weight, 2)), 0.91, 0.89, 0.78, true)
            end
            if def.key == "crit" and w.rows.mcrit and w.rows.scrit then
                tt:AddLine(" ")
                tt:AddDoubleLine("   melee part", f(w.rows.mcrit.weight or 0, 2), 0.91, 0.89, 0.78, 1, 1, 1)
                tt:AddDoubleLine("   spell part", f(w.rows.scrit.weight or 0, 2), 0.91, 0.89, 0.78, 1, 1, 1)
            end
            if def.key == "spi" then
                tt:AddLine(" ")
                W.AddMath(tt, (ns.SimMath.RegenLines(q)))
                if r.oomNow and r.oom then
                    tt:AddLine(("Fighting non-stop from full mana: you run out after %s sec now, %s sec with +%d Spirit."):format(
                        f(r.oomNow), f(r.oom), def.step), 0.91, 0.89, 0.78, true)
                elseif not r.oomNow then
                    tt:AddLine("Your mana comes back as fast as you spend it, so you never run out.", 0.91, 0.89, 0.78, true)
                end
            end
            if def.key == "int" then
                local t = ns.SimMath.TalentOpts()
                tt:AddLine(("With Mental Dexterity %d and Mental Quickness %d (your talents on the left)."):format(t.mentalDex, t.mentalQuick), 0.6, 0.6, 0.6, true)
            end
            W.AddNote(tt, "Measured by adding a little of the stat and seeing how much your TOTAL goes up, with your changes on the left.")
        end
        rows[#rows + 1] = row
    end

    T.CritHitRows(rows, w, q, p)

    -- Copy-ready text for other addons.
    rows[#rows + 1] = { header = "Copy for other addons (click a row)" }
    local pawn, plain = Ro.PawnString(w), Ro.PlainList(w)
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\INV_Misc_Note_01", name = "Pawn scale", sub = pawn,
        cols = { "", "", "copy" }, colColors = { nil, nil, W.GOLD },
        onClick = function() T.ShowCopy("Pawn scale", pawn) end,
        tooltip = function(tt)
            tt:AddLine("Pawn scale", 1, 1, 1)
            tt:AddLine("Click, then press Ctrl+C. In Pawn: Scale tab, Import, paste with Ctrl+V.", 1, 0.82, 0, true)
            tt:AddLine(pawn, 0.91, 0.89, 0.78, true)
            W.AddNote(tt, "Pawn is a free addon (CurseForge) that scores every item with your stat weights and shows a green arrow on upgrades. Import this scale once, and Pawn uses these weights everywhere.")
        end,
    }
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\INV_Misc_Book_09", name = "Plain list", sub = plain,
        cols = { "", "", "copy" }, colColors = { nil, nil, W.GOLD },
        onClick = function() T.ShowCopy("Plain list", plain) end,
        tooltip = function(tt)
            tt:AddLine("Plain list", 1, 1, 1)
            tt:AddLine("For any other gear addon, or to write down. Click, then press Ctrl+C.", 1, 0.82, 0, true)
            tt:AddLine(plain, 0.91, 0.89, 0.78, true)
        end,
    }

    -- Optional detail: where a weight comes from, part by part.
    local folded = not W.IsFolded("simlab", "weightDetailOpen")   -- folded up unless you opened it
    rows[#rows + 1] = {
        header = "Detail: what 1 point adds to each part", foldable = true, collapsed = folded,
        onClick = function()
            W.SetFolded("simlab", "weightDetailOpen", folded)
            T.Update(T.page)
        end,
    }
    if not folded then
        for _, key in ipairs({ "sp", "int", "str", "agi" }) do
            local r = w.rows[key]
            local def
            for _, d in ipairs(Ro.WEIGHTS) do if d.key == key then def = d end end
            if r and r.byPart then
                for _, bp in ipairs(r.byPart) do
                    rows[#rows + 1] = {
                        icon = def.icon, name = ("1 %s: %s"):format(def.label, bp.name),
                        sub = "part of the one number above",
                        cols = { "", f(bp.gain, 3) .. " " .. unit, w.unitGain > 0 and f(bp.gain / w.unitGain, 2) or "?" },
                        colColors = { nil, W.GREY, W.GREY },
                        tooltip = function(tt)
                            tt:AddLine(("1 %s: %s"):format(def.label, bp.name), 1, 1, 1)
                            tt:AddLine(("These rows add up to the %s weight above. They show WHERE the value comes from: a part you use a lot (or that hits hard) gets a bigger share. A part you use rarely, like Flame Shock once every 12 sec, only gets a small share."):format(def.label), 1, 0.82, 0, true)
                        end,
                    }
                end
            end
        end
    end
    return rows
end

-- A small box with the text selected, so Ctrl+C copies it.
function T.ShowCopy(title, text)
    local page = T.page
    if not page then return end
    local box = page.copyBox
    if not box then
        box = W.Panel(page)
        box:SetSize(page.list.frame:GetWidth() or 384, 74)
        box:SetPoint("BOTTOMLEFT", page.list.frame, "BOTTOMLEFT", 0, 0)
        box:SetFrameLevel((page.list.frame:GetFrameLevel() or 1) + 10)
        box.title = W.Text(box, "GameFontNormal", nil, "LEFT")
        box.title:SetPoint("TOPLEFT", 10, -8)
        box.hint = W.Text(box, "GameFontDisableSmall", nil, "LEFT")
        box.hint:SetPoint("TOPLEFT", 10, -26)
        box.hint:SetText("Press Ctrl+C to copy, then Esc to close.")
        local eb = W.Create("EditBox", nil, box, { "InputBoxTemplate" })
        eb:SetHeight(20)
        eb:SetPoint("BOTTOMLEFT", 14, 8)
        eb:SetPoint("BOTTOMRIGHT", -90, 8)
        eb:SetAutoFocus(false)
        -- Read only: typing puts the text back.
        eb:SetScript("OnTextChanged", function(self, user)
            if user and box.text then self:SetText(box.text); self:HighlightText() end
        end)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); box:Hide() end)
        eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        box.edit = eb
        local close = W.Button(box, "Close", 70)
        close:SetPoint("BOTTOMRIGHT", -8, 7)
        close:SetScript("OnClick", function() box:Hide() end)
        page.copyBox = box
    end
    box.text = text
    box.title:SetText(title)
    box.edit:SetText(text)
    box:Show()
    box.edit:SetFocus()
    box.edit:HighlightText()
end

---------------------------------------------------------------------------
-- View: My stats
---------------------------------------------------------------------------

-- Grouped. Each entry: label, key (or a
-- function), decimals, icon, unit, source key for "where it comes from".
local function spellPower(x) return x.sp and x.sp.Nature end
local STAT_GROUPS = {
    { name = "Melee", rows = {
        { "Main hand weapon", "weapon" },
        { "Weapon buff", "imbue" },
        { "Strength", "str", 0, "Interface\\Icons\\Spell_Nature_Strength", nil, "str" },
        { "Agility", "agi", 0, "Interface\\Icons\\Spell_Holy_BlessingOfAgility", nil, "agi" },
        { "Attack Power", "ap", 0, "Interface\\Icons\\Ability_Warrior_BattleShout", nil, "ap" },
        { "Melee crit", "meleeCrit", 2, "Interface\\Icons\\Ability_CriticalStrike", "%", "crit" },
        { "Melee hit", "hit", 1, "Interface\\Icons\\Ability_Marksmanship", "%", "hit" },
    } },
    { name = "Spells", rows = {
        { "Intellect", "int", 0, "Interface\\Icons\\Spell_Holy_MagicalSentry", nil, "int" },
        { "Spell Power", spellPower, 0, "Interface\\Icons\\Spell_Nature_StarFall", nil, "sp" },
        { "Healing", "healing", 0, "Interface\\Icons\\Spell_Nature_HealingTouch", nil, "heal" },
        { "Spell crit", "spellCrit", 2, "Interface\\Icons\\Spell_Fire_FlameBolt", "%", "crit" },
        { "Spell hit", function(x) return ns.HitCrit.SpellHit(x) end, 1, "Interface\\Icons\\Spell_Nature_Lightning", "%", "spellhit" },
    } },
    { name = "Mana", rows = {
        { "Max mana", "mana", 0, "Interface\\Icons\\Spell_Shadow_ManaBurn", nil, "mana" },
        { "Spirit", "spi", 0, "Interface\\Icons\\Spell_Nature_ManaRegenTotem", nil, "spi" },
    } },
    -- Not only for tanks: with Improved Stormstrike a
    -- dodge or parry can reset Stormstrike, so they add damage.
    { name = "Dodge and parry", rows = {
        { "Dodge", "dodge", 2, "Interface\\Icons\\Ability_Rogue_Feint", "%", "dodge" },
        { "Parry", "parry", 2, "Interface\\Icons\\Ability_Parry", "%", "parry" },
    } },
}
-- Old name, kept for anything that reads the flat list.
local STAT_ROWS = {}
for _, g in ipairs(STAT_GROUPS) do for _, r in ipairs(g.rows) do STAT_ROWS[#STAT_ROWS + 1] = r end end

-- Gear stats, slot by slot (read when you hover, not on every redraw).
local ITEM_KEY = { str = "str", agi = "agi", int = "int", spi = "spi", ap = "ap", sp = "sp", heal = "heal",
                   crit = "crit", hit = "hit", mana = "int" }
function T.GearBySlot(key)
    local out, sum = {}, 0
    if not (ns.Profile and ns.Profile.ItemStats) then return out, 0 end
    local k = ITEM_KEY[key]
    if not k then return out, 0 end
    for slot = 1, 18 do
        local st = ns.Profile.ItemStats("player", slot)
        local v = st and st[k]
        if v and v ~= 0 then
            out[#out + 1] = { slot = ns.SimMath.SLOT_NAMES[slot] or tostring(slot), v = v }
            sum = sum + v
        end
    end
    table.sort(out, function(a, b) return a.v > b.v end)
    return out, sum
end

-- Buffs on you that give this stat (flat numbers, as read from their text).
local BUFF_KEY = { str = "str", agi = "agi", int = "int", ap = "ap", sp = "sp", heal = "heal", crit = "crit", hit = "hit" }
local function buffsFor(key)
    local out, sum = {}, 0
    local k = BUFF_KEY[key]
    for _, b in ipairs((T.buffInfo and T.buffInfo.used) or {}) do
        local v = k and b.flat and b.flat[k]
        local pc = k and b.pct and b.pct[k]
        if v or pc then
            out[#out + 1] = { name = b.name, v = v, pct = pc }
            sum = sum + (v or 0)
        end
    end
    return out, sum
end

-- "Where it comes from" lines for one stat.
function T.StatSources(tt, src, p, total)
    if not src then return end
    local function line(name, v, unit)
        tt:AddDoubleLine("   " .. name, (v >= 0 and "" or "") .. f(v, unit == "%" and 1 or 0) .. (unit or ""), 0.91, 0.89, 0.78, 1, 1, 1)
    end
    if src == "dodge" or src == "parry" then
        T.AvoidLines(tt, src, p)
        return
    end
    tt:AddLine(" ")
    tt:AddLine("Where it comes from", 1, 0.82, 0)
    if src == "hit" or src == "spellhit" then
        local hs = ns.HitCrit.HitSources(p)
        for _, part in ipairs(hs.parts) do line(part.name .. " (" .. part.kind .. ")", part.pct, "%") end
        if math.abs(hs.other) >= 0.05 then line("Gear and anything else", hs.other, "%") end
        if #hs.parts == 0 then tt:AddLine("   (no talent or racial that mentions hit was found)", 0.6, 0.6, 0.6, true) end
        if src == "spellhit" then
            local mw = ns.Tuning and ns.Tuning.MaelstromHit(ns.TalentMods.PointsIn("Maelstrom Weapon", p)) or 0
            if mw > 0 then line("Maelstrom Weapon (spells only)", mw, "%") end
        end
        tt:AddLine("The total is the game's own number, so racials like Artisan's Precision are counted.", 0.6, 0.6, 0.6, true)
        return
    end
    local gear, gearSum = T.GearBySlot(src)
    local buffs, buffSum = buffsFor(src)
    local talent = 0
    if src == "ap" and p.apFromInt then talent = p.apFromInt; line("Mental Dexterity (Intellect as attack power)", talent) end
    if src == "sp" and p.spFromInt then talent = p.spFromInt; line("Mental Quickness (Intellect as spell power)", talent) end
    if gearSum ~= 0 then
        line("Gear", gearSum)
        local bits = {}
        for i = 1, math.min(5, #gear) do bits[#bits + 1] = gear[i].slot .. " " .. f(gear[i].v) end
        if #gear > 5 then bits[#bits + 1] = "..." end
        tt:AddLine("      " .. table.concat(bits, ", "), 0.6, 0.6, 0.6, true)
    end
    for _, b in ipairs(buffs) do
        line("Buff: " .. b.name, b.v or 0)
        if b.pct then tt:AddLine(("      and +%s%% of the total"):format(f(b.pct)), 0.6, 0.6, 0.6, true) end
    end
    if total then
        local rest = total - gearSum - buffSum - talent
        if src == "mana" or src == "spi" then
            tt:AddLine("   The rest: your level, race and Intellect (the game's own total).", 0.6, 0.6, 0.6, true)
        elseif math.abs(rest) >= 0.5 then
            local what = ({ ap = "level, Strength and the rest", crit = "base, Agility / Intellect and talents" })[src] or "base (level and race)"
            line(what:sub(1, 1):upper() .. what:sub(2), rest, (src == "crit") and "%" or nil)
        end
    end
    if T.BuffMode() == "kit" then tt:AddLine("Buff kit is on: buffs on you are taken out of Now, and the kit's buffs are put in.", 0.6, 0.6, 0.6, true)
    elseif T.GearOnly() then tt:AddLine("Gear only is on: buffs are taken out of Now.", 0.6, 0.6, 0.6, true) end
end

-- Dodge and parry as damage stats: with Improved
-- Stormstrike ("Stormstrike's cooldown has a 50/100% chance to reset each
-- time you Dodge or Parry") every dodge or parry can give you Stormstrike
-- back early. Spirit Weapons is what lets a Shaman parry, Anticipation
-- adds dodge. The math (Rotation.StrikeEvery) uses the Hits on you slider
-- under the DPS view: hits a minute x (dodge + parry) x reset chance.
-- Returns why it does nothing, or nil if it helps.
function T.AvoidWhyNot(key, q)
    local Ro = ns.Rotation
    if Ro.Style().id ~= "enh" then return "only the Melee mix uses Stormstrike" end
    local strike = Ro.StrikeEvery(q)
    if not strike then return "no Stormstrike yet" end
    if (strike.chance or 0) <= 0 then return "needs the Improved Stormstrike talent" end
    if Ro.HitsPerMin(q) <= 0 then return "no hits on you (slider under the DPS view)" end
    if key == "parry" and (strike.parry or 0) <= 0 then return "needs Spirit Weapons (a Shaman can't parry without it)" end
    return nil, strike
end

-- The short grey line under Dodge and Parry (Stats view).
function T.AvoidSub(key, q)
    local whyNot, strike = T.AvoidWhyNot(key, q)
    if whyNot then return "|cff999999no damage: " .. whyNot .. "|r" end
    return ("can reset Stormstrike (%s%% chance)"):format(f(strike.chance))
end

-- Hover lines for Dodge and Parry: the resets and the damage they add.
function T.AvoidLines(tt, key, p)
    local Ro = ns.Rotation
    local name = key == "dodge" and "dodge" or "parry"
    tt:AddLine(" ")
    tt:AddLine("What it does for your damage", 1, 0.82, 0)
    local whyNot, strike = T.AvoidWhyNot(key, p)
    if whyNot then
        tt:AddLine(("Nothing right now: %s."):format(whyNot), 0.91, 0.89, 0.78, true)
        tt:AddLine("With Improved Stormstrike (Enhancement), each dodge or parry can reset Stormstrike's cooldown, so you Stormstrike more often.", 0.6, 0.6, 0.6, true)
        return
    end
    local perMin = Ro.HitsPerMin(p)
    local resets = perMin * ((strike.dodge or 0) + (strike.parry or 0)) / 100 * strike.chance / 100
    local cd = strike.cd or 8
    local more = 60 / strike.every - 60 / cd
    tt:AddLine(("Improved Stormstrike: %s%% chance to reset Stormstrike on each dodge or parry."):format(f(strike.chance)), 0.91, 0.89, 0.78, true)
    tt:AddDoubleLine("Hits on you a minute", f(perMin) .. " (slider under DPS)", 0.91, 0.89, 0.78, 1, 1, 1)
    tt:AddDoubleLine("Dodge + parry", ("%s%% + %s%%"):format(f(strike.dodge, 1), f(strike.parry, 1)), 0.91, 0.89, 0.78, 1, 1, 1)
    tt:AddDoubleLine("Resets a minute", f(resets, 2), 0.91, 0.89, 0.78, 1, 1, 1)
    tt:AddDoubleLine("Stormstrike every", ("%s sec (cooldown %s)"):format(f(strike.every, 1), f(cd)), 0.91, 0.89, 0.78, 1, 1, 1)
    tt:AddDoubleLine("Extra Stormstrikes a minute", "+" .. f(more, 2), 0.91, 0.89, 0.78, 0.12, 1, 0)
    -- The damage: your total with this stat vs without it.
    local without = setmetatable({ [key] = 0 }, { __index = p })
    local okA, a = pcall(Ro.Total, p, { style = Ro.Style(), setup = T.setup })
    local okB, b = pcall(Ro.Total, without, { style = Ro.Style(), setup = T.setup })
    if okA and okB and a and b then
        tt:AddDoubleLine(("Your %s adds"):format(name), "+" .. f(a.total - b.total, 1) .. " DPS", 1, 0.82, 0, 0.12, 1, 0)
    end
    tt:AddLine("More Stormstrikes also means more Maelstrom stacks and more +20% spells. See Dodge and Parry on the Weights view for 1% more.", 0.6, 0.6, 0.6, true)
    if key == "dodge" then
        tt:AddLine("Agility and Anticipation give dodge (the game's number already has them).", 0.6, 0.6, 0.6, true)
    else
        tt:AddLine("A Shaman can only parry with Spirit Weapons (already in the game's number).", 0.6, 0.6, 0.6, true)
    end
    W.AddNote(tt, "Assumes you Stormstrike right after a reset, and that the hits on you go on all fight.")
end

local function weaponText(w)
    if not (w and w.min and w.max) then return "none" end
    return ("%s - %s @ %s"):format(f(w.min), f(w.max), f(w.speed or 0, 2))
end

local function statRows(p, q, why)
    local rows = {}
    for _, g in ipairs(STAT_GROUPS) do
        local groupRows = {}
        for _, s in ipairs(g.rows) do
            if s[2] == "imbue" then
                local setup, best = T.setup, T.bestSetup
                if setup then
                    groupRows[#groupRows + 1] = {
                        icon = "Interface\\Icons\\Spell_Nature_Cyclone", name = s[1],
                        sub = setup.short .. (setup.picked and (setup.isBest and " (your pick, also the best)" or " |cffff8000(your pick, not the best)|r") or " (best, from the Weapon Buffs tab)"),
                        cols = { "", "", "" },
                        onClick = function() T.CycleWeapon() end,
                        tooltip = function(tt)
                            T.WeaponTooltip(tt, setup, best)
                            tt:AddLine("Click to pick another one (same as the Weapon button under the DPS view).", 0.6, 0.6, 0.6, true)
                        end,
                    }
                end
            elseif s[2] == "weapon" then
                local w, wt = p.weapon, T.SetWeapon() or q.weapon or p.weapon
                if w then
                    local a, b = weaponText(w), weaponText(wt)
                    groupRows[#groupRows + 1] = {
                        icon = "Interface\\Icons\\INV_Sword_04", name = s[1],
                        sub = a == b and a or (a .. "  |cff1eff00try: " .. b .. "|r"),
                        cols = { "", "", a == b and "-" or "new" }, colColors = { nil, nil, a == b and W.GREY or W.GREEN },
                        tooltip = function(tt)
                            tt:AddLine(s[1], 1, 1, 1)
                            tt:AddDoubleLine("Now", a, 1, 0.82, 0, 1, 1, 1)
                            if a ~= b then tt:AddDoubleLine("Test set", b, 1, 0.82, 0, 0.12, 1, 0) end
                            tt:AddLine("Damage per swing (lowest - highest) and seconds per swing, read from the game. Windfury, Stormstrike and every swing use it.", 0.91, 0.89, 0.78, true)
                        end,
                    }
                end
            else
                local get = type(s[2]) == "function" and s[2] or function(x) return x[s[2]] end
                if get(p) ~= nil then   -- skip stats the game didn't give us
                    local va, vb = get(p) or 0, get(q) or 0
                    local unit = s[5] or ""
                    local d = vb - va
                    local dCol = math.abs(d) < 0.005 and W.GREY or (d > 0 and W.GREEN or { 1, 0.29, 0.23 })
                    groupRows[#groupRows + 1] = {
                        icon = s[4], name = s[1], sub = (s[6] == "dodge" or s[6] == "parry") and T.AvoidSub(s[6], q) or "",
                        cols = { f(va, s[3]) .. unit, f(vb, s[3]) .. unit, math.abs(d) < 0.005 and "-" or ((d > 0 and "+" or "") .. f(d, s[3]) .. unit) },
                        colColors = { W.GREY, W.WHITE, dCol },
                        tooltip = function(tt)
                            tt:AddDoubleLine(s[1], f(vb, s[3]) .. unit, 1, 1, 1, 1, 1, 1)
                            tt:AddDoubleLine(T.BuffMode() == "kit" and "Now (gear + buff kit)" or T.GearOnly() and "Now (gear only, buffs taken out)" or "Now (from the game, with your buffs)",
                                f(va, s[3]) .. unit, 1, 0.82, 0, 1, 1, 1)
                            T.StatSources(tt, s[6], p, va)
                            T.TestSources(tt, s[6])
                            addWhy(tt, why)
                        end,
                    }
                end
            end
        end
        if #groupRows > 0 then
            rows[#rows + 1] = { header = g.name }
            for _, r in ipairs(groupRows) do rows[#rows + 1] = r end
        end
    end
    -- Racials.
    local racials = ns.HitCrit.Racials and ns.HitCrit.Racials() or {}
    if #racials > 0 then
        rows[#rows + 1] = { header = "Racials" }
        for _, r in ipairs(racials) do
            rows[#rows + 1] = {
                icon = "Interface\\Icons\\Spell_Shadow_Teleport", name = r.name,
                sub = r.what .. (r.source == "web" and " · standard value" or ""),
                cols = { "", "", "" },
                tooltip = function(tt)
                    tt:AddLine(r.name, 1, 1, 1)
                    if r.text then tt:AddLine(r.text, 1, 0.82, 0, true) end
                    local fx = r.fx or {}
                    if fx.hit then tt:AddLine("Already inside the game's hit number (Melee hit and Spell hit above).", 0.91, 0.89, 0.78, true) end
                    if fx.vs then tt:AddLine(("Counted when you switch on \"%s\" under the DPS view (not vs a raid boss)."):format(fx.vs.kind), 0.91, 0.89, 0.78, true) end
                    if fx.cdPower or fx.cdSpeed then tt:AddLine("Counted when you switch on \"Cooldowns\" under the DPS view: pressed at the start of the fight and each time it comes back.", 0.91, 0.89, 0.78, true) end
                    if fx.haste then tt:AddLine("Already inside the swing speed (and cast times) the game gives, so nothing is added on top.", 0.91, 0.89, 0.78, true) end
                    if fx.health then tt:AddLine("Health only: it doesn't change your damage.", 0.91, 0.89, 0.78, true) end
                    if r.source == "web" then W.AddNote(tt, "Your spell book didn't list racials, so this is the standard value.") end
                end,
            }
        end
    end
    return rows
end

---------------------------------------------------------------------------
-- Update
---------------------------------------------------------------------------

-- v1.0.3: the first time the Stat Lab opens after you log in (or
-- /reload), it starts from your character as it is now:
--   talents  = the ones you really have (anything you tried is undone)
--   Play     = your spec, from where your talent points are
--   Enemy    = Same level, Buffs = On me now, fight = 20 sec
--   views    = Stats on the right, the stat sliders on the left
-- Your buff kit switches and test gear are kept. Settings can turn this
-- off ("Stat Lab starts from my character"); then it remembers your picks.
function T.FreshStart()
    local db = ns.db()
    if db.simFreshStart == false then return end
    local S = ns.SimMath
    if ns.TalentMods then ns.TalentMods.Reset() end   -- read your talents again now
    S.ResetTalents()
    local real = ns.TalentMods and ns.TalentMods.RealPoints()
    local spec = real and select(1, S.SpecOf(real))
    if spec and ns.Rotation.STYLE_BY_ID[spec] then db.simStyle = spec end
    db.simTarget = "same"
    db.simBuffs = "with"
    db.simFight = ns.Rotation.FIGHT.same.default
    db.simView = "stats"
    db.simLeftMode = "stats"
    T.add = S.Empty()
end

function T.Update(page)
    if not T.freshDone then
        T.freshDone = true
        pcall(T.FreshStart)
    end
    T.add = T.add or ns.SimMath.Empty()
    local db = ns.db()
    local metric = METRICS[T.metric]
    local viewId = T.View()
    local view = VIEW_BY_ID[viewId]

    -- The picked view's button stays lit.
    for id, b in pairs(page.viewButtons) do
        if id == viewId then b:LockHighlight() else b:UnlockHighlight() end
    end
    page.list:SetNameTitle(view.title)
    local cols = view.cols
    -- With a test set, "With it" is the set.
    if T.SetCount() > 0 and cols[2] == "With it" then cols = { cols[1], "Test set", cols[3] } end
    page.list:SetColumnTitles(cols)
    page.metric:SetShown(viewId == "spells")
    page.metric:SetText("Show: " .. metric.name)
    -- The DPS view has the mix bar under the list (the list gets shorter).
    local mixShown = viewId == "total"
    if mixShown ~= page.mixShown then
        page.mixShown = mixShown
        page.list:Resize(page.list.width, page.list.baseH + (page.extraH or 0) - (mixShown and T.MIX_H or 0))
    end
    page.mixBar:SetShown(mixShown)
    page.note:ClearAllPoints()
    page.note:SetPoint("BOTTOMLEFT", mixShown and page.mixBar or page.list.frame, "BOTTOMLEFT", 0, mixShown and -18 or -20)
    page.note:SetPoint("RIGHT", viewId == "spells" and -158 or 0, 0)
    page.noteHot:ClearAllPoints()
    page.noteHot:SetPoint("TOPLEFT", mixShown and page.mixBar or page.list.frame, "BOTTOMLEFT", 0, -2)
    page.noteHot:SetPoint("RIGHT", viewId == "spells" and -158 or 0, 0)

    for key, row in pairs(page.sliders) do row:Set(T.add[key] or 0, false) end
    updateItemBox(page)
    if page.copyBox and viewId ~= "weights" then page.copyBox:Hide() end

    -- Talents: read from your character unless you changed them.
    local S = ns.SimMath
    local anyChanged = false
    for _, t in ipairs(S.TALENTS) do anyChanged = anyChanged or S.Talent(t.key).changed end

    -- Stats or Talents mode, and the full talent list.
    local mode = ns.db().simLeftMode
    if mode ~= "talents" and mode ~= "buffs" then mode = "stats" end
    page.statsBox:SetShown(mode == "stats")
    page.talentsBox:SetShown(mode == "talents")
    page.kitBox:SetShown(mode == "buffs")
    if mode == "buffs" then
        local styleId = ns.Rotation.Style().id
        local withMode = T.BuffMode() == "with"
        local rows, onCount = T.KitRows(styleId)
        page.kitList:SetRows(rows)
        page.kitList:SetNameTitle(withMode and "Buffs on you right now" or "Click a buff to switch it")
        local pre = (not withMode) and ns.db().kitPreset
        for id, b in pairs(page.kitPresets) do
            if id == pre then b:LockHighlight() else b:UnlockHighlight() end
        end
        local n = 0
        for _ in pairs(ns.BuffMath.KitState(styleId)) do n = n + 1 end
        local low = ns.BuffMath.KitLevelWarning() ~= nil
        if withMode then
            page.kitInfo:SetText(("|cff20ff20%d on you now|r · already counted in Now"):format(onCount or 0))
        else
            page.kitInfo:SetText(T.BuffMode() == "kit" and (low and "%d on · |cffff8000grey = level 60 number, too high for you|r" or "%d on · white = seen in game, grey = web number"):format(n)
                or "|cffff8000Not used now (Buffs = Gear only). Saved for Buff kit.|r")
        end
    end
    for id, b in pairs(page.modeButtons) do
        if id == mode then b:LockHighlight() else b:UnlockHighlight() end
    end
    local list = S.SpecTalents()
    local n = #page.talentList
    page.talentOffset = math.max(0, math.min(page.talentOffset or 0, math.max(0, #list - n)))
    for i, row in ipairs(page.talentList) do
        local entry = list[page.talentOffset + i]
        row:SetShown(entry ~= nil)
        if entry then
            local info = S.SlotTalent(entry)
            local tree = S.TreeOf(info.name)
            local c = TREE_COLOR[tree] or { 1, 0.82, 0 }
            row.label:SetText(info.name)
            row:SetRange(0, info.max)
            row:Set(info.set, false)
            if row.check.SetChecked then row.check:SetChecked(info.on) end
            if info.on then row.label:SetTextColor(c[1], c[2], c[3]) else row.label:SetTextColor(0.6, 0.6, 0.6) end
        end
    end
    local first, last = page.talentOffset + 1, math.min(#list, page.talentOffset + n)
    page.talentPos:SetText(("%d-%d of %d"):format(first, last, #list))
    if page.talentOffset > 0 then page.talentPrev:Enable() else page.talentPrev:Disable() end
    if last < #list then page.talentNext:Enable() else page.talentNext:Disable() end
    do
        local pts = S.TryPoints()
        local level = UnitLevel and UnitLevel("player") or 60
        local spent, allowed, problems = S.BuildCheck(pts, level)
        local per = S.TreePoints(pts)
        local txt = ("Points %d/%d · %d/%d/%d"):format(spent, allowed, per.Elemental, per.Enhancement, per.Restoration)
        if #problems > 0 then txt = txt .. " · |cffff8000can't exist|r" end
        page.talentInfo.text:SetText(txt)
    end
    anyChanged = anyChanged or S.AnyTalentChanged()
    if anyChanged then page.talentListReal:Enable() else page.talentListReal:Disable() end
    local style = ns.Rotation.Style()
    for id, b in pairs(page.styleButtons) do
        if id == style.id then b:LockHighlight() else b:UnlockHighlight() end
    end
    T.FightRange(page)
    -- The weapon buff + totem for every number below (melee only).
    T.setup, T.bestSetup = T.SetupFor(style)

    -- "Now": your character, against the same target as "Try", with or
    -- without the buffs you have on right now.
    local p, buffInfo = T.Baseline()
    T.buffInfo = buffInfo
    lightSwitch(page.buffButtons, buffInfo.mode or (buffInfo.gear and "gear" or "with"))
    lightSwitch(page.enemyButtons, p.target == "boss" and "boss" or "same")
    local opts = S.TalentOpts()
    opts.weapon = T.SetWeapon()
    local q, why = S.Apply(p, T.add, opts)
    T.lastQ = q
    -- The answer for the top bar: your whole mix now vs with your changes
    -- (only when something is changed).
    T.answer = nil
    local changed = T.SetCount() > 0 or anyChanged or T.SetWeapon() ~= nil
    if not changed then
        for _, v in pairs(T.add) do
            if type(v) == "number" and math.abs(v) >= 0.001 then changed = true break end
        end
    end
    if changed then
        local ok, a, b = pcall(function()
            local Ro = ns.Rotation
            return Ro.Total(p, { style = style, setup = T.setup }), Ro.Total(q, { style = style, setup = T.setup })
        end)
        if ok and a and b and a.total and b.total then
            T.answer = { now = a.total, with = b.total, unit = style.unit }
        end
    end
    updateItemBox(page)
    if mixShown then T.UpdateMix(page, q, style) end
    -- The line under the list: what "Now" means. (The view's hint is in
    -- the view button's tooltip and the Help button.)
    page.note:SetText(T.ContextText(buffInfo, p) .. ".")

    local rows
    if viewId == "weights" then
        rows = weightRows(p, q, opts)
    elseif viewId == "stats" then
        rows = statRows(p, q, why)
    elseif viewId == "spells" then
        rows = spellRows(p, q, why, metric)
    elseif viewId == "talents" then
        rows = talentRows(p, q, why, opts)
    else
        rows = totalRows(p, q, why, opts)
    end
    page.list:SetRows(rows)
end
