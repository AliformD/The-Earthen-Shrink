-- The Earthen Shrink: Totem mode (the small totem window)
--
-- The big window is too big to keep open while you fight. Totem mode
-- shrinks the addon down to one small box with just your 4 totems: the
-- name, a bar for the time left, the seconds left and (for mana totems) the
-- ticks you got so far. Hover a row for the same tooltip as on the Totems
-- tab (ticks seen, mana back, did Mana Spring pay for itself, your log).
--
-- How to use it:
--   * The button next to the big window's X (or /es tm) turns Totem mode on.
--     The big window closes and the small box shows up.
--   * The small box's X turns Totem mode off again. It stays off until you
--     turn it on again, also after /reload or logging out.
--   * The lightning button on the small box opens the big window again.
--   * The gear button opens the options: lock it in place, size, how dark
--     the background is, hide it when no totem is down, only in combat.
--   * Drag the box to move it (when it isn't locked).
-- Your choices are saved for each character on its own.
--
-- C# comparison: TM is like a static class. "box" is the window (a Form),
-- and "rows" is an array of 4 row controls, one for each element.

local _, ns = ...
local W = ns.Widgets
local TM = {}
ns.TotemMode = TM

local ROW_H, GAP, WIDTH, TITLE_H = 18, 2, 190, 18

-- Icon shown on a row when no totem of that element is down.
local ELEMENT_ICON = {
    Fire = "Interface\\Icons\\Spell_Fire_SearingTotem",
    Water = "Interface\\Icons\\Spell_Nature_ManaRegenTotem",
    Earth = "Interface\\Icons\\Spell_Nature_StoneSkinTotem",
    Air = "Interface\\Icons\\Spell_Nature_Windfury",
}

local box, rows, options
local inFight = false

local function Tab() return ns.Tabs.totems end
local function TR() return ns.TotemTracker end

---------------------------------------------------------------------------
-- Saved settings (one set for each character)
---------------------------------------------------------------------------

local SETTINGS = {
    on = false,           -- Totem mode on or off
    locked = false,       -- true = can't be dragged
    scale = 1,            -- 1 = normal size
    alpha = 0.6,          -- how dark the background is (0 = see-through, 1 = solid)
    hideEmpty = false,    -- hide the box when no totem is down
    combatOnly = false,   -- only show it while you're fighting
    -- point = { "CENTER", "CENTER", x, y } once you've moved it
}

local function charKey()
    local name = ns.try(UnitName, "player") or "?"
    local realm = ns.try(GetRealmName) or ""
    return name .. "-" .. realm
end

function TM.Settings()
    local db = ns.db()
    db.totemMode = db.totemMode or {}
    local key = charKey()
    local s = db.totemMode[key]
    if not s then s = {}; db.totemMode[key] = s end
    for k, v in pairs(SETTINGS) do
        if s[k] == nil then s[k] = v end
    end
    return s
end

---------------------------------------------------------------------------
-- When is the box shown?
---------------------------------------------------------------------------

local function anyTotemDown()
    for _, el in ipairs(Tab().ELEMENTS) do
        if TR().Active(el) then return true end
    end
    return false
end

-- True if the box should be on the screen right now.
local function wanted()
    local s = TM.Settings()
    if not s.on then return false end
    -- While the options are open you always see it, so you can place it.
    if options and options:IsShown() then return true end
    if s.combatOnly and not inFight then return false end
    if s.hideEmpty and not anyTotemDown() then return false end
    return true
end

---------------------------------------------------------------------------
-- One row: icon, bar, name on the bar, ticks and time on the right
---------------------------------------------------------------------------

local function buildRow(i, el)
    local r = CreateFrame("Frame", nil, box)
    r:SetSize(WIDTH - 8, ROW_H)
    r:SetPoint("TOPLEFT", 4, -(TITLE_H + 2) - (i - 1) * (ROW_H + GAP))
    r.element = el

    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(ROW_H, ROW_H)
    r.icon:SetPoint("LEFT", 0, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)   -- cut off the icon's border

    local bar = CreateFrame("StatusBar", nil, r)
    bar:SetPoint("LEFT", r.icon, "RIGHT", 3, 0)
    bar:SetPoint("RIGHT", 0, 0)
    bar:SetHeight(ROW_H)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 1)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.55)
    r.bar = bar
    r.barW = WIDTH - 8 - ROW_H - 3

    -- The white line where a mana totem has paid back its mana.
    r.mark = bar:CreateTexture(nil, "OVERLAY")
    r.mark:SetSize(2, ROW_H)
    r.mark:SetColorTexture(1, 1, 1, 0.9)
    r.mark:Hide()

    r.name = W.OneLine(W.Text(bar, "GameFontHighlightSmall", nil, "LEFT"))
    r.name:SetPoint("LEFT", 4, 0)
    r.name:SetPoint("RIGHT", -64, 0)
    r.right = W.OneLine(W.Text(bar, "GameFontHighlightSmall", nil, "RIGHT"))
    r.right:SetPoint("RIGHT", -4, 0)
    r.right:SetWidth(62)

    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self) Tab().ShowLiveTooltip(self, el, "ANCHOR_RIGHT") end)
    r:SetScript("OnLeave", function() Tab().HideLiveTooltip() end)
    -- Clicks and drags on a row move the whole box (rows catch the mouse
    -- for the tooltip, so pass the drag on).
    r:RegisterForDrag("LeftButton")
    r:SetScript("OnDragStart", function() box:GetScript("OnDragStart")(box) end)
    r:SetScript("OnDragStop", function() box:GetScript("OnDragStop")(box) end)
    return r
