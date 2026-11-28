# ROADMAP: build queue and current state

## Now
- Item 1 (engine core + gold units) in progress: Organizer is building the Godot core in `game/`.
- Next: item 2 (user plays the gold level), then items 3–5 (content areas) by agents in packages.

## Rules
- After each step: run `node engine/check.mjs` (0 errors), commit only that step's files, update "Now".
- The queue holds unfinished items only. At the end of every session: finished items move to "Done", finished
  lines leave "Now", anything only the user can do goes under "For the user". Queue numbers never change.
- Agent limits (user decision): at most 2 Sonnet Writers + 1 Opus Specialist at a time, launched only by the
  Organizer from a live session. No scheduled sessions. Usage gate: see AGENT-RUN.md.
- A package is one unit of work, one review entry and one commit: `P<n> <area>: <units>`.

## Queue
1. **Engine core + gold units** (Organizer, `game/core`, `game/player`, `game/levels`, `game/ui`, `engine/`):
   project, autoloads (Settings, Save, Audio, TimeCtl, Registry, Game), mouse-aim throwing, slow-mo toggle,
   robot base with shatter-into-scrap deaths, seeded level generator with stations, HUD, main menu, pause,
   inventory with unlocks and 3-slot loadout, settings page, generated SFX + music, headless checker, area kits.
   Gold units: weapon `kunai`, element `solar`, enemy `scout`, biome `verdant`, encounter `wave`.
   Done when: `node engine/check.mjs` passes and a level can be played start → complete → next level.
2. **USER: play the gold level and approve the feel** (see For the user). Format freezes after this.
3. **Weapons** (`game/content/weapons`): LEAD (plan, brief, packages) → W packages → reviews → playtest → FIX →
   REVIEW FINAL → assembly. ~18 throwables and 5 elements, unlock curve over levels 1–60.
4. **Enemies** (`game/content/enemies`): LEAD → E packages → reviews → playtest → FIX → REVIEW FINAL. ~12 robot
   types plus 4 bosses (bosses every 10th level).
5. **Worlds** (`game/content/worlds`): LEAD → B packages → reviews → playtest → FIX → REVIEW FINAL. 6 solarpunk
   biomes and ~8 encounter types (enemy rush, greenhouse glass, scrap towers, moving platforms, boss arena…).
6. **Juice pass** (Organizer): hit-stop, camera shake tuning, kill-cam on last robot, combo counter, per-biome
   music variation. Done when: shown to the user on one level and approved.
7. **Balance + progression pass** (Specialist): difficulty curve, unlock pacing, stars, seed currency use.
   Done when: the headless sim report shows every level 1–60 winnable with the weapons unlocked by then.
8. **Release build** (Organizer): Windows export preset, icon, CHANGELOG 1.0, smoke test of the exported exe.

## Done
- (none yet)

## For the user
- **Play the gold level (item 2).** Open `game/project.godot` in Godot 4.6.1 (Desktop/Godot), press F5. Try:
  throw with left mouse, hold for rapid throws, 1/2/3 or wheel to switch, Q or the top-right switch for
  slow-mo, Esc for pause and settings. Tell the Organizer what feels wrong (speed, size, camera, sounds).
