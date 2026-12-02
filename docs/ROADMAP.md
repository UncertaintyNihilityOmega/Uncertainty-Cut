# ROADMAP — todo list and current state

Ticked = done in the current snapshot. When a snapshot closes, its list leaves this file (CHANGELOG.md keeps
the summary). Details of every item: docs/PLAN.md (Part 2). How the work runs: docs/ORGANIZER.md.

## Now
- Run 7 (2026-12-02) ended at the 5-hour usage gate (81% at 06:00; resets ~10:10). Built: docs rewrite, the
  playtest-list-3 bugs (A1-A7), Hints / Stats pages, Play LV / saved world / best records, Z colours, Mastery stars
  and event bars, difficulty rules (Difficulty in game/core/difficulty.gd: Islands per 100 levels, Open World per
  10 min, Elites), boss-every-10-levels weapon unlocks, additive buffs + miss chance + new buff keys, brightness/fog
  settings; weapons P16, P17, REVIEW P14-P17; worlds REVIEW P5-P9; enemies P9 (stilt). Cursor gallery:
  docs/cursor-designs.html (waiting for the user's pick).
- Possibly unfinished when the run stopped (check git status first): worlds P10 (Islands urban rework, worlds
  agent) and the Open World urban + building footings (game/world/world_gen.gd, landmarks.gd). Run
  `node engine/check.mjs --no-import` (the engine scripts were last changed after the last full check), then one
  `--import` run with the editor closed (new scripts: difficulty.gd, hints_menu.gd, stats_menu.gd).
- Next: weapons package(s) for the PLAN v0.6 C Mastery additions (+ the REVIEW P14-P17 open items: anchor/coconut/
  prism miss keys, area keys in ~11 units, Corona attribution) → weapons FIX P9-P13 → Volcano + Clockwork biomes
  (worlds packages) → ally engine (X boxes, allies kept between levels) → Rust Wrench rework, Paper Dragon →
  bigger islands + boss island → bosses (9 new) → achievements (infusion unlocks).

## For the user
- Pick cursor and tail designs: open docs/cursor-designs.html and say the numbers (e.g. "cursor 3, tail 7").
- Try kunai, chakram, magnet, spear; play many Islands levels in a row; Open World after Islands.
- Prism Rainbow Edge covers 5.2x the area instead of the table's "3x": say which you want.
- Never run the checker with --import while the Godot editor is open.

## v0.6 — Weapon skills + playtest list 3 (current)
- [x] 3-layer skills (Rhythm / Surge / Mastery) for 20 weapons (P6–P15), engine rules, Mastery saving.
- [x] Run 6 playtest fixes and crowd performance.
- [x] A1 Hollow Purple before 100 kills · [x] A2 remove accuracy · [x] A3 drones attack ·
      [x] A4 no hits from below · [x] A5 Prism lag · [ ] A6 Kunai Projectile Control · [x] A7 brightness/fog
- [x] B1 Hints page · [x] B2 Stats page · [x] B3 text cleanup, "Mixed" · [x] B4 Play LV XXX / LV N ·
      [x] B5 New / Saved World + save · [x] B6 best records · [ ] B7 Z boxes done, X (allies) with the ally engine ·
      [x] B8 Mastery stars + event bars (Hollow Purple bar) · [ ] B9 cursor + tail designs (shown; user picks)
- [x] Rules: buffs add on base, miss chance instead of damage taken, robots attack 2x faster, weapon unlock
      every 10 levels after the boss
- [x] weapons P16 echo, tide, gale · [x] P17 spore, bloom, rust
- [ ] weapons P18–P21: Mastery additions from list 3 (kunai … solar spear dash)
- [x] REVIEW P14–P17 · [ ] FIX P9–P13 · [ ] READER · [ ] REVIEW FINAL

## v0.7 — World, robots, bosses, difficulty
- [x] Buff plants, Cherry / Crimson / Urban, landmarks and structures, menu pictures, worlds P5 P7 P8.
- [x] worlds REVIEW P5–P9 (Crimson lava streaks, Foundry readability)
- [ ] Urban City rework · [ ] buildings on hills · [ ] Volcano biome · [ ] Clockwork biome
- [ ] Encounter pictures · [ ] Creative toggle for exclusive weapon stars
- [ ] Bigger islands (4–8, 12–15 m), boss island every level, fps ≥ 40
- [x] Difficulty scaling: Islands every 100 levels, Open World every 10 minutes, Elites, 10% buff plant
      (level 600+ boss every level and 1000+ all bosses: with the 10 bosses)
- [x] Stilt Picker 2 phases · [x] Elites · [ ] 9 new robots · [ ] 9 new bosses (10 in all)
- [ ] Achievements page; infusions unlock with achievements

## v0.8 — Exclusive weapons and allies
- [ ] Ally engine (follow, targets, teleport, kept between levels, X boxes)
- [ ] Rust Wrench rework (Hacked Bots) · [ ] Paper Dragon
- [ ] 9 exclusive weapons (7 + Lava Scythe + Clockwork Scythe) and their buildings

## v1 — Release
- [ ] Juice pass · [ ] balance pass (levels 1–60 winnable) · [ ] Windows export + smoke test · [ ] GitHub release

## After v1 (note)
- Crafting, breakable trees, wood and ores, placeable buildings saved in Open World files, new robots.

## Known problems
- Checker: NaN-axis / non-finite transform errors at shutdown on the lift encounter (after all tests pass);
  reported as "NOTE quit". Root cause unknown.
- Checker shutdown note "Invalid type in function 'chest'" from weapons checks/magnet_bola.gd:90 (freed robot).
- Bamboo darts at 12–15 m may land only one dart (only 6 m measured).
