# PLAN — how Uncertainty Cut should be, and what is planned

Part 1 holds the **rules of the game**: how it must behave, from the user's decisions. Every package follows
them; a rule changes only when the user changes it. Part 2 holds the **plans of the open snapshots** with the
user's designs copied in full (the chat gets cleared). Checkboxes and the current state are in ROADMAP.md;
what was built is in CHANGELOG.md. A choice the user left open is marked **(default)**.

---

# Part 1 — Rules of the game

## 1. What the game is
- A 3D game about cutting rogue robots. PC, mouse aim, WASD walk, mouse look. Solarpunk look, natural
  backgrounds, robot enemies. Original names, look and content: never copy an existing game.
- Two modes: **Islands** (seeded levels of floating islands, cleared one after another) and **Open World**
  (endless seeded land, survive as long as you can). The same seed always builds the same world.
- Free, offline, no account. Only full versions (v1, v2, …) are released on GitHub; v0.x snapshots are notes.

## 2. Progression
- **Islands:** the Reed Kunai is owned from the start. **One new weapon unlocks every 10 levels, when the
  boss of that level is beaten** (level 10, 20, 30, …), in the weapon order of `weapons/plan.json`.
- **Infusions unlock with achievements** (one achievement each), not by level.
- **Exclusive weapons** (all scythes, Trident, Cherry Bow, Lava Scythe, Clockwork Scythe) are found only in
  the Open World, each in its own special building. Whether one spawns is fixed by the seed. If you already
  own it, its building holds a buff plant instead. They never show on the map, except with the Creative
  toggle "Show exclusive weapons on the compass". The building glows in the weapon's colour from 80 m and a
  chime plays within 40 m.
- **Death:** in Islands you start the same level again. In Open World the world is lost (a saved world is
  deleted when you die in it). The best Open World time (minutes) and the best Islands level are shown at the
  bottom right of the main menu.
- Mastery kill counts are kept for good (also across modes). Settings > Gameplay > "Reset weapon kill counts"
  resets only kill counts and Masteries. Settings > Gameplay > Weapon Mastery off = Masteries do nothing.
- Rhythm/Surge counters start from zero in every Open World run and are kept in Islands.

## 3. Difficulty
- Robots attack **twice as fast** as in v0.6 (all attack timers halved).
- **Islands, every 100 levels** (100, 200, …): all robots +50% HP (stacks forever); +10% move speed, attack
  speed and damage (stacks up to +50%); +50% seeds earned (stacks forever).
- **Islands buff plants:** each level has a 10% chance of one random buff plant on island 4, 5 or 6; 90% of
  levels have none.
- **Islands from level 600:** every robot is an Elite and every level ends with a boss. **From level 1000:**
  every robot is a boss.
- **Bosses:** levels 1–9 end with a Champion. From level 10 a boss every 10 levels: 10 different bosses for
  levels 10–100 (one new boss each 10 levels). From level 110 the order starts again from the 10th boss's
  place in the cycle (110 = boss 10, 120 = boss 1, … **(default)** reading of "re-starts from the 10th boss").
- **Open World, every 10 minutes:** all robots +5% move speed, attack speed and damage (up to +50%), +10% HP
  (stacks forever). The boss of that 10-minute mark spawns with the buffs of the previous marks only.
- **Open World spawns:** one Elite every 5 minutes, one boss every 10 minutes. After 2 hours every robot
  except bosses spawns as an Elite. After 4 hours every robot spawns as a boss.
- **Elite:** a robot with 3x HP, 1.25x size, +25% damage **(default)** and a purple outline; Z shows it in a
  purple box.

## 4. Combat maths
- **Buffs add on the base.** Final stat = base x (1 + buff1 + buff2 + …). Base jump 1 m with +25% and +100%
  = 1 x (1 + 0.25 + 1.0) = 2.25 m, never multiplied together.
