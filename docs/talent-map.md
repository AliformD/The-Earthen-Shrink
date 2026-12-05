# Shaman talent map for WoW Forever (all 3 specs)

Made 2026-12-05 for Angel's question: "Is the Sim Lab looking at every talent a
Shaman could have, not only Enhancement ones?"

Use this file any time the addon has to guess how a Shaman plays: which
talents a Caster, Healer or Melee shaman can reach, and which of those change
the damage or healing math.

## Where the facts come from

* **Your own game.** Angel's `/es export` (saved in
  `WTF/Account/<account>/SavedVariables/TheEarthenShrink.lua`, game 1.60.1
  build 71139, level 51). For every talent it saved the text of every rank
  AND where the talent sits in the tree (its row and column). The text is the
  same as `TheEarthenShrink/Data/TalentData.lua`.
* **Nothing here is from Classic or retail websites.** Where a rule is a
  guess, it says so with **(guess)**.

## The rules of the tree

| Rule | Value | How we know |
|---|---|---|
| Talent points at level 60 | **51** | The export says 42 points at level 51. 42 = 51 - 9, so you get 1 point a level from level 10. At 60 that's 51. |
| Rows in each tree | **7** (row 7 = the capstone) | Row positions in the export. |
| Points needed to open a row | **5 per row**: row 2 needs 5 points in that tree, row 3 needs 10, row 4 needs 15, row 5 needs 20, row 6 needs 25, row 7 needs 30 | Your export agrees: with 8 points in Restoration, row 2 was open and row 3 was locked; with 0 in Elemental only row 1 was open. Rows 4 to 7 weren't seen locked, so the 15/20/25/30 steps are **(guess, same pattern)**. |
| Arrows (talent X needs talent Y first) | **unknown** | The export doesn't save arrows. A screenshot of each tree would settle it. |

### So, for every spec

* Getting the capstone costs **31 points** in its tree: 30 to open row 7, plus 1 for the capstone.
* That leaves **20 points** for anything else (51 - 31).
* 20 points in a second tree reaches **row 4 at most** (15 points to open row 4, then 5 points in row 4).
  Row 5 of a second tree needs 20 points in rows 1 to 4 first, so with only 20 left over **row 5+ of a second tree is out of reach**.
* You can also spend the 20 in your main tree instead (Elemental has 46 points in total, Enhancement 51, Restoration 51).

## The three trees, row by row

`*` = changes the damage or healing math. Numbers are max points.

### Elemental (Caster) - capstone: Lightning Mastery

| Row | Talents |
|---|---|
| 1 | Convection 5*, Concussion 5* |
| 2 | Elemental Devastation 3* (melee only), Reverberation 5*, Elemental Alacrity 3*, Call of Flame 3* |
| 3 | Elemental Focus 1*, Elemental Warding 3 |
| 4 | Trial by Fire 2 (Fire Nova / Magma), Eye of the Storm 3, Earthbound 1 |
| 5 | Elemental Reach 2, Call of Thunder 1*, Lightning Overload 3* |
| 6 | Elemental Fury 5* |
| 7 | **Lightning Mastery 1*** (2 min cooldown since Dec 2026) |

Rows 1-6 hold 45 points; you need 30 of them.

### Enhancement (Melee) - capstone: Rage of the Farseer

| Row | Talents |
|---|---|
| 1 | Earth's Grasp 2, Thundering Strikes 5*, Ancestral Knowledge 5* |
| 2 | Guardian Totems 2, Mental Dexterity 3*, Improved Lightning Shield 3* |
| 3 | Elemental Weapons 3*, Shamanistic Focus 1*, Anticipation 3 |
| 4 | Toughness 5, Flurry 5*, Stormstrike 1*, Improved Ghost Wolf 2 |
| 5 | Spirit Weapons 1*, Mental Quickness 2*, Improved Stormstrike 2* |
| 6 | Maelstrom Weapon 5* |
| 7 | **Rage of the Farseer 1*** |

### Restoration (Healer) - capstone: Riptide

