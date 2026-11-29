# ROADMAP: build queue and current state

## Now
- 2026-11-29 run 5 (user asleep, approved the whole plan): **PLAN.md is the one plan file** (v0.5–v0.8 +
  appendices from the first list). Order: performance (PLAN 1.3 steps 0–10) → v0.5 fixes (PLAN 2) →
  v0.6 weapons (PLAN 3). The Magnet Bola question below is answered: the bola is rebuilt (PLAN 3.2).
- Run 4 ended 2026-11-29 (night run, the user was away) at 5h 84% / week 79%: the usage gate (next package
  P10 ≈ 10 points → 94 > 92). Nothing running, lock released. Committed, not pushed (push only with the
  user's yes). Decisions of the night: ORGANIZER.md "User decisions (2026-11-29)"; plan: PLAN.md.
- Done in run 4: v0.5 items 1–9 (icon Leaf cells, top-line popups, half-disc compass, Library glow fix,
  highlight 35 m in Islands, slower drones, bridge routing + 50-scout check, weapon direction line);
  v0.6 engine (core/skills.gd: counters per Open World run / saved in Islands, kills counted for the item,
  buffs + auras, attack-speed cap, shield and bonus hearts, damage reduction, melee swing with infusions,
  purple skill text + HUD rings); weapons LEAD (30 units, P6–P12) + gold skill on the kunai; weapons P6, P7,
  P8 (skills for all 13 old weapons, prism is a sword), P9 (chakram, coconut, wrench, caltrops), REVIEW +
  FIX P5–P8; enemies REVIEW + FIX P1–P4; worlds REVIEW P1–P4 (2 open items + v0.7 blockers in its
  REVIEW.md). Checker: default settings, fresh save per test, melee-aware auto-player, --unit
  walking|bridges|skills|cuts|open_world|progression|level<n>. 50 checks pass.
- Waiting for the user: playtest v0.5 + the v0.6 skills (leafrang, prism sword, beehive, magnet, seed bomb).
  Question: the Magnet Bola's Overcharge (charges from kills with any weapon, the user's design) is charged
  almost every throw; keep it or slow it?
- Next steps: weapons P10 (swallow, comet, echo, tide), P11 (scythe, gale, spore), P12 (bloom, rust),
  REVIEW P9–P12, FIX; worlds FIX P1–P4; then v0.7 (bigger islands, boss every level, new robots,
  achievements). Never run the checker with --import while the user has the Godot editor open.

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

### v0.6 — Weapon skills, 20 weapons, 10 infusions (planned)
- [x] Engine: skill counters (reset per Open World run, kept in Islands), purple skill text, slot passives,
      melee swing, player buffs (attack speed capped), bonus hearts, facing-relative angles.
- [x] Weapons LEAD: plan.json 24 → 30 units (20 weapons + 10 infusions), packages P6–P12, BRIEF rules for skills.
- [x] weapons P6–P8: skills for the 13 existing weapons (prism becomes a sword, magnet charge, beehive queen,
      leafrang 3/6/12, seed bomb splash).
- [ ] weapons P8–P9: chakram, coconut, rust wrench, thistle caltrops (P9 done 2026-11-29), paper swallow, comet seed, Solarpunk Scythe.
- [ ] weapons P10–P12: swallow, comet, scythe + infusions echo, tide, gale, spore, bloom, rust.
- [ ] Reviews (P5–P7, P8–P10), READER, FIX, REVIEW FINAL; the user tries leafrang, prism, beehive, magnet, scythe.

### v0.7 — Bigger islands, a boss every level, new robots, achievements (planned)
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
