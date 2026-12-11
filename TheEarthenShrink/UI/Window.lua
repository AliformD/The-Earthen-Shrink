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
-- group = the small heading above it in the sidebar. sub = one line under
-- the page heading that says what the page tells you.
-- side = "bottom": sits at the bottom of the sidebar (Settings).
-- side = "none": not in the sidebar (the welcome page).
local TAB_ORDER = {
    { id = "weapon",  title = "Weapon Buffs", group = "Damage", icon = "Interface\\Icons\\Spell_Nature_Cyclone",
      sub = "Which weapon buff and totem add the most damage." },
    { id = "spells",  title = "Spells",       icon = "Interface\\Icons\\Spell_Nature_ChainLightning",
      sub = "Which spell and rank gives the most damage for your mana." },
    { id = "totems",  title = "Totems",       icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem",
      sub = "Totem timers, and which totems pay back their mana." },
    { id = "healing", title = "Healing",      group = "Healing", icon = "Interface\\Icons\\Spell_Nature_MagicImmunity",
      sub = "Which heal gives the most healing for your mana." },
    { id = "simlab",  title = "Stat Lab",     group = "Plan", icon = "Interface\\Icons\\INV_Misc_Gear_01",
      sub = "Try gear, stats and talents before you use them." },
    { id = "inspect", title = "Inspect",      icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
      sub = "Target a player: their best buff, or which totems help them." },
    { id = "settings", title = "Settings",    side = "bottom", icon = "Interface\\Icons\\Trade_Engineering",
      sub = "Every option in one place." },
    { id = "welcome", title = "Welcome",      side = "none", icon = UI.APP_ICON,
      sub = "What each page does." },
}
UI.TAB_ORDER = TAB_ORDER

local frame, current

-- How big the window can be made with the corner grip (1 = normal size).
UI.MIN_SCALE = 0.65
UI.MAX_SCALE = 1.6
-- How much wider / taller the right and bottom edges can make it. This adds
-- room; it doesn't make things bigger.
UI.MAX_EXTRA_W = 560
UI.MAX_EXTRA_H = 400

---------------------------------------------------------------------------
-- One button on the left side: round icon in a bronze ring, gold name
---------------------------------------------------------------------------

local ICON = 30
local BUTTON_H = 44

-- y = how far down the sidebar it goes (the caller works it out, because
-- the group headings take room too).
local function sideButton(parent, t, y)
    local b = W.Create("Button", nil, parent, { "BackdropTemplate" })
    b:SetSize(UI.SIDEBAR_W - 8, BUTTON_H)
    if t.side == "bottom" then
        b:SetPoint("BOTTOMLEFT", 4, 22)
    else
        b:SetPoint("TOPLEFT", 4, y)
    end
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
    b.label:SetPoint("LEFT", b.icon, "RIGHT", 13, 0)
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

    -- Gold heading over the page, like "DUNGEONS & RAIDS" in the Group Finder,
    -- then one line that says what the page tells you, and a Help button.
    local left = UI.SIDEBAR_W + 24
    frame.head = W.Text(frame, "GameFontNormalLarge", 16, "LEFT")
    frame.head:SetPoint("TOPLEFT", left, -68)
    frame.help = W.Button(frame, "? Help", 64)
    frame.help:SetHeight(20)
    frame.help:SetPoint("TOPRIGHT", -14, -64)
    frame.help:SetScript("OnEnter", function(self) UI.HelpTooltip(self) end)
    frame.help:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.help:SetScript("OnClick", function(self) UI.HelpTooltip(self) end)
    frame.sub = W.OneLine(W.Text(frame, "GameFontHighlightSmall", nil, "LEFT"))
    frame.sub:SetPoint("LEFT", frame.head, "RIGHT", 12, -1)
    frame.sub:SetPoint("RIGHT", frame.help, "LEFT", -10, 0)
    frame.sub:SetTextColor(0.78, 0.8, 0.83)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", left, -88)
    rule:SetPoint("TOPRIGHT", -14, -88)
    rule:SetHeight(1)
    rule:SetColorTexture(1, 0.82, 0, 0.25)

    -- "Paused while you fight": the numbers don't change in combat (the
    -- game hides them), so this says so instead of looking stuck.
    local banner = W.Panel(frame)
    banner:SetPoint("TOPLEFT", left, -92)
    banner:SetPoint("TOPRIGHT", -14, -92)
    banner:SetHeight(22)
    banner:SetFrameLevel((frame:GetFrameLevel() or 1) + 30)
    if banner.SetBackdrop then
        banner:SetBackdropColor(0.16, 0.14, 0.08, 0.97)
        banner:SetBackdropBorderColor(0.48, 0.39, 0.13, 1)
    end
    banner.text = W.Text(banner, "GameFontNormalSmall", nil, "CENTER")
    banner.text:SetPoint("CENTER")
    banner.text:SetTextColor(1, 0.91, 0.66)
    banner.text:SetText("Paused while you fight. The numbers update when combat ends.")
    banner:Hide()
    frame.combat = banner

    frame.pages = {}
    frame.buttons = {}
    local y = -4
    local lastGroup
    for _, t in ipairs(TAB_ORDER) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", left, -94)
        page:SetPoint("BOTTOMRIGHT", -12, 22)   -- 22: keeps the resize grip clear of the page
        page:Hide()
        frame.pages[t.id] = page
        if ns.Tabs[t.id] then ns.Tabs[t.id].Build(page) end
        -- The grey hint line at the bottom of a page moved into Help.
        if page.note and not page.keepNote then page.note:Hide() end
        if not t.side then
            if t.group and t.group ~= lastGroup then
                local g = W.Text(side, "GameFontDisableSmall", nil, "LEFT")
                g:SetPoint("TOPLEFT", 12, y - 4)
                g:SetText(t.group:upper())
                g:SetTextColor(0.66, 0.68, 0.71)
                lastGroup = t.group
                y = y - 18
            end
            frame.buttons[t.id] = sideButton(side, t, y)
            y = y - BUTTON_H - 4
        elseif t.side == "bottom" then
            frame.buttons[t.id] = sideButton(side, t, 0)
        end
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
    ver:SetText("v" .. ns.VERSION)

    ns.onRefresh(function()
        if frame:IsShown() then UI.Update() end
    end)
