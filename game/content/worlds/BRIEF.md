# BRIEF: Worlds area (biomes + encounters)

Gold units: `units/verdant.gd` (biome), `units/wave.gd` (encounter). Read both whole first, plus
`game/core/biome_def.gd`, `game/core/encounter_def.gd`, `game/levels/level_gen.gd`, `station.gd`.

## Scope
7 solarpunk biomes (a new one every ~6 levels, each debuts on its first 3 levels, then they rotate)
and 10 encounters (what happens at one station). Every level is random but seeded: the same level
number always builds the same level, so use `gen.rng` for every random choice (never randf()).

## Look rules (biomes)
- Solarpunk = nature and clean tech living together: gardens, solar glass, turbines, cable cars,
  greenhouses, water, warm light. Hopeful and bright (even the foundry and the fjord stay readable).
- Each biome has its own palette, sky, fog, music, platform/bridge style and 4–6 signature scenery
  pieces. A screenshot must tell the biome apart from all others at a glance.
- Never put solid scenery between a perch and its station's spawn area (the checker fails if a robot
  is hidden). Decorate back corners, sides and the far backdrop.
- Performance: a level of 4 stations must stay ≤ 3500 nodes (fail at 6000; see DATA `nodes`).
  Far scenery = few big parts. Use add_deco (no collision) for anything robots/projectiles do not
  need to touch; add_solid only for trunks, posts, walls near the play space.
- Lights: no extra OmniLight3D/SpotLight3D (glowing materials instead), except 1 per station max.
- Backdrop distances come from the level size, never fixed numbers: `reach = Vector2(bs.x, bs.z).length()
  * 0.5 + 14` from `gen.level_bounds()`, and every big or floating piece stands at reach + its own half
  size + a margin (a fixed 30-150 m puts it among the stations of an 8-island level). (REVIEW P1-P4: dunes;
  P5-P9: fjord, reef, foundry, urban)
- Buildings stand on a flat footing (user rule, PLAN 1.7): on the flat ground plane or a station top, or on
  a stone base that reaches below the lowest point of a slope under it; never floating, never cut into a
  hill, headland or mountain. Check placements against the other backdrop pieces. (REVIEW P5-P9: cherry
  pagoda floated 6 m, fjord domes could land on headlands)
- Long thin glowing pieces (streaks, strips) far away read as lines across the view: give them width
  (>= 3 m at 100+ m), lay them flat on the surface they belong to, glow <= 2. (REVIEW P5-P9: crimson lava)

- No unreachable branches: when you trim counts for the node budget, lower the numbers, never leave an
  `elif`/`if` that cannot run (REVIEW P10: urban far skyline `elif idx < 12` after `elif idx < 12`, rubble
  `if i >= 4` inside `for i in 4`).
- Check messages print plain values only (no casts like `(mesh as BoxMesh).size`): a script error inside a
  check stops it silently and the unit passes. (REVIEW P10: checks/urban.gd)

## Open World parts (v0.7: volcano P11, clockwork P12)
- A biome that also lives in the Open World returns its WorldGen.BIOMES entry from `func world_entry() -> Dictionary` (a method, never a
  `var world`: the engine will add the default, and a redeclared var would not parse) plus
  builders (`world_meshes`, `world_prop`, `build_world_landmark`, `build_world_feature`); the engine calls them
  (REQUESTS "P11/P12 Open World hook"). Islands and Open World use the same palette.
- `world_prop` runs on worker threads: pure maths, never create nodes or touch the scene tree; only
  `put.call(part, Transform3D, Color)` and `shapes.append([...])`. Props are MultiMesh parts (cheap); new parts
  <= 4 per biome. Landmarks <= 120 nodes and <= 25 box shapes. Emission, never lights.
- Checks call these builders directly (no engine needed) and test their promises.
- Exact signatures (the engine's defaults will match them; GDScript refuses an override that differs):
  `func world_entry() -> Dictionary`, `func world_meshes() -> Dictionary`,
  `func world_prop(put: Callable, shapes: Array, kind: String, at: Vector3, yaw: float, s: float, rng: RandomNumberGenerator) -> void`,
  `func build_world_landmark(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator, lm: Dictionary) -> void`,
  `func build_world_feature(f: Dictionary, rng: RandomNumberGenerator) -> Node3D`.

## Rules (encounters)
- `setup(st, gen)` builds props and spawns robots; robots must stand on a floor (checker tests it).
- Use `gen.pick_enemies(budget)` for robot choice; ask for a specific robot only with
  `Registry.enemies.has(id)` and a fallback (other areas grow in parallel).
- Encounters must be clearable by the auto-player with the kunai (checker) — no invincible setups.
- Per-station state lives in `st.data`, never in the def (one def instance is shared).
- Banners are short and upper-case ("ENEMY RUSH", "AMBUSH!"); only special encounters have one.
- Minimum robot counts (padding a group with the cheapest robot) come out of the encounter's own
  budget: plan the fixed-size groups first, give what is left to the rest. Total threat <= budget x
  budget_mult, plus at most one cheapest robot when the minimums alone cost more. (REVIEW P1-P4: rush)
- Robots held inactive at a post (tower top, lift deck, ledge): at most 4 s, and they wake at once
  when hit (`robot.hp < robot.max_hp`) or knocked off their post. An inactive robot never attacks, so
  a long hold is free damage and a hit robot that does not react looks broken. (scrap_tower, lift)
- Props in station space: `st.to_world(Vector3(x, 0, z))` and parent them under `st`
  (gen.add_solid(mesh, st) uses station-local positions because st is rotated with the platform).

## Balance
- Normal station: budget = gen.budget_for(i) (2.3 at level 1 → ~12 at level 30). Special encounters
  may use 1.2–1.6x the budget but must say so in their package notes.
- An encounter's weight: common 2–3, special 1, rare 0.5.
