-- The Earthen Shrink: the main window
--
-- Uses the game's own "portrait frame" (the same metal frame, round portrait
-- and red close button as the Group Finder). Like the Group Finder, the
-- sections are big buttons down the left side, each with a round WoW icon.

local _, ns = ...
local W = ns.Widgets
local UI = {}
ns.UI = UI
ns.Tabs = ns.Tabs or {}

UI.SIDEBAR_W = 178
UI.CONTENT_W = 692                                  -- width every tab builds its page for
UI.WIDTH = UI.SIDEBAR_W + UI.CONTENT_W + 40
UI.HEIGHT = 542                                    -- leaves every page 426 tall, plus a strip for the resize grip

-- The app's own icon (also used in the AddOn list and the round portrait).
UI.APP_ICON = "Interface\\Icons\\Spell_Nature_Lightning"

-- icon = a normal WoW icon file, so it looks like the game's own buttons.
local TAB_ORDER = {
    { id = "weapon",  title = "Weapon Buffs", head = "Weapon Buffs",     icon = "Interface\\Icons\\Spell_Nature_Cyclone" },
    { id = "spells",  title = "Spells",       head = "Damage Per Mana",  icon = "Interface\\Icons\\Spell_Nature_ChainLightning" },
    { id = "healing", title = "Healing",      head = "Healing Per Mana", icon = "Interface\\Icons\\Spell_Nature_MagicImmunity" },
    { id = "totems",  title = "Totems",       head = "Totems",           icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem" },
    { id = "simlab",  title = "Stat Lab",      head = "Stat Lab",          icon = "Interface\\Icons\\INV_Misc_Gear_01" },
    { id = "coef",    title = "SP Test",      head = "Spell Power Test", icon = "Interface\\Icons\\Trade_Alchemy" },
    { id = "inspect", title = "Inspect",      head = "Inspect",          icon = "Interface\\Icons\\INV_Misc_Spyglass_03" },
}

local frame, current

-- How big the window can be made with the corner grip (1 = normal size).
UI.MIN_SCALE = 0.65
UI.MAX_SCALE = 1.6
-- How much wider / taller the right and bottom edges can make it (Angel,
-- 2026-12-05). This adds room; it doesn't make things bigger.
UI.MAX_EXTRA_W = 560
UI.MAX_EXTRA_H = 400

---------------------------------------------------------------------------
-- One button on the left side: round icon in a bronze ring, gold name
---------------------------------------------------------------------------

local ICON = 34

local function sideButton(parent, t, i)
    local b = W.Create("Button", nil, parent, { "BackdropTemplate" })
    b:SetSize(UI.SIDEBAR_W - 8, 52)
    b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 56)
    if b.SetBackdrop then
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        b:SetBackdropColor(0.07, 0.08, 0.11, 0.95)
        b:SetBackdropBorderColor(0.2, 0.22, 0.27, 1)
    end

    -- Blue glow when this section is open (same blue as a picked list row).
    b.selected = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    b.selected:SetPoint("TOPLEFT", 1, -1)
    b.selected:SetPoint("BOTTOMRIGHT", -1, 1)
    b.selected:SetColorTexture(0.2, 0.46, 0.8, 0.45)
    b.selected:Hide()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", -1, 1)
    hl:SetColorTexture(1, 1, 1, 0.07)

    -- The icon, cut into a circle.
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(ICON, ICON)
    b.icon:SetPoint("LEFT", 12, 0)
    b.icon:SetTexture(t.icon)
    if not (b.icon.SetMask and pcall(b.icon.SetMask, b.icon, "Interface\\CharacterFrame\\TempPortraitAlphaMask")) then
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    -- The bronze ring that minimap buttons use. The ring sits off-centre in
    -- its picture, so it's placed from the icon's centre (same sizes as the
    -- minimap-button library most addons use, just scaled up).
    b.ring = b:CreateTexture(nil, "OVERLAY")
    b.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    b.ring:SetSize(ICON * 50 / 18, ICON * 50 / 18)
    b.ring:SetPoint("TOPLEFT", b.icon, "CENTER", -ICON * 15.5 / 18, ICON * 15.5 / 18)

    b.label = W.Text(b, "GameFontNormal", 14, "LEFT")
    b.label:SetPoint("LEFT", b.icon, "RIGHT", 14, 0)
    b.label:SetPoint("RIGHT", -6, 0)
    b.label:SetText(t.title)

    function b:SetSelected(on)
        self.selected:SetShown(on)
        if on then self.label:SetTextColor(1, 1, 1) else self.label:SetTextColor(1, 0.82, 0) end
    end
    b:SetScript("OnClick", function() UI.Show(t.id) end)
    return b
