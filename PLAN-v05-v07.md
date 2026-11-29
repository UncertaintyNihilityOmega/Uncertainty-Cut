# PLAN v0.5 – v0.7 (user plan of 2026-11-29)

The user's own list, turned into three snapshots with numbers. ROADMAP.md holds the checkboxes; this file
holds the details. Where the user's text left a choice open, the choice made here is marked **(default)**,
and the user can change it.

Counting rule for all weapon skills (user decision): skill and combo counters **reset when a new Open World
run starts**, and **never reset in Islands mode** (saved between levels and sessions).

---

## v0.5 — Fixes and cleaner screen (finish the current snapshot)

Organizer work, mostly UI. One run.

1. **Icon.** Round 1: 10 candidates in `game/tools/icons/` (`sheet.png`, `gallery.html`); the user picked
   #6 **Solar hex** (2026-11-29). Round 2: 10 variants of it (`hex_sheet.png`, `hex_gallery.html`, files
   `hex_NN.svg`); the user picked **#2 Leaf cells** → `game/icon_v2.png` / `icon_v2.ico`. Made by `node engine/icons.mjs` and
   `godot --headless --path game -s res://tools/icon_sheet.gd -- hex`. When the user picks a variant,
   `make_icon.gd` rasterises that SVG to the icon files.
   **Why the old icon never changed on the file:** Windows caches a shortcut's icon by its file path. The
   new `icon.ico` was written over the old one at the same path, so Explorer kept showing the cached
   picture. Fix: write the icon under a new name each time (`icon_v3.ico`), point `project.godot` and
   the shortcut at it, delete the old `icon.ico`, re-make `Uncertainty Cut.lnk`, and refresh the cache
   (`ie4uinit.exe -show`). Small sizes (16–48 px) are written as BMP inside the ICO, not PNG, because some
   Explorer views ignore PNG at small sizes.
2. **No biome banner.** Crossing into another biome no longer shows its name in the middle of the screen
   (`world/open_world.gd:304`); the name stays in the top-left corner of the HUD.
3. **Top-line popups instead of centre banners.** "ISLAND CLEAR", "AMBUSH!", "ENEMY RUSH", "BOSS",
   "CHAMPIONS", "OVERDRIVE", "SEED …" and landmark names become one small line that slides down under the
   compass for 2.5 s (max 2 lines stacked), in the HUD font at ~26 px on a thin translucent band. The big
   centre text stays only for Level Complete / Game Over.
4. **Compass as a semi-transparent semicircle.** The strip becomes a half-disc at the top centre (flat side
   up, ~360 px wide, 40% opacity fill): headings sit around the curved edge, robots are pips at their
   bearing, distance = how close to the edge. Same 135° view, same pips/leaves.
5. **Library > Maps bar bug.** Cause found: the biome preview takes the biome's sky environment, which turns
   Glow on (`core/biome_def.gd:51`), and Glow on this Intel GPU draws the sliding bars. Fix: the preview
   follows the Glow setting (off by default), like the levels already do.
6. **Highlight radius in Islands.** Z-highlight shows only robots within **35 m (user OK 2026-11-29)** in Islands; no
   limit in Open World.
7. **Drones climb slower.** Drone height follows the floor at 3 m/s now (`drone.gd:_rise`); lower to
   **1.2 m/s (default)** and cap the dive's vertical part, so a drone can't shoot up to a flying player.
8. **Robots and bridges.** Robots that want to cross to another island first walk to the bridge mouth
   (a point 1.5 m in front of the bridge, on the platform), then along the bridge. No more cutting across
   the platform corner into the void. Check: 50 robots spawned at random platform corners all reach the
   next island, none fall.
9. **Weapon direction line** (Settings > Gameplay, **off by default**): a thin dotted line shows where the
   current weapon will go — a straight line for straight throws, the real arc for lobbed ones, the loop for
   the leafrang — ending in a small ring where it lands.

Done when: check passes, a screenshot tour shows the popups, compass and Library map; the user approves.

---

## v0.6 — Weapon skills, 20 weapons, 10 infusions

### Engine (Organizer, before any Writer starts)
- **Skill counters** on `WeaponDef`: `skill_text` (shown in **purple** under the blue stats in the Satchel,
  the Library and the new-item card), counters keyed by weapon id, stored in a `SkillState` that belongs to
  the run (Open World) or to the save file (Islands).
- **Slot passives**: a weapon can act while it is in one of the 3 slots even when not held (prism shield,
  magnet charge, scythe hearts).
- **Melee swing**: a weapon can be `melee` — left mouse swings it in an arc in front of you (range, arc
  angle, swing time); the throw code is not used. Used by the Prism Shard and the Solarpunk Scythe.
- **Buffs on the player** (not tied to a weapon; they stay when you switch): timed or permanent, shown as
  small icons with timers next to the hearts. Multipliers for attack speed, damage, move speed, damage taken,
  heart gain. **Attack speed is capped** at one throw per 0.03 s and 60 live projectiles, so 20x never
  drops the frame rate.
