-- The Earthen Shrink: Inspect tab
--
-- Target another player, press Inspect, and see which Shaman weapon buff is
-- best for them, based on the gear they're wearing. "Post to chat" puts a
-- short summary with the formula in your chat box.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.inspect = T
local f = function(...) return ns.fmt(...) end

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width)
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
        if page.message then ns.Chat.OpenInChatBox(page.message) end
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
        page.post:Disable()
        return
    end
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
    -- The same with Strength of Earth Totem down (Angel, 2026-12-03).
    local listWith, earth = T.EarthList(p)
    for _, r in ipairs(T.EarthRows(list, listWith, earth, p)) do rows[#rows + 1] = r end
    for _, r in ipairs(ns.ProfileRows(p)) do rows[#rows + 1] = r end
    if p.talentsUnknown then
        rows[#rows + 1] = { header = "Couldn't read their talents: counted as none (see the talents row)" }
    end
    rows[#rows + 1] = { header = "Group buffs (other totems, food) aren't counted for inspected players yet" }
    page.list:SetRows(rows)

    page.message = ns.Chat.Build(p, list, listWith)
    if page.message then page.post:Enable() else page.post:Disable() end
end

-- Which spec they are, and their whole mix worked out as that spec
-- (Melee, Caster or Healer), like the Stat Lab total. Angel (2026-12-05):
-- "it kind of assumes everyone's an enhancement shaman".
function T.SpecRows(p)
    local out = {}
    if not p.isShaman then return out end
    if p.talentsUnknown or not p.spec then
        out[#out + 1] = { header = "Spec: unknown (couldn't read their talents), worked out as Melee" }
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
                W.AddNote(tt, "1 Strength = 2 attack power is the Classic rule for Shamans, not tested in Forever yet. Uses the Strength of Earth rank for their level.")
            end,
        }
    end
    return out
end
