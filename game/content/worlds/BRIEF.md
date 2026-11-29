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
