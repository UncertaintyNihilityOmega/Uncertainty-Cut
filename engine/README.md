# engine/ — tools around the Godot project

| File | What it does |
|---|---|
| `check.mjs` | Runs `game/tools/check.tscn` headless (`--fixed-fps 60`, dummy audio). Fails on FAIL lines and on Godot `ERROR:` / `SCRIPT ERROR:` lines. Log: `.run/last-check-<area|all>.log`. |
| `shot.mjs` | Real-window screenshot tour (`game/tools/shot.tscn`) into `shots/`. |
| `sfx.mjs` | Synthesizes every sound and music loop (seeded, deterministic) into `game/sfx/`. |
| `sync.mjs` | Writes each area's CLAUDE.md (from `templates/area-CLAUDE.md`) and kit copy. Areas = folders in `game/content/`. |
| `status.mjs` | One status line per area. |
| `kit/kit.mjs` | Area kit source: status / claim / release / check / done. |
| `config.json` | Godot paths. |

## What the checker tests (game/tools/check.gd)
- Registry: every unit loads, extends a known base class, unique id; gold units exist; named sounds exist.
- Weapon: stats in range, mesh size 0.15–2.2 m, 12 throws at a Scout do damage, auto-player clears
  level 3 with only this weapon in 60 s. Infusion: kunai + it clears level 3.
- Enemy: ≥ 3 parts, a weak spot (note), sane height, approaches the player, auto-player clears a level
  of them in 90 s, leaves scrap.
- Biome: levels at min, min+7, 31 build; node count (note > 3500, fail > 6000); no solid scenery
  hides a robot from its perch; floor under every robot and perch.
- Encounter: auto-player clears a level made of it in 120 s.
- Whole game: levels 1–60 build with robots; unlock levels spread (note when > 2 per level);
  smoke-play levels 1, 6, 12.
- Per unit: `content/<area>/checks/<id>.gd` (`func run(c) -> Array` of errors).

## Measured (2026-11-28, gold only)
- Full check 7–10 s. Level build 12 ms (2 stations) to 52 ms (4 stations); nodes 661 → 2834.
- Auto-player clears level 1 in ~5 s game time, level 12 in ~11 s (god mode, perfect aim).