end

---------------------------------------------------------------------------
-- The resize grip in the bottom-right corner
---------------------------------------------------------------------------
-- Drag it to make the whole window bigger or smaller. Everything inside
-- grows or shrinks together (like changing the UI scale for just this
-- window), so the pages keep their layout and nothing can overlap.
-- The top-left corner stays where it is while you drag.
-- Double-click or right-click the grip to go back to normal size.

-- Room added with the right and bottom edges (0, 0 = normal).
function UI.Extra()
    local db = ns.db()
    local w = math.max(0, math.min(UI.MAX_EXTRA_W, tonumber(db.windowExtraW) or 0))
    local h = math.max(0, math.min(UI.MAX_EXTRA_H, tonumber(db.windowExtraH) or 0))
    return w, h
end
-- The window's size now (before the scale).
function UI.Size()
    local w, h = UI.Extra()
    return UI.WIDTH + w, UI.HEIGHT + h
end

local function clampScale(s)
    local maxS = UI.MAX_SCALE
    -- Never bigger than the screen.
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    if sw and sh and sw > 0 and sh > 0 then
        local w, h = UI.Size()
        maxS = math.min(maxS, sw / w, sh / h)
    end
    return math.max(UI.MIN_SCALE, math.min(maxS, s))
end

-- Changes the scale but keeps the top-left corner in the same spot.
local function setScale(s)
    s = clampScale(s)
    local old = frame:GetScale() or 1
    local left, top = frame:GetLeft(), frame:GetTop()
    frame:SetScale(s)
    if left and top then
        frame:ClearAllPoints()
        -- Positions are measured in the window's own scale, so convert.
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / s, top * old / s)
    end
    ns.db().windowScale = s
end
UI.SetScale = function(s) if frame then setScale(s) end end

