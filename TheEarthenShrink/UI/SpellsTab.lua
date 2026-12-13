-- The Earthen Shrink: Spell Efficiency tab
--
-- Every damage spell, every rank: mana cost, % of your mana bar, damage,
-- damage per mana and DPS. The bar next to "Per Mana" is coloured by school.
-- DPS = damage per second if you cast it every time it's ready, so cooldowns
-- (shocks 6 sec, Stormstrike 8 sec) and damage over time count
-- (see SpellMath.RepeatTime).
-- Burst = damage per second of YOUR time: damage ÷ the seconds it takes you
-- (cast time, or the 1.5 sec global cooldown). This is where Stormstrike
-- shines: it's instant and your weapon keeps swinging.
-- Stormstrike's numbers include its +20% on your next Earth Shock
-- (SpellMath.StrikeBonus). The Earth Shock rows don't, so it's counted once.
-- "Best per mana" only counts ranks you'd really cast: a rank needs at least
-- half the DPS of that spell's top rank (so Lightning Bolt Rank 1 is shown
-- but never picked). If two ranks are within 3% per mana, the one that does
-- more damage per cast wins (Flame Shock R4 over R3).
-- "Never worth casting" (red): another rank you know does at least as much
-- per cast, as much per mana (3% rule) and is just as quick, so this rank
-- has no upside left (Math/RankCheck.lua).
-- Enemies button: Fire Nova, Magma Totem and Chain Lightning hit more than
-- one enemy. Click it to set how many, and their Damage, Per Mana and DPS
-- become the total for all of them (SpellMath.ApplyEnemies). With 2 or
-- more enemies they can also be picked as "best".

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.spells = T
local f = function(...) return ns.fmt(...) end

T.sortByDpm = false     -- false = grouped by spell, true = one list sorted by damage per mana
T.showFuture = false    -- also show ranks above your level (greyed out)

local SCHOOL_COLOR = {
    Nature = { 0.35, 0.6, 1 }, Fire = { 1, 0.45, 0.1 }, Frost = { 0.4, 0.85, 1 }, Physical = { 0.85, 0.85, 0.85 },
}
local DIM = { 0.45, 0.45, 0.45 }

local COLS = {
    { title = "Level", width = 34 },
    { title = "Mana", width = 42 },
    { title = "% Mana", width = 48 },
    { title = "Damage", width = 52 },
    { title = "Per Mana", width = 56 },
    { title = "DPS", width = 46, tip = { "DPS",
        "Damage per second if this was the ONLY thing you pressed, every time it's ready.",
        "Spells with a cooldown look low here (Stormstrike 8 sec, shocks 6 sec), because you'd be waiting the rest of the time.",
        "In a real fight you fill that waiting time with other spells, so look at Burst too." } },
    { title = "Burst", width = 46, tip = { "Burst",
        "Damage per second of YOUR time: damage ÷ the seconds it takes you (its cast time, or the 1.5 sec global cooldown).",
        "Higher = more damage for the time you spend pressing it.",
        "Instant attacks like Stormstrike don't stop your weapon swings, so their time is extra cheap." } },
}

-- Which calc to use for each kind of spell.
local function calc1(spell, rank, p)
    if spell.kind == "spell" then return ns.SpellMath.Calc(spell, rank, p) end
    if spell.key == "MT" then return ns.TotemMath.MagmaCalc(spell, rank, p) end
    if spell.kind == "shield" then return ns.SpellMath.CalcShield(spell, rank, p) end
    if spell.kind == "strike" then
        local c = ns.SpellMath.CalcStrike(spell, rank, p)
        if not c then return nil end
        -- Add its +20% on your next Earth Shock, so the row shows what
        -- pressing Stormstrike is really worth.
        c.strikeOnly = c.expected
        c.bonus = ns.SpellMath.StrikeBonus(rank, p)
        if c.bonus then
            c.expected = c.strikeOnly + c.bonus.value
            c.dpm = c.expected / c.mana
            c.dps = c.expected / c.every
            c.dpsCasting = c.expected / c.time
        end
        return c
    end
end

