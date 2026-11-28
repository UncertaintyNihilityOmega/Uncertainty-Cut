# STATUS (enemies) — written by the kit, never by hand

| Package | Units | State | When |
|---|---|---|---|
| P1 | drone, brute | written | 2026-11-28 09:25 |
| P2 | shieldbot, spitter | written | 2026-11-28 09:34 |
| P3 | mite, stilt, bomber | written | 2026-11-28 09:48 |
| P4 | boss_harvester | open |  |
| P5 | mirror, mender, thresher | open |  |
| P6 | hopper, boss_hive | open |  |
| P7 | boss_colossus | open |  |
| P8 | boss_warden | open |  |

## Reviews

## Log
- gold units scout built by the Organizer (P0)
- 2026-11-28 09:20 claim P1
- 2026-11-28 09:25 done WRITE P1: drone, brute. Drone: interrupt-on-hit during windup/dive and body offset 1 m above origin (aim_point); brute: chest armor 3 placed above belly so kunai autoplay hits barrel; see Writer's notes.
- 2026-11-28 09:29 claim P2
- 2026-11-28 09:34 done WRITE P2: shieldbot (Bulwark) and spitter (Sprinkler Turret). Check shield hit counting via h.part, explosions bypass shield; bolt is inner class SeedBolt, straight-line, nozzle hit cancels charge.
- 2026-11-28 09:43 claim P3
- 2026-11-28 09:48 done WRITE P3: mite, stilt, bomber written + checked. Reviewer: bomber self-blast is 1 heart per package (BRIEF says 2 allowed); stilt leg hits halved via modify_damage so two kunai leg hits topple without killing; stilt legs made wide so autoplayer center throws hit them.
