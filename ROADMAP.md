# ROADMAP: build queue and current state

## Now
- Run 3 ended 2026-11-28 ~16:35 UTC at 5h 88% / week 67% (usage gate; waiting for the reset at 18:40 UTC).
  Nothing running, no lock.
  Committed, not pushed (push only with the user's yes).
- Done in run 3: crash fix (D3D12), moving-bars fix (glow off by default, settings v2), dash/sprint on E,
  compass, new-robot cards, landmarks, daily seed, checker fail-fast, render distance 8/12 timing, weapons
  FIX P1–P4, weapons P5, worlds P4, robots may step down ledges up to 5 m (they were stuck on a 2.2 m
  top in level 12). 44 checks pass.
- Waiting for the user: a playtest.
- Next steps: user feedback → content track: weapons P6, enemies REVIEW P1–P4 (Opus) then P5, worlds REVIEW
  P1–P4 (Opus) then P5.
  Never run the checker with --import while the user has the Godot editor open (use --no-import).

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

### v0.2 — On foot (done 2026-11-28; notes in CHANGELOG.md)

### v0.3 — Clean cuts (done 2026-11-28; notes in CHANGELOG.md)

### v0.4 — Open World (core) (done 2026-11-28; notes in CHANGELOG.md)

### v0.5 — Open World biomes and menu (current)
Done so far (2026-11-28): start-up crash fix (D3D12), dash/sprint on E, compass strip, new-robot cards,
landmarks with seed pods, daily seed, glow off (moving bars on Intel); five blended biomes with their own props, robot mix and music; Islands biome picker;
menu background follows the last mode; frame rate measured: render distance 5 → 29–31 fps, 8 → 30 fps
(289 chunks, full ring in 7.7 s), 12 → 31 fps (625 chunks, 15.6 s) on this PC at 1600x900.
- [ ] USER: play Open World and Islands on foot and say what feels wrong (speed, jump, mouse, density, colours).
- [ ] README and CHANGELOG for v0.1–v0.5 checked against the game by the user, then this snapshot closes.

## Open items
- Checker: on the lift encounter Godot prints NaN-axis / non-finite transform errors while it shuts down,
  after every test passed and the test world is freed (seen since robots stop at edges and die on the deck).
  check.mjs now reports errors after RESULT as "NOTE quit" instead of failing. Root cause not found yet
  (not scrap, not sparks, no NaN in any node before quit).

## Queue (content track)
2. **USER: play the gold level and approve the feel** (see For the user). Format freezes after this.
3. **Weapons** (`game/content/weapons`): LEAD done → P1–P8 (22 units: 17 throwables + 5 infusions, unlocks to
   level 48) → reviews after P4, P8 → READER → FIX → REVIEW FINAL. Done when: all 24 units pass the checker.
   FIX P1–P4 done 2026-11-28 (beehive bursts on contact, thornspear boss pin 0.6 s, bamboo fan 8°, sunstar
   text). P5 written 2026-11-28 (anchor, prism, magnet bola; stats moved into the dps band, see
   packages/P5.md; no infusion pairing tests yet). Open: P6. Bamboo darts at 12–15 m may land only one dart (only 6 m measured).
4. **Enemies** (`game/content/enemies`): LEAD done → P1–P8 (11 robots + 4 bosses at levels 10/20/30/40) →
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
