# REVIEW (worlds)

## Organizer notes for the next review (2026-11-28)
- [x] canopy: fog 0.012 -> 0.008 and fog colour darkened (cfe9cf -> b6d6bc); the check now wants 0.006-0.009 instead of a typed copy of 0.012.
- [x] scrap_tower: the 4 s hold stays (it is the encounter: you topple the tower before they walk), but a held robot now wakes at once when hit (hp < max_hp).
- [x] rush: sub-waves are planned first (2-4 robots each), the first group gets what is left of 1.6x (min 1 robot). Level 5 last station: <= 7.68 threat (was up to ~9.6). The next sub-wave now waits while a lone robot lives (was: dropped at once when a group had 1 robot). Check asserts the cap (DATA threat 7.0 / cap 7.0).
- [x] lift: HOLD 6 -> 4 s, held robots wake when hit. Clear 48.4 s / 179 throws -> 39.8 s / 146.
- [x] barrels: kept at 3. With the falloff a robot 0.95 m from its barrel takes ~1.6-2.0 (DATA direct 6.6 over 4 robots), so it only one-shots drones (2 hp) and mites (1 hp); chains are the fun of the station.

## REVIEW P1-P4 (2026-11-29)
Check: all 11 worlds units pass, 0 engine errors (the one FAIL is weapons/gearsaw.gd failing to parse, not this area). Node counts all <= 3000 (budget 3500).
Fixed directly: rush budget cap and lone-robot trigger; lift/scrap_tower held robots wake on hit; lift HOLD 4; canopy fog; greenhouse now always covers every spawn point (side walls were up to 0.05 m inside the widest spawn x at hx 4.6-4.9, back wall capped at 4.4 m).
New BRIEF rules: minimum counts come out of the budget; held robots <= 4 s and wake on hit.
- [x] boss: guards are always 1-2 Sprocket Scouts, trivial from level 20 on. From level 20, pick each guard with `gen.pick_enemies(st.budget * 0.3)` (first id, non-boss), keep scouts below 20. FIXED: level >= 20 picks each guard with gen.pick_enemies(st.budget * 0.3), scouts below 20.
- [x] dunes: giant cacti (40-115 m) and wind-catchers (60-100 m) use fixed distances from the level centre; compute `reach` from `gen.level_bounds()` like canopy.build_backdrop and place them at reach + 10..60 m so they never stand in the play space. FIXED: reach from level_bounds like canopy, both placed at reach + 10..60 m.
Note (no action): lift is still the slowest clear (39.8 s); if READER finds it slow, PERIOD 5 -> 6.5.

## v0.7 (bigger islands 12-15 m, 4-8 islands, a boss island at the end of every level)
- boss: forced via `every = 10`, `min_level = 10`. It must become the last-island encounter of every level (every = 1, min_level = 1). LevelGen.pick_encounter forces only the largest `every`, so rush (every 5) can no longer own the last island: rush must become a weighted special (every 0, weight 1, allow_first false) on a middle island. The Champions fallback (no boss for the level -> double-budget wave + "CHAMPIONS") already works for levels 1-9, but the robots are plain ones: champions need an engine flag (bigger, tinted, more hp) - REQUESTS.md when v0.7 starts.
- Node budget: 3500 is per level of 4 stations. Canopy is ~480 nodes/station + ~700 backdrop (lvl13: 2615 at 4 st); 8 bigger islands would be ~5000+. The BRIEF rule must become per island (e.g. <= 450 per island + <= 900 backdrop) and decorate_station counts must scale with size, not grow per square metre.
- decorate_station (canopy, dunes, verdant): fixed counts (3 mushroom clusters per side, 8 lianas, 5 back blocks, 2 drifts per side) and corner offsets (hx - 1.0) - fine on 15 m, but sparse; scale counts by size.x / 9.
- lift: MAX_AMP 3 and a 4x3 deck: on a 15 m island it only sweeps the middle; MAX_AMP -> hx - DECK_W * 0.5 - 0.3 capped at 5, deck 5x3.5.
- barrels: barrel row capped at 7 m wide (`minf(size.x * 0.75, 7.0)`) and 3-5 barrels; drop the cap and use 4-7 barrels on 12+ m islands so robots still stand by one.
- scrap_tower: tower <= 4.4 m wide in the middle; fine, but spares (> 8 robots) stand right beside it - spread them with st.spawn_point instead.
- canopy fog 0.008: back robots on a 15 m island will be ~25 m away; recheck readability there.
- dunes/canopy backdrops: see the dunes item above (fixed distances); canopy already scales with level_bounds.
