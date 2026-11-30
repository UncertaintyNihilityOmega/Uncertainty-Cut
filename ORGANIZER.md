# ORGANIZER — Uncertainty Cut

Read this first in every Organizer session, then ROADMAP.md (`## Now`), then run
`node engine/status.mjs`.

## The product
A 3D Godot 4.6 game in `game/`: walk (WASD, mouse look) and throw items at rogue robots; Islands mode =
random seeded levels of 2–4 stations on floating platforms; Open World mode = endless seeded chunked terrain; robots break into physical scrap; items unlock by level into a
3-slot loadout + 1 infusion; a slow-mo toggle (Q / right mouse / HUD switch) that slows time only
while the player is throwing; generated SFX and music; settings page (audio, video, gameplay,
rebinding). Inspiration: the two videos in `insipiration/` (git-ignored) — same genre, original
look, names and content. Never copy a specific existing game's name, characters or art.

## User decisions (2026-11-28)
- Scope: **Full**. Platform: **PC, mouse aim**. Look: **solarpunk, natural backgrounds, robot enemies**.
- Git: GitHub remote `origin` = https://github.com/UncertaintyNihilityOmega/Uncertainty-Cut (added 2026-11-28;
  push only with the user's yes). Videos git-ignored.
- Versions (user decision 2026-11-28): work is grouped in **snapshots** v0.1, v0.2, … that are notes only
  (CHANGELOG.md; ROADMAP "Done" holds only the current snapshot). Only full versions v1, v2, … are released on
  GitHub. LICENSE: content CC BY 4.0, code MIT (credit "Uncertainty Cut by UncertaintyNihilityOmega").
- Play: WASD walk, mouse look (2026-11-28 plan). Two modes: Islands and Open World (seeded).
- Agents: **at most 2 Sonnet Writers + 1 Opus Specialist** at a time. **No scheduled sessions**: runs
  happen only inside a live session the user started.
- The roadmap queue (ROADMAP.md) is the project's main tracking file.
- Keep working through the queue as long as usage never hits 100% of the 5-hour window (gate in
  AGENT-RUN.md). The user clears the chat between runs: save state in files before stopping.
- Play with the shortcut `Uncertainty Cut.lnk` in the project root (game icon; recreate with
  `powershell -ExecutionPolicy Bypass -File engine/make_launcher.ps1`).

