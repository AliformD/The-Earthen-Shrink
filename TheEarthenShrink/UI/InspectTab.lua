-- The Earthen Shrink: Inspect tab
--
-- Target another player, press Inspect, and see which Shaman weapon buff is
-- best for them, based on the gear they're wearing. "Post to chat" puts a
-- short summary with the formula in your chat box.
--
-- Not a Shaman? Then there are no weapon buff numbers.
-- Instead: totems that help their class, buffs they can give you, their
-- stats from gear, and an "Ask for buffs" button that whispers them.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.inspect = T
local f = function(...) return ns.fmt(...) end

-- The page's Help button (UI/Window.lua).
T.HELP = {
    "Target a player and press Inspect target.",
    "",
    "A Shaman: their best weapon buff, worked out from their gear, level and talents.",
    "Any other class: which of your totems help them most, and buffs to ask for.",
    "",
    "Their stats are worked out from their gear and level, because the game only tells an addon your own stats. Talents are theirs, not yours.",
    "Post to chat puts the answer in your chat box.",
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width, 2)
    page.list = W.List(page, width, 300, { { title = "Rank", width = 60 }, { title = "+DPS", width = 70 } }, 2)
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("Buff")

    page.status = W.Text(page, "GameFontHighlightSmall", nil, "LEFT")
    page.status:SetPoint("TOPLEFT", page.list.frame, "BOTTOMLEFT", 0, -6)
    page.status:SetPoint("RIGHT", 0, 0)

    page.note = W.Text(page, "GameFontDisableSmall", nil, "LEFT")
    page.note:SetPoint("BOTTOMLEFT", 0, 4)
    page.note:SetPoint("RIGHT", -320, 0)
    page.note:SetText("Their stats are estimated from their gear and level. Talents: theirs, not yours.")

    page.inspect = W.Button(page, "Inspect target", 150)
    page.inspect:SetPoint("BOTTOMRIGHT", -158, 0)
    page.inspect:SetScript("OnClick", function() ns.Inspect.Start("target") end)

    page.post = W.Button(page, "Post to chat", 150)
    page.post:SetPoint("BOTTOMRIGHT", 0, 0)
    page.post:SetScript("OnClick", function()
        if page.askMode then
            T.SendAsk(page)
        elseif page.message then
            ns.Chat.OpenInChatBox(page.message)
        end
    end)
end

