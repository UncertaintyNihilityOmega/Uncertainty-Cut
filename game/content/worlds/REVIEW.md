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

## REVIEW P5-P9 (2026-12-02)
Check: at the start all 19 units passed, 0 engine errors; nodes all <= 3452 (foundry@31, 4 stations, under 3500).
After this review's edits the run shows FAILs "no floor under" in many units (canopy too, which this review did
not touch): game/core/robot.gd changed at 08:33 today (flyers now spawn higher) and game/tools/check.gd
`_check_floor` skips flyers only when `st.robots[0].flying`, so a flyer later in a mixed group fails. Not this
area: see REQUESTS.md. Screenshots taken (shot tour + a temp viewer): crimson 27, foundry 36, urban 24.
Fixed directly:
- crimson: the lava streaks were 0.6 m wide fins sticking out of the volcano (box axes swapped), so from the
  level they read as thin bright lines across the view. Now 4 flows x 4 flat segments lying on the slope
  (3 -> 8 m wide, small wander, glow 1.7), each ending in a flat tongue and a pool on the black soil; volcano
  24 sides so the segments sit on the facets. Meta "lava".
- cherry: the pagoda floated 6 m above the flat floor ("on a far hill" with no hill there). It now stands on the
  crown of one of the 12 hills on a 15 m stone plinth sunk 1 m into it (no big trees on that hill); hills pushed
  to >= reach + 80 + rad so the gate (reach + 55) never cuts into one.
- fjord: geothermal domes could land on a headland slope; they now try 10 spots clear of every headland
  footprint (else skipped). Mountains at >= reach + 95 + base radius (were a fixed 130-190 m).
- reef: jellies (38-95 m), coral islands (35-80 m), manta orbits (30-80 m + 26 m radius) and glow spots used
  fixed distances and could float among the stations of big levels; all now >= reach + margin.
- foundry: giants, gears, gantry cranes (37 m booms), hall columns and god rays now >= reach + margin.
- urban: far tower ring now >= reach + width + 50 (behind the near ring).
New BRIEF rules: backdrop distances from reach; buildings on a flat footing; no thin glowing lines far away.
Readability: Mossy Foundry is readable at level 36 (robots stand out on the grey steel deck, bright molten
floor, warm fog; giant frames are dark silhouettes). No change needed.
- [x] (done by P10, see REVIEW P10) urban (rework package, PLAN 1.7 "gray ground, long roads, broken cars, broken giant robots as buildings, no
  trees or flowers"): today the ground plane is grey asphalt 6a6e6a and the rooftops grey concrete (both OK),
  but it has: green garden patches on every roof (top_color 6a8a5a, 4 per platform), moss weeds (5 per station),
  hanging vines (station edges, bridges, glass stubs, lamp poles), moss clumps on bridges, planters with
  yellow/pink flowers (2 per station), moss on broken robots, towers and the giant robot. Missing: roads (none
  at all), broken cars (none), giant robots as buildings (only one lying in the plain at reach + 110). Remove
  every plant and flower, add road strips on the ground plane between tower blocks and on rooftops, cars, and
  2-4 standing broken giants as backdrop buildings.
- [ ] crimson: the 7 ash clouds (flattened spheres, scale y 0.2, 60-160 m fixed, y 30-52) read as big dark slabs
  when one is near the level; place them at reach + 40..140 and use scale y 0.35.
- [ ] sniper: slowest clear of the area (35.1 s / 126 throws at level 19); if READER finds it slow, HOLD 2.5 -> 1.5.

## REVIEW P10 (2026-12-02, urban rework)
Check: all 19 units pass, 0 engine errors. Urban levels 24/33: 2917/2904 nodes after the fixes (City 682, stations
~240, robots ~1620), roads 70, cars 25/23, giants 3, 4 building kinds, no green part.
The package is met: no plants, grey ground, road grid with lane marks to the horizon, wrecked cars on roads and
station edges, office towers / collapsed blocks / 3 giant robots (2 standing, 1 kneeling) / overpasses, all on
concrete lots or the ground plane at reach + 40 or more. Writer's notes match the code.
Fixed directly:
- urban: the far skyline was never built: `elif idx < 12: kind = "tower0"` sat behind an identical `elif idx < 12`,
  so only the 12 nearest lots had buildings and the horizon was empty. Now lots 12-27 get a coarse far tower
  (detail 0, 60 %): +150 nodes.
- urban: the rubble loop ran `for i in 4` with an `if i >= 4` side branch that could never run; now 6 (2 on the
  sides, as its comment says).
- checks/urban.gd: the green-part message cast every mesh to BoxMesh and read `.size`; on the first non-box green
  part the check crashed, the crash was swallowed (only a NOTE at Godot shutdown) and the unit passed. The part
  it hid is the level's own hidden travel beacon (green, invisible); invisible nodes are now skipped and the
  message prints plain values. Checker request in REQUESTS.md.
New BRIEF rules: no unreachable branches; check messages print plain values only.
- [ ] urban: `_deck_road` makes one node per yellow dash (~9 per station); build them with `_dashes` (1 MultiMesh)
  like the bridge does.
- [ ] urban: the 6 clouds use a fixed y 60-95; use `c.y + 35..60` so they stay above the level at any height.
- [ ] urban: no screenshot yet: look at level 24 in game (giant proportions vs. towers, car size on station edges,
  far towers through the fog) and note it in the Writer's notes.