end

local function updateRow(r)
    local info = Tab().LiveInfo(r.element)
    if not info then
        r.icon:SetTexture(ELEMENT_ICON[r.element])
        r.icon:SetDesaturated(true)
        r.icon:SetAlpha(0.5)
        r.bar:SetValue(0)
        r.mark:Hide()
        r.name:SetText("|cff9d9d9d" .. r.element .. "|r")
        r.right:SetText("")
        return
    end
    local rec, dur, col = info.rec, info.dur, info.color
    r.icon:SetTexture(rec.icon or ELEMENT_ICON[r.element])
    r.icon:SetDesaturated(false)
    r.icon:SetAlpha(1)
    r.bar:SetMinMaxValues(0, dur or 1)
    r.bar:SetValue(dur and info.left or 1)
    r.bar:SetStatusBarColor(col[1], col[2], col[3])
    if dur and rec.payoffSec and rec.payoffSec < dur then
        r.mark:ClearAllPoints()
        r.mark:SetPoint("CENTER", r.bar, "LEFT", r.barW * (1 - rec.payoffSec / dur), 0)
        r.mark:Show()
    else
        r.mark:Hide()
    end
    r.name:SetText(info.wasted and ("|cffff4a3a" .. info.short .. "|r") or info.short)
    r.right:SetText(info.tickText and (info.tickText .. "  " .. info.timeText) or info.timeText)
end

function TM.Update()
    if not box then return end
    local show = wanted()
    box:SetShown(show)
    if not show then return end
    for _, r in ipairs(rows) do updateRow(r) end
end

---------------------------------------------------------------------------
-- Look: background darkness, size and position
---------------------------------------------------------------------------

local function applyLook()
    local s = TM.Settings()
    if box.SetBackdrop then
        box:SetBackdropColor(0, 0, 0, s.alpha)
        -- The edge fades out with the background, but never fully.
        box:SetBackdropBorderColor(0.3, 0.32, 0.38, math.max(0.25, s.alpha))
    end
    box.titleBg:SetColorTexture(0.15, 0.17, 0.22, math.max(0.2, s.alpha))
    box:SetScale(s.scale or 1)
    box:ClearAllPoints()
    local p = s.point
    if p then
        box:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        box:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
    end
end

local function savePosition()
    local point, _, rel, x, y = box:GetPoint(1)
    if point then TM.Settings().point = { point, rel or point, x or 0, y or 0 } end
end

---------------------------------------------------------------------------
-- The small buttons on the title strip
---------------------------------------------------------------------------

