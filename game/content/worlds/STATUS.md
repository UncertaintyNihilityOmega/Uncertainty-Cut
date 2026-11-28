# STATUS (worlds) — written by the kit, never by hand

| Package | Units | State | When |
|---|---|---|---|
| P1 | rush, greenhouse | written | 2026-11-28 09:28 |
| P2 | canopy, scrap_tower | written | 2026-11-28 09:37 |
| P3 | barrels, boss, lift | written | 2026-11-28 10:03 |
| P4 | dunes, ambush | written | 2026-11-28 16:27 |
| P5 | turret_nest, sniper, fjord | open |  |
| P6 | bloom | open |  |
| P7 | reef | open |  |
| P8 | foundry | open |  |

## Reviews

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
