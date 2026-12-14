-- The Earthen Shrink: Core
-- Starts the addon, holds shared helpers, listens for game events and
-- handles the /es slash command.
--
-- Every file in this addon gets the same "ns" table (short for namespace).
-- Think of it like a static class in C# that every file can add methods to.

local ADDON, ns = ...
ns.VERSION = "1.0.10"   -- keep in step with "## Version" in the .toc files

---------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------

function ns.say(msg)
    print("|cff3fc7ebThe Earthen Shrink:|r " .. tostring(msg))
end

-- Numbers can be "secret" in combat on this client. A secret number can be
-- shown but not used in math, so we treat it as missing.
function ns.clean(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

-- Calls a game function safely. Returns nil instead of throwing an error
-- if the function is missing or fails (like a try/catch in C#).
function ns.try(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g
end

-- Formats a number with a fixed number of decimals: ns.fmt(3.14159, 2) -> "3.14"
function ns.fmt(v, decimals)
    if type(v) ~= "number" then return "?" end
    decimals = decimals or 0
    local s = string.format("%." .. decimals .. "f", v)
    -- add thousands separators: 12345 -> 12,345
    local int, rest = s:match("^(-?%d+)(.*)$")
    if int then
        int = int:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^(-?),", "%1")
        s = int .. rest
    end
    return s
end

function ns.inCombat()
    return InCombatLockdown and InCombatLockdown()
end

---------------------------------------------------------------------------
-- Saved settings
---------------------------------------------------------------------------

local DEFAULTS = {
    -- Forever's spell tooltips already include your spell power, so the
    -- math takes that part out before adding spell power back.
    tooltipIncludesSpellPower = true,
    -- Ranks and levels learned from the class trainer window (real Forever data).
    trainer = {},
    -- Play a sound when Windfury procs. Switch with /es sound.
    windfurySound = true,
    -- Stat Lab (v0.9 and older): Mental Dexterity tick and Mental Quickness
    -- points. Only read once, to carry them over into simTalents.
    simMentalDex = false,
    simMentalQuick = nil,
    -- Stat Lab talents you changed: simTalents.MD = { points = 2, off = true }.
    -- Empty = use the talents your character really has.
    simTalents = {},
    -- Stat Lab: how you play ("enh", "ele" or "resto"), fight length in
    -- seconds, and whether Flame Shock is part of your mix.
    simStyle = "enh",
    -- Fight length in seconds vs a same level mob (10 to 60) and vs a raid
    -- boss (simFightBoss, 30 to 300, nil = 2 min). See Rotation.FIGHT.
    simFight = 20,
    -- Hits on you per minute (Lightning Shield balls, Water Shield globes,
    -- Stormstrike resets): simHits (same level, nil = the mob's swing speed)
    -- and simHitsBoss (nil = 0). Set with the slider under the DPS view.
    -- simBeast = the enemy is the creature type your racial hits harder:
    -- Beast (Dwarf Big Game Hunter, Troll Beast Slaying) or Elemental
    -- (Windshaper Skyborne). The name is from when it was only Beasts.
    simBeast = false,
    -- weaponPick = the weapon buff the Stat Lab uses: nil = the
    -- Weapon Buffs tab's best setup, or "WF", "RB", "FT", "FB" (each with
    -- its own best totem). One setting for the whole Stat Lab.
    -- Who the Stat Lab fights: "same" (a mob your level) or "boss" (+3 levels).
    simTarget = "same",
    -- Stat Lab "Now": "with" = your stats as the game shows them (buffs
    -- included), "gear" = buffs you have on right now taken out, "kit" =
    -- gear only plus the buff kit. The kit's switches are saved
    -- in kit = { [id] = true } (nil = start from the Dungeon preset), and
    -- numbers read from kit buffs seen on you in kitSeenBy[character] (Math/Buffs.lua; the old account-wide kitSeen is only used at level 60).
    -- kitPreset = the preset button last used ("solo", "dungeon", "raid",
    -- "clear"; nil = changed by hand), kitRules = the preset rules it was
    -- made with (Buffs.KIT_RULES).
    simBuffs = "with",
    simUseFlameShock = true,
    simUseEarthShock = true,
    simCooldowns = false,

    -- The totem rules are settled now (game released), so they aren't
    -- settings any more: see Math/Imbues.lua and Math/Setup.lua.
    -- Enemies in the fight (Spells tab button, /es aoe 3). Fire Nova, Magma
    -- Totem and Chain Lightning use it.
    enemies = 1,
    -- Old Weapon Buffs switches. Not used since v0.37.0 (Stormstrike and
    -- Maelstrom bolts always counted, Searing never); kept so old saved
    -- settings still load the same.
    setupStrike = true,
    setupSearing = false,
    setupMaelstrom = true,
    -- Warn when Windfury Totem and Flametongue Totem are both down (one is
    -- wasted). Switch with /es wastedwarn.
    wastedWarn = true,
    -- How many main-hand swings the comparison simulates (it only changes
    -- the "over N swings" lines and the luck range, not the DPS numbers).
    swings = 75,
    -- How often the mob you fight hits you, in seconds. Each hit pops one
    -- Lightning Shield ball, so this sets how fast the shield does its
    -- damage. 2.0 sec is the default for a normal mob; fast ones hit about
    -- every 1.7 sec. Change with /es swing 1.7.
    enemySwing = 2.0,

    -- Minimap button: where it sits (angle), and if it's hidden or locked.
    -- Change it by right-clicking the button, or with /es minimap.
    minimap = {},

    -- Window size from the corner grip (1 = normal).
    windowScale = 1,
    -- Spells and Healing tabs: which spells are folded up, like
    -- collapsed.spells.LB = true.
    collapsed = {},
    -- Stat Lab: which view is open ("stats", "total" = DPS, "weights",
    -- "spells", "talents"). Opens on Stats. "weapon" (Buffs) is
    -- gone since v0.40.0: a saved "weapon" opens Stats.
    simView = "stats",
    -- simFreshStart: false = the Stat Lab keeps your last picks. nil/true =
    -- the first time it opens after you log in it starts from your
    -- character (real talents, your spec, Same level, On me now, 20 sec,
    -- Stats view). See SimLabTab T.FreshStart (v1.0.3).
    -- Totem timer log: totemLog.MST = the last 50 Mana Spring drops (how long
    -- each stayed down, ticks seen, mana back). Clear it on the Totems tab.
    totemLog = {},
    -- Totem mode (the small totem box), one set of settings per character:
    -- totemMode["Name-Realm"] = { on, locked, scale, alpha, hideEmpty,
    -- combatOnly, point }. See UI/TotemMode.lua.
    totemMode = {},
}

function ns.db()
    EarthenShrinkDB = EarthenShrinkDB or {}
    for k, v in pairs(DEFAULTS) do
        if EarthenShrinkDB[k] == nil then
            EarthenShrinkDB[k] = type(v) == "table" and {} or v
        end
    end
    -- the old default was 50 swings; move it to 75 once.
    if not EarthenShrinkDB.swings75 then
        if EarthenShrinkDB.swings == 50 then EarthenShrinkDB.swings = 75 end
        EarthenShrinkDB.swings75 = true
    end
    -- the Stat Lab opens on Stats now. Move
    -- the old default view once; after that it remembers your pick.
    if not EarthenShrinkDB.statLab38 then
        EarthenShrinkDB.simView = "stats"
        EarthenShrinkDB.statLab38 = true
    end
    return EarthenShrinkDB
end

---------------------------------------------------------------------------
-- Events: other files call ns.on("EVENT_NAME", function(...) end)
---------------------------------------------------------------------------

-- Saved data from removed tools (fight log, spell power test, game check,
-- mana recorder) and old one-time moves.
local OLD_KEYS = { "fightLog", "coefTests", "coefSaved", "coefTicks", "coefActive",
    "gameSnapshot", "manaLog", "manaProbe", "migratedSpTooltip07" }

local handlers = {}
local eventFrame = CreateFrame("Frame")

function ns.on(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        -- Registering an event this client doesn't know throws an error.
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end
    table.insert(handlers[event], fn)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(handlers[event] or {}) do
        local ok, err = pcall(fn, ...)
        if not ok then ns.say("|cffff4a3aerror in " .. event .. ":|r " .. tostring(err)) end
    end
end)

-- "Something changed, redraw the window" signal. The window listens to it.
local listeners = {}
function ns.onRefresh(fn) table.insert(listeners, fn) end
function ns.refresh(reason)
    if not ns.ready then return end   -- nothing to redraw until startup is done
    for _, fn in ipairs(listeners) do pcall(fn, reason) end
end

---------------------------------------------------------------------------
-- Quiet start: logging in or /reload is when every addon does its
-- work at once, which causes a lag spike. So the heavy work here (reading
-- every spell tooltip) waits until things settle.
-- Code that needs it calls ns.whenReady(fn). Opening /es starts it right away.
---------------------------------------------------------------------------

ns.STARTUP_DELAY = 12   -- seconds after you load in
ns.ready = false
local readyQueue = {}

function ns.whenReady(fn)
    if ns.ready then fn() else table.insert(readyQueue, fn) end
end

function ns.startNow()
    if ns.ready then return end
    ns.ready = true
    for _, fn in ipairs(readyQueue) do
        local ok, err = pcall(fn)
        if not ok then ns.say("|cffff4a3astartup error:|r " .. tostring(err)) end
    end
    readyQueue = {}
    ns.refresh("ready")
end

local startTimerSet = false
ns.on("PLAYER_ENTERING_WORLD", function()
    if startTimerSet then return end   -- only the first load, not every zone change
    startTimerSet = true
    C_Timer.After(ns.STARTUP_DELAY, ns.startNow)
end)

ns.on("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    local db = ns.db()
    db.tooltipIncludesSpellPower = true
    -- Saved data from tools that are no longer in the addon. Clearing it
    -- keeps the saved file small.
    for _, k in ipairs(OLD_KEYS) do db[k] = nil end
    ns.whenReady(function()
        if ns.SpellData then ns.SpellData.Init() end
    end)
    ns.say("loaded. Type |cffffd100/es|r to open.")
end)

-- Stats change when you level, change gear, or learn spells.
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED",
                      "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_REGEN_ENABLED",
                      "UNIT_MAXPOWER" }) do
    ns.on(ev, function(unit)
        if (ev == "UNIT_INVENTORY_CHANGED" or ev == "UNIT_MAXPOWER") and unit ~= "player" then return end
        ns.refresh(ev)
    end)
end

-- Buffs coming and going change the Stat Lab's "Now" numbers. UNIT_AURA
-- fires a lot, so only redraw when the Stat Lab is open, at most twice a second.
local auraPending = false
ns.on("UNIT_AURA", function(unit)
    if unit ~= "player" or auraPending then return end
    if not (ns.UI and ns.UI.IsShowing and ns.UI.IsShowing("simlab")) then return end
    auraPending = true
    C_Timer.After(0.5, function()
        auraPending = false
        ns.refresh("UNIT_AURA")
    end)
end)

---------------------------------------------------------------------------
-- Slash command
---------------------------------------------------------------------------

SLASH_THEEARTHENSHRINK1 = "/es"
SLASH_THEEARTHENSHRINK2 = "/shrink"
SlashCmdList.THEEARTHENSHRINK = function(msg)
    ns.startNow()   -- if you open it during the quiet start, load now
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "" then
        ns.UI.Toggle()
    elseif msg == "settings" or msg == "options" or msg == "config" then
        ns.UI.Show("settings")
    elseif msg == "welcome" then
        ns.UI.Show("welcome")
    elseif msg == "sim" or msg == "simlab" or msg == "stats" then
        ns.UI.Show("simlab")
    elseif msg == "spells" or msg == "weapon" or msg == "inspect" or msg == "totems" or msg == "healing" then
        ns.UI.Show(msg)
        if msg == "inspect" then ns.Inspect.Start("target") end
    elseif msg == "sound" or msg:match("^sound%s") then
        ns.Windfury.Slash(msg:match("^sound%s+(%a+)"))
    elseif msg:match("^aoe") then
        local n = tonumber(msg:match("^aoe%s+(%d+)"))
        if n then ns.SpellMath.SetEnemies(n) end
        ns.say(("enemies in the fight: |cff1eff00%d|r (Fire Nova, Magma Totem, Chain Lightning). Change with /es aoe 3"):format(ns.SpellMath.Enemies()))
        ns.refresh("settings")
    elseif msg == "swing" or msg:match("^swing%s") then
        local v = tonumber(msg:match("^swing%s+([%d%.]+)"))
        if v and v >= 0.5 and v <= 6 then ns.db().enemySwing = v; ns.refresh("settings") end
        ns.say(("enemy swing speed for Lightning Shield: one hit every |cff1eff00%s sec|r. Change with /es swing 1.7"):format(ns.fmt(ns.SpellMath.EnemySwing(), 1)))
    elseif msg == "wastedwarn" or msg:match("^wastedwarn%s") then
        ns.TotemTracker.WastedSlash(msg:match("^wastedwarn%s+(%a+)"))
    elseif msg == "minimap" or msg:match("^minimap%s") then
        ns.Minimap.Slash(msg:match("^minimap%s+(%a+)"))
    elseif msg == "tm" or msg:match("^tm%s") or msg == "totem" or msg:match("^totem%s") or msg == "totemmode" or msg:match("^totemmode%s") then
        ns.TotemMode.Slash(msg:match("^%a+%s+(.*)$"))
    else
        ns.say("commands:")
        ns.say("  |cffffd100/es|r  open or close the window")
        ns.say("  |cffffd100/es weapon|r, spells, totems, healing, sim, inspect  open a page")
        ns.say("  |cffffd100/es tm|r  the small totem box")
        ns.say("  |cffffd100/es settings|r  every option")
    end
end
