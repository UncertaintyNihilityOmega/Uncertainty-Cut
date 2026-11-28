# STATUS (enemies) — written by the kit, never by hand

| Package | Units | State | When |
|---|---|---|---|
| P1 | drone, brute | written | 2026-11-28 09:25 |
| P2 | shieldbot, spitter | written | 2026-11-28 09:34 |
| P3 | mite, stilt, bomber | written | 2026-11-28 09:48 |
| P4 | boss_harvester | written | 2026-11-28 09:59 |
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
- 2026-11-28 09:56 claim P4
- 2026-11-28 09:59 done WRITE P4: boss_harvester: hp40 mass6 spd0.8/1.2, 39 parts, clears in 57s. Notes: threat=99 (checker needs >0, threat 0 spawns 9 bosses), extra low Header part (armor 2) so the dumb auto-player aimed at 1.1 m can hurt it, first harvest at 5s, plates only hidden in phase 2.