| Row | Talents |
|---|---|
| 1 | Improved Healing Wave 5*, Tidal Focus 5* (cheaper heals AND +5% hit) |
| 2 | Mindfulness 3*, Natural Grace 3, Totemic Focus 5*, Improved Reincarnation 2 |
| 3 | Ancestral Healing 3, Healing Focus 3, Water Shield 1* |
| 4 | Tidal Mastery 5*, Restorative Totems 5*, Mana Tide Totem 1* |
| 5 | Healing Way 3*, Nature's Swiftness 1* |
| 6 | Purification 5* |
| 7 | **Riptide 1*** |

## Each spec: main tree + what the 20 spare points can reach

### Caster (Elemental, 31+ in Elemental)

**Main tree talents for the math:** Convection, Concussion, Reverberation,
Elemental Alacrity, Call of Flame (if you use Flame Shock / fire totems),
Elemental Focus, Call of Thunder, Lightning Overload, Elemental Fury,
Lightning Mastery. That's 32 points if you take all of them fully, so about
19 points are left for other trees (or for Eye of the Storm, which stops
spell pushback when you're hit while solo).

**Spare points, Restoration rows 1-4** (best fit for a caster):
* Tidal Focus 5: **+5% hit** (spells miss less) and cheaper heals.
* Mindfulness 3: 50% of mana regen keeps going while casting.
* Totemic Focus: cheaper totems.
* Water Shield 1 (row 3, needs 10 in Resto): mana back on spell crits and when hit.
* Restorative Totems (row 4, needs 15): stronger Mana Spring.
* Mana Tide Totem (row 4): a big chunk of mana every 5 min.

**Spare points, Enhancement rows 1-4:**
* Thundering Strikes 5: +5% crit on spells too.
* Ancestral Knowledge 5: +10% Intellect = more mana and spell crit.
* Improved Lightning Shield 3, Shamanistic Focus 1 (shocks 45% cheaper, row 3).
* NOT reachable: Mental Quickness (row 5), so Intellect never turns into spell power for a caster.

### Healer (Restoration, 31+ in Restoration)

**Main tree talents for the math:** Improved Healing Wave, Tidal Focus,
Mindfulness, Totemic Focus, Water Shield, Tidal Mastery, Restorative Totems,
Mana Tide Totem, Healing Way, Nature's Swiftness, Purification, Riptide.
Healing Focus (no pushback when hit) matters for real play but not for the
numbers.

**Spare points, Enhancement rows 1-4** (best fit for a healer):
* Ancestral Knowledge 5: +10% Intellect = bigger mana bar.
* Thundering Strikes 5: "+5% crit with all spells" - **(guess)** that this
  includes heal crits; check in game.
* Toughness, Guardian Totems: survival, no math.

**Spare points, Elemental rows 1-4:** nothing that helps healing (all damage
talents). Elemental Warding only lowers damage taken.

### Melee (Enhancement, 31+ in Enhancement)

**Main tree talents for the math:** Thundering Strikes, Ancestral Knowledge,
Mental Dexterity, Improved Lightning Shield, Elemental Weapons, Shamanistic
Focus, Flurry, Stormstrike, Spirit Weapons, Mental Quickness, Improved
Stormstrike, Maelstrom Weapon, Rage of the Farseer.

**Spare points, Elemental rows 1-4:**
* Convection, Concussion (Maelstrom Lightning Bolts and Earth Shock hit harder).
* Elemental Devastation (row 2): your spell crits give +9% melee crit.
* Reverberation, Elemental Alacrity, Call of Flame (row 2).
* Elemental Focus (row 3).
* NOT reachable: Call of Thunder, Lightning Overload, Elemental Fury (rows 5-6).

**Spare points, Restoration rows 1-4:**
* Tidal Focus 5: +5% hit (Angel's pick).
* Mindfulness 3: with Improved Stormstrike, 100% regen while casting (Angel's pick).
* Water Shield (row 3).

Angel's build at export time: Enhancement 34, Restoration 8 (Tidal Focus 5,
Mindfulness 3), Elemental 0.

## What the Sim Lab counts today (v0.33.0)

How the addon counts a talent:
* **Left "YOUR TALENTS" box** in the Sim Lab: only 4 rows, all Enhancement
  (Mental Dexterity, Mental Quickness, Elemental Weapons, Spirit Weapons).
  This is the part Angel noticed.
* **Behind the scenes**, a "text reader" (`Math/TalentMods.lua`) reads EVERY
  talent's text and finds "X% more damage / cheaper / faster" for spells. So
  most Elemental and Resto talents are already counted in the math, and show
  up in the **Talents** view on the right. They just don't have a row on the
  left.

| Talent | Counted? |
|---|---|
| Convection, Concussion, Reverberation, Elemental Alacrity | Yes (text reader) |
| Elemental Devastation, Elemental Focus, Lightning Overload, Elemental Fury | Yes (own math) |
| Call of Thunder | Yes (crit + Dec 2026 half mana cost) |
| Lightning Mastery | Yes, with the Cooldowns switch on |
| Call of Flame | Damage yes; the +9 sec Flame Shock duration **no** |
| Trial by Fire | Read, but Fire Nova isn't in any mix |
| **Eye of the Storm** | **BUG: read as "+70% Lightning Bolt damage"**. It's really "70% chance not to be slowed when hit". Shows a fake big number in the Talents view. |
| Thundering Strikes | Only inside the game's own crit number. Trying more or fewer points in the Sim Lab does nothing. |
| Ancestral Knowledge, MD, MQ, EW, SW, ILS, Shamanistic Focus | Yes |
| Flurry, Stormstrike, Improved Stormstrike, Maelstrom Weapon, Rage of the Farseer | Yes (own math) |
| Improved Healing Wave, Mindfulness, Tidal Mastery, Healing Way, Purification | Yes |
| Tidal Focus | Cheaper heals yes; +5% hit only through the game's own hit number |
| **Healing Focus** | **BUG: read as "+70% healing"**. Really "70% chance not to be slowed when hit". |
| Totemic Focus | Yes (totems cost 25% less; the first check here missed it) |
| Water Shield | **No** (mana back on crits/hits) |
| Restorative Totems | Read, but Mana Spring isn't in the Sim Lab regen, so it does nothing yet |
| Mana Tide Totem | Yes (in "time until out of mana") |
| Nature's Swiftness, Riptide | **No** |

Missing spells (not talents, but they decide if talents matter):
* Caster mix: no **Chain Lightning** (Lightning Mastery removes its cooldown;
  Call of Thunder, Lightning Overload and Elemental Alacrity all touch it).
* Healer mix: only **Healing Wave**. No Lesser Healing Wave, Chain Heal,
  Riptide, Healing Stream Totem.

## Ideas for the Sim Lab

Angel picked 1 to 4 on 2026-12-05; built in v0.34.0. v0.35.0 added a Talents list in the Sim Lab with every talent each spec can reach, Thundering Strikes / Tidal Focus in tried builds, and spec detection on Inspect (idea 6). Healer spells (idea 5) are still open.


1. Fix the two misreads (Eye of the Storm, Healing Focus). Small, and stops a
   wrong number in the Talents view.
2. Make the left "YOUR TALENTS" box follow the play style: Caster shows the
   Elemental list above, Healer the Resto list, Melee stays as now.
3. Add Water Shield to the mana math (Caster and Healer). Totemic Focus was already counted.
4. Caster mix: add Chain Lightning during Lightning Mastery, and the Call of
   Flame Flame Shock duration.
5. Healer mix: add Riptide, Chain Heal, Lesser Healing Wave and Nature's
   Swiftness.
6. Use this map to guess your play style from where your points are (31+ in
   a tree = that spec), and to grey out talents a build can't reach.

## Open checks in game

* The arrows between talents (a screenshot of each tree).
* Whether Thundering Strikes raises heal crit.
* Whether Tidal Focus +5% hit counts for spells (it should, Forever has one
  hit stat).