local function buildGrip()
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local startX, startY, startScale, startW, startH
    local function cursor()
        local x, y = GetCursorPosition()
        local ui = UIParent:GetEffectiveScale() or 1
        return x / ui, y / ui
    end
    grip:SetScript("OnMouseDown", function(self, mouse)
        if mouse ~= "LeftButton" then return end
        startX, startY = cursor()
        startScale = frame:GetScale() or 1
        local baseW, baseH = UI.Size()
        startW, startH = baseW * startScale, baseH * startScale
        self:SetScript("OnUpdate", function()
            local x, y = cursor()
            -- How big the window would be if it followed the mouse; use
            -- whichever of width or height grew more, so it keeps its shape.
            local s = math.max((startW + x - startX) / baseW, (startH + startY - y) / baseH)
            setScale(s)
        end)
    end)
    grip:SetScript("OnMouseUp", function(self)
        self:SetScript("OnUpdate", nil)
    end)
    grip:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then UI.ResetSize() end
    end)
    grip:SetScript("OnDoubleClick", function() UI.ResetSize() end)
    grip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Resize", 1, 1, 1)
        GameTooltip:AddLine("Drag the corner to make everything bigger or smaller.", 1, 0.82, 0, true)
        GameTooltip:AddLine("Drag the right edge for a wider window, the bottom edge for a taller one. Lists get the extra room.", 1, 0.82, 0, true)
        GameTooltip:AddLine("Right-click: back to normal size.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.grip = grip
end

---------------------------------------------------------------------------
-- The right and bottom edges: more room, same size of text
---------------------------------------------------------------------------
-- The corner grip scales everything. The edges only add room: the right
-- edge makes the window wider, the bottom edge taller. Each page gets
-- told (tab.Resize), and its list stretches into the new space; the
-- rest of the page stays as it was, so nothing can overlap.

-- What a page does when the window gets more room. A tab can have its own
-- Resize; otherwise its list (if it has one) gets the extra width and height.
local function resizePage(id, page, w, h)
    local tab = ns.Tabs[id]
    if tab and tab.Resize then
        local ok, err = pcall(tab.Resize, page, w, h)
        if not ok then ns.say("|cffff4a3awindow error:|r " .. tostring(err)) end
    elseif page.list and page.list.Resize then
        page.list:Resize(page.list.baseW + w, page.list.baseH + h)
    end
end

-- Sets the extra room (clamped), keeps the top-left corner still, and
-- lets every page know.
function UI.SetExtra(w, h)
    local db = ns.db()
    local maxW, maxH = UI.MAX_EXTRA_W, UI.MAX_EXTRA_H
    -- Never bigger than the screen.
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    local sc = frame and frame:GetScale() or 1
    if sw and sh and sw > 0 and sh > 0 and sc and sc > 0 then
        maxW = math.max(0, math.min(maxW, sw / sc - UI.WIDTH))
        maxH = math.max(0, math.min(maxH, sh / sc - UI.HEIGHT))
    end
    db.windowExtraW = math.floor(math.max(0, math.min(maxW, w or 0)) + 0.5)
    db.windowExtraH = math.floor(math.max(0, math.min(maxH, h or 0)) + 0.5)
    if not frame then return end
    w, h = UI.Extra()
    local left, top = frame:GetLeft(), frame:GetTop()
    frame:SetSize(UI.WIDTH + w, UI.HEIGHT + h)
    if left and top then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    for _, t in ipairs(TAB_ORDER) do resizePage(t.id, frame.pages[t.id], w, h) end
end

-- Back to the normal size: no extra room, scale 1.
function UI.ResetSize()
    UI.SetExtra(0, 0)
    if frame then setScale(1) end
end

-- One edge you can drag. which = "right" or "bottom".
local function buildEdge(which)
    local e = CreateFrame("Frame", nil, frame)
    if which == "right" then
        e:SetPoint("TOPRIGHT", 2, -60)
        e:SetPoint("BOTTOMRIGHT", 2, 24)   -- stops above the corner grip
        e:SetWidth(8)
    else
        e:SetPoint("BOTTOMLEFT", 24, -2)
        e:SetPoint("BOTTOMRIGHT", -24, -2)  -- stops left of the corner grip
        e:SetHeight(8)
    end
    e:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
    e:EnableMouse(true)
    -- A thin gold line shows while the mouse is on the edge.
    local line = e:CreateTexture(nil, "OVERLAY")
    if which == "right" then
        line:SetPoint("TOP"); line:SetPoint("BOTTOM"); line:SetWidth(2)
    else
        line:SetPoint("LEFT"); line:SetPoint("RIGHT"); line:SetHeight(2)
    end
    line:SetColorTexture(1, 0.82, 0, 0.6)
    line:Hide()

    local function cursor()
        local x, y = GetCursorPosition()
        -- In the window's own units, so the edge follows the mouse at any scale.
        local sc = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or 1
        if not sc or sc <= 0 then sc = 1 end
        return x / sc, y / sc
    end
    local startX, startY, startW, startH
    e:SetScript("OnMouseDown", function(self, mouse)
        if mouse ~= "LeftButton" then return end
        startX, startY = cursor()
        startW, startH = UI.Extra()
        self.dragging = true
        self:SetScript("OnUpdate", function()
            local x, y = cursor()
            if which == "right" then UI.SetExtra(startW + x - startX, startH)
            else UI.SetExtra(startW, startH + startY - y) end
        end)
    end)
    e:SetScript("OnMouseUp", function(self)
        self.dragging = false
        self:SetScript("OnUpdate", nil)
        if not self:IsMouseOver() then line:Hide() end
        UI.Update()
    end)
    e:SetScript("OnEnter", function(self)
        line:Show()
        GameTooltip:SetOwner(self, which == "right" and "ANCHOR_RIGHT" or "ANCHOR_BOTTOM")
        GameTooltip:AddLine(which == "right" and "Wider" or "Taller", 1, 1, 1)
        GameTooltip:AddLine(which == "right" and "Drag to make the window wider. Lists get the extra room."
            or "Drag to make the window taller. Lists show more rows.", 1, 0.82, 0, true)
        GameTooltip:AddLine("Right-click the corner: back to normal size.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    e:SetScript("OnLeave", function(self)
        if not self.dragging then line:Hide() end
        GameTooltip:Hide()
    end)
    return e
end

---------------------------------------------------------------------------
-- Totem mode button, just left of the X
---------------------------------------------------------------------------
-- Shrinks the addon to the small totem box (UI/TotemMode.lua). The X still
-- closes everything like before.

local function buildTotemModeButton()
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(22, 22)
    local close = frame.CloseButton or frame.closeButton
    if close then
        b:SetPoint("RIGHT", close, "LEFT", -2, 0)
    else
        b:SetPoint("TOPRIGHT", -30, -4)
    end
    b:SetFrameLevel((frame:GetFrameLevel() or 1) + 10)
    -- The game's own red "make smaller" button if this client has it,
    -- otherwise the Mana Spring Totem icon in a thin frame.
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    if tex.SetAtlas and tex:SetAtlas("RedButton-Condense") then
        b:SetNormalTexture(tex)
        local pushed = b:CreateTexture(nil, "ARTWORK")
        pushed:SetAllPoints()
        if pushed:SetAtlas("RedButton-Condense-Pressed") then b:SetPushedTexture(pushed) end
    else
        tex:SetTexture("Interface\\Icons\\Spell_Nature_ManaRegenTotem")
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b:SetSize(18, 18)
        local edge = b:CreateTexture(nil, "BACKGROUND")
        edge:SetPoint("TOPLEFT", -1, 1)
        edge:SetPoint("BOTTOMRIGHT", 1, -1)
        edge:SetColorTexture(1, 0.82, 0, 0.6)
    end
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.2)
    b:SetScript("OnClick", function() ns.TotemMode.Minimize() end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Totem mode", 1, 1, 1)
        GameTooltip:AddLine("Shrinks the addon to a small box with just your 4 totems, their timers and ticks. Hover a totem there for the details.", 1, 0.82, 0, true)
        GameTooltip:AddLine("The X closes everything like before. Also: /es tm", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.totemMode = b
end

local function build()
    frame = W.Create("Frame", "TheEarthenShrinkFrame", UIParent,
        { "PortraitFrameTemplate", "ButtonFrameTemplate", "BasicFrameTemplateWithInset" })
    frame:SetSize(UI.WIDTH, UI.HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    -- Escape closes it, like other game windows.
    table.insert(UISpecialFrames, "TheEarthenShrinkFrame")

    if frame.SetTitle then pcall(frame.SetTitle, frame, "The Earthen Shrink")
    elseif frame.TitleText then frame.TitleText:SetText("The Earthen Shrink") end
    -- The app's icon in the round portrait (top left).
    if frame.SetPortraitToAsset then pcall(frame.SetPortraitToAsset, frame, UI.APP_ICON)
    elseif frame.portrait and SetPortraitToTexture then SetPortraitToTexture(frame.portrait, UI.APP_ICON) end

    -- Dark background behind everything, then a darker strip for the sidebar.
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    bg:SetPoint("TOPLEFT", 8, -60)
    bg:SetPoint("BOTTOMRIGHT", -6, 6)
    bg:SetColorTexture(0.04, 0.06, 0.08, 0.95)

    local side = CreateFrame("Frame", nil, frame)
    side:SetPoint("TOPLEFT", 10, -62)
    side:SetPoint("BOTTOMLEFT", 10, 8)
    side:SetWidth(UI.SIDEBAR_W)
    local sbg = side:CreateTexture(nil, "BACKGROUND", nil, 2)
    sbg:SetAllPoints()
    sbg:SetColorTexture(0.02, 0.03, 0.04, 0.9)
    local edge = side:CreateTexture(nil, "BORDER")
    edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetWidth(1)
    edge:SetColorTexture(0.25, 0.27, 0.32, 1)
    frame.side = side

    -- Gold heading over the page, like "DUNGEONS & RAIDS" in the Group Finder.
    local left = UI.SIDEBAR_W + 24
    frame.head = W.Text(frame, "GameFontNormalLarge", 16, "LEFT")
    frame.head:SetPoint("TOPLEFT", left, -68)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", left, -88)
    rule:SetPoint("TOPRIGHT", -14, -88)
    rule:SetHeight(1)
    rule:SetColorTexture(1, 0.82, 0, 0.25)

    frame.pages = {}
    frame.buttons = {}
    for i, t in ipairs(TAB_ORDER) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", left, -94)
        page:SetPoint("BOTTOMRIGHT", -12, 22)   -- 22: keeps the resize grip clear of the page
        page:Hide()
        frame.pages[t.id] = page
        if ns.Tabs[t.id] then ns.Tabs[t.id].Build(page) end
        frame.buttons[t.id] = sideButton(side, t, i)
    end

    buildGrip()
    frame.rightEdge = buildEdge("right")
    frame.bottomEdge = buildEdge("bottom")
    buildTotemModeButton()
    -- The extra room you gave it last time.
    local ew, eh = UI.Extra()
    if ew > 0 or eh > 0 then UI.SetExtra(ew, eh) end
    -- The size you picked last time.
    local saved = tonumber(ns.db().windowScale)
    if saved and saved ~= 1 then frame:SetScale(clampScale(saved)) end

    -- Version, bottom of the sidebar.
    local ver = W.Text(side, "GameFontDisableSmall", nil, "CENTER")
    ver:SetPoint("BOTTOM", 0, 6)
    ver:SetText("v" .. ns.VERSION .. "  ·  /es")

    ns.onRefresh(function()
        if frame:IsShown() then UI.Update() end
    end)
end

function UI.Update()
    if not frame or not current then return end
    if ns.inCombat() then return end   -- numbers are hidden in combat; update after
    local tab = ns.Tabs[current]
    if tab and tab.Update then
        local ok, err = pcall(tab.Update, frame.pages[current])
        if not ok then ns.say("|cffff4a3awindow error:|r " .. tostring(err)) end
    end
end

function UI.Show(id)
    if ns.startNow then ns.startNow() end   -- opened during the quiet start? load now
    if not frame then build() end
    current = id or current or "weapon"
    for _, t in ipairs(TAB_ORDER) do
        local on = t.id == current
        frame.pages[t.id]:SetShown(on)
        frame.buttons[t.id]:SetSelected(on)
        if on then frame.head:SetText(t.head:upper()) end
    end
    frame:Show()
    UI.Update()
end

-- True when the window is open on this section.
function UI.IsShowing(id)
    return frame and frame:IsShown() and current == id or false
end

function UI.Hide()
    if frame then frame:Hide() end
end

function UI.Toggle()
    if frame and frame:IsShown() then frame:Hide() else UI.Show() end
end
