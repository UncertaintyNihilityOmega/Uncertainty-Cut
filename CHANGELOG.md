# CHANGELOG

Snapshots (v0.1, v0.2, …) are notes of what was done, not releases. Full versions (v1, v2, …) are released on
GitHub.

## v0.6 — Weapon skills (in progress)
- **Skills:** every weapon gets a combo or charge skill, written in purple under its blue stats (Satchel,
  Library). A purple ring on each HUD slot fills as the skill charges and pulses when the next use is special.
  Skill counts start from zero with each Open World run and are kept for good in Islands mode.
- **Buffs** (not tied to a weapon, they stay when you switch) show with their time left under the hearts.
  Attack speed is capped at one throw per 0.03 s and 60 items in the air, so big buffs never freeze the game.
- **Bonus hearts** (gold, taken before your normal hearts) and **shield hearts** (cyan, from items in your
  slots, back after a while). Long rows become "♥ x N".
- **Melee weapons:** left mouse swings in an arc in front of you; infusions work on swings too.
- Skills so far: Reed Kunai **Clean Streak** (5 hits in a row → the next kunai pierces the whole line for double
  damage), Sun Star **Star Storm**, Leafrang **Leaf Dance** (3 / 6 / spinning 6 on the 3rd / 6th / 12th throw,
  angles from where you face at that moment), Clockwork Mallet **Overwind**, Seed Bomb **Splash** (every burst
  leaves a pollen splash) + **Brood**, Thorn Javelin **Bramble Line**, Gear Saw **Overclock**, Bamboo Darts
  **Volley**, River Stone **Ripple**.
- Robots (review): every robot attack can be dodged by stepping back during its warning; drone dives can be
  sidestepped; seed bolts stop at cover; the Harvester's plates break off as scrap.
- Islands (review): Enemy Rush waves capped, the lift holds robots 4 s and they wake when hit, lighter Mistwood fog.
- **Playtest fixes (2026-11-30, run 6):**
  - Weapon Mastery kill counts (and reached Masteries) survive quitting the game. They were written to the
    save but dropped on the next start; the game now also saves when you leave a level early or close the window.
  - Settings > Gameplay > **Weapon Mastery** switch: off = Mastery skills and buffs do nothing (kills still count).
  - The item in your hand changes as soon as the item in the current slot (or the infusion) changes in the Satchel.
  - The Open World seed box starts empty every time (empty = a new random world).
  - Blue screen fixed: RESTART or MAIN MENU from the pause menu left the 3D world switched off (it is switched
    off while paused), so the next level ran but only the sky colour showed.
  - Lag and broken graphics after many levels fixed: meshes and materials of finished levels and unloaded
    Open World chunks are now released (they stayed in video memory until the game was restarted).
  - Every robot kill counts toward a weapon's Mastery: falls, burns, poison, pushes and chain effects count for
    the item that last touched the robot (or the item in your hand when nothing did).
  - **Big crowds** (measured with 60 robots): robots far away update less often (every 2nd frame beyond 30 m,
    every 4th beyond 60 m; bosses always); limbs only animate for robots in front of the camera; edge checks
    run every 3rd update; in slow-mo robots think 60 times a second instead of 240; after a slow frame the
    game catches up at most 3 frames of physics instead of 8. Robot cost per physics step about halved
    (headless, ~70 robots: 15 → 7.7 ms). Drawing many robots in one go (instancing) was measured and
    left out: with 60 robots on screen the GPU time did not change (22 ms) and drawing cost ~2.5 ms CPU.
- Content: weapons P13 (beehive, anchor, prism, coconut: Surge + Mastery), review of P9–P13; new Islands
  encounters Turret Nest and Sniper Pillars, new biomes Frostglass Fjord, Sky Reef and Mossy Foundry.

