# ROADMAP: build queue and current state

## Now
- Run 2 started 2026-11-28 ~13:45 UTC (5h window 2%, week 56%). v0.1 finished and committed; working on v0.2.
- The user's plan of 2026-11-28 is split into snapshots v0.1–v0.5 below. The content track (old queue items
  2–8) waits behind v0.2, because walking changes how levels are played and tested.
- GitHub remote `origin` added (https://github.com/UncertaintyNihilityOmega/Uncertainty-Cut, branch main holds
  only an initial one-line README). Nothing pushed yet: pushing waits for the user's yes.

## Rules
- After each step: run `node engine/check.mjs` (0 errors), commit only that step's files, update "Now".
- **Snapshots** (v0.1, v0.2, …) are notes, not releases. A task done in a snapshot is ticked here; when the
  snapshot is finished its notes move to CHANGELOG.md under that snapshot and its lines leave this file.
  "Done" below holds only tasks of the current snapshot. Only full versions (v1, v2, v3…) are released on
  GitHub (tag + release build).
- The queue holds unfinished items only. Queue numbers never change. Anything only the user can do goes
  under "For the user".
- Agent limits (user decision): at most 2 Sonnet Writers + 1 Opus Specialist at a time, launched only by the
  Organizer from a live session. No scheduled sessions. Usage gate: see AGENT-RUN.md.
- A package is one unit of work, one review entry and one commit: `P<n> <area>: <units>`.
  Snapshot work commits as `v0.x: <what>`.

## Snapshots (plan of 2026-11-28)

### v0.1 — Frame and fixes (done 2026-11-28; notes in CHANGELOG.md)

### v0.2 — On foot (current)
The player walks instead of gliding from perch to perch.
- [ ] Player body: WASD to move, Space to jump, mouse to turn the camera (mouse captured while playing, aim at
  the screen centre). Stations wake when the player walks onto or next to them; the level is won when every
  station is cleared. Falling off costs a heart and puts the player back on the last safe ground.
  Mouse sensitivity + invert-Y settings, rebindable move keys.
- [ ] Settings > Gameplay > **Creative Mode**: "Flying" toggle (Space up, hold Shift down, no gravity).
- [ ] **Z** toggles a neon-blue box around every robot with its distance in metres on top.
- [ ] Bridges: wooden posts planted into both platforms and along the deck; the ropes run post to post.
- [ ] Robots never walk off an edge by themselves (they test the ground ahead); knockback can still ring
  them out.
- [ ] Robots (drones above all) always spawn inside their platform, also on crowded stations.
- [ ] Checker: tests keep the old autopilot (player moved perch to perch), plus a walking test.

### v0.3 — Clean cuts
- [ ] Sharp throwables cut the robot apart along the plane of the last hit: every part is sliced, each half
  becomes physical scrap with a bright cut face. Blunt throwables keep the burst into scrap.
- [ ] Every throwable has `sharp` (blades, discs, darts, spear, saw = sharp; mallet, stone, bombs = blunt).
- [ ] Damage over time (burn, and a new **poison** status) finishes a robot the way the last throwable that hit
  it would: cut if it was sharp, burst if it was blunt.
- [ ] A cut-up death in slow-mo looks clean (cap faces, no holes), and stays within the scrap limit.

### v0.4 — Open World (core)
- [ ] Play button opens a **mode picker**: Islands (the current levels) or Open World.
- [ ] Open World: a seeded endless world (seed box; empty = random seed, shown so it can be shared; the same
  seed always gives the same world). Terrain is built in chunks around the player, on a worker thread when
  possible; chunks beyond the render distance are dropped.
- [ ] Settings > Video: **Render distance** (in chunks), applied live.
- [ ] Robots spawn in a ring around the player (not on screen, not too near), up to a cap that grows with
  time played; far robots are removed.
- [ ] Hearts, death and respawn, a score (kills, distance, time) and a result screen for Open World.

### v0.5 — Open World biomes and menu
- [ ] Several biomes in one Open World (verdant terraces, canopy, scrap fields, greenhouse glades, …),
  chosen by smooth noise (temperature / moisture), blended at their borders, each with its own props and
  robot mix.
- [ ] Islands mode: pick the biome before starting (or "Any" for the old rotation).
- [ ] The main menu background follows the chosen mode (islands orbit, or a slow fly-over of the open world).
- [ ] Performance pass: frame time at render distance 4/8/12 on the user's PC, chunk build time, node counts;
  README and CHANGELOG brought up to date for v0.1–v0.5.

## Queue (content track; resumes after v0.2)
2. **USER: play the gold level and approve the feel** (see For the user). Format freezes after this.
3. **Weapons** (`game/content/weapons`): LEAD done → P1–P8 (22 units: 17 throwables + 5 infusions, unlocks to
   level 48) → reviews after P4, P8 → READER → FIX → REVIEW FINAL. Done when: all 24 units pass the checker.
   Open: Sonnet FIX of P1–P4 (the "- [ ]" items in weapons/REVIEW.md; the leafrang curve item is replaced by
   v0.1's mirrored return), then P5.
4. **Enemies** (`game/content/enemies`): LEAD done → P1–P8 (11 robots + 4 bosses at levels 10/20/30/40) →
   reviews → READER → FIX → REVIEW FINAL. Done when: all 16 units pass and every boss is beatable.
   Open: Opus REVIEW P1–P4 (enemies/REVIEW.md has Organizer notes), then P5.
5. **Worlds** (`game/content/worlds`): LEAD done → P1–P8 (6 biomes + 9 encounters) → reviews → READER → FIX →
   REVIEW FINAL. Open: P4, then REVIEW P1–P4 (worlds/REVIEW.md has Organizer notes).
6. **Juice pass** (Organizer): hit-stop, camera shake tuning, kill-cam on last robot, combo counter, per-biome
   music variation. Done when: shown to the user on one level and approved.
7. **Balance + progression pass** (Specialist): difficulty curve, unlock pacing, stars, seed currency use.
   Done when: the headless sim report shows every level 1–60 winnable with the weapons unlocked by then.
8. **Release build v1** (Organizer): Windows export preset, icon, CHANGELOG v1, smoke test of the exported exe,
   GitHub release with the exe.

## Done (current snapshot only)
- (nothing yet in v0.2)

## For the user
- **Play the gold level (item 2).** Double-click `Uncertainty Cut.lnk` in the project folder. Tell the
  Organizer what feels wrong (speed, size, camera, sounds).
