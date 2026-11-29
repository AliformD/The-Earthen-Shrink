# Talent review: which talents change the Sim Lab math?

Written 2026-11-29 from Angel's `/es export` (WoW Forever 1.60.1 build 71139, level 51 Enhancement).
Every talent text below is the game's own text from that export, so it is Forever data, not Classic.

This is a **read and report** pass. Nothing in the addon was changed. Angel decides what to build next.

## How to read this

**Angel has** = your points when you exported.

**In the addon now?**
- **Yes**: the math already counts it.
- **In tooltip**: the game already puts this talent into the spell's tooltip (its damage, mana cost or cooldown). The addon reads tooltips, so for *your own* character it is counted without any extra code. It only needs code for "what if I change my talents" in Sim Lab, or for inspecting someone else.
- **Partly**: counted, but something is missing or wrong.
- **No**: not counted at all.
- **Other thread**: the thread "Export game data and add Elemental talents" is adding it right now (Concussion, Convection, Call of Thunder, Elemental Alacrity, Call of Flame, Trial by Fire, Reverberation, Elemental Fury, Lightning Overload, Elemental Devastation, Elemental Focus, plus a fix so every talent reads the right rank).

**Impact** (how much it can move your DPS, healing, mana or stat weights):
- **Big**: changes how you play, or changes which stat is best.
- **Medium**: a few percent of damage or mana, or changes one spell a lot.
- **Small**: real but tiny.
- **None**: no effect on damage, healing or mana (defense, range, travel, threat).

**Flag**:
- **MUST ADD**: the Sim Lab gives wrong answers without it.
- **SHOULD ADD**: worth adding, the numbers get noticeably better.
- **LATER**: nice to have, low priority.
- **SKIP**: nothing to do for damage math.

---

## One big thing first: the "rank 1 text" problem

The game always gives the addon the **Rank 1** text of a talent, even when you have all the points.
For example, your Flurry is 5/5 (30% faster), but the text the addon reads says 6%.

The other thread is fixing this for the main talent reader (`Math/TalentMods.lua`).
**But Flurry has its own separate reader** in `Math/HitCrit.lua` (`H.Flurry`), so right now **your Flurry is counted as 6% instead of 30%**. That makes Crit look less valuable than it really is for you. I told the other thread about it. This is the most urgent fix in this whole list.

---

## The top must-adds (short version)