## v0.5 — Open World biomes, menu and fixes (closed 2026-11-30 by the user)
- **Performance update (2026-11-29 night):** the game uses far less GPU and memory. On the test PC (Intel
  UHD) the Open World runs at about 60 fps instead of 30, and menus cost almost nothing.
  - Item, robot and map pictures in the HUD, Satchel, Library and cards are drawn once and kept, instead of
    being live 3D scenes redrawn every frame. Only the big picture of the selected entry still turns.
  - The main menu shows slowly panning pictures of the biomes instead of a live world.
  - When the game is paused (pause menu, Satchel, Library from play), the world freezes as a picture and is
    not drawn at all.
  - Frame limit 60 by default; menus at most 60, pause 30, 15 when the window is in the background, 5 when
    minimised.
  - Open World: full detail and physics only near you (new setting **Simulation distance**); far ground is
    coarser and has no small props. The sky only changes while you cross into another biome.
  - **Graphics quality** Low / Medium / High / Custom in Settings > Video (shadows, anti-aliasing, render
    scale with FSR, distances, scrap). The game picks Medium once on integrated graphics.
  - Scrap sinks away after 25 s (new setting **Scrap pieces kept**). Music is stored as OGG (sounds 17 → 4 MB).
- **Fixes (2026-11-30):** Tab closes the Satchel again; long item texts scroll; equip by clicking a loadout
  slot first, then the weapon (clicking anywhere else lets go of the slot); "Throwables" is now "Weapons";
  **F3** switches between first and third person (rebindable); drones follow the ground under them (no more
  drones inside Open World hills) and fly up toward you when you are in the air; the open sea is its own
  **Open Ocean** biome (name, music and sky) instead of showing land biomes.
- **Playtest fixes (2026-11-29):**
  - New game icon (Solar hex, "Leaf cells", picked from 20 designs). It is saved under a new file name
    (`icon_v2.ico`), so Windows stops showing the cached old picture on the shortcut; small sizes are stored
    as bitmaps for Explorer.
  - Messages like "Island Clear", "Ambush!", "Enemy Rush", landmark names and the seed are a small line under
    the compass for 2.5 s (at most two) instead of big text in the middle of the screen. Entering a biome
    shows no message at all; its name stays in the top-left corner.
  - The compass is a semi-transparent half-disc: you stand at the middle of its flat edge, straight ahead is
    up, robots are pips at their real direction and distance, robots behind you are arrows at its ends.
  - Library > Maps: the biome previews no longer draw the sliding bars (they turned Glow back on).
  - Z-highlight shows only robots within 35 m in Islands (no limit in Open World).
  - Drones rise to their hover height at 1.2 m/s (was 3) and a dive climbs at most 1 m, so they no longer
    shoot up at a flying player.
  - Robots that want to cross to another island walk to the bridge mouth first instead of cutting across the
    platform corner into the void. Checked: 50 scouts dropped at random corners all reach the next island
    (before: 20 fell, none arrived).
  - Settings > Gameplay > **Weapon direction line** (off by default): a dotted line along the path the
    current weapon will take, with a ring where it lands.
  - Checker: tests run on default settings (Creative flying in the player's settings broke the dash test).
- **Crash fix:** on Intel UHD graphics the game flashed white blobs and crashed a few frames after start
  ("Vulkan device was lost" in the log; the GPU driver's Vulkan 1.3.211 fails during the menu's UI pass).
  The game now uses Direct3D 12 on Windows (same Forward+ look; Vulkan stays as the fallback). Checked: 45 s
  normal start and the full screenshot tour on D3D12 with no crash.
- **Moving bars fix:** faint blurred bars that slid up and down at the left edge of the screen (every mode)
  came from the Glow / bloom effect on Intel UHD graphics. Glow is now off by default, and switched off once
  for existing players (settings version 2). It can be turned back on in Settings > Video.
- Measured with glow off: Open World at render distance 8 runs at 30 fps (289 chunks), at 12 at 31 fps
  (625 chunks); the islands run at 31–33 fps on the same PC at 1600x900.
- Robots may step down from a ledge or a crate top onto ground up to 5 m below (only a real void stops
  them); in level 12 a spitter and four mites were stuck on a 2.2 m top and the level could not end.
- Content: weapons P1–P4 review fixes; new throwables Anchor, Prism, Magnet Bola (P5); new Islands biome
  Sunglass Dunes (from level 12) and the Ambush encounter (from level 14, robots climb over the edges).
- Checker: when a whole-level test fails it now lists the robots left, where they stand and what blocks the
  shot.
- **Daily seed:** a DAILY button in the Open World picker starts today's world (the seed is the date, e.g.
  2026-11-28), the same world for everyone that day. The best run of the day (longest time, then most robots)
  is kept for 14 days and shown under the button and on the end screen ("NEW DAILY BEST!").