end

function UI.Update()
    if not frame or not current then return end
    local fighting = ns.inCombat()
    frame.combat:SetShown(fighting and true or false)
    if fighting then return end   -- numbers are hidden in combat; update after
    local tab = ns.Tabs[current]
    if tab and tab.Update then
        local ok, err = pcall(tab.Update, frame.pages[current])
        if not ok then ns.say("|cffff4a3awindow error:|r " .. tostring(err)) end
    end
end

-- The page to open on when none is asked for: the last one you used
-- (Settings can turn that off), else the first page for how you play
-- (a healer starts on Healing). The very first time: the welcome page.
local function startPage(skipWelcome)
    local db = ns.db()
    if not db.welcomeSeen and not skipWelcome then return "welcome" end
    if db.rememberTab ~= false and db.lastTab and UI.TAB_BY_ID[db.lastTab] then return db.lastTab end
    local S = ns.SimMath
    local style = S and S.SpecOf and S.TryPoints and select(2, pcall(function() return (S.SpecOf(S.TryPoints())) end))
    if style == "resto" then return "healing" end
    if style == "ele" then return "spells" end
    return "weapon"
end

-- The Welcome page's Start button: the same, without the welcome page.
function UI.StartPage()
    local id = startPage(true)
    return id ~= "settings" and id or "weapon"
end

UI.TAB_BY_ID = {}
for _, t in ipairs(TAB_ORDER) do UI.TAB_BY_ID[t.id] = t end

function UI.Show(id)
    if ns.startNow then ns.startNow() end   -- opened during the quiet start? load now
    if not frame then build() end
    current = id or current or startPage()
    if current ~= "welcome" and current ~= "settings" then ns.db().lastTab = current end
    for _, t in ipairs(TAB_ORDER) do
        local on = t.id == current
        frame.pages[t.id]:SetShown(on)
        if frame.buttons[t.id] then frame.buttons[t.id]:SetSelected(on) end
        if on then
            frame.head:SetText(t.title:upper())
            frame.sub:SetText(t.sub or "")
            frame.help:SetShown(ns.Tabs[t.id] and ns.Tabs[t.id].HELP ~= nil)
        end
    end
    frame:Show()
    UI.Update()
end

-- The Help button: what the page shows and how to read it.
function UI.HelpTooltip(owner)
    local t = UI.TAB_BY_ID[current]
    local tab = t and ns.Tabs[t.id]
    if not (tab and tab.HELP) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine(t.title, 1, 1, 1)
    for _, line in ipairs(tab.HELP) do
        if line == "" then GameTooltip:AddLine(" ")
        else GameTooltip:AddLine(line, 1, 0.82, 0, true) end
    end
    GameTooltip:Show()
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

-- Show "Paused while you fight" the moment combat starts. When it ends,
-- the game's PLAYER_REGEN_ENABLED redraws the page (Core.lua) and hides it.
ns.on("PLAYER_REGEN_DISABLED", function()
    if frame and frame:IsShown() then frame.combat:Show() end
end)