1. **Flurry reads the wrong rank** (bug, see above). Crit is undervalued for you right now.
2. **Maelstrom Weapon** (you have 5/5). Your melee hits build up to 5 stacks, and at 5 stacks Lightning Bolt is instant and free. The Enhancement mix in Sim Lab has **no Lightning Bolt at all**, so this whole chunk of damage is missing. It also means Spell Power, Intellect and spell crit matter more for you than the Sim Lab says.
3. **Stormstrike's +20% to your next Lightning Bolt / Chain Lightning / Earth Shock**. Sim Lab only counts the weapon hit. With Stormstrike every 8 sec and a shock every 6 sec, most of your Earth Shocks get +20%. Easy add.
4. **Ancestral Knowledge** (you have 3/5, +6% Intellect). Sim Lab adds Intellect from gear without the +6%. Because Mental Dexterity turns Intellect into attack power and Mental Quickness into spell power, every point of Intellect is worth 6% more than Sim Lab says. Easy add.
5. **Elemental Devastation** (other thread is adding it). Spell crits give +9% melee crit for 10 sec. This is the talent that ties your spells to your melee, and with Flurry it stacks up: more crit means faster swings too.
6. **Rage of the Farseer** (you have it). +30% attack speed for 25 sec every 3 min. Most solo fights are 10 to 30 sec, so it can cover a whole fight. Should be a "cooldown on / off" option or go in the Burst column.
7. **Water Shield** (Resto, you don't have it yet). Gives back 2% of your max mana per globe when you get hit *or* when your spell crits. For your future Resto spec this changes the mana math a lot, and it makes crit and max mana (Intellect) worth more.
8. **Improved Stormstrike + Spirit Weapons + Anticipation**. Improved Stormstrike resets the Stormstrike cooldown every time you dodge or parry. Spirit Weapons gives you parry and Anticipation gives dodge. So in a fight you get **more** Stormstrikes than one every 8 sec. Sim Lab assumes exactly 8 sec.
9. **Tidal Focus** (you have 5/5, +5% hit). This is already in the game's hit number, so it's counted. But it is worth knowing: with 5% hit you may already be at the hit cap against same-level mobs, so **hit on gear is worth close to nothing for you in solo play** (only bosses need more). The cap numbers in the addon are still Classic guesses, so this needs a test in game.

---

## Elemental tree

| Talent | Angel has | What it does (Forever text, all ranks) | In the addon now? | Impact | Flag |
|---|---|---|---|---|---|
| Convection | 0/5 | Shocks, Lightning Bolt and Chain Lightning cost 2/4/6/8/10% less mana. | Other thread | Medium (mana) | Other thread |
| Concussion | 0/5 | Lightning Bolt, Chain Lightning and Earth Shock do 1/2/3/4/5% more damage. | Other thread | Medium | Other thread |
| Elemental Devastation | 0/3 | Your direct damage spell crits give +3/6/9% **melee** crit chance for 10 sec. | Other thread | Big for Enhancement | MUST ADD (other thread). Needs to feed into Flurry uptime too. |
| Reverberation | 0/5 | Shock cooldown 0.2 to 1.0 sec shorter (6 sec becomes 5 sec). | Other thread. Probably also in the shock tooltip. | Medium (20% more shocks at 5/5) | Other thread |
| Elemental Alacrity | 0/3 | Lightning Bolt and Chain Lightning cast 0.17/0.33/0.50 sec faster. | Other thread | Medium for Elemental | Other thread |
| Call of Flame | 0/3 | Fire totems, Flame Shock and Fire Nova do 5/10/15% more damage; Flame Shock lasts 3/6/9 sec longer. | Other thread | Medium | Other thread. Check that the longer Flame Shock also changes how often it's recast. |
| Elemental Focus | 0/1 | 10% chance after a Fire, Frost or Nature damage spell: next damage spell costs no mana. | Other thread | Medium (mana) | Other thread |
| Elemental Warding | 0/3 | Take 3/7/10% less Fire, Frost and Nature damage. | No | None | SKIP |
| Trial by Fire | 0/2 | Fire Nova 10/20% more damage and 2/4 sec shorter cooldown; Magma Totem lasts 10/20 sec longer. | Other thread | Small (only with many enemies) | Other thread |
| Eye of the Storm | 0/3 | 23/47/70% chance Lightning Bolt and Chain Lightning don't get slowed down when you're hit. | No | Small (only while being hit) | LATER. Could be a note for caster solo play. |
| Earthbound | 0/1 | Earthbind Totem roots enemies for 5 sec when placed. | No | None | SKIP |
| Elemental Reach | 0/2 | Lightning Bolt, Chain Lightning and Fire Nova range +3/6 yards. | No | None | SKIP |
| Call of Thunder | 0/1 | Lightning Bolt and Chain Lightning +5% crit chance. | Other thread | Medium | Other thread |
| Lightning Overload | 0/3 | 10/20/30% chance Lightning Bolt or Chain Lightning casts a free second copy at half damage. | Other thread | Big for Elemental (about +15% bolt damage at 3/3, for free mana) | Other thread. Should also apply to Maelstrom bolts. |
| Elemental Fury | 0/5 | Crit damage bonus of Searing/Magma Totems and Fire, Frost, Nature spells +20/40/60/80/100%. So a spell crit goes from +50% to +100% extra. | Other thread | Big for Elemental: makes spell crit worth about twice as much | Other thread |
| Lightning Mastery | 0/1 | Active, 3 min cooldown: for 15 sec Lightning Bolt casts 0.5 sec faster and Chain Lightning has no cooldown. | No | Medium (burst) | SHOULD ADD as a cooldown option, like Rage of the Farseer. |

## Enhancement tree

| Talent | Angel has | What it does (Forever text, all ranks) | In the addon now? | Impact | Flag |
|---|---|---|---|---|---|
| Earth's Grasp | 0/2 | Stoneclaw Totem +25/50% health, Earthbind radius +10/20%. | No | None | SKIP |
| Thundering Strikes | 5/5 | +1/2/3/4/5% crit chance with **all spells and attacks**. | Yes (it's inside the game's crit number the addon reads) | Big, but already counted | LATER: only needed if Sim Lab should let you test "what if I drop these points". |
| Ancestral Knowledge | 3/5 | +2/4/6/8/10% Intellect. | **Partly.** Your current Intellect already has it. But Intellect added in Sim Lab (gear, sliders, weights) does **not** get the +6%. | Medium. With Mental Dexterity + Mental Quickness, each Int point is worth 6% more than shown. | MUST ADD (small, easy change) |
| Guardian Totems | 0/2 | Stoneskin and Windwall Totems 10/20% stronger, Grounding Totem cooldown 1/2 sec shorter. | No | None | SKIP |
| Mental Dexterity | 3/3 | Attack power equal to 33/66/100% of your Intellect. | Yes (Sim Lab talent row) | Big: Intellect now gives melee damage | Done. The rank text reader happens to work with rank 1 text, but recheck after the other thread's fix. |
| Improved Lightning Shield | 0/3 | Lightning Shield balls do 5/10/15% more damage. | In tooltip (for you). Parsed for what-ifs. | Small | Fine as is |
| Elemental Weapons | 3/3 | Rockbiter attack power +7/13/20%, Windfury Weapon +13/27/40%, Flametongue and Frostbrand damage +5/10/15%. | Yes (in tooltips, plus a Sim Lab row). Uses the rank text, so it's part of the other thread's fix. | Big for weapon buff choice | Check after the other thread's fix that Windfury +40% is really in the Windfury tooltip numbers. |
| Shamanistic Focus | 1/1 | Shocks and Lightning Shield cost 45% less mana. | In tooltip. I checked your spellbook: Earth Shock rank 6 costs 190 and Lightning Shield rank 4 costs 99, which is the cheaper cost, so it's counted. | Big for mana, already counted | Fine as is |
| Anticipation | 0/3 | +2/4/6% dodge. | No | None directly. **But** with Improved Stormstrike, every dodge can reset Stormstrike, so it adds a little damage. | LATER (part of the Stormstrike reset item) |
| Toughness | 0/5 | +2/4/6/8/10% Stamina. | No | None (Stamina has no damage) | SKIP |
| Flurry | 5/5 | After a melee crit, next 3 swings are 6/12/18/24/30% faster. | **Partly, with a bug.** The math is there, but it reads the rank 1 text, so it uses 6% instead of your 30%. | Big: makes crit worth more for melee | MUST FIX (top of the list) |
| Stormstrike | 1/1 | Strike for 100% weapon damage, and your next Lightning Bolt, Chain Lightning or Earth Shock on that target in 12 sec does 20% more. 8 sec cooldown, 103 mana. | **Partly.** The weapon hit is counted. The +20% on the next spell is **not**. | Medium: about +20% on most of your Earth Shocks | MUST ADD |
| Improved Ghost Wolf | 2/2 | Ghost Wolf casts 1/3 sec faster, works indoors. | No | None | SKIP |
| Spirit Weapons | 1/1 | Gives you a chance to parry; your threat is 30% lower without Rockbiter, 30% higher with it. | Yes (threat note, Sim Lab row) | None for damage directly. Parries can reset Stormstrike (see Improved Stormstrike). | LATER (part of the Stormstrike reset item) |
| Mental Quickness | 2/2 | Spell damage and healing equal to 15/30% of your Intellect. | Yes (Sim Lab talent row) | Big: Intellect now gives spell power | Done. Recheck after the rank fix. |
| Improved Stormstrike | 2/2 | After Stormstrike: 50/100% chance of 15 sec of 50% mana regen while casting. Stormstrike cooldown has a 50/100% chance to reset when **you** dodge or parry. | **Partly.** The mana regen part is counted (with Mindfulness you get 100%). The cooldown reset is **not**. | Medium: more Stormstrikes when the mob attacks you a lot | SHOULD ADD: "Stormstrike every 8 sec, or sooner after your dodges and parries". Needs your dodge + parry chance and the mob's swing speed (you already have `/es swing`). |
| Maelstrom Weapon | 5/5 | Each melee hit has a 37/43/49/56/62% chance (based on weapon speed) to make your next Lightning Bolt 20% faster and 20% cheaper. Stacks to 5 (so 5 stacks = instant and free). Lasts 30 sec. | **No.** The Weapon Buffs tab even says "Maelstrom Weapon isn't in the math yet". | **Big.** It adds a new spell to your melee play (a free instant bolt every few swings). It also makes Spell Power, Intellect and spell crit more valuable for Enhancement, and it feeds Elemental Devastation. | MUST ADD. Note: "based on weapon speed" probably means slower weapons get a higher chance per hit. The exact rule should be tested in game (count stacks over a minute of fighting). |
| Rage of the Farseer | 1/1 | Active, 3 min cooldown: +30% attack speed for 25 sec. | No | Big for short fights (it can cover a whole 10 to 30 sec fight), small over a long fight (25 sec out of 180). | SHOULD ADD as a "cooldowns on" option or in the Burst column. Also speeds up Maelstrom stacks and Windfury chances. |

## Restoration tree

| Talent | Angel has | What it does (Forever text, all ranks) | In the addon now? | Impact | Flag |
|---|---|---|---|---|---|
| Improved Healing Wave | 0/5 | Healing Wave casts 0.1 to 0.5 sec faster. | Yes (parsed, in tooltip) | Medium for healing | Fine after the rank fix |
| Tidal Focus | 5/5 | Healing spells cost 1 to 5% less mana **and +1 to 5% hit chance**. | **Partly.** Heal cost is parsed. The hit part comes in through the game's hit number, but the addon's own talent reader ignores it. | Medium: 5% hit may already be the cap against same-level mobs, which would make hit on gear worth almost nothing for you solo. | SHOULD CHECK: in Sim Lab, hover the Hit line and see if Tidal Focus is listed. The hit cap numbers are still Classic guesses. |
| Mindfulness | 3/3 | 17/33/50% of your mana regen continues while casting. | Yes | Big for long fights (Spirit matters more) | Done |
| Natural Grace | 0/3 | Spells make 5/10/15% less threat. | No | None | SKIP |
| Totemic Focus | 0/5 | Totems (and spells that place or move them) cost 5 to 25% less. | Yes (parsed, in tooltip) | Small (totem mana) | Fine |
| Improved Reincarnation | 0/2 | Reincarnation cooldown 10/20 min shorter, +2/4% max health, come back with 10/20% more. | No | None | SKIP |
| Ancestral Healing | 0/3 | After a crit heal, target gets +8/17/25% armor for 15 sec. | No | None for numbers | SKIP |
| Healing Focus | 0/3 | 23/47/70% chance heals don't get slowed down when you're hit. | Parsed, no effect | Small | SKIP |
| Water Shield | 0/1 | 3 water globes. When you get hit, **or when one of your spells crits**, you get 2% of your max mana back (one globe). Lasts 10 min. You can only have one shield (it replaces Lightning Shield). | **No** | **Big for Resto mana.** Makes crit and max mana worth more. For a melee build it also means "Lightning Shield damage or Water Shield mana", which is a real choice. | MUST ADD before the Resto spec is used. Needs a test in game for how often a globe can trigger ("every few seconds"). |
| Tidal Mastery | 0/5 | Healing spells +1 to 5% crit chance. | Yes | Medium for healing | Fine after the rank fix |
| Restorative Totems | 0/5 | Mana Spring Totem +5 to 25%, Healing Stream Totem +10 to 50%. | Parsed. **But** Sim Lab mana math doesn't count Mana Spring Totem itself yet. | Medium for healer mana | LATER (when Resto mana math gets totems) |
| Mana Tide Totem | 0/1 | Active, 5 min cooldown: 88 mana every 3 sec for 12 sec to your group (about 352 mana). | Yes | Medium (long fights) | Done |
| Healing Way | 0/3 | Healing Wave heals 8/17/25% more. | In tooltip, parsed | Medium for healing | Fine after the rank fix |
| Nature's Swiftness | 0/1 | Active, 3 min cooldown: next Nature spell under 10 sec cast is instant. | No | Small (one instant spell every 3 min) | LATER: could go in Burst. |
| Purification | 0/5 | Healing spells 2 to 10% stronger. | Yes | Medium for healing | Fine after the rank fix |
| Riptide | 0/1 | Active, 12 sec cooldown, 142 mana: heals over 15 sec, and your Chain Heal on that target heals 25% more. | Spell is known, but the healer mix only uses Healing Wave | Medium for healing | LATER: when the healer mix gets more than Healing Wave. |

---

## How the talents connect (the "chains")

Some talents only matter because of another talent. These are the ones that change which stat is best:

- **Intellect to melee damage:** Ancestral Knowledge (+6% Int) then Mental Dexterity (Int to attack power) and Mental Quickness (Int to spell power). One point of Intellect on gear is really 1.06 Int, which becomes about 1.06 attack power plus 0.32 spell power, plus mana. Intellect is a much better stat for you than for a normal Enhancement shaman.
- **Crit for melee:** Thundering Strikes (+5% crit) then Flurry (crit makes you swing faster) then Maelstrom Weapon (more swings means more stacks) then Elemental Devastation (spell crits give melee crit). Crit feeds itself.
- **Stormstrike as much as possible:** Stormstrike (+20% to next shock or bolt) then Improved Stormstrike (resets after dodge/parry, plus mana regen) then Spirit Weapons (parry) and Anticipation (dodge).
- **Spells inside melee:** Maelstrom Weapon (free instant bolts) then Stormstrike's +20% then Lightning Overload / Concussion / Call of Thunder (if you take them). This is why Spell Power should not be near zero in an Enhancement stat weight.
- **Mana:** Shamanistic Focus (shocks 45% cheaper), Mindfulness + Improved Stormstrike (100% regen while casting), Maelstrom (free bolts), Elemental Focus (free spells), Water Shield (mana from crits). With all of these, running out of mana is much rarer, so Spirit and mana pool may be worth less than Sim Lab shows for melee.

---

## Things to test in game (for Angel)

These are the facts I could not get from the export:

1. **Maelstrom Weapon:** how many stacks you get in one minute of fighting (to work out the real chance per hit with your weapon).
2. **Hit cap:** in Sim Lab, hover the Hit line and check that Tidal Focus 5% is listed. Then, if you can, watch for misses on same-level mobs to see if you still miss at all.
3. **Improved Stormstrike reset:** after you dodge or parry, does Stormstrike come off cooldown right away?
4. **Water Shield** (later, when Resto): how often a globe can trigger, and whether a crit from a heal counts.
5. **Rage of the Farseer:** does it stack with Flurry's speed (30% + 30%)?

## Suggested order to build (next round)

1. Fix Flurry's rank (bug, tiny change).
2. Ancestral Knowledge +6% on Intellect in Sim Lab (tiny change).
3. Stormstrike +20% on the next Earth Shock / Lightning Bolt (small change).
4. Maelstrom Weapon: add a "free instant Lightning Bolt" part to the Melee mix (bigger change, needs test 1).
5. Rage of the Farseer and Lightning Mastery as "cooldowns" options.
6. Stormstrike resets from dodge and parry (needs test 3).
7. Water Shield, Riptide and Mana Spring for the Resto mix (when you start Resto).
