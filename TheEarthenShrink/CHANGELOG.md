# Changelog

## 1.0.5

- Totem mode options: dragging the Size slider no longer resizes the totem box while you drag. Only the number changes; the box takes the new size when you let go of the mouse button. The + and - buttons and the mouse wheel still change it one step at a time.
- The options panel now stays still on the screen when the box changes size, so the + and - buttons no longer slide away from your mouse while you click them.

## 1.0.3

- Stat Lab starts from your character: the first time you open it after logging in, it reads your real talents (no more pressing Real), picks Melee, Caster or Healer from where your talent points are, and starts on Same level, On me now, a 20 sec fight and the Stats view. Your buff kit switches and test gear are kept. Turn this off in Settings ("Stat Lab starts from my character") to keep your last picks.
- Talents are read again when they change (new point, respec, new level), and again a moment later if the game hadn't loaded them yet when the addon first asked. Real reads them fresh from the game too.
- Buff kit: when Buffs is set to On me now or Gear only, switched-on kit buffs now show a grey "saved" (not a green "on"), and the line above the list says they are not used right now.

## 1.0.2

Fixes for Shamans below level 60.

- Stat Lab: a build with talent points from the account perk (talents from level 5) no longer says "can't exist".
- Stat Lab buff kit: buffs seen on you are saved per character, your own Strength of Earth and Grace of Air use the rank you have, and below level 60 the kit warns that its grey numbers are level 60 buffs.
- Stat Lab Talents view: talents your level can't reach yet go to the bottom, tagged "needs level N".
- The version under the sidebar showed "v0.44.0"; it now matches the release.
- Wording: "Run in" says "first pull" before you have Flame Shock; Inspect says "or none spent yet" when a player has no talent points.

## 1.0.1

- Stat Lab: the top bar buttons (Melee/Caster/Healer, Same level/Raid boss, On me now/Gear only/Buff kit) now size themselves to fit their words, so the text no longer spills off the buttons.

## 1.0.0

First public release.

- Weapon Buffs, Spells, Healing, Totems, Stat Lab and Inspect pages.
- Totem timer with Mana Spring tick counting, and Totem mode (a small totem box).
- Stat Lab: stat sliders, talent testing, test gear sets, a 100-fight sim, stat weights and a Pawn scale.
- Uses the December 2026 Shaman class tuning (Call of Thunder, Lightning Mastery, Maelstrom Weapon).
- Spell power shares from Forever's game files; enemy armor from the game's table by mob level.
- New look: grouped sidebar (Damage, Healing, Plan), a one-line description under each page heading, a green answer box at the top of each page, and word tags (BEST, GOOD, DEPENDS, SKIP) instead of colours alone.
- A ? Help button on every page, a welcome page the first time you open it, and a Paused bar while you fight.
- Settings page for every option (minimap button, sounds, warnings, totem box, enemies, enemy swing speed). Opens on the last page you used.
- Stat Lab: labels on the top bar switches (Play, Enemy, Buffs), and the top bar says if your changes are worth it ("worth it +7.6 DPS"). "Try" is now "With it".