- **Dash and sprint on E:** tap to dash (17 m/s for 0.2 s, one extra dash in the air, 0.75 s cooldown, a
  short FOV kick), hold to sprint (1.5x walking speed). Measured: one dash = 4.1 m. Shift is only "fly down"
  in Creative Mode again.
- **Compass strip** at the top of the HUD: headings slide by as you turn; robots within 70 m are pips at their
  bearing (bigger and redder when close, gold for bosses) or arrows at the edges when they are behind you; the
  next island to clear (Islands) and landmarks with a seed pod (Open World) are green leaves.
- **New-robot card:** the first time a robot type comes within 30 m, its Library entry slides in on the right
  (live preview, description, health, speed, attack) for 7 s. **L** pauses and opens the Library at that
  robot. Each type is introduced once (saved).
- **Landmarks** in Open World: up to one per 256 m square (same seed, same places), one kind per biome:
  Greenhouse Ruin (Verdant), Mistwood Tree-house, Solar Spire (Dunes), Frozen Turbine (Fjord), Scrap Tower
  (Rust Flats). Each has a name banner, robots that come to guard it as you approach, and a glowing seed pod
  that gives a heart back and 10 seeds. Measured: 41 landmarks of all 5 kinds within 1.2 km of the start.

## v0.4 — Open World (2026-11-28)
- **PLAY** now opens a world picker: **Islands** (the levels, with a biome choice: Any, Verdant Terraces,
  Mistwood Canopy) or **Open World** (a seed box: empty picks a random seed; the seed is shown on the HUD,
  in the pause menu and at the end, and the same seed always builds the same world).
- Open World terrain is made in 32 m chunks around you on worker threads (about 5.6 ms of work per chunk) and
  dropped one ring past the render distance. The 3x3 chunks under you are built at once so you land on ground.
- Five biomes blend into each other: Verdant Meadows (trees, rocks, solar panels, wind turbines, flowers),
  Mistwood (giant trees, mushrooms), Sunglass Dunes (cacti, solar fields), Frostglass Fjord (snowy pines, high
  hills) and Rust Foundry Flats (scrap heaps). Each has its own sky, fog, ground colours, music and robot mix;
  the HUD names the biome you are in and a banner shows when you cross into another. Seas cover lower land.
  Trunks, rocks and scrap have collision; small props fade out with distance.
- Settings > Video: **Render distance** (2–16 chunks, default 5), applied live; the fog follows it.
- Robots spawn in a ring 26–44 m around you (mostly at the sides and behind), more the longer you survive
  (4 at first, up to 16), tougher kinds over time; robots more than 110 m away are removed.
- 5 hearts, one back after 45 s without damage. The run ends when they are gone: time survived, robots
  scrapped, metres walked, accuracy, the seed, your best run, and seeds earned; Same seed / New seed / Menu.
- The main menu background follows the last mode played (an Open World fly-over, or the islands).
- Checker: same seed = same heights and chunks, different seeds differ, 5 biomes in a 4.8 km square, 82%
  land, the ring of chunks loads, the player stands on ground, robots spawn 26–44 m away, chunks unload.
- Measured on this PC at 1600x900: islands 31 fps; Open World at render distance 5 (121 chunks) 29–31 fps.

## v0.3 — Clean cuts (2026-11-28)
- Sharp throwables (blades, discs, darts, spear, saw, leafrang) cut the robot apart along a plane through the
  last hit: the plane holds the throw's direction and is tilted at random, every part it crosses is sliced in
  two with a glowing cut face, the halves spring apart as physical scrap, and a bright slash streak flashes
  across. Blunt ones (mallet, stone, seed bomb, beehive, blasts) still burst robots into scrap.
- New mesh slicer (core/slicer.gd): exact triangle splitting, closed caps (rings and holes too), convex hulls
  for the pieces; about 6.6 ms to cut a Sprocket Scout (18 parts), 2.4 ms to burst one.
