# Changelog

## 1.0.10

- Fixed: a brand-new level 1 Shaman's Lightning Bolt (rank 1) wasn't found, so the Spells tab kept saying "Reading your spells from the game" as if you had no spells. Cause: Forever's trainer window has no "Rank N" text, so every rank the addon saved from the trainer was stored as rank 1, and the last one (Lightning Bolt rank 10, level 56) won. Rank 1 then looked like a level 56 spell. The same thing hid rank 1 of other spells on every character.
- The trainer reader now gets the rank from the spell itself, and the wrong ranks saved before are moved to the right rank (or dropped) the first time you log in. Nothing for you to do; visiting your trainer again refreshes the levels.
- Any spell in your spellbook now always counts as usable at your level, whatever a saved list says.

## 1.0.9

- Removed the Windfury Weapon proc sound: the "Sound when Windfury Weapon procs" tick box in Settings, the `/es sound` command, and the code that listened for procs. The game doesn't let addons see the combat log in Forever, so it could not reliably tell when Windfury procs. Your old setting for it is cleared.
- The Settings section "Sounds and warnings" is now just "Warnings" (the wasted totem warning is still there).
- The Windfury math is unchanged: Weapon Buffs and the Stat Lab still count Windfury Weapon and Windfury Totem the same as before.

## 1.0.8

- Stat Lab, **On me now**: clicking it opens the Buffs box on the left, which now lists every buff on you right now that changes your stats, with the numbers read from the buff itself: class buffs (Blessing of Kings and the rest), your totems, food, world buffs and each Camp Benefits object. Buffs the kit doesn't know show under "Other buffs on you". Before, it kept showing your saved buff kit, so buffs you had on looked missed.
- New world buffs in the kit: Might of Stormwind (Alliance) and Warchief's Blessing (Horde), each shown only to its own faction, and Mol'dar's Moxie. The math counts their mana for now; their attack and casting speed and health are not in the damage math yet (the tooltip says so).
- Buff text with "total stats ... by 10%", health and speed is read too.
- Enemy armor: the default follows your level (about 29% for a mob your level from level 10 to 35, about 39% from 45 to 60). When you set your own number, the row says "(yours)" and the default; far from the default (more than 10 points) it turns red and the line under every Stat Lab view warns that DPS may be wrong. Clicking now starts just above the default instead of jumping to 0%, and a full round of clicks goes back to the default.

## 1.0.7

- No more word boxes (BEST, SKIP, GOOD, DEPENDS) on the Spells, Healing, Totems and Weapon Buffs lists. The tick, the colours and the tooltips still carry the same information, so you can read it and decide.
- Searing Totem (and any damage totem that doesn't pay back its mana) is no longer called "not worth its mana". Its tooltip now says it does less damage per mana than your best spell but adds damage the whole time it's down, so it is worth dropping in any fight that ends before your mana runs out. Only a fight long enough to run you out of mana is a reason to think about leaving it off.
- Searing Totem's tooltip also says that every totem set (Call of the Elements, Call of the Spirits, Call of the Ancestors) needs a Fire totem, and Searing is the usual pick when you don't need one for defense or for many enemies.
- Older ranks: "never worth casting" now reads "Rank N does as well or better", and the tooltip says when the older rank can still help (not enough mana for the bigger one).

## 1.0.5

- Totem mode options: dragging the Size slider no longer resizes the totem box while you drag. Only the number changes; the box takes the new size when you let go of the mouse button. The + and - buttons and the mouse wheel still change it one step at a time.
- The options panel now stays still on the screen when the box changes size, so the + and - buttons no longer slide away from your mouse while you click them.

## 1.0.4

- Stat Lab buff kit: new **Camp** group with one switch per camp object (Fish Bowl, Lodestone, Sharpening Wheel, Camp Chair, Incense Candle, Enchanted Lute, Mana Well, Faction Banner, First Aid Kit). All start off. Numbers follow your level, and turn white once your own Camp Benefits buff has shown them.
- A camp piece and the class buff it copies don't stack: with both switched on, the class buff counts and the piece says "replaced by ...".
- "On me now" and "Gear only" now read the Camp Benefits buff (it said "all attributes increased by 12", which the addon missed before), one line per camp object.
- Buff text with Spirit, Stamina and mana every 5 sec is now read too. New kit buff: Blessing of Wisdom. Mana every 5 sec counts in the fight's mana.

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
