# The Earthen Shrink (addon)

A Shaman helper for World of Warcraft: Forever. Type `/es` in game to open it.

## Install

1. Copy the `TheEarthenShrink` folder into `World of Warcraft\_forever_\Interface\AddOns\`
   (not `_classic_` or `_retail_`).
2. The final path should be `...\_forever_\Interface\AddOns\TheEarthenShrink\TheEarthenShrink.toc`.
   There's also a `TheEarthenShrink_Forever.toc` next to it. Keep both; the game picks the one it wants.
3. Close the game fully and start it again (`/reload` doesn't find new addons).
4. On the character screen, open **AddOns**, set the dropdown at the top to **All characters**,
   and make sure **The Earthen Shrink** is ticked. If it says "out of date", tick **Load out of date AddOns**.

If it still doesn't show up, type `/dump select(4, GetBuildInfo())` in game. The number it prints must
match the `## Interface:` line at the top of both .toc files (currently 16001).

## Minimap button

A round lightning icon sits on the edge of your minimap.

- **Left-click**: open or close the window (same as `/es`).
- **Right-click**: options: lock it in place, or hide it.
- **Drag** (left mouse button): slide it around the minimap. The spot is saved.
- Hidden it by mistake? Type `/es minimap` to bring it back, or `/es minimap reset` to put it back in its first spot.

The addon is also listed in the game's addon list next to the minimap (the "addon compartment"), if your client shows one.

In the AddOn list (character screen) the addon sits under its own **Shaman** heading.

## Tabs

The sections are the round icon buttons down the left side of the window (like the Group Finder).

**Window size:** drag the grip in the bottom-right corner to make the whole window bigger or smaller (everything inside grows with it, so nothing moves around or overlaps). Right-click the grip to go back to normal size. The size is saved.

| Tab | What it shows |
|-----|---------------|
| **Weapon Buffs** | One row for each weapon buff (Rockbiter, Flametongue, Frostbrand, Windfury) at the highest rank for your level, best first and marked green. Two number columns: the DPS it adds with **+WF Totem** and with **+FT Totem**. Strength of Earth Totem is counted as down. Two more rows: whether a free earth slot (no Strength of Earth) changes the best setup, and how much attack power or spell power (more or less) would change the best buff. Hover a row for all the math: no totem, each totem, burst (one lucky swing), Flurry, Maelstrom bolts, the totem rules and the talents used. Your stats are on Stat Lab, Stats. "Post to chat" puts a short summary in your chat box. |
| **Spell Efficiency** | Every damage spell and every rank (including Stormstrike and Lightning Shield): level, mana, % of your mana bar, damage, damage per mana and DPS. The best damage per mana is green. If two ranks are within 3% per mana, the one that does more damage per cast is picked (e.g. Flame Shock R4 over R3). Ranks with no upside left (another rank you know is as good on damage, per mana and cast time) say **never worth casting** in red. You can sort by spell or by damage per mana, and show ranks you can't learn yet. Click a spell's title to fold its ranks away (click again to open them); **Collapse all** / **Expand all** does every spell. Your choice is saved. |
| **Healing** | Every heal and every rank (Healing Wave, Lesser Healing Wave, Chain Heal, Riptide): mana, % of your mana, healing, healing per mana and healing per second. The most efficient useful rank gets a tick. Click a spell's title to fold its ranks away (click again to open them); **Collapse all** / **Expand all** does every spell. Your choice is saved. |
| **Totems** | Every totem at your level: cost, % of your mana, and its break-even: how many hits (Searing), enemies (Magma), or seconds (Healing Stream, Mana Spring) before it beats your best spell or heal. Also Fire Nova and Lightning Shield breakpoints, and Call of the Elements vs placing totems one by one. At the top: a **live timer bar** for each totem you have down, and your **Mana Spring log** (see below). |
| **Stat Lab** (was Sim Lab) | Your stats, stat weights and DPS, and what changes if you try other stats or an item. **Top bar:** row 1 is the **test set**: one small button per gear slot (grey = what you wear, green frame = a test item, orange = comes off). **Shift-click** any item (bags, a chat link, a loot-list addon) or drop it on a slot; you can test a whole set at once. Each item is compared with what you wear in its slot and the sliders are set to the whole set's difference (a main-hand weapon also swaps the weapon damage; a two-hander takes your off hand off). Click a green slot to take it out, right-click a ring, trinket or one-hand weapon to move it to the other slot, **Clear set** to empty it. An orange **?** means the item has an effect the addon can't count (procs, Use:, set bonuses): hover it. The set is saved per character. Row 2 is the fight: **Melee / Caster / Healer** (what's in your fight mix), **Same level / Raid boss** (who you fight), **On me now / Gear only / Buff kit** (which buffs are counted) and **Fight [-] 2:00 [+]** (10 sec to 1 min vs a same level mob, 30 sec to 5 min vs a raid boss; each keeps its own; the mouse wheel works too). **Left side:** sliders that add or take away Strength, Agility, Intellect, Spell Power, Healing, Attack Power, Crit % or Hit %. The **Talents** button lists every talent your play style can reach (read from your character; change them to test another build, **Real** puts your own back), and **Buffs** is the buff kit (raid and dungeon buffs to switch on and off; Solo / Dungeon / Raid / Clear). **Right side**, five views. It opens on **Stats**: your stats now and with your changes, in groups (Melee, Spells, Mana, Dodge and parry, Racials), with your main-hand weapon, your weapon buff and melee hit; hover a stat to see where it comes from (base, gear slot by slot, buffs, talents). **DPS**: at the top, **Run 100 fights** (the fight sim: average, worst and best fight); then everything you do in a fight added up ("DPS from the math"), each part, your mana, and under the list your mix switches (the **weapon buff**: the Weapon Buffs tab's best setup or the one you pick, Flame Shock, Earth Shock, Cooldowns, Chain Lightning for casters, and Beast or Elemental if your race has a racial for it), the **Shield** switch (Lightning / Water / Off) and the **Hits on you** slider. **Weights**: one stat weight per stat with a cap tag (no cap, cap far away, % to cap, near the cap, over the cap), the hit and crit explanations, and a Pawn scale to copy. **Spells**: each spell now and with your changes. **Talents**: what each talent is worth. The grey line under the list says what "Now" means (with buffs or gear only, which enemy); hover it for the buff list. "Now" and "Try" always use the same enemy, so with nothing changed every row shows "-". |
| **SP Test** | Measures how much of your spell power each spell really gets in Forever (its "coefficient"). **Quickest way:** Forever's tooltips go up with your spell power, so pick a spell, click **BEFORE** and press **Read tooltip**, put on spell power gear, click **AFTER** and press **Read tooltip** again. The change in the tooltip ÷ the change in spell power is the coefficient (the ± comes from tooltips rounding to whole numbers). Lightning Bolt rank 6 comes built in from Angel's tooltip readings (150-169 at 13 SP, 167-186 at 37 SP = 0.71 ± 0.04). Typing real hits works too, as a double-check: pick a spell on the left. Click **BEFORE**, cast the spell, and type the number of each normal hit (not crits) into the box, then press Enter. Put on more spell power gear, click **AFTER** and do the same. The answer is `(average after - average before) / spell power added`, shown with a "±" (how sure it is). **Good** and **Okay** results can be saved, and then the Spells tab and Sim Lab use your number instead of the old Classic rule. The page also tells you how many hits you need: small spell power changes need many hits, because a spell's damage jumps around more than +5 spell power changes it. Besides spells, you can test **Flametongue Weapon** and **Flametongue Totem** (type the small fire number on each of your swings), **Searing Totem** and **Magma Totem**. A saved Flametongue result replaces the measured 10% share the Weapon Buffs tab uses. Each result also shows a **stat weight**: how much DPS 1 spell power adds, and how many Strength that's worth. The Sim Lab's stat weights use your saved results too. Flame Shock ticks are tested on their own row ("over time"); ticks are usually the same number each time, so there you need a bigger spell power change rather than more ticks. Addons can't read your hits in Forever (the combat log is hidden), so you type them in. If a client ever does allow it, a "record by itself" box appears. |
| **Inspect** | Target another player and press **Inspect target**. It reads their gear and works out which weapon buff is best for them. "Post to chat" puts the result and the formula in your chat box. You pick the channel and press Enter. The game only tells an addon **your own** spell power and stats, so for another player the addon adds up what's written on their gear (spell power, Strength, Intellect and so on) and estimates the rest from their level. If their talents can be read, Mental Quickness spell power from Intellect is added (untested). **Not a Shaman?** Then you get totems that help their class, buffs they can give you, their stats from gear, and an **Ask for buffs** button (see v0.41.0). |