- New **poison** status (green glow and sparks); the Vine infusion now poisons instead of burning. A robot
  finished by burn or poison is cut or burst depending on the last throwable that hit it.
- Scrap no longer keeps the white hit flash or a status glow.
- Checker: a cut test (sharp kill: 18 parts → 22 pieces; blunt kill: 18 → 18; poison after kunai: cut; after
  mallet: burst).

## v0.2 — On foot (2026-11-28)
- The player walks: WASD, Space to jump, mouse to look (the mouse is captured while playing and throws go to
  the centre of the screen). No more gliding from perch to perch: an island wakes when you walk onto it or
  onto the bridge leading to it, a soft green pillar of light marks the next island, "ISLAND CLEAR" shows
  when one is done, and the level is won when every island is cleared. Falling off costs a heart and puts
  you back on the last solid ground.
- Robots must be in reach when their wind-up ends, so you can step back out of a swipe.
- Settings > Gameplay: mouse sensitivity, invert mouse Y, and a **Creative Mode** title with a **Flying**
  toggle (Space up, hold Shift down, no gravity). Walk, jump, fly-down and highlight keys can be rebound.
- **Z** toggles neon-blue boxes around every robot with the distance in metres on top.
- Bridges: wooden posts planted into both islands and along the deck, braces into the ground at the ends,
  two ropes running post to post with a little sag, and invisible rail walls so you cannot slip off a bridge
  (robots and throws pass through them as before).
- Robots test the ground a step ahead and never walk off an edge on their own (they slide along it or stop);
  knockback can still ring them out. Flying robots (drones) steer only over their island (2 m margin); their
  dives still reach you.
- Checker: unit tests keep the old autopilot; a new walking test checks waking on approach, a fall costing one
  heart, and a scout stopping at the edge (measured 0.15 m from it).

## v0.1 — Frame and fixes (2026-11-28)
- The window fits the screen it opens on (16:9, at most 90% of the usable area, centred), also after leaving
  fullscreen. It used to open at 1600x900, taller than a 768 px screen.
- Settings: the slider bars show (their style had zero height) with round leaf-green knobs.
- Satchel: previews keep spinning when you click another item (one shared clock instead of a restart).
- Satchel and Library: every stat in blue, one per line: edge (SHARP / BLUNT), damage, throw rate, flight,
  knockback with how far it shoves a scout, pierce, ricochet, hit size, sticking, and each item's special
  effects (bees, shockwave, burn, freeze, chain lightning, roots, poison, snares…).
- Leafrang: flies straight out and comes home on the mirrored side (thrown N° right of where you look, it
  returns from N° left; straight out, straight back). Measured: -20° → +15°, 0° → 0°, +25° → -18°.
- New game icon: a robot face cut in two along a bright slash, with open scissors cutting across.
- Menus: leaf-and-brass mouse cursor and a glowing green tail that follows the mouse.
- Library (main menu): Enemies, Items and Maps tabs; every robot, boss, throwable, infusion, world and
  encounter with a live preview, its description and every stat.
- LICENSE (content CC BY 4.0, code MIT), README, GitHub remote.

## v0.0 — base game (run 1, 2026-11-28)
- Playable loop: main menu over a live level preview → seeded random level of 2–4 stations →
  Level Complete / Wilted → next level.
- Mouse-aim throwing (hold to keep throwing), item in hand, 3 loadout slots (1/2/3, wheel).
- Slow-mo toggle (Q, right mouse or the HUD switch): time slows only while you throw, with a teal
  vignette, muffled music and lower-pitched sounds.
- Reed Kunai, Solar Infusion (unlocks at level 3), Sprocket Scout robot that breaks into physical
  scrap, Verdant Terraces world (floating gardens, solar arrays, wind turbines, waterfall, clouds).
- Satchel (inventory) with live 3D previews, locked items shown by unlock level.
- Settings: volumes, fullscreen, v-sync, anti-aliasing, shadows, glow, SSAO, render scale, frame
  limit, FOV, screen shake, slow-mo speed and linger, crosshair, key rebinding, reset progress.
- 54 generated sounds and 9 music loops.
