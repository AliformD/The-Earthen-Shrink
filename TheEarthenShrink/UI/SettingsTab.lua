-- The Earthen Shrink: Settings page and the Welcome page
--
-- Settings: every option that used to need a /es command, in one place
-- (the slash commands still work).
-- Welcome: shows once, the first time you open the addon. One card per
-- page; click a card to go there. Settings has a button to show it again.

local _, ns = ...
local W = ns.Widgets
ns.Tabs = ns.Tabs or {}

---------------------------------------------------------------------------
-- Small pieces
---------------------------------------------------------------------------

local COL_W = 340
local ROW = 28

-- A box with a gold heading. Rows are added from the top with box:Next().
local function section(page, title, x, y, h)
    local box = W.Panel(page)
    box:SetSize(COL_W, h)
    box:SetPoint("TOPLEFT", x, y)
    local t = W.Text(box, "GameFontNormalSmall", nil, "LEFT")
    t:SetPoint("TOPLEFT", 10, -8)
    t:SetText(title:upper())
    box.y = -26
    function box:Next()
        local y0 = self.y
        self.y = self.y - ROW
        return y0
    end
    return box
end

-- A row with a label on the left and a button on the right.
local function buttonRow(box, label, buttonText, tip, onClick)
    local y = box:Next()
    local t = W.Text(box, "GameFontHighlight", nil, "LEFT")
    t:SetPoint("TOPLEFT", 14, y - 5)
    t:SetText(label)
    local b = W.Button(box, buttonText, 110)
    b:SetHeight(20)
    b:SetPoint("TOPRIGHT", -10, y - 1)
    b:SetScript("OnClick", onClick)
    if tip then
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(label, 1, 1, 1)
            GameTooltip:AddLine(tip, 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    return b
end

local function checkRow(box, list, label, tip, get, set)
    local y = box:Next()
    local cb = W.Check(box, label, tip, get, function(on) set(on); ns.refresh("settings") end)
    cb:SetPoint("TOPLEFT", 8, y + 1)
    list[#list + 1] = cb
    return cb
end

-- A row with a label and a [-] value [+] stepper on the right.
local function stepRow(box, list, label, opts)
    local y = box:Next()
    local t = W.Text(box, "GameFontHighlight", nil, "LEFT")
    t:SetPoint("TOPLEFT", 14, y - 5)
    t:SetText(label)
    opts.label = ""
    opts.labelWidth = 1
    local st = W.Stepper(box, opts)
    st:SetPoint("TOPRIGHT", -10, y)
    st.get = opts.get
    list[#list + 1] = st
    return st
end

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------

local S = {}
ns.Tabs.settings = S

S.HELP = {
    "Every option of the addon. Changes are saved right away.",
    "",
    "You can still use chat commands too. Type /es help to see them.",
}

function S.Build(page)
    page.controls = {}
    local c = page.controls
    local db = ns.db

    -- Left: General, then Sounds and warnings.
    local general = section(page, "General", 0, 0, 26 + 6 * ROW + 8)
    checkRow(general, c, "Show the minimap button", "The round button on the edge of the minimap. Left-click opens the addon.",
        function() return not (db().minimap or {}).hide end,
        function(on) if ns.Minimap and ns.Minimap.SetHidden then ns.Minimap.SetHidden(not on) end end)
    checkRow(general, c, "Lock the minimap button", "Stops it from moving when you drag it.",
        function() return (db().minimap or {}).lock end,
        function(on)
            db().minimap = db().minimap or {}
            db().minimap.lock = on
            if ns.Minimap and ns.Minimap.UpdateMenu then ns.Minimap.UpdateMenu() end
        end)
    checkRow(general, c, "Open on the last page I used", "Off: it opens on the first page for how you play (a healer starts on Healing).",
        function() return db().rememberTab ~= false end,
        function(on) db().rememberTab = on end)
    checkRow(general, c, "Stat Lab starts from my character", "On: the first time you open the Stat Lab after logging in, it reads your real talents and spec and starts on On me now, Same level, 20 sec and the Stats view. Off: it keeps your last picks.",
        function() return db().simFreshStart ~= false end,
        function(on) db().simFreshStart = on end)
    buttonRow(general, "Window size", "Reset", "Back to the normal size. You can also right-click the corner of the window.",
        function() ns.UI.ResetSize() end)
    buttonRow(general, "Welcome page", "Show it", "The page you saw the first time, with what each page does.",
        function() ns.UI.Show("welcome") end)

    local sounds = section(page, "Sounds and warnings", 0, -(26 + 6 * ROW + 8) - 10, 26 + 2 * ROW + 8)
    checkRow(sounds, c, "Sound when Windfury Weapon procs", "Plays a short sound each time Windfury Weapon gives you extra attacks.",
        function() return db().windfurySound end,
        function(on) db().windfurySound = on end)
    checkRow(sounds, c, "Warn when a totem is wasted", "Windfury Totem and Flametongue Totem can't both work: the one dropped last wins. This warns when both are down.",
        function() return db().wastedWarn ~= false end,
        function(on) db().wastedWarn = on end)

    -- Right: Totem box, then Math.
    local x2 = COL_W + 12
    local box = section(page, "Small totem box", x2, 0, 26 + 2 * ROW + 8)
    checkRow(box, c, "Show the small totem box", "A small box with just your 4 totems and their timers. The button next to the window's X does the same.",
        function() return ns.TotemMode and ns.TotemMode.IsOn() end,
        function(on) if ns.TotemMode then ns.TotemMode.SetOn(on) end end)
    buttonRow(box, "Size, lock and when it shows", "Options", "Opens the totem box's own options next to it.",
        function() if ns.TotemMode then ns.TotemMode.ToggleOptions(true) end end)

    local math_ = section(page, "Math", x2, -(26 + 2 * ROW + 8) - 10, 26 + 2 * ROW + 8)
    stepRow(math_, c, "Enemies for area spells", {
        min = 1, max = ns.SpellMath.MAX_ENEMIES or 5, step = 1, valueWidth = 46,
        get = function() return ns.SpellMath.Enemies() end,
        onChange = function(v) ns.SpellMath.SetEnemies(v); ns.refresh("settings") end,
        tooltip = function(tt)
            tt:AddLine("Enemies for area spells", 1, 1, 1)
            tt:AddLine("How many enemies Fire Nova, Magma Totem and Chain Lightning hit on the Spells and Totems pages.", 1, 0.82, 0, true)
        end,
    })
    stepRow(math_, c, "The enemy hits you every", {
        min = 0.5, max = 6, step = 0.1, valueWidth = 56,
        format = function(v) return ns.fmt(v, 1) .. " sec" end,
        get = function() return ns.SpellMath.EnemySwing() end,
        onChange = function(v) db().enemySwing = v; ns.refresh("settings") end,
        tooltip = function(tt)
            tt:AddLine("How often the enemy hits you", 1, 1, 1)
            tt:AddLine("Each hit on you uses one Lightning Shield charge, so this sets how fast the shield does its damage. A normal mob hits about every 2 sec.", 1, 0.82, 0, true)
        end,
    })
end

function S.Update(page)
    for _, ctl in ipairs(page.controls) do
        if ctl.Refresh then ctl:Refresh()
        elseif ctl.Set and ctl.get then ctl:Set(ctl.get(), false) end
    end
end

---------------------------------------------------------------------------
-- Welcome
---------------------------------------------------------------------------

local WEL = {}
ns.Tabs.welcome = WEL

local CARDS = {
    { id = "weapon",  text = "Which weapon buff and totem to use right now." },
    { id = "spells",  text = "Which spell and rank gives the most damage for your mana." },
    { id = "totems",  text = "Timers for your totems, and which ones pay back their mana." },
    { id = "healing", text = "Which heal gives the most healing for your mana." },
    { id = "simlab",  text = "Try gear and stats before you wear them. Shift-click an item." },
    { id = "inspect", text = "Target a player: their best buff, or which totems help them." },
}

function WEL.Build(page)
    local intro = W.Text(page, "GameFontHighlight", nil, "LEFT")
    intro:SetPoint("TOPLEFT", 0, -4)
    intro:SetPoint("RIGHT", 0, 0)
    intro:SetText("Your Shaman's numbers, worked out from your own gear, talents and spells. Nothing to set up. Click a page to start.")

    local cw, ch = 340, 62
    for i, card in ipairs(CARDS) do
        local t = ns.UI.TAB_BY_ID[card.id]
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        local b = W.Create("Button", nil, page, { "BackdropTemplate" })
        b:SetSize(cw, ch)
        b:SetPoint("TOPLEFT", col * (cw + 12), -30 - row * (ch + 10))
        if b.SetBackdrop then
            b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
            b:SetBackdropColor(0.04, 0.05, 0.07, 0.95)
            b:SetBackdropBorderColor(0.2, 0.22, 0.27, 1)
        end
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetPoint("TOPLEFT", 1, -1)
        hl:SetPoint("BOTTOMRIGHT", -1, 1)
        hl:SetColorTexture(1, 1, 1, 0.07)
        local icon = b:CreateTexture(nil, "ARTWORK")
        icon:SetSize(36, 36)
        icon:SetPoint("LEFT", 12, 0)
        icon:SetTexture(t and t.icon)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local name = W.Text(b, "GameFontNormal", 14, "LEFT")
        name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, 0)
        name:SetText(t and t.title or card.id)
        local desc = W.Text(b, "GameFontHighlightSmall", nil, "LEFT")
        desc:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
        desc:SetPoint("RIGHT", -10, 0)
        desc:SetText(card.text)
        b:SetScript("OnClick", function() ns.UI.Show(card.id) end)
    end

    local tips = W.Panel(page)
    tips:SetPoint("TOPLEFT", 0, -30 - 3 * (ch + 10) - 4)
    tips:SetSize(cw * 2 + 12, 48)
    if tips.SetBackdrop then
        tips:SetBackdropColor(0.06, 0.1, 0.13, 0.95)
        tips:SetBackdropBorderColor(0.18, 0.44, 0.54, 1)
    end
    local tt = W.Text(tips, "GameFontHighlight", nil, "LEFT")
    tt:SetPoint("TOPLEFT", 10, -8)
    tt:SetPoint("RIGHT", -10, 0)
    tt:SetText("|cff7fd3f2Quick tips:|r type |cffffd100/es|r to open or close. Click the minimap button. Hover any row to see the math. Each page has a ? Help button at the top.")

    local start = W.Button(page, "Start", 120)
    start:SetPoint("BOTTOMRIGHT", 0, 0)
    start:SetScript("OnClick", function() ns.UI.Show(ns.UI.StartPage()) end)
    local settings = W.Button(page, "Settings", 120)
    settings:SetPoint("RIGHT", start, "LEFT", -8, 0)
    settings:SetScript("OnClick", function() ns.UI.Show("settings") end)
end

function WEL.Update()
    ns.db().welcomeSeen = true
end
