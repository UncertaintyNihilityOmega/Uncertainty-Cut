# ROADMAP: build queue and current state

## Now
- Item 1 done (engine, gold units, UI, settings, SFX, checker, LEAD of all areas). Items 3–5 running:
  Writers start with weapons P1 and enemies P1; worlds P1 next. Specialist review after 4 packages/area.
- USER: please play the gold level (item 2) when you can; content keeps being added meanwhile.

## Rules
- After each step: run `node engine/check.mjs` (0 errors), commit only that step's files, update "Now".
- The queue holds unfinished items only. At the end of every session: finished items move to "Done", finished
  lines leave "Now", anything only the user can do goes under "For the user". Queue numbers never change.
- Agent limits (user decision): at most 2 Sonnet Writers + 1 Opus Specialist at a time, launched only by the
  Organizer from a live session. No scheduled sessions. Usage gate: see AGENT-RUN.md.
- A package is one unit of work, one review entry and one commit: `P<n> <area>: <units>`.

## Queue
2. **USER: play the gold level and approve the feel** (see For the user). Format freezes after this.
3. **Weapons** (`game/content/weapons`): LEAD done → P1–P8 (22 units: 17 throwables + 5 infusions, unlocks to
   level 48) → reviews after P4, P8 → READER → FIX → REVIEW FINAL. Done when: all 24 units pass the checker.
4. **Enemies** (`game/content/enemies`): LEAD done → P1–P8 (11 robots + 4 bosses at levels 10/20/30/40) →
   reviews → READER → FIX → REVIEW FINAL. Done when: all 16 units pass and every boss is beatable.
5. **Worlds** (`game/content/worlds`): LEAD done → P1–P8 (6 biomes + 9 encounters: rush, greenhouse, scrap
   tower, barrels, boss arena, lift, ambush, turret nest, long shot) → reviews → READER → FIX → REVIEW FINAL.
6. **Juice pass** (Organizer): hit-stop, camera shake tuning, kill-cam on last robot, combo counter, per-biome
   music variation. Done when: shown to the user on one level and approved.
7. **Balance + progression pass** (Specialist): difficulty curve, unlock pacing, stars, seed currency use.
   Done when: the headless sim report shows every level 1–60 winnable with the weapons unlocked by then.
8. **Release build** (Organizer): Windows export preset, icon, CHANGELOG 1.0, smoke test of the exported exe.

## Done
- 1 Engine core + gold units: Godot project, autoloads, throwing, slow-mo toggle, robots with scrap deaths, seeded level generator, HUD, menus, satchel inventory, settings page, 54 generated sounds, headless checker, screenshot tour, area kits; gold kunai/solar/scout/verdant/wave; LEAD (plans, briefs, 24 package files) for weapons, enemies, worlds (2026-11-28).

## For the user
- **Play the gold level (item 2).** Open `game/project.godot` in Godot 4.6.1 (Desktop/Godot), press F5. Try:
  throw with left mouse, hold for rapid throws, 1/2/3 or wheel to switch, Q or the top-right switch for
  slow-mo, Esc for pause and settings. Tell the Organizer what feels wrong (speed, size, camera, sounds).