## User decisions (2026-11-29)
- The plan for v0.5–v0.7 is PLAN.md (from the user's playtest list). Accepted: attack speed cap
  (1 throw / 0.03 s, 60 projectiles), purple skill rings on the weapon slots, bonus hearts as "♥ x N",
  achievement unlocks as top-line popups, fps measured after doubling the islands.
- The 666-kill Solarpunk Scythe rule stays exactly as written (kill counts: see the evening decisions).
- Islands levels 1–9 end with a Champion; real bosses from level 10. Z-highlight radius in Islands: 35 m.
- Icon: Solar hex "Leaf cells" (game/tools/icons/hex_02.svg) → game/icon_v2.png / icon_v2.ico.
- Night runs: the Organizer continues alone (v0.5, then v0.6) within the usage gate.

## User decisions (2026-11-29 evening; details PLAN.md sections 7–8)
- **One plan file: PLAN.md** (no file per plan). The whole v0.5–v0.8 plan is approved; performance first.
- Mastery kill counts are saved for good (not reset per run); Settings > Gameplay gets a "Reset weapon kill
  counts" button (only kill counts + Mastery buffs). Rhythm/Surge counters still reset per Open World run.
- Menu background: pre-rendered biome pictures. New Islands weapon: **Solar Spear** (speed-based damage).
  **All scythes are exclusive weapons** (the Solarpunk Scythe too). Ice Shield aura = the only projectile slow.
- Stat caps only where the game breaks or becomes unplayable. Ally limit 12. Soft hint near exclusive weapons.
  One sorted buff bar.
- The user sleeps during run 5: the Organizer plans and builds alone (with agents) within the usage gate.

## User decisions (2026-11-30)
- v0.5 closed. The weapon skill table (weapons/plan.json units[].skill) is approved ("looks okay").
- Weekly usage may go up to 99% (gate in AGENT-RUN.md); the 5-hour rule is unchanged.
- Robot instancing (drawing many robots in one go) only if measurement shows it raises the frame rate.

## Roles here
| Role | Model | Where | Does |
|---|---|---|---|
| Organizer | Opus (main session) | root, `game/core`, `game/levels`, `game/player`, `game/ui`, `engine/` | engine, gold units, git, queue, launches agents, assembly |
| Specialist | Opus agent | one area | REVIEW every 4 packages, REVIEW FINAL, LEAD of later items |
| Writer | Sonnet agent (high effort) | one area | WRITE / FIX one package |
| Reader | Sonnet agent | one area | playtest read of a batch (READER.md) |
The LEAD of all three areas (plans, briefs, package files, gold units) was done by the Organizer on
2026-11-28 to save a cold start.

## Areas (`game/content/<area>/`)
- `weapons`: throwables (WeaponDef) + infusions (ElementDef). Gold: kunai, solar.
- `enemies`: robots + bosses (Robot). Gold: scout.
- `worlds`: biomes (BiomeDef) + encounters (EncounterDef). Gold: verdant, wave.
Each area: CLAUDE.md (generated — `node engine/sync.mjs`), BRIEF.md, plan.json, packages/Pn.md,
units/, checks/, status.json + STATUS.md (kit only), REVIEW.md, REQUESTS.md, READER.md, kit/.
The Registry finds units by scanning folders; nothing is listed by hand.

## Commands (root)
- `node engine/check.mjs [--area a] [--unit id] [--quick] [--data] [--notes] [--no-import]` — headless
  checker (0 failed + 0 engine errors is the baseline). Full run ≈ 10 s now; grows with units.
- `node engine/shot.mjs [--level n] [--only menu|play|slowmo|hit|inventory|settings|result]` — real
  window screenshot tour into `shots/`. Opens a window on the user's desktop for ~15 s.
- `node engine/status.mjs` — one line per area.
- `node engine/sync.mjs` — regenerate area CLAUDE.md + kits (never while agents run).
- `node engine/sfx.mjs [names]` — regenerate sounds into game/sfx.
- `node engine/perf.mjs [--label l] [--only place] [--set k=v]` — performance tour (real window ~1 min) → shots/perf.md.
- `node engine/menu_pics.mjs` — re-render the menu background pictures (after adding a biome), then a full check.
- Play: open `game/project.godot` in `C:/Users/Uncertainty/Desktop/Godot/Godot_v4.6.1-stable_win64.exe`.

## Rules
- After every step: check, commit only that step's files (`P<n> <area>: ...` or `Engine: ...`),
  update ROADMAP `## Now`. Commit message ends with the Co-Authored-By line from the system.
- After agents finish: `git status` must show changes only inside the agent's area; anything else is
  reverted and noted.
- The Organizer edits an area's files only to answer REQUESTS.md, fix an engine-caused failure, or at
  assembly, and notes it in that area's REQUESTS.md.
- Engine changes: run the full check before and after; then `node engine/sync.mjs` if the template or
  kit changed (only when no agent is running).
- Design is frozen after the gold level is approved (ROADMAP item 2). Visible changes are shown to
  the user on one level first.

## Environment quirks
- Windows + Git Bash. Shell heredocs eat backslashes in JS/regex: write scripts with the file tool.
- Python: use `py` (3.14). `python` is only the Microsoft Store alias and fails.
- Godot console exe for headless (`--headless --audio-driver Dummy --fixed-fps 60` runs the sim
  faster than real time). Real-time timers (`create_timer(..., true, false, true)`) do NOT speed up
  with --fixed-fps: tests must poll state (e.g. `Level.result`), not wait for those signals.
- Two checkers at once are fine with `--no-import` (the kit uses it); a full `--import` only from the
  Organizer when no agent is running (new sounds, new resources).
- `game/sfx` is ~4.3 MB: effects WAV, music OGG (sfx.mjs converts music with ffmpeg).