function T.Update(page)
    page.status:SetText(ns.Inspect.status or "")
    local p = ns.Inspect.profile
    if not p then
        page.chips[1]:Set("Player", "-")
        page.chips[2]:Set("Best weapon buff", "-")
        page.chips[3]:Set("Main hand", "-")
        page.list:SetRows({ { header = "Target a player and press Inspect target" } })
        page.message = nil
        page.askMode = nil
        page.post:SetText("Post to chat")
        page.post:Disable()
        return
    end
    if not p.isShaman then return T.UpdateOther(page, p) end
    page.askMode = nil
    page.post:SetText("Post to chat")
    page.note:SetText("Their stats are estimated from their gear and level. Talents: theirs, not yours.")
    local list = ns.ImbueMath.Compare(p)
    local best = list[1]
    local specName = p.specTree and (" · " .. p.specTree) or ""
    page.chips[1]:Set("Player", ("%s (%d)%s"):format(p.name or "?", p.level or 0, specName))
    page.chips[2]:Set("Best weapon buff", best and best.calc and (best.name:gsub(" Weapon", "") .. " +" .. f(best.calc.dps, 1) .. " DPS") or "-",
        best and best.calc and W.GREEN or nil)
    local w = p.weapon
    page.chips[3]:Set("Main hand", w and w.min and (f(w.min) .. "-" .. f(w.max) .. " @ " .. f(w.speed or 0, 2)) or "no weapon")

    local rows = {}
    -- Their spec and their whole mix as that spec (not only weapon buffs).
    for _, r in ipairs(T.SpecRows(p)) do rows[#rows + 1] = r end
    local buffRows = ns.ImbueRows(p, list)
    buffRows[1].header = buffRows[1].header .. ", without Strength of Earth"
    for _, r in ipairs(buffRows) do rows[#rows + 1] = r end
    -- The same with Strength of Earth Totem down.
    local listWith, earth = T.EarthList(p)
    for _, r in ipairs(T.EarthRows(list, listWith, earth, p)) do rows[#rows + 1] = r end
    for _, r in ipairs(ns.ProfileRows(p)) do rows[#rows + 1] = r end
    if p.talentsUnknown then
        rows[#rows + 1] = { header = "Couldn't read their talents (or none spent yet): counted as none" }
    end
    rows[#rows + 1] = { header = "Group buffs (other totems, food) aren't counted for inspected players yet" }
    page.list:SetRows(rows)

    page.message = ns.Chat.Build(p, list, listWith)
    if page.message then page.post:Enable() else page.post:Disable() end
end

-- Which spec they are, and their whole mix worked out as that spec
-- (Melee, Caster or Healer), like the Stat Lab total.
-- "it kind of assumes everyone's an enhancement shaman".
function T.SpecRows(p)
    local out = {}
    if not p.isShaman then return out end
    if p.talentsUnknown then
        -- A level 10+ player with zero points reads the same as "couldn't
        -- read" (the game sends zeros before their data has loaded).
        out[#out + 1] = { header = "Spec: unknown (couldn't read their talents, or none spent yet), worked out as Melee" }
        return out
    end
    if not p.spec then
        out[#out + 1] = { header = "Spec: no talent points spent yet, worked out as Melee" }
        return out
    end
    local Ro = ns.Rotation
    local style = Ro.STYLE_BY_ID[p.spec] or Ro.STYLES[1]
    local per = p.treePoints or {}
    local why = p.specByCapstone and ("they have " .. (ns.SimMath.CAPSTONE[p.specTree] or "the capstone"))
        or "most of their points are there"
    out[#out + 1] = { header = ("Spec: %s (%d / %d / %d), %s"):format(p.specTree, per.Elemental or 0, per.Enhancement or 0,
        per.Restoration or 0, why) }
    local ok, res = pcall(Ro.Total, p, { style = style })
    if not ok or not res then return out end
    out[#out + 1] = {
        icon = "Interface\\Icons\\Spell_Nature_Lightning", name = ("Their total as %s"):format(style.name),
        sub = ("%d sec fight, from their gear and talents"):format(res.fight or 20),
        cols = { "", f(res.total, 1) .. " " .. (res.unit or "") }, colColors = { nil, W.GREEN },
        tooltip = function(tt)
            tt:AddLine(("Their whole mix as %s"):format(style.name), 1, 1, 1)
            tt:AddLine("Worked out like the Stat Lab total, with their talents. Their stats are estimated from their gear.", 1, 0.82, 0, true)
            tt:AddLine(" ")
            for _, part in ipairs(res.parts or {}) do
                tt:AddDoubleLine(part.name, f(part.dps, 1), 1, 0.82, 0, 1, 1, 1)
            end
            if res.manaFactor and res.manaFactor < 1 then
                tt:AddLine(("Their mana pays for %s%% of it."):format(f(res.manaFactor * 100)), 1, 0.5, 0, true)
            end
        end,
    }
    return out
end

-- Their weapon buffs with Strength of Earth down. Their attack power is
-- worked out from gear, so it never has the totem in it.
-- Returns the list (like ImbueMath.Compare) and the Strength of Earth info,
-- or nil + nil if Strength of Earth isn't available at their level.
function T.EarthList(p)
    local SU = ns.Setup
    local earth = SU and SU.Earth(p)
    if not earth then return nil, nil end
    local q = SU.WithEarth(p, true, earth)
    local ok, list = pcall(ns.ImbueMath.Compare, q)
    pcall(ns.ImbueMath.Compare, p)   -- put the plain numbers back
    return ok and list or nil, earth
end

-- Rows: "With Strength of Earth" and each buff's DPS with it.
function T.EarthRows(list, listWith, earth, p)
    local out = {}
    if not (listWith and earth) then return out end
    out[#out + 1] = { header = ("With Strength of Earth Totem (+%s Strength = +%s attack power)"):format(f(earth.str), f(earth.ap)) }
    local before = {}
    for _, e in ipairs(list) do if e.calc then before[e.key] = e.calc.dps end end
    local first = listWith[1]
    for i, e in ipairs(listWith) do
        local c = e.calc
        local more = c and before[e.key] and c.dps - before[e.key]
        out[#out + 1] = {
            icon = e.rank and e.rank.icon, name = e.name .. (i == 1 and c and "  |cff1eff00(best)|r" or ""),
            sub = c and (more and ("|cff1eff00+%s DPS|r from the totem"):format(f(more, 1)) or "") or ("|cffff8000" .. (e.reason or "") .. "|r"),
            cols = { "", c and ("+" .. f(c.dps, 1)) or "-" },
            colColors = { nil, i == 1 and c and W.GREEN or W.WHITE },
            meter = c and first and first.calc and first.calc.dps > 0 and math.max(0, c.dps) / first.calc.dps or nil,
            dim = not c,
            tooltip = function(tt)
                tt:AddLine(e.name .. " with Strength of Earth", 1, 1, 1)
                tt:AddLine(("Strength of Earth gives +%s Strength = +%s attack power. Windfury's extra attacks grow with attack power, Rockbiter's bonus doesn't, so the totem helps Windfury a bit more."):format(f(earth.str), f(earth.ap)), 1, 0.82, 0, true)
                if c and more then tt:AddDoubleLine("DPS added with the totem", "+" .. f(c.dps, 1) .. " (" .. (more >= 0 and "+" or "") .. f(more, 1) .. ")", 1, 0.82, 0, 0.12, 1, 0) end
                W.AddNote(tt, "For a Shaman, 1 Strength = 2 attack power. Uses the Strength of Earth rank for their level.")
            end,
        }
    end
    return out
end

---------------------------------------------------------------------------
-- Not a Shaman: totem tips, buffs they can give you, and "Ask for buffs"
---------------------------------------------------------------------------
-- Facts used here:
--   Forever (Blizzard class deep dives, beta notes): Divine Spirit is
--   baseline for every Priest at 30; Blessing of Kings is Protection only;
--   Salvation is no longer a Blessing; Battle Shout, Trueshot Aura, Moonkin
--   Aura, Leader of the Pack, and Grace of Air / Strength of Earth /
--   Windfury / Flametongue Totem are raid wide; Grace of Air works next to
--   Windfury Totem.
--   Windfury Totem procs on Bear Druids; melee expect
--   Windfury from a Shaman; Grace of Air when another Shaman already has
--   Windfury down, and for Agility users like Hunters.
--   The rule behind a tip is shown in its tooltip.
--
-- role: "melee" = only when they look like melee from their gear,
-- "caster" = only when they look like a caster, nil = always.

local CLASS_TIPS = {
    WARRIOR = {
        totems = {
            { "Windfury Totem", "Extra attacks with bonus attack power. The totem melee expect from a Shaman." },
            { "Strength of Earth Totem", "Strength is attack power for a Warrior. Works next to Windfury." },
            { "Grace of Air Totem", "Agility gives crit and dodge. Use it if another Shaman already has Windfury down." },
            { "Healing Stream Totem", "Warriors can't heal themselves (only Victory Rush, 10% after a kill)." },
            { "Frost Resistance Totem", "PvP: helps them resist Mage Frost Nova and slows.", classic = "Frost resistance lets you resist Frost Nova." },
            { "Disease Cleansing Totem", "Warriors can't cure diseases." },
        },
        buffs = {
            { "Battle Shout", "Attack power for the whole raid. They use it anyway: nothing to ask.", passive = true, id = 6673 },
        },
    },
    ROGUE = {
        totems = {
            { "Windfury Totem", "Extra attacks with bonus attack power. The totem melee expect from a Shaman." },
            { "Grace of Air Totem", "Agility gives Rogues attack power and crit. Use it if another Shaman already has Windfury down.", classic = "For Rogues, 1 Agility = 1 attack power." },
            { "Strength of Earth Totem", "Strength gives Rogues attack power too. Works next to Windfury." },
            { "Poison Cleansing Totem", "Rogues can't cure poison." },
            { "Healing Stream Totem", "Rogues can't heal themselves." },
            { "Tremor Totem", "Breaks fear, so they don't run into more mobs." },
        },
        buffs = {},
    },
    HUNTER = {
        totems = {
            { "Grace of Air Totem", "Agility is ranged attack power and crit for a Hunter. Their best totem." },
            { "Mana Spring Totem", "Hunters use mana for their shots and stings." },
            { "Poison Cleansing Totem", "Hunters can't cure poison." },
            { "Healing Stream Totem", "Heals them (and their pet if it's close)." },
        },
        buffs = {
            { "Trueshot Aura", "A talent: attack power for the whole raid. It works on its own: nothing to ask.", passive = true, id = 19506 },
        },
    },
    MAGE = {
        totems = {
            { "Mana Spring Totem", "Mages live on mana. Keep it down for them as much as you can." },
            { "Mana Tide Totem", "A big burst of mana for the group when they run low." },
            { "Healing Stream Totem", "Mages have no heals." },
            { "Poison Cleansing Totem", "Mages can remove curses, but not poison." },
        },
        buffs = {
            { "Arcane Intellect", "More Intellect = more mana (and attack power if you have Mental Dexterity).", alt = { "Arcane Brilliance" }, styles = { enh = true, ele = true, resto = true }, id = 1459 },
        },
    },
    WARLOCK = {
        totems = {
            { "Mana Spring Totem", "Less Life Tap needed, so they stay healthier." },
            { "Healing Stream Totem", "Heals back the health Life Tap costs." },
            { "Poison Cleansing Totem", "Warlocks can't cure poison." },
            { "Tremor Totem", "Breaks fear on them (and on you)." },
        },
        buffs = {
            { "Healthstone", "A stone you can use to heal yourself.", ask = "a Healthstone", item = true },
            { "Soulstone", "Lets you come back to life if you die.", ask = "a Soulstone", item = true },
            { "Unending Breath", "Breathe under water.", id = 5697 },
        },
    },
    PRIEST = {
        totems = {
            { "Mana Spring Totem", "Casters live on mana. Keep it down for them as much as you can." },
            { "Poison Cleansing Totem", "Priests can cure disease, but not poison." },
            { "Tremor Totem", "Breaks fear, sleep and charm. Fear Ward stops only one fear." },
            { "Healing Stream Totem", "Extra healing, more help for Shadow Priests." },
        },
        buffs = {
            { "Power Word: Fortitude", "More Stamina = more health.", alt = { "Prayer of Fortitude" }, styles = { enh = true, ele = true, resto = true }, id = 1243 },
            { "Divine Spirit", "More Spirit = more mana regen. Every Priest gets it at level 30 in Forever.", alt = { "Prayer of Spirit" }, styles = { enh = true, ele = true, resto = true }, minLevel = 30, id = 14752 },
            { "Shadow Protection", "Shadow resistance. Ask for it for shadow-heavy fights.", alt = { "Prayer of Shadow Protection" }, id = 976 },
            { "Fear Ward", "Stops the next fear on you.", id = 6346 },
        },
    },
    PALADIN = {
        totems = {
            { "Windfury Totem", "Extra attacks for a melee Paladin. The totem melee expect from a Shaman.", role = "melee" },
            { "Strength of Earth Totem", "Strength is attack power for a melee Paladin. Works next to Windfury.", role = "melee" },
            { "Mana Spring Totem", "Paladins use mana for everything. Healers need it most." },
            { "Mana Tide Totem", "A big burst of mana for a healing Paladin.", role = "caster" },
            { "Healing Stream Totem", "Extra healing for the group." },
        },
        buffs = {
            { "Blessing of Might", "Attack power. Best for you as Melee.", alt = { "Greater Blessing of Might" }, styles = { enh = true }, blessing = true, id = 19740 },
            { "Blessing of Wisdom", "Mana back every few seconds. Best for you as Caster or Healer.", alt = { "Greater Blessing of Wisdom" }, styles = { ele = true, resto = true }, blessing = true, id = 19742 },
            { "Blessing of Kings", "More of all stats. Only Protection Paladins have it in Forever.", alt = { "Greater Blessing of Kings" }, blessing = true, id = 20217 },
            { "Salvation", "Less threat, for dungeons. In Forever it's not a Blessing, so it stacks with one.", alt = { "Mass Salvation" } },
        },
    },
    DRUID = {
        totems = {
            { "Windfury Totem", "Works on Cat and Bear Druids too. The totem melee expect from a Shaman.", role = "melee" },
            { "Strength of Earth Totem", "Strength is attack power in Cat and Bear form.", role = "melee" },
            { "Grace of Air Totem", "Agility is attack power and crit in Cat form. Use it if another Shaman already has Windfury down.", role = "melee", classic = "In Cat form, 1 Agility = 1 attack power." },
            { "Mana Spring Totem", "Caster and healer Druids live on mana.", role = "caster" },
            { "Mana Tide Totem", "A big burst of mana for a healing Druid.", role = "caster" },
        },
        buffs = {
            { "Mark of the Wild", "More armor, all stats and resistances.", alt = { "Gift of the Wild" }, styles = { enh = true, ele = true, resto = true }, id = 1126 },
            { "Thorns", "Damages enemies that hit you in melee.", id = 467 },
        },
    },
}
T.CLASS_TIPS = CLASS_TIPS

-- Totems you have in your spell book (by name, any rank). Read once per
-- Update. Returns nil if the spell book can't be read (then we show all).
local function knownSpells()
    local out, any = {}, false
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookItemInfo) then return nil end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    for line = 1, (ns.try(C_SpellBook.GetNumSpellBookSkillLines) or 0) do
        local info = ns.try(C_SpellBook.GetSpellBookSkillLineInfo, line)
        if type(info) == "table" and info.itemIndexOffset then
            for i = info.itemIndexOffset + 1, info.itemIndexOffset + (info.numSpellBookItems or 0) do
                local it = ns.try(C_SpellBook.GetSpellBookItemInfo, i, bank)
                if type(it) == "table" and type(it.name) == "string" then
                    out[it.name] = it.spellID or true
                    any = true
                end
            end
        end
    end
    return any and out or nil
end

local function spellIcon(nameOrId)
    if not nameOrId then return nil end
    if C_Spell and C_Spell.GetSpellTexture then return ns.try(C_Spell.GetSpellTexture, nameOrId) end
    return nil
end

-- Melee or caster, from what's on their gear (works for every class
-- without knowing their talent trees).
function T.RoleFromGear(p)
    local g = p.gear or {}
    local melee = (g.str or 0) + (g.agi or 0) + (g.ap or 0) / 2
    local caster = (g.int or 0) + (g.sp or 0) + (g.heal or 0)
    if melee == 0 and caster == 0 then return nil end
    return melee >= caster and "melee" or "caster"
end

-- Names of the buffs on you right now (helpful auras).
local function myBuffNames()
    local have = {}
    local ok, list = pcall(ns.BuffMath and ns.BuffMath.Read or function() return {} end)
    if ok and type(list) == "table" then
        for _, b in ipairs(list) do if b.name then have[b.name] = true end end
    end
    return have
end

local function hasBuff(have, b)
    if have[b[1]] then return true end
    for _, n in ipairs(b.alt or {}) do if have[n] then return true end end
    return false
end

local function joinNames(names)
    if #names == 1 then return names[1] end
    return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

-- The whisper text, e.g. "Hi! Could I get Arcane Intellect please? Thank you!"
function T.AskMessage(names)
    if #names == 0 then return nil end
    return ("Hi! Could I get %s please? Thank you!"):format(joinNames(names))
end

function T.UpdateOther(page, p)
    local tips = CLASS_TIPS[p.classFile or ""] or { totems = {}, buffs = {} }
    local className = p.className or (p.classFile and (p.classFile:sub(1, 1) .. p.classFile:sub(2):lower())) or "player"
    local role = T.RoleFromGear(p)
    local known = knownSpells()
    local have = myBuffNames()
    local style = ns.Rotation and ns.Rotation.Style and ns.Rotation.Style() or { id = "enh", short = "Melee" }

    -- A new player inspected: start with the default ticks again.
    if page.askFor ~= p.name then page.askFor, page.askOff, page.askOn = p.name, {}, {} end

    local rows = {}
    -- Totems
    local roleText = ""
    if p.classFile == "PALADIN" or p.classFile == "DRUID" then
        roleText = role == "caster" and " (looks like a caster or healer from their gear)"
            or role == "melee" and " (looks like melee from their gear)" or ""
    end
    rows[#rows + 1] = { header = ("Totems that help a %s%s"):format(className, roleText) }
    local best, shown, notYet = nil, 0, {}
    for _, t in ipairs(tips.totems) do
        if not t.role or not role or t.role == role then
            local knows = not known or known[t[1]]
            local row = {
                icon = spellIcon(t[1]) or 134400, name = t[1], sub = t[2],
                tooltip = function(tt)
                    tt:AddLine(t[1], 1, 1, 1)
                    tt:AddLine(t[2], 1, 0.82, 0, true)
                    if t[1] == "Windfury Totem" or t[1] == "Grace of Air Totem" then
                        tt:AddLine(" ")
                        tt:AddLine("Both are Air totems, so you can only have one down. Another Shaman already has Windfury down? Then use Grace of Air.", 0.6, 0.6, 0.6, true)
                    end
                    if t.classic then W.AddNote(tt, t.classic) end
                    if not knows then
                        tt:AddLine(" ")
                        tt:AddLine("You haven't learned this totem yet.", 1, 0.5, 0, true)
                    end
                end,
            }
            if knows then
                rows[#rows + 1] = row
                shown = shown + 1
                best = best or t[1]
            else
                row.dim = true
                row.sub = "Not learned yet. " .. t[2]
                notYet[#notYet + 1] = row
            end
        end
    end
    if shown == 0 then
        rows[#rows + 1] = { header = "None of the totems that help them are in your spell book yet" }
    end
    for _, r in ipairs(notYet) do rows[#rows + 1] = r end

    -- Buffs they can give you
    rows[#rows + 1] = { header = "Buffs they can give you", headerRight = "click a buff to tick or untick it" }
    local askNames = {}
    local paladinTicked = false
    for _, b in ipairs(tips.buffs) do
        local mine = not b.item and hasBuff(have, b)
        local tooLow = b.minLevel and (p.level or 0) < b.minLevel
        local helps = b.styles and b.styles[style.id]
        -- One Blessing per Paladin on you: tick only the first one that helps.
        if b.blessing and helps then
            if paladinTicked then helps = false else paladinTicked = true end
        end
        local canAsk = not b.passive and not mine and not tooLow
        local on = false
        if canAsk then
            if page.askOn[b[1]] then on = true
            elseif page.askOff[b[1]] then on = false
            else on = helps and true or false end
        end
        if on then askNames[#askNames + 1] = b.ask or b[1] end
        local status, color
        if b.passive then status, color = "passive", W.GREY
        elseif mine then status, color = "you have it", W.GREEN
        elseif tooLow then status, color = ("needs %d"):format(b.minLevel), W.GREY
        elseif on then status, color = "ask", W.GOLD
        else status, color = "-", W.GREY end
        rows[#rows + 1] = {
            icon = (b.id and spellIcon(b.id)) or spellIcon(b[1]) or 134400, name = b[1], sub = b[2],
            cols = { "", status }, colColors = { nil, color },
            dim = (mine or b.passive or tooLow) and true or false,
            onClick = canAsk and function()
                if on then page.askOff[b[1]], page.askOn[b[1]] = true, nil
                else page.askOn[b[1]], page.askOff[b[1]] = true, nil end
                T.Update(page)
            end or nil,
            tooltip = function(tt)
                tt:AddLine(b[1], 1, 1, 1)
                tt:AddLine(b[2], 1, 0.82, 0, true)
                if b.blessing then W.AddNote(tt, "One Paladin can keep only one Blessing on you, so only one is ticked.") end
                tt:AddLine(" ")
                if b.passive then tt:AddLine("Nothing to ask for.", 0.6, 0.6, 0.6, true)
                elseif mine then tt:AddLine("You already have it.", 0.12, 1, 0, true)
                elseif tooLow then tt:AddLine(("They get it at level %d."):format(b.minLevel), 0.6, 0.6, 0.6, true)
                else tt:AddLine(on and "Ticked: it's in the whisper. Click to take it out." or "Click to add it to the whisper.", 0.6, 0.6, 0.6, true) end
            end,
        }
    end
    if #tips.buffs == 0 then
        rows[#rows + 1] = { header = "Nothing to ask a " .. className .. " for" }
    end

    -- Their stats
    rows[#rows + 1] = { header = "Their stats (from gear)" }
    local g = p.gear or {}
    local function stat(name, v, unit, note)
        rows[#rows + 1] = { icon = "Interface\\Icons\\INV_Misc_Book_09", name = name, sub = note or "",
            cols = { "", v and (v .. (unit or "")) or "-" }, colColors = { nil, v and W.WHITE or W.GREY },
            tooltip = function(tt)
                tt:AddLine(name, 1, 1, 1)
                tt:AddLine(note and "Read straight from the game." or "Added up from the stats written on their items.", 1, 0.82, 0, true)
                tt:AddLine(" ")
                tt:AddLine("Each class turns Strength and Agility into attack power its own way, so this shows only what's on their items.", 0.6, 0.6, 0.6, true)
            end }
    end
    stat("Health", p.health and f(p.health) or nil, nil, "read from the game")
    if p.usesMana then stat("Mana", p.manaRead and p.manaRead > 0 and f(p.manaRead) or nil, nil, "read from the game") end
    local function gearStat(name, key, unit)
        local v = g[key]
        if v and v ~= 0 then stat(name, "+" .. f(v), unit) end
    end
    gearStat("Strength", "str"); gearStat("Agility", "agi"); gearStat("Stamina", "sta")
    gearStat("Intellect", "int"); gearStat("Spirit", "spi")
    gearStat("Attack power", "ap"); gearStat("Spell power", "sp"); gearStat("Healing", "heal")
    gearStat("Crit chance", "crit", "%"); gearStat("Hit chance", "hit", "%")
    rows[#rows + 1] = { header = "Only what's on their items" }
    page.list:SetRows(rows)

    -- Chips
    local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[p.classFile or ""]
    page.chips[1]:Set("Player", ("%s (%d) %s"):format(p.name or "?", p.level or 0, className))
    page.chips[2]:Set("Best totem for them", best or "-", best and W.GREEN or nil)
    local w = p.weapon
    page.chips[3]:Set("Main hand", w and w.min and (f(w.min) .. "-" .. f(w.max) .. " @ " .. f(w.speed or 0, 2)) or "no weapon")

    -- The button: "Ask for buffs" in place of "Post to chat".
    page.askMode = true
    page.askNames = askNames
    page.askTarget = p.realm and p.realm ~= "" and (p.name .. "-" .. p.realm) or p.name
    page.message = nil
    if #askNames > 0 then
        page.post:SetText(("Ask for buffs (%d)"):format(#askNames))
        page.post:Enable()
    else
        page.post:SetText("Nothing to ask")
        page.post:Disable()
    end
    page.note:SetText("Tips only list totems you have learned. Click a buff to tick it, then Ask for buffs whispers them.")
end

-- Whispers the ticked buffs to them right away (one click sends it). If the game won't let an addon send it, the whisper is
-- put in your chat box instead and you press Enter.
function T.SendAsk(page)
    local msg = T.AskMessage(page.askNames or {})
    local who = page.askTarget
    if not msg or not who then return end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    local ok = send and pcall(send, msg, "WHISPER", nil, who)
    if ok then
        ns.say(("asked %s: %s"):format(who, msg))
    else
        ns.Chat.OpenInChatBox("/w " .. who .. " " .. msg)
    end
end
