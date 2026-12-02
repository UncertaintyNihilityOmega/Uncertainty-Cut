# STATUS (worlds) — written by the kit, never by hand

| Package | Units | State | When |
|---|---|---|---|
| P1 | rush, greenhouse | written | 2026-11-28 09:28 |
| P2 | canopy, scrap_tower | written | 2026-11-28 09:37 |
| P3 | barrels, boss, lift | written | 2026-11-28 10:03 |
| P4 | dunes, ambush | written | 2026-11-28 16:27 |
| P5 | turret_nest, sniper, fjord | written | 2026-11-30 08:17 |
| P6 | urban | written | 2026-11-29 21:39 |
| P7 | reef | written | 2026-11-30 08:22 |
| P8 | foundry | written | 2026-11-30 08:27 |
| P9 | cherry, crimson | written | 2026-11-29 21:33 |
| P10 | urban | written | 2026-12-02 06:14 |
| P11 | volcano | written | 2026-12-02 10:48 |
| P12 | clockwork | open |  |

## Reviews
- 2026-11-29 01:00: REVIEW P1-P4 — All 11 units pass (only FAIL is weapons/gearsaw parse, other area). Fixed: rush plans sub-waves first and caps threat at 1.6x (+1 cheapest) and no longer drops the next wave at once on a lone robot (check asserts cap); lift HOLD 6->4 s; lift/scrap_tower held robots wake when hit; canopy fog 0.012->0.008 darker (check uses a range); greenhouse always covers every spawn point. Barrels kept (falloff ~1.6-2 dmg). Open: boss guards past lvl 20, dunes backdrop distances from level_bounds. 2 new BRIEF rules (minimums inside budget; holds <=4 s, wake on hit). v0.7 blockers listed in REVIEW.md (boss every=1 vs rush every=5, node budget per island, lift/barrels caps).
- 2026-12-02 05:37: REVIEW P5-P9 — Fixed: crimson lava streaks (fins -> flat flows + ground pools), cherry floating pagoda (now on a hill on a plinth), fjord domes off headlands, reef/foundry/fjord/urban backdrop distances from reach. Foundry readable. 3 BRIEF rules. REVIEW.md: urban vs PLAN 1.7 (plants/flowers, no roads/cars/giants), crimson ash clouds, sniper pace. Only FAILs: 'no floor under' from robot.gd flyer change + check.gd _check_floor (REQUESTS.md).
- 2026-12-02 10:24: REVIEW P10 — urban rework meets P10; fixed dead far-skyline branch (lots 12-27 get far towers, +150 nodes, 2917 at lvl 24), dead rubble branch, check crash hidden by swallowed script error (now skips invisible engine beacon). 3 items listed, 2 BRIEF rules, 1 checker request.

