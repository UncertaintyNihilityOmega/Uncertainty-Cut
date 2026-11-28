# ROADMAP: build queue and current state

## Now
- Run 1 ended 2026-11-28 at 5h 76% / week 54% (5-hour window resets 13:40 UTC). Nothing is running; no lock.
- Written + committed: weapons P1–P4 (reviewed), enemies P1–P3, worlds P1–P2. 32 units pass the full check.
- Next steps, in order:
  1. Organizer: answer game/content/weapons/REQUESTS.md — fix the gravity step in game/player/thrower.gd
     throw_toward (`v.y += 0.5 * w.gravity * (t + Engine.time_scale / Engine.physics_ticks_per_second)`),
     then remove the on_throw lift from weapons/units/seedbomb.gd (and beehive if present) and update the
     lobbed-items rule in weapons/BRIEF.md; full check. Optional: a "poison" status in game/core/robot.gd.
  2. Sonnet FIX weapons P1–P4: the open "- [ ]" items in weapons/REVIEW.md (leafrang curve, beehive early
     burst, thornspear boss pin, bamboo darts range/check, sunstar description). One FIX agent for all four
     packages (prompt: "FIX P1-P4", run done "FIX Pn" per package).
  3. Writers: enemies P4 (boss_harvester), worlds P3 (barrels, boss, lift), weapons P5.
  4. Opus REVIEW enemies P1–P4 and worlds P1–P4 when each has 4 written packages. worlds/REVIEW.md already
     holds Organizer notes (canopy fog too thick, scrap_tower 4 s idle, rush budget padding).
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
