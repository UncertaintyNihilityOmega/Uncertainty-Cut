# ROADMAP — todo list and current state

Ticked = done in the current snapshot. When a snapshot closes, its list leaves this file (CHANGELOG.md keeps
the summary). Details of every item: docs/PLAN.md (Part 2). How the work runs: docs/ORGANIZER.md.

## Now
- Run 7 (2026-12-02): the user's playtest list 3 is in docs/PLAN.md (rules in Part 1, items in Part 2).
  Docs moved to docs/ and rewritten (one plan of rules, todo roadmap, summary changelog).

## For the user
- Pick cursor and tail designs (v0.6 B9) when they are shown.
- Try kunai, chakram, magnet, spear; play many Islands levels in a row; Open World after Islands.
- Prism Rainbow Edge covers 5.2x the area instead of the table's "3x": say which you want.
- Never run the checker with --import while the Godot editor is open.

## v0.6 — Weapon skills + playtest list 3 (current)
- [x] 3-layer skills (Rhythm / Surge / Mastery) for 20 weapons (P6–P15), engine rules, Mastery saving.
- [x] Run 6 playtest fixes and crowd performance.
- [ ] A1 Hollow Purple before 100 kills · [ ] A2 remove accuracy · [ ] A3 drones attack ·
      [ ] A4 no hits from below · [ ] A5 Prism lag · [ ] A6 Kunai Projectile Control · [ ] A7 brightness/fog
- [ ] B1 Hints page · [ ] B2 Stats page · [ ] B3 text cleanup, "Mixed" · [ ] B4 Play LV XXX / LV N ·
      [ ] B5 New / Saved World + save · [ ] B6 best records · [ ] B7 Z/X boxes · [ ] B8 Mastery stars + event bars ·
      [ ] B9 cursor + tail designs (user picks)
- [ ] Rules: buffs add on base, miss chance instead of damage taken, robots attack 2x faster, weapon unlock
      every 10 levels after the boss
- [ ] weapons P16 echo, tide, gale · [ ] P17 spore, bloom, rust
- [ ] weapons P18–P21: Mastery additions from list 3 (kunai … solar spear dash)
- [ ] REVIEW P14–P17 · [ ] FIX P9–P13 · [ ] READER · [ ] REVIEW FINAL

## v0.7 — World, robots, bosses, difficulty
- [x] Buff plants, Cherry / Crimson / Urban, landmarks and structures, menu pictures, worlds P5 P7 P8.
- [ ] worlds REVIEW P5–P9 (Crimson lava streaks, Foundry readability)
- [ ] Urban City rework · [ ] buildings on hills · [ ] Volcano biome · [ ] Clockwork biome
- [ ] Encounter pictures · [ ] Creative toggle for exclusive weapon stars
- [ ] Bigger islands (4–8, 12–15 m), boss island every level, fps ≥ 40
- [ ] Difficulty scaling: Islands every 100 levels, Open World every 10 minutes, Elites, 10% buff plant
- [ ] Stilt Picker 2 phases · [ ] Elites · [ ] 9 new robots · [ ] 9 new bosses (10 in all)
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