- **Every hit you take costs one heart**, so "less damage taken" does not exist. It is a **miss chance**:
  **Physical miss** (melee, contact, blasts that are not projectiles) and **Projectile miss** (bolts, needles,
  shells) are separate stats. Old "damage taken −X%" buffs become miss chance X% of the matching kind (blue
  mushroom, SolarAegis, Kraken: both kinds) **(default)**. Miss chance caps at 90% **(default)**.
- **Weapon size ≠ area size.** Weapon size = the melee reach of sweeping weapons (swords, scythes, spear).
  Area size = blasts, splashes, auras.
- **Hit / attack / kill:** an attack is using the weapon (throw, swing, dash), hit or not; a hit touches a
  robot; a kill scraps it. Each skill says which it counts.
- Swords and scythes swipe a 120° arc. All scythes share one reach (3.4 m), longer than swords (2.4 m).
- Enemy projectiles ignore debuffs (only the Ice Shield aura slows them), can be cut by your attacks and are
  blocked by shields. Shields come back one at a time.
- A robot attacks you only when it can reach you: melee needs you within its reach **in height too**
  (|height difference| ≤ 1.5 m **(default)**); ranged robots need a clear line of fire.
- Stat caps only where the game breaks: 1 throw per 0.03 s and 60 of your projectiles in the air.

## 5. Skills and Mastery
- Every weapon has 3 layers in purple text: **Rhythm** (every Nth hit/attack), **Surge** (a timed buff or big
  attack), **Mastery** (a permanent named buff at a kill count, 200 for most).
- **Auras made by a Mastery are permanent** and work without the weapon in hand or in a slot.
- Kills by an aura, an ally or a hacked robot count for **the weapon in your hand** and for its Mastery.
- Inventory: a mastered weapon shows a **purple star** at the top right of its card. Clicking it turns that
  Mastery off (hollow star) or on (full star). The star counter of active Masteries is purple too.
- Mastery events with a counter or a timer (Hollow Purple, Lava Crescent, the whale…) show a small bar with
  the event's icon in the event's colour: filling with attacks/hits/kills, or counting down.

## 6. Allies
- Allies follow you, pick **different** targets from each other, and teleport near you when outside the
  render distance or when they fall off. The player can never hit or hurt allies.
- Robots attack the last one who attacked them, unless locked on the player.
- In Islands allies are kept: they come with you to the next level.
- At most 12 active allies; a 13th replaces the oldest temporary one (bees first). Mastery allies (unicorn,
  fish, harp, paper dragon, small volcano) never count.
- X key: boxes around allies with their distance and stats. Normal ally green, immortal ally pink, special
  entities (eggs, turrets, volcano) gray.

## 7. Worlds
- Biomes are BiomeDefs (Islands) and WorldGen entries (Open World); each shows in the biome picker, the
  Library and the compass. A biome with its own structures has them in both modes.
- Buildings stand on a flat footing: the ground under a building is levelled (or the building gets a stone
  base down to the lowest corner), never floating or cut into a slope.
- Urban City: gray ground, long roads, broken cars, broken giant robots as buildings, no trees or flowers.
- Buff plants respawn after 10 minutes and are placed by the seed.
- Flying robots spawn in the air above an island (higher than ground robots), never below or beside it.

## 8. Interface
- One **Hints** page (scrollable) holds everything a player must know: controls and shortcuts, how to equip
  weapons, how worlds are made, how robots scale, Rhythm/Surge/Mastery, buffs and miss chance, allies. It
  opens from the main menu, the pause menu and the Satchel (button left of Close). No other screen repeats
  these texts.
- One **Stats** page (main menu and pause menu): every current stat of the player, allies and robots with
  base and max values, plus difficulty sliders: debuffs for the player and allies, buffs for robots.
- Short labels only; no explanation lines under buttons. "Mixed" = biomes that change every few levels.
- One sorted buff bar next to the hearts; Tab shows names.
- Achievements unlock with a popup line at the top.