- **Bonus hearts**: a second heart row (gold) above the normal 5; shown as "♥ x 23" when it gets long.
- **Facing-relative throw angles**: a weapon that fires at an angle measures that angle from where the player
  faces *at the moment the extra blades spawn*, not from the moment of the throw (user's leafrang note).

### Skills of the 13 existing weapons
| Weapon | Skill (purple text) |
|---|---|
| Reed Kunai | **Clean Streak**: 5 hits in a row without a miss → the next kunai pierces every robot in a line and deals 2x. |
| Sun Star | **Star Storm**: every 30th throw starts 3 s of double throw speed; stars in it cut through 3 robots. |
| Leafrang | **Leaf Dance** (user): 3rd throw sends 3 leafrangs 60° apart forward; 6th throw sends 6 leafrangs all round (60° each); 12th throw makes 6 leafrangs side by side on a line that spins round you 3 times, fast. Angles are measured from where you face at that moment. |
| Clockwork Mallet | **Overwind**: every 4th mallet is 1.5x bigger, knocks back 2x and shakes the floor in a 3 m ring. |
| Seed Bomb | **Splash** (user): every burst leaves a 3 m pollen splash on the floor for 3 s that hurts robots in it (25% damage every 0.5 s). **Brood**: every 5th bomb splits into 3 small bombs. |
| Thorn Javelin | **Bramble Line**: every 3rd robot it scraps makes the next javelin leave a thorn line along its path that pins anything crossing it for 4 s. |
| Gear Saw | **Overclock**: after 10 bounces, the next saw grows 1.5x and bounces 6 times. |
| Bamboo Darts | **Volley**: every 4th throw fires 7 darts in a 40° fan. |
| River Stone | **Ripple**: every skip makes a small splash ring; every 5th stone skips up to 8 times. |
| Beehive | **Queen's Brood** (user): every 6th hive leaves a honey splash that slows robots by 50% for 6 s, spawns 6 bees instead of 3, and a Queen Bee — visibly bigger, 3x damage, stays 3x longer. |
| Anchor | **Undertow**: every 4th anchor pulls robots within 5 m to the impact point before the floor shakes. |
| Prism Shard | **Rainbow Edge** (user): now a **sword you swing** (melee, 2.2 m reach, 100° arc). While it sits in any of your 3 slots you have a **shield heart** that comes back 1 minute after it breaks. After 6 robots scrapped with it, it shines rainbow: the next swing has 3x the area and 2x damage, and robots scrapped by that swing count toward the next charge, so charges can chain. |
| Magnet Bola | **Overcharge** (user): while in a slot, every 3 robots scrapped with *any* weapon charge it; when charged it glows purple and the next bola has 3x range and 3x power. |

### 7 new weapons (20 total)
| Lvl | Weapon | What it does | Skill |
|---|---|---|---|
| 33 | Lotus Chakram | A petal ring that flies out, hovers and spins for 1.5 s, cutting what touches it, then returns. | **Lotus Guard**: every 8 robots scrapped → 2 chakrams orbit you for 10 s. |
| 36 | Coconut | Heavy lob that cracks and splashes milk: robots in 3 m slowed 30% for 3 s. | **Bounce**: every 3rd coconut bounces twice more before cracking. |
| 39 | Rust Wrench | Spinning wrench that knocks off armour plates and shields in one hit. | **Strip Down**: every 5 plates knocked off → next wrench strips all armour within 4 m. |
| 42 | Thistle Caltrops | Scatters 6 thistle spikes on the floor; walkers that step on them are hurt and slowed. | **Golden Thistle**: every 20 robots tripped → next scatter is 12 golden spikes that burst. |
| 45 | Paper Swallow | A folded bird that turns gently toward the nearest robot. | **Flock**: every 6th throw releases 5 swallows that each pick a different robot. |
| 48 | Comet Seed | Thrown up; 0.6 s later it falls on the aim point, big blast (4 m). | **Meteor Shower**: every 3 robots scrapped → the next comet comes down as 5. |
| 50 | **Solarpunk Scythe** | Melee swing, reach 1.5x the Prism sword (3.3 m), 140° arc. While held, dash range doubles. | see below |

**Solarpunk Scythe** (user's design, the 20th weapon):
- While held: dash range 2x.
- Every 20 robots scrapped with it: +1 bonus heart, up to +20.
- Every 100 robots scrapped with it: buff **SolarVampire** for 60 s — attack speed 20x (capped, see engine),
  damage 1.5x, move speed 2x, and +1 heart every 6 robots instead of every 20.
- At 666 robots scrapped with it: SolarVampire lasts 6 minutes from then on, plus two permanent buffs:
  **SolarAegis** (−30% damage taken) and **SolarPlasma** (an aura of 2 m radius: everything inside takes
  20% of the scythe's damage every 2 s).
- Buffs stay on the player when the weapon is switched (user). Permanent = for the rest of the run in Open
  World, and for good in Islands (same counting rule as every skill).

### 6 new infusions (10 total)
Existing: Solar (3), Storm (11), Frost (17), Vine (23). Planned before: Echo, Gale. New:
| Lvl | Infusion | Effect |
|---|---|---|
| 31 | Echo | Every hit repeats as a ghost copy 0.4 s later at 50% damage. |
| 35 | Tide | Hits splash water: knock back, and wet robots take double Storm chains. |
| 41 | Gale | Hits blow robots 3 m away from you; airborne robots take +50%. |
| 44 | Spore | Hits leave a spore cloud (2 m, 4 s) that poisons. |
| 47 | Bloom | Scrapped robots drop a petal; walking over it heals a quarter heart. |
| 52 | Rust | Hits corrode: armour and shields break 3x faster; corroded robots take +20%. |

### Order
Engine pieces → **weapons P6** (skills for kunai, sunstar, leafrang, mallet, seedbomb, thornspear, gearsaw)
→ **P7** (skills for darts, riverstone, beehive, anchor; prism sword; magnet charge) → **REVIEW P5–P7**
(Opus) → **P8** (chakram, coconut, wrench, caltrops) → **P9** (swallow, comet, scythe) → **P10** (6 infusions)
→ REVIEW P8–P10 → READER → FIX → REVIEW FINAL. `weapons/plan.json` grows from 24 to 30 units (LEAD step,
Organizer).

Done when: all 30 weapon units pass the checker, every skill has a check that triggers it, and the user
has tried the leafrang, prism, beehive, magnet and scythe skills.

---

## v0.7 — Bigger islands, a boss every level, new robots, achievements

### Islands
- **Double the size and the number of islands**: 4–8 islands per level (was 2–4), platforms 12–15 m a side
  (was 8–10.5), bridges 7–10 m. Robots spread over the platform in 2–3 groups instead of one tight cluster.
- **A boss at the end of every level** (Champions for 1–9: user OK 2026-11-29): the last island is a round boss arena. Levels 1–9 end
  with a **Champion** (a big elite of a robot you already met: 6x health, 1.4x size, its own boss bar).
  Levels 10/20/30/40/50 introduce the 5 bosses; after that, any boss met so far, scaled by level.
- Frame rate measured again at 1600x900 (target ≥ 30 fps as now).

### Bosses (5 total: 1 now + 4 new)
| Lvl | Boss | Idea |
|---|---|---|
| 10 | Harvester (done) | |
| 20 | Hive Queen | Flying hive that releases drone swarms; weak spot: the honey core when the shell opens. |
| 30 | Colossus | Walking solar tower; knock out its 3 knee panels, then its head lowers. |
| 40 | Warden | Fast duellist with a light shield that blocks from the front; makes you use arcs and skills. |
| 50 | **Sunforge Titan** (new) | Huge forge robot that cracks the arena with mortar strikes; heat vents open in turn. |

### New robots
Planned before: Mirror (reflects one throw), Mender (repairs others), Thresher (spinning blades), Hopper
(**jumping**). New from the user's list:
| Robot | Behaviour |
|---|---|
| Sprinter | **Running**: fast, runs zig-zag at you, low health. |
| Dodger | **Dodging**: sidesteps when you throw at it (0.6 s cooldown), so you need wide or homing weapons. |
| Wasp | **Second flyer**: fast, strafes in circles at 4–6 m height, shoots a slow needle. |
| Archer | **Moves and has a bow**: keeps 15–20 m away, walks sideways, shoots arrows you can cut down. |
| Mortar | **Splash attacks**: lobs shells that land on a red ring after 1.2 s, 3 m splash. |
That makes 17 robot types + 5 bosses. `enemies/plan.json` grows; packages P5–P10.

### Achievements page (main menu > Achievements)
20 achievements, each with an icon, a progress bar where it counts something, locked/unlocked, and a
top-line popup when one unlocks:
1. **First Cut** — scrap your first robot. 2. **Island Hopper** — clear level 1. 3. **Ten Down** — clear
level 10. 4. **Halfway There** — clear level 30. 5. **Harvest Over** — beat the Harvester. 6. **Queen's Fall**
— beat the Hive Queen. 7. **Giant Slayer** — beat the Colossus. 8. **Wardenbreaker** — beat the Warden.
9. **Forge Quenched** — beat the Sunforge Titan. 10. **Full Satchel** — unlock all 20 weapons.
11. **Elementalist** — unlock all 10 infusions. 12. **Untouched** — clear a level without losing a heart.
13. **Hat Trick** — scrap 3 robots with one throw. 14. **Wanderer** — walk 10 km in Open World (total).
15. **Survivor** — last 10 minutes in one Open World run. 16. **Pod Collector** — take 10 landmark seed pods.
17. **Daily Gardener** — finish 3 daily runs. 18. **Sharp Eye** — clear a level with ≥ 90% accuracy
(≥ 20 throws). 19. **Night Bloom** — trigger SolarVampire. 20. **Eclipse** — scrap 666 robots with the
Solarpunk Scythe.

Done when: all levels 1–60 are winnable in the headless sim with the weapons unlocked by then, every boss
has a passing check, and the Achievements page shows all 20 with correct progress.