## Totem timer (v0.13.0)

When you put a totem down, the addon starts its own stopwatch and writes down what happened to it. Hover a bar (or a totem row) to see your log.

- **How long it stayed down**, and why it ended: ran its full time, replaced by another totem, killed or gone early, Totemic Recall, you died, or you changed zone.
- **Mana Spring only:** how many mana ticks you really got. A tick = your mana went up by exactly the amount the tooltip says. If you walk out of range you get no ticks, so this shows if you were really standing there.
- **Pay-off point:** mana cost ÷ mana per tick = ticks needed. Times the tick time (from the tooltip) = seconds needed. The white line on the bar marks it, and the bar turns green after it.
- **The log line:** how many of your drops paid for themselves, and mana back vs mana spent. Last 50 drops per totem are kept.

Everything (duration, mana per tick, how often it ticks, cost) is read from the game: the totem timer under your portrait and the spell tooltip. Nothing is a Classic number.

Not tested in game yet: if Forever hides your mana or the totem timer in combat, the addon skips that part instead of guessing. A tick that happens when you are already at full mana gives nothing, so it can't be seen. Type `/es totemtest` to see what works.

## Totem mode: the small totem box (v0.25.0)

The big window is too big to keep open in a fight. Totem mode shrinks the addon to a small box with only your 4 totems.

