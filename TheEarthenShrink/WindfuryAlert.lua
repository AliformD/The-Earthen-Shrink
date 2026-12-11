-- The Earthen Shrink: Windfury sound alert
-- Plays a sound when your Windfury procs (gives you extra attacks).
--
-- The game can report a proc in two ways, and we listen for both:
--   1. the combat log "SPELL_EXTRA_ATTACKS" event, on clients that let
--      addons read the combat log;
--   2. the "UNIT_SPELLCAST_SUCCEEDED" event, when the game reports the proc
--      as a spell you used ("Windfury Attack").

local _, ns = ...
local W = {}
ns.Windfury = W

-- 8960 is the game's number for the ready-check sound. SOUNDKIT is a list of
-- named sounds; if it is missing on this client we use the number directly.
local SOUND_ID = (SOUNDKIT and SOUNDKIT.READY_CHECK) or 8960

-- One proc gives two extra attacks, so the game may tell us twice.
-- We only play the sound once per this many seconds.
local GAP = 1
local lastPlay = 0

-- Call this when a proc is seen.
function W.Proc()
    if not ns.db().windfurySound then return end
    local now = GetTime()
    if now - lastPlay < GAP then return end
    lastPlay = now
    PlaySound(SOUND_ID, "Master")
end

---------------------------------------------------------------------------
-- Way 1: combat log
---------------------------------------------------------------------------

if type(CombatLogGetCurrentEventInfo) == "function" then
    local logFrame = CreateFrame("Frame")
    local ok = pcall(logFrame.RegisterEvent, logFrame, "COMBAT_LOG_EVENT_UNFILTERED")
    if ok then
        logFrame:SetScript("OnEvent", function()
            local _, subEvent, _, sourceGUID = CombatLogGetCurrentEventInfo()
            if subEvent == "SPELL_EXTRA_ATTACKS" and sourceGUID == UnitGUID("player") then
                W.Proc()
            end
        end)
    end
end

---------------------------------------------------------------------------
-- Way 2: "you used a spell" event
---------------------------------------------------------------------------

ns.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, castGUID, spellID)
    if unit ~= "player" then return end
    local id = ns.clean(spellID)
    if not id then return end
    local name = ns.clean(ns.try(C_Spell and C_Spell.GetSpellName, id))
    -- "Windfury Weapon" (putting the buff on) and "Windfury Totem" are not procs.
    if name and name:find("Windfury") and not name:find("Weapon") and not name:find("Totem") then
        W.Proc()
    end
end)

---------------------------------------------------------------------------
-- /es sound
---------------------------------------------------------------------------

function W.Slash(arg)
    local db = ns.db()
    if arg == "on" then db.windfurySound = true
    elseif arg == "off" then db.windfurySound = false
    else db.windfurySound = not db.windfurySound end
    ns.say("Windfury sound: " .. (db.windfurySound and "|cff1eff00on|r" or "|cffff4a3aoff|r")
        .. ". Type /es sound to switch it.")
    if db.windfurySound then PlaySound(SOUND_ID, "Master") end
end
