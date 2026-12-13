# The Earthen Shrink

A Shaman helper for **World of Warcraft: Forever**, for all three specs. It reads your own
stats, gear, talents and spell tooltips, and works out the answers inside the game:
the best weapon buff, damage and healing per mana for every rank, when a totem pays for
itself, your stat weights, and your DPS.

Type **/es** in game (or click the lightning button on the minimap) to open it.

## Install

1. Put the `TheEarthenShrink` folder in `World of Warcraft\_forever_\Interface\AddOns\`.
2. Restart the game fully (a `/reload` doesn't find new addons).
3. On the character screen, open **AddOns** and make sure **The Earthen Shrink** is ticked.

## Pages

| Page | What it shows |
|------|---------------|
| **Weapon Buffs** | Rockbiter, Flametongue, Frostbrand and Windfury at your highest rank, best first. Each is shown with Windfury Totem and with Flametongue Totem. Also: how much attack power or spell power would change the best buff. Hover a row for all the math. "Post to chat" shares a short summary. |
| **Spells** | Every damage spell and rank: mana, damage, damage per mana, DPS and burst. The best rank per mana has a green tick. Old ranks that another rank you know matches on every count are marked in red. Hover any row for the numbers and decide for yourself. |
| **Healing** | The same for your heals: healing, healing per mana and per second. |
| **Totems** | Every totem at your level: cost, and how long it must stay down (or how many hits or enemies it needs) to beat your best spell or heal. Live timer bars for the totems you have down, and a log of how long each stayed and how many Mana Spring ticks you got. |
| **Stat Lab** | Your stats, stat weights and DPS. Try more or less of a stat with the sliders, test other talents, or **shift-click items** to try a whole set of gear at once. **Run 100 fights** plays out real fights with your mix. **Weights** gives you one weight per stat and a scale to copy into Pawn. |
| **Settings** | Every option in one place: minimap button, sounds and warnings, the small totem box, and the numbers the math uses (enemies for area spells, how often the enemy hits you). |
| **Inspect** | Target a player and press **Inspect target**. For a Shaman: their best weapon buff, worked out from their gear. For other classes: the totems that help them most, the buffs they can give you, and an **Ask for buffs** button. |

**Totem mode:** a small box with only your four totems, for use in a fight. Turn it on with the
red button next to the window's X, or `/es tm`.

Every page has a **? Help** button at the top that explains how to read it. The first time you
open the addon, a welcome page shows what each page does. While you fight, the window says
**Paused** (the game hides the numbers in combat) and updates when the fight ends.

The window can be resized: drag the bottom-right corner to scale it, or the right and bottom
edges to add room.

## Commands

| Command | What it does |
|---------|--------------|
| `/es` | Open or close the window |
| `/es weapon`, `/es spells`, `/es healing`, `/es totems`, `/es sim`, `/es inspect` | Open a page |
| `/es tm`, `/es tm options` | Totem mode and its options |
| `/es settings` | Open the Settings page (every option below is there too) |
| `/es minimap`, `/es minimap reset` | Show or hide the minimap button, or put it back |
| `/es sound on` or `off` | A sound when Windfury Weapon procs |
| `/es wastedwarn on` or `off` | Warn when Windfury Totem and Flametongue Totem cancel each other out |
| `/es aoe 3` | How many enemies you fight at once (Fire Nova, Magma Totem, Chain Lightning) |
| `/es swing 1.7` | How often the mob hits you, in seconds (for Lightning Shield) |

## Where the numbers come from

- Damage, healing, mana cost, cast time and cooldowns come from **your own spell tooltips**,
  so talents, ranks and hotfixes are counted by themselves.
- Spell power share per spell comes from Forever's game files.
- Stats are read from your character. For another player, they are added up from their gear.
- Fixed rules (1 Strength = 2 attack power, 14 attack power = 1 weapon DPS, hit caps and crit
  damage) are the standard Shaman rules.
- Numbers that depend on how you play (fight length, run-in time, mob parry, how often the mob
  hits you) are defaults you can change in the Stat Lab.

## License

MIT. See `LICENSE`.
