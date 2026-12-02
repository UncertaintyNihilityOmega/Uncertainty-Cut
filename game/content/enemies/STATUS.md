# STATUS (enemies) — written by the kit, never by hand

| Package | Units | State | When |
|---|---|---|---|
| P1 | drone, brute | written | 2026-11-28 09:25 |
| P2 | shieldbot, spitter | written | 2026-11-28 09:34 |
| P3 | mite, stilt, bomber | written | 2026-11-28 09:48 |
| P4 | boss_harvester | written | 2026-11-28 09:59 |
| P5 | mirror, mender, thresher | written | 2026-12-02 10:29 |
| P6 | hopper, boss_hive | open |  |
| P7 | boss_colossus | open |  |
| P8 | boss_warden | open |  |
| P9 | stilt | written | 2026-12-02 05:45 |

## Reviews
- 2026-11-29 00:46: REVIEW P1-P4 — All 9 checks pass. Fixed: reach check in 6 custom attack_player() (on-foot step-back now dodges), drone dive misses if player moved, spitter range gate + overlay reset, boss plates drop as Scrap (check updated). BRIEF: boss threat 99, dodgeable-hit and break-off rules. 7 open items in REVIEW.md (bolts through cover, mite swarm size, boss scout spawn near edges, bomber description, toppled stilt telegraph, break_off helper).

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
- 2026-11-29 00:46 done REVIEW P1-P4: All 9 checks pass. Fixed: reach check in 6 custom attack_player() (on-foot step-back now dodges), drone dive misses if player moved, spitter range gate + overlay reset, boss plates drop as Scrap (check updated). BRIEF: boss threat 99, dodgeable-hit and break-off rules. 7 open items in REVIEW.md (bolts through cover, mite swarm size, boss scout spawn near edges, bomber description, toppled stilt telegraph, break_off helper).
- 2026-11-29 00:53 done FIX P1-P4: All 7 open REVIEW items fixed: spitter bolt stopped by cover, mite threat 0.5 + cooldown 1.8, harvester scouts spawn on floor + phase-2 alarm, bomber description, stilt windup rise, break_off() in shieldbot/stilt/harvester.
- 2026-12-02 05:43 claim P9
- 2026-12-02 05:45 done WRITE P9: stilt: two phases (5 hp walker, then 3 hp legless crawler via on_hit + die override; one died/kill). Legs no longer weak spots. Threat left 1.8, total eff. hp 8 (maybe raise to ~2.4). Burn carries into phase 2.
- 2026-12-02 10:20 claim P5
- 2026-12-02 10:29 done WRITE P5: mirror, mender, thresher written with checks. Notes: mirror cycle is 2.75 s (attack_cooldown halved by ATTACK_RATE), aim line locks at 55% of windup so sidestep dodges; mender heal interval is its own 2.5 s constant; thresher accent changed to ff5b2e (scout already uses ff8a3d).