- **Turn it on:** the small red button next to the big window's X, the **Totem mode** button on the Totems tab, or `/es tm`. The big window closes and the box shows up.
- **Turn it off:** the X on the box, or `/es tm` again. It stays on or off after `/reload` and logging out.
- **What it shows:** one row per element: the totem's icon, a bar for the time left, its name, the seconds left, and for Mana Spring the ticks so far (like `4/10`). The bar turns green when a mana totem has paid back its mana, red when the totem is wasted. The white line is where it pays off.
- **Hover a row:** the same tooltip as the Totems tab: time down, time left, ticks seen, mana back, whether it has paid for itself yet, and your log.
- **Buttons on the box:** the lightning icon opens the big window, the gear opens the options.
- **Options (gear or `/es tm options`):** lock in place, hide when no totem is down, only show in combat, size (50% to 200%), background darkness (0% = see-through). Reset position puts it back under the middle of the screen.
- **Move it:** drag it anywhere (when it isn't locked), so it doesn't sit on top of your other addons.
- Settings are saved for each character on its own.

## Mana ticks and live tooltips (v0.26.0)

- **Live tooltips:** hover a totem bar (Totems tab or the small box) and keep the mouse there: the tooltip redraws every half second, so time left and ticks keep counting.
- **Better Mana Spring tick counting.** Forever gives addons no combat log, so the addon watches your mana number. A jump counts as a tick when the extra mana is the totem's amount, also when the tick lands together with your normal regen (it takes away your regen from `GetManaRegen`), and also with up to +30% from Restorative Totems. Only one tick per 2 seconds counts.
- **Right rank:** when a totem comes from Call of the Elements, the addon now takes the highest rank you really know (before it took the highest rank for your level, which could be one you don't have, and then the ticks line stayed empty).
- The tooltip now shows ticks seen out of ticks so far (like `6 of 7 so far`), mana per tick (what the game really gave if that differs from the tooltip), time at full mana, and a line if the game hid your mana in combat.
- `/es totemtest` now also prints every mana gain that was NOT counted as a tick, and why.

**v0.26.1 (finding out why ticks show 0):** in game, the addon saw 0 ticks while standing on the totem. Now, while a Mana Spring is down, the addon writes every mana change it sees (and whether the game hid the number) to its saved file, and also checks your mana 10 times a second in case the game sends no event. `/es manatest` prints what the addon can see of your mana right now and the last 15 changes. `/es manatest clear` empties the list.

## Totem buffs and Totemic Recall (v0.28.0)

- **How much of the time you had the buff:** for every totem that gives a buff (Windfury, Strength of Earth, Grace of Air, Stoneskin, Mana Spring, Healing Stream and so on), the addon checks every 0.1 sec if that buff is on you. Hover the totem's bar: "You had its buff: 85 of 100 sec (85%)". The small box shows it too, like `85% 237s`. The log keeps it per drop, and the average over your last 50 drops.
- The buff's name isn't always the totem's name (Mana Spring Totem gives "Mana Spring"), so the addon tries the name, the name without "Totem", and then looks through your buffs for one with that name in it. If a totem says "never seen" after you stood in it, Forever shows no buff for that totem.
- If the game hides your buffs in combat, that time isn't counted, and the tooltip says how long.
- **Totemic Recall log:** every time you use it, the addon saves which totems came back, how much time they had left, and about how much mana you got back (25% of their cost). Every totem tooltip shows how often you used it and the totals. The log for each totem also says how many of its drops you picked up with Totemic Recall.
- A totem doesn't vanish when you just walk out of its range. It only goes away if you go very far away, or it gets killed. Both show as "disappeared early" in the log.

## Sim fixed by your fight log, and a cast timeline (v0.44.0)

Angel logged about 150 fights (2026-12-08). Solo, the sim was 13 to 25% too high, and every part after the Flame Shock opener came out short. Changes:

- **Enemy armor is now the game's own number** ("auto"): the armor Forever's game files give a mob of that level, and the share it takes off at your level. Level 57 vs a level 55 mob = about 39% (was a 25% guess). Click the row to set your own number; past 60% goes back to auto. The fight log uses each mob's real level.
- **Parry:** a new row. Solo you face the mob, and Forever mobs parry from the front (seen in Forever combat logs). 5% is a guess (Classic's number); raid boss = 0 (you stand behind). Click to change.
- **Windfury Totem gives no Maelstrom stacks** (Forever combat logs). Windfury Weapon still does.
- **Windfury Weapon also procs off Stormstrike** (game files), with its 1.5 sec lockout. The Weapon Buffs tab already counted this; now the Stat Lab does too.
- **Stormstrike uses normalized speed** (game files): 3.3 sec for a two-hander instead of your weapon's real speed.
- **Spell power shares from Forever's game files:** Lightning Bolt and Chain Lightning 0.714, Earth and Frost Shock 0.386, Flame Shock 0.214 + 0.10 a tick (your own Spell Power Test got 0.208 + 0.094: a match), Lightning Shield 0.267, Searing Totem 0.017, Magma 0.033. No more low-rank penalty (Forever logs show none).
- **Searing Totem attacks every 2.425 sec** (Forever combat logs).
- Game file data and log findings come from the open source WoWSims Forever project (MIT license, github.com/wowsims/forever).

Fight log:
- **Cast timeline:** every spell you cast, with the second it went off (the Flame Shock pull is caught too). **Failed presses:** the red "not ready yet" / "out of range" errors, with the time. Addons can't see your keyboard, only what the game did with a press.
- **Fears and stuns:** time you weren't in control (the game's loss of control list), added up per fight. **Debuffs** on you during the fight (diseases...) and the **buffs** you had when it started.
- **Party fights** are marked (`group`), and the `/es log` summary only counts solo fights.
- **No more double fights:** when the meter hands back the same fight as last time, it's saved as an error, not as a second fight.
- The sim prediction uses the weapon buff that's **really on your weapon**, not the best one.
- Keeps the newest **300** fights (was 100). The chat line shows the total count, so it keeps going up.
- `/es log skip` = the last fight doesn't count (press again to undo). `/es log last` now also shows the first casts, failed presses and debuffs.
- `/reload` is enough (no new files).

## Real fights in the sim, and a fight log (v0.43.0)

Angel (2026-12-08): the Stat Lab's DPS was clearly higher than real DPS over ~20 sec solo kills. The damage per hit was about right; the addon didn't know how a fight plays out, and it didn't count mob armor.

- **Enemy armor:** a new row on the DPS view. It takes a share off **physical** damage only (swings, Windfury and Rockbiter hits, Windfury Totem's extra attack, Stormstrike). Spells go through untouched. Starts at 25% for a same level mob and 35% for a raid boss. Click the row to change it. **This is a guess until the fight log measures it.** It counts in the math and the sim, so Spell Power and Intellect weigh a bit more than before.
- **The sim plays real fights (Melee):** in steps of 0.1 sec. Flame Shock from range starts the clock, then you **run in** (new row, 2 sec to start, click to change). Then: auto attack, Stormstrike when ready, Lightning Bolt at 5 Maelstrom stacks, a shock when the shock cooldown is ready. Flame Shock is cast again only if the fight has a whole burn (12 sec) left, otherwise Earth Shock (Angel's rule: 20 sec fight = one Flame Shock, 25 sec = two). Stormstrike's +20% goes to the next bolt or Earth Shock. Burn ticks after the mob dies are lost. Maelstrom stacks left over carry into the next fight.
- **Per part:** hover the Simulated DPS row to see the damage of each part in an average fight, laid out like the game's damage meter.
- The math rows below still spread everything over the whole fight (no run in), so on short fights the sim is lower than the math. Caster and Healer use the old sim.
- **Fight log** (`/es log on`): **off** until you turn it on. It's not a damage meter: no window. After each fight it reads the game's own damage meter (Forever lets addons read it once combat is over), works out what the sim expected for a fight that long, saves both, and says one line in chat. Kept: the last 100 fights, in `WTF\Account\<account>\SavedVariables\TheEarthenShrink.lua`.
  - `/es log` = on or off, how many fights, real DPS vs what the sim expected.
  - `/es log last` (or `last 5`) = real vs sim, part by part.
  - `/es log off`, `/es log clear`.
- Needs a **full game restart** (new file FightLog.lua).

## Stat Lab: test a whole set of gear (v0.42.0)

Angel asked (2026-12-08) to try several items at once (weapon, helmet, belt, trinket...) instead of one.

- **Test set row** at the top of the Stat Lab: one small button per gear slot, in character-sheet order, with the item icons. Grey = what you wear, green frame = a test item, orange = comes off (a two-hand test weapon takes your shield off). A yellow dot = fits two slots.
- **Adding items:** shift-click an item anywhere (bags, chat, loot lists) and it goes into its own slot; a ring or trinket fills the empty slot of the pair first. Or drop an item on the exact slot. A new item in a slot replaces the old test item.
- **Taking them out:** click a green slot. **Right-click** a ring, trinket or one-hand weapon to move it to the other slot. **Clear set** empties everything.
- **Every view uses the whole set:** Stats (the column says "Test set"; hover a stat to see which test items move it), DPS, Spells and the 100-fight sim. Weights stay based on what you wear now. The sliders show the set added up, and you can still move them on top.
- **Effects the addon can't count:** "Use:" effects, "Chance on hit:" procs, set bonuses and "Equip:" lines that aren't a plain stat. The item gets an orange **?** and its tooltip lists them: the addon doesn't go online or keep an item database, so it can't know how often a proc happens. Those lines are also no longer added as if they were always on.
- **Two-hand rules:** a two-hand test weapon takes your off hand off (its stats leave the numbers). A test shield while you wear a two-hander isn't counted until you add a one-hand weapon to the set.
- **Saved per character**, so /reload keeps it.

## Inspect: players who aren't Shamans (v0.41.0)

Inspect a Warrior, Mage, Priest or any other class and the tab no longer shows weapon buff numbers (those only matter for Shamans). Instead:

- **Totems that help them**, with one line on why: Windfury Totem first for melee (the totem melee expect from a Shaman), Grace of Air for Hunters and when another Shaman already has Windfury down, Mana Spring for casters, Poison Cleansing for classes that can't cure poison, and so on. Totems you haven't learned yet are greyed out at the bottom. For Paladins and Druids the tab looks at their gear to tell melee from caster/healer.
- **Buffs they can give you** (Blessings, Fortitude, Divine Spirit, Arcane Intellect, Mark of the Wild...). Buffs you already have say "you have it". The ones that help your play style (Melee, Caster or Healer, picked in the Stat Lab) are ticked. Click a buff to tick or untick it. One Paladin can keep only one Blessing on you (Classic rule), so only one Blessing is ticked.
- **Their stats**: health and mana read from the game, the rest added up from their items. No totals are guessed, because each class turns stats into attack power its own way.
- **Ask for buffs** takes the place of "Post to chat". One click whispers them, for example "Hi! Could I get Arcane Intellect please? Thank you!" If the game won't let the addon send it, the whisper is put in your chat box and you press Enter.

Shamans still get the weapon buff view and "Post to chat" like before. 🔶 Classic rules (not tested in Forever) are marked in the tooltips.

## Stat Lab: fixes from Angel's v0.39 test (v0.40.0)

Angel tested v0.39.0 in game (2026-12-07). What changed:

- **Same best weapon buff everywhere.** The Stat Lab used to rank the weapon buffs on their own, with no totem, so it said Rockbiter while the Weapon Buffs tab said Windfury. The Weapon Buffs tab was right: it counts your whole setup (the buff plus Windfury or Flametongue Totem, Strength of Earth down, Stormstrike, and the extra Maelstrom stacks and Flurry that Windfury's extra attacks give). Now the Stat Lab asks that tab's math for the best setup and uses it, so the two can't disagree. The DPS view counts that buff's totem too: Windfury Totem's extra attacks, or Flametongue Totem's fire (Flametongue Totem is a Fire totem, so Searing Totem leaves the mix with it). Windfury's extra attacks can also crit and start Flurry, like on the Weapon Buffs tab.
- **The Stat Lab "Buffs" view is gone.** It was a weaker copy of the Weapon Buffs tab. Five view buttons now: Stats, DPS, Weights, Spells, Talents.
- **Pick your weapon buff** with the first button under the DPS view: **Best: Windfury** (the Weapon Buffs tab's pick), then click for Windfury, Rockbiter, Flametongue, Frostbrand and back to the best. Each buff comes with its own best totem. One saved setting for the whole Stat Lab (DPS, Weights, Stats, the 100-fight sim), for example no Rockbiter in a dungeon, for the threat. A pick that isn't the best shows in orange. The Stats view has a **Weapon buff** row too, and the grey line under the list names the setup.
- **Fight length:** `Fight [-] 2:00 [+]` instead of a slider (the bar was only about 6 pixels wide, smaller than its knob, so the knob seemed to move the wrong way). The mouse wheel works on it.
- **Dodge and parry count for damage.** With Improved Stormstrike ("Stormstrike's cooldown has a 50/100% chance to reset each time you Dodge or Parry"), every dodge or parry can give you Stormstrike back early. The math already counted it (Hits on you × dodge + parry × reset chance); now it shows: the Stats group is called **Dodge and parry** (hover for the resets a minute, the extra Stormstrikes and the DPS they add), and **Dodge** and **Parry** have rows on the Weights view (and in the Pawn scale). Spirit Weapons is what lets a Shaman parry; Anticipation adds dodge. 🔶 Agility also gives dodge in the Stat Lab, at the same Agility per 1% as melee crit (Classic rule, not checked in Forever).
- **Rage of the Farseer stacks with Flurry** (Angel checked in game), so the "not tested" note is gone.
- **Racials for every Shaman race** (Dwarf, Orc, Tauren, Troll, Windshaper Skyborne), read from your spell book, with web guide numbers only as a backup:
  - The Beast switch is now an **enemy type** switch: **Beast** for a Dwarf (Big Game Hunter) or Troll (Beast Slaying), **Elemental** for a Windshaper Skyborne (Elemental Insight, +5%).
  - **Blood Fury** (Orc: +10% attack power and spell power for 15 sec) and **Berserking** (Troll: +10% attack and casting speed for 10 sec) are pressed with the **Cooldowns** switch.
  - Wind Blessed (Skyborne haste) is already in the swing speed the game gives. Tauren Endurance is health only.
- **Buff kit defaults** (Angel: careful which buffs are on by default): **Solo** = only your own Strength of Earth Totem once your level has it (Grace of Air for Caster and Healer), no food. **Dungeon** = the class buffs and your totem, no elixirs, no food. New **Clear** button: every kit buff off, Strength of Earth too. A kit you last set with Solo or Dungeon is set again once with the new rules.
- **The 4 talents under the sliders are gone.** The **Talents** button on the left lists every talent your style can reach, and its **Real** button puts your own talents back.
- No new files: a `/reload` is enough.

## Stat Lab: 100 simulated fights and the buff kit (v0.39.0)

Step 2 of Angel's Stat Lab refresh (2026-12-07).

- **Run 100 fights** (top of the DPS view). The rest of the Stat Lab is math: one perfect average fight. The sim plays out 100 fights of your fight length and rolls the dice for every swing and cast: does it land, does it crit, how much (the damage range), does Windfury go off, and when the fight ends partway through your next Stormstrike. What you cast and how often is the same plan as the math, so on average the two agree (within about 1%); the sim adds the luck. You get the average for Now and Try, the worst and best fight, the middle 80% of fights, and how often Try beat Now.
- **Same dice for Now and Try:** fight 7 of Now and fight 7 of Try use the same random numbers, so the difference is your change, not luck. Every run uses the same 100 sets of dice, so running again with nothing changed gives the same answer.
- **Only when you click.** Nothing runs when you log in or open the window. It works out 4 fights a frame (about half a second), so the game never stalls. Change anything (a slider, an item, a talent, a switch, the enemy, the fight length) and the row says **out of date**: click it to run again.
- **A copy of your stats (On me now).** When you click Run, the Stat Lab keeps a copy of your stats with the buffs on you then. If a buff runs out before your next run, the next run still uses the copy, so it stays fair. The **Stats copied at ...** row: click to read your stats and buffs again.
- **Buffs that run out soon:** an orange row names stat buffs with less than 3 minutes left. A buff with less time left than the fight is only counted in the sim until it runs out.
- **Buff kit** (third Buffs choice in the top bar, and the **Buffs** button in the left box). "Now" = your gear only plus the buffs you switch on: class buffs (Blessing of Might and Kings, Battle Shout, Mark of the Wild, Arcane Intellect, Divine Spirit, Leader of the Pack, Moonkin Aura, Trueshot Aura), totems (Strength of Earth, Grace of Air), elixirs, flasks and food (one food at a time), and world buffs. **Start from Solo / Dungeon / Raid** switches on a set for your play style; change any of them after. **White** numbers were read from that buff on you in game (the addon remembers them); **grey** ones are web numbers (old Classic, highest rank), not checked in Forever yet, until you've had the buff once. Windfury and Flametongue Totem are not in the kit; they're on the Weapon Buffs tab.
- New file **Math/FightSim.lua**: the game only loads new files at start-up, so **restart the game** (a /reload is not enough) after installing this version.

## Stat Lab: new name and a face lift (v0.38.0)

Angel asked (2026-12-07) for the Sim Lab to become the place for stats and weights, cleaner to read, without losing anything. It's now called the **Stat Lab**.

- **Opens on Stats.** The view buttons are Stats, DPS (was Total), Weights, Spells, Buffs, Talents.
- **Top bar in two rows:** the item (box, name, Other slot, Clear), then the fight (Melee / Caster / Healer, **Same level / Raid boss**, **With buffs / Gear only**, Fight length). The old "vs Same level" and "With buffs" buttons are now two-way switches, and the two rows that used to sit on top of every list are one grey line under it.
- **Fight length per enemy:** 10 sec to 1 min against a same level mob, 30 sec to 5 min against a raid boss (starts at 2 min). Each enemy keeps its own.
- **Stats view in groups:** Melee (with your main-hand weapon and melee hit, which used to be on the Weapon Buffs tab), Spells, Mana, Defense, Racials. Hover any stat for **where it comes from**: base, each gear slot, each buff, talents. The hit tooltip lists talents and racials like Artisan's Precision.
- **Racials** are read from your spell book, like talents. A Dwarf's Artisan's Precision (+1% hit) is already inside the game's own hit number, so the math always had it; now you can see it. Big Game Hunter (+5% vs Beasts) counts when you switch on **Beast** under the DPS view (not vs a raid boss).
- **DPS view:** the mix switches are now buttons under the list. **Shield: Lightning / Water / Off** for every play style (Water needs the Water Shield talent). The **Hits on you** slider says how often the enemy hits you: it starts at the mob's swing speed (/es swing) for a same level mob and at 0 for a raid boss (the tank takes the hits). Lightning Shield balls, Water Shield globes and Stormstrike resets from dodges and parries all use it. Lightning Shield now counts one ball per hit, and every 3 balls cost one cast (the shield lasts 10 min, so left-over balls carry into the next fight).
- **Weights view:** every stat has a **cap tag**. Strength, Intellect, Spell Power and Attack Power never cap; crit's cap is far away; hit shows how far you are from the cap (or that you're over it). Caps are Classic numbers until Forever's are known.
- The "quiet start" from v0.36.1 (heavy startup work waits 12 sec after you load in) was only on Angel's PC; it's in the addon itself now.

## Weapon Buffs tab, cleaned up (v0.37.0)

Angel asked for a tab you can read at a glance.

- **One row per weapon buff**, best first. Two columns: DPS added with Windfury Totem and with Flametongue Totem. The best one is green, and the grey line under each name says which totem goes with it and how far behind the best it is.
- **Strength of Earth is counted as down** (it's your normal earth totem). One row says if the best changes when you use your earth slot for something else: green "Earth Totem buff does not adjust best weapon buff", or orange "... adjusts best weapon buff: X without it" (v0.40.1 wording). Its tooltip explains why and lists every buff with and without it.
- **Attack power or spell power needed to change the best buff**: the addon runs the same comparison again with more and less attack power, and more and less spell power, and finds where a different weapon buff wins (to within 1 point). The row shows the amounts, the tooltip shows the new best setup and its DPS. It's worked out once and remembered until your stats change.
- **Moved into the row tooltips:** the No totem numbers, the totem on its own, the two Burst tables (good and best swing), Flurry and Elemental Devastation, the totem rules, the talents used.
- **Removed:** the Stormstrike, Searing Totem and Maelstrom switches (Stormstrike's weapon hit and the extra Maelstrom bolts are always counted; Searing Totem never is, it does the same damage with any buff), and the "Numbers used" list (Sim Lab, Stats shows all of it; your weapon is in the Main hand box at the top). The Inspect tab still shows another player's numbers.
- "Post to chat" now says "SoE down" and uses those numbers.

## Tidier Sim Lab, wider and taller window (v0.36.0)

- **How you play** (Melee / Caster / Healer) and **Fight** length moved up into the Sim Lab's top bar, under vs Same level / With buffs / Clear. The left box is now only your stats and talents, so it's shorter.
- **Resize, three ways:** drag the **right edge** to make the window wider, the **bottom edge** to make it taller (a thin gold line shows when your mouse is on it). The lists on every page get the extra room; text stays the same size. The **corner** still makes everything bigger or smaller, like before. Right-click the corner to go back to normal.
- The SP Test page only gets taller (its boxes on the right keep their size).

## Every talent you could take, your shield, inspect spec (v0.35.0)

- The Sim Lab's left box has two buttons at the top: **Stats** (the sliders and your 4 main talents) and **Talents**. Talents lists every talent your play style can reach that changes your numbers, also ones you haven't taken. Melee, for example, can try Elemental Devastation, Concussion, Convection, Elemental Focus (Elemental rows 1-4) and Tidal Focus, Mindfulness, Totemic Focus, Water Shield (Restoration rows 1-4). Prev / Next pages through them.
- The top line shows "Points 45/42 · 0/34/11" (used / you have at your level · Elemental / Enhancement / Restoration). It says "can't exist" if a tried build breaks the rules: each row of a tree needs 5 more points in that tree, and you can't use more points than your level gives. Hover it for details.
- Trying **Thundering Strikes** now changes your crit, and **Tidal Focus** your hit (before, only the game's own number had them).
- The **Shield** switch now starts on the shield you have on (or had on last), so a Melee shaman with Water Shield up gets Water Shield in the math. Click to compare.
- **Inspect** shows the other shaman's spec: the tree whose bottom talent they have, else the tree with the most points. It also shows their whole total as Melee, Caster or Healer, not only weapon buffs.

## Talents for Caster and Healer too (v0.34.0)

- The **YOUR TALENTS** rows in the Sim Lab now follow **How you play**: Melee shows Mental Dexterity, Mental Quickness, Elemental Weapons, Spirit Weapons; Caster shows Concussion, Call of Thunder, Lightning Overload, Elemental Fury; Healer shows Purification, Healing Way, Tidal Mastery, Water Shield. Every other talent is still in the Talents view on the right.
- **Fixed:** Eye of the Storm and Healing Focus ("a 70% chance to not lose casting time") were read as +70% damage and +70% healing. They change no numbers now.
- **Water Shield** (Resto talent): mana back when a mob hits you or one of your spells crits (2% of your max mana a globe). Only one shield can be up, so the mix has a **Shield** switch (Water or Lightning). Casters and Healers use Water Shield until you click; Melee keeps Lightning Shield. Guess: "one globe every few seconds" = 3 sec. It costs no mana, so we count that you recast it when it's empty.
- **Chain Lightning** in the Caster mix (switch, on by default): cast every time its 6 sec cooldown is up, Lightning Bolt the rest. With Lightning Mastery (Cooldowns on) the cooldown is gone, so you cast it all the time while that's up if it does more per second. More enemies: the Enemies button on the Spells tab.
- **Call of Flame**: Flame Shock lasts 9 sec longer, so it's recast less often (more damage per mana).
- Totemic Focus was already counted (cheaper totems).
- The full map of which talents each spec can reach is in `docs/talent-map.md`.

## December 2026 Shaman class tuning (v0.32.0, fixed in v0.33.0)

Blizzard's class tuning hotfix (goes live Dec 4 or Monday Dec 7):

- **Call of Thunder** now also makes Lightning Bolt and Chain Lightning cost 50% less mana. Your spell tooltips show the real cost, so the Spells tab and the per-mana numbers change by themselves once it's live. The Sim Lab uses the 50% when you try Call of Thunder on or off.
- **Lightning Mastery** cooldown is 2 min (was 3). With the Sim Lab "Cooldowns" switch on, a long fight now uses it again every 2 min. The addon asks the game for the cooldown first.
- **Maelstrom Weapon** now also gives +1/3/5/7/9% spell hit (by rank), and each stack makes your next Lightning Bolt do 3/6/9/12/15% more damage (by rank). The live 5/5 tooltip (Dec 5) says "...by 20% and to increase its damage by 15%. Stacks up to 5 times": both numbers are per stack, like the 20% (5 x 20% = free). You cast the bolt at 5 stacks, so at 5/5 every Maelstrom bolt does +75% (Sim Lab and Weapon Buffs tab). v0.33.0 fixed this: v0.32.0 counted only +15%. The spell hit helps every spell, mostly against bosses.
- Once the hotfix is live, the game's own spell hit number already has Maelstrom's hit in it, so the addon doesn't add it twice. How it tells: the game's talent text mentions spell hit, or your spell hit is higher than your melee hit. If it can't tell, it guesses "not live" before Dec 7 and "live" after.
- `/es tuning` prints which of these changes your game has right now.
- The talent texts for Call of Thunder and Maelstrom Weapon in `Data/TalentData.lua` now match the live tooltips (Angel's screenshots, Dec 5). The talent reader now also understands "...by 5% and reduces their Mana cost by 50%" (a number with no spell name).

## Strength of Earth in the weapon buff comparison (v0.31.0)

Strength of Earth Totem costs mana, so you don't always drop it. The
Weapon Buffs tab now shows both:

- **Steady, WITHOUT Strength of Earth**: the main table. If the totem is
  down right now, its attack power is taken out first.
- **Steady, WITH Strength of Earth Totem down**: the same table with the
  totem's Strength added (from your tooltip, or from the buff if it's on
  you). Each buff says how much the totem adds, and a summary row says if
  the best setup changes.

Why it matters: Strength is attack power, and Windfury's extra attacks
grow with attack power, while Rockbiter's bonus stays the same.
`/es setup` and "Post to chat" show both. The Inspect tab shows the other
Shaman's buffs with Strength of Earth too (their rank for their level).

🔶 1 Strength = 2 attack power is the Classic rule for Shamans, not tested
in Forever yet.

## Flurry and Elemental Devastation in the weapon buff comparison (v0.30.0)

Your ideas (in game, v0.29.0 wasn't loaded yet, so the bolts weren't showing):

- **Flurry:** Windfury's extra attacks can crit too, and every crit starts Flurry. So with Windfury you swing a bit faster. The Weapon Buffs tab now counts that in "Your swings". 🔶 Not counted: extra attacks using up Flurry charges (a Classic rule, not tested in Forever).
- **Elemental Devastation:** spell crits give you melee crit. Counted spells: Earth Shock on about **70%** of its cooldowns (you hold back a bit to save mana), plus the free Maelstrom bolts. Windfury = more bolts = a little more melee crit, which also means more Flurry.
- Each row is worked out on its own, a few rounds, because more crit means more Flurry, means more swings, means more bolts, means more crit.
- New info rows at the bottom of the tab show your Flurry and Devastation numbers. Hover a row to see "Flurry: you swing faster by" and "Elemental Devastation: melee crit" for that buff.
- **75 swings** is the new default (`/es swings 75`). It only changes the "over N swings" lines in the hover box, not the DPS numbers, which are per second.
- Already counted before: **Thundering Strikes** (your crit is read from the game) and **Call of Flame** (Spells tab, Flame Shock, Fire Nova, Searing and Magma Totem).

## Windfury gives more Maelstrom bolts (v0.29.0)

Your idea: Windfury's extra attacks are melee hits too, so each one can give a **Maelstrom Weapon** stack. More stacks means more free, instant Lightning Bolts, so Windfury might beat Rockbiter once you count them.

Before, the **Sim Lab** already counted this, but the **Weapon Buffs** comparison did not. Now it does:

- For every weapon buff + totem, the addon works out how many **extra** attacks land each second (Windfury Weapon: 2 per proc, Windfury Totem: 1 per proc, also from Stormstrike if that switch is on).
- Each one that lands has your Maelstrom chance (from your talent text) to give a stack. Every 5 stacks = one free Lightning Bolt, cast right away, none wasted.
- That bolt damage is added to the buff's DPS. Hover a row to see it as "More Maelstrom bolts (+N a minute)".
- Only the **extra** bolts count. The bolts your normal swings give you are the same with any buff, so they're left out (like before).
- Rockbiter, Flametongue and Frostbrand give no extra attacks, so they get no extra bolts (unless Windfury Totem is down).
- New switch row "Extra Maelstrom bolts" (on by default), also `/es maelstrom`. It only does something if you have the Maelstrom Weapon talent.

Not tested in game: the talent says the chance is "based on weapon speed"; we use the % in the talent text as the chance per hit.

## Mana Spring ticks from the buff (v0.27.0)

`/es manatest` in game showed it: **Forever hides your mana number from addons**, even out of combat (`UnitPower` is a secret value, `C_Secrets.ShouldUnitPowerBeSecret` says true). The blue bar can show it, but no addon can do math with it. So ticks can't be read from mana.

What Forever does show is a **"Mana Spring" buff on you while you're in the totem's range**. So now: every 2 seconds after the totem lands (when it gives mana), if the buff is on you, that counts as one tick you got. The tooltip says "Ticks you got: 6 of 7 so far". This also counts a tick when your mana is full (the addon can't tell). If the game hides your buffs in combat, those ticks are listed as not counted. The mana recorder is off now; `/es manatest record` turns it on until `/reload`.

## Shaman patch (v0.14.0)

The shaman changes are live (Angel saw them in game on 2026-11-13). What changed in the addon:

- **Stormstrike:** 100% weapon damage, 8 sec cooldown when the tooltip doesn't say (the tooltip still wins).
- **Mental Dexterity:** 100% of Intellect as attack power at max rank (33 / 66 / 100%). The talent text still wins.
- **Mental Quickness:** 30% of Intellect as spell power at max rank, split evenly over the ranks the game says it has. The talent text still wins.
- **Windfury Totem:** the totem gives fewer extra attacks than the weapon (one instead of two). The number is read from the totem's tooltip; if the text has no number, the totem counts as 1 and the weapon as 2.
- **Totem rules:** the totem that matches your weapon buff stacks with it, but a player only gets **one** of Windfury Totem or Flametongue Totem: the one dropped **last** overwrites the other's buff (both stay on the floor).
- **Best setup** (Weapon Buffs tab, or `/es setup`): every weapon buff with no totem, Windfury Totem, or Flametongue Totem. Since v0.23.0 this only counts what the buff and totem change (see below).
- **Wasted totem warning:** if your Windfury Totem and Flametongue Totem are down at the same time, you get a red chat message, a red line on the Totems tab, and the wasted bar turns red. It says which one is active (the one you dropped last), which one is wasted, and whether you should drop the other one again (the one matching your weapon buff is the one to keep). `/es wastedwarn off` turns it off.

Not in the math: **Maelstrom Weapon** (its proc chance went down in the patch; the addon doesn't use it yet).

## Ranks that are never worth casting (v0.19.0)

Angel's idea (2026-11-29): once you learn a new rank, some older ranks have no upside left. A rank still has a reason to cast if it has **at least one** of these: more per cast (damage or healing), better per mana, or a quicker cast. If another rank you **know right now** is at least as good on all three (and really better on one), the old rank is marked **never worth casting** in red.

- **Per mana uses the same 3% rule** as "best per mana": 1.43 vs 1.41 counts as the same, so the rank that hits harder wins.
- **Spells and Healing tabs:** the rank's row says "never worth casting" (red, greyed out). Hover it to see which rank beats it and the three numbers side by side. This is different from the grey "low rank" label, which only means the rank is too slow to be picked as best.
- **Weapon Buffs and Totems tabs:** these tabs only show your top rank, so a new section lists the older ranks you still know that are never worth casting (for example Rockbiter Rank 1 once you have Rank 4).
- **Elemental Focus:** each damage spell has a 10% chance to make your next one free. A cheaper rank is a cheaper way to try for that, so with this talent a beaten rank that costs less is marked **only to fish for Clearcasting** (gold) instead of never.
- The one real exception, written in the tooltip: if you don't have enough mana left for the better rank.
- Only ranks you know at your level are compared, so the answer changes as you level. Not checked in game yet.

## Weapon Buffs tab, simplified (v0.20.0)

The game has released, so some rules are settled now (Angel, in game). They aren't settings any more:

- **Windfury Totem stacks with Windfury Weapon, Flametongue Totem stacks with Flametongue Weapon.** Always on, no toggle.
- **You only get one of Windfury Totem or Flametongue Totem.** The one placed last (by you or another Shaman) replaces the other. So the tab shows each weapon buff three ways: with no totem, with Windfury Totem, and with Flametongue Totem.
- **Only your own damage counts.** The "other melee in your party" setting is gone: for a party, Windfury Totem is always the one to use (no other class has lots of spell power and auto attacks).
- **Flametongue spell power:** uses the share measured in game from tooltips (about 10% of Fire spell power). The "Flametongue spell power bonus" setting is gone. A saved SP Test result for Flametongue still wins.
- **Enemies moved to the Spells tab.** A new **Enemies** button (1 to 5) at the bottom of the Spells tab. Fire Nova, **Magma Totem** (new on this tab) and Chain Lightning then show their Damage, Per Mana and DPS for all the enemies they hit. With 2 or more enemies they can be picked as best. Chain Lightning reads how many targets it hits and how much each jump loses from its tooltip; if the tooltip doesn't say, it uses the old Classic rule (3 targets, 30% less per jump), marked with **?**.

## Weapon Buffs: only what the buff changes, plus burst (v0.23.0)

Angel's question: "If I run around the world with Rockbiter, Windfury or Flametongue Weapon, which one adds the most to my damage?" Before, the top table ran the Sim Lab's whole damage mix, so Earth Shock, Flame Shock, Lightning Shield, Stormstrike and Searing Totem were in the totals. Those spells did the same damage with every buff, so they made the numbers bigger without changing which buff won, except Searing Totem: it only fits next to Windfury Totem or no totem (Flametongue Totem takes the Fire spot), so it tilted the answer away from Flametongue Totem.

Now the tab counts only:

- **Your auto-attack swings**, with the weapon buff and one totem (and the extra attacks Windfury gives you). Flurry's faster swings are counted if you have it.
- **Stormstrike's weapon hit** (switch, **on** by default): Stormstrike hits with your weapon, so Rockbiter's attack power makes it bigger, and Flametongue fire and Windfury can go off on it like on a swing (old Classic rule, not tested in Forever yet). Only what the BUFF adds to it is counted, not Stormstrike's own damage. Click the row, or `/es stormstrike`.
- **Searing Totem** (switch, **off** by default): solo it often costs too much mana for short fights. Switch it on for long fights or groups; it's then added to the No totem and Windfury Totem columns only. Click the row, or `/es searing`.

Shocks, Lightning Shield and Lightning Bolt are never counted here (the Sim Lab still has your whole mix). Magma Totem isn't used here any more either.

**Burst** is one lucky swing and everything it sets off, plain weapon damage included:

- **Good swing:** it lands and crits, and every proc goes off (Windfury Weapon, Windfury Totem, Frostbrand). The extra attacks land and crit at your normal chances.
- **Best swing:** all of that and every hit crits (extra attacks and fire too). Windfury Weapon + Windfury Totem going off together on one swing is very rare, but Angel has seen it.
- Each burst number says how often it happens ("about 1 in 89 swings"). The steady table is still the main answer: over many swings the luck evens out.

## Spells tab: Burst column and Stormstrike (v0.17.0)

Angel asked (2026-11-29) why Stormstrike looked weak on the Spells tab. The **DPS** column means "if this was the only thing you pressed, every time it's ready", so an 8 sec cooldown makes it look low. Two changes:

- **New Burst column:** damage per second of **your** time (damage ÷ its cast time, or the 1.5 sec global cooldown). Stormstrike is instant and your weapon keeps swinging, so it's near the top here. Hover the **DPS** or **Burst** title for a short explanation.
- **Stormstrike counts its +20% bonus** on your next Earth Shock (your best Earth Shock rank, read from the tooltip). Its Damage, Per Mana, DPS and Burst include it, and the tooltip shows the hit and the bonus separately. The Earth Shock rows don't include it, so it's only counted once. The Sim Lab doesn't count this bonus yet.
- **Fixed the little empty boxes** in tooltips: the orange "not tested in Forever" diamond can't be drawn by the game's font, so it's now a small yellow **?** icon. Arrows (→) were replaced with words for the same reason.

## Talents in the math (v0.16.0)

Angel asked (2026-11-29) for more talents to count, for you **and** for players you inspect. The addon still reads **how much** each talent does from the talent's own text in the game, so nothing here is a typed-in number. What it can read now:

- **Stronger spells and totems** (like before): Improved Lightning Shield (Lightning Shield balls), Purification ("your healing spells"), and talents that make Mana Spring or Healing Stream Totem stronger.
- **Cheaper spells and totems**: talents that say "mana cost of your totems" or "of your healing spells" now count for every totem or every heal.
- **Faster casts**: "reduces the casting time of your Healing Wave by 0.1 sec" style talents change the cast time (and so the DPS / HPS).
- **More crit on some spells**: Tidal Mastery style "critical effect chance of your healing spells". The game's crit number doesn't include these, so the addon adds them on top.
- **Mana regen while fighting**: Mindfulness and Improved Stormstrike ("N% of your mana regeneration continues while casting"). The Sim Lab now counts mana that comes back during the fight, and has a new **Spirit** weight and a "Fighting non-stop, you run out after" row (Total view).
- **Mana Tide Totem**: if you have it, its mana is added to "how long until you run out".

How much 1 Spirit gives: the addon **measures** it on your character. When your Spirit changes (a buff, a new item) and your Intellect stays the same, it divides the change in mana regen by the change in Spirit. Until then it uses the old Classic rule (🔶 0.1 mana a second per Spirit).

`/es talents` prints what it read from each of these talents and your mana regen as the game reports it. 🔶 To check in game: the exact talent texts, whether your tooltips already include these talents (the addon assumes yes, like Elemental Weapons), and whether your regen while casting really shows 100% with Mindfulness + Improved Stormstrike.

## What the DPS column means (Spells tab)

**DPS = the damage per second you get if you cast that spell every time it's ready.** It used to divide every instant spell by the 1.5 sec global cooldown, as if you could cast it back to back, which made shocks and Stormstrike look far too strong. Now it divides by the slowest of:

- the cast time (or 1.5 sec for an instant spell),
- the cooldown (all shocks share one 6 sec cooldown; Stormstrike 8 sec, or what its tooltip says),
- how long the damage over time lasts (Flame Shock: 12 sec, because casting it again sooner just replaces it; 🔶 Classic rule, not tested in Forever yet).

Hover a row to see the parts: a normal hit, a crit, the average for your crit chance, what lands right away and what comes over time, and how many seconds of your own time it takes (the rest are free for other spells). The Sim Lab's damage mix already worked this way.

## Commands

| Type | What it does |
|------|--------------|
| `/es` | Open or close the window |
| `/es spells` | Open the Spell Efficiency tab |
| `/es healing` / `/es totems` | Open the Healing or Totems tab |
| `/es sim` | Open the Sim Lab |
| `/es test` | Open the Spell Power Test |
| `/es changes` | Checks the game values the addon watches (Stormstrike, Windfury, Rockbiter, the Mental Dexterity / Mental Quickness / Elemental Weapons / Spirit Weapons talent text if readable, and your points in talents that change tooltips) and lists any that changed since last time. This also runs by itself a few seconds after you log in, and only prints if something changed |
| `/es meter` | Prints what the game's damage meter tells addons (send a screenshot so we can read hits from it later) |
| `/es log on` / `off` / `last` / `clear` | Fight log: after each fight, saves your real damage from the game's meter next to what the sim expected (off until you turn it on) |
| `/es inspect` | Inspect your target and open the Inspect tab |
| `/es minimap` | Show or hide the minimap button |
| `/es minimap reset` | Put the minimap button back in its first spot and unlock it |
| `/es buffs` | Print each buff on you and the stats the addon read from it (to check what "Gear only" takes out) |
| `/es talents` | Print which of your talents change the spells, totems, weapon buffs and mana regen the addon uses, and by how much (read from each talent's text), plus your mana regen as the game reports it |
| `/es tuning` | Print which parts of the December 2026 Shaman tuning (Call of Thunder, Lightning Mastery, Maelstrom Weapon) your game has right now |
| `/es check` | Print what the addon could read from the game (helps find problems) |
| `/es sound` (or `on` / `off`) | Turn the Windfury proc sound on or off (on by default) |
| `/es sound test` | Test mode: prints what the game tells the addon, so you can see if Windfury procs are detected |
| `/es tm` | Totem mode on or off (the small totem box) |
| `/es tm options` | Totem mode options: lock, size, background, when it shows |
| `/es tm lock`, `/es tm unlock`, `/es tm reset` | Lock the box, unlock it, or put it back in the middle at normal size |
| `/es tm size 80`, `/es tm bg 40` | Box size in % (50 to 200) and background darkness in % (0 to 100) |
| `/es totemtest` | Test mode for the totem timer: prints every step (totem placed, tick seen, totem gone) so we can see what Forever tells addons |
| `/es totemtest clear` | Wipe the totem log |
| `/es sptooltip on` / `off` | Tell the addon whether your spell tooltips already include spell power |
| `/es swings 50` | How many swings the weapon buff test uses |
| `/es setup` | Print the best weapon buff + totem setups in chat (Strength of Earth down; steady DPS and burst) |
| `/es aoe 3` | Enemies in the fight (same as the Enemies button on the Spells tab): Fire Nova, Magma Totem, Chain Lightning |
| `/es wastedwarn on` / `off` | Warn when Windfury Totem and Flametongue Totem are both down |

## Where the numbers come from

**From the game (real Forever data):**
- Spell names, mana costs, cast times and base damage (read from each spell's tooltip text)
- The level each rank is learned at (from the game, or from your class trainer once you open it)
- Your mana, spell power, crit, hit, attack power and weapon
- Another player's gear and weapon (when inspected)

**Old Classic rules, used until we can test them in Forever** (all in `Math/Spells.lua` and `Math/Imbues.lua` under `RULES`, so they're easy to change):
- Tooltips already include your spell power (Angel saw this in Forever), so the math takes that part out before adding spell power back. `/es sptooltip off` turns this off.
- Stormstrike does 100% weapon damage every 8 sec if its tooltip doesn't say (Angel, in game after the patch, 2026-11-13)
- Mental Dexterity gives 100% of Intellect as attack power at max rank, Mental Quickness 30% as spell power, if the talent text can't be read (Angel, same day)
- When both Windfury Totem and Flametongue Totem are down, the one dropped last overwrites the other's buff (Angel, in game 2026-11-13). The addon tests one totem at a time
- How much spell power each spell gets (cast time ÷ 3.5), and the penalty for ranks learned before level 20. **You can replace this with your own measured number on the SP Test tab.**
- Damage over time ticks every 3 sec (so Flame Shock has 4 ticks). You can change the number of ticks on the SP Test tab
- 96% base spell hit, 5% melee miss, 5% dodge
- Crits: +50% for spells, +100% for melee
- 14 attack power = 1 DPS
- Flametongue's tooltip range covers 1.0 to 4.0 speed weapons
- Flametongue gets 0% of your spell power (people say it gets some; not tested, so it's a setting)
- Frostbrand procs about 9 times a minute when its tooltip doesn't give a chance
- Windfury's extra attacks can't proc Windfury again; with the totem stacking, each rolls its own chance
- If Rockbiter is on your weapon now, the addon takes its attack power out of your stats before testing
- For inspected players: their base stats, attack power and crit are estimated from their level and gear

**Talents inside your tooltips (v0.12.0):** the game writes YOUR talents into YOUR spell tooltips (with Elemental Weapons, your Rockbiter tooltip shows a bigger number). The addon reads each talent's own text, finds "your Rockbiter Weapon by 14%"-style numbers, takes your talents out of the tooltip, and puts in the talents of the character it's working out: your own (no change), the Sim Lab ticks, or an inspected player's (if the game lets us read them; otherwise "counted as none", shown on the Inspect tab). Mana cost talents ("mana cost of your Shock spells by 4%") work the same way. 🔶 Unverified: that a talent's text shows the total for the points you have, and that two talents on one spell add up. `/es talents` prints what was read.

**Not counted yet:** buffs on inspected players (other totems, food), and talents that change a spell by a flat number instead of a % (they're flagged in the spell's tooltip).

## "Highest rank for your level"

The addon assumes you bought the highest rank you can learn at your level. It finds ranks three ways:
1. Your spellbook (always right for ranks you know)
2. Your class trainer: **open the Shaman trainer once** and the addon saves every rank and its level
3. A starting list of old Classic spell IDs. Any ID the game doesn't recognise is skipped.

So if a rank you should have is missing, visit your trainer once.

## Game data export: `/es export` (v0.20.0)

Saves your real Forever data to a file so the addon can be built from facts instead of guesses. Nothing extra to install: it's part of the addon now (same idea as the Libram Export helper in the Paladin addon).

1. Type `/es export` out of combat. Wait about 3 seconds for "all done!".
2. Type `/reload` (this is when the game writes the file).
3. The file is `World of Warcraft\_forever_\WTF\Account\<YOUR ACCOUNT>\SavedVariables\TheEarthenShrink.lua`. Look for `EarthenShrinkExportDB` inside it.

What it saves: every spell and rank in your spellbook (tooltip, mana cost, cast time), all three talent trees with the tooltip text for **every rank** of every talent (even ones you don't have), your stats, gear, weapon buff, totems and buffs.

- `/es export nogear` saves under another name (any word), so you can save a few versions.
- `/es export status` lists what's saved. `/es export clear` deletes it all (then `/reload`) to keep the file small.

## Real talent numbers and Elemental talents (v0.21.0)

Built from Angel's `/es export` (2026-11-29). `Data/TalentData.lua` has the game's text for **every rank** of all 50 Shaman talents.

**Fixes found with the export:**
- The game gives a talent's **rank 1 text** no matter how many points you have. So Flurry 5/5 was counted as +6% attack speed (really +30%), the hit breakdown showed Tidal Focus 5/5 as +1% hit (really +5%), and talent numbers for inspect and the Sim Lab were too small. The addon now uses the text for your real points.
- Talents you press (Stormstrike, Lightning Mastery) were read as always on. Stormstrike's "+20% on your next Lightning Bolt" was counted on every Lightning Bolt for inspect and the Sim Lab. They're skipped now.
- Improved Stormstrike's Forever text is "a 50/100% chance to gain 50% mana regeneration while casting for 15 sec". Stormstrike every 8 sec keeps it up, so it counts as chance x 50%.

**New in the math (all from the talent text):**
- Concussion (damage), Convection (mana), Call of Thunder (crit), Elemental Alacrity (cast time), Call of Flame (Searing, Magma, Flame Shock, Fire Nova), Trial by Fire (Fire Nova), Reverberation (shock cooldown).
- **Elemental Fury:** crits do +100% instead of +50%.
- **Lightning Overload:** 30% chance of a free half-damage copy = +15% Lightning Bolt and Chain Lightning damage on average.
- **Elemental Devastation:** in the Melee mix, your direct damage spell crits give melee crit for 10 sec. Uptime = chance that one of your direct spells in the last 10 sec crit. That makes spell crit worth more in the stat weights.
- **Elemental Focus:** 10% of your damage spells are free, so their mana is cut by 10% (spending it on a big spell saves even more).

**Sim Lab "Talents" view:** a new button on the right. Every talent the math uses, sorted by how much it adds to your total (All pts = all points vs none, Per pt = per point). Click a talent to try one more point (back to 0 after max). "Real" on the left undoes it.

Not checked in game yet: whether spell tooltips already include Concussion / Call of Flame (the addon assumes they do, like Elemental Weapons), and whether tooltips show the shorter shock cooldown.

## Enhancement talents in the Sim Lab mix (v0.22.0)

From the talent review (`docs/talent-review.md`). These talents change how Enhancement plays, so the Melee mix now has them:

- **Maelstrom Weapon:** every melee hit that lands (swings, Windfury extra attacks, Stormstrike) has the talent's chance (62% at 5/5) to give a stack. 5 stacks = an instant, free Lightning Bolt. The mix has a new line "Lightning Bolt (Maelstrom)": one bolt per 5 stacks. It costs no mana, so running low on mana never cuts it, and it makes Spell Power and Intellect worth more for melee. Stacks left at the end of a fight carry into the next one, so this is the average over many fights.
- **Stormstrike's +20%:** each Stormstrike makes your next Earth Shock or Lightning Bolt hit 20% harder. It goes on your biggest one (Earth Shock when it's in the mix). When Stormstrike comes faster than those spells, the extra buffs are wasted (a new Stormstrike replaces the old buff).
- **Improved Stormstrike resets:** each dodge or parry can reset Stormstrike. Uses your dodge and parry from the game (Anticipation and Spirit Weapons are in them) and how fast the mob hits you (`/es swing`). Stormstrike's line shows how often you really get it.
- **Ancestral Knowledge:** Intellect you add in the Sim Lab (sliders, items, stat weights) gets the +2 to 10%. Your own Intellect already has it, so it isn't added twice.
- **New switches under "Your mix":**
  - **Earth Shock on / off.** Off = you skip Earth Shock to save mana. Compare the total and the mana line.
  - **Cooldowns on / off.** On = you press Rage of the Farseer (+30% attack speed for 25 sec) and Lightning Mastery (faster bolts for 15 sec, Caster mix) this fight. Off (default) = a normal fight.

Not checked in game yet: what "based on weapon speed" means for the Maelstrom chance, and whether Rage of the Farseer adds on top of Flurry.