## 9. Performance budget
Medium preset on the test PC (Intel UHD, 1600x900): Open World render distance 5 ≥ 50 fps, Islands ≥ 40 fps,
menus ≤ 3 ms GPU. Check with `node engine/perf.mjs --only <place>`. Every package keeps these numbers.

---

# Part 2 — Plans of open snapshots

## v0.6 — Weapon skills + playtest list 3 (current)

### A. Bugs (Organizer)
1. **Hollow Purple spawns before 100 kills**, sometimes back to back (seen by the user). Find the counter bug.
2. **Accuracy is always 0** on the level result: remove accuracy from the result screen (and the "Sharp Eye"
   achievement becomes "clear a level without losing a heart in under 60 s" **(default)**).
3. **Drones circle instead of attacking**: they must close in and attack the player.
4. **Robots below you still hit you** from metres below (rule 4: height check).
5. **Prism Shard lags**: find the cause and fix it.
6. **Reed Kunai Projectile Control** misses small robots, does not aim at weak spots and targets enemy
   projectiles. It must home on weak spots/critical parts of robots only and not miss.
7. "Why is the game bright and foggy?" Find the cause; add **Brightness** and **Fog** settings (Video).

### B. Interface (Organizer)
1. Hints page (rule 8); remove the "how to equip" lines from weapon texts and every repeated help line.
2. Stats page with difficulty sliders (rule 8).
3. Delete unneeded text: "The same seed always makes the same world", "No daily run yet today; same world for
   everyone today.", "empty = random" and similar. "Any (changes every few levels)" → "Mixed".
4. Islands: "Play Islands" → "**Play LV XXX**" (XXX = highest level reached). Under it "**Play LV N**" with a
   number box: starts at level N without changing the highest level; the box is empty every time; unlocks
   after level 100.
5. Open World: "Play Open World" → "**Play New World**", and "**Play Saved World**" under it. Pause menu
   **Save** in Open World saves seed, position, robots scrapped and time (one save slot **(default)**).
6. Best records at the bottom right of the main menu (rule 2).
7. Z: bosses in red boxes, Elites purple. X: allies (rule 6).
8. Mastery stars in the Satchel (rule 5) and event bars (rule 5).
9. **Mouse designs** (user pick 2026-12-02, numbers from docs/cursor-designs.html): 6 cursor themes, each a
   cursor + its tail: cursor 7 Circuit leaf + tail 2 Falling leaves; cursor 8 Cherry petal + tail 5 Cherry petals;
   cursor 5 Kunai tip + tail 8 Growing vine; cursor 6 Dewdrop + tail 7 Water ripples; cursor 4 Sun shard + tail 10
   Prism ribbon; a new cyberpunk cursor + tail 6 Circuit trace. Default: a random theme every time the game
   opens; Settings lets the player pick one theme to always use.

