-- The Earthen Shrink: every Shaman talent, as WoW Forever shows it
--
-- Made from Angel's own game with /es export (2026-11-29, game version
-- 1.60.1 build 71139). For each talent: which tree, how many points it
-- can have, and the game's text for EVERY rank (rank 1, rank 2, ...).
--
-- Why this file exists: when you ask the game for a talent's text, it
-- usually gives the rank 1 text, not the text for the points you have
-- (Elemental Weapons 3/3 says "7%", but 3 points is 20%). So the addon
-- reads the numbers from here, and only falls back to the game's text for
-- a talent that isn't in this list (for example after a patch adds one).
--
-- active = true: the talent gives you a spell to press (not a passive).
-- To update after a patch: /es export, /reload, and ask Claude to
-- rebuild this file from the export.

local _, ns = ...
ns.TALENT_DATA_BUILD = "1.60.1.71139"
ns.TALENT_DATA = {
    { name = "Convection", tree = "Elemental", max = 5,
      ranks = {
        "Reduces the mana cost of your Shock, Lightning Bolt, and Chain Lightning spells by 2%.",
        "Reduces the mana cost of your Shock, Lightning Bolt, and Chain Lightning spells by 4%.",
        "Reduces the mana cost of your Shock, Lightning Bolt, and Chain Lightning spells by 6%.",
        "Reduces the mana cost of your Shock, Lightning Bolt, and Chain Lightning spells by 8%.",
        "Reduces the mana cost of your Shock, Lightning Bolt, and Chain Lightning spells by 10%.",
      } },
    { name = "Concussion", tree = "Elemental", max = 5,
      ranks = {
        "Increases the damage done by your Lightning Bolt, Chain Lightning, and Earth Shock spells by 1%.",
        "Increases the damage done by your Lightning Bolt, Chain Lightning, and Earth Shock spells by 2%.",
        "Increases the damage done by your Lightning Bolt, Chain Lightning, and Earth Shock spells by 3%.",
        "Increases the damage done by your Lightning Bolt, Chain Lightning, and Earth Shock spells by 4%.",
        "Increases the damage done by your Lightning Bolt, Chain Lightning, and Earth Shock spells by 5%.",
      } },
    { name = "Elemental Devastation", tree = "Elemental", max = 3,
      ranks = {
        "Your Critical Strikes with direct damage spells increase your chance to get a Critical Strike with melee attacks by 3% for 10 sec.",
        "Your Critical Strikes with direct damage spells increase your chance to get a Critical Strike with melee attacks by 6% for 10 sec.",
        "Your Critical Strikes with direct damage spells increase your chance to get a Critical Strike with melee attacks by 9% for 10 sec.",
      } },
    { name = "Reverberation", tree = "Elemental", max = 5,
      ranks = {
        "Reduces the cooldown of your Shock spells by 0.2 sec.",
        "Reduces the cooldown of your Shock spells by 0.4 sec.",
        "Reduces the cooldown of your Shock spells by 0.6 sec.",
        "Reduces the cooldown of your Shock spells by 0.8 sec.",
        "Reduces the cooldown of your Shock spells by 1.0 sec.",
      } },
    { name = "Elemental Alacrity", tree = "Elemental", max = 3,
      ranks = {
        "Reduces the cast time of your Lightning Bolt and Chain Lightning spells by 0.17 sec.",
        "Reduces the cast time of your Lightning Bolt and Chain Lightning spells by 0.33 sec.",
        "Reduces the cast time of your Lightning Bolt and Chain Lightning spells by 0.50 sec.",
      } },
    { name = "Call of Flame", tree = "Elemental", max = 3,
      ranks = {
        "Increases the damage done by your Fire Totems and by your Flame Shock and Fire Nova spells by 5%, as well as increases the duration of your Flame Shock spell by 3 sec.",
        "Increases the damage done by your Fire Totems and by your Flame Shock and Fire Nova spells by 10%, as well as increases the duration of your Flame Shock spell by 6 sec.",
        "Increases the damage done by your Fire Totems and by your Flame Shock and Fire Nova spells by 15%, as well as increases the duration of your Flame Shock spell by 9 sec.",
      } },
    { name = "Elemental Focus", tree = "Elemental", max = 1,
      ranks = {
        "Gives you a 10% chance to enter a Clearcasting state after casting any Fire, Frost, or Nature damage spell. The Clearcasting state reduces the mana cost of your next damage spell by 100%.",
      } },
    { name = "Elemental Warding", tree = "Elemental", max = 3,
      ranks = {
        "Reduces damage taken from Fire, Frost, and Nature effects by 3%.",
        "Reduces damage taken from Fire, Frost, and Nature effects by 7%.",
        "Reduces damage taken from Fire, Frost, and Nature effects by 10%.",
      } },
    { name = "Trial by Fire", tree = "Elemental", max = 2,
      ranks = {
        "Increases the damage done by your Fire Nova spell by 10% and reduces its cooldown by 2 sec, and increases the duration of your Magma Totem by 10 sec.",
        "Increases the damage done by your Fire Nova spell by 20% and reduces its cooldown by 4 sec, and increases the duration of your Magma Totem by 20 sec.",
      } },
    { name = "Eye of the Storm", tree = "Elemental", max = 3,
      ranks = {
        "Gives your Lightning Bolt and Chain Lightning spells a 23% chance to not lose casting time when you take damage.",
        "Gives your Lightning Bolt and Chain Lightning spells a 47% chance to not lose casting time when you take damage.",
        "Gives your Lightning Bolt and Chain Lightning spells a 70% chance to not lose casting time when you take damage.",
      } },
    { name = "Earthbound", tree = "Elemental", max = 1,
      ranks = {
        "Your Earthbind Totem Immobilizes nearby targets for 5 sec when cast.",
      } },
    { name = "Elemental Reach", tree = "Elemental", max = 2,
      ranks = {
        "Increases the range of your Lightning Bolt, Chain Lightning, and Fire Nova spells by 3 yards.",
        "Increases the range of your Lightning Bolt, Chain Lightning, and Fire Nova spells by 6 yards.",
      } },
    -- Dec 2026 hotfix: the mana cost sentence is from Blizzard's patch
    -- notes (not an export yet). Your spell tooltips show the real cost.
    { name = "Call of Thunder", tree = "Elemental", max = 1,
      ranks = {
        "Increases the critical strike chance of your Lightning Bolt and Chain Lightning spells by 5%. Reduces the mana cost of your Lightning Bolt and Chain Lightning spells by 50%.",
      } },
    { name = "Lightning Overload", tree = "Elemental", max = 3,
      ranks = {
        "Gives your Lightning Bolt and Chain Lightning spells a 10% chance to cast a second, similar spell on the same target at no additional cost that causes half damage and no threat.",
        "Gives your Lightning Bolt and Chain Lightning spells a 20% chance to cast a second, similar spell on the same target at no additional cost that causes half damage and no threat.",
        "Gives your Lightning Bolt and Chain Lightning spells a 30% chance to cast a second, similar spell on the same target at no additional cost that causes half damage and no threat.",
      } },
    { name = "Elemental Fury", tree = "Elemental", max = 5,
      ranks = {
        "Increases the critical strike damage bonus of your Searing and Magma Totems and your Fire, Frost, and Nature spells by 20%.",
        "Increases the critical strike damage bonus of your Searing and Magma Totems and your Fire, Frost, and Nature spells by 40%.",
        "Increases the critical strike damage bonus of your Searing and Magma Totems and your Fire, Frost, and Nature spells by 60%.",
        "Increases the critical strike damage bonus of your Searing and Magma Totems and your Fire, Frost, and Nature spells by 80%.",
        "Increases the critical strike damage bonus of your Searing and Magma Totems and your Fire, Frost, and Nature spells by 100%.",
      } },
    { name = "Lightning Mastery", tree = "Elemental", max = 1, active = true,
      ranks = {
        "Gain mastery over Lightning, reducing the cast time of your Lightning Bolt spell by 0.5 sec, and removing the cooldown from your Chain Lightning spell. Lasts 15 sec.",
      } },
    { name = "Earth's Grasp", tree = "Enhancement", max = 2,
      ranks = {
        "Increases the health of your Stoneclaw Totem by 25% and the radius of your Earthbind Totem by 10%.",
        "Increases the health of your Stoneclaw Totem by 50% and the radius of your Earthbind Totem by 20%.",
      } },
    { name = "Thundering Strikes", tree = "Enhancement", max = 5,
      ranks = {
        "Improves your chance to get a critical strike with all spells and attacks by 1%.",
        "Improves your chance to get a critical strike with all spells and attacks by 2%.",
        "Improves your chance to get a critical strike with all spells and attacks by 3%.",
        "Improves your chance to get a critical strike with all spells and attacks by 4%.",
        "Improves your chance to get a critical strike with all spells and attacks by 5%.",
      } },
    { name = "Ancestral Knowledge", tree = "Enhancement", max = 5,
      ranks = {
        "Increases your Intellect by 2%.",
        "Increases your Intellect by 4%.",
        "Increases your Intellect by 6%.",
        "Increases your Intellect by 8%.",
        "Increases your Intellect by 10%.",
      } },
    { name = "Guardian Totems", tree = "Enhancement", max = 2,
      ranks = {
        "Increases the amount of damage reduced by your Stoneskin Totem and Windwall Totem by 10% and reduces the cooldown of your Grounding Totem by 1 sec.",
        "Increases the amount of damage reduced by your Stoneskin Totem and Windwall Totem by 20% and reduces the cooldown of your Grounding Totem by 2 sec.",
      } },
    { name = "Mental Dexterity", tree = "Enhancement", max = 3,
      ranks = {
        "Increases your Attack Power by an amount equal to 33% of your Intellect.",
        "Increases your Attack Power by an amount equal to 66% of your Intellect.",
        "Increases your Attack Power by an amount equal to 100% of your Intellect.",
      } },
    { name = "Improved Lightning Shield", tree = "Enhancement", max = 3,
      ranks = {
        "Increases the damage done by your Lightning Shield orbs by 5%.",
        "Increases the damage done by your Lightning Shield orbs by 10%.",
        "Increases the damage done by your Lightning Shield orbs by 15%.",
      } },
    { name = "Elemental Weapons", tree = "Enhancement", max = 3,
      ranks = {
        "Increases the melee attack power bonus of your Rockbiter Weapon by 7%, your Windfury Weapon effect by 13% and increases the damage caused by your Flametongue Weapon and Frostbrand Weapon by 5%.",
        "Increases the melee attack power bonus of your Rockbiter Weapon by 13%, your Windfury Weapon effect by 27% and increases the damage caused by your Flametongue Weapon and Frostbrand Weapon by 10%.",
        "Increases the melee attack power bonus of your Rockbiter Weapon by 20%, your Windfury Weapon effect by 40% and increases the damage caused by your Flametongue Weapon and Frostbrand Weapon by 15%.",
      } },
    { name = "Shamanistic Focus", tree = "Enhancement", max = 1,
      ranks = {
        "Reduces the mana cost of your Shock and Lightning Shield spells by 45%.",
      } },
    { name = "Anticipation", tree = "Enhancement", max = 3,
      ranks = {
        "Increases your chance to dodge by an additional 2%.",
        "Increases your chance to dodge by an additional 4%.",
        "Increases your chance to dodge by an additional 6%.",
      } },
    { name = "Toughness", tree = "Enhancement", max = 5,
      ranks = {
        "Increases your Stamina by 2%.",
        "Increases your Stamina by 4%.",
        "Increases your Stamina by 6%.",
        "Increases your Stamina by 8%.",
        "Increases your Stamina by 10%.",
      } },
    { name = "Flurry", tree = "Enhancement", max = 5,
      ranks = {
        "Increases your attack speed by 6% for your next 3 swings after dealing a melee critical strike.",
        "Increases your attack speed by 12% for your next 3 swings after dealing a melee critical strike.",
        "Increases your attack speed by 18% for your next 3 swings after dealing a melee critical strike.",
        "Increases your attack speed by 24% for your next 3 swings after dealing a melee critical strike.",
        "Increases your attack speed by 30% for your next 3 swings after dealing a melee critical strike.",
      } },
    { name = "Stormstrike", tree = "Enhancement", max = 1, active = true,
      ranks = {
        "Instantly strike for 100% weapon damage and increase the damage you deal to the target with your next Lightning Bolt, Chain Lightning, or Earth Shock spell by 20% for 12 sec.",
      } },
    { name = "Improved Ghost Wolf", tree = "Enhancement", max = 2,
      ranks = {
        "Reduces the cast time of your Ghost Wolf spell by 1.0 sec, and Ghost Wolf may be used indoors.",
        "Reduces the cast time of your Ghost Wolf spell by 3.0 sec, and Ghost Wolf may be used indoors.",
      } },
    { name = "Spirit Weapons", tree = "Enhancement", max = 1,
      ranks = {
        "Gives a chance to parry enemy melee attacks, reduces all threat generated by your attacks by 30% while Rockbiter Weapon is not active, and increases all threat generated by 30% while Rockbiter Weapon is active.",
      } },
    { name = "Mental Quickness", tree = "Enhancement", max = 2,
      ranks = {
        "Increases your spell damage and healing by up to 15% of your Intellect.",
        "Increases your spell damage and healing by up to 30% of your Intellect.",
      } },
    { name = "Improved Stormstrike", tree = "Enhancement", max = 2,
      ranks = {
        "When you Stormstrike, you have a 50% chance to gain 50% mana regeneration while casting spells for 15 sec, and Stormstrike's cooldown has a 50% chance to reset each time you Dodge or Parry.",
        "When you Stormstrike, you have a 100% chance to gain 50% mana regeneration while casting spells for 15 sec, and Stormstrike's cooldown has a 100% chance to reset each time you Dodge or Parry.",
      } },
    -- Dec 2026 hotfix: the last sentence of each rank is from Blizzard's
    -- patch notes (not an export yet). Math/Tuning.lua reads its numbers.
    { name = "Maelstrom Weapon", tree = "Enhancement", max = 5,
      ranks = {
        "When you deal damage with a melee attack, you have a 37% chance (based on weapon speed) to reduce the cast time and Mana cost of your next Lightning Bolt spell by 20%. Stacks up to 5 times. Lasts 30 sec. Also increases your Spell Hit chance by 1%, and increases damage done by Lightning Bolt by 3% per stack of Maelstrom.",
        "When you deal damage with a melee attack, you have a 43% chance (based on weapon speed) to reduce the cast time and Mana cost of your next Lightning Bolt spell by 20%. Stacks up to 5 times. Lasts 30 sec. Also increases your Spell Hit chance by 3%, and increases damage done by Lightning Bolt by 3% per stack of Maelstrom.",
        "When you deal damage with a melee attack, you have a 49% chance (based on weapon speed) to reduce the cast time and Mana cost of your next Lightning Bolt spell by 20%. Stacks up to 5 times. Lasts 30 sec. Also increases your Spell Hit chance by 5%, and increases damage done by Lightning Bolt by 3% per stack of Maelstrom.",
        "When you deal damage with a melee attack, you have a 56% chance (based on weapon speed) to reduce the cast time and Mana cost of your next Lightning Bolt spell by 20%. Stacks up to 5 times. Lasts 30 sec. Also increases your Spell Hit chance by 7%, and increases damage done by Lightning Bolt by 3% per stack of Maelstrom.",
        "When you deal damage with a melee attack, you have a 62% chance (based on weapon speed) to reduce the cast time and Mana cost of your next Lightning Bolt spell by 20%. Stacks up to 5 times. Lasts 30 sec. Also increases your Spell Hit chance by 9%, and increases damage done by Lightning Bolt by 3% per stack of Maelstrom.",
      } },
    { name = "Rage of the Farseer", tree = "Enhancement", max = 1, active = true,
      ranks = {
        "Increases your attack speed by 30% for 25 sec.",
      } },
    { name = "Improved Healing Wave", tree = "Restoration", max = 5,
      ranks = {
        "Reduces the casting time of your Healing Wave spell by 0.1 sec.",
        "Reduces the casting time of your Healing Wave spell by 0.2 sec.",
        "Reduces the casting time of your Healing Wave spell by 0.3 sec.",
        "Reduces the casting time of your Healing Wave spell by 0.4 sec.",
        "Reduces the casting time of your Healing Wave spell by 0.5 sec.",
      } },
    { name = "Tidal Focus", tree = "Restoration", max = 5,
      ranks = {
        "Reduces the Mana cost of your healing spells by 1% and improves your chance to hit by 1%.",
        "Reduces the Mana cost of your healing spells by 2% and improves your chance to hit by 2%.",
        "Reduces the Mana cost of your healing spells by 3% and improves your chance to hit by 3%.",
        "Reduces the Mana cost of your healing spells by 4% and improves your chance to hit by 4%.",
        "Reduces the Mana cost of your healing spells by 5% and improves your chance to hit by 5%.",
      } },
    { name = "Mindfulness", tree = "Restoration", max = 3,
      ranks = {
        "Allows 17% of your Mana regeneration to continue while casting.",
        "Allows 33% of your Mana regeneration to continue while casting.",
        "Allows 50% of your Mana regeneration to continue while casting.",
      } },
    { name = "Natural Grace", tree = "Restoration", max = 3,
      ranks = {
        "Reduces the threat generated by your spells by 5%.",
        "Reduces the threat generated by your spells by 10%.",
        "Reduces the threat generated by your spells by 15%.",
      } },
    { name = "Totemic Focus", tree = "Restoration", max = 5,
      ranks = {
        "Reduces the Mana cost of your totems and any spells that summon or move them by 5%.",
        "Reduces the Mana cost of your totems and any spells that summon or move them by 10%.",
        "Reduces the Mana cost of your totems and any spells that summon or move them by 15%.",
        "Reduces the Mana cost of your totems and any spells that summon or move them by 20%.",
        "Reduces the Mana cost of your totems and any spells that summon or move them by 25%.",
      } },
    { name = "Improved Reincarnation", tree = "Restoration", max = 2,
      ranks = {
        "Reduces the cooldown of your Reincarnation spell by 10 min, increases your maximum health by 2%, and increases the amount of health and Mana you reincarnate with by an additional 10%.",
        "Reduces the cooldown of your Reincarnation spell by 20 min, increases your maximum health by 4%, and increases the amount of health and Mana you reincarnate with by an additional 20%.",
      } },
    { name = "Ancestral Healing", tree = "Restoration", max = 3,
      ranks = {
        "Increases your target's armor value by 8% for 15 sec after getting a critical effect from one of your healing spells.",
        "Increases your target's armor value by 17% for 15 sec after getting a critical effect from one of your healing spells.",
        "Increases your target's armor value by 25% for 15 sec after getting a critical effect from one of your healing spells.",
      } },
    { name = "Healing Focus", tree = "Restoration", max = 3,
      ranks = {
        "Gives your healing spells a 23% chance to not lose casting time when you take damage.",
        "Gives your healing spells a 47% chance to not lose casting time when you take damage.",
        "Gives your healing spells a 70% chance to not lose casting time when you take damage.",
      } },
    { name = "Water Shield", tree = "Restoration", max = 1, active = true,
      ranks = {
        "The caster is surrounded by 3 globes of water. When a spell, melee, or ranged attack hits the caster or when one of the caster's spells gets a critical result, 2% of maximum mana is restored to the caster, expending one water globe. Only one globe will activate every few seconds. Lasts 10 min. Only one Elemental Shield can be active on the Shaman at any one time.",
      } },
    { name = "Tidal Mastery", tree = "Restoration", max = 5,
      ranks = {
        "Increases the critical effect chance of your healing spells by 1%.",
        "Increases the critical effect chance of your healing spells by 2%.",
        "Increases the critical effect chance of your healing spells by 3%.",
        "Increases the critical effect chance of your healing spells by 4%.",
        "Increases the critical effect chance of your healing spells by 5%.",
      } },
    { name = "Restorative Totems", tree = "Restoration", max = 5,
      ranks = {
        "Increases the effect of your Mana Spring Totem by 5% and increases the effect of your Healing Stream Totem by 10%.",
        "Increases the effect of your Mana Spring Totem by 10% and increases the effect of your Healing Stream Totem by 20%.",
        "Increases the effect of your Mana Spring Totem by 15% and increases the effect of your Healing Stream Totem by 30%.",
        "Increases the effect of your Mana Spring Totem by 20% and increases the effect of your Healing Stream Totem by 40%.",
        "Increases the effect of your Mana Spring Totem by 25% and increases the effect of your Healing Stream Totem by 50%.",
      } },
    { name = "Mana Tide Totem", tree = "Restoration", max = 1, active = true,
      ranks = {
        "Summons a Mana Tide Totem with 5 health at the feet of the caster for 12 sec that restores 88 mana every 3 seconds to group members within 30 yards.",
      } },
    { name = "Healing Way", tree = "Restoration", max = 3,
      ranks = {
        "Increases the amount healed by your Healing Wave spell by 8%.",
        "Increases the amount healed by your Healing Wave spell by 17%.",
        "Increases the amount healed by your Healing Wave spell by 25%.",
      } },
    { name = "Nature's Swiftness", tree = "Restoration", max = 1, active = true,
      ranks = {
        "When activated, your next Nature spell with a casting time less than 10 sec. becomes an instant cast spell.",
      } },
    { name = "Purification", tree = "Restoration", max = 5,
      ranks = {
        "Increases the effectiveness of your healing spells by 2%.",
        "Increases the effectiveness of your healing spells by 4%.",
        "Increases the effectiveness of your healing spells by 6%.",
        "Increases the effectiveness of your healing spells by 8%.",
        "Increases the effectiveness of your healing spells by 10%.",
      } },
    { name = "Riptide", tree = "Restoration", max = 1, active = true,
      ranks = {
        "Heals a friendly target for 481 over 15 sec, and increases the effectiveness of your Chain Heal casts directly on that target by 25%.",
      } },
}

ns.TALENT_DATA_BY_NAME = {}
for _, t in ipairs(ns.TALENT_DATA) do ns.TALENT_DATA_BY_NAME[t.name] = t end