local function iconButton(parent, icon, size, tipTitle, tipText)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexture(icon)
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.tex = t
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.25)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(tipTitle, 1, 1, 1)
        GameTooltip:AddLine(tipText, 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function build()
    box = W.Create("Frame", "TheEarthenShrinkTotemFrame", UIParent, { "BackdropTemplate" })
    box:SetSize(WIDTH, TITLE_H + 2 + 4 * ROW_H + 3 * GAP + 4)
    box:SetFrameStrata("MEDIUM")
    box:SetClampedToScreen(true)
    box:SetMovable(true)
    box:EnableMouse(true)
    box:RegisterForDrag("LeftButton")
    if box.SetBackdrop then
        box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    end
    box:SetScript("OnDragStart", function(self)
        if not TM.Settings().locked then self:StartMoving() end
    end)
    box:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePosition()
    end)
    box:Hide()

    -- Title strip: "Totems", then options, open big window, and X.
    box.titleBg = box:CreateTexture(nil, "BACKGROUND", nil, 2)
    box.titleBg:SetPoint("TOPLEFT", 1, -1)
    box.titleBg:SetPoint("TOPRIGHT", -1, -1)
    box.titleBg:SetHeight(TITLE_H - 1)
    box.title = W.Text(box, "GameFontNormalSmall", nil, "LEFT")
    box.title:SetPoint("TOPLEFT", 6, -4)
    box.title:SetText("Totems")

    local close = W.Create("Button", nil, box, { "UIPanelCloseButtonNoScripts", "UIPanelCloseButton" })
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", 1, 1)
    close:SetScript("OnClick", function() TM.SetOn(false) end)
    close:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Turn Totem mode off", 1, 1, 1)
        GameTooltip:AddLine("Hides this box until you turn it on again (the button next to the big window's X, or /es tm).", 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local open = iconButton(box, ns.UI.APP_ICON, 14, "Open the big window", "Opens The Earthen Shrink on the Totems page. This box stays where it is.")
    open:SetPoint("RIGHT", close, "LEFT", -1, 0)
    open:SetScript("OnClick", function() ns.UI.Show("totems") end)

    local gear = iconButton(box, "Interface\\Icons\\INV_Misc_Gear_01", 14, "Totem mode options", "Lock it in place, change its size, how dark the background is, and when it shows up.")
    gear:SetPoint("RIGHT", open, "LEFT", -3, 0)
    gear:SetScript("OnClick", function() TM.ToggleOptions() end)

    rows = {}
    TM._rows = rows   -- so the test file can look at them
    for i, el in ipairs(Tab().ELEMENTS) do rows[i] = buildRow(i, el) end

    -- Move the bars with the totem stopwatch (works in combat: this box is
    -- not a protected frame, it only shows text and bars).
    TR().OnTick(function() if box:IsShown() then for _, r in ipairs(rows) do updateRow(r) end end end)
    -- A totem went down or ended: maybe show or hide the box.
    ns.onRefresh(function(reason) if reason == "totemlog" or reason == "totemmode" then TM.Update() end end)

    applyLook()
end

---------------------------------------------------------------------------
-- Options box (opens next to the small box)
---------------------------------------------------------------------------

local function checkbox(parent, y, label, tip, get, set)
    local cb = W.Create("CheckButton", nil, parent, { "UICheckButtonTemplate", "ChatConfigCheckButtonTemplate" })
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", 8, y)
    local t = W.Text(cb, "GameFontHighlightSmall", nil, "LEFT")
    t:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    t:SetText(label)
    cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(label, 1, 1, 1)
        GameTooltip:AddLine(tip, 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cb.refresh = function() cb:SetChecked(get()) end
    return cb
end

local function buildOptions()
    local s = TM.Settings
    options = W.Panel(UIParent)
    TM._options = options   -- so the test file can look at it
    options:SetSize(250, 196)
    options:SetFrameStrata("DIALOG")
    options:EnableMouse(true)
    options:SetClampedToScreen(true)
    options:Hide()

    local head = W.Text(options, "GameFontNormal", nil, "LEFT")
    head:SetPoint("TOPLEFT", 10, -8)
    head:SetText("Totem mode options")
    local close = W.Create("Button", nil, options, { "UIPanelCloseButtonNoScripts", "UIPanelCloseButton" })
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function() TM.ToggleOptions(false) end)

    options.checks = {
        checkbox(options, -28, "Lock in place", "Stops the box from moving when you drag it.",
            function() return s().locked end, function(v) s().locked = v; TM.Refresh() end),
        checkbox(options, -50, "Hide when no totem is down", "The box only shows up while you have at least one totem down.",
            function() return s().hideEmpty end, function(v) s().hideEmpty = v; TM.Refresh() end),
        checkbox(options, -72, "Only show in combat", "The box only shows up while you're fighting.",
            function() return s().combatOnly end, function(v) s().combatOnly = v; TM.Refresh() end),
    }

    options.scale = W.StatSlider(options, 230, {
        label = "Size", min = 50, max = 200, step = 5, compact = true, labelWidth = 60, valueWidth = 38,
        applyOnRelease = true,   -- drag: the box resizes when you let go
        format = function(v) return v .. "%" end,
        onChange = function(v) s().scale = v / 100; TM.Refresh() end,
    })
    options.scale:SetPoint("TOPLEFT", 10, -100)
    options.alpha = W.StatSlider(options, 230, {
        label = "Background", min = 0, max = 100, step = 5, compact = true, labelWidth = 60, valueWidth = 38,
        format = function(v) return v .. "%" end,
        onChange = function(v) s().alpha = v / 100; TM.Refresh() end,
    })
    options.alpha:SetPoint("TOPLEFT", 10, -126)

    local reset = W.Button(options, "Reset position", 110)
    reset:SetHeight(20)
    reset:SetPoint("BOTTOMLEFT", 10, 10)
    reset:SetScript("OnClick", function()
        local st = s()
        st.point, st.scale, st.alpha = nil, 1, 0.6
        TM.Refresh()
    end)
    local done = W.Button(options, "Done", 80)
    done:SetHeight(20)
    done:SetPoint("BOTTOMRIGHT", -10, 10)
    done:SetScript("OnClick", function() TM.ToggleOptions(false) end)

    options:SetScript("OnHide", function() TM.Update() end)
end

local function placeOptions()
    options:ClearAllPoints()
    -- Below the box if there's room, else above it.
    local bottom = box:GetBottom()
    local mine, ui = box:GetEffectiveScale(), UIParent:GetEffectiveScale()
    local scale = (mine and ui and ui > 0) and mine / ui or 1
    if bottom and bottom * scale > 210 then
        options:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -4)
    else
        options:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 0, 4)
    end
    -- Then pin it to that spot on the screen, so it stays still when the
    -- box changes size (before, the panel and its + and - buttons moved
    -- with the box while you were clicking them).
    local left, top = options:GetLeft(), options:GetTop()
    if left and top then
        options:ClearAllPoints()
        options:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
