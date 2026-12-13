-- Fake WoW API to smoke-test the addon outside the game.
-- Run from the repo root: lua5.1 tests/fake_game.lua TheEarthenShrink
-- All numbers in here are MADE UP test values, not Forever data.
local ADDON_DIR = arg[1]
local frames = {}
local function newObj(kind)
  local o = { _kind = kind, _scripts = {}, _shown = true, _text = "", _events = {} }
  return setmetatable(o, { __index = function(t, k)
    local special = {
      GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
      CreateFontString = function() return newObj("FontString") end,
      CreateTexture = function() return newObj("Texture") end,
      SetScript = function(self, n, fn) self._scripts[n] = fn end,
      GetScript = function(self, n) return self._scripts[n] end,
      Show = function(self) self._shown = true end,
      Hide = function(self) self._shown = false end,
      SetShown = function(self, v) self._shown = v and true or false end,
      IsShown = function(self) return self._shown end,
      SetText = function(self, s) self._text = s end,
      GetText = function(self) return self._text end,
      RegisterEvent = function(self, e) if not rawget(self, "_reg") then self._reg=true; frames[#frames+1] = self end; self._events[e] = true end,
      StartMoving = function() end, StopMovingOrSizing = function() end,
    }
    if special[k] then return special[k] end
    if type(k) == "string" and k:match("^[a-z_]") then return nil end  -- fields we never set are nil, like in the game
    return function() end
  end })
end
function CreateFrame(kind, name, parent, template) local o = newObj(kind); if name then _G[name] = o end; return o end
UISpecialFrames = {}
UIParent = newObj("Frame")
GameTooltip = newObj("GameTooltip")
local tlines = {}
GameTooltip.AddLine = function(_, s) tlines[#tlines+1] = s end
GameTooltip.AddDoubleLine = function(_, a, b) tlines[#tlines+1] = a .. "  ||  " .. b end
function print(...) local t = {...}; for i = 1, select("#", ...) do t[i] = tostring(t[i]) end; io.write(table.concat(t, " "), "\n") end
C_Timer = { After = function(s, fn) PENDING = PENDING or {}; PENDING[#PENDING+1] = fn end }
function InCombatLockdown() return false end
function UnitName(u) return u == "player" and "Stormy" or "Kaz" end
function UnitLevel(u) return u == "player" and 30 or 28 end
function UnitClass(u) return "Shaman", "SHAMAN" end
function UnitExists() return true end
function UnitIsPlayer() return true end
function UnitIsUnit(a, b) return a == b end
function UnitGUID(u) return u == "player" and "P-1" or "P-2" end
function CanInspect() return true end
function CheckInteractDistance() return true end
function NotifyInspect(u) INSPECTED = u end
function UnitPowerMax(u) return u == "player" and 1450 or 1200 end
function UnitPower() return 1300 end
function GetSpellBonusDamage(i) return 64 end
function GetSpellBonusHealing() return 90 end
function GetInventoryItemTexture() return 135000 end
function GetSpellCritChance() return 4.5 end
function GetCritChance() return 6.2 end
function GetHitModifier() return 1 end
function GetDodgeChance() return 4.1 end
function GetParryChance() return 4.8 end
function GetSpellHitModifier() return 1 end
function UnitAttackPower() return 300, 40, 0 end
function UnitAttackSpeed() return 3.6 end
function GetWeaponEnchantInfo() return false end
function GetInventoryItemLink(u, slot) if slot == 16 then return "|cff0070dd|Hitem:1:0|h[Grinning Axe]|h|r" end if slot == 1 then return "|Hitem:2|h[Hat]|h" end end
function GetInventoryItemID(u, slot) if slot == 16 then return 1 end if slot == 1 then return 2 end end
C_Item = { IsItemDataCachedByID = function() return true end }
C_TooltipInfo = {
  GetInventoryItem = function(u, slot)
    if slot == 16 then return { lines = { {leftText="Grinning Axe"}, {leftText="45 - 84 Damage", rightText="Speed 3.60"}, {leftText="+8 Strength"}, {leftText="Equip: Improves your chance to get a critical strike by 1%."} } } end
    if slot == 1 then return { lines = { {leftText="Hat"}, {leftText="+10 Intellect"}, {leftText="Equip: Increases damage and healing done by magical spells and effects by up to 12."} } } end
  end,
  GetSpellByID = function(id) local s = SPELLS[id]; if not s then return nil end; return { lines = { {leftText=s.name, rightText="Rank "..s.rank}, {leftText=s.mana.." Mana"}, {leftText=s.desc} } } end,
}
SPELLS = {
  [403] = { name="Lightning Bolt", rank=1, mana=15, cast=1500, desc="Casts a bolt of lightning at the target for 15 to 17 Nature damage.", lvl=1 },
  [529] = { name="Lightning Bolt", rank=2, mana=30, cast=2000, desc="Casts a bolt of lightning at the target for 28 to 33 Nature damage.", lvl=8 },
  [548] = { name="Lightning Bolt", rank=3, mana=45, cast=2500, desc="Casts a bolt of lightning at the target for 48 to 57 Nature damage.", lvl=14 },
  [915] = { name="Lightning Bolt", rank=4, mana=75, cast=2500, desc="Casts a bolt of lightning at the target for 88 to 100 Nature damage.", lvl=20 },
  [943] = { name="Lightning Bolt", rank=5, mana=105, cast=2500, desc="Casts a bolt of lightning at the target for 1,131 to 1,149 Nature damage.", lvl=26 },
  [6041]= { name="Lightning Bolt", rank=6, mana=135, cast=2500, desc="Casts a bolt of lightning at the target for 178 to 202 Nature damage.", lvl=32 },
  [8050]= { name="Flame Shock", rank=1, mana=55, cast=0, desc="Instantly sears the target with fire, causing 25 Fire damage immediately and 28 Fire damage over 12 sec.", lvl=10 },
  [8042]= { name="Earth Shock", rank=1, mana=30, cast=0, desc="Instantly shocks the target with concussive force, causing 19 to 22 Nature damage.", lvl=4 },
  [8017]= { name="Rockbiter Weapon", rank=1, mana=20, cast=0, desc="Imbue the Shaman's weapon, increasing attack power by 50 for 60 min.", lvl=1 },
  [10399]={ name="Rockbiter Weapon", rank=4, mana=60, cast=0, desc="Imbue the Shaman's weapon, increasing attack power by 150 for 60 min.", lvl=24 },
  [8030]= { name="Flametongue Weapon", rank=3, mana=60, cast=0, desc="Imbue the Shaman's weapon with fire. Each hit causes 4.71 to 18 additional Fire damage, based on the speed of the weapon.", lvl=26 },
  -- Real Forever rank 1 text . "melee" broke the old reader.
  [8232]= { name="Windfury Weapon", rank=1, mana=95, cast=0, desc="Imbue the Shaman's weapon with wind. Each hit has a 20% chance of granting you two extra attacks with 104 extra melee attack power. When applied to main hand, disables any benefit you personally receive from Windfury Totem.", lvl=30 },
  [8033]= { name="Frostbrand Weapon", rank=1, mana=50, cast=0, desc="Imbue the Shaman's weapon with frost. Each hit has a chance of causing 23 additional Frost damage and slowing the target.", lvl=20 },
  [8038]= { name="Frostbrand Weapon", rank=2, mana=70, cast=0, desc="Imbue the Shaman's weapon with frost. Each hit has a chance of causing 34 additional Frost damage and slowing the target.", lvl=28 },
  [8512]= { name="Windfury Totem", rank=1, mana=115, cast=0, desc="Summons a Windfury Totem. Party members' melee attacks have a 20% chance of granting 1 extra attack with 122 extra attack power. Lasts 2 min.", lvl=30 },
  -- Real Forever text 
  [8160]= { name="Strength of Earth Totem", rank=2, mana=125, cast=0, desc="Summons a Strength of Earth Totem with 5 health at the feet of the caster.  The totem increases the strength of party or raid members within 30 yards by 14.  Lasts 5 min.", lvl=24 },
  [324] = { name="Lightning Shield", rank=1, mana=45, cast=0, desc="Surrounds the caster with balls of lightning that deal 13 Nature damage to attackers. 3 charges. Lasts 10 min.", lvl=8 },
  [905] = { name="Lightning Shield", rank=3, mana=100, cast=0, desc="Surrounds the caster with balls of lightning that deal 50 Nature damage to attackers. 3 charges. Lasts 10 min.", lvl=24 },
  [3599]= { name="Searing Totem", rank=1, mana=25, cast=0, desc="Summons a Searing Totem that attacks one enemy within 20 yards for 9 to 11 Fire damage. Lasts 30 sec.", lvl=10 },
  [6363]= { name="Searing Totem", rank=2, mana=45, cast=0, desc="Summons a Searing Totem that attacks one enemy within 20 yards for 13 to 17 Fire damage. Lasts 35 sec.", lvl=20 },
  [8190]= { name="Magma Totem", rank=1, mana=230, cast=0, desc="Summons a Magma Totem that causes 22 Fire damage to all enemies within 8 yards every 2 sec. Lasts 20 sec.", lvl=26 },
  [5394]= { name="Healing Stream Totem", rank=1, mana=40, cast=0, desc="Summons a Healing Stream Totem that heals group members within 20 yards for 6 every 2 sec. Lasts 5 min.", lvl=20 },
  [5675]= { name="Mana Spring Totem", rank=1, mana=40, cast=0, desc="Summons a Mana Spring Totem that restores 4 mana to group members within 20 yards every 2 sec. Lasts 5 min.", lvl=26 },
  [8071]= { name="Stoneskin Totem", rank=1, mana=30, cast=0, desc="Party members take 4 less damage from melee attacks. Lasts 5 min.", lvl=4 },
  [331] = { name="Healing Wave", rank=1, mana=25, cast=1500, desc="Heals a friendly target for 34 to 44.", lvl=1 },
  [547] = { name="Healing Wave", rank=3, mana=80, cast=2500, desc="Heals a friendly target for 136 to 163.", lvl=12 },
  [939] = { name="Healing Wave", rank=5, mana=200, cast=3000, desc="Heals a friendly target for 389 to 454.", lvl=24 },
  [8004]= { name="Lesser Healing Wave", rank=1, mana=105, cast=1500, desc="Heals a friendly target for 162 to 186.", lvl=20 },
  [77001]={ name="Stormstrike", rank=1, mana=40, cast=0, desc="Instantly strike an enemy with both weapons. Your next Lightning Bolt, Chain Lightning or Earth Shock deals 20% more damage.", lvl=20 },
  [77002]={ name="Call of the Elements", rank=1, mana=0, cast=3000, desc="Calls the 4 totems you have saved.", lvl=20 },
  [1535] = { name="Fire Nova", rank=1, mana=95, cast=0, desc="Your Fire totem explodes, causing 53 to 62 Fire damage to all enemies within 10 yards.", lvl=12 },
}
local BOOK = { 77001, 77002 }
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK, name = "Shaman" } end,
  GetSpellBookItemInfo = function(i) local id = BOOK[i]; return { spellID = id, name = SPELLS[id].name, subName = "" } end,
}
C_Spell = {
  GetSpellInfo = function(id) local s = SPELLS[id]; if s then return { name = s.name, castTime = s.cast, iconID = 136048 } end end,
  GetSpellDescription = function(id) return SPELLS[id] and SPELLS[id].desc end,
  GetSpellPowerCost = function(id) local s = SPELLS[id]; if s then return { { type = 0, name = "MANA", cost = s.mana } } end end,
  GetSpellLevelLearned = function(id) return SPELLS[id] and SPELLS[id].lvl end,
  RequestLoadSpellData = function() end,
}
SlashCmdList = {}
-- Sim Lab: shift-click hooks, dragging items, and reading item links.
HOOKS = {}
function hooksecurefunc(name, fn) HOOKS[name] = HOOKS[name] or {}; table.insert(HOOKS[name], fn) end
function HandleModifiedItemClick() end
function ChatEdit_InsertLink() end
function IsModifiedClick() return true end
function ClearCursor() CURSOR = nil end
function GetCursorInfo() if CURSOR then return "item", 3, CURSOR end end
function GetInventoryItemTexture() return 135000 end
local ITEMS = {
  ["3"] = { loc = "INVTYPE_HEAD", lines = { {leftText="Thinking Cap"}, {leftText="+17 Strength"}, {leftText="+4 Stamina"} } },
  ["4"] = { loc = "INVTYPE_2HWEAPON", lines = { {leftText="Big Hammer"}, {leftText="80 - 120 Damage", rightText="Speed 3.40"}, {leftText="+10 Strength"} } },
  ["5"] = { loc = "INVTYPE_FINGER", lines = { {leftText="Ring"}, {leftText="+5 Intellect"} } },
  ["6"] = { loc = "INVTYPE_BAG", lines = { {leftText="Bag"} } },
  ["7"] = { loc = "INVTYPE_SHIELD", lines = { {leftText="Shield"}, {leftText="+3 Strength"}, {leftText="+5 Stamina"} } },
  ["8"] = { loc = "INVTYPE_TRINKET", lines = { {leftText="Odd Charm"}, {leftText="+6 Agility"},
            {leftText="Use: Increases attack power by 200 for 20 sec."},
            {leftText="Chance on hit: Blasts the enemy for 74 Frost damage."},
            {leftText="Equip: Your attacks sometimes hum."} } },
}
C_Item.GetItemInfoInstant = function(link) local id = link:match("item:(%d+)"); return tonumber(id), "Armor", "Misc", ITEMS[id] and ITEMS[id].loc end
C_Item.GetItemIconByID = function() return 133000 end
C_Item.GetItemStats = function() return {} end
C_TooltipInfo.GetHyperlink = function(link) local id = link:match("item:(%d+)"); return ITEMS[id] and { lines = ITEMS[id].lines } end

-- Fake minimap: 140 wide, centre at (1000, 700), scale 1.
Minimap = newObj("Frame")
Minimap.GetWidth = function() return 140 end
Minimap.GetCenter = function() return 1000, 700 end
Minimap.GetEffectiveScale = function() return 1 end
MOUSE = { 1000, 800 }
function GetCursorPosition() return MOUSE[1], MOUSE[2] end
local ns = {}
for line in io.lines(ADDON_DIR .. "/TheEarthenShrink.toc") do
  if not line:match("^##") and line:match("%S") then
    local chunk = assert(loadfile(ADDON_DIR .. "/" .. line:gsub("\\", "/")))
    chunk("TheEarthenShrink", ns)
  end
end
local function fire(e, ...) for _, f in ipairs(frames) do if f._events[e] then f._scripts.OnEvent(f, e, ...) end end end
local function runTimers() local p = PENDING or {}; PENDING = {}; for _, fn in ipairs(p) do fn() end end
fire("ADDON_LOADED", "TheEarthenShrink")
runTimers()
SlashCmdList.THEEARTHENSHRINK("")
-- v1.0 design: the first open is the welcome page, once.
assert(ns.UI.IsShowing("welcome"), "first open shows the welcome page")
assert(ns.db().welcomeSeen, "welcome page is only shown once")
SlashCmdList.THEEARTHENSHRINK("weapon")
assert(ns.db().lastTab == "weapon", "remembers the last page")
-- dump weapon tab
local function dump(id)
  local page = TheEarthenShrinkFrame.pages[id]
  print("=== " .. id)
  for i, c in ipairs(page.chips) do print("chip", c.label._text, c.value._text) end
  for _, r in ipairs(page.list.rows) do
    if r._shown then
      local cols = {}
      for _, t in ipairs(r.cols) do cols[#cols+1] = tostring(t._text) end
      print(r.data.header and ("-- " .. r.data.header) or (r.name._text .. " | " .. r.sub._text .. " | " .. table.concat(cols, " / ")))
      if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip); for _, l in ipairs(tlines) do print("     tt: " .. l) end end
    end
  end
  if rawget(page, "message") then print("CHAT(" .. #page.message .. "): " .. page.message) end
end
dump("weapon")
SlashCmdList.THEEARTHENSHRINK("spells")
dump("spells")
-- Fold up Lightning Bolt: its rank rows go away, the title stays
do
  local sp = TheEarthenShrinkFrame.pages.spells
  local function count(name)
    local n = 0
    for _, r in ipairs(sp.list.rows) do if r._shown and r.data.name == name then n = n + 1 end end
    return n
  end
  local before = count("Lightning Bolt")
  for _, r in ipairs(sp.list.rows) do if r._shown and r.data.header == "Lightning Bolt" then r._scripts.OnClick(r) end end
  print("Lightning Bolt rows:", before, "->", count("Lightning Bolt"))
  assert(before > 0 and count("Lightning Bolt") == 0 and ns.db().collapsed.spells.LB)
  sp.fold._scripts.OnClick()   -- some open: collapse all
  assert(count("Earth Shock") == 0)
  sp.fold._scripts.OnClick()   -- all folded: expand all
  assert(count("Lightning Bolt") == before and not ns.db().collapsed.spells.LB)
  print("fold tests passed")
end
TheEarthenShrinkFrame.pages.spells.sort._scripts.OnClick()
dump("spells")
SlashCmdList.THEEARTHENSHRINK("inspect")
fire("INSPECT_READY", "P-2")
runTimers()
ns.UI.Update()
dump("inspect")
ns.Chat.OpenInChatBox(TheEarthenShrinkFrame.pages.inspect.message)
SlashCmdList.THEEARTHENSHRINK("totems")
dump("totems")
SlashCmdList.THEEARTHENSHRINK("spells")
TheEarthenShrinkFrame.pages.spells.sort._scripts.OnClick()
dump("spells")
-- Enemies button: Fire Nova, Magma Totem and Chain Lightning scale with it
do
  local sp = TheEarthenShrinkFrame.pages.spells
  local SM = ns.SpellMath
  local function rowFor(name)
    for _, r in ipairs(sp.list.rows) do if r._shown and r.data.name == name and not r.data.dim then return r end end
  end
  ns.db().enemies = 1
  ns.UI.Update()
  assert(sp.enemies._text == "Enemies: 1")
  local fn1, mt1 = rowFor("Fire Nova"), rowFor("Magma Totem")
  assert(fn1 and mt1, "Fire Nova and Magma Totem on the Spells tab")
  local fnDmg1 = tonumber((fn1.cols[4]._text:gsub(",", "")))
  local mtDmg1 = tonumber((mt1.cols[4]._text:gsub(",", "")))
  sp.enemies._scripts.OnClick(); sp.enemies._scripts.OnClick()
  assert(ns.db().enemies == 3 and sp.enemies._text == "Enemies: 3")
  local fnDmg3 = tonumber((rowFor("Fire Nova").cols[4]._text:gsub(",", "")))
  local mtDmg3 = tonumber((rowFor("Magma Totem").cols[4]._text:gsub(",", "")))
  print("Fire Nova 1 vs 3 enemies:", fnDmg1, fnDmg3, "Magma:", mtDmg1, mtDmg3)
  assert(math.abs(fnDmg3 - 3 * fnDmg1) <= 2 and math.abs(mtDmg3 - 3 * mtDmg1) <= 2, "x3 damage")
  print("FN sub:", rowFor("Fire Nova").sub._text)
  dump("spells")
  -- Chain Lightning: tooltip rules, or the guess (3 targets, 30% less each jump)
  local m, hits = SM.AoeHits({ key = "CL" }, { desc = "jumping to additional nearby enemies." }, 5)
  assert(hits == 3 and math.abs(m - (1 + 0.7 + 0.49)) < 1e-9, "CL guess")
  m, hits = SM.AoeHits({ key = "CL" }, { desc = "Each jump reduces the damage by 20%. Affects 4 total targets." }, 5)
  assert(hits == 4 and math.abs(m - (1 + 0.8 + 0.64 + 0.512)) < 1e-9, "CL from tooltip")
  assert(SM.AoeHits({ key = "LB" }, {}, 3) == nil, "Lightning Bolt hits one")
  for i = 1, 3 do sp.enemies._scripts.OnClick() end
  assert(ns.db().enemies == 1, "wraps 5 -> 1")
  SlashCmdList.THEEARTHENSHRINK("aoe 2")
  assert(SM.Enemies() == 2)
  SlashCmdList.THEEARTHENSHRINK("aoe 1")
  print("enemies button tests passed")
end
SlashCmdList.THEEARTHENSHRINK("healing")
dump("healing")
-- trainer test: Forever has a new Chain Lightning ID 99001 at level 28
SPELLS[99001] = { name="Chain Lightning", rank=1, mana=120, cast=2000, desc="Hurls a lightning bolt at the enemy, dealing 200 to 227 Nature damage and then jumping to additional nearby enemies.", lvl=0 }
function GetNumTrainerServices() return 2 end
function GetTrainerServiceInfo(i) if i == 1 then return "Chain Lightning", "Rank 1", "available" end return "Healing Wave", "Rank 3", "used" end
function GetTrainerServiceLevelReq(i) return 28 end
C_TooltipInfo.GetTrainerService = function(i) return { id = 99001 } end
fire("TRAINER_SHOW"); runTimers(); runTimers()
SlashCmdList.THEEARTHENSHRINK("spells")
dump("spells")
-- Fold up Lightning Bolt: its rank rows go away, the title stays
do
  local sp = TheEarthenShrinkFrame.pages.spells
  local function count(name)
    local n = 0
    for _, r in ipairs(sp.list.rows) do if r._shown and r.data.name == name then n = n + 1 end end
    return n
  end
  local before = count("Lightning Bolt")
  for _, r in ipairs(sp.list.rows) do if r._shown and r.data.header == "Lightning Bolt" then r._scripts.OnClick(r) end end
  print("Lightning Bolt rows:", before, "->", count("Lightning Bolt"))
  assert(before > 0 and count("Lightning Bolt") == 0 and ns.db().collapsed.spells.LB)
  sp.fold._scripts.OnClick()   -- some open: collapse all
  assert(count("Earth Shock") == 0)
  sp.fold._scripts.OnClick()   -- all folded: expand all
  assert(count("Lightning Bolt") == before and not ns.db().collapsed.spells.LB)
  print("fold tests passed")
end
-- Sim Lab
SlashCmdList.THEEARTHENSHRINK("sim")
local sim = TheEarthenShrinkFrame.pages.simlab
local function dumpSim(title)
  print("=== simlab: " .. title)
  print("set:", sim.setSummary._text)
  local adds = {}
  for _, st in ipairs(ns.SimMath.STATS) do adds[#adds+1] = st.key .. "=" .. tostring(sim.sliders[st.key].value._text) end
  print("sliders:", table.concat(adds, " "))
  for _, r in ipairs(sim.list.rows) do
    if r._shown then
      local cols = {}
      for _, t in ipairs(r.cols) do cols[#cols+1] = tostring(t._text) end
      print(r.data.header and ("-- " .. r.data.header) or (r.name._text .. " | " .. r.sub._text .. " | " .. table.concat(cols, " / ")))
    end
  end
end
ns.Tabs.simlab.SetView("spells")
dumpSim("nothing changed")
sim.sliders.str:Set(17, true)
dumpSim("+17 Strength from the slider")
local melee
for _, r in ipairs(sim.list.rows) do if r._shown and r.data.name == "Melee swing" then melee = r end end
tlines = {}; melee.data.tooltip(GameTooltip); for _, l in ipairs(tlines) do print("     tt: " .. l) end
sim.sliders.int.plus._scripts.OnClick()
assert(ns.Tabs.simlab.add.int == 1, "plus button adds 1")
sim.metric._scripts.OnClick()
dumpSim("+1 Int by the + button, per mana")
-- shift-click an item somewhere in the game
for _, fn in ipairs(HOOKS.HandleModifiedItemClick) do fn("|cffffffff|Hitem:3::|h[Thinking Cap]|h|r") end
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|cffffffff|Hitem:3::|h[Thinking Cap]|h|r") end
dumpSim("shift-clicked a hat: +17 Str vs the worn hat (+10 Int, 12 spell power)")
assert(ns.Tabs.simlab.add.str == 17 and ns.Tabs.simlab.add.int == -10 and ns.Tabs.simlab.add.sp == -12)
-- drop a weapon on the Main Hand slot: the hat stays in the test set
CURSOR = "|cffffffff|Hitem:4::|h[Big Hammer]|h|r"
sim.slotButtons[16]._scripts.OnReceiveDrag()
sim.metric._scripts.OnClick()
dumpSim("dropped a 2-hander, per second (hat still in the set)")
assert(ns.Tabs.simlab.SetWeapon() and ns.Tabs.simlab.SetWeapon().speed == 3.4)
assert(ns.Tabs.simlab.add.str == 19, "hat +17 Str, plus hammer +10 Str vs axe +8 Str")
assert(ns.Tabs.simlab.add.int == -10 and ns.Tabs.simlab.SetCount() == 2)
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|Hitem:5|h[Ring]|h") end
assert(ns.Tabs.simlab.set[11] and not ns.Tabs.simlab.set[12], "ring goes in Ring 1")
sim.slotButtons[11]._scripts.OnClick(nil, "RightButton")
assert(ns.Tabs.simlab.set[12] and not ns.Tabs.simlab.set[11], "right-click moves it to Ring 2")
dumpSim("ring, other slot")
-- a second ring fills the empty Ring 1 (another link: the same link twice
-- in a row is one click)
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|Hitem:5:1|h[Ring]|h") end
assert(ns.Tabs.simlab.set[11] and ns.Tabs.simlab.set[12])
assert(ns.Tabs.simlab.add.int == 0, "hat -10 Int, two rings +5 Int each")
-- click a slot: that one item comes out
sim.slotButtons[1]._scripts.OnClick(nil, "LeftButton")
assert(not ns.Tabs.simlab.set[1] and ns.Tabs.simlab.add.str == 2, "hat out, hammer stays")
-- a trinket with effects the addon can't count 
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|Hitem:8|h[Odd Charm]|h") end
local charm = ns.Tabs.simlab.set[13]
assert(charm and #charm.notes == 3, "Use:, Chance on hit: and the odd Equip: line are listed")
assert(ns.Tabs.simlab.add.ap == 0 and ns.Tabs.simlab.add.agi == 6, "Use: attack power is NOT added, +6 Agility is")
tlines = {}; ns.Tabs.simlab.SlotTooltip(GameTooltip, 13); for _, l in ipairs(tlines) do print("     slot tt: " .. l) end
tlines = {}; ns.Tabs.simlab.SetTooltip(GameTooltip); for _, l in ipairs(tlines) do print("     set tt: " .. l) end
dumpSim("charm with a proc")
assert(sim.setSummary._text:find("not counted"))
-- a shield while the 2-hander is in: the 2-hander comes out
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|Hitem:7|h[Shield]|h") end
assert(ns.Tabs.simlab.set[17] and not ns.Tabs.simlab.set[16] and not ns.Tabs.simlab.SetWeapon())
-- the 2-hander again: the shield comes out
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|Hitem:4|h[Big Hammer]|h") end
assert(ns.Tabs.simlab.set[16] and not ns.Tabs.simlab.set[17])
-- saved per character
local savedN = 0
for _ in pairs(ns.db().simTestSet["Stormy-?"] or ns.db().simTestSet["Stormy-Forever"] or {}) do savedN = savedN + 1 end
assert(savedN == ns.Tabs.simlab.SetCount(), "set is saved")
-- stat tooltip lists the test items
ns.Tabs.simlab.SetView("stats")
for _, r in ipairs(sim.list.rows) do
  if r._shown and r.data.name == "Max mana" then
    tlines = {}; r.data.tooltip(GameTooltip); for _, l in ipairs(tlines) do print("     mana tt: " .. l) end
    local found = false
    for _, l in ipairs(tlines) do if l:find("Test set") then found = true end end
    assert(found, "stat tooltip lists the test items")
  end
end
ns.Tabs.simlab.SetView("spells")
-- a two-hander while you wear something in the off hand: it comes off
do
  local oldLink, oldTT = GetInventoryItemLink, C_TooltipInfo.GetInventoryItem
  GetInventoryItemLink = function(u, slot) if slot == 17 then return "|Hitem:7|h[Shield]|h" end return oldLink(u, slot) end
  C_TooltipInfo.GetInventoryItem = function(u, slot)
    if slot == 17 then return { lines = { {leftText="Shield"}, {leftText="+3 Strength"}, {leftText="+5 Stamina"} } } end
    return oldTT(u, slot)
  end
  ns.Tabs.simlab.ApplySet()
  assert(ns.Tabs.simlab.setInfo.off[17], "shield comes off")
  local strNow = ns.Tabs.simlab.add.str
  print("str with the shield coming off:", strNow)
  tlines = {}; ns.Tabs.simlab.SlotTooltip(GameTooltip, 17); for _, l in ipairs(tlines) do print("     off tt: " .. l) end
  GetInventoryItemLink, C_TooltipInfo.GetInventoryItem = oldLink, oldTT
  ns.Tabs.simlab.ApplySet()
  assert(ns.Tabs.simlab.add.str - strNow == 3, "the worn shield's 3 Str left the numbers")
end
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|Hitem:6|h[Bag]|h") end
dumpSim("a bag")
ns.SimMath.SetTalentPoints("MD", 3)
sim.clear._scripts.OnClick()
dumpSim("cleared")
-- v0.40.0: the Stat Lab's weapon buff is the Weapon Buffs tab's best
-- setup (buff + totem, Strength of Earth down), and the picker under the
-- DPS view goes Windfury, Rockbiter, Flametongue, Frostbrand, best.
do
  local T, SU, Ro = ns.Tabs.simlab, ns.Setup, ns.Rotation
  ns.db().simStyle = "enh"
  ns.db().simView = "weapon"   -- saved from v0.39: the Buffs view is gone
  assert(T.View() == "stats", "no more Buffs view")
  for _, b in pairs(sim.viewButtons) do assert(b ~= nil) end
  local nViews = 0
  for _ in pairs(sim.viewButtons) do nViews = nViews + 1 end
  assert(nViews == 5, "five views")
  T.SetView("total")
  local both = SU.CompareEarth(ns.Profile.Player())
  local set = both.with or both.without
  assert(T.setup and set.best and T.setup.buff == set.best.row.buff and T.setup.totem == set.best.choice.key,
    "Stat Lab uses the Weapon Buffs tab's best: " .. tostring(T.setup and T.setup.short))
  print("best setup:", T.setup.short, "+" .. T.setup.dps)
  dumpSim("DPS view, the Weapon Buffs tab's best setup")
  -- The DPS view counts that buff (and its totem) in the swings.
  local res = Ro.Total(T.lastQ, { style = Ro.Style(), setup = T.setup })
  local imbue
  for _, part in ipairs(res.parts) do if part.key == "imbue" then imbue = part end end
  assert(imbue and imbue.imbueKey == T.setup.buff, "the picked buff is in the mix")
  assert(ns.ImbueMath.override == nil, "totem switch put back")
  -- The button under the DPS view.
  local wbtn = sim.mixButtons[1]
  assert(wbtn.entry and wbtn.entry.weapon and wbtn._text:find("^Best: "), tostring(wbtn._text))
  local seen = {}
  for i = 1, 4 do
    wbtn._scripts.OnClick(wbtn)
    local pick = ns.db().weaponPick
    seen[#seen + 1] = pick
    assert(T.setup.buff == pick and T.setup.picked, "picked " .. tostring(pick))
    tlines = {}; wbtn.entry.tip(GameTooltip)
  end
  assert(table.concat(seen, ",") == "WF,RB,FT,FB", table.concat(seen, ","))
  for _, l in ipairs(tlines) do print("     tt: " .. l) end
  wbtn._scripts.OnClick(wbtn)
  assert(ns.db().weaponPick == nil and not T.setup.picked, "back to the best")
  -- A picked buff is used by the Weights and Stats views too.
  ns.db().weaponPick = "RB"
  T.SetView("weights")
  assert(T.setup.buff == "RB" and T.lastWeights.now.setup and T.lastWeights.now.setup.buff == "RB", "weights use the pick")
  T.SetView("stats")
  local wrow
  for _, r in ipairs(sim.list.rows) do if r._shown and r.data.name == "Weapon buff" then wrow = r end end
  assert(wrow and wrow.sub._text:find("Rockbiter"), "stats view shows the weapon buff")
  ns.db().weaponPick = nil
  T.Update(T.page)
  -- Flametongue Totem is a Fire totem: no Searing Totem with it.
  local me = ns.Profile.Player()
  local function has(r, key) for _, part in ipairs(r.parts) do if part.key == key then return part end end end
  local plain = Ro.Total(me, { style = Ro.STYLE_BY_ID.enh })
  local withFTT = Ro.Total(me, { style = Ro.STYLE_BY_ID.enh, setup = { buff = "WF", totem = "FTT" } })
  local withWFT = Ro.Total(me, { style = Ro.STYLE_BY_ID.enh, setup = { buff = "WF", totem = "WFT" } })
  assert(has(plain, "ST") and not has(withFTT, "ST") and has(withWFT, "ST"), "FT Totem replaces Searing")
  local m1, m2 = has(plain, "melee"), has(withWFT, "melee")
  assert(m2.dps > m1.dps, "Windfury Totem's extra attacks are in the swings")
  local found
  for _, l in ipairs(m2.lines) do if l == "Includes Windfury Totem" then found = true end end
  assert(found, "says it")
  assert(ns.ImbueMath.override == nil)
  print("v0.40 weapon setup tests passed")
end
-- Flametongue Totem in group: Windfury's extra attacks get the totem fire
ns.ImbueMath.override = { ftTotem = true }
dumpSim("Flametongue Totem on")
ns.ImbueMath.override = nil
ns.ImbueMath.RULES.ftCoef = 0.1
sim.clear._scripts.OnClick()
ns.Tabs.simlab.SetView("stats")
dumpSim("stats view")
-- Total view: the whole mix, now vs with changes
ns.Tabs.simlab.SetView("total")
dumpSim("total view, nothing changed")
sim.sliders.str:Set(20, true)
dumpSim("total view, +20 Str")
-- v0.39: the simulated fights come first; the math total is the first
-- row after them.
local totalRow
for _, r in ipairs(sim.list.rows) do
  if not totalRow and r._shown and r.data.name and r.data.name:find("all together") then totalRow = r end
end
assert(totalRow and totalRow.data.name:find("all together"), "the math total row")
assert(totalRow.cols[3]._text:find("^%+"), "more Strength = more total DPS")
sim.clear._scripts.OnClick()
-- Weights view: one number per stat, Strength = 1
ns.Tabs.simlab.SetView("weights")
dumpSim("weights view")
local W8 = ns.Tabs.simlab.lastWeights
assert(math.abs(W8.rows.str.weight - 1) < 1e-6, "Strength is 1.00")
assert(W8.rows.agi.weight > 0 and W8.rows.ap.weight > 0 and W8.rows.wdps.weight > 0, "melee stats count")
assert(W8.rows.sp.weight > 0, "spell power counts (shocks, shield, totem)")
assert(W8.rows.sta.weight == 0.25, "stamina estimate")
local intNoTalents = W8.rows.int.weight
ns.SimMath.SetTalentPoints("MQ", 2)
ns.Tabs.simlab.Update(sim)
print("Int weight: MD 3 + MQ 0 =", intNoTalents, " MD 3 + MQ 2 =", ns.Tabs.simlab.lastWeights.rows.int.weight)
assert(ns.Tabs.simlab.lastWeights.rows.int.weight > intNoTalents, "Mental Quickness makes Intellect worth more")
print("PAWN:", ns.Rotation.PawnString(ns.Tabs.simlab.lastWeights))
print("PLAIN:", ns.Rotation.PlainList(ns.Tabs.simlab.lastWeights))
for _, r in ipairs(sim.list.rows) do if r._shown and r.data.name == "Pawn scale" then r._scripts.OnClick(r) end end
assert(sim.copyBox and sim.copyBox.edit._text:find("^%( Pawn: v1:"), "copy box has the Pawn string")
-- Detail section opens
for _, r in ipairs(sim.list.rows) do if r._shown and r.data.header and r.data.header:find("^Detail") then r._scripts.OnClick(r) end end
dumpSim("weights view, detail open")
-- Talents: turn off, then back to real
ns.SimMath.SetTalentOn("MD", false)
assert(ns.SimMath.Talent("MD").points == 0 and ns.SimMath.Talent("MD").set == 3)
ns.SimMath.SetTalentOn("MD", true)
assert(ns.SimMath.Talent("MD").points == 3)
ns.SimMath.ResetTalents()
assert(ns.SimMath.Talent("MD").points == 0, "no real talents in the fake game")
-- Caster and healer styles
ns.db().simStyle = "ele"; ns.Tabs.simlab.SetView("total"); dumpSim("caster total")
ns.Tabs.simlab.SetView("weights"); dumpSim("caster weights")
assert(math.abs(ns.Tabs.simlab.lastWeights.rows.sp.weight - 1) < 1e-6, "caster: Spell Power is 1.00")
ns.db().simStyle = "resto"; ns.Tabs.simlab.Update(sim); dumpSim("healer weights")
assert(math.abs(ns.Tabs.simlab.lastWeights.rows.heal.weight - 1) < 1e-6, "healer: Healing is 1.00")
-- The Healing slider changes heals now (it didn't before v0.10)
ns.Tabs.simlab.SetView("spells")
sim.sliders.heal:Set(50, true)
dumpSim("healing +50")
for _, r in ipairs(sim.list.rows) do
  if r._shown and r.data.name == "Healing Wave" then assert(r.cols[3]._text:find("^%+"), "Healing slider raises Healing Wave") end
end
sim.clear._scripts.OnClick()
ns.db().simStyle = "enh"
-- Window closed: shift-clicks are ignored
TheEarthenShrinkFrame:Hide()
for _, fn in ipairs(HOOKS.ChatEdit_InsertLink) do fn("|Hitem:3|h[Thinking Cap]|h") end
assert(ns.Tabs.simlab.SetCount() == 0, "ignored while closed")

-- Windfury sound (the events here are FAKE)
SOUNDS = 0
function GetTime() return (FAKE_TIME or 0) end
function PlaySound(id, ch) SOUNDS = SOUNDS + 1; print("PlaySound", id, ch) end
C_Spell.GetSpellName = function(id) return ({ [25584] = "Windfury Attack", [8232] = "Windfury Weapon" })[id] end
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 8232)   -- buffing the weapon: no sound
FAKE_TIME = 10
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 25584)  -- proc: sound
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-3", 25584)  -- same proc again: no 2nd sound
FAKE_TIME = 14
SlashCmdList.THEEARTHENSHRINK("sound")                         -- switch off
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-4", 25584)  -- off: no sound
SlashCmdList.THEEARTHENSHRINK("sound on")             -- plays it once to hear it
print("sounds played (expect 2: 1 proc + switching on):", SOUNDS)
assert(SOUNDS == 2)

-- Weapon buff comparison tests -------------------------------------------
local function compare()
  local out = {}
  for _, e in ipairs(ns.ImbueMath.Compare(ns.Profile.Player())) do
    out[e.key] = e
  end
  return out, ns.ImbueMath.Compare(ns.Profile.Player())[1].key
end
local base, best = compare()
print("default:", best, "WF", base.WF.calc.dps, "RB", base.RB.calc.dps, "FT", base.FT.calc.dps, "FB", base.FB.calc.dps)
assert(base.WF.calc and not base.WF.calc.fromFallback, "WF tooltip should be read now")

-- Windfury Totem on: the totem helps every buff; WF still adds on top if they stack
ns.ImbueMath.override = { wfTotem = true }
local t1 = compare()
print("totem on, stacks:", "WF", t1.WF.calc.dps, "RB", t1.RB.calc.dps)
assert(t1.RB.calc.dps > base.RB.calc.dps, "Rockbiter should gain from totem extra attacks")
ns.ImbueMath.override = nil
assert(ns.ImbueMath.RULES.ftCoef == 0.1, "Flametongue share is the measured one")

-- Flametongue spell power share
ns.ImbueMath.RULES.ftCoef = 0.5
local c1 = compare()
print("ftcoef 0.5: FT", c1.FT.calc.dps)
assert(c1.FT.calc.dps > base.FT.calc.dps)
ns.ImbueMath.RULES.ftCoef = 0.1

-- Tooltip missing: Windfury rank 1 falls back to the built-in numbers
local saved = SPELLS[8232].desc
SPELLS[8232].desc = ""
ns.SpellData.Rebuild()
local fb = compare()
print("WF no tooltip:", fb.WF.calc and fb.WF.calc.dps, fb.WF.calc and fb.WF.calc.fromFallback)
assert(fb.WF.calc and fb.WF.calc.fromFallback and math.abs(fb.WF.calc.dps - base.WF.calc.dps) < 0.01)
SPELLS[8232].desc = saved
ns.SpellData.Rebuild()

-- Rockbiter already on the weapon: its 150 AP is taken out first
local oldTT = C_TooltipInfo.GetInventoryItem
C_TooltipInfo.GetInventoryItem = function(u, slot)
  local d = oldTT(u, slot)
  if slot == 16 then table.insert(d.lines, { leftText = "Rockbiter 4 (59 min)" }) end
  return d
end
local oldAP = UnitAttackPower
function UnitAttackPower() return 450, 40, 0 end   -- 340 + 150 from Rockbiter
local rb = compare()
print("Rockbiter on:", "WF", rb.WF.calc.dps, "RB", rb.RB.calc.dps)
assert(math.abs(rb.WF.calc.dps - base.WF.calc.dps) < 0.01, "Rockbiter AP should be removed")
C_TooltipInfo.GetInventoryItem, UnitAttackPower = oldTT, oldAP
print("weapon buff tests passed")


-- Mental Quickness -----------------------------------------------------------
ns.SimMath.ResetTalents()
assert(ns.SimMath.Talent("MQ").points == 0, "no talent API in the fake game -> 0")
GetNumTalentTabs = function() return 1 end
GetNumTalents = function() return 2 end
GetTalentInfo = function(tab, i)
  if i == 1 then return "Mental Quickness", 0, 1, 1, 1, 2 end
  return "Mental Dexterity", 0, 1, 1, 2, 3
end
local mq = ns.SimMath.Talent("MQ")
print("mental quickness from talents:", mq.real, mq.max, mq.points)
assert(mq.real == 1 and mq.max == 2 and mq.points == 1 and not mq.changed)
assert(ns.SimMath.Talent("MD").points == 2, "Mental Dexterity 2/3 read from talents")
local p0 = ns.Profile.Player()
local q0 = ns.SimMath.Apply(p0, { int = 100 }, { mentalQuick = 1 })
print("+100 Int with 1 point: SP", p0.sp.Nature, "->", q0.sp.Nature, "healing", p0.healing, "->", q0.healing)
-- Forever text (/es export 2026-11-29): 15% / 30% over 2 ranks = 15% per point
assert(math.abs(q0.sp.Nature - p0.sp.Nature - 15) < 1e-9 and math.abs(q0.healing - p0.healing - 15) < 1e-9)
-- Mental Dexterity: 100% split over 3 points (patch rule) -> 2 points = 0.667 AP per Int
local q1 = ns.SimMath.Apply(p0, { int = 30 }, { mentalDex = 2 })
assert(math.abs(q1.ap - p0.ap - 20) < 1e-9, "2 points of MD: 30 Int = 20 AP")
-- Test another build with the slider, then go back to real. v0.40.0:
-- the 4 rows under the sliders are gone; the Talents list (left box,
-- Talents) has every talent and the Real button.
function TalentListRow(name)
  local S = ns.SimMath
  ns.db().simLeftMode = "talents"
  local idx
  for i, n in ipairs(S.SpecTalents()) do if n == name then idx = i end end
  assert(idx, "talent in the list: " .. name)
  sim.talentOffset = idx - 1
  ns.Tabs.simlab.Update(sim)
  local row = sim.talentList[idx - sim.talentOffset]
  assert(row and row._shown and row.label._text == name, "row for " .. name)
  return row
end
ns.UI.Update()
assert(sim.talents == nil and sim.talentReset == nil, "no talent rows under the sliders")
TalentListRow("Mental Quickness"):Set(2, true)  -- (the fake slider has no memory, so set it directly)
assert(ns.SimMath.Talent("MQ").points == 2 and ns.SimMath.Talent("MQ").changed)
assert(TalentListRow("Mental Quickness").value._text:find("2/2"), "shows 2/2")
local mdRow = TalentListRow("Mental Dexterity")
mdRow.check:SetChecked(false); mdRow.check._scripts.OnClick(mdRow.check)
assert(ns.SimMath.Talent("MD").points == 0)
sim.talentListReal._scripts.OnClick()
ns.db().simLeftMode, sim.talentOffset = "stats", 0
assert(ns.SimMath.Talent("MQ").points == 1 and ns.SimMath.Talent("MD").points == 2, "Real = back to your talents")
dumpSim("talents read from the game")
print("mental quickness tests passed")

-- Tooltip method (Forever tooltips go up with spell power) ----------------------
FAKE_SP = 64
ns.SpellData.Rebuild()
local oldDesc = SPELLS[943].desc
SPELLS[943].desc = "Casts a bolt of lightning at the target for 1,148 to 1,166 Nature damage."
-- No double counting: at the spell power the tooltip was read with, the math
-- gives the tooltip's own average.
ns.db().tooltipIncludesSpellPower = true
ns.SpellData.Rebuild()
local rk = ns.SpellData.Best("LB", 30)
local cc = ns.SpellMath.Calc(ns.RANKS_BY_KEY.LB, rk, ns.Profile.Player())
print("spRead", rk.spRead, "direct", cc.direct, "tooltip avg", (1148 + 1166) / 2)
assert(math.abs(cc.direct - 1157) < 1e-9)
SPELLS[943].desc = oldDesc
print("tooltip method tests passed")

-- Flametongue Totem stacking, Stormstrike, game change check ---------------------
SPELLS[8227] = { name="Flametongue Totem", rank=1, mana=50, cast=0, desc="Summons a Flametongue Totem. Party members' weapons deal 6 to 22 additional Fire damage per hit, based on the speed of the weapon. Lasts 2 min.", lvl=28 }
SPELLS[77001].desc = "Instantly strike an enemy with both weapons for 150% weapon damage. Your next Lightning Bolt, Chain Lightning or Earth Shock deals 20% more damage."
local oldTip = C_TooltipInfo.GetSpellByID
C_TooltipInfo.GetSpellByID = function(id)
  local d = oldTip(id)
  if d and id == 77001 then table.insert(d.lines, { leftText = "Instant", rightText = "6 sec cooldown" }) end
  return d
end
FAKE_SP = 64
ns.SpellData.Rebuild()
local function ftDps()
  local out = {}
  for _, e in ipairs(ns.ImbueMath.Compare(ns.Profile.Player())) do out[e.key] = e.calc and e.calc.dps end
  return out
end
local off = ftDps()
ns.ImbueMath.override = { ftTotem = true }
local stack = ftDps()
print("FT weapon gain: totem off", off.FT, "totem stacks", stack.FT)
assert(math.abs(stack.FT - off.FT) < 1e-6, "stacking: the weapon adds the same on top")
local fttT = ns.ImbueMath.FtTotem(ns.Profile.Player())
print("FT totem per hit", fttT.perHit, "searing dps", ns.TotemMath.SearingDps(ns.Profile.Player()))
ns.ImbueMath.override = nil
local ss = ns.SpellData.Best("SS", 30)
print("Stormstrike", ss.strikePct, ss.cooldown)
assert(ss.strikePct == 1.5 and ss.cooldown == 6)
print("Mental Dexterity ratio", ns.SimMath.MentalDexRatio())
print("hotfix check tests passed")

-- Minimap button: click toggles the window, drag saves the angle, hide/show
local mb = TheEarthenShrink
assert(mb, "minimap button made")
local win = TheEarthenShrinkFrame
win:Hide()
mb._scripts.OnClick(mb, "LeftButton"); assert(win:IsShown(), "left-click opens")
mb._scripts.OnClick(mb, "LeftButton"); assert(not win:IsShown(), "left-click closes")
mb._scripts.OnDragStart(mb); mb._scripts.OnUpdate(mb); mb._scripts.OnDragStop(mb)
assert(math.abs(ns.db().minimap.angle - 90) < 0.01, "dragged to top = 90 degrees")
mb._scripts.OnClick(mb, "RightButton"); assert(TheEarthenShrinkMinimapMenu:IsShown(), "right-click menu")
ns.db().minimap.lock = true; MOUSE = { 900, 700 }
mb._scripts.OnDragStart(mb); assert(mb._scripts.OnUpdate == nil or ns.db().minimap.angle == 90, "locked")
SlashCmdList.THEEARTHENSHRINK("minimap"); assert(not mb:IsShown() and ns.db().minimap.hide)
SlashCmdList.THEEARTHENSHRINK("minimap"); assert(mb:IsShown() and not ns.db().minimap.hide)
SlashCmdList.THEEARTHENSHRINK("minimap reset"); assert(ns.db().minimap.angle == 200 and not ns.db().minimap.lock)
TheEarthenShrink_OnCompartmentClick("TheEarthenShrink", "LeftButton"); assert(win:IsShown(), "compartment opens")
print("minimap button tests passed")

-- Talents that change tooltips (Elemental Weapons etc.) ---------------------------
-- "Elemental Weapons and Spirit Weapons change Rockbiter, so
-- inspecting a low level Shaman used MY talented numbers." The talent texts
-- below are MADE UP test text in the Classic style, not Forever's.
local TM = ns.TalentMods
local found = TM.ParseText("Increases the attack power bonus of your Rockbiter Weapon by 14%, your Flametongue Weapon damage by 10% and your Frostbrand Weapon damage by 10%.")
assert(#found == 3 and found[1].key == "RB" and found[1].pct == 14 and found[2].key == "FT" and found[2].pct == 10 and found[3].key == "FB")
found = TM.ParseText("Reduces the mana cost of your Shock spells by 4%.")
assert(#found == 3 and found[1].kind == "cost" and found[1].pct == 4)
found = TM.ParseText("Increases the damage done by your Searing and Magma Totems and Flametongue Totem by 15%.")
assert(#found == 3 and found[1].key == "ST" and found[2].key == "MT" and found[3].key == "FTT" and found[3].pct == 15, "Searing and Magma Totems")
local f2, unread = TM.ParseText("Your Rockbiter Weapon also gives 10 extra attack power.")
assert(#f2 == 0 and unread[1] == "RB", "flat number: flagged, not guessed")
f2 = TM.ParseText("Increases your chance to parry by 5%. Reduces the cooldown of your shocks by 1 sec.")
-- v0.21: shock cooldown is read now (Reverberation); parry is still skipped.
assert(#f2 == 3 and f2[1].kind == "cd" and f2[1].sec == -1, "cooldown read, parry not")
f2 = TM.ParseText("Increases the critical strike chance of your Lightning Bolt by 2%.")
assert(#f2 == 1 and f2[1].kind == "crit" and f2[1].pct == 2, "crit chance is read as crit, not damage")
-- v0.16: the talents to count. Texts are MADE UP in the
-- Classic style; the real Forever texts come from /es talents.
f2 = TM.ParseText("Increases the damage done by your Lightning Shield orbs by 5%.")
assert(#f2 == 1 and f2[1].key == "LS" and f2[1].kind == "power" and f2[1].pct == 5, "Improved Lightning Shield")
f2 = TM.ParseText("Reduces the Mana cost of your totems by 5%.")
assert(#f2 >= 8 and f2[1].kind == "cost", "Totemic Focus: every totem")
f2 = TM.ParseText("Increases the effect of your Strength of Earth and Grace of Air Totems by 15%.")
assert(#f2 == 0, "two named totems are not all totems")
f2 = TM.ParseText("Reduces the cooldown of your Totemic Recall.")
assert(#f2 == 0, "totemic is not totem")
f2 = TM.ParseText("Reduces the casting time of your Healing Wave spell by 0.1 sec.")
assert(#f2 == 1 and f2[1].key == "HW" and f2[1].kind == "time" and math.abs(f2[1].sec + 0.1) < 1e-9, "Improved Healing Wave")
f2 = TM.ParseText("Reduces the mana cost of your healing spells by 1%.")
assert(#f2 == 4 and f2[1].kind == "cost", "Tidal Focus")
f2 = TM.ParseText("Increases the critical effect chance of your healing spells by 1%.")
assert(#f2 == 4 and f2[1].kind == "crit" and f2[1].pct == 1, "Tidal Mastery")
f2 = TM.ParseText("Increases the effectiveness of your healing spells by 2%.")
assert(#f2 == 4 and f2[1].kind == "power" and f2[1].pct == 2, "Purification")
f2 = TM.ParseText("Increases the effect of your Mana Spring and Healing Stream Totems by 5%.")
assert(#f2 == 2 and f2[1].key == "MST" and f2[2].key == "HST" and f2[1].kind == "power", "Restorative Totems: not all totems")
f2 = TM.ParseText("Allows 50% of your Mana regeneration to continue while casting.")
assert(#f2 == 1 and f2[1].key == "_regen" and f2[1].pct == 50, "Mindfulness")
print("talent text reader tests passed")

SPELLS[90001] = { name = "Elemental Weapons", rank = 1, mana = 0, cast = 0, lvl = 1,
  desc = "Increases the attack power bonus of your Rockbiter Weapon by 14%, your Flametongue Weapon damage by 10% and your Frostbrand Weapon damage by 10%." }
SPELLS[90002] = { name = "Spirit Weapons", rank = 1, mana = 0, cast = 0, lvl = 1,
  desc = "Gives a chance to parry enemy melee attacks and reduces all threat generated by 30%." }
SPELLS[90003] = { name = "Convection", rank = 1, mana = 0, cast = 0, lvl = 1,
  desc = "Reduces the mana cost of your Shock spells by 4%." }
local TALENT_IDS = { ["Elemental Weapons"] = 90001, ["Spirit Weapons"] = 90002, ["Convection"] = 90003 }
C_Spell.GetSpellIDForSpellIdentifier = function(name) return TALENT_IDS[name] end
-- You: Elemental Weapons 2/3, Spirit Weapons 1/1, Convection 2/5.
-- The inspected player: only Spirit Weapons (or unreadable, below).
local MY = { { "Elemental Weapons", 2, 3 }, { "Spirit Weapons", 1, 1 }, { "Convection", 2, 5 }, { "Mental Quickness", 1, 5 }, { "Mental Dexterity", 2, 3 } }
local THEIRS = { 0, 1, 0, 0, 0 }
GetNumTalents = function() return #MY end
GetTalentInfo = function(tab, i, inspect)
  local t = MY[i]
  return t[1], 0, 1, i, inspect and THEIRS[i] or t[2], t[3]
end
TM.Reset()
FAKE_SP = 0
ns.SpellData.Rebuild()
local me = ns.Profile.Player()
local function rbAp(p)
  for _, e in ipairs(ns.ImbueMath.Compare(p)) do if e.key == "RB" then return e.calc and e.rank.imbue.ap, e end end
end
local mine, eMine = rbAp(me)
print("Rockbiter for you:", mine)
assert(mine == 150, "your own tooltip number stays the same (no double count)")
-- Inspect someone with no Elemental Weapons. Since v0.21 the numbers come
-- from Forever's own text for each rank (Data/TalentData.lua): 2 points of
-- Elemental Weapons = Rockbiter +13%, Flametongue +10%.
local them = ns.Profile.FromGear("target", { name = "Kaz", level = 28, classFile = "SHAMAN" })
assert(not them.talentsUnknown and them.talentPoints["Elemental Weapons"] == 0)
local theirs, eThem = rbAp(them)
print("Rockbiter for Kaz (no Elemental Weapons):", theirs)
assert(math.abs(theirs - 150 / 1.13) < 1e-9, "talent taken out")
local ftMe, ftThem = ns.SpellData.Best("FT", 30, me), ns.SpellData.Best("FT", 28, them)
assert(math.abs(ftThem.imbue.max - ftMe.imbue.max / 1.10) < 1e-9)
for _, l in ipairs(eThem.calc.lines) do print("   ", type(l) == "table" and (l[1] .. ": " .. l[2]) or l) end
-- Shock mana: Convection 2 points is inside your mana cost
local esMe, esThem = ns.SpellData.Best("ES", 28, me), ns.SpellData.Best("ES", 28, them)
print("Earth Shock mana: you", esMe.mana, "Kaz", esThem.mana)
assert(esMe.mana == 30 and math.abs(esThem.mana - 30 / 0.96) < 1e-9)
local cThem = ns.SpellMath.Calc(ns.RANKS_BY_KEY.ES, ns.SpellData.Best("ES", 28), them)
assert(math.abs(cThem.mana - 30 / 0.96) < 1e-9, "Calc adjusts too")
local cAgain = ns.SpellMath.Calc(ns.RANKS_BY_KEY.ES, esThem, them)
assert(math.abs(cAgain.mana - 30 / 0.96) < 1e-9, "never adjusted twice")
-- Their talents can't be read: counted as none, and flagged
THEIRS = { 0, 0, 0, 0, 0 }
local unknown = ns.Profile.FromGear("target", { name = "Kaz", level = 28, classFile = "SHAMAN" })
assert(unknown.talentsUnknown, "level 28 with 0 points = couldn't read")
assert(math.abs(rbAp(unknown) - 150 / 1.13) < 1e-9)
print("talents row:", ns.TalentMods.Summary(unknown))
-- Sim Lab: the tick box and "Real" change Rockbiter too
ns.SimMath.ResetTalents()
assert(ns.SimMath.Talent("EW").real == 2 and ns.SimMath.Talent("EW").points == 2)
local function simRb()
  local q = ns.SimMath.Apply(me, ns.SimMath.Empty(), ns.SimMath.TalentOpts())
  return rbAp(q)
end
assert(simRb() == 150, "real talents: same as your tooltip")
ns.SimMath.SetTalentOn("EW", false)
assert(math.abs(simRb() - 150 / 1.13) < 1e-9, "Elemental Weapons off in the Sim Lab")
ns.SimMath.SetTalentPoints("EW", 3)
assert(math.abs(simRb() - 150 / 1.13 * 1.20) < 1e-9, "3 points = 20% (Forever text)")
ns.SimMath.ResetTalents()
assert(simRb() == 150, "Real = back to your tooltip")
-- Rockbiter already on YOUR weapon is taken out of your AP; an inspected
-- player's AP comes from gear, so nothing is taken out.
them.imbueNow = "RB"
ns.ImbueMath.Compare(them)
assert(ns.ImbueMath.lastCtx.removedRB == nil)
-- Screens draw without errors
ns.Inspect.profile = them
SlashCmdList.THEEARTHENSHRINK("inspect")
SlashCmdList.THEEARTHENSHRINK("sim")
ns.UI.Update()
SlashCmdList.THEEARTHENSHRINK("spells")
ns.UI.Update()
local tt = { AddLine = function() end, AddDoubleLine = function() end }
ns.Tabs.simlab.TalentTooltip(tt, "EW")
ns.Tabs.simlab.TalentTooltip(tt, "SW")
print("talent tooltip tests passed")

-- Chat message: plain "why" sentence and the talents counted ----------------------
THEIRS = { 0, 1, 0, 0, 2 }   -- Spirit Weapons 1, Mental Dexterity 2
local kaz = ns.Profile.FromGear("target", { name = "Kaz", level = 28, classFile = "SHAMAN" })
assert(kaz.mentalDex == 2 and kaz.apFromInt > 0, "their Mental Dexterity adds attack power")
local msg = ns.Chat.Build(kaz, ns.ImbueMath.Compare(kaz))
print("chat (inspect):", msg, #msg)
assert(#msg <= 255 and msg:find("Why: ") and msg:find("wins, ") and (msg:find("Mental Dexterity 2") or msg:find("MD 2")) and (msg:find("no Elemental Weapons") or msg:find("EW 0")))
local mine = ns.Chat.Build(ns.Profile.Player(), ns.ImbueMath.Compare(ns.Profile.Player()))
print("chat (you):", mine, #mine)
assert(#mine <= 255 and (mine:find("Elemental Weapons 2") or mine:find("EW 2")))
local unk = ns.Profile.FromGear("target", { name = "Kaz", level = 28, classFile = "SHAMAN" })
THEIRS = { 0, 0, 0, 0, 0 }
unk = ns.Profile.FromGear("target", { name = "Kaz", level = 28, classFile = "SHAMAN" })
local m3 = ns.Chat.Build(unk, ns.ImbueMath.Compare(unk))
print("chat (unknown):", m3)
assert(m3:find("Talents") and #m3 <= 255)
-- Flametongue with a spell power share: says how much it needs
local m4 = ns.Chat.Build(ns.Profile.Player(), ns.ImbueMath.Compare(ns.Profile.Player()))
print("chat (ft coef):", m4, #m4)
assert(#m4 <= 255)
print("chat message tests passed")

-- Totem timer ------------------------------------------------------------------
-- All numbers are MADE UP (fake tooltip: Mana Spring R1 = 40 mana, 4 mana every
-- 2 sec). The fake game timer says it lasts 22 sec.
local TT = ns.TotemTracker
TT.Clear()
FAKE_TIME = 100
FAKE_MANA = 1000
function UnitPower() return FAKE_MANA end
TOTEMS = {}
function GetTotemInfo(slot) local t = TOTEMS[slot]; if t then return true, t.name, t.start, t.dur, 136053 end; return false, "", 0, 0 end
C_Spell.GetSpellName = function(id) return ({ [5675] = "Mana Spring Totem", [8071] = "Stoneskin Totem", [25584] = "Windfury Attack" })[id] end
local function step(sec) -- move time forward in 0.1 sec steps
  for _ = 1, math.floor(sec * 10 + 0.5) do FAKE_TIME = FAKE_TIME + 0.1; local fn = TT.ticker._scripts.OnUpdate; if fn then fn(TT.ticker, 0.1) end end
end
local function drop(slot, id, name)
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "c", id)
  TOTEMS[slot] = { name = name, start = FAKE_TIME, dur = 22 }
  fire("PLAYER_TOTEM_UPDATE", slot)
end
local function tick(n) FAKE_MANA = FAKE_MANA + (n or 4); fire("UNIT_POWER_UPDATE", "player", "MANA") end
SlashCmdList.THEEARTHENSHRINK("totems")
-- Drop 1: stays the full 22 sec, you get all 11 ticks -> paid off
drop(3, 5675, "Mana Spring Totem")
local rec = TT.Active("Water")
assert(rec and rec.duration == 22 and rec.durationFrom == "game timer" and rec.payoffTicks == 10 and rec.payoffSec == 20, "drop 1 started")
for i = 1, 11 do step(2); tick() end
FAKE_MANA = FAKE_MANA + 7; fire("UNIT_POWER_UPDATE", "player", "MANA")  -- normal regen: not a tick
step(0.6)
assert(not TT.Active("Water"), "ran out")
-- Drop 2: you walk away after 3 ticks; it stays down the full time
drop(3, 5675, "Mana Spring Totem")
for i = 1, 3 do step(2); tick() end
step(17)
-- Drop 3: replaced by a new Mana Spring after 8 sec
drop(3, 5675, "Mana Spring Totem")
for i = 1, 4 do step(2); tick() end
drop(3, 5675, "Mana Spring Totem")
-- Drop 4: the totem gets killed after 5 sec (slot goes empty)
step(5); TOTEMS[3] = nil; fire("PLAYER_TOTEM_UPDATE", 3)
-- An earth totem the game timer tells us about before the cast does
TOTEMS[2] = { name = "Stoneskin Totem", start = FAKE_TIME, dur = 120 }
fire("PLAYER_TOTEM_UPDATE", 2)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "c", 8071)
step(1)
assert(TT.Active("Earth").how == "totem timer + your cast", "not started twice")
local s = TT.Summary("MST")
print("totem log:", TT.ShortLine("MST"))
for _, l in ipairs(TT.TooltipLines("MST")) do print("   ", type(l) == "table" and (l[1] .. " = " .. l[2]) or l) end
assert(s.n == 4 and s.full == 2, "4 drops, 2 ran full time")
assert(s.reasons.replaced == 1 and s.reasons.gone == 1)
assert(s.paidTime == 2 and s.paidTicks == 1, "drop 2 stood long enough but you didn't get the ticks")
assert(s.gained == 44 + 12 + 16 and s.spent == 160)
ns.UI.Update()
local tp = TheEarthenShrinkFrame.pages.totems
print("live:", tp.bars[2].label._text, tp.bars[2].right._text, "|", tp.bars[3].label._text, "|", tp.logLine._text)
assert(tp.logLine._text:find("4 drops"))
dump("totems")
TT.Clear()
assert(not TT.Summary("MST"))
print("totem timer tests passed")

-- Mana ticks merged with regen, Restorative Totems, live tooltip (v0.26.0) -----
do
  TT.Clear()
  local oldRegen = GetManaRegen
  GetManaRegen = function() return 7.5, 7.5 end   -- made up: 15 mana per 2 sec regen tick
  drop(3, 5675, "Mana Spring Totem")
  local r = TT.Active("Water")
  assert(r.isMana and r.perTick == 4, "mana totem")
  -- tick + regen in one jump (4 + 15)
  step(2); tick(19)
  assert(r.ticks == 1, "tick merged with regen counted")
  -- regen alone (15): not a tick
  step(1); tick(15)
  assert(r.ticks == 1, "regen alone is not a tick")
  -- Restorative Totems 5/5: 5 mana instead of 4, alone
  step(1); tick(5)
  assert(r.ticks == 2 and r.seenPerTick == 5, "+25% talent tick counted, amount learned")
  -- two tick-sized gains 0.3 sec apart: only one counts
  step(2); tick(4); step(0.3); tick(4)
  assert(r.ticks == 3, "one tick per 2 sec")
  -- the box row and the tooltip show the ticks
  SlashCmdList.THEEARTHENSHRINK("tm")
  local info = ns.Tabs.totems.LiveInfo("Water")
  assert(info.tickText == "3/10", "row tick text " .. tostring(info.tickText))
  -- live tooltip: redraws while hovered, stops when the owner changes
  local Tab = ns.Tabs.totems
  local owner = CreateFrame("Frame")
  local tipOwner
  GameTooltip.SetOwner = function(_, o) tipOwner = o end
  GameTooltip.GetOwner = function() return tipOwner end
  GameTooltip.ClearLines = function() tlines = {} end
  tlines = {}
  Tab.ShowLiveTooltip(owner, "Water")
  local function tipHas(txt) for _, l in ipairs(tlines) do if tostring(l):find(txt, 1, true) then return true end end end
  assert(tipHas("Ticks you got  ||  3 of"), "ticks line filled")
  step(2); tick(4)
  Tab.liveFrame._scripts.OnUpdate(Tab.liveFrame, 0.5)
  assert(tipHas("Ticks you got  ||  4 of"), "tooltip redrawn with the new tick")
  for _, l in ipairs(tlines) do print("   live tt:", l) end
  tipOwner = CreateFrame("Frame")   -- something else took the tooltip
  Tab.liveFrame._scripts.OnUpdate(Tab.liveFrame, 0.5)
  assert(not Tab.liveFrame._scripts.OnUpdate, "live redraw stops by itself")
  Tab.ShowLiveTooltip(owner, "Water"); Tab.HideLiveTooltip()
  assert(not Tab.liveFrame._scripts.OnUpdate, "stops on mouse leave")
  SlashCmdList.THEEARTHENSHRINK("tm")
  GetManaRegen = oldRegen
  TT.Clear()
  -- v0.27.0: Forever hides mana (secret), ticks come from the Mana Spring buff
  C_UnitAuras = C_UnitAuras or {}
  local oldUP, oldAura = UnitPower, C_UnitAuras.GetAuraDataBySpellName
  local SECRET = {}
  issecretvalue = function(v) return v == SECRET end
  UnitPower = function() return SECRET end
  local inRange = true
  C_UnitAuras.GetAuraDataBySpellName = function(u, name) if inRange and name == "Mana Spring" then return { name = name } end end
  drop(3, 5675, "Mana Spring Totem")
  local r3 = TT.Active("Water")
  step(10.05)
  assert(r3.ticks == 5 and r3.gained == 20, "5 ticks in 10 sec from the buff, got " .. r3.ticks)
  inRange = false; step(4); inRange = true; step(4)
  assert(r3.ticks == 7, "out of range for 2 ticks, got " .. r3.ticks)
  fire("UNIT_POWER_FREQUENT", "player", "MANA")
  assert(r3.ticks == 7, "secret mana adds nothing")
  UnitPower, C_UnitAuras.GetAuraDataBySpellName, issecretvalue = oldUP, oldAura, nil
  -- v0.28.0: buff time for every buff totem, and Totemic Recall log
  do
    local oldName, oldAura2 = C_Spell.GetSpellName, C_UnitAuras.GetAuraDataBySpellName
    C_Spell.GetSpellName = function(id) return ({ [5675] = "Mana Spring Totem", [8512] = "Windfury Totem", [8075] = "Strength of Earth Totem", [8071] = "Stoneskin Totem", [36936] = "Totemic Recall" })[id] end
    local buffs = {}
    C_UnitAuras.GetAuraDataBySpellName = function(u, name) if buffs[name] then return { name = name } end end
    local list = {}
    C_UnitAuras.GetAuraDataByIndex = function(u, i) local n = list[i]; if n then return { name = n } end end
    TOTEMS = {}
    drop(4, 8512, "Windfury Totem")
    drop(2, 8075, "Strength of Earth Totem")
    buffs["Windfury Totem"] = true; buffs["Strength of Earth"] = true
    step(10)
    buffs["Windfury Totem"] = nil; buffs["Strength of Earth"] = nil
    step(10)
    local wf, soe = TT.Active("Air"), TT.Active("Earth")
    assert(math.abs(wf.auraSec - 10) < 0.3 and math.abs(soe.auraSec - 10) < 0.3, "half the time with the buff")
    assert(ns.db().totemBuffName.SOE == "Strength of Earth", "buff name without Totem learned")
    local info = ns.Tabs.totems.LiveInfo("Air")
    assert(info.tickText == "50%", "row shows buff % " .. tostring(info.tickText))
    -- a buff with another name, found by looking through all buffs
    TOTEMS[2] = nil; fire("PLAYER_TOTEM_UPDATE", 2)
    drop(2, 8071, "Stoneskin Totem")
    list = { "Power Word: Fortitude", "Stoneskin Effect" }
    step(2.2)
    assert(ns.db().totemBuffName.SKT == "Stoneskin Effect" and TT.Active("Earth").auraSec > 0, "found by scanning buffs")
    -- Totemic Recall: logged with the totems and about 25% mana back
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "c", 36936)
    local rl = ns.db().recallLog
    assert(#rl == 1 and #rl[1].totems >= 2 and rl[1].refund > 0, "recall logged")
    assert(not TT.Active("Air"), "recall ends the totems")
    local sum = TT.TooltipLines("WFT")
    local txt = {}
    for _, l in ipairs(sum) do txt[#txt + 1] = type(l) == "table" and (l[1] .. " = " .. l[2]) or l end
    print("   WFT log:", table.concat(txt, " / "))
    assert(table.concat(txt, " / "):find("You had its buff = 45%% of the time"), "log shows buff %")
    for _, l in ipairs(TT.RecallLines()) do print("   recall:", type(l) == "table" and (l[1] .. " = " .. l[2]) or l) end
    C_Spell.GetSpellName, C_UnitAuras.GetAuraDataBySpellName, C_UnitAuras.GetAuraDataByIndex = oldName, oldAura2, nil
    TOTEMS = {}
  end
  print("mana tick + live tooltip tests passed")
end

-- Totem mode (the small totem box) --------------------------------------------
do
  function GetRealmName() return "Forever" end
  local TM = ns.TotemMode
  local st = TM.Settings()
  assert(st.on == false and st.scale == 1, "off by default")
  assert(ns.db().totemMode["Stormy-Forever"] == st, "saved per character")
  -- The button next to the X: big window closes, small box opens.
  SlashCmdList.THEEARTHENSHRINK("totems")
  TheEarthenShrinkFrame.totemMode._scripts.OnClick()
  assert(st.on and not TheEarthenShrinkFrame:IsShown(), "minimize closes the big window")
  local box = TheEarthenShrinkTotemFrame
  assert(box:IsShown(), "small box shows")
  -- Drop a Mana Spring: the Water row shows it with ticks and time.
  drop(3, 5675, "Mana Spring Totem")
  step(2); tick(); step(0.1)
  print("totem mode water row:", TM._rows[2].name._text, TM._rows[2].right._text)
  assert(TM._rows[2].name._text == "Mana Spring" and TM._rows[2].right._text:find("1/10"), "water row")
  assert(TM._rows[1].name._text:find("Fire"), "empty fire row")
  -- Tooltip on hover shows ticks and if it paid off.
  tlines = {}
  TM._rows[2]._scripts.OnEnter(TM._rows[2])
  local all = table.concat(tlines, " / ")
  assert(all:find("Ticks you got") and all:find("Not paid off yet: 9 more"), all)
  -- Options: hide when no totem is down.
  SlashCmdList.THEEARTHENSHRINK("tm options")
  -- Size slider: dragging only moves the number; the box resizes on release.
  local size = TM._options.scale
  size.slider._scripts.OnMouseDown(size.slider)
  size.slider._scripts.OnValueChanged(size.slider, 150)
  size.slider._scripts.OnValueChanged(size.slider, 160)
  assert(st.scale == 1, "no resize while dragging")
  size.slider._scripts.OnMouseUp(size.slider)
  assert(math.abs(st.scale - 1.6) < 1e-9, "resize on release: " .. st.scale)
  size.slider._scripts.OnHide(size.slider)
  assert(math.abs(st.scale - 1.6) < 1e-9, "hide after release changes nothing")
  -- Mouse wheel / + and - still apply at once (no drag going on).
  size.slider._scripts.OnValueChanged(size.slider, 100)
  assert(st.scale == 1, "click change applies at once")
  -- Dragging, then the panel closes before release: the last value is kept.
  size.slider._scripts.OnMouseDown(size.slider)
  size.slider._scripts.OnValueChanged(size.slider, 120)
  size.slider._scripts.OnHide(size.slider)
  assert(math.abs(st.scale - 1.2) < 1e-9, "hidden mid-drag keeps last value")
  st.scale = 1; TM.Refresh()
  TM.ToggleOptions(false)
  st.hideEmpty = true; TM.Refresh()
  assert(box:IsShown(), "a totem is down")
  TOTEMS[3] = nil; fire("PLAYER_TOTEM_UPDATE", 3)
  TOTEMS[2] = nil; fire("PLAYER_TOTEM_UPDATE", 2)   -- the Stoneskin from the test above
  assert(not box:IsShown(), "hidden with no totems")
  st.hideEmpty = false
  -- Only in combat.
  st.combatOnly = true; TM.Refresh()
  assert(not box:IsShown(), "out of combat: hidden")
  fire("PLAYER_REGEN_DISABLED")
  assert(box:IsShown(), "in combat: shown")
  fire("PLAYER_REGEN_ENABLED")
  st.combatOnly = false
  -- Slash: size, background, lock, off.
  SlashCmdList.THEEARTHENSHRINK("tm size 80")
  SlashCmdList.THEEARTHENSHRINK("tm bg 30")
  SlashCmdList.THEEARTHENSHRINK("tm lock")
  assert(st.scale == 0.8 and st.alpha == 0.3 and st.locked)
  SlashCmdList.THEEARTHENSHRINK("tm unlock")
  SlashCmdList.THEEARTHENSHRINK("tm reset")
  assert(st.scale == 1 and st.alpha == 0.6 and not st.point)
  SlashCmdList.THEEARTHENSHRINK("tm")
  assert(not st.on and not box:IsShown(), "/es tm turns it off")
  SlashCmdList.THEEARTHENSHRINK("tm help")
  -- The Totems tab still has its bars.
  assert(TheEarthenShrinkFrame.pages.totems.mini, "Totem mode button on the Totems tab")
  print("totem mode tests passed")
end

-- Shaman patch (2026-11-13) ------------------------------------------------------
-- Windfury Totem tooltip: "an extra attack" / no number at all -> 1 for the totem
local SD = ns.SpellData
assert(SD.ParseImbue("WFT", "Party members' melee attacks have a 20% chance of granting an extra attack with 122 extra attack power.").attacks == 1)
assert(SD.ParseImbue("WFT", "Each hit has a 20% chance of an additional attack with 122 attack power.").attacks == 1)
assert(SD.ParseImbue("WFT", "Each hit has a 20% chance of more attacks with 122 attack power.").attacks == 1, "totem default = 1")
assert(SD.ParseImbue("WF", "Each hit has a 20% chance of more attacks with 122 attack power.").attacks == 2, "weapon default = 2")

-- Only one of Windfury / Flametongue Totem counts
local function dpsBy()
  local out = {}
  for _, e in ipairs(ns.ImbueMath.Compare(ns.Profile.Player())) do out[e.key] = e.calc end
  return out, ns.ImbueMath.lastCtx
end
ns.ImbueMath.override = { wfTotem = true }
local onlyWF, cW = dpsBy()
ns.ImbueMath.override = { ftTotem = true }
local onlyFT, cF = dpsBy()
ns.ImbueMath.override = { wfTotem = true, ftTotem = true }
local both, cB = dpsBy()
assert(cB.bothTotems)
for _, k in ipairs({ "RB", "FT", "FB", "WF" }) do
  local wfTot = cW.base + onlyWF[k].perSwing
  local ftTot = cF.base + onlyFT[k].perSwing
  local bTot = cB.base + both[k].perSwing
  print(("both totems on, %s: per swing WFT %.2f, FTT %.2f, counted %.2f"):format(k, wfTot, ftTot, bTot))
  assert(math.abs(bTot - math.max(wfTot, ftTot)) < 1e-6, "both on = only the better one counts")
end
local warned = false
for _, l in ipairs(both.WF.lines) do if type(l) == "string" and l:find("you only get one") then warned = true end end
assert(warned, "the math says only one counts")
ns.ImbueMath.override = nil

-- Stormstrike fallback is the patch value now
assert(ns.SpellMath.RULES.strikePct == 1.0 and ns.Rotation.RULES.strikeCooldown == 8)

-- Best setup
C_Spell.GetSpellName = function(id) return ({ [8512] = "Windfury Totem", [8227] = "Flametongue Totem", [3599] = "Searing Totem", [8190] = "Magma Totem" })[id] end
local SU = ns.Setup
-- Scoped to the weapon buff + totem: no shocks, shield or bolts.
local rowsS, bestS, whyS, infoS = SU.Compare(ns.Profile.Player())
assert(#rowsS == 5 and rowsS[1].buff == "none" and bestS, "setup has a best")
assert(infoS.strike and not infoS.searing, "defaults: Stormstrike on, Searing off")
for _, row in ipairs(rowsS) do
  for _, ch in ipairs(SU.CHOICES) do
    local cell = row.cells[ch.key]
    if cell then
      assert(cell.searing == 0, "Searing off by default")
      assert(math.abs(cell.dps - cell.swing - cell.strike - cell.maelstrom) < 1e-9)
      assert(cell.burst and cell.burst.best >= cell.burst.good and cell.burst.good > 0, "burst numbers")
      print(("  setup: %-50s +%.2f DPS  burst good %.0f (1 in %.0f) best %.0f (1 in %.0f)"):format(SU.Label(row, ch, cell), cell.dps,
        cell.burst.good, 1 / cell.burst.goodChance, cell.burst.best, 1 / cell.burst.bestChance))
    end
  end
end
-- Burst: Windfury Weapon + Windfury Totem is the biggest best swing.
local wfRow
for _, row in ipairs(rowsS) do if row.buff == "WF" then wfRow = row end end
for _, row in ipairs(rowsS) do
  for _, cell in pairs(row.cells) do assert(cell.burst.best <= wfRow.cells.WFT.burst.best + 1e-9, "WF + WF Totem has the max burst") end
end
assert(wfRow.cells.WFT.burst.procs == 3, "2 weapon + 1 totem extra attacks")
print("  best:", SU.Short(bestS))
-- v0.37.0: the switches are gone. Old slash commands just say so.
assert(SU.CountStrike() and not SU.CountSearing() and SU.CountMaelstrom(), "fixed: Stormstrike + Maelstrom on, Searing off")
local rowsT, _, _, infoT = SU.Compare(ns.Profile.Player())
assert(infoT.strike and not infoT.searing, "Searing never counted")
assert(math.abs(rowsT[2].cells.none.dps - rowsS[2].cells.none.dps) < 1e-9, "same numbers as before the slash commands")
-- v0.37.0: how much attack power / spell power changes the best buff.
do
  local q = ns.Profile.Player()
  local t0 = os.clock()
  local tip = SU.Tipping(q)
  print(("  tipping: %.3f sec"):format(os.clock() - t0))
  assert(tip and tip.best, "tipping works")
  local buff = tip.best.row.buff
  for _, stat in ipairs({ "ap", "sp" }) do
    for _, dir in ipairs({ "up", "down" }) do
      local x = tip[stat][dir]
      if x then
        print(("  tipping %s %s: %+d -> %s"):format(stat, dir, x.delta, SU.Short(x.best)))
        assert(x.best.row.buff ~= buff, "a different buff wins")
        local _, bAt = SU.Compare(SU.Shifted(q, stat, x.delta))
        assert(bAt.row.buff ~= buff, "at the amount it has changed")
        local back = x.delta > 0 and x.delta - 2 or x.delta + 2
        local _, bBefore = SU.Compare(SU.Shifted(q, stat, back))
        assert(bBefore.row.buff == buff, "2 less than the amount it hasn't changed yet")
      end
    end
  end
  assert(SU.Tipping(q) == tip, "same stats: remembered")
  assert(SU.Shifted(q, "sp", -100000).sp.Fire == 0, "never below 0")
  assert(not ns.ImbueMath.override, "override cleared after Tipping")
  -- The earth slot row when a free earth slot DOES change the best (orange).
  local realCE = SU.CompareEarth
  SU.CompareEarth = function(qq)
    local b = realCE(qq)
    if b.with and b.without then
      for i = 2, #b.without.rows do
        local row = b.without.rows[i]
        if row.buff ~= b.with.best.row.buff and row.cells.none then
          b.without.best = { row = row, choice = SU.CHOICES[1], cell = row.cells.none }
          break
        end
      end
    end
    return b
  end
  local flipRows = ns.SetupRows(q)
  SU.CompareEarth = realCE
  local sawFlip = false
  local fakeTT2 = { AddLine = function() end, AddDoubleLine = function() end }
  for _, r in ipairs(flipRows) do
    if r.name and r.name:find("Earth Totem buff adjusts best weapon buff") then sawFlip = true end
    if r.tooltip then r.tooltip(fakeTT2) end
  end
  assert(sawFlip, "orange earth row when the best changes")
end
SlashCmdList.THEEARTHENSHRINK("aoe 1")
assert(not ns.ImbueMath.override, "override cleared")
-- Weapon buff + one totem table
local pl, pwhy, pnone = ns.ImbueMath.Pairings(ns.Profile.Player())
for _, e in ipairs(pl) do
  if e.alone then
    print(("  %s: alone %.2f  +WFT %s  +FTT %s"):format(e.key, e.alone.dps, e.wft and ("%.2f"):format(e.wft.dps) or "-", e.ftt and ("%.2f"):format(e.ftt.dps) or "-"))
    if e.wft then assert(e.wft.dps > e.alone.dps, "Windfury Totem adds on top") end
    if e.ftt then assert(e.ftt.dps > e.alone.dps, "Flametongue Totem adds on top") end
  end
end
assert(pnone and pnone.wft and pnone.ftt, "totems alone")
assert(not ns.ImbueMath.override, "override cleared after Pairings")
SlashCmdList.THEEARTHENSHRINK("weapon")
ns.UI.Update()

-- Wasted totem warning
TOTEMS = {}
drop(4, 8512, "Windfury Totem")
assert(not TT.wastedNow)
step(1)
drop(1, 8227, "Flametongue Totem")
-- Flametongue dropped last: its buff overwrote Windfury's 
assert(TT.wastedNow and TT.wastedNow.active == "Flametongue Totem" and TT.wastedNow.drop == "Windfury Totem", "last dropped wins")
assert(not TT.wastedNow.bestIsActive, "no weapon buff on: Windfury Totem is the better keep")
SlashCmdList.THEEARTHENSHRINK("totems")
ns.UI.Update()
print("totems tab:", tp.logLine._text)
assert(tp.logLine._text:find("Active: Flametongue Totem"))
-- The math counts only the active one when both settings are on
ns.ImbueMath.override = { wfTotem = true, ftTotem = true }
local liveFT = dpsBy()
assert(math.abs(liveFT.RB.perSwing - onlyFT.RB.perSwing) < 1e-6, "both down, FT last: counts Flametongue Totem")
-- Re-drop Windfury Totem: now it is active and Flametongue is wasted
step(1)
drop(4, 8512, "Windfury Totem")
assert(TT.wastedNow.active == "Windfury Totem" and TT.wastedNow.drop == "Flametongue Totem" and TT.wastedNow.bestIsActive)
local liveWF = dpsBy()
assert(math.abs(liveWF.RB.perSwing - onlyWF.RB.perSwing) < 1e-6, "WF dropped last: counts Windfury Totem")
ns.ImbueMath.override = nil
ns.UI.Update()
print("totems tab:", tp.logLine._text)
drop(1, 3599, "Searing Totem")
assert(not TT.wastedNow, "Searing replaced Flametongue: fine again")
print("shaman patch tests passed")

-- Sim Lab: "Now" vs "Try" with no changes must match (Angel, 2026-11-29:
-- every spell showed -10.1% right after pressing Real).
do
  SlashCmdList.THEEARTHENSHRINK("sim")
  local SL = ns.Tabs.simlab
  ns.SimMath.ResetTalents()
  sim.clear._scripts.OnClick()
  SL.SetView("spells")
  T_METRIC = SL.metric; SL.metric = 1
  local function allSame(title)
    SL.Update(sim)
    dumpSim(title)
    for _, r in ipairs(sim.list.rows) do
      if r._shown and not r.data.header and r.cols[3]._text ~= "-" and r.cols[3]._text ~= "" then
        error(title .. ": " .. r.data.name .. " changed by " .. r.cols[3]._text .. " with nothing changed")
      end
    end
  end
  -- The bug: target = boss made Try miss more than Now.
  ns.db().simTarget = "boss"
  allSame("boss target, nothing changed")
  -- v0.38: the line under the list says what Now means (no rows on top).
  assert(sim.note._text:find("vs raid boss"), "note says the enemy is a raid boss: " .. sim.note._text)
  sim.enemyButtons.same._scripts.OnClick()
  assert(ns.db().simTarget == "same" and sim.note._text:find("vs same level"), "enemy switch works")
  sim.enemyButtons.boss._scripts.OnClick()
  assert(ns.db().simTarget == "boss", "raid boss button")
  SL.SetView("total")
  allSame("total view, boss, nothing changed")
  ns.db().simTarget = "same"

  -- Buffs: Arcane Intellect (+31 Int), food (spell power), Kings-style 10%.
  local AURAS = {
    { name = "Arcane Intellect", text = "Increases Intellect by 31." },
    { name = "Campfire", text = "Increases spell damage by up to 20 and Strength by 8." },
    { name = "Blessing of Kings", text = "Increases stats by 10%." },
    { name = "Lightning Shield", text = "Causes 67 Nature damage to attacker on hit. 3 charges." },
    { name = "Mental Quickness", text = "Increases your spell damage and healing by 30% of your Intellect." },
  }
  C_UnitAuras = C_UnitAuras or {}
  C_UnitAuras.GetAuraDataByIndex = function(u, i) local a = AURAS[i]; if a then return { name = a.name, icon = 1, auraInstanceID = i } end end
  C_TooltipInfo.GetUnitAura = function(u, i) local a = AURAS[i]; if a then return { lines = { { leftText = a.name }, { leftText = a.text } } } end end
  function UnitStat(u, i) local v = ({ 120, 50, 0, 110 })[i] or 40; return v, v end

  local flat, pct = ns.BuffMath.ParseText("Increases armor by 285, all attributes by 12 and all resistances by 20.")
  assert(flat.str == 12 and flat.agi == 12 and flat.int == 12 and not flat.ap, "Mark of the Wild style")
  flat = ns.BuffMath.ParseText("Increases your attack power by 100% of your Intellect.")
  assert(not flat.ap, "talent text is not a buff")
  flat = ns.BuffMath.ParseText("Gives a 20% chance to grant an extra attack with 104 extra attack power.")
  assert(not flat.ap, "Windfury proc is not a buff")
  flat = ns.BuffMath.ParseText("Increases damage and healing done by magical spells and effects by up to 23.")
  assert(flat.sp == 23 and flat.heal == 23)

  SL.SetView("stats")
  ns.db().simBuffs = "with"
  allSame("stats, with buffs")
  local rowsWith = {}
  for _, r in ipairs(sim.list.rows) do if r._shown and r.data.name then rowsWith[r.data.name] = r.cols[1]._text end end
  assert(sim.note._text:find("with your buffs"), sim.note._text)
  sim.buffButtons.gear._scripts.OnClick()
  allSame("stats, gear only")
  assert(ns.db().simBuffs == "gear" and sim.note._text:find("gear only"), sim.note._text)
  local rowsGear = {}
  for _, r in ipairs(sim.list.rows) do if r._shown and r.data.name then rowsGear[r.data.name] = r.cols[1]._text end end
  print("Int with buffs:", rowsWith.Intellect, " gear only:", rowsGear.Intellect)
  -- 110 Int now: 10% part = 10, flat 31 -> 69 left
  assert(rowsGear.Intellect == "69", "Int without buffs")
  local function num(s) return tonumber((s:gsub(",", ""))) end
  assert(num(rowsGear["Max mana"]) < num(rowsWith["Max mana"]), "less Int = less mana")
  assert(num(rowsGear["Attack Power"]) < num(rowsWith["Attack Power"]), "Strength buffs taken out")
  assert(sim.note._text:find("3 buffs taken out"), "says how many buffs came out: " .. sim.note._text)
  tlines = {}; sim.noteHot._scripts.OnEnter(sim.noteHot); for _, l in ipairs(tlines) do print("     tt: " .. l) end
  -- v0.38: every stat row's tooltip says where the stat comes from.
  for _, r in ipairs(sim.list.rows) do
    if r._shown and r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end
  end
  SL.SetView("spells")
  allSame("spells, gear only")
  -- Talent points changed in the Sim Lab change the Intellect you already have.
  ns.db().simBuffs = "with"
  local mq = ns.SimMath.Talent("MQ")
  print("MQ real", mq.real, "max", mq.max)
  ns.SimMath.SetTalentPoints("MQ", (mq.real or 0) + 1)
  SL.Update(sim)
  dumpSim("spells, Mental Quickness +1 point")
  local lb
  for _, r in ipairs(sim.list.rows) do if r._shown and r.data.name == "Lightning Bolt" then lb = r end end
  assert(lb.cols[3]._text:find("^%+"), "more Mental Quickness = more Lightning Bolt damage")
  ns.SimMath.ResetTalents()
  ns.db().simBuffs = "with"
  SL.metric = T_METRIC
  print("sim lab baseline tests passed")
end

-- Lightning Shield: one cast = 3 balls at most, DPS from the mob's swing speed
do
  local p = ns.Profile.Player()
  local ls = ns.SpellData.Best("LS", p.level)
  local c = ns.SpellMath.CalcShield(ns.RANKS_BY_KEY.LS, ls, p)
  assert(c.charges == 3 and math.abs(c.expected - c.perCharge * 3) < 1e-9, "max per cast = 3 balls")
  assert(math.abs(c.dps - c.perCharge / 2.0) < 1e-9 and c.every == 2.0, "default: mob hits every 2 sec")
  SlashCmdList.THEEARTHENSHRINK("swing 1.7")
  local c2 = ns.SpellMath.CalcShield(ns.RANKS_BY_KEY.LS, ls, p)
  assert(math.abs(c2.dps - c2.perCharge / 1.7) < 1e-9, "/es swing changes shield DPS")
  assert(math.abs(c2.dpm - c.dpm) < 1e-9, "damage per mana doesn't depend on swing speed")
  SlashCmdList.THEEARTHENSHRINK("swing 99")   -- out of range: ignored
  assert(ns.SpellMath.EnemySwing() == 1.7)
  -- v0.38 Stat Lab mix: balls = hits on you (the slider, starting at the
  -- mob's swing speed); every 3 balls cost one cast .
  SlashCmdList.THEEARTHENSHRINK("swing 4")
  local function lsPart(fight, q)
    for _, part in ipairs(ns.Rotation.Total(q or p, { fight = fight }).parts) do if part.key == "LS" then return part end end
  end
  ns.db().simHits, ns.db().simHitsBoss = nil, nil
  assert(math.abs(ns.Rotation.HitsPerMin(p) - 15) < 1e-9, "starts at the mob's swing speed: 60 / 4 = 15")
  local short, long = lsPart(10), lsPart(30)
  assert(math.abs(short.dps - long.dps) < 1e-9, "same DPS for any fight length (an average)")
  assert(math.abs(long.mana * 30 - ls.mana * (15 * 30 / 60) / 3) < 1e-6, "mana: one cast per 3 balls")
  ns.Rotation.SetHitsPerMin(0, "same")
  assert(lsPart(30).dps == 0 and lsPart(30).sub:find("nothing hits you"), "no hits, no damage")
  ns.Rotation.SetHitsPerMin(30, "same")
  assert(math.abs(lsPart(30).dps - 2 * long.dps) < 1e-6, "twice the hits, twice the damage")
  local boss = {}; for k, v in pairs(p) do boss[k] = v end; boss.target = "boss"
  assert(ns.Rotation.HitsPerMin(boss) == 0 and lsPart(60, boss).dps == 0, "raid boss: 0 hits to start")
  ns.db().simShield = "off"
  assert(not lsPart(30), "shield off: no Lightning Shield in the mix")
  ns.db().simShield, ns.db().simHits = nil, nil
  SlashCmdList.THEEARTHENSHRINK("swing 2")
  -- No "needs N to pay off" text anywhere
  SlashCmdList.THEEARTHENSHRINK("spells"); ns.UI.Update()
  SlashCmdList.THEEARTHENSHRINK("totems"); ns.UI.Update()
  for _, id in ipairs({ "spells", "totems" }) do
    for _, r in ipairs(TheEarthenShrinkFrame.pages[id].list.rows) do
      if r._shown and not r.data.header then
        assert(not r.sub._text:find("pay off"), r.sub._text)
        if r.name._text == "Lightning Shield" then
          local cols = {}
          for _, t in ipairs(r.cols) do cols[#cols+1] = tostring(t._text) end
          print(id .. ": " .. r.sub._text .. " | " .. table.concat(cols, " / "))
          tlines = {}; r.data.tooltip(GameTooltip); for _, l in ipairs(tlines) do print("     tt: " .. l) end
        end
      end
    end
  end
end
print("lightning shield tests passed")
-- DPS column: cooldowns and damage over time count (not just the 1.5 sec GCD)
do
  local SM, p = ns.SpellMath, ns.Profile.Player()
  local function first(key) return ns.SpellData.Ranks(key)[1] end
  local fs = SM.Calc(ns.RANKS_BY_KEY.FlS, first("FlS"), p)
  assert(fs.every == 12 and fs.everyWhy == "dot" and math.abs(fs.dps - fs.expected / 12) < 1e-9, "Flame Shock: once per 12 sec burn")
  assert(math.abs(fs.instant + fs.overTime - fs.expected) < 1e-9, "Flame Shock: right away + over time = per cast")
  local es = SM.Calc(ns.RANKS_BY_KEY.ES, first("ES"), p)
  assert(es.every == 6 and es.everyWhy == "cooldown", "Earth Shock: shared 6 sec shock cooldown")
  local lb = SM.Calc(ns.RANKS_BY_KEY.LB, first("LB"), p)
  assert(lb.everyWhy == "cast" and lb.every == lb.time, "Lightning Bolt: no cooldown")
  local ss = SM.CalcStrike(ns.RANKS_BY_KEY.SS, first("SS"), p)
  -- (the fake tooltip says its own cooldown by now; the tooltip wins over the 8 sec fallback)
  assert(ss.everyWhy == "cooldown" and ss.every == ss.cooldown and math.abs(ss.dps - ss.expected / ss.every) < 1e-9, "Stormstrike: per cooldown")
  assert(math.abs(ss.normal * ss.critMult - ss.expected) < 1e-9 and ss.crit > ss.normal, "Stormstrike: average of normal and crit")
  print("dps column tests passed")
end

-- v0.16: talents in the spell and stat math  --------------------
-- Improved Lightning Shield, Mindfulness + Improved Stormstrike (mana regen
-- while fighting, so Spirit counts), Tidal Mastery, Purification, cast time
-- and cost talents, Mana Spring talents and Mana Tide Totem.
-- All texts and numbers are MADE UP test values, not Forever data.
do
  local TM, SM, SimM, Ro = ns.TalentMods, ns.SpellMath, ns.SimMath, ns.Rotation
  local TEXTS = {
    { "Improved Lightning Shield", 2, 3, "Increases the damage done by your Lightning Shield orbs by 10%." },
    -- Points as in Forever (/es export): Mindfulness 3/3 = 50%, Improved
    -- Stormstrike 2/2 = 100% chance of 50%. The numbers come from
    -- Data/TalentData.lua, not these made-up texts.
    { "Mindfulness", 3, 3, "Allows 50% of your Mana regeneration to continue while casting." },
    { "Improved Stormstrike", 2, 2, "Allows 50% of your Mana regeneration to continue while casting." },
    { "Tidal Mastery", 0, 5, "Increases the critical effect chance of your healing spells by 1%." },
    { "Purification", 0, 5, "Increases the effectiveness of your healing spells by 2%." },
    { "Improved Healing Wave", 0, 5, "Reduces the casting time of your Healing Wave spell by 0.1 sec." },
    { "Restorative Totems", 0, 5, "Increases the effect of your Mana Spring and Healing Stream Totems by 5%." },
    { "Mana Tide Totem", 0, 1, "Summons a Mana Tide Totem." },
  }
  local IDS = {}
  for i, t in ipairs(TEXTS) do
    SPELLS[91000 + i] = { name = t[1], rank = 1, mana = 0, cast = 0, lvl = 1, desc = t[4] }
    IDS[t[1]] = 91000 + i
  end
  C_Spell.GetSpellIDForSpellIdentifier = function(name) return IDS[name] end
  local THEM = {}
  GetNumTalentTabs = function() return 1 end
  GetNumTalents = function() return #TEXTS end
  GetTalentInfo = function(tab, i, inspect)
    local t = TEXTS[i]
    return t[1], 0, 1, i, inspect and (THEM[t[1]] or 0) or t[2], t[3]
  end
  -- Regen as the game says it: 2 a sec normally, 2 a sec while casting
  -- (Mindfulness + Improved Stormstrike = 100%).
  local REGEN = { 2, 2 }
  GetManaRegen = function() return REGEN[1], REGEN[2] end
  TM.Reset(); ns.SpellData.Rebuild()
  local me = ns.Profile.Player()
  assert(me.regenBase == 2 and me.regenCasting == 2 and me.spi == 40)

  -- Improved Lightning Shield: your tooltip has it; someone without it gets less.
  local lsMe = ns.SpellData.Best("LS", me.level, me)
  THEM = { ["Mindfulness"] = 1 }
  local them = ns.Profile.FromGear("target", { name = "Kaz", level = me.level, classFile = "SHAMAN" })
  local lsThem = ns.SpellData.Best("LS", me.level, them)
  print("Lightning Shield ball: you", lsMe.shield.dmg, "Kaz", lsThem.shield.dmg)
  assert(math.abs(lsThem.shield.dmg - lsMe.shield.dmg / 1.10) < 1e-9, "Improved Lightning Shield 2 points taken out")
  local cMe, cThem = SM.CalcShield(ns.RANKS_BY_KEY.LS, ns.SpellData.Best("LS", me.level), me), SM.CalcShield(ns.RANKS_BY_KEY.LS, ns.SpellData.Best("LS", me.level), them)
  assert(cMe.perCharge > cThem.perCharge, "shield math uses it")

  -- A healer: Tidal Mastery 5 (+5% crit), Purification 5 (+10%), Improved
  -- Healing Wave 5 (0.5 sec faster cast).
  THEM = { ["Tidal Mastery"] = 5, ["Purification"] = 5, ["Improved Healing Wave"] = 5 }
  local healer = ns.Profile.FromGear("target", { name = "Mira", level = me.level, classFile = "SHAMAN" })
  local hwRank = ns.SpellData.Best("HW", me.level)
  local hMe, hThem = SM.CalcHeal(ns.RANKS_BY_KEY.HW, hwRank, me), SM.CalcHeal(ns.RANKS_BY_KEY.HW, hwRank, healer)
  print("Healing Wave cast: you", hMe.time, "Mira", hThem.time, " crit from talents", hThem.critFromTalents)
  assert(math.abs(hThem.time - (hwRank.cast - 0.5)) < 1e-9, "Improved Healing Wave: 0.5 sec faster")
  assert(hThem.critFromTalents == 5, "Tidal Mastery: +5% heal crit")
  assert(math.abs(hThem.rankUsed and 0 or 0) == 0)
  local adj = ns.SpellData.Best("HW", me.level, healer)
  assert(math.abs(adj.heal.max - hwRank.heal.max * 1.10) < 1e-9, "Purification: +10% healing")
  local lb = SM.Calc(ns.RANKS_BY_KEY.LB, ns.SpellData.Best("LB", me.level), healer)
  assert(lb.critMult == 1 + (healer.spellCrit or 0) / 100 * SM.RULES.spellCritBonus, "Tidal Mastery doesn't touch Lightning Bolt")

  -- Mana regen while fighting: the game's own number for you.
  local r = SimM.CombatRegen(me)
  assert(r.how == "game" and r.perSec == 2 and r.share == 1, "Mindfulness + Improved Stormstrike = 100%")
  -- The Sim Lab with Mindfulness taken away: half of your regen is lost.
  local pts = {}
  for k, v in pairs(TM.RealPoints()) do pts[k] = v end
  pts["Mindfulness"] = 0
  local q = SimM.Apply(me, SimM.Empty(), { talentPoints = pts })
  local r2 = SimM.CombatRegen(q)
  assert(math.abs(r2.perSec - 1) < 1e-9 and r2.share == 0.5, "no Mindfulness: 50% of regen")
  -- +20 Spirit: 0.1 a sec each (old rule, nothing measured yet)
  local add = SimM.Empty(); add.spi = 20
  local q3 = SimM.Apply(me, add, {})
  assert(math.abs(SimM.CombatRegen(q3).perSec - 4) < 1e-9, "+20 Spirit = +2 mana a sec at 100%")
  local q4 = SimM.Apply(me, add, { talentPoints = pts })
  assert(math.abs(SimM.CombatRegen(q4).perSec - 2) < 1e-9, "+20 Spirit at 50% = +1 mana a sec")
  -- The addon learns what 1 Spirit really gives when your Spirit changes.
  local oldStat = UnitStat
  UnitStat = function(u, i) if i == 5 then return 60, 60 end return oldStat(u, i) end
  REGEN = { 5, 5 }
  ns.Profile.Player()
  local per, src = SimM.RegenPerSpirit(me.level, me.int)
  print("1 Spirit =", per, src)
  assert(src == "measured" and math.abs(per - 0.15) < 1e-9, "(5-2)/(60-40) = 0.15")
  UnitStat = oldStat; REGEN = { 2, 2 }

  -- Fight total: regen adds mana, and "how long until you run out".
  local t = Ro.Total(me, { fight = 30 })
  assert(math.abs(t.manaHave - (me.mana + 60)) < 1e-9, "30 sec × 2 a sec = 60 mana back")
  print("mana: need", t.manaNeed, "have", t.manaHave, "oom after", t.oom)
  -- Spirit weight: worth something once mana is short.
  local oldMana = me.mana
  me.mana = 20
  local w = Ro.Weights(me, SimM.Empty(), SimM.TalentOpts())
  print("Spirit weight with a tiny mana bar:", w.rows.spi.weight, "regen per point", w.rows.spi.regenGain)
  assert(w.rows.spi.regenGain > 0, "Spirit adds regen")
  me.mana = oldMana

  -- Mana Tide Totem: only counted when you have it.
  assert(Ro.ManaTide(me) == nil, "no Mana Tide yet")
  SPELLS[16190] = { name = "Mana Tide Totem", rank = 1, mana = 20, cast = 0, lvl = 1,
    desc = "Summons a Mana Tide Totem with 5 health at the feet of the caster for 12 sec that restores 6% of total mana to group members within 20 yards every 3 seconds." }
  BOOK[#BOOK + 1] = 16190
  for i, tx in ipairs(TEXTS) do if tx[1] == "Mana Tide Totem" then tx[2] = 1 end end
  TM.Reset(); ns.SpellData.Rebuild()
  me = ns.Profile.Player()
  local tide = Ro.ManaTide(me)
  print("Mana Tide:", tide and tide.gain, tide and tide.ticks)
  assert(tide and tide.ticks == 4 and math.abs(tide.gain - me.mana * 0.06 * 4) < 1e-6, "Mana Tide: 6% × 4 ticks")
  THEM = {}
  local noTide = ns.Profile.FromGear("target", { name = "Kaz", level = me.level, classFile = "SHAMAN" })
  noTide.talentPoints = noTide.talentPoints or {}
  assert(Ro.ManaTide(noTide) == nil, "inspected without the talent: no Mana Tide")

  -- Screens draw without errors
  local SL = ns.Tabs.simlab
  SlashCmdList.THEEARTHENSHRINK("sim")
  for _, v in ipairs({ "total", "weights", "spells" }) do SL.SetView(v); ns.UI.Update() end
  for _, row in ipairs(TheEarthenShrinkFrame.pages.simlab.list.rows) do
    if row._shown and row.data.tooltip then row.data.tooltip(GameTooltip) end
  end
  for _, id in ipairs({ "healing", "spells", "totems" }) do
    SlashCmdList.THEEARTHENSHRINK(id); ns.UI.Update()
    for _, row in ipairs(TheEarthenShrinkFrame.pages[id].list.rows) do
      if row._shown and row.data.tooltip then row.data.tooltip(GameTooltip) end
    end
  end
  SL.SetView("total")
  print("talents in the math tests passed")
end

-- "Never worth casting" ranks (Math/RankCheck.lua)
do
  local RC = ns.RankCheck
  local function n(v, pm, t) return { value = v, perMana = pm, time = t } end
  -- More damage, same per mana, same time: beats it.
  assert(RC.Beats(n(190, 1.41, 2.5), n(150, 1.43, 2.5)), "within 3% per mana and more damage = beats")
  -- Much worse per mana: the old rank still has an upside.
  assert(not RC.Beats(n(190, 1.20, 2.5), n(150, 1.43, 2.5)), "worse per mana = doesn't beat")
  -- Old rank casts faster: it still has an upside.
  assert(not RC.Beats(n(190, 1.50, 3.0), n(150, 1.43, 2.0)), "slower cast = doesn't beat")
  -- Exactly the same: neither beats the other.
  assert(not RC.Beats(n(150, 1.43, 2.5), n(150, 1.43, 2.5)), "a tie isn't a win")

  local spell = { key = "X", kind = "spell" }
  local function e(r, mana, v, pm, t, locked) return { spell = spell, rank = { rank = r, mana = mana }, v = v, pm = pm, t = t, locked = locked } end
  local list = { e(1, 15, 20, 1.6, 1.5), e(4, 75, 150, 1.43, 2.5), e(5, 105, 190, 1.41, 2.5), e(6, 135, 260, 1.9, 2.5, true) }
  local get = function(x) return x.v, x.pm, x.t end
  RC.Mark(list, get)
  assert(not list[1].never, "rank 1 casts faster and is better per mana: keep")
  assert(list[2].never and list[2].never.by == list[3], "rank 4 is beaten by rank 5")
  assert(not list[3].never and not list[4].never, "top known rank and locked ranks are never flagged")
  -- Elemental Focus: a cheaper beaten rank becomes a Clearcasting fisher.
  RC.Mark(list, get, RC.SpellFisher({ talentPoints = { ["Elemental Focus"] = 1 } }))
  assert(list[2].never.fisher, "with Elemental Focus the cheaper rank is a fisher")
  assert(RC.Label(list[2]):find("Clearcasting"))
  RC.Mark(list, get, RC.SpellFisher({ talentPoints = {} }))
  assert(not list[2].never.fisher and RC.Label(list[2]):find("does as well"), "without the talent it says a higher rank does as well")
  -- No arrows or emoji in the in-game text (the font can't draw them).
  for _, l in ipairs(RC.Lines(list[2], {})) do
    local s = type(l) == "table" and (l[1] .. l[2]) or l
    assert(not s:find("\226\134") and not s:find("\240"), "no arrows/emoji: " .. s)
  end
  -- The tabs: Weapon Buffs and Totems list the beaten older ranks.
  local me = ns.Profile.Player()
  local function names(rows) local t = {} for _, r in ipairs(rows) do if r.name then t[r.name] = r end end return t end
  local wr = names(ns.ImbueRankRows(me))
  assert(wr["Rockbiter Weapon"] and wr["Frostbrand Weapon"], "older Rockbiter and Frostbrand ranks are flagged")
  local tr = names(ns.TotemRankRows(me))
  assert(tr["Searing Totem"], "older Searing Totem rank is flagged")
  for _, r in pairs(wr) do r.tooltip(GameTooltip) end
  for _, r in pairs(tr) do r.tooltip(GameTooltip) end
  print("never worth casting tests passed")
end


-- v0.21: Forever's talent text for every rank (Data/TalentData.lua, from
-- the /es export) and the Elemental talents in the math ---------------------
do
  local TM, TL, Ro, SimM = ns.TalentMods, ns.Talents, ns.Rotation, ns.SimMath
  -- The text for the points you have, not the game's rank 1 text.
  assert(TL.Description("Flurry", 5):find("30%%"), "Flurry 5/5 = 30%")
  assert(TL.Description("Flurry", 1):find("6%%"), "Flurry 1/5 = 6%")
  local function one(text, key, kind)
    for _, m in ipairs(TM.ParseText(text)) do if m.key == key and (not kind or m.kind == kind) then return m end end
  end
  local D = ns.TALENT_DATA_BY_NAME
  local top = function(n) return D[n].ranks[#D[n].ranks] end
  assert(one(top("Concussion"), "LB", "power").pct == 5 and one(top("Concussion"), "ES", "power"), "Concussion")
  assert(one(top("Convection"), "CL", "cost").pct == 10 and one(top("Convection"), "FrS", "cost"), "Convection")
  assert(one(top("Call of Thunder"), "LB", "crit").pct == 5, "Call of Thunder")
  assert(math.abs(one(top("Elemental Alacrity"), "CL", "time").sec + 0.5) < 1e-9, "Elemental Alacrity")
  assert(one(top("Elemental Fury"), "LB", "critdmg").pct == 100 and one(top("Elemental Fury"), "MT", "critdmg"), "Elemental Fury")
  assert(one(top("Lightning Overload"), "LB", "proc").pct == 15, "Lightning Overload: 30% x half")
  assert(one(top("Call of Flame"), "ST", "power").pct == 15 and one(top("Call of Flame"), "FlS", "power").pct == 15, "Call of Flame")
  assert(not one(top("Call of Flame"), "FlS", "cd"), "Flame Shock duration is not a cooldown")
  assert(one(top("Trial by Fire"), "FN", "power").pct == 20, "Trial by Fire")
  assert(one(top("Reverberation"), "ES", "cd").sec == -1, "Reverberation")
  local dev = one(top("Elemental Devastation"), "_devastation")
  assert(dev and dev.pct == 9 and dev.dur == 10, "Elemental Devastation")
  assert(one(top("Elemental Focus"), "_clearcast").pct == 10, "Elemental Focus")
  assert(one(top("Improved Stormstrike"), "_regen").pct == 50, "Improved Stormstrike 2/2 = 100% x 50%")
  assert(one(D["Improved Stormstrike"].ranks[1], "_regen").pct == 25, "Improved Stormstrike 1/2 = 50% x 50%")
  -- Talents you press are not "always on": Stormstrike's +20% isn't a mod.
  TM.Reset()
  for _, m in ipairs(TM.ModsFor("LB")) do assert(m.talent ~= "Stormstrike" and m.talent ~= "Lightning Mastery", m.talent) end
  -- Uneven steps come out exact: Mindfulness 17 / 33 / 50.
  local ml
  for _, m in ipairs(TM.ModsFor("_regen")) do if m.talent == "Mindfulness" then ml = m end end
  assert(TM.ModValue(ml, 1) == 17 and TM.ModValue(ml, 3) == 50, "per-rank numbers")

  -- Elemental Devastation: spell crit gives melee crit in the melee mix.
  ns.db().simStyle = "enh"
  local me = ns.Profile.Player()
  local function enhTotal(pts, add)
    local o = SimM.TalentOpts()
    for k, v in pairs(pts) do o.talentPoints[k] = v end
    local q = SimM.Apply(me, add or SimM.Empty(), o)
    return Ro.Total(q, { style = Ro.STYLE_BY_ID.enh }), q
  end
  local base = enhTotal({ ["Elemental Devastation"] = 0 })
  local withDev = enhTotal({ ["Elemental Devastation"] = 3 })
  print("Elemental Devastation:", base.total, "->", withDev.total, withDev.devastation and withDev.devastation.line)
  assert(withDev.devastation and withDev.devastation.extra > 0 and withDev.total > base.total, "Devastation adds melee damage")
  -- and spell crit is worth more with it
  local addC = SimM.Empty(); addC.scrit = 5
  local gainWith = enhTotal({ ["Elemental Devastation"] = 3 }, addC).total - withDev.total
  local gainWithout = enhTotal({ ["Elemental Devastation"] = 0 }, addC).total - base.total
  print("+5% spell crit:", gainWithout, "without,", gainWith, "with Devastation")
  assert(gainWith > gainWithout, "spell crit worth more with Elemental Devastation")

  -- Elemental Focus: 10% of damage spells are free.
  local noF = enhTotal({ ["Elemental Focus"] = 0 })
  local withF = enhTotal({ ["Elemental Focus"] = 1 })
  assert(withF.focus and withF.manaNeed < noF.manaNeed, "Elemental Focus cuts mana")

  -- Elemental Fury: crits do +100% instead of +50%.
  local lbRank = ns.SpellData.Best("LB", me.level)
  local q0 = SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Elemental Fury"] = 0 } })
  local q5 = SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Elemental Fury"] = 5 } })
  local c0 = ns.SpellMath.Calc(ns.RANKS_BY_KEY.LB, lbRank, q0)
  local c5 = ns.SpellMath.Calc(ns.RANKS_BY_KEY.LB, lbRank, q5)
  if c0 and c5 then
    assert(math.abs((c5.critMult - 1) - 2 * (c0.critMult - 1)) < 1e-9, "Elemental Fury doubles the crit bonus")
  end

  -- The Sim Lab "Talents" view: lists talents, click tries a point.
  local T = ns.Tabs.simlab
  SimM.ResetTalents()
  T.SetView("talents")
  local rows = sim.list.rows
  local devRow
  for _, r in ipairs(rows) do if r._shown and r.data and r.data.name == "Elemental Devastation" then devRow = r end end
  assert(devRow, "Elemental Devastation is listed")
  print("talents view:", devRow.data.name, table.concat(devRow.data.cols, " / "))
  devRow._scripts.OnClick(devRow)
  assert(SimM.AnyTalent("Elemental Devastation").points == 1 and SimM.AnyTalentChanged(), "click = +1 point")
  local tlines = {}
  devRow.data.tooltip({ AddLine = function(_, l) tlines[#tlines + 1] = l end, AddDoubleLine = function() end })
  SimM.ResetTalents()
  assert(not SimM.AnyTalentChanged(), "Real = back")
  T.SetView("total")
  print("elemental talents tests passed")
end

-- v0.22: Enhancement talents that change the mix ---------------------------------
do
  local TM, Ro, SimM = ns.TalentMods, ns.Rotation, ns.SimMath
  ns.db().simStyle = "enh"
  ns.db().simCooldowns = false
  ns.db().simUseEarthShock = true
  local me = ns.Profile.Player()
  assert(me.dodge == 4.1 and me.parry == 4.8, "dodge and parry read")
  local function run(pts, add)
    local o = SimM.TalentOpts()
    for k, v in pairs(pts) do o.talentPoints[k] = v end
    local q = SimM.Apply(me, add or SimM.Empty(), o)
    return Ro.Total(q, { style = Ro.STYLE_BY_ID.enh }), q
  end
  local function part(t, key) for _, p in ipairs(t.parts) do if p.key == key then return p end end end
  assert(TM.RankNumber("Ancestral Knowledge", 3, "intellect by (%d+)%%") == 6, "rank number")
  for _, m in ipairs(TM.ModsFor("LB")) do assert(m.talent ~= "Maelstrom Weapon", "Maelstrom isn't 'always cheaper'") end

  -- Ancestral Knowledge: +10 Intellect in the Sim Lab = 10.6 with 3 points,
  -- and your own Intellect isn't changed when the points are your real ones.
  local addI = SimM.Empty(); addI.int = 10
  local o = SimM.TalentOpts(); o.talentPoints["Ancestral Knowledge"] = 3
  local real = me.realTalentPoints or TM.RealPoints() or {}
  local qa = SimM.Apply(me, addI, o)
  if (real["Ancestral Knowledge"] or 0) == 3 then
    assert(math.abs(qa.int - (me.int + 10.6)) < 1e-6, "AK on added Intellect only")
  else
    assert(qa.int > me.int + 10.6 - 1e-6, "AK points added in Sim Lab raise your Intellect too")
  end
  local o0 = SimM.TalentOpts(); o0.talentPoints["Ancestral Knowledge"] = 0
  local q0 = SimM.Apply(me, addI, o0)
  assert(qa.int > q0.int, "more Intellect with Ancestral Knowledge")

  -- Maelstrom Weapon: free bolts, no mana.
  local noMW = run({ ["Maelstrom Weapon"] = 0 })
  local mw = run({ ["Maelstrom Weapon"] = 5 })
  local b = part(mw, "MWLB")
  assert(b and b.mana == 0 and not b.usesMana and b.dps > 0 and mw.maelstrom.stacks == 5, "Maelstrom bolt")
  assert(not part(noMW, "MWLB"), "no Maelstrom, no bolt")
  print("Maelstrom:", b.sub, ("%.1f DPS"):format(b.dps))
  -- Spell power is worth more with it.
  local addS = SimM.Empty(); addS.sp = 50
  local spGainMW = run({ ["Maelstrom Weapon"] = 5 }, addS).total - mw.total
  local spGainNo = run({ ["Maelstrom Weapon"] = 0 }, addS).total - noMW.total
  assert(spGainMW > spGainNo, "spell power worth more with Maelstrom")

  -- v0.28: Weapon Buffs tab counts the extra Maelstrom bolts from
  -- Windfury's extra attacks (Windfury Weapon and Windfury Totem).
  local _, qMW = run({ ["Maelstrom Weapon"] = 5 })
  local _, qNo = run({ ["Maelstrom Weapon"] = 0 })
  local SU = ns.Setup
  local rowsM, _, _, infoM = SU.Compare(qMW)
  local rowsO, _, _, infoO = SU.Compare(qNo)
  assert(infoM.maelstrom and infoM.maelstrom.stacks == 5 and not infoO.maelstrom, "Maelstrom info only with the talent")
  local function rowOf(rows, key) for _, r in ipairs(rows) do if r.buff == key then return r end end end
  local wfM, rbM = rowOf(rowsM, "WF"), rowOf(rowsM, "RB")
  local wfO = rowOf(rowsO, "WF")
  assert(wfM.cells.none.maelstrom > 0 and wfM.cells.none.extraHits > 0, "Windfury Weapon gives extra bolts")
  assert(rbM.cells.none.maelstrom == 0, "Rockbiter has no extra attacks, no extra bolts")
  if rbM.cells.WFT then
    -- Forever logs: Windfury Totem's extra attack gives NO Maelstrom stack.
    assert(rbM.cells.WFT.maelstrom == 0, "Windfury Totem's extra attack gives no bolts")
  end
  if rbM.cells.FTT then assert(rbM.cells.FTT.maelstrom == 0, "Flametongue Totem: no extra attacks") end
  assert(wfO.cells.none.maelstrom == 0, "no talent, no extra bolts")
  -- Check the number by hand: extra hits x chance / stacks x bolt damage.
  local mwI, c = infoM.maelstrom, wfM.cells.none
  assert(math.abs(c.maelstrom - c.extraHits * mwI.chance / 100 / mwI.stacks * mwI.per) < 1e-9, "bolt math")
  print(("Weapon Buffs + Maelstrom: WF alone +%.1f DPS from %.2f extra hits/s (%.1f bolts/min, %.0f per bolt); RB +%.1f"):format(
    c.maelstrom, c.extraHits, c.boltsPerMin, mwI.per, rbM.cells.none.dps))
  print(("  WF total +%.1f (was +%.1f without the bolts)"):format(c.dps, c.dps - c.maelstrom))
  -- v0.30: Flurry from Windfury's extra crits, Elemental Devastation from
  -- Earth Shock (70% of cooldowns) + Maelstrom bolts.
  local _, qFD = run({ ["Maelstrom Weapon"] = 5, ["Flurry"] = 5, ["Elemental Devastation"] = 3 })
  local rowsF, _, _, infoF = SU.Compare(qFD)
  assert(infoF.dev and infoF.dev.pct > 0 and infoF.base.flurry > 1, "Flurry and Devastation counted")
  local wfF, rbF = rowOf(rowsF, "WF"), rowOf(rowsF, "RB")
  assert(wfF.cells.none.flurry > infoF.base.flurry, "Windfury extra attacks start Flurry more")
  assert(math.abs(rbF.cells.none.flurry - infoF.base.flurry) < 1e-9, "Rockbiter: same Flurry as no buff")
  assert(wfF.cells.none.devCrit > infoF.base.devCrit and infoF.base.devCrit > 0, "more bolts = more Devastation")
  assert(math.abs(rbF.cells.none.devCrit - infoF.base.devCrit) < 1e-9, "Rockbiter: same Devastation")
  assert(rbF.cells.none.maelstrom == 0)
  print(("Flurry/Devastation: no buff %.1f%% faster, +%.2f%% crit; WF %.1f%% faster, +%.2f%% crit; WF +%.1f DPS (was +%.1f), RB +%.1f (was +%.1f)"):format(
    (infoF.base.flurry - 1) * 100, infoF.base.devCrit, (wfF.cells.none.flurry - 1) * 100, wfF.cells.none.devCrit,
    wfF.cells.none.dps, wfM.cells.none.dps, rbF.cells.none.dps, rbM.cells.none.dps))
  -- Hover text works with the new lines.
  local tl = {}
  local fakeTT = { AddLine = function(_, l) tl[#tl + 1] = l end, AddDoubleLine = function(_, a) tl[#tl + 1] = a end }
  local outRows = ns.SetupRows(qFD, function() end)
  for _, r in ipairs(outRows) do if r.tooltip then r.tooltip(fakeTT) end end
  local sawF, sawD = false, false
  for _, l in ipairs(tl) do
    if type(l) == "string" and l:find("Flurry: you swing faster") then sawF = true end
    if type(l) == "string" and l:find("Elemental Devastation: melee crit") then sawD = true end
  end
  assert(sawF and sawD, "tooltip shows Flurry and Devastation")
  assert(ns.db().swings == 75, "75 swings")

  assert(SU.CountMaelstrom() and select(4, SU.Compare(qMW)).maelstrom, "no switch: always counted")

  -- Stormstrike: dodge/parry resets make it more often, and +20% buff.
  local iss = run({ ["Improved Stormstrike"] = 2, ["Maelstrom Weapon"] = 5 })
  local plain = run({ ["Improved Stormstrike"] = 0, ["Maelstrom Weapon"] = 5 })
  assert(iss.strike.every < plain.strike.every and plain.strike.every == plain.strike.cd, "resets")
  print("Stormstrike every", iss.strike.every, "instead of", plain.strike.cd)
  local es = part(iss, "ES")
  assert(es and es.strikeBuff and es.strikeBuff > 0, "Earth Shock gets the +20%")
  -- Earth Shock off: the buff goes on the free bolt instead.
  ns.db().simUseEarthShock = false
  local noES = run({ ["Improved Stormstrike"] = 2, ["Maelstrom Weapon"] = 5 })
  assert(not part(noES, "ES") and part(noES, "MWLB").strikeBuff, "buff on Maelstrom bolt")
  assert(noES.manaNeed < iss.manaNeed, "less mana without Earth Shock")
  print(("Earth Shock on: %.1f DPS, %.1f mana/s; off: %.1f DPS, %.1f mana/s"):format(iss.total, iss.spendPerSec, noES.total, noES.spendPerSec))
  ns.db().simUseEarthShock = true

  -- Rage of the Farseer with the Cooldowns switch.
  local off = run({ ["Rage of the Farseer"] = 1 })
  ns.db().simCooldowns = true
  local on = run({ ["Rage of the Farseer"] = 1 })
  assert(on.farseer and on.farseer.pct == 30 and on.total > off.total, "Rage of the Farseer")
  assert(not run({ ["Rage of the Farseer"] = 0 }).farseer, "only with the talent")
  -- Lightning Mastery: caster bolts faster.
  local e0 = Ro.Total(SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Lightning Mastery"] = 0 } }), { style = Ro.STYLE_BY_ID.ele })
  local e1 = Ro.Total(SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Lightning Mastery"] = 1 } }), { style = Ro.STYLE_BY_ID.ele })
  assert(e1.total > e0.total, "Lightning Mastery")
  ns.db().simCooldowns = false

  -- The Sim Lab shows the new switches and weights still work.
  local T = ns.Tabs.simlab
  T.SetView("total")
  local labels = {}
  for _, b in ipairs(sim.mixButtons) do if b._shown and b.entry then labels[#labels + 1] = b.entry.label .. (b.entry.on and ":on" or ":off") end end
  local all = table.concat(labels, " | ")
  assert(all:find("Earth Shock:on") and all:find("Cooldowns:off"), all)
  -- Clicking a mix button switches it.
  for _, b in ipairs(sim.mixButtons) do
    if b._shown and b.entry and b.entry.label == "Cooldowns" then b._scripts.OnClick(b) end
  end
  assert(ns.db().simCooldowns == true, "Cooldowns button")
  ns.db().simCooldowns = false
  assert(sim.mixBar._shown and sim.hits, "mix bar and hits slider on the DPS view")
  local w = Ro.Weights(me, SimM.Empty(), SimM.TalentOpts())
  assert(w.rows.sp and w.rows.int, "weights")
  print("enhancement talents tests passed")
end

-- Strength of Earth: weapon buffs with and without it  --
do
  local SU = ns.Setup
  assert(SU.EarthStr("The totem increases the strength of party or raid members within 30 yards by 25.  Lasts 5 min.") == 25)
  C_UnitAuras = C_UnitAuras or {}
  local auras = {}
  C_UnitAuras.GetAuraDataByIndex = function(u, i) local a = auras[i]; if a then return { name = a.name, icon = 1, auraInstanceID = i } end end
  C_TooltipInfo.GetUnitAura = function(u, i) local a = auras[i]; if a then return { lines = { { leftText = a.name }, { leftText = a.text } } } end end
  local me = ns.Profile.Player()
  local e = SU.Earth(me)
  assert(e and e.str == 14 and e.ap == 28 and not e.active, "Strength of Earth from the tooltip")
  local both = SU.CompareEarth(me)
  assert(both.with and both.without.best and both.with.best, "both tables")
  assert(both.delta == 0, "totem not down: nothing taken out")
  local function best(set, buff)
    local m
    for _, k in ipairs({ "none", "WFT", "FTT" }) do local c = SU.Cell(set, buff, k); if c and (not m or c.dps > m) then m = c.dps end end
    return m
  end
  local wf0, wf1, rb0, rb1 = best(both.without, "WF"), best(both.with, "WF"), best(both.without, "RB"), best(both.with, "RB")
  print(("Strength of Earth: WF %.1f -> %.1f, RB %.1f -> %.1f"):format(wf0, wf1, rb0, rb1))
  assert(wf1 > wf0 and rb1 >= rb0, "more attack power helps")
  assert(wf1 - wf0 > rb1 - rb0, "attack power helps Windfury more than Rockbiter")
  -- Totem down right now: its Strength is in your stats, taken out for "without".
  auras[1] = { name = "Strength of Earth", text = "Increases Strength by 20." }
  local e2 = SU.Earth(me)
  assert(e2.active and e2.fromBuff and e2.str == 20 and e2.ap == 40, "read from the buff")
  local q0 = SU.WithEarth(me, false, e2)
  assert(q0.ap == me.ap - 40, "taken out")
  assert(SU.WithEarth(me, true, e2) == me, "already in your stats")
  auras[1] = nil
  -- The tab and the chat message show it.
  local rows = ns.SetupRows(me, function() end)
  local text = {}
  for _, r in ipairs(rows) do text[#text + 1] = (r.header or "") .. " " .. (r.name or "") .. " " .. (r.sub or "") end
  local all = table.concat(text, " | ")
  assert(all:find("Strength of Earth down") and all:find("Earth Totem buff does not adjust best weapon buff") and all:find("change the best buff"), all)
  assert(not all:find("Burst") and not all:find("Searing") and not all:find("Numbers used"), all)
  local tt = { AddLine = function() end, AddDoubleLine = function() end }
  for _, r in ipairs(rows) do if r.tooltip then r.tooltip(tt) end end
  local list = ns.ImbueMath.Compare((SU.WithEarth(me, false)))
  local listWith = ns.ImbueMath.Compare((SU.WithEarth(me, true)))
  local msg = ns.Chat.Build(me, list, listWith)
  print("chat with Strength of Earth:", msg, #msg)
  assert(msg:find("With S") and #msg <= 255, msg)
  -- Inspect: their numbers with the totem too.
  local IT = ns.Tabs.inspect
  local them2 = ns.Profile.FromGear("target", { name = "Kaz", level = 28, classFile = "SHAMAN" })
  local lw, ee = IT.EarthList(them2)
  assert(lw and ee and not ee.active, "inspected: never down")
  local er = IT.EarthRows(ns.ImbueMath.Compare(them2), lw, ee, them2)
  assert(#er >= 2 and er[1].header:find("Strength of Earth"), "inspect rows")
  for _, r in ipairs(er) do if r.tooltip then r.tooltip(tt) end end
  ns.Inspect.profile = them2
  SlashCmdList.THEEARTHENSHRINK("inspect")
  ns.UI.Update()
  print("strength of earth tests passed")
end

-- v0.32: December 2026 Shaman class tuning ------------------------------------
do
  local T, TM, H, Ro, SimM = ns.Tuning, ns.TalentMods, ns.HitCrit, ns.Rotation, ns.SimMath
  assert(T.MaelstromHit(5) == 9 and T.MaelstromHit(1) == 1 and T.MaelstromHit(0) == 0, "MW hit by rank")
  assert(T.MaelstromBoltPerStack(5) == 15 and T.MaelstromBoltPerStack(2) == 6, "MW 3/6/9/12/15% a stack")
  -- Live tooltip wording (Dec 5): one sentence, "their" Mana cost.
  local ct = TM.ParseText("Increases the critical strike chance of your Lightning Bolt and Chain Lightning spells by 5% and reduces their Mana cost by 50%.")
  local got = {}
  for _, m in ipairs(ct) do got[m.key .. m.kind] = m.pct end
  assert(got.LBcrit == 5 and got.CLcrit == 5 and got.LBcost == 50 and got.CLcost == 50, "Call of Thunder live text")
  -- Call of Thunder: 50% cheaper Lightning Bolt and Chain Lightning.
  assert(TM.Sum("LB", "cost", { ["Call of Thunder"] = 1 }) == 50, "CoT LB cost")
  assert(TM.Sum("CL", "cost", { ["Call of Thunder"] = 1 }) == 50, "CoT CL cost")
  assert(TM.Sum("LB", "crit", { ["Call of Thunder"] = 1 }) == 5, "CoT crit still read")
  -- Lightning Mastery: 2 min fallback, used again in long fights.
  assert(T.Cooldown("Lightning Mastery", T.LM_CD) == 120, "LM 2 min")
  assert(T.UpSeconds(15, 120, 20) == 15 and T.UpSeconds(15, 120, 300) == 45 and T.UpSeconds(15, 120, 125) == 20, "up seconds")
  ns.db().simCooldowns = true
  local o = SimM.TalentOpts(); o.talentPoints["Lightning Mastery"] = 1
  local q = SimM.Apply(ns.Profile.Player(), SimM.Empty(), o)
  local lm = Ro.LightningMastery(q, 300)
  assert(lm and lm.cd == 120 and math.abs(lm.uptime - 45 / 300) < 1e-9, "LM uptime with 2 min cd")
  ns.db().simCooldowns = false
  -- Maelstrom spell hit: added when the game doesn't have it yet.
  local function qWith(n)
    local o2 = SimM.TalentOpts(); o2.talentPoints["Maelstrom Weapon"] = n
    return SimM.Apply(ns.Profile.Player(), SimM.Empty(), o2)
  end
  local q0, q5 = qWith(0), qWith(5)
  local real = TM.RealPointsIn("Maelstrom Weapon", q5)
  if real == 0 then
    assert(math.abs(H.SpellHit(q5) - (q5.spellHit + 9)) < 1e-9, "MW hit added in Sim Lab")
    assert(H.SpellHit(q0) == q0.spellHit, "no MW, no hit")
  end
  assert(H.SpellHitChance(q5) > H.SpellHitChance(q0), "fewer spell misses with MW")
  -- Live: the game's number already has your points, so don't add twice.
  local oldRP = TM.RealPoints
  TM.RealPoints = function() local t = {}; for k, v in pairs(oldRP() or {}) do t[k] = v end; t["Maelstrom Weapon"] = 5; return t end
  local you = { source = "you", spellHit = 10, hit = 1, talentPoints = { ["Maelstrom Weapon"] = 5 } }
  assert(T.ExtraSpellHit(you) == 0, "live: already in the game's number")
  local sim0 = { source = "sim", spellHit = 10, hit = 1, talentPoints = { ["Maelstrom Weapon"] = 0 } }
  assert(T.ExtraSpellHit(sim0) == -9, "live: Sim Lab without MW takes it out")
  local insp = { source = "inspect", spellHit = 1, hit = 1, talentPoints = { ["Maelstrom Weapon"] = 5 } }
  assert(T.ExtraSpellHit(insp) == 9, "inspect: gear only, add it")
  TM.RealPoints = oldRP
  T.Reset()
  -- The Maelstrom bolt: +15% at 5 stacks.
  local mw = Ro.MaelstromBolt(q5)
  assert(mw and mw.bonus == 75 and math.abs(mw.per - mw.plain * 1.75) < 1e-6, "MW bolt +75% at 5/5")
  local mw2 = Ro.MaelstromBolt(qWith(2))
  assert(mw2 and mw2.bonus == 30, "MW 2/5: 6% x 5 stacks")
  print(("tuning: MW bolt %.0f -> %.0f, spell hit %.1f%% -> %.1f%%"):format(mw.plain, mw.per, q0.spellHit, H.SpellHit(q5)))
  print("class tuning tests passed")
end

-- v0.34: talents for all three specs  ------------------------
do
  local TM, Ro, SimM, S = ns.TalentMods, ns.Rotation, ns.SimMath, ns.SimMath
  -- "a 70% chance to not lose casting time" is a chance, not +70% damage/healing.
  for _, name in ipairs({ "Eye of the Storm", "Healing Focus" }) do
    local d = ns.TALENT_DATA_BY_NAME[name]
    local found = TM.ParseText(d.ranks[#d.ranks])
    assert(#found == 0, name .. " must not change damage or healing")
  end
  -- Call of Flame: Flame Shock lasts 9 sec longer; Trial by Fire Magma +20 sec.
  local cof = TM.ParseText(ns.TALENT_DATA_BY_NAME["Call of Flame"].ranks[3])
  local dur
  for _, m in ipairs(cof) do if m.key == "FlS" and m.kind == "dur" then dur = m.sec end end
  assert(dur == 9, "Call of Flame +9 sec")
  for _, m in ipairs(TM.ParseText(ns.TALENT_DATA_BY_NAME["Trial by Fire"].ranks[2])) do
    if m.kind == "dur" then assert(m.sec == 20, "Trial by Fire longer, not shorter") end
  end
  -- Totemic Focus makes totems cheaper.
  assert(TM.Sum("ST", "cost", { ["Totemic Focus"] = 5 }) == 25, "Totemic Focus 25%")

  local me = ns.Profile.Player()
  local function ele(pts) return Ro.Total(SimM.Apply(me, SimM.Empty(), { talentPoints = pts }), { style = Ro.STYLE_BY_ID.ele }) end
  local function part(res, key) for _, p in ipairs(res.parts) do if p.key == key then return p end end end
  -- Flame Shock with Call of Flame: longer, so cast less often.
  local f0, f3 = part(ele({ ["Call of Flame"] = 0 }), "FlS"), part(ele({ ["Call of Flame"] = 3 }), "FlS")
  if f0 and f3 then
    assert(f3.every >= f0.every, "Flame Shock cast less often with Call of Flame")
    print(("Flame Shock every %.1f sec -> %.1f sec with Call of Flame 3"):format(f0.every, f3.every))
  end

  -- Water Shield: mana back for a Caster, and Lightning Shield is gone.
  local noWS = ele({ ["Water Shield"] = 0 })
  local ws = ele({ ["Water Shield"] = 1 })
  assert(not noWS.water and part(noWS, "LS"), "no Water Shield: Lightning Shield")
  assert(ws.water and ws.water.mana > 0 and not part(ws, "LS"), "Water Shield replaces Lightning Shield")
  assert(ws.manaHave > noWS.manaHave, "more mana")
  print(("Water Shield: %.1f globes x %.0f = %.0f mana in %d sec"):format(ws.water.globes, ws.water.perGlobe, ws.water.mana, ws.fight))
  ns.db().simShield = "lightning"
  assert(not ele({ ["Water Shield"] = 1 }).water, "switch back to Lightning Shield")
  ns.db().simShield = nil
  local heal = Ro.Total(SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Water Shield"] = 1 } }), { style = Ro.STYLE_BY_ID.resto })
  assert(heal.water, "healer gets Water Shield")
  local melee = Ro.Total(SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Water Shield"] = 1 } }), { style = Ro.STYLE_BY_ID.enh })
  assert(not melee.water, "melee keeps Lightning Shield unless you click")

  -- Chain Lightning in the caster mix (if this fake character knows it).
  local withCL = ele({})
  local cl = part(withCL, "CL")
  if cl then
    assert(cl.every >= 6 - 1e-9, "Chain Lightning at most every 6 sec")
    ns.db().simUseChainLightning = false
    local noCL = ele({})
    assert(not part(noCL, "CL") and part(noCL, "LB").dps > part(withCL, "LB").dps, "off: more Lightning Bolt")
    ns.db().simUseChainLightning = nil
    -- Lightning Mastery: no cooldown on Chain Lightning.
    ns.db().simCooldowns = true
    local lm = ele({ ["Lightning Mastery"] = 1 })
    ns.db().simCooldowns = false
    print(("Chain Lightning every %.1f sec; total %.1f, with Lightning Mastery %.1f"):format(cl.every, withCL.total, lm.total))
  else
    print("(fake character has no Chain Lightning rank; skipped)")
  end

  -- The Talents list follows the play style.
  local T = ns.Tabs.simlab
  ns.db().simStyle = "ele"
  ns.UI.Update()
  T.Update(T.page)
  local cot = TalentListRow("Call of Thunder")
  cot:Set(1, true)
  assert(S.AnyTalent("Call of Thunder").points == 1 and S.AnyTalentChanged(), "try Call of Thunder")
  cot = TalentListRow("Call of Thunder")
  cot.check:SetChecked(false); cot.check._scripts.OnClick(cot.check)
  assert(S.AnyTalent("Call of Thunder").points == 0)
  sim.talentListReal._scripts.OnClick()
  assert(not S.AnyTalentChanged(), "Real")
  ns.db().simStyle = "resto"
  ns.UI.Update()
  T.Update(T.page)
  assert(TalentListRow("Water Shield"), "Water Shield in the Healer list")
  ns.db().simLeftMode, sim.talentOffset = "stats", 0
  T.SetView("total")
  ns.db().simStyle = "ele"
  ns.UI.Update()
  T.SetView("total")
  -- v0.38: the mix switches are buttons under the DPS view.
  local labels = {}
  for _, b in ipairs(sim.mixButtons) do if b._shown and b.entry then labels[#labels + 1] = b.entry.label .. (b.entry.on and ":on" or ":off") end end
  local all = table.concat(labels, " | ")
  assert(all:find("Chain Lightning:on"), all)
  ns.db().simStyle = nil
  ns.UI.Update()
  print("all specs talents tests passed")
end

-- v0.35: every reachable talent, shield you have on, inspect spec --------------
do
  local S, Ro, SimM = ns.SimMath, ns.Rotation, ns.SimMath
  -- Spec from points.
  assert(S.SpecOf({ ["Rage of the Farseer"] = 1, ["Tidal Focus"] = 5 }) == "enh", "capstone")
  assert(S.SpecOf({ ["Tidal Focus"] = 5 }) == "resto", "most points")
  assert(S.SpecOf({ ["Convection"] = 5, ["Flurry"] = 3 }) == "ele", "most points ele")
  assert(S.SpecOf({}) == nil, "no points")
  -- Build check: rows and level.
  local _, _, ok = S.BuildCheck({ ["Thundering Strikes"] = 5, ["Mental Dexterity"] = 3 }, 60)
  assert(#ok == 0, "fine build")
  local _, _, bad = S.BuildCheck({ ["Elemental Devastation"] = 3 }, 60)
  assert(#bad == 1 and bad[1]:find("row 2"), bad[1])
  local spent, allowed, over = S.BuildCheck({ ["Thundering Strikes"] = 5 }, 12)
  assert(spent == 5 and allowed == 3 and #over == 1, "level 12 has 3 points")
  -- Lists: Melee can try Elemental Devastation and Concussion; Caster can't reach Mental Quickness.
  local function has(list, n) for _, x in ipairs(list) do if x == n then return true end end end
  local enh = S.SpecTalents("enh")
  assert(has(enh, "Elemental Devastation") and has(enh, "Concussion") and has(enh, "Water Shield"), "melee list")
  assert(not has(S.SpecTalents("ele"), "Mental Quickness"), "caster can't reach MQ")
  for _, list in pairs(S.SPEC_TALENTS) do
    for _, n in ipairs(list) do assert(S.TALENT_ROW[n] and S.TreeOf(n), "known talent " .. n) end
  end

  -- Thundering Strikes and Tidal Focus tried in the Sim Lab move crit and hit.
  local me = ns.Profile.Player()
  local base = SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Thundering Strikes"] = 0 }, })
  local ts = SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Thundering Strikes"] = 5 } })
  base.realTalentPoints = base.realTalentPoints or {}
  assert(math.abs((ts.spellCrit - base.spellCrit) - 5) < 1e-9 and math.abs((ts.meleeCrit - base.meleeCrit) - 5) < 1e-9, "TS +5% crit")
  local tf = SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Tidal Focus"] = 5 } })
  assert(math.abs(tf.hit - base.hit - 5) < 1e-9 and math.abs(tf.spellHit - base.spellHit - 5) < 1e-9, "TF +5% hit")

  -- The shield you have on decides, until you click.
  local oldAuras = C_UnitAuras
  C_UnitAuras = { GetAuraDataBySpellName = function(u, name) if name == "Water Shield" then return { name = name } end end }
  ns.db().simShield, ns.db().simShieldSeen = nil, nil
  local melee = Ro.Total(SimM.Apply(me, SimM.Empty(), { talentPoints = { ["Water Shield"] = 1 } }), { style = Ro.STYLE_BY_ID.enh })
  assert(melee.water and ns.db().simShieldSeen == "water", "melee with Water Shield on")
  C_UnitAuras = oldAuras
  ns.db().simShieldSeen = nil

  -- Talents mode in the Sim Lab: the full list with Prev / Next.
  local T = ns.Tabs.simlab
  ns.db().simStyle = "enh"
  ns.db().simLeftMode = "talents"
  T.Update(T.page)
  assert(sim.talentsBox._shown and not sim.statsBox._shown, "talents mode")
  local n = #sim.talentList
  assert(n >= 8, "rows " .. n)
  assert(sim.talentList[1].label._text == "Thundering Strikes", sim.talentList[1].label._text)
  sim.talentNext._scripts.OnClick()
  assert(sim.talentOffset == n, "next page")
  -- Try Elemental Devastation (not taken) from the list.
  local idx
  for i, row in ipairs(sim.talentList) do if row.label._text == "Elemental Devastation" then idx = i end end
  assert(idx, "Elemental Devastation on page 2")
  sim.talentList[idx]:Set(3, true)
  assert(S.AnyTalent("Elemental Devastation").points == 3, "tried")
  assert(sim.talentInfo.text._text:find("can't exist"), sim.talentInfo.text._text)
  local tt2 = setmetatable({}, { __index = function() return function() end end })
  T.BuildTooltip(tt2)
  sim.talentListReal._scripts.OnClick()
  assert(S.AnyTalent("Elemental Devastation").points == 0, "Real")
  sim.talentPrev._scripts.OnClick()
  assert(sim.talentOffset == 0)
  ns.db().simLeftMode = "stats"
  T.Update(T.page)
  assert(sim.statsBox._shown and not sim.talentsBox._shown, "stats mode")

  -- Inspect: spec rows.
  local IT = ns.Tabs.inspect
  local them = ns.Profile.FromGear("target", { name = "Zul", level = 40, classFile = "SHAMAN" })
  them.talentsUnknown = nil
  them.talentPoints = { ["Convection"] = 5, ["Concussion"] = 5, ["Call of Flame"] = 3 }
  them.spec, them.specTree, them.treePoints, them.specByCapstone = S.SpecOf(them.talentPoints)
  assert(them.spec == "ele")
  local rows = IT.SpecRows(them)
  assert(rows[1].header:find("Elemental") and rows[2] and rows[2].name:find("Caster"), rows[1].header)
  rows[2].tooltip(tt2)
  print("v0.35 talents list / inspect spec tests passed")
end

-- v0.36: style + fight in the top bar, edge resizing.
do
  local UI = ns.UI
  local T = ns.Tabs.simlab
  assert(sim.styleButtons.ele and sim.fight, "style buttons and fight slider exist")
  sim.styleButtons.ele._scripts.OnClick()
  assert(ns.Rotation.Style().id == "ele", "style button works")
  sim.styleButtons.enh._scripts.OnClick()
  sim.fight:Set(25, true)
  assert(ns.db().simFight == 25, "fight slider works")
  -- Right edge: wider. Bottom edge: taller. Each changes only its own side.
  local baseW = sim.list.baseW
  UI.SetExtra(120, 0)
  assert(ns.db().windowExtraW == 120 and ns.db().windowExtraH == 0)
  assert(sim.list.width == baseW + 120, "sim list got wider")
  local spells = TheEarthenShrinkFrame.pages.spells
  assert(spells.list.width == spells.list.baseW + 120, "spells list got wider")
  UI.SetExtra(120, 80)
  local w, h = UI.Size()
  assert(w == UI.WIDTH + 120 and h == UI.HEIGHT + 80, "size")
  UI.SetExtra(99999, -5)
  assert(ns.db().windowExtraW == UI.MAX_EXTRA_W and ns.db().windowExtraH == 0, "clamped")
  -- Drag the edges with the mouse.
  UI.SetExtra(0, 0)
  local edge = TheEarthenShrinkFrame.rightEdge
  MOUSE = { 500, 500 }
  edge._scripts.OnMouseDown(edge, "LeftButton")
  MOUSE = { 560, 500 }
  edge._scripts.OnUpdate()
  edge._scripts.OnMouseUp(edge)
  assert(ns.db().windowExtraW == 60 and ns.db().windowExtraH == 0, "right edge drag " .. tostring(ns.db().windowExtraW))
  local bottom = TheEarthenShrinkFrame.bottomEdge
  bottom._scripts.OnMouseDown(bottom, "LeftButton")
  MOUSE = { 900, 460 }
  bottom._scripts.OnUpdate()
  bottom._scripts.OnMouseUp(bottom)
  assert(ns.db().windowExtraW == 60 and ns.db().windowExtraH == 40, "bottom edge drag")
  bottom._scripts.OnEnter(bottom); bottom._scripts.OnLeave(bottom)
  -- Right-click the corner: back to normal.
  TheEarthenShrinkFrame.grip._scripts.OnClick(nil, "RightButton")
  assert(ns.db().windowExtraW == 0 and ns.db().windowExtraH == 0, "reset")
  assert(sim.list.width == baseW)
  T.Update(T.page)
  print("v0.36 top bar / edge resize tests passed")
end

-- v0.38: Stat Lab (was Sim Lab): opens on Stats, enemy / buff switches,
-- fight length per enemy, shield switch, hits on you, racials, cap tags.
do
  local T, Ro, H = ns.Tabs.simlab, ns.Rotation, ns.HitCrit
  -- Quiet start (v0.36.1, now in the repo): startup work ran.
  assert(ns.ready == true and ns.whenReady and ns.startNow, "quiet start")
  -- Opens on Stats: the first view button, and the default for old saves.
  EarthenShrinkDB.statLab38 = nil; EarthenShrinkDB.simView = "total"
  assert(ns.db().simView == "stats" and T.View() == "stats", "moved to Stats once")
  T.SetView("weights"); assert(ns.db().simView == "weights", "after that it remembers")
  assert(ns.UI and true)

  -- Fight length per enemy.
  T.SetTarget("boss")
  assert(Ro.FightSeconds() == 120 and sim.fight.fightOpts.step == 15, "raid boss: 2 min to start")
  sim.fight:Set(300, true)
  assert(ns.db().simFightBoss == 300 and T.FightText(300) == "5 min" and T.FightText(150) == "2:30")
  T.SetTarget("same")
  assert(Ro.FightSeconds() == ns.db().simFight and sim.fight.fightOpts.step == 5, "same level keeps its own length")
  sim.fight:Set(60, true); assert(Ro.FightSeconds() == 60, "same level up to 1 min")
  sim.fight:Set(20, true)

  -- DPS view: shield switch and hits slider.
  T.SetView("total")
  sim.shieldButtons.off._scripts.OnClick()
  assert(ns.db().simShield == "off")
  sim.shieldButtons.lightning._scripts.OnClick()
  sim.hits:Set(12, true)
  assert(ns.db().simHits == 12 and Ro.HitsPerMin() == 12, "hits slider")
  T.SetTarget("boss"); assert(Ro.HitsPerMin({ target = "boss" }) == 0 and sim.hits:Get() == 0, "boss keeps its own (0)")
  T.SetTarget("same")
  ns.db().simHits, ns.db().simShield = nil, nil
  for _, id in ipairs({ "lightning", "water", "off" }) do tlines = {}; T.ShieldTooltip(GameTooltip, id) end
  tlines = {}; T.HitsTooltip(GameTooltip)

  -- Racials from the spell book .
  SPELLS[1259719] = { name = "Artisan's Precision", rank = 1, mana = 0, cast = 0, desc = "Increases your chance to hit with all spells and attacks by 1%.\r\n", lvl = 1 }
  SPELLS[1259721] = { name = "Big Game Hunter", rank = 1, mana = 0, cast = 0, desc = "Damage dealt versus Beasts increased by 5%.", lvl = 1 }
  SPELLS[20594] = { name = "Stoneform", rank = 1, mana = 0, cast = 0, desc = "Instantly removes and grants immunity to all Bleed, Poison, and Disease effects, and reduces all Physical damage taken by 10% for 8 sec.", lvl = 1 }
  local oldInfo = C_SpellBook.GetSpellBookItemInfo
  local book = { 77001, 77002, 1259719, 1259721, 20594 }
  C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book, name = "General" } end
  C_SpellBook.GetSpellBookItemInfo = function(i)
    local id = book[i]
    local sub = (id == 20594) and "Racial" or ((id == 1259719 or id == 1259721) and "Racial Passive" or "")
    return { spellID = id, name = SPELLS[id].name, subName = sub }
  end
  H.ResetRacials()
  local rac = H.Racials()
  assert(#rac == 3 and rac[1].what == "+1% hit" and rac[2].what == "+5% damage vs Beasts" and rac[3].what == "no damage change",
    (rac[1] and rac[1].what or "?") .. " / " .. (rac[2] and rac[2].what or "?"))
  assert(H.BeastBonus() == 5)
  local src = H.HitSources(ns.Profile.Player())
  local found = false
  for _, part in ipairs(src.parts) do if part.name == "Artisan's Precision" and part.kind == "racial/passive" then found = true end end
  assert(found, "the racial shows in the hit list")
  -- Big Game Hunter: +5% on damage vs a Beast, not vs a raid boss.
  local me = ns.Profile.Player(); me.target = "same"
  local a = Ro.Total(me).total
  ns.db().simBeast = true
  local b = Ro.Total(me).total
  assert(math.abs(b - a * 1.05) < 1e-6, ("beast %.2f vs %.2f"):format(b, a))
  me.target = "boss"; local c = Ro.Total(me); assert(c.beast == 0, "no Beast bonus vs a raid boss")
  ns.db().simBeast = false
  T.Update(T.page)
  local beastBtn
  for _, btn in ipairs(sim.mixButtons) do if btn._shown and btn.entry and btn.entry.label == "Beast" then beastBtn = btn end end
  assert(beastBtn, "Beast switch shows for a Dwarf")
  beastBtn._scripts.OnClick(beastBtn); assert(ns.db().simBeast == true); ns.db().simBeast = false

  -- Stats view: groups, the weapon, and a Racials group.
  T.SetView("stats")
  local heads, names = {}, {}
  for _, r in ipairs(sim.list.rows) do
    if r._shown and r.data.header then heads[#heads + 1] = r.data.header end
    if r._shown and r.data.name then names[r.data.name] = r end
  end
  local h = table.concat(heads, "|")
  assert(h:find("Melee") and h:find("Spells") and h:find("Mana") and h:find("Racials"), h)
  assert(names["Main hand weapon"] and names["Melee hit"] and names["Artisan's Precision"], "new rows")
  tlines = {}; names["Strength"].data.tooltip(GameTooltip)
  local tt = table.concat(tlines, "\n")
  assert(tt:find("Where it comes from") and tt:find("Gear"), tt)
  tlines = {}; names["Melee hit"].data.tooltip(GameTooltip)
  assert(table.concat(tlines, "\n"):find("Artisan's Precision"), "hit tooltip lists the racial")

  -- Weights view: every damage stat has a cap tag.
  T.SetView("weights")
  local tags = {}
  for _, r in ipairs(sim.list.rows) do
    if r._shown and r.data.sub and r.data.name then
      if r.data.sub:find("no cap") or r.data.sub:find("cap far away") or r.data.sub:find("to cap") or r.data.sub:find("over the cap") or r.data.sub:find("near the cap") then
        tags[#tags + 1] = r.data.name
      end
    end
  end
  assert(#tags >= 8, "cap tags: " .. table.concat(tags, ", "))
  assert(select(1, T.CapTag("str", ns.Profile.Player())) == "no cap")
  local q = ns.Profile.Player(); q.hit = 20; q.spellHit = 20
  assert(select(1, T.CapTag("hit", q)) == "over the cap", "hit past both caps")

  C_SpellBook.GetSpellBookItemInfo = oldInfo
  C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 2, name = "Shaman" } end
  H.ResetRacials()
  T.SetView("stats")
  print("v0.38 Stat Lab tests passed")
end

-- v0.39: 100 simulated fights, the buff copy, short buffs, the buff kit.
do
  local T, Ro, FS, B, S = ns.Tabs.simlab, ns.Rotation, ns.FightSim, ns.BuffMath, ns.SimMath
  assert(FS and B.KIT and #B.KIT > 20, "files loaded")
  ns.db().simBuffs = "with"; ns.db().simTarget = "same"
  T.Clear()

  -- Seeded dice: the same seed gives the same numbers.
  local d1, d2 = FS.Dice(42), FS.Dice(42)
  for _ = 1, 5 do local x = d1(); assert(x == d2() and x > 0 and x < 1) end

  -- The dice average out to the math.
  local me = ns.Profile.Player(); me.target = "same"
  local res = Ro.Total(me, { fight = 60 })
  local dice = FS.PartsToDice(res, me)
  assert(#dice >= 5 and dice.melee and dice.imbue and dice.SS, "a die per part")
  assert(dice.imbue.chance < 1, "Windfury only on some swings")
  local job = FS.NewJob({ { till = 1e9, dice = dice } }, { { till = 1e9, dice = dice } }, 60, { fights = 400 })
  while not FS.Step(job, 50) do end
  local err = math.abs(job.now.avg - res.total) / res.total
  print(("sim 400 x 60s: avg %.1f (math %.1f, %.1f%% off), worst %.1f, best %.1f"):format(job.now.avg, res.total, err * 100, job.now.min, job.now.max))
  assert(err < 0.03, "sim average close to the math")
  assert(job.now.min < job.now.avg and job.now.max > job.now.avg, "luck both ways")
  for i, v in ipairs(job.now.list) do assert(v == job.try.list[i], "same dice, no change = same fight") end

  -- UI: the DPS view starts with a "Run 100 fights" row.
  T.SetView("total")
  local function simRow()
    for _, r in ipairs(sim.list.rows) do
      if r._shown and r.data.name and (r.data.name:find("fights") or r.data.name:find("Simulated") or r.data.name:find("sim hit")) then return r end
    end
  end
  local r = simRow()
  assert(r and r.data.name == "Run 100 fights", r and r.data.name)
  tlines = {}; r.data.tooltip(GameTooltip)
  -- +20 Strength, then run: a few fights a frame.
  sim.sliders.str:Set(20, true)
  simRow()._scripts.OnClick(simRow())
  assert(FS.Running(), "running")
  local frames = 0
  while FS.Running() do FS.frame._scripts.OnUpdate(FS.frame, 0.016); frames = frames + 1; assert(frames < 100) end
  assert(frames == math.ceil(FS.FIGHTS / FS.PER_FRAME), "a few fights each frame: " .. frames)
  r = simRow()
  print("sim row:", r.data.name, r.data.sub, r.cols[1]._text, r.cols[2]._text, r.cols[3]._text)
  assert(r.data.name == "Simulated DPS" and r.cols[3]._text:find("^%+"), "more Strength, more simulated DPS")
  assert(T.sim.job.tryWins > 50, "Try wins most fights")
  tlines = {}; r.data.tooltip(GameTooltip)
  assert(table.concat(tlines, "\n"):find("Worst fight"), "tooltip has worst / best")
  -- "On me now": a copy of your stats was taken at Run.
  local snapRow
  for _, x in ipairs(sim.list.rows) do if x._shown and x.data.name and x.data.name:find("Stats copied at") then snapRow = x end end
  assert(T.snap and snapRow, "copy of your stats")
  -- Change a slider: out of date.
  sim.sliders.str:Set(30, true)
  assert(simRow().data.name:find("out of date"), simRow().data.name)
  sim.sliders.str:Set(20, true)
  assert(simRow().data.name == "Simulated DPS", "back to what was run")

  -- A short buff: warned, timed in the sim, and the copy keeps runs fair.
  FAKE_TIME = 1000
  local AURAS = { { name = "Battle Shout", text = "Increases attack power by 185.", exp = 1040 } }
  C_UnitAuras.GetAuraDataByIndex = function(u, i) local a = AURAS[i]; if a then return { name = a.name, icon = 1, auraInstanceID = i, expirationTime = a.exp, duration = 120 } end end
  C_TooltipInfo.GetUnitAura = function(u, i) local a = AURAS[i]; if a then return { lines = { { leftText = a.name }, { leftText = a.text } } } end end
  local list = B.Read()
  assert(list[1].left == 40, "40 sec left")
  assert(#B.EndingSoon(list, 180) == 1 and B.TimeLeft(40) == "0:40" and B.TimeLeft(130) == "2:10")
  sim.fight:Set(60, true)
  T.ReadAgain()
  local warn
  for _, x in ipairs(sim.list.rows) do if x._shown and x.data.name and x.data.name:find("Runs out soon") then warn = x end end
  assert(warn and warn.data.name:find("Battle Shout in 0:40"), "orange warning")
  tlines = {}; warn.data.tooltip(GameTooltip)
  simRow()._scripts.OnClick(simRow())
  while FS.Running() do FS.frame._scripts.OnUpdate(FS.frame, 0.016) end
  assert(#T.sim.ends == 1 and T.sim.ends[1].name == "Battle Shout", "timed in the sim")
  assert(#T.sim.job.nowSegs == 2, "two stretches: with and without it")
  local withShout = T.sim.job.now.avg
  print(("Battle Shout for 40 of 60 sec: sim now %.1f, math now %.1f"):format(withShout, T.sim.mathNow))
  assert(withShout < T.sim.mathNow, "the buff runs out partway, so the sim is lower")
  -- The buff runs out: the copy keeps the run up to date (fair).
  AURAS[1] = nil
  T.Update(T.page)
  assert(simRow().data.name == "Simulated DPS", "copy keeps it fair")
  -- Read again: a new copy without the buff, so the run is out of date.
  T.ReadAgain()
  assert(simRow().data.name:find("out of date"), "new copy")

  -- The buff kit.
  B.KitPreset("raid", "enh")
  local st = ns.db().kit
  assert(st.bom and st.bok and st.soe and st.jujupower and st.foodstr and not st.gae and not st.foodint, "raid kit for melee")
  B.KitPreset("raid", "ele")
  st = ns.db().kit
  assert(st.gae and st.fsp and st.foodint and st.bok and not st.bom and not st.jujupower, "raid kit for casters")
  B.SetKit("foodagi", true, "enh")
  assert(st.foodagi and not st.foodint and not st.foodstr, "one food at a time")
  -- Kings works on your stat after the flat buffs.
  ns.db().kit = { motw = true, bok = true }
  local add = B.KitAdd({ str = 100, agi = 50, int = 80 }, "enh")
  assert(math.abs(add.str - (12 + 112 * 0.10)) < 1e-9, "Kings on top of Mark: " .. add.str)
  -- Seen in game: its own numbers win (white).
  AURAS[1] = { name = "Greater Blessing of Might", text = "Increases attack power by 155.", exp = 0 }
  B.Read()
  local fl, _, seen = B.KitValues(B.KIT_BY_ID.bom)
  assert(seen and fl.ap == 155, "seen in game")
  AURAS[1] = nil
  -- Kit mode: Now = gear + kit.
  sim.sliders.str:Set(0, true)
  ns.db().kit = { bom = true }
  sim.buffButtons.kit._scripts.OnClick()
  assert(ns.db().simBuffs == "kit" and ns.db().simLeftMode == "buffs" and sim.kitBox._shown, "kit picked, its list shown")
  local p, info = T.Baseline()
  local gear = ns.Profile.Player()
  assert(math.abs(p.ap - (gear.ap + 155)) < 1e-6, "Blessing of Might in Now: " .. p.ap .. " vs " .. gear.ap)
  assert(sim.note._text:find("gear %+ buff kit %(1 buff%)"), sim.note._text)
  local kitRow, shoutRow
  for _, x in ipairs(sim.kitList.rows) do
    if x._shown and x.data.name == "Trueshot Aura" then kitRow = x end
    if x._shown and x.data.name == "Battle Shout" then shoutRow = x end
  end
  assert(kitRow and kitRow.cols[1]._text == "off" and (kitRow.data.sub:find("web") or kitRow.data.sub:find("level 60")), "grey web number")
  assert(shoutRow and not shoutRow.data.sub:find("web") and not shoutRow.data.sub:find("level 60") and shoutRow.data.sub:find("185"), "Battle Shout was seen on you above")
  tlines = {}; kitRow.data.tooltip(GameTooltip)
  kitRow._scripts.OnClick(kitRow)
  assert(ns.db().kit.tsa, "clicked on")
  sim.kitPresets.dungeon._scripts.OnClick()
  assert(ns.db().kitPreset == "dungeon" and sim.kitPresets.dungeon._locked ~= false)
  tlines = {}; sim.buffButtons.kit._scripts.OnEnter(sim.buffButtons.kit)
  assert(table.concat(tlines, "\n"):find("What that adds"), "kit tooltip")
  -- Sayge's: +10% damage on everything but heals.
  local q = S.Apply(gear, { dmg = 10 }, {})
  local plain, buffed = Ro.Total(gear).total, Ro.Total(q).total
  assert(math.abs(buffed - plain * 1.10) < 1e-6, "Sayge's +10%")
  -- Kit runs need no copy.
  T.SetView("total")
  simRow()._scripts.OnClick(simRow())
  while FS.Running() do FS.frame._scripts.OnUpdate(FS.frame, 0.016) end
  assert(simRow().data.name == "Simulated DPS")
  for _, x in ipairs(sim.list.rows) do assert(not (x._shown and x.data.name and x.data.name:find("Stats copied")), "no copy row in kit mode") end
  -- Healer style runs too (HPS).
  ns.db().simStyle = "resto"; T.Update(T.page)
  simRow()._scripts.OnClick(simRow())
  while FS.Running() do FS.frame._scripts.OnUpdate(FS.frame, 0.016) end
  assert(simRow().data.name == "Simulated HPS", simRow().data.name)
  ns.db().simStyle = nil

  -- Back to normal for anything after this.
  ns.db().simBuffs = "with"; ns.db().simLeftMode = "stats"; ns.db().kit = nil
  T.snap, T.sim = nil, nil
  C_UnitAuras.GetAuraDataByIndex = function() return nil end
  T.Clear(); T.SetView("stats")
  print("v0.39 fight sim / buff kit tests passed")
end


-- v0.40.0: kit presets and Clear, fight stepper, dodge and parry as damage
-- stats, racials for every Shaman race, the Cooldowns tooltip.
do
  local T, S, Ro, H, B = ns.Tabs.simlab, ns.SimMath, ns.Rotation, ns.HitCrit, ns.BuffMath
  local function kitIds()
    local ids = {}
    for id in pairs(ns.db().kit) do ids[#ids + 1] = id end
    table.sort(ids)
    return table.concat(ids, ",")
  end
  -- Solo: only your own Strength of Earth (level 30 has it), no food.
  B.KitPreset("solo", "enh"); assert(kitIds() == "soe", "solo melee: " .. kitIds())
  -- Caster: Grace of Air instead, once your level has it (level 42).
  B.KitPreset("solo", "ele")
  local goaAt30 = ns.SpellData.Best("GOA", 30) ~= nil
  assert(kitIds() == (goaAt30 and "goa" or ""), "solo caster at 30: " .. kitIds())
  local oldLevel = UnitLevel
  SPELLS[8835] = { name = "Grace of Air Totem", rank = 1, mana = 155, cast = 0, desc = "Summons a Grace of Air Totem that increases the agility of party members within 20 yards by 43. Lasts 2 min.", lvl = 42 }
  ns.SpellData.Rebuild()
  UnitLevel = function(u) return 50 end
  B.KitPreset("solo", "ele"); assert(kitIds() == "goa", "solo caster at 50: " .. kitIds())
  SPELLS[8835] = nil
  ns.SpellData.Rebuild()
  UnitLevel = function(u) return 12 end
  B.KitPreset("solo", "enh"); assert(kitIds() == "", "no Strength of Earth before you learn it: " .. kitIds())
  UnitLevel = oldLevel
  -- Dungeon: no elixirs, no food.
  B.KitPreset("dungeon", "enh")
  assert(kitIds() == "ai,bom,motw,shout,soe", "dungeon melee: " .. kitIds())
  B.KitPreset("dungeon", "ele")
  assert(kitIds() == "ai,motw", "dungeon caster: " .. kitIds())
  -- A kit set with an old preset is set again with the new rules once;
  -- one changed by hand stays as it is.
  ns.db().kit, ns.db().kitPreset, ns.db().kitRules = { giants = true, foodstr = true, soe = true }, "dungeon", nil
  B.KitState("enh"); assert(not ns.db().kit.giants and not ns.db().kit.foodstr and ns.db().kit.soe, "old dungeon kit updated")
  ns.db().kit, ns.db().kitPreset, ns.db().kitRules = { giants = true }, nil, nil
  B.KitState("enh"); assert(ns.db().kit.giants, "hand-made kit kept")
  -- Clear: every buff off, Strength of Earth too.
  ns.db().simStyle = "enh"
  T.SetBuffs("kit")
  assert(sim.kitPresets.clear, "Clear button")
  sim.kitPresets.solo._scripts.OnClick()
  sim.kitPresets.clear._scripts.OnClick()
  assert(kitIds() == "" and ns.db().kitPreset == "clear" and ns.db().simBuffs == "kit", "Clear")
  tlines = {}; sim.kitPresets.clear._scripts.OnEnter(sim.kitPresets.clear)
  assert(table.concat(tlines, "\n"):find("Strength of Earth too"), "Clear tooltip")
  ns.db().simBuffs, ns.db().simLeftMode, ns.db().kit, ns.db().kitPreset = "with", "stats", nil, nil

  -- Fight length: Fight [-] 2:00 [+], no slider bar.
  T.SetTarget("same")
  assert(sim.fight.slider == nil and sim.fight.minus and sim.fight.plus, "a stepper, not a slider")
  sim.fight:Set(30, true); assert(Ro.FightSeconds() == 30)
  sim.fight.plus._scripts.OnClick(); assert(Ro.FightSeconds() == 35, "+ is one step (5 sec)")
  sim.fight.minus._scripts.OnClick(); sim.fight.minus._scripts.OnClick(); assert(Ro.FightSeconds() == 25, "- twice")
  sim.fight._scripts.OnMouseWheel(sim.fight, 1); assert(Ro.FightSeconds() == 30, "mouse wheel up")
  sim.fight:Set(60, true); sim.fight.plus._scripts.OnClick(); assert(Ro.FightSeconds() == 60, "stops at 1 min")
  assert(sim.fight.value._text == "1 min", sim.fight.value._text)
  T.SetTarget("boss"); assert(sim.fight.fightOpts.step == 15 and sim.fight:Get() == Ro.FightSeconds(), "boss range")
  sim.fight.plus._scripts.OnClick(); assert(Ro.FightSeconds() % 15 == 0)
  T.SetTarget("same")
  sim.fight:Set(20, true)

  -- Dodge and parry: damage with Improved Stormstrike, when you get hit.
  T.Clear()
  local me = ns.Profile.Player(); me.target = "same"
  local q = S.Apply(me, { dodge = 1, parry = 2, agi = 20 }, {})
  local conv = H.Conversions(me.level)
  assert(math.abs(q.dodge - (me.dodge + 1 + 20 / conv.agi)) < 1e-9 and math.abs(q.parry - (me.parry + 2)) < 1e-9, "dodge / parry adds")
  T.SetView("weights")
  local function weightRow(label)
    for _, r in ipairs(sim.list.rows) do if r._shown and r.data.name == label then return r end end
  end
  S.SetAnyTalent("Improved Stormstrike", 0)
  T.Update(T.page)
  local dr = weightRow("Dodge (per 1%)")
  assert(dr and dr.sub._text:find("needs the Improved Stormstrike talent"), "no talent: says why " .. tostring(dr and dr.sub._text))
  assert(math.abs(T.lastWeights.rows.dodge.gain) < 1e-9, "no talent, no damage")
  S.SetAnyTalent("Improved Stormstrike", 2)
  T.Update(T.page)
  local w = T.lastWeights
  assert(w.rows.dodge.gain > 0 and w.rows.parry.gain > 0, ("dodge %.4f parry %.4f"):format(w.rows.dodge.gain, w.rows.parry.gain))
  dr = weightRow("Dodge (per 1%)")
  assert(dr.sub._text:find("resets Stormstrike"), dr.sub._text)
  print(("dodge weight %.2f, parry weight %.2f"):format(w.rows.dodge.weight, w.rows.parry.weight))
  assert(Ro.PawnString(w):find("DodgeRating="), "dodge in the Pawn scale")
  tlines = {}; dr.data.tooltip(GameTooltip)
  assert(table.concat(tlines, "\n"):find("Hits on you a minute"), "dodge weight tooltip")
  -- No Spirit Weapons and no parry of your own: extra parry does nothing,
  -- and the row says why (the number and the words agree).
  local realParry = me.parry
  local oldPlayer = ns.Profile.Player
  ns.Profile.Player = function() local p = oldPlayer(); p.parry = 0; return p end
  S.SetAnyTalent("Spirit Weapons", 0)
  T.Update(T.page)
  local pr = weightRow("Parry (per 1%)")
  assert(math.abs(T.lastWeights.rows.parry.gain) < 1e-9, ("no parry skill, no damage: %.4f"):format(T.lastWeights.rows.parry.gain))
  assert(pr and pr.sub._text:find("needs Spirit Weapons"), "says why " .. tostring(pr and pr.sub._text))
  -- Trying Spirit Weapons in the Stat Lab: parry counts again.
  S.SetAnyTalent("Spirit Weapons", 1)
  T.Update(T.page)
  assert(T.lastWeights.rows.parry.gain > 0, "tried Spirit Weapons: parry counts")
  ns.Profile.Player = oldPlayer
  S.SetAnyTalent("Spirit Weapons", nil)
  T.Update(T.page)
  assert(me.parry == realParry and T.lastWeights.rows.parry.gain > 0, "back to normal")
  -- No hits on you: nothing.
  Ro.SetHitsPerMin(0)
  T.Update(T.page)
  assert(math.abs(T.lastWeights.rows.dodge.gain) < 1e-9, "no hits, no resets")
  ns.db().simHits = nil
  -- Stats view: the group is "Dodge and parry", with the math on hover.
  T.SetView("stats")
  local heads, drow = {}, nil
  for _, r in ipairs(sim.list.rows) do
    if r._shown and r.data.header then heads[#heads + 1] = r.data.header end
    if r._shown and r.data.name == "Dodge" then drow = r end
  end
  local hs = table.concat(heads, " | ")
  assert(hs:find("Dodge and parry") and not hs:find("tank"), hs)
  assert(drow and drow.sub._text:find("reset Stormstrike"), drow and drow.sub._text)
  tlines = {}; drow.data.tooltip(GameTooltip)
  local tt = table.concat(tlines, "\n")
  assert(tt:find("Extra Stormstrikes a minute") and tt:find("Your dodge adds"), tt)
  for _, l in ipairs(tlines) do print("     tt: " .. l) end
  S.ResetTalents()

  -- Racials for every Shaman race (spell book without racials = web).
  local function race(name, file)
    UnitRace = function() return name, file end
    H.ResetRacials()
  end
  race("Troll", "Troll")
  local rac = H.Racials()
  assert(#rac == 2 and rac[1].name == "Berserking" and rac[1].source == "web" and rac[2].fx.vs.kind == "Beast", "troll")
  assert(H.VsBonus().kind == "Beast" and H.BeastBonus() == 5)
  local rc = H.RacialCooldowns()
  assert(rc.speed and rc.speed.name == "Berserking" and not rc.power, "Berserking is a cooldown")
  local enh = Ro.STYLE_BY_ID.enh
  local off = Ro.Total(me, { style = enh }).total
  ns.db().simCooldowns = true
  local on = Ro.Total(me, { style = enh })
  assert(on.racialCd and on.racialCd.speed and on.total > off, "Berserking adds damage")
  local ele = Ro.Total(me, { style = Ro.STYLE_BY_ID.ele })
  ns.db().simCooldowns = false
  assert(ele.total > Ro.Total(me, { style = Ro.STYLE_BY_ID.ele }).total, "Berserking: faster casts")
  race("Orc", "Orc")
  rc = H.RacialCooldowns()
  assert(rc.power and rc.power.fx.cdPower == 10 and rc.power.fx.cdSpell == 10, "Blood Fury")
  off = Ro.Total(me, { style = enh }).total
  ns.db().simCooldowns = true
  on = Ro.Total(me, { style = enh })
  assert(on.total > off and on.racialCd.power.uptime > 0, "Blood Fury adds damage")
  T.SetView("total")
  local cdBtn
  for _, b in ipairs(sim.mixButtons) do if b._shown and b.entry and b.entry.label == "Cooldowns" then cdBtn = b end end
  tlines = {}; cdBtn.entry.tip(GameTooltip)
  tt = table.concat(tlines, "\n")
  assert(tt:find("Blood Fury") and tt:find("stacks with Flurry") and not tt:find("Not tested"), tt)
  ns.db().simCooldowns = false
  race("Windshaper Skyborne", "WindshaperSkyborne")
  assert(H.RaceKey() == "Skyborne" and H.VsBonus().kind == "Elemental", "Skyborne: Elementals")
  T.Update(T.page)
  local vsBtn
  for _, b in ipairs(sim.mixButtons) do if b._shown and b.entry and b.entry.label == "Elemental" then vsBtn = b end end
  assert(vsBtn, "Elemental switch for Skyborne")
  vsBtn._scripts.OnClick(vsBtn)
  local plain = Ro.Total(me, { style = enh })
  assert(plain.beast == 5 and plain.vs.kind == "Elemental", "+5% vs Elementals")
  ns.db().simBeast = false
  race("Tauren", "Tauren")
  assert(H.Racials()[1].fx.health == 5 and not H.VsBonus(), "Tauren: health only")
  -- The spell book's own text wins, and is read the same way.
  local _, fx = H.RacialEffect("Increases your attack and casting speed by 10% to 30%, depending on health, for 10 sec.")
  assert(fx.cdSpeed == 10 and fx.dur == 10, "Berserking text")
  _, fx = H.RacialEffect("Increases your attack power and spell power by 10% for 15 sec.")
  assert(fx.cdPower == 10 and fx.cdSpell == 10 and fx.dur == 15, "Blood Fury text")
  local what
  what, fx = H.RacialEffect("Damage dealt versus Elementals increased by 5%.")
  assert(fx.vs.kind == "Elemental" and what == "+5% damage vs Elementals", what)
  what, fx = H.RacialEffect("Increases your haste by 2%.")
  assert(fx.haste == 2 and not fx.cdSpeed, "passive haste")
  UnitRace = nil
  H.ResetRacials()

  ns.db().simStyle = nil
  T.Clear(); T.SetView("stats")
  print("v0.40 kit / fight stepper / dodge and parry / racials tests passed")
end

-- v0.41: Inspect a player who isn't a Shaman : totem
-- tips, buffs they can give you, their stats, and "Ask for buffs".
do
  local IT = ns.Tabs.inspect
  local page = TheEarthenShrinkFrame.pages.inspect
  SPELLS[8512] = { name = "Windfury Totem", rank = 1, mana = 95, cast = 0, desc = "x", lvl = 32 }
  SPELLS[8835] = { name = "Grace of Air Totem", rank = 1, mana = 95, cast = 0, desc = "x", lvl = 42 }
  SPELLS[5675] = { name = "Mana Spring Totem", rank = 1, mana = 40, cast = 0, desc = "x", lvl = 26 }
  local oldLine, oldInfo = C_SpellBook.GetSpellBookSkillLineInfo, C_SpellBook.GetSpellBookItemInfo
  local book = { 77001, 77002, 8512, 8835, 5675 }
  C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book, name = "Shaman" } end
  C_SpellBook.GetSpellBookItemInfo = function(i) local id = book[i]; return { spellID = id, name = SPELLS[id].name, subName = "" } end
  local oldAura = C_UnitAuras.GetAuraDataByIndex
  C_UnitAuras.GetAuraDataByIndex = function(u, i) if i == 1 then return { name = "Power Word: Fortitude", icon = 1, auraInstanceID = 1 } end end
  local oldHealth, oldPT = UnitHealthMax, UnitPowerType
  UnitHealthMax = function() return 3412 end
  UnitPowerType = function(u) return 0 end
  local sent
  C_ChatInfo = C_ChatInfo or {}
  local oldSend = C_ChatInfo.SendChatMessage
  C_ChatInfo.SendChatMessage = function(msg, kind, lang, who) sent = { msg, kind, who } end

  local function rowsText()
    local out = {}
    for _, r in ipairs(page.list.rows) do
      if r._shown then out[#out + 1] = r.data.header and ("-- " .. r.data.header) or (r.data.name .. " | " .. tostring(r.cols[2] and r.cols[2]._text)) end
    end
    return table.concat(out, "\n")
  end
  local function find(name)
    for _, r in ipairs(page.list.rows) do if r._shown and r.data.name == name then return r end end
  end

  -- A Mage. Arcane Intellect is ticked; Power Word: Fortitude is mine already but they can't give it anyway.
  ns.Inspect.profile = ns.Profile.FromGear("target", { name = "Jaina", realm = "Other", level = 50, classFile = "MAGE", className = "Mage" })
  assert(not ns.Inspect.profile.isShaman)
  IT.Update(page)
  dump("inspect")
  local txt = rowsText()
  assert(txt:find("Totems that help a Mage"), "mage header")
  assert(txt:find("Mana Spring Totem"), "mana spring tip")
  assert(not txt:find("Rockbiter") and not txt:find("Windfury Weapon"), "no weapon buff rows for a Mage")
  assert(find("Mana Tide Totem").data.dim, "not learned = dim")
  assert(find("Arcane Intellect").cols[2]._text == "ask", "AI ticked")
  assert(page.post._text == "Ask for buffs (1)", "button text " .. tostring(page.post._text))
  assert(page.chips[2].value._text == "Mana Spring Totem", "best totem chip")
  page.post._scripts.OnClick()
  assert(sent and sent[2] == "WHISPER" and sent[3] == "Jaina-Other", "whisper sent")
  assert(sent[1] == "Hi! Could I get Arcane Intellect please? Thank you!", sent[1])
  -- Untick it: nothing to ask.
  find("Arcane Intellect").data.onClick(find("Arcane Intellect").data)
  assert(page.post._text == "Nothing to ask", "unticked")
  find("Arcane Intellect").data.onClick(find("Arcane Intellect").data)
  assert(page.post._text == "Ask for buffs (1)", "ticked again")

  -- A Priest: Fortitude I have already, Divine Spirit is asked for.
  ns.Inspect.profile = ns.Profile.FromGear("target", { name = "Anduin", level = 40, classFile = "PRIEST", className = "Priest" })
  IT.Update(page)
  assert(find("Power Word: Fortitude").cols[2]._text == "you have it", "have it")
  assert(find("Divine Spirit").cols[2]._text == "ask", "DS ask")
  page.post._scripts.OnClick()
  assert(sent[1] == "Hi! Could I get Divine Spirit please? Thank you!", sent[1])
  assert(IT.AskMessage({ "A", "B", "C" }) == "Hi! Could I get A, B and C please? Thank you!")

  -- A level 20 Priest has no Divine Spirit yet.
  ns.Inspect.profile = ns.Profile.FromGear("target", { name = "Low", level = 20, classFile = "PRIEST", className = "Priest" })
  IT.Update(page)
  assert(find("Divine Spirit").cols[2]._text == "needs 30", "level 30")

  -- A Warrior: Windfury first, Battle Shout passive, no mana row, nothing to ask.
  UnitPowerType = function() return 1 end
  ns.Inspect.profile = ns.Profile.FromGear("target", { name = "Garrosh", level = 50, classFile = "WARRIOR", className = "Warrior" })
  IT.Update(page)
  dump("inspect")
  assert(page.chips[2].value._text == "Windfury Totem", "warrior best = WF")
  assert(find("Battle Shout").cols[2]._text == "passive", "shout passive")
  assert(not find("Mana"), "no mana row for a Warrior")
  assert(find("Health").cols[2]._text == "3,412", "health")
  assert(page.post._text == "Nothing to ask")

  -- A Paladin as Melee: only Might is ticked (one Blessing per Paladin).
  UnitPowerType = function() return 0 end
  ns.db().simStyle = "enh"
  ns.Inspect.profile = ns.Profile.FromGear("target", { name = "Uther", level = 50, classFile = "PALADIN", className = "Paladin" })
  IT.Update(page)
  assert(find("Blessing of Might").cols[2]._text == "ask" and find("Blessing of Wisdom").cols[2]._text == "-", "might only")
  ns.db().simStyle = "ele"
  ns.Inspect.profile = ns.Profile.FromGear("target", { name = "Uther2", level = 50, classFile = "PALADIN", className = "Paladin" })
  IT.Update(page)
  assert(find("Blessing of Wisdom").cols[2]._text == "ask" and find("Blessing of Might").cols[2]._text == "-", "wisdom for caster")
  ns.db().simStyle = nil

  -- The game won't send it: the whisper goes to your chat box.
  C_ChatInfo.SendChatMessage = function() error("blocked") end
  local opened
  local oldOpen = ns.Chat.OpenInChatBox
  ns.Chat.OpenInChatBox = function(m) opened = m end
  page.post._scripts.OnClick()
  assert(opened == "/w Uther2 Hi! Could I get Blessing of Wisdom please? Thank you!", tostring(opened))
  ns.Chat.OpenInChatBox = oldOpen

  -- Back to a Shaman: weapon buffs and Post to chat as before.
  ns.Inspect.profile = ns.Profile.FromGear("target", { name = "Kaz", level = 28, classFile = "SHAMAN" })
  IT.Update(page)
  assert(page.post._text == "Post to chat" and not page.askMode, "shaman unchanged")

  C_SpellBook.GetSpellBookSkillLineInfo, C_SpellBook.GetSpellBookItemInfo = oldLine, oldInfo
  C_UnitAuras.GetAuraDataByIndex = oldAura
  UnitHealthMax, UnitPowerType = oldHealth, oldPT
  C_ChatInfo.SendChatMessage = oldSend
  ns.Inspect.profile = nil
  print("v0.41 inspect other classes tests passed")
end

-- v0.43.0: enemy armor, the real-fight sim (opener, run in, Flame Shock
-- rule) and the fight log.
do
  local Ro, FS, T = ns.Rotation, ns.FightSim, ns.Tabs.simlab
  ns.db().simStyle = "enh"; ns.db().simTarget = "same"
  local me = ns.Profile.Player(); me.target = "same"

  -- Armor: only physical parts lose damage.
  Ro.SetArmorCut(0)
  local plain = Ro.Total(me, { fight = 20 })
  Ro.SetArmorCut(25)
  local armored = Ro.Total(me, { fight = 20 })
  assert(armored.armor == 25 and Ro.ArmorCut(me) == 25)
  local byKey = {}
  for _, p in ipairs(plain.parts) do byKey[p.key] = p end
  for _, p in ipairs(armored.parts) do
    local before = byKey[p.key].dps
    if Ro.IsPhysical(p) then
      assert(math.abs(p.dps - before * 0.75) < 1e-6, "armor on " .. p.key)
    else
      assert(math.abs(p.dps - before) < 1e-6, "no armor on " .. p.key)
    end
  end
  assert(armored.total < plain.total, "armor lowers the total")
  assert(Ro.ArmorCut({ target = "boss" }) == (Ro.AutoArmorCut({ target = "boss" })) and Ro.RunIn({ target = "boss" }) == 0, "boss defaults")
  print(("armor 25%%: math %.1f -> %.1f DPS"):format(plain.total, armored.total))

  -- The real-fight sim.
  local kit = FS.LineKit(armored, me)
  assert(kit and kit.SS and kit.FlS and kit.ES, "melee mix has the buttons")
  local segs = { { till = 1e9, kit = kit } }
  local function avg(fight, runIn, n)
    local sum, casts, parts = 0, {}, {}
    for i = 1, n do
      local dps, _, pt, _, c = FS.Line(segs, fight, i, runIn, 0)
      sum = sum + dps
      for k, v in pairs(c) do casts[k] = (casts[k] or 0) + v / n end
      for k, v in pairs(pt) do parts[k] = (parts[k] or 0) + v / n end
    end
    return sum / n, casts, parts
  end
  -- the Flame Shock rule: one in a 20 sec fight, two in 25 sec.
  local d20, c20, p20 = avg(20, 2, 60)
  local d25, c25 = avg(25, 2, 60)
  assert(math.abs(c20.FlS - 1) < 1e-9, "20 sec: one Flame Shock " .. c20.FlS)
  assert(c25.FlS > 1.8, "25 sec: two Flame Shocks (unless a bolt pushed the shock late) " .. c25.FlS)
  -- Shock cooldown 6: 20 sec = shocks at 0, 6, 12, 18 = 1 Flame + 3 Earth.
  assert(c20.ES > 2.7 and c20.ES <= 3 + 1e-9, "the other shocks are Earth Shock " .. c20.ES)
  -- Stormstrike from 2 sec (run in), every 8: 2, 10, 18 = 3.
  assert(c20.SS >= 3 - 1e-9, "Stormstrike on cooldown " .. c20.SS)
  print(("real fight 20s run in 2: %.1f DPS (math %.1f), casts FS %.1f ES %.1f SS %.1f"):format(d20, armored.total, c20.FlS, c20.ES, c20.SS))
  for k, v in pairs(p20) do print(("   %s %.0f"):format(kit.names[k] or k, v)) end
  -- Short fights with a run in come out under the math; a long fight
  -- with no run in comes close to it.
  assert(d20 < armored.total, "20 sec with run in is under the math")
  local long = Ro.Total(me, { fight = 300 })
  local kitL = FS.LineKit(long, me)
  segs = { { till = 1e9, kit = kitL } }
  local d300 = avg(300, 0, 20)
  local off = math.abs(d300 - long.total) / long.total
  print(("real fight 300s no run in: %.1f DPS vs math %.1f (%.1f%% off)"):format(d300, long.total, off * 100))
  assert(off < 0.10, "long fights come close to the math")
  -- More run in = less damage.
  segs = { { till = 1e9, kit = kit } }
  assert(avg(20, 4, 60) < avg(20, 0, 60), "running in longer costs damage")
  -- Same dice: the same fight twice gives the same answer.
  local a1 = FS.Line(segs, 20, 7, 2, 0)
  local a2 = FS.Line(segs, 20, 7, 2, 0)
  assert(a1 == a2, "seeded")

  -- A hand-made mix to check Maelstrom bolts and Stormstrike's buff: no
  -- luck, a swing a sec that always gives a stack, Stormstrike 50, bolt 100.
  local function die(base, every) return { chance = 1, land = 1, crit = 0, critX = 2, spread = 0, base = base, every = every } end
  local hk = { dice = { melee = die(10, 1) }, periodic = { "melee" }, names = {}, gcd = 1.5, shockCd = 6, strikePct = 20,
    SS = die(50, 8), MWLB = die(100, 5), mw = { chance = 1, stacks = 5, perSwing = 1 } }
  hk.SS.cd = 8
  local _, tot, pt, left, hc = FS.Line({ { till = 1e9, kit = hk } }, 10, 1, 0, 0)
  -- 10 swings = 100; Stormstrike at 0 and 8 = 100; bolts at 3 and 9.5,
  -- both with the +20% buff = 240.
  assert(math.abs(pt.melee - 100) < 1e-6 and math.abs(pt.SS - 100) < 1e-6, "swings and Stormstrike")
  assert(hc.MWLB == 2 and math.abs(pt.MWLB - 240) < 1e-6, "two bolts with the buff: " .. tostring(pt.MWLB))
  assert(math.abs(tot - 440) < 1e-6 and left == 0, "total " .. tot)

  -- The Stat Lab uses it for Melee, with the run in row and armor row.
  T.SetView("total")
  T.Update(T.page)
  local runRow, armorRow
  for _, x in ipairs(sim.list.rows) do
    if x._shown and x.data.name and x.data.name:find("^Run in") then runRow = x end
    if x._shown and x.data.name and x.data.name:find("^Enemy armor") then armorRow = x end
  end
  assert(runRow and runRow.data.name == "Run in: 2.0 sec", runRow and runRow.data.name)
  assert(armorRow, "armor row")
  runRow.data.onClick(runRow.data)
  assert(Ro.RunIn() == 2.5, "click: +0.5 sec")
  Ro.SetRunIn(2)
  tlines = {}; armorRow.data.tooltip(GameTooltip)
  local simRow
  for _, x in ipairs(sim.list.rows) do if x._shown and x.data.name == "Run 100 fights" then simRow = x end end
  simRow._scripts.OnClick(simRow)
  while FS.Running() do FS.frame._scripts.OnUpdate(FS.frame, 0.016) end
  assert(T.sim.job.line, "real fights")
  for _, x in ipairs(sim.list.rows) do if x._shown and x.data.name == "Simulated DPS" then simRow = x end end
  tlines = {}; simRow.data.tooltip(GameTooltip)
  local tt = table.concat(tlines, "\n")
  assert(tt:find("Damage in an average") and tt:find("Stormstrike"), "per part damage in the tooltip")
  print("sim row (real fights):", simRow.cols[1]._text, "math", T.sim.mathNow)

  ns.db().simStyle = nil; ns.db().simArmor = nil; ns.db().simRunIn = nil
  T.sim = nil; T.SetView("stats")
  print("v0.43 real fight sim tests passed")
end

-- v1.0 design: tags, Help, Settings, combat bar, short help
do
  local F = TheEarthenShrinkFrame
  SlashCmdList.THEEARTHENSHRINK("weapon")
  local best
  for _, r in ipairs(F.pages.weapon.list.rows) do
    if r._shown and r.data.badge then best = r end
  end
  assert(best and not best.tag._shown and best.badge._shown, "best weapon buff row: tick, no BEST box (v1.0.7)")
  assert(F.pages.weapon.chips[2].label._text == "USE THIS", "answer chip")
  assert(F.sub._text ~= "" and F.head._text == "WEAPON BUFFS", "heading and subtitle")
  tlines = {}; ns.UI.HelpTooltip(F.help)
  assert(#tlines > 3, "Help tooltip has text")
  assert(not F.pages.weapon.note._shown, "grey hint line moved into Help")
  -- No word boxes (BEST, SKIP, GOOD, DEPENDS) on any list page (v1.0.7).
  for _, page in ipairs({ "spells", "healing", "totems", "weapon" }) do
    SlashCmdList.THEEARTHENSHRINK(page)
    for _, r in ipairs(F.pages[page].list.rows) do
      assert(not (r._shown and r.tag._shown), page .. " shows a word box: " .. tostring(r.tag._text))
    end
  end
  SlashCmdList.THEEARTHENSHRINK("spells")
  -- Settings page: tick boxes save
  SlashCmdList.THEEARTHENSHRINK("settings")
  assert(ns.UI.IsShowing("settings"))
  assert(ns.db().lastTab == "spells", "Settings is not saved as the last page")
  local c = F.pages.settings.controls
  local sound
  for _, ctl in ipairs(c) do if ctl.label and tostring(ctl.label._text):match("Windfury") then sound = ctl end end
  assert(sound, "Windfury sound tick box")
  local was = ns.db().windfurySound
  sound:SetChecked(not was); sound._scripts.OnClick(sound)
  assert(ns.db().windfurySound == not was, "Windfury sound tick box saves")
  sound:SetChecked(was); sound._scripts.OnClick(sound)
  -- Enemies stepper
  local en = c[#c - 1]
  en:Set(3, true); assert(ns.SpellMath.Enemies() == 3); en:Set(1, true)
  -- Combat: the paused bar shows
  local oldIC = InCombatLockdown
  InCombatLockdown = function() return true end
  ns.UI.Update(); assert(F.combat._shown, "paused bar in combat")
  InCombatLockdown = oldIC
  ns.UI.Update(); assert(not F.combat._shown, "paused bar gone after combat")
  -- Stat Lab: answer in the top bar once something changes
  SlashCmdList.THEEARTHENSHRINK("sim")
  local T = ns.Tabs.simlab
  T.Clear()
  T.add.str = 30; T.Update(T.page)
  print("stat lab answer: " .. T.page.setSummary._text)
  assert(T.answer and T.answer.with > T.answer.now, "30 Strength helps")
  assert(T.page.setSummary._text:match("worth it"), "top bar says worth it")
  T.Clear()
  assert(not T.answer, "no answer with nothing changed")
  print("v1.0 design tests passed")
  -- v1.0.1: top-bar buttons grow to fit their words (8 px per letter here)
  do
    local page = T.page
    local function fakeText(obj, text)
      obj.GetStringWidth = function() return #text * 8 end
    end
    for _, lbl in ipairs(page.rowLabels) do fakeText(lbl, lbl._text) end
    local widths = {}
    for _, group in ipairs(page.rowGroups) do
      for _, b in ipairs(group) do
        local fs = {}; fakeText(fs, b._text)
        b.GetFontString = function() return fs end
        b.SetWidth = function(self, w) widths[self] = w end
      end
    end
    page.fight.GetWidth = function() return 122 end
    T.FitFightRow(page)
    local total = 0
    for _, group in ipairs(page.rowGroups) do
      for _, b in ipairs(group) do
        assert(widths[b] and widths[b] >= #b._text * 8 + 4, "button fits its words: " .. b._text)
        total = total + widths[b]
      end
    end
    print("fit row: On me now = " .. widths[page.buffButtons.with] .. ", all buttons " .. total)
    print("v1.0.1 button fit tests passed")
  end
  -- v1.0.3: Stat Lab starts from your character
  do
    local TMx, S, db = ns.TalentMods, ns.SimMath, ns.db()
    -- 1. Talents not loaded yet (0 points at level 30): read again later.
    local realInfo = GetTalentInfo
    GetTalentInfo = function(tab, i, inspect)
      local a, b, c, d, rank, max = realInfo(tab, i, inspect)
      return a, b, c, d, 0, max
    end
    TMx.Reset()
    local early = TMx.RealPoints() or {}
    local sum = 0
    for _, n in pairs(early) do sum = sum + n end
    assert(sum == 0 and TMx.cache.retryAt, "an empty read is marked to try again")
    GetTalentInfo = realInfo
    assert(TMx.RealPoints() == early, "no new read before 2 sec")
    FAKE_TIME = FAKE_TIME + 3
    local later = TMx.RealPoints() or {}
    sum = 0
    for _, n in pairs(later) do sum = sum + n end
    assert(sum > 0, "talents read again once the game has them")
    assert(not TMx.cache.retryAt, "a good read is kept")
    -- 2. First open after login: everything back to your character.
    db.simStyle, db.simTarget, db.simBuffs, db.simFight = "resto", "boss", "kit", 45
    db.simView, db.simLeftMode = "weights", "buffs"
    db.simTalentPts = { ["Convection"] = 5 }
    db.simFreshStart = nil
    T.freshDone = nil
    T.Update(T.page)
    local want = select(1, S.SpecOf(TMx.RealPoints())) or "resto"
    assert(db.simStyle == want, "Play = your spec (" .. tostring(want) .. "), got " .. tostring(db.simStyle))
    assert(db.simTarget == "same" and db.simBuffs == "with" and db.simFight == 20, "Same level, On me now, 20 sec")
    assert(db.simView == "stats" and db.simLeftMode == "stats", "Stats views")
    assert(not S.AnyTalentChanged(), "tried talents undone")
    -- Only once per login: later picks stay.
    db.simTarget = "boss"; T.Update(T.page)
    assert(db.simTarget == "boss", "fresh start only once")
    -- 3. Setting off: keeps your picks.
    db.simFreshStart = false
    T.freshDone = nil
    db.simBuffs = "gear"; T.Update(T.page)
    assert(db.simBuffs == "gear" and db.simTarget == "boss", "setting off keeps picks")
    db.simFreshStart = nil; db.simTarget = "same"; db.simBuffs = "with"
    -- 4. Kit buffs switched on but Buffs = On me now: grey "saved".
    local styleId = ns.Rotation.Style().id
    local first = ns.BuffMath.KIT[1]
    ns.BuffMath.SetKit(first.id, true, styleId)
    local function colFor(id)
      for _, r in ipairs(T.KitRows(styleId)) do if r.name == first.name then return r.cols[1] end end
    end
    -- v1.0.8: On me now lists the buffs on you instead; Gear only keeps "saved".
    db.simBuffs = "gear"
    assert(colFor() == "saved", "kit buff shows saved with Gear only")
    db.simBuffs = "kit"
    assert(colFor() == "on", "kit buff shows on with Buff kit")
    db.simBuffs = "with"
    T.Update(T.page)
    print("v1.0.3 fresh start tests passed")
  end
end

-- v1.0.2: Shamans below level 60 ---------------------------------------------
do
  local S, B = ns.SimMath, ns.BuffMath
  -- Talent rows: row 2 from level 15 (5 points above + 1), capstone row 7 from 40.
  assert(S.TalentNeedLevel("Mental Dexterity", 99) == 15 and S.TalentNeedLevel("Rage of the Farseer", 99) == 40)
  -- Account perk: points you really have are allowed (only for your own level).
  local oldOwned, oldLevel = ns.Talents.Owned, UnitLevel
  UnitLevel = function(u) return u == "player" and 7 or 5 end
  ns.Talents.Owned = function() return { { name = "Ancestral Knowledge", rank = 3, max = 5 } } end
  local spent, allowed, problems = S.BuildCheck({ ["Ancestral Knowledge"] = 3 }, 7)
  assert(spent == 3 and allowed == 3 and #problems == 0, "legacy points are fine")
  assert(S.PointsAllowed(12) == 3, "another level: the formula only")
  -- Buff kit below 60: a warning; seen buffs are per character; the old
  -- account-wide numbers are not used.
  ns.db().kitSeen = { bom = { flat = { ap = 185 }, pct = {} } }
  ns.db().kitSeenBy = nil
  local _, _, seen, how = B.KitValues(B.KIT_BY_ID.bom)
  assert(not seen and how == "web" and B.KitLevelWarning(), "level 7: no level 60 numbers from the main")
  B.NoteSeen({ name = "Battle Shout", flat = { ap = 35 }, pct = {} })
  local fl, _, seen2 = B.KitValues(B.KIT_BY_ID.shout)
  assert(seen2 and fl.ap == 35, "seen on this character")
  UnitLevel = function(u) return u == "player" and 60 or 58 end
  assert(not B.KitLevelWarning() and select(3, B.KitValues(B.KIT_BY_ID.bom)), "level 60 keeps the old numbers")
  UnitLevel, ns.Talents.Owned = oldLevel, oldOwned
  print("low level tests passed")
  -- v1.0.4: the camp buff (Camp Benefits), text as Angel's game exported it
  do
    local B = ns.BuffMath
    local T = ns.Tabs.simlab
    local oldLevel, oldAuras, oldTT = UnitLevel, C_UnitAuras, C_TooltipInfo.GetUnitAura
    UnitLevel = function() return 56 end
    local CAMP = "Gained the following camp benefits:\r\n\r\nEnchanted Lute: Armor increased by 260, all attributes increased by 12, and all resistances increased by 16.\r\n\r\nFirst Aid Kit: Stamina increased by 45.\r\n\r\nCamp Chair: Critical strike chance with all spells and attacks increased by 2%.\r\n\r\n"
    C_UnitAuras = { GetAuraDataByIndex = function(u, i)
      if i == 1 then return { name = "Camp Benefits", spellId = 1229741, duration = 7200, expirationTime = 0 } end
    end }
    C_TooltipInfo.GetUnitAura = function(u, i)
      return { lines = { { leftText = "Camp Benefits" }, { leftText = CAMP }, { leftText = "2 hours remaining" } } }
    end
    local list = B.Read()
    local b = list[1]
    assert(b and b.stats, "camp buff has stats")
    assert(b.flat.str == 12 and b.flat.agi == 12 and b.flat.int == 12 and b.flat.spi == 12 and b.flat.sta == 57, "lute all stats + kit stamina")
    assert(b.flat.crit == 2, "camp chair crit")
    assert(#b.camp == 3 and b.camp[1].name == "Enchanted Lute" and b.camp[3].name == "Camp Chair", "3 pieces in order")
    assert(b.camp[2].flat.sta == 45 and not b.camp[2].flat.str, "first aid kit piece alone")
    for _, pc in ipairs(b.camp) do print("camp piece: " .. pc.name .. " = " .. B.Describe(pc)) end
    -- seen numbers saved per piece, and used by the kit (white)
    local f, pc, seen = B.KitValues(B.KIT_BY_ID.camplute)
    assert(seen and f.str == 12, "lute seen in game")
    local f2, _, seen2 = B.KitValues(B.KIT_BY_ID.campcandle)
    assert(not seen2 and f2.int == 25, "candle web value at 56")
    -- other wordings we expect for pieces not seen yet
    local fl, pp = B.ParseText("Fish Bowl: All stats increased by 8%.")
    assert(pp.str == 8 and pp.spi == 8, "fish bowl %")
    fl = B.ParseText("Lodestone: Melee attack power increased by 90.")
    assert(fl.ap == 90, "lodestone ap")
    fl = B.ParseText("Mana Well: Regenerate 29 mana every 5 sec.")
    assert(fl.mp5 == 29, "mana well mp5")
    -- kit: piece switched on adds; its class buff switched on replaces it
    local style = ns.Rotation.Style().id
    B.KitPreset("clear", style)
    B.SetKit("campfish", true, style)
    local p = { str = 100, agi = 50, int = 80, spi = 60 }
    local add, used = B.KitAdd(p, style)
    assert(math.abs(add.str - 8) < 0.01, "fish bowl 8% of 100 str")
    B.SetKit("bok", true, style)
    add, used = B.KitAdd(p, style)
    assert(math.abs(add.str - 10) < 0.01, "kings replaces fish bowl")
    local rep
    for _, u in ipairs(used) do if u.entry.id == "campfish" then rep = u.replacedBy end end
    assert(rep and rep.id == "bok", "fish bowl says replaced by kings")
    -- Mana Well: mp5 reaches fight regen
    local q = ns.SimMath.Apply({ level = 56, mana = 1000, regenBase = 10, regenCasting = 2, spi = 100, int = 100 }, { mp5 = 29 })
    assert(q.mp5Add == 29, "mp5 kept")
    -- Stat Lab rows still build with the camp group
    ns.db().simBuffs = "kit"   -- v1.0.8: On me now lists the buffs on you instead
    local rows = T.KitRows(style)
    ns.db().simBuffs = "with"
    local saw = false
    for _, r in ipairs(rows) do if r.name == "Fish Bowl" then saw = r.sub end end
    assert(saw == "replaced by Blessing of Kings", "row shows replaced: " .. tostring(saw))
    T.Update(T.page)
    UnitLevel, C_UnitAuras, C_TooltipInfo.GetUnitAura = oldLevel, oldAuras, oldTT
    print("v1.0.4 camp buff tests passed")
  end
  -- v1.0.8: On me now lists the buffs on you (Kings, Might of Stormwind,
  -- the campfire) in the left box; armor flag when your number is far off.
  do
    local B = ns.BuffMath
    local T = ns.Tabs.simlab
    local db = ns.db()
    local oldLevel, oldAuras, oldTT, oldFac = UnitLevel, C_UnitAuras, C_TooltipInfo.GetUnitAura, UnitFactionGroup
    UnitLevel = function() return 56 end
    UnitFactionGroup = function() return "Alliance", "Alliance" end
    local AURAS = {
      { a = { name = "Blessing of Kings", spellId = 20217, icon = 1 }, text = "Increases total stats by 10%." },
      { a = { name = "Might of Stormwind", spellId = 460940, icon = 2 }, text = "Maximum health increased by 300, attack and casting speed increased by 15%, and restores 10 mana every 5 seconds." },
      { a = { name = "Camp Benefits", spellId = 1229741, icon = 3 }, text = "Gained the following camp benefits:\r\n\r\nFish Bowl: All stats increased by 8%.\r\n\r\nCamp Chair: Critical strike chance with all spells and attacks increased by 2%.\r\n" },
      { a = { name = "Well Fed", spellId = 1, icon = 4 }, text = "Increases spell damage by up to 22 and Spirit by 6 for 15 min." },
      { a = { name = "Water Shield", spellId = 2, icon = 5 }, text = "Restores mana when hit." },
    }
    C_UnitAuras = { GetAuraDataByIndex = function(u, i) return AURAS[i] and AURAS[i].a end }
    C_TooltipInfo.GetUnitAura = function(u, i) return { lines = { { leftText = AURAS[i].a.name }, { leftText = AURAS[i].text } } } end
    local list = B.Read()
    local onMe, extras = B.OnMe(list)
    assert(onMe.bok and onMe.bok.pct.str == 10, "kings found, 10%")
    assert(onMe.mightsw and onMe.mightsw.flat.mp5 == 10 and onMe.mightsw.flat.haste == 15 and onMe.mightsw.flat.hp == 300, "might of stormwind read")
    assert(onMe.campfish and onMe.campchair, "camp pieces found")
    assert(#extras == 1 and extras[1].name == "Well Fed", "sp food is an extra")
    db.simBuffs = "with"
    local rows, count = T.OnMeRows(ns.Rotation.Style().id)
    assert(count == 5, "5 buffs listed, got " .. tostring(count))
    local names = {}
    for _, r in ipairs(rows) do if r.name then names[r.name] = r end end
    assert(names["Blessing of Kings"] and names["Might of Stormwind"] and names["Fish Bowl"] and names["Well Fed"], "rows present")
    assert(not names["Water Shield"], "no-stat buff not listed")
    assert(names["Blessing of Kings"].cols[1] == "on me", "on me column")
    print("on me: Might of Stormwind = " .. names["Might of Stormwind"].sub)
    -- Clicking On me now shows the Buffs box.
    db.simLeftMode = "stats"
    T.SetBuffs("with")
    assert(db.simLeftMode == "buffs", "on me now opens buffs box")
    -- Horde city buff hidden for an Alliance character in the kit list.
    db.simBuffs = "kit"
    local seenWar, seenMight = false, false
    for _, r in ipairs(T.KitRows(ns.Rotation.Style().id)) do
      if r.name == "Warchief's Blessing" then seenWar = true end
      if r.name == "Might of Stormwind" then seenMight = true end
    end
    assert(seenMight and not seenWar, "faction filter")
    db.simBuffs = "with"
    -- Armor: default follows your level, a far-off number is flagged.
    local Ro = ns.Rotation
    local d10 = Ro.AutoArmorCut({ level = 10, target = "same" })
    local d56 = Ro.AutoArmorCut({ level = 56, target = "same" })
    assert(d10 > 28 and d10 < 30 and d56 > 39 and d56 < 40, "armor follows level")
    local q = { level = 56, target = "same" }
    assert(Ro.ArmorFlag(q) == nil, "auto: no flag")
    assert(Ro.NextArmorCut(q) == 40, "first click near default")
    Ro.SetArmorCut(40, "same")
    assert(Ro.ArmorFlag(q) == "changed", "40 is close")
    Ro.SetArmorCut(5, "same")
    local kind, a, def = Ro.ArmorFlag(q)
    assert(kind == "far" and a == 5, "5% flagged far")
    local ctx = T.ContextText({ mode = "with", used = {} }, q)
    assert(ctx:find("DPS may be wrong", 1, true), "note warns: " .. ctx)
    -- full round of clicks comes back to auto
    Ro.SetArmorCut(nil, "same")
    local v, n = Ro.NextArmorCut(q), 0
    while v and n < 30 do Ro.SetArmorCut(v, "same"); v = Ro.NextArmorCut(q); n = n + 1 end
    assert(v == nil and n == 13, "round trip back to auto after 13 clicks, got " .. n)
    Ro.SetArmorCut(nil, "same")
    T.Update(T.page)
    UnitLevel, C_UnitAuras, C_TooltipInfo.GetUnitAura, UnitFactionGroup = oldLevel, oldAuras, oldTT, oldFac
    print("v1.0.8 on me now + armor flag tests passed")
  end
end
