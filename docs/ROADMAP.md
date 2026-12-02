# ROADMAP — todo list and current state

Ticked = done in the current snapshot. When a snapshot closes, its list leaves this file (CHANGELOG.md keeps
the summary). Details of every item: docs/PLAN.md (Part 2). How the work runs: docs/ORGANIZER.md.

## Now
- Run 8 (2026-12-02, from 13:15) in progress. Done: --import check 72/72; engine hooks for the Mastery additions
  (WeaponDef.on_attack, PlayerBody.dash(dir, dist, speed), projectile_damage key, weapon_size scales thrown items);
  weapons packages P18-P22 written; weapons P18, P19 and enemies P5 done; worlds REVIEW P10 + LEAD (P11 volcano,
  P12 clockwork). Engine: ally engine (Robot.ally / foe / strike / ally_think, Level.add_ally / make_ally /
  ally buffs, Islands carry, X boxes; test "allies"), Projectile Control for every weapon (test "homing"),
  BiomeDef islands flag + Open World hook defaults, checker keeps stdout/stderr in order (see Known problems).
  Running: weapons WRITE P20, worlds WRITE P11. If the run was cut off: run `node engine/status.mjs` and
  `git status`; keep finished agent work that passes its area check, release claims.
- Not yet seen in a window: the Open World urban rework (`node engine/perf.mjs --only open_rd5 --label
  urban_rework`, budget >= 50 fps Medium), the cursor themes (ask the user), allies in play (needs P22).
- Next: weapons P21 → REVIEW P18-P21 (Opus) → P22 (wrench Hacked Bots, Paper Dragon) → weapons FIX P9-P13 →
  Open World hook wiring + lava + Amber Glowcap (worlds REQUESTS, engine) → worlds P12 → enemies P6-P8 (+ the
  target_feet / strike request) → bigger islands + boss island → bosses (9 new) → achievements.

## For the user
- Try kunai, chakram, magnet, spear; play many Islands levels in a row; Open World after Islands.
- Prism Rainbow Edge covers 5.2x the area instead of the table's "3x": say which you want.
- Never run the checker with --import while the Godot editor is open.

## v0.6 — Weapon skills + playtest list 3 (current)
- [x] 3-layer skills (Rhythm / Surge / Mastery) for 20 weapons (P6–P15), engine rules, Mastery saving.
- [x] Run 6 playtest fixes and crowd performance.
- [x] A1 Hollow Purple before 100 kills · [x] A2 remove accuracy · [x] A3 drones attack ·
      [x] A4 no hits from below · [x] A5 Prism lag · [ ] A6 Kunai Projectile Control · [x] A7 brightness/fog
- [x] B1 Hints page · [x] B2 Stats page · [x] B3 text cleanup, "Mixed" · [x] B4 Play LV XXX / LV N ·
      [x] B5 New / Saved World + save · [x] B6 best records · [x] B7 Z and X boxes ·
      [x] B8 Mastery stars + event bars (Hollow Purple bar) · [x] B9 cursor themes (6 pairs, random each start, Settings > Video > Cursor)
- [x] Rules: buffs add on base, miss chance instead of damage taken, robots attack 2x faster, weapon unlock
      every 10 levels after the boss
- [x] weapons P16 echo, tide, gale · [x] P17 spore, bloom, rust
- [ ] weapons P18–P21: Mastery additions from list 3 (kunai … solar spear dash)
- [x] REVIEW P14–P17 · [ ] FIX P9–P13 · [ ] READER · [ ] REVIEW FINAL

## v0.7 — World, robots, bosses, difficulty
- [x] Buff plants, Cherry / Crimson / Urban, landmarks and structures, menu pictures, worlds P5 P7 P8.
- [x] worlds REVIEW P5–P9 (Crimson lava streaks, Foundry readability)
- [x] Urban City rework (Islands + Open World) · [x] buildings on hills · [ ] Volcano biome · [ ] Clockwork biome
- [ ] Encounter pictures · [ ] Creative toggle for exclusive weapon stars
- [ ] Bigger islands (4–8, 12–15 m), boss island every level, fps ≥ 40
- [x] Difficulty scaling: Islands every 100 levels, Open World every 10 minutes, Elites, 10% buff plant
      (level 600+ boss every level and 1000+ all bosses: with the 10 bosses)
- [x] Stilt Picker 2 phases · [x] Elites · [ ] 9 new robots · [ ] 9 new bosses (10 in all)
- [ ] Achievements page; infusions unlock with achievements

## v0.8 — Exclusive weapons and allies
- [x] Ally engine (follow, targets, teleport, kept between levels, X boxes, ally buffs; run 8)
- [ ] Rust Wrench rework (Hacked Bots) · [ ] Paper Dragon (weapons P22)
- [ ] 9 exclusive weapons (7 + Lava Scythe + Clockwork Scythe) and their buildings

## v1 — Release
- [ ] Juice pass · [ ] balance pass (levels 1–60 winnable) · [ ] Windows export + smoke test · [ ] GitHub release

## After v1 (note)
- Crafting, breakable trees, wood and ores, placeable buildings saved in Open World files, new robots.

## Known problems
- Checker (run 8): these were never shutdown errors; stderr was glued after stdout. With the output in order they
  happen DURING tests: "axis must be normalized" + "!v.is_finite()" (~2800 lines each, sunstar / leafrang weapon
  tests and rush / sniper / scrap_tower encounters, intermittent, no script backtrace = engine-side, e.g. a body or
  rigid body with a NaN transform) and one "Lambda capture at index 0 was freed" after the skills test. Scrap
  spawns now guard NaN; the rest is still open. engine/check.mjs reports them as "NOTE known" (KNOWN regex).
- Bamboo darts at 12–15 m may land only one dart (only 6 m measured).