-- Spells that hit many enemies get the enemies from the button.
local function calc(spell, rank, p)
    return ns.SpellMath.ApplyEnemies(spell, rank, calc1(spell, rank, p), ns.SpellMath.Enemies())
end

-- Fire Nova, Magma Totem and Chain Lightning (their numbers change with enemies).
local function multiTarget(spell) return spell.aoe or spell.key == "MT" or spell.key == "CL" end

-- The page's Help button (UI/Window.lua).
T.HELP = {
    "Every damage spell and rank you know, and how much damage each gives for your mana.",
    "",
    "Tick and green = the most damage for your mana. Grey = much weaker than your top rank. Red = another rank you know does at least as well on every count. Hover a row for the numbers and decide for yourself.",
    "Per Mana = damage for each point of mana. DPS = damage per second if it was the only thing you pressed. Burst = damage per second of your own time.",
    "",
    "Enemies: how many enemies Fire Nova, Magma Totem and Chain Lightning hit.",
    "Click a spell's name to fold up its ranks. Hover any row to see the math.",
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width, 2)
    page.list = W.List(page, width, 330, COLS, 5)
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("Spell")

    page.note = W.Text(page, "GameFontDisableSmall", nil, "LEFT")
    page.note:SetPoint("BOTTOMLEFT", 0, 4)
    page.note:SetPoint("RIGHT", -530, 0)
    W.OneLine(page.note)
    page.note:SetText("Tick = best per mana. Red = another rank does as well.")

    -- How many enemies Fire Nova, Magma Totem and Chain Lightning hit.
    page.enemies = W.Button(page, "Enemies: 1", 92)
    page.enemies:SetPoint("BOTTOMRIGHT", -432, 0)
    page.enemies:SetScript("OnClick", function()
        local n = ns.SpellMath.Enemies()
        ns.SpellMath.SetEnemies(n >= ns.SpellMath.MAX_ENEMIES and 1 or n + 1)
        T.Update(page)
    end)
    page.enemies:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Enemies in the fight", 1, 1, 1)
        GameTooltip:AddLine("Click to go 1, 2, 3, 4, 5. Fire Nova, Magma Totem and Chain Lightning then show the damage, per mana and DPS for all the enemies they hit together.", 1, 0.82, 0, true)
        GameTooltip:AddLine("Also in Settings.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    page.enemies:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Folds or opens every spell at once.
    page.fold = W.Button(page, "Collapse all", 110)
    page.fold:SetPoint("BOTTOMRIGHT", -316, 0)
    page.fold:SetScript("OnClick", function()
        local groups = page.groups or {}
        W.FoldAll("spells", groups, W.AnyOpen("spells", groups))
        T.Update(page)
    end)

    page.sort = W.Button(page, "Sort: by spell", 150)
    page.sort:SetPoint("BOTTOMRIGHT", -158, 0)
    page.sort:SetScript("OnClick", function()
        T.sortByDpm = not T.sortByDpm
        T.Update(page)
    end)
    page.future = W.Button(page, "Show higher ranks", 150)
    page.future:SetPoint("BOTTOMRIGHT", 0, 0)
    page.future:SetScript("OnClick", function()
        T.showFuture = not T.showFuture
        T.Update(page)
    end)
end

local function extraSub(e, refDmg)
    local c = e.c
    if not c then return "" end
    if multiTarget(e.spell) and c.enemies and c.enemies > 1 then
        return (" · |cffffd100%d enemies (hits %d)|r"):format(c.enemies, c.hits or c.enemies)
    elseif e.spell.key == "FN" then
        -- Compared per enemy with your best one-target spell.
        local n = ns.TotemMath.FireNovaBreakpoint(c.single or c, refDmg)
        return n and (" · |cffffd100worth it at " .. n .. "+ enemies|r") or ""
    elseif e.spell.kind == "shield" then
        return (" · %d balls per cast · DPS: mob hits every %ss"):format(c.charges, f(c.swing, 1))
    elseif e.spell.kind == "strike" then
        return c.bonus and " · weapon hit + Earth Shock bonus" or " · weapon hit"
    end
    return ""
end

local function makeRow(e, p, best, maxDpm, refDmg)
    local spell, rank, c = e.spell, e.rank, e.c
    local never = e.never and not e.locked
    local dim = e.locked or (c and not c.useful) or never
    local sub = ("Rank %d · %s"):format(rank.rank, rank.cast and rank.cast > 0 and (f(rank.cast, 1) .. " sec cast") or "instant")
    if e.locked then sub = sub .. " · not yet"
    elseif never then sub = sub .. " · " .. ns.RankCheck.Label(e)
    elseif c and not c.useful then sub = sub .. " · low rank" end
    if c and c.every and c.every > c.time + 0.05 and spell.kind ~= "shield" then sub = sub .. (" · every %s sec"):format(f(c.every)) end
    if rank.levelSource == "guess" then sub = sub .. " · usual level" end
    if not c then sub = sub .. " · couldn't read tooltip" end
    sub = sub .. extraSub(e, refDmg)
    local isBest = e == best
    local grey = dim and DIM or nil
    return {
        icon = rank.icon, badge = isBest, dim = dim,
        name = spell.name, nameColor = dim and DIM or (isBest and W.GREEN or nil),
        sub = sub,
        cols = {
            tostring(rank.level or "?"),
            rank.mana and f(rank.mana) or "?",
            c and c.manaPct and (f(c.manaPct, 1) .. "%") or "?",
            c and f(c.expected) or "?",
            c and f(c.dpm, 2) or "?",
            c and f(c.dps, 1) or "?",
            -- Lightning Shield has no "your time" number: its damage comes
            -- later, when you get hit.
            c and c.dpsCasting and f(c.dpsCasting, 1) or "-",
        },
        colColors = { grey, grey, grey, grey or W.WHITE, isBest and W.GREEN or grey or W.WHITE, grey or W.WHITE, grey or W.WHITE },
        meter = c and maxDpm > 0 and c.dpm / maxDpm or nil,
        meterColor = dim and DIM or SCHOOL_COLOR[spell.school or "Physical"],
        tooltip = function(tt)
            tt:AddDoubleLine(spell.name, "Rank " .. rank.rank, 1, 1, 1, 0.6, 0.6, 0.6)
            tt:AddDoubleLine((rank.mana and f(rank.mana) or "?") .. " Mana",
                rank.cast and rank.cast > 0 and (f(rank.cast, 1) .. " sec cast") or "Instant", 1, 1, 1, 1, 1, 1)
            if rank.desc then tt:AddLine(rank.desc, 1, 0.82, 0, true) end
            tt:AddLine(" ")
            if c and c.totemCalc then
                W.AddMath(tt, ns.TotemMath.MagmaLines(c))
            elseif c and spell.kind == "spell" then
                W.AddMath(tt, ns.SpellMath.Explain(spell, rank, c))
            elseif c and spell.kind == "shield" then
                local L = {
                    { "Damage per ball", f(c.perCharge, 1) },
                    ("One cast = %d balls. %d × %s = %s damage at most"):format(c.charges, c.charges, f(c.perCharge, 1), f(c.expected)),
                    ("%s ÷ %s mana = %s damage per mana (only if all %d balls go off)"):format(f(c.expected, 1), f(c.mana), f(c.dpm, 2), c.charges),
                    "Recasting with balls left only tops you up to 3, for the full mana.",
                    " ",
                }
                for _, l in ipairs(ns.SpellMath.ShieldSwingLines(c)) do L[#L + 1] = l end
                L[#L + 1] = ("The DPS column uses one hit every %s sec. Change it in Settings."):format(f(c.swing, 1))
                L[#L + 1] = " "
                L[#L + 1] = "The buff lasts 10 min, so it's best when you have spare mana, or time to get mana back before the next fight."
                W.AddMath(tt, L)
            elseif c and spell.kind == "strike" then
                local lines = {
                    ("%s%% weapon damage (%s)"):format(f(c.pct * 100), c.pctFromGame and "from the tooltip" or "standard value"),
                    ("Weapon %s avg + %s attack power ÷ 14 × %s sec (normalized speed for your weapon kind, game files) = %s"):format(
                        f(c.weaponAvg, 1), f(c.ap), f(c.normSpeed or c.speed, 1), f(c.apPart, 1)),
                    { "Normal hit", f(c.normal, 1) },
                    { "Crit hit (+100%)", f(c.crit, 1) },
                    ("Average with your %s%% melee crit: %s × %s = %s"):format(
                        f(c.critChance, 2), f(c.normal, 1), f(c.critMult, 3), f(c.strikeOnly, 1)),
                    "Misses and dodges aren't taken off here (the Stat Lab does that).",
                    { "Stormstrike hit", f(c.strikeOnly, 1) },
                }
                local G = ns.SpellMath
                if c.bonus then
                    local b = c.bonus
                    lines[#lines + 1] = { ("+%s%% on your next Earth Shock"):format(f(b.pct * 100)), "+" .. f(b.value, 1) }
                    lines[#lines + 1] = ("Your Earth Shock (Rank %d) does %s on average. %s%% of that = %s%s"):format(
                        b.shockRank, f(b.shock, 1), f(b.pct * 100), f(b.value, 1), b.fromGame and "" or " (tooltip didn't say the %)")
                    lines[#lines + 1] = "The bonus lasts 12 sec and shocks are ready every 6 sec, so there's always time for one. The Earth Shock row doesn't include it, so it's only counted once."
                    lines[#lines + 1] = { "Worth per Stormstrike", f(c.expected, 1) }
                else
                    lines[#lines + 1] = "Its bonus to your next Lightning Bolt, Chain Lightning or Earth Shock isn't added: no Earth Shock rank found."
                end
                lines[#lines + 1] = ("%s ÷ %s mana = %s damage per mana"):format(f(c.expected, 1), f(c.mana), f(c.dpm, 2))
                lines[#lines + 1] = G.RepeatReason(spell, c)
                lines[#lines + 1] = ("DPS: %s ÷ %s sec = %s"):format(f(c.expected, 1), G.Secs(c.every), f(c.dps, 1))
                lines[#lines + 1] = ("Burst: %s ÷ %s sec of your time = %s"):format(f(c.expected, 1), G.Secs(c.time), f(c.dpsCasting, 1))
                if c.every > c.time + 0.05 then
                    lines[#lines + 1] = ("It only takes %s sec of your time. Your normal swings keep going, and the other %s sec are free for other spells."):format(
                        G.Secs(c.time), G.Secs(c.every - c.time))
                end
                W.AddMath(tt, lines)
                tt:AddLine(" ")
                tt:AddLine("Press it every time it's ready while the target is in range. Nothing else does as much damage for your time and mana.", 0.12, 1, 0, true)
            end
            if c then
                tt:AddLine(" ")
                tt:AddDoubleLine("% of your mana", f(c.manaPct or 0, 1) .. "%", 1, 0.82, 0, 1, 1, 1)
                if c.mana > 0 and p.mana then
                    tt:AddDoubleLine("Casts per full mana bar", f(math.floor(p.mana / c.mana)), 1, 0.82, 0, 1, 1, 1)
                    tt:AddDoubleLine("Damage per full mana bar", f(math.floor(p.mana / c.mana) * c.expected), 1, 0.82, 0, 0.12, 1, 0)
                end
                if never then
                    tt:AddLine(" ")
                    W.AddMath(tt, ns.RankCheck.Lines(e, { value = "Damage per cast", perMana = "Damage per mana" }))
                elseif not c.useful and not e.locked then
                    tt:AddLine(" ")
                    tt:AddLine("Low rank: less than half the DPS of your top rank, so it's not picked as best.", 0.6, 0.6, 0.6, true)
                end
            else
                tt:AddLine("The addon couldn't read this rank's numbers from the game.", 1, 0.3, 0.2, true)
            end
            W.AddNote(tt, "Base damage, mana and cast time come from the game's tooltips. Spell power share comes from the game files; hit and crit use the standard rules.")
        end,
    }
end

function T.Update(page)
    page.sort:SetText(T.sortByDpm and "Sort: per mana" or "Sort: by spell")
    page.future:SetText(T.showFuture and "Hide higher ranks" or "Show higher ranks")

    local p = ns.Profile.Player()
    local enemies = ns.SpellMath.Enemies()
    page.enemies:SetText("Enemies: " .. enemies)
    -- With 2+ enemies, spells that hit many can be picked as best too.
    local function pickable(e)
        if e.spell.kind ~= "spell" and e.spell.key ~= "MT" then return false end
        if e.spell.aoe or e.spell.key == "MT" then return enemies > 1 end
        return true
    end
    local entries = {}
    for _, spell in ipairs(ns.RANKS) do
        if spell.kind == "spell" or spell.kind == "shield" or spell.kind == "strike" or spell.key == "MT" then
            for _, rank in ipairs(ns.SpellData.Ranks(spell.key)) do
                local locked = rank.level and rank.level > p.level
                if T.showFuture or not locked then
                    entries[#entries + 1] = { spell = spell, rank = rank, c = calc(spell, rank, p), locked = locked }
                end
            end
        end
    end
    ns.SpellMath.MarkUseful(entries, "dps")
    -- Ranks with no upside left. Stormstrike has one rank; Lightning Shield
    -- counts its 3 balls as "per cast".
    ns.RankCheck.Mark(entries, function(e)
        if e.c then return e.c.expected, e.c.dpm, e.c.time or ns.SpellMath.RULES.gcd end
    end, ns.RankCheck.SpellFisher(p))

    local maxDpm, best, bestDps = 0, nil, nil
    for _, e in ipairs(entries) do
        local c = e.c
        if c and not e.locked then
            maxDpm = math.max(maxDpm, c.dpm)
            -- Lightning Shield depends on hits, so it's never picked. Fire
            -- Nova and Magma Totem only with 2+ enemies (see pickable).
            local plain = pickable(e)
            if plain and (not bestDps or c.dps > bestDps.c.dps) then bestDps = e end
        end
    end
    best = ns.SpellMath.PickBestPerMana(entries, "dpm", function(e)
        return not e.locked and pickable(e)
    end)
    -- Fire Nova's "worth it at N enemies" compares with your best
    -- one-enemy spell, whatever the button says.
    local refDmg = ns.SpellMath.BestDamageRef(p)

    page.chips[1]:Set("Max mana", f(p.mana))
    page.chips[2]:Set("Best damage per mana", best and (best.spell.name .. " R" .. best.rank.rank .. ": " .. f(best.c.dpm, 2)) or "-",
        best and W.GREEN or nil)
    page.chips[3]:Set("Highest DPS", bestDps and (bestDps.spell.name .. " R" .. bestDps.rank.rank .. ": " .. f(bestDps.c.dps, 1)) or "-")

    local rows = {}
    if #entries == 0 then
        rows[1] = { header = "Reading your spells from the game, one moment..." }
    elseif T.sortByDpm then
        table.sort(entries, function(a, b)
            return (a.c and a.c.dpm or -1) > (b.c and b.c.dpm or -1)
        end)
        rows[1] = { header = "All damage spells, most damage per mana first" }
        for _, e in ipairs(entries) do rows[#rows + 1] = makeRow(e, p, best, maxDpm, refDmg) end
    else
        -- One group per spell. Click a spell's title to fold its ranks away.
        local groups, byKey = {}, {}
        for _, e in ipairs(entries) do
            local g = byKey[e.spell.key]
            if not g then
                g = { key = e.spell.key, name = e.spell.name, icon = e.rank.icon, rows = {} }
                byKey[e.spell.key] = g
                groups[#groups + 1] = g
            end
            g.rows[#g.rows + 1] = makeRow(e, p, best, maxDpm, refDmg)
            if e == best then g.best = true end
        end
        page.groups = groups
        rows = W.FoldedRows("spells", groups, function() T.Update(page) end)
    end
    page.fold:SetShown(not T.sortByDpm and #entries > 0)
    page.fold:SetText(W.AnyOpen("spells", page.groups or {}) and "Collapse all" or "Expand all")
    page.list:SetRows(rows)
end