### C. Weapons (weapons area; designs from the user)
- P16 echo, tide, gale · P17 spore, bloom, rust (infusions, as planned).
- **Mastery additions** (the existing Mastery stays, these are added):
  - Reed Kunai: Projectile Control fix (A6).
  - Sun Star, Sunlit: the Halo becomes permanent too, and 1.5x bigger.
  - Leafrang, Evergreen: +10% weapon size for every weapon.
  - Clockwork Mallet, Tick-Tock: +10% knockback and +10% projectile miss.
  - Seed Bomb, Gardener: +10% damage for splash-area attacks.
  - Thorn Javelin, Briar: a 5 s stun on every robot that newly enters a 6 m radius (each robot can be stunned
    this way once every 20 s **(default)**), and every 100 kills a random buff-plant effect.
  - Gear Saw, Gearhead: +10% projectile damage; projectile speed +10% instead of +15%.
  - Bamboo Darts, Hawk Eye: +20% poison damage for poison effects (it does not poison by itself).
  - River Stone, Stepping Stones: the move-speed stat raises the Flood explosion area, and +10% weapon size for
    every weapon.
  - Beehive, Beekeeper: +10% damage; the bee aura is permanent and needs no beehive.
  - Moss Anchor, Moss Heart: +1 shield that needs no weapon.
  - Prism Shard: lag fix (A5); Mastery makes the shield permanent without the weapon.
  - Magnet Bola: base damage 0.2, explosion damage stays high (the magnet pair is the point). The hollow blue
    and red aura of the Mastery must damage robots (bug: it does not).
  - Lotus Chakram: the lotus under you is semi-transparent, 2x its size and 2x its explosion area.
  - Cannon Coconut: Mastery +2 bounces for bouncing projectiles and +10% knockback.
  - Thistle Caltrops: Mastery +25% jump and +20% splash duration.
  - Paper Swallow: Mastery summons a **Paper Dragon** ally (flies, 200 HP, breathes fire at robots). When it
    dies it becomes a **paper egg** (special entity) that gives all allies +20% physical miss for 5 minutes,
    then hatches again at full HP.
  - Comet Seed: Mastery +10% area for area attacks, and a comet falls on the nearest robot every 30 s
    (no weapon needed).
  - Solar Spear: clicking while holding it **dashes** (no swing). Mastery: 2x dash distance, 2x dash speed,
    +1 shield (permanent).