end

function TM.ToggleOptions(show)
    if not box then build() end
    if not options then buildOptions() end
    if show == nil then show = not options:IsShown() end
    if show then
        local st = TM.Settings()
        for _, cb in ipairs(options.checks) do cb.refresh() end
        options.scale:Set(math.floor((st.scale or 1) * 100 + 0.5))
        options.alpha:Set(math.floor((st.alpha or 0.6) * 100 + 0.5))
        options:Show()
        TM.Update()      -- makes sure the box is visible while you set it up
        placeOptions()
    else
        options:Hide()
    end
end

---------------------------------------------------------------------------
-- Turning it on and off
---------------------------------------------------------------------------

-- Redraws after a setting changed.
function TM.Refresh()
    if not box then build() end
    applyLook()
    box.title:SetText(TM.Settings().locked and "Totems |cff9d9d9d(locked)|r" or "Totems")
    TM.Update()
    -- The options panel stays where it opened (see placeOptions).
end

function TM.SetOn(on)
    TM.Settings().on = on and true or false
    if not box then build() end
    if not on and options then options:Hide() end
    TM.Refresh()
end

function TM.IsOn() return TM.Settings().on end

-- The button next to the big window's X: shrink to the small box.
function TM.Minimize()
    TM.SetOn(true)
    ns.UI.Hide()
    ns.say("Totem mode is on. The X on the small box turns it off, /es opens the big window.")
end

-- /es tm, /es tm on|off|lock|unlock|reset|options, /es tm size 80, /es tm bg 40
function TM.Slash(arg)
    arg = arg or ""
    local s = TM.Settings()
    local cmd, num = arg:match("^(%a*)%s*(%d*)")
    num = tonumber(num)
    if cmd == "" then
        TM.SetOn(not s.on)
    elseif cmd == "on" then TM.SetOn(true)
    elseif cmd == "off" then TM.SetOn(false)
    elseif cmd == "lock" then s.locked = true; TM.Refresh()
    elseif cmd == "unlock" then s.locked = false; TM.Refresh()
    elseif cmd == "reset" then s.point, s.scale, s.alpha = nil, 1, 0.6; TM.Refresh()
    elseif cmd == "options" or cmd == "config" then
        if not s.on then TM.SetOn(true) end
        TM.ToggleOptions(true)
        return
    elseif (cmd == "size" or cmd == "scale") and num and num >= 50 and num <= 200 then
        s.scale = num / 100; TM.Refresh()
    elseif (cmd == "bg" or cmd == "alpha") and num and num >= 0 and num <= 100 then
        s.alpha = num / 100; TM.Refresh()
    else
        ns.say("Totem mode: /es tm (on or off), /es tm options, /es tm lock, /es tm unlock, /es tm reset, /es tm size 80 (50 to 200), /es tm bg 40 (0 to 100)")
        return
    end
    ns.say(("Totem mode %s%s, size %d%%, background %d%%."):format(
        s.on and "|cff1eff00on|r" or "|cffff4a3aoff|r", s.locked and " (locked)" or "",
        math.floor(s.scale * 100 + 0.5), math.floor(s.alpha * 100 + 0.5)))
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

-- After logging in (your character's name is known by then), show the box
-- if you left Totem mode on.
ns.on("PLAYER_LOGIN", function()
    if TM.Settings().on then TM.Refresh() end
end)
ns.on("PLAYER_REGEN_DISABLED", function() inFight = true; TM.Update() end)
ns.on("PLAYER_REGEN_ENABLED", function() inFight = false; TM.Update() end)