## Log
- gold units verdant, wave built by the Organizer (P0)
- 2026-11-28 09:25 claim P1
- 2026-11-28 09:28 done WRITE P1: rush, greenhouse. Rush sub-waves padded to min 2 robots (may exceed 1.6x slightly at low levels). Greenhouse 36 Breakables per station, brass posts only at corners/ridge ends; check passes view test.
- 2026-11-28 09:30 claim P2
- 2026-11-28 09:37 done WRITE P2: canopy (biome, 10 giant trunks, nodes <=2950 at lvl20) and scrap_tower (encounter, crates RigidBody3D, robots hold 4 s on the tower, friction 0.25 so 6 throws move a crate ~1 m). Reviewer: check the HOLD behaviour and canopy backdrop trunk placement.
- 2026-11-28 10:00 claim P3
- 2026-11-28 10:03 done WRITE P3: units barrels, boss, lift; see Writer's notes in packages/P3.md. Reviewer: barrel blast damage 3 is strong early (scouts hp 3); lift amplitude is reduced on narrow platforms; lift clear time 48 s with kunai auto-player.
- 2026-11-28 16:23 claim P4
- 2026-11-28 16:27 done WRITE P4: dunes (biome, min 12) + ambush (encounter, min 14). Mirrors/tower names get deduped so dunes check counts by mesh size. Ambush uses vel pop (7 up, 2 inward) from 1.2 m below the edge; budget 1.2x; allow_first true. See packages/P4.md.
- 2026-11-29 01:00 done REVIEW P1-P4: All 11 units pass (only FAIL is weapons/gearsaw parse, other area). Fixed: rush plans sub-waves first and caps threat at 1.6x (+1 cheapest) and no longer drops the next wave at once on a lone robot (check asserts cap); lift HOLD 6->4 s; lift/scrap_tower held robots wake when hit; canopy fog 0.012->0.008 darker (check uses a range); greenhouse always covers every spawn point. Barrels kept (falloff ~1.6-2 dmg). Open: boss guards past lvl 20, dunes backdrop distances from level_bounds. 2 new BRIEF rules (minimums inside budget; holds <=4 s, wake on hit). v0.7 blockers listed in REVIEW.md (boss every=1 vs rush every=5, node budget per island, lift/barrels caps).
- 2026-11-29 20:25 done FIX P1-P4: boss: from level 20 each guard = first non-boss id of gen.pick_enemies(budget*0.3), scouts below 20; dunes: giant cacti and wind-catchers placed at reach (from level_bounds, like canopy) + 10..60 m. Both checks pass 0 FAIL 0 ENGINE.
- 2026-11-29 21:27 claim P9
- 2026-11-29 21:33 done WRITE P9: cherry + crimson biomes (units, checks); notes in packages/P9.md. Reviewer: both checks pass; not seen in-game: lava streak and gate rotation maths.
- 2026-11-29 21:35 claim P6
- 2026-11-29 21:39 done WRITE P6: urban: concrete rooftops + window grids, steel bridges, glass stub/scrapyard, broken robots, 38 backdrop towers, giant robot, dust. Nodes 2927 at L24, ~2580 at L31. Towers carry meta tower (names get renamed by Godot).
- 2026-11-30 08:09 claim P5
- 2026-11-30 08:17 done WRITE P5: turret_nest (budget_mult 1.3), sniper (added 2.5 s hold on pillar tops), fjord (nodes up to ~3140 at level 31). See Writer's notes in packages/P5.md.
- 2026-11-30 08:20 claim P7
- 2026-11-30 08:22 done WRITE P7: reef (biome): check passes, DATA jelly 9, clouds 30, spires 24, spots 36, nodes ~3100 (max 3274 at level 31). Sun disc direction not visually verified.
- 2026-11-30 08:23 claim P8
- 2026-11-30 08:27 done WRITE P8: foundry: biome + check pass (levels 36/45, 0 FAIL). 4-station level ~3450 nodes (limit 3500). Reviewer: eyeball brightness/robot readability in a screenshot; the molten pit plane is emissive 0.9.
- 2026-12-02 05:37 done REVIEW P5-P9: Fixed: crimson lava streaks (fins -> flat flows + ground pools), cherry floating pagoda (now on a hill on a plinth), fjord domes off headlands, reef/foundry/fjord/urban backdrop distances from reach. Foundry readable. 3 BRIEF rules. REVIEW.md: urban vs PLAN 1.7 (plants/flowers, no roads/cars/giants), crimson ash clouds, sniper pace. Only FAILs: 'no floor under' from robot.gd flyer change + check.gd _check_floor (REQUESTS.md).
- 2026-12-02 05:43 claim P10
- 2026-12-02 06:14 done WRITE P10: urban: full rework, check passes (0 FAIL, 0 ENGINE). DATA L24/L33: roads 70, cars 24/23, giants 3, 4 kinds (tower, block, giant, deck), city nodes 532, level nodes ~2750. No screenshot taken: please eyeball giants, fog vs skyline, station car size. Replaced Mk.vary on greys with _grey (vary tinted greys green).
- 2026-12-02 10:24 done REVIEW P10: urban rework meets P10; fixed dead far-skyline branch (lots 12-27 get far towers, +150 nodes, 2917 at lvl 24), dead rubble branch, check crash hidden by swallowed script error (now skips invisible engine beacon). 3 items listed, 2 BRIEF rules, 1 checker request.
- 2026-12-02 10:30 done LEAD: Planned v0.7 worlds: P11 volcano (Open World only; BiomeDef with world_entry/world_prop/landmark Obsidian Forge/feature gigantic volcano with tunnel, hall, LavaScytheSpot; Islands overrides for the checker, min_level 999 until islands flag), P12 clockwork (Islands min 33 + Open World; pendulum clock towers, golden gears, fallen clocks, metallic yellow ground, Pendulum Clock Tower landmark with ClockworkScytheSpot). BRIEF: Open World parts section with exact hook signatures. REQUESTS: islands flag, Open World hook, lava liquid + hurt + group lava, Amber Glowcap, metallic ground.
- 2026-12-02 10:33 claim P11
- 2026-12-02 10:48 done WRITE P11: volcano (Open World biome + Islands overrides): Obsidian Forge landmark, gigantic hollow volcano feature (231 nodes, 53 box shapes, tunnel open, empty Lava Scythe dais), world_prop for burnt_tree/stump/obsidian/patch with 2 new parts. islands flag not set (var missing), min_level 999. Needs the Open World hook from REQUESTS.
