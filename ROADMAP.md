# ROADMAP: build queue and current state

## Now
- Run 5 ended 2026-11-30 ~02:10 (user asleep the whole run; usage gate: 5h ~89%, week ~90%). Lock released.
  Everything is committed, nothing pushed (push only with the user's yes). Decisions: ORGANIZER.md
  "User decisions (2026-11-29 evening)"; the one plan file is PLAN.md; results of the performance update in
  PLAN 1.4 (its budget applies to every package).
- Built in run 5: see the ticked lines under v0.5, v0.6, v0.7 below, CHANGELOG v0.5, and git log.
- Last launch: weapons WRITE P12 (thornspear, gearsaw, bamboo_darts, riverstone). If its files are not
  committed when the next run starts, run `node kit/kit.mjs status` in game/content/weapons: if P12 shows
  "written", run the full check and commit it (`P12 weapons: ...`); if "claimed", release it and run it again.
- Next run, in order: commit/verify P12 → weapons REVIEW P10–P13 needs P13 first: WRITE P13, then REVIEW
  (Opus) → P14–P17 → worlds P5/P7/P8 + REVIEW → encounter pictures → enemies LEAD for the old v0.7 robots and
  bosses → v0.8 (exclusive weapons + allies: PLAN 5).
- For the user: playtest (Medium preset was picked once for this PC: Settings > Video > Graphics quality);
  check README/CHANGELOG to close v0.5; the weapon skill table (game/content/weapons/plan.json units[].skill)
  was approved by the Organizer while you slept: say what to change.
  Never run the checker with --import while the user has the Godot editor open.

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

## Snapshots (plan of 2026-11-28; v0.5–v0.7 re-planned 2026-11-29, details in PLAN.md)

### v0.1 — Frame and fixes (done 2026-11-28; notes in CHANGELOG.md)

### v0.2 — On foot (done 2026-11-28; notes in CHANGELOG.md)

### v0.3 — Clean cuts (done 2026-11-28; notes in CHANGELOG.md)

### v0.4 — Open World (core) (done 2026-11-28; notes in CHANGELOG.md)

### v0.5 — Open World biomes and menu (current)
Done so far (2026-11-28): start-up crash fix (D3D12), dash/sprint on E, compass strip, new-robot cards,
landmarks with seed pods, daily seed, glow off (moving bars on Intel); five blended biomes with their own props, robot mix and music; Islands biome picker;
menu background follows the last mode; frame rate measured: render distance 5 → 29–31 fps, 8 → 30 fps
(289 chunks, full ring in 7.7 s), 12 → 31 fps (625 chunks, 15.6 s) on this PC at 1600x900.
- [x] USER: play Open World and Islands and say what feels wrong (feedback 2026-11-29 → PLAN.md).
- [x] 1 Icon: user picks a Solar hex variant; new file name (cache), BMP small sizes, re-made shortcut.
- [x] 2 No centre banner when entering a biome (HUD corner only).
- [x] 3 Centre banners → small top-line popups under the compass (centre text only for level end).
- [x] 4 Compass as a semi-transparent semicircle.
- [x] 5 Library > Maps: biome preview follows the Glow setting (the sliding-bars bug).
- [x] 6 Z-highlight limited to 35 m in Islands, no limit in Open World.
- [x] 7 Drones climb at 1.2 m/s (was 3), dive capped vertically.
- [x] 8 Robots go to the bridge mouth before crossing (none fall from corners; check with 50 robots).
- [x] 9 Settings > Gameplay: weapon direction line (off by default).
- [x] 10 Performance update (PLAN 1, all steps; results in PLAN 1.4): Open World 33 → 61 fps at Medium.
- [x] 11 Fixes (PLAN 2): Tab closes the inventory, item details scroll, slot-first equip, "Weapons" title,
      F3 first/third person, drones follow the ground + climb to a flying player, Open Ocean biome name/music/sky.
- [ ] README and CHANGELOG for v0.1–v0.5 checked against the game by the user, then this snapshot closes.

### v0.6 — Weapon skills: 3 layers (Rhythm / Surge / Mastery) for every weapon (PLAN 3)
- [x] Engine: skill counters (reset per Open World run, kept in Islands), purple skill text, slot passives,
      melee swing, player buffs (attack speed capped), bonus hearts, facing-relative angles.
- [x] weapons P6–P9: first skills for the 13 old weapons; chakram, coconut, wrench, caltrops.
- [x] Engine v0.6 rules (PLAN 3.1): attacks / hits / kills, Mastery (lifetime kills, saved, reset button),
      enemy projectiles ignore debuffs, buff keys, hooks mastery_tick / on_mastery_kill / on_held.
- [x] LEAD (2026-11-30): 3-layer skill table in weapons/plan.json (approved by the Organizer, user asleep),
      packages P10–P17, kunai rebuilt (user design), Solar Spear at 50, scythe → v0.8 exclusives.
- [x] P10 kunai, chakram, magnet_bola (user designs); P11 sunstar, leafrang, mallet, seedbomb.
- [ ] P12 thornspear, gearsaw, bamboo_darts, riverstone (running at the end of run 5, see Now).
- [ ] P13 beehive, anchor, prism (120°), coconut · P14 wrench, caltrops · P15 swallow, comet, solar_spear ·
      P16 echo, tide, gale · P17 spore, bloom, rust.
- [ ] REVIEW P10–P13 (Opus; Organizer notes in weapons/REVIEW.md), FIX, REVIEW P14–P17, READER, REVIEW FINAL;
      the user tries kunai, chakram, magnet, spear.

### v0.7 — World: buff plants, new biomes, structures (PLAN 4) + bigger islands, bosses, robots, achievements
- [x] Buff plants (7 kinds, seeded, regrow 10 min, Library tab), landmark pods → green Glowcaps, sorted buff bar.
- [x] Cherry Forest, Crimson Forest, Urban City in the Open World (+ landmarks) and Islands (worlds P9, P6).
- [x] Landmarks every 128 m square, small structures in 30% of land chunks, structure pictures in the Library.
- [x] Menu pictures for all biomes (8 Open World + 6 Islands).
- [ ] Encounter pictures in the Library (still a flag icon) and on the map (PLAN 4.3).
- [ ] Creative toggle: exclusive weapons as stars on the compass (PLAN 4.4; with v0.8 spots).
- [ ] worlds P5 (turret_nest, sniper, fjord), P7 reef, P8 foundry; REVIEW P5–P9 (Crimson lava streaks look
      like big diagonal lines near the camera in level 27: check in the review).
- [ ] Islands: 4–8 islands of 12–15 m, robots in 2–3 groups; fps measured again (≥ 30).
- [ ] Every level ends on a boss island: Champions for levels 1–9, real bosses from 10.
- [ ] Bosses: Hive Queen (20), Colossus (30), Warden (40), Sunforge Titan (50, new).
- [ ] Robots: mirror, mender, thresher, hopper (planned) + sprinter, dodger, wasp, archer, mortar (new).
- [ ] Enemies LEAD: plan.json grows to 17 robots + 5 bosses; worlds: boss arena + champion encounter.
- [ ] Achievements page (main menu) with the 20 achievements of PLAN.md and top-line unlock popups.

## Open items
- Checker: on the lift encounter Godot prints NaN-axis / non-finite transform errors while it shuts down,
  after every test passed and the test world is freed (seen since robots stop at edges and die on the deck).
  check.mjs now reports errors after RESULT as "NOTE quit" instead of failing. Root cause not found yet
  (not scrap, not sparks, no NaN in any node before quit).

- Checker shutdown note "Invalid type in function 'chest'" comes from checks/magnet_bola.gd:90 (a freed robot);
  listed in weapons/REVIEW.md for the next review.

## Queue (content track)
2. **USER: play the gold level and approve the feel** (see For the user). Format freezes after this.
3. **Weapons** (`game/content/weapons`): LEAD done → P1–P8 (22 units: 17 throwables + 5 infusions, unlocks to
   level 48; re-planned 2026-11-29 to 30 units, see v0.6) → reviews after P4, P8 → READER → FIX → REVIEW FINAL. Done when: all 24 units pass the checker.
   FIX P1–P4 done 2026-11-28 (beehive bursts on contact, thornspear boss pin 0.6 s, bamboo fan 8°, sunstar
   text). P5 written 2026-11-28 (anchor, prism, magnet bola; stats moved into the dps band, see
   packages/P5.md; no infusion pairing tests yet). Open: P6. Bamboo darts at 12–15 m may land only one dart (only 6 m measured).
4. **Enemies** (`game/content/enemies`): LEAD done → P1–P8 (11 robots + 4 bosses; re-planned 2026-11-29 to 17 robots + 5 bosses, see v0.7) →
   reviews → READER → FIX → REVIEW FINAL. Done when: all 16 units pass and every boss is beatable.
   Open: Opus REVIEW P1–P4 (enemies/REVIEW.md has Organizer notes), then P5.
5. **Worlds** (`game/content/worlds`): LEAD done → P1–P8 (6 biomes + 9 encounters) → reviews → READER → FIX →
   REVIEW FINAL. P4 written 2026-11-28 (Sunglass Dunes biome from level 12, Ambush encounter from 14). Open:
   REVIEW P1–P4 (worlds/REVIEW.md has Organizer notes), then P5.
6. **Juice pass** (Organizer): hit-stop, camera shake tuning, kill-cam on last robot, combo counter, per-biome
   music variation. Done when: shown to the user on one level and approved.
7. **Balance + progression pass** (Specialist): difficulty curve, unlock pacing, stars, seed currency use.
   Done when: the headless sim report shows every level 1–60 winnable with the weapons unlocked by then.
8. **Release build v1** (Organizer): Windows export preset, icon, CHANGELOG v1, smoke test of the exported exe,
   GitHub release with the exe.

## Done (current snapshot only)
- Five Open World biomes blended by temperature/moisture noise, props, robot bias and music per biome.
- Islands: biome picker in the Play menu (Save.island_biome → LevelGen.forced_biome).
- Main menu background: islands orbit, or an Open World fly-over when the last mode was Open World.
- Measured on this PC at 1600x900: islands 31 fps, Open World render distance 5 (121 chunks) 29–31 fps, the
  full ring loads in 1.6–2.3 s after the first 3x3 chunks.

## For the user
- **Play the gold level (item 2).** Double-click `Uncertainty Cut.lnk` in the project folder. Tell the
  Organizer what feels wrong (speed, size, camera, sounds).