- **Rust Wrench rework (cursed weapon).** It deals no damage. Each hit gives that robot +2% HP and damage
  (permanent for that robot, up to +200%). The **5th hit** hacks it: it becomes a **Hacked Bot** ally that
  fights other robots. Hitting a Hacked Bot still gives it the +2% (it is a bot; not on non-bot allies). A
  maxed Hacked Bot is healed 2% instead. Every 20th wrench on a Hacked Bot: 15 s of +50% damage and move speed
  for that bot. One Hacked Bot at a time. **Mastery after 200 kills by Hacked Bots:** 2 Hacked Bots; the buff
  every 10th wrench; a semi-transparent golden **Gear Halo** above your head gives all allies a random +20%
  buff every minute for 30 s.
  (Needs the ally system: built with v0.8's ally engine, moved first in v0.8.)

### D. v0.6 close
REVIEW P14–P17, FIX P9–P13, READER, REVIEW FINAL; the user tries kunai, chakram, magnet, spear.

## v0.7 — World, robots, bosses, difficulty

### Worlds (worlds area)
- worlds REVIEW P5–P9 (Crimson lava streaks look like diagonal lines near the camera in level 27; Foundry
  readability).
- **Urban City rework:** 3+ building kinds that look like real ruins (broken towers with floors and windows,
  collapsed blocks, giant broken robots as buildings), long gray roads, broken cars, gray ground, no trees or
  flowers (rule 7).
- **Buildings on hills** (rule 7) in every biome.
- **Volcano biome** (Open World): lava instead of water (lava hurts you), burned trees, at least 2 Amber
  Glowcaps, 20% chance of a gigantic volcano with an interior (holds the Lava Scythe building).
- **Clockwork biome** (Open World and Islands): building-sized pendulum clocks, big golden gears and clocks
  lying around, metallic yellow ground, no trees or flowers.
- Encounter pictures in the Library and on the map; Creative toggle for exclusive weapon stars.

### Islands (Organizer + worlds)
- 4–8 islands of 12–15 m, robots in 2–3 groups; fps measured again (≥ 40).
- Every level ends on a boss island; difficulty rules of Part 1 section 3; unlock rule of section 2.
- Allies kept between levels (with the ally engine).

### Robots and bosses (enemies area)
- All robots attack 2x faster (rule 3). Drones attack (A3). Flying spawns above islands (rule 7).
- **Stilt Picker:** two phases. Phase 1: the full robot, 5 HP. When phase 1 dies (wherever it is hit), phase 2
  appears: the legless form, 3 HP. It cannot be one-shot.
- Elites and boss scaling (rule 3).
- 10 bosses: Harvester (done), Hive Queen, Colossus, Warden, Sunforge Titan (planned), plus 5 new
  **(default designs, the user may change them)**:
  - **Tide Engine**: a crab-shaped pump robot that floods the arena in rings you must jump over.
  - **Gear Hydra**: three snake-necked gear heads; cut one and the others speed up until all three are down.
  - **Mirror Monarch**: a glass knight that copies your last weapon's skill back at you.
  - **Thunder Loom**: a hovering weaving machine that strings lightning lines between pylons.
  - **Overseer Prime**: the final boss, a giant eye on four legs that uses the attacks of the 9 before it.
- New robots: mirror, mender, thresher, hopper, sprinter, dodger, wasp, archer, mortar (appendix C).
- Achievements page with 20 achievements (appendix C); infusions unlock with achievements (rule 2).

## v0.8 — Exclusive weapons and allies
Engine first (Organizer): ally base class (follow, target, teleport, aggro "last attacker", X boxes, kept
between levels), Hacked Bots (Rust Wrench rework), Paper Dragon, flying and stamina bar, riding, portals,
water areas, lava areas, bow draw, returning throw, air jump. Then weapons LEAD for the 9 weapons → one
Writer package per 2 weapons → REVIEW → FIX. The buildings come from the worlds area (REQUESTS.md).

Weapon designs: appendix D (Ice, Crimson, Cherry, Shadow, Solarpunk Scythes, Trident, Cherry Bow) and
appendix E (Lava Scythe, Clockwork Scythe).

## v1 — Release
Juice pass (hit-stop, camera shake, kill-cam, combo counter, per-biome music), balance pass (every level 1–60
winnable in the headless sim with the weapons owned by then), Windows export, smoke test, GitHub release.

## After v1 (note only)
Crafting: breakable objects (trees), collectable items (wood, ores), craftable weapons and buildings placed in
the Open World; Open World saves keep those objects with position and rotation; new robots.

---

## Appendix C: robots, bosses, achievements (v0.7)
**Bosses:** Hive Queen (20): flying hive that releases drone swarms; weak spot the honey core when the shell
opens. Colossus (30): walking solar tower; knock out 3 knee panels, then the head lowers. Warden (40): fast
duellist with a front light shield. Sunforge Titan (50): forge robot that cracks the arena with mortar strikes;
heat vents open in turn. Levels 1–9: Champion = a known robot with 6x HP, 1.4x size and a boss bar.

**Robots:** Mirror (reflects one throw), Mender (repairs others), Thresher (spinning blades), Hopper (jumps),
Sprinter (fast zig-zag, low HP), Dodger (sidesteps throws, 0.6 s cooldown), Wasp (flyer, circles at 4–6 m,
slow needle), Archer (keeps 15–20 m away, walks sideways, arrows you can cut), Mortar (shells land on a red
ring after 1.2 s, 3 m splash).

**Achievements** (icon, progress bar, popup): 1 First Cut (first robot). 2 Island Hopper (level 1). 3 Ten Down
(level 10). 4 Halfway There (level 30). 5 Harvest Over (Harvester). 6 Queen's Fall (Hive Queen). 7 Giant Slayer
(Colossus). 8 Wardenbreaker (Warden). 9 Forge Quenched (Sunforge Titan). 10 Full Satchel (all weapons).
11 Elementalist (all infusions). 12 Untouched (level without losing a heart). 13 Hat Trick (3 robots with one
throw). 14 Wanderer (10 km in Open World). 15 Survivor (10 minutes in one Open World run). 16 Pod Collector
(10 landmark pods). 17 Daily Gardener (3 daily runs). 18 Quick Cut (level without losing a heart in under
60 s). 19 Night Bloom (SolarVampire). 20 Eclipse (666 robots with the Solarpunk Scythe). Infusions are tied to
achievements 2, 3, 12, 13, 14, 15, 16, 4, 17, 18 in level order **(default)**.

## Appendix D: exclusive weapons (user designs, v0.8)
Bow and crossbow: hold to draw (range grows), release to shoot. Trident: thrown, returns after a hit or at max
range; cannot be thrown again until back.

**Ice Scythe.** Any biome with ice (Frostglass Fjord), 50% per biome area. Every 3rd hit freezes robots in the
swipe for 30 s. 12th hit: 6 icicles fly out of the swipe (each freezes, 50% damage). 20th hit: ground slam,
300% within 6 m, then 6 small ice mountains rise around you and push robots back. 200 kills, **Ice Shield**:
shields come back every 30 s instead of 60 (Prism too), +3 shields, a 6 m ice aura that slows robot attack
speed 33% and robot projectile speed 50%.

**Crimson Scythe.** 50% in a Crimson Forest. Every 5th attack: fire breath in front (5 m), 100% damage/s, sets
robots burning, 6 s (adds +6 s if already breathing). Every 10th attack: the next 2 attacks deal 3x damage with
3x reach. Every 30th attack: **Lava Walker** 5 min, a trail of burning lava pools (10 s each). 300 kills,
**Eternal Dragon**: dragon wings, fly for 2 minutes; flight stamina refills 0 → 100% in 5 min, yellow bar under
the hearts and shields; 2x projectile speed, 2x projectile range, 1.5x base damage for every weapon.

**Cherry Scythe.** 50% in a Cherry Forest. While held, **Cherry Regeneration**: one lost heart back every 2 min.
Every 7th hit: 3 cherry swords (2 m) spin around you for 30 s, 150% damage. Every 20th hit: a **Cherry Bear**
ally (1.6x player size, pink): robots it hits target it; 200% weapon damage at 60% of your attack speed (follows
your attack-speed buffs), your walk speed (follows speed buffs), 10 hearts; one at a time, a 20th hit with the
bear alive heals it. Every 70th hit: a **Beehive** (70 hearts) that sends 3 bees, each at a different robot;
bees return every 6 s; stung robots go for the hive; the hive despawns outside render distance. 777 kills,
**Cherry Pie**: Regeneration every 30 s, swords permanent and 2x faster, 2 bears with 20 hearts, hive 300 hearts
and a flying **Queen Bee** (bear-sized, bear behaviour, 66 HP, 300% damage) when none is alive; the queen
teleports to you and stays when the hive despawns.

**Shadow Scythe.** 50% in an Urban City. While held: dash range 2x, walk and sprint 2x. A robot killed with it
comes back as your **hacked robot** (base stats, green aura), one at a time. Every 50 attacks it switches
between **Shadow Scythe** and **Shadow Crossbow**. Attack and projectile speed +5% per hit, reset every 50
attacks. Every 4th hit: 4 shadow missiles at the 4 nearest robots, 120%. Every 101st hit: a **Shadow Turret**
ally (44 HP, only teleports to you), 1 missile every 10 s. 404 kills, **Shadow Hacker**: 3 hacked robots,
bosses can be hacked (a hacked boss replaces a non-boss one), +20% all stats for all allies, the turret uses the
weapon's attack and projectile speed, and +0.5% attack and projectile speed per hit with no limit or reset.

**Trident.** Underwater in the middle of the Ocean (one per ocean area). While held: 5x move speed and 2x damage
while touching water. Every kill leaves a 10 s splash-water area (20% damage/s; standing in it = touching
water). Every 10 kills: the next attack sends a **tsunami** (20 m wide, 10 m high, 40 m, 10x damage) that leaves
splash water. Every 67 kills: a **whale** falls; every robot within render distance takes 222 damage. 200 kills,
**Kraken**: a **Fish** ally flies next to the ally with the highest base damage (+20% all stats, 1 heart every
20 s); the whale comes from kills with any weapon; 6 tentacles pull 6 robots within 30 m into a line in front of
you and slow them 20%; +10% miss chance (both kinds).

**Cherry Bow.** 33% in a Cherry Forest. 3-attack cycle: arrow → cherry beam (pink light through everything) →
cherry bomb (splash). 20 kills, **Tessa's Courage LV1**: +20% all stats. 77 kills, LV2: every kill drops a
**Tiramisu**: walking over it gives +1% to a random stat, with a 5% chance it also gives robots +1% HP and
damage. 200 kills, LV3: a **Unicorn** ally: Shift next to it rides it, Shift again gets off; riding = 3x move
speed and jump, anything that hits you takes 20% back; dash while riding opens a **portal** 5 m ahead; two
portals link; max 2 per world (a new one replaces the oldest); the unicorn is immortal and never targeted.
777 kills, LV4: a **Harp** makes a 30 m music-rain area (notes fall and explode); inside it **Tessa's Music**:
+20% all stats and the bow shoots music notes in all 3 attack styles.

**Solarpunk Scythe.** 50% in a Verdant Meadows area, in a Solar Altar. While held: dash range 2x. Every 20 kills
with it: +1 bonus heart (up to +20). Every 100 kills: **SolarVampire** 60 s: attack speed 20x (capped), damage
1.5x, move speed 2x, +1 heart every 6 kills. 666 kills: SolarVampire lasts 6 min, plus **SolarAegis** (30% miss
chance, both kinds) and **SolarPlasma** (2 m aura, 20% of the scythe's damage every 2 s).

## Appendix E: Lava Scythe and Clockwork Scythe (user designs, v0.8)
**Lava Scythe.** Inside the Volcano Mountain building, Volcano biome, Open World.
- 3rd attack: lava areas splash in front of you, burning robots for 50% of the weapon's damage every 2 s, 20 s.
- 6th attack: 4 Lava Seeds thrown at the 4 nearest robots; each explodes for 200% and leaves a lava splash.
- 9th attack: a **Lava Shield**. When it breaks it makes a 2x-size lava splash with 2x duration; it breaks
  itself after 30 s. A 9th attack while you have it breaks it and makes a new one at once.
- 12th attack: 3x damage for the next 3 hits with any weapon, and +50% physical and projectile miss for 20 s.
- 15th attack: a large neon-red crescent projectile that pierces everything, 3x damage.
- While in the active slot: volcano lava does not hurt you, and you deal 1.5x damage while touching lava
  (lava splashes count).
- 700 kills, **Lava Lord** (permanent): lava never hurts you; touching lava gives +10% damage and +10% attack
  speed (no weapon needed); when a shield breaks or you get hit, a lava splash appears under you; every 50th
  kill with any weapon fires the Lava Crescent; a **Small Volcano** entity throws a Lava Seed at the nearest
  robot every 20 s.

**Clockwork Scythe.** 50% in a Clockwork biome, Open World.
- 3rd attack: a golden gear spins around you (you are its centre), 50% damage, 30 s.
- 6th attack: ground slam, 300% within 10 m.
- 9th attack: teleports you 15 m above the nearest robot; the 10th attack is a falling smash (10 m radius),
  +20% damage per metre fallen (jumping higher first adds more).
- 12th attack: golden clock-hand projectiles at the nearest robot, count = active Masteries (min 1), 120% each.
- 15th attack: **Overtime** 20 s (+50% attack speed, +20% damage) and 4 gold chevron projectiles in the 4
  directions, 200% each.
- While in the active slot: you can jump in the air (air jump).
- 600 kills, **Clockwork Heart** (permanent): after dying you are reborn with a 20 m white explosion (2000% of the
  weapon's damage) and full normal hearts (3 Islands, 5 Open World); the rebirth recharges in 30 min. Double jump
  and air jump for good. In the air with the Clockwork Scythe active, the next attack is the 10th-attack smash
  (if it is the 10th, it counts as the 10th, keeping the combo loop). Every 60 kills with any weapon: the 4 gold
  chevrons.
