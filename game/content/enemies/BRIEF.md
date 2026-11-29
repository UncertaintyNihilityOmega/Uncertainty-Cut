# BRIEF: Enemies area (robots + bosses)

Gold unit: `units/scout.gd`. Read it whole first, and `game/core/robot.gd` for the base class.

## Scope
12 robots and 4 bosses. Robots appear at stations from their `min_level` (plan.json `level`); bosses
(`boss = true`) appear only through the worlds area's `boss` encounter on every 10th level
(10, 20, 30, 40, then repeating), never in normal waves.

## Fiction and tone
- Rogue farm/maintenance machines from an abandoned automated orchard, now hoarding scrap. Built from
  irrigation pipes, solar panels, brass, enamel shells in cream/rust/teal, one glowing accent (eyes,
  visor, core). Comic, readable silhouettes; menacing but never gory.
- Names: playful, 1–2 words ("Fuse Beetle", "Mender"). Descriptions: one player-facing sentence saying
  how to beat it (where the weak spot is, what it does).

## Readability rules
- Every robot has a distinct silhouette at 16 m (perch distance) and its own accent colour.
- Every non-boss has a weak spot (`part(..., true)`) the player can learn; bosses have 1–3.
- Telegraph every attack (windup ≥ 0.6 s for melee, ≥ 0.8 s for ranged, visible: override telegraph()
  or flash a part). Never hit the player without a warning.
- 3+ `part()` meshes (more parts = better scrap). Height 0.4–2.6 m for robots (scale_factor for size),
  bosses up to 6 m. Keep total parts ≤ 30 (bosses ≤ 60).

## Balance table (scout = reference)
| Stat | Scout | Robots range | Bosses |
|---|---|---|---|
| max_hp | 3 | 1–10 | 30–80 |
| threat | 1.0 | 0.4–3.5 (≈ hp/3, more for ranged/special) | 99 (boss encounter places them; 99 keeps pick_enemies to one boss, 0 breaks it) |
| speed | 1.7 m/s | 0–3.5 | 0–1.5 |
| mass | 1 | 0.5–4 | 4–10 |
| damage | 1 heart | 1 (2 only for bomber's blast) | 1 |
- The auto-player with only the kunai must clear a level of the robot within 90 s (the checker tests
  this). Bosses: within 120 s (the check uses god mode, so it is about hp/armour, not danger).
- Armour: `armor` 2–6 on plates, never on weak spots. Shields must be beatable by arcs, flanks or by
  knocking them off.

## Code rules
- `extends Robot`, stats in `_init()`, body in `build()`, behaviour in `think(dt)` (return the wanted
  horizontal velocity; base class handles floor, falling, knockback, statuses, death).
- Use `level.player_feet()` / `level.player_eye()`; never assume the player's position.
- Spawned helpers (bullets, minions) are inner classes; bullets: `extends Robot` with
  `counts_as_kill = false`, `flying = true`, hp 0.5, added with `level.add_robot(b)` and NOT added to
  `station.robots` (so they do not block clearing). Free bullets after 6 s.
- Flying robots: `flying = true`; keep height yourself in think() (return horizontal velocity, and move
  `global_position.y` toward the wanted height). Frozen/shocked flyers drop (base class).
- Sounds from CLAUDE.md only: "beep", "laser", "charge", "alarm", "power_down", "hiss", "metal_heavy",
  "heal", "boing", "explode", "gong", "rumble".
- Unit check proves the special behaviour (shield blocks a front hit; turret's bullet can be shot down;
  bomber's death explosion damages a neighbour; boss phases change).

## Rules added by REVIEW P1-P4 (2026-11-29)
- Dodgeable hits: an overridden `attack_player()` must only call `level.hurt_player()` when
  `_player_in_reach(0.9)` is true (the base class does this; 6 of 7 units forgot it, so a player on
  foot could not step back out of a telegraphed hit). Dives, lunges and blasts aimed at a remembered
  position check the player's CURRENT distance on impact (drone: body within 1.3 m of the eye).
- Ranged robots only start a charge when the player is within `attack_range`.
- If a telegraph puts `material_overlay` on single parts, every path that cancels the attack resets
  it (`set_overlay(_status_overlay())`).
- Parts that break off (shields, legs, plates) leave as `Scrap` bodies (copy `_knock_off_shield` in
  shieldbot.gd), never just `visible = false`.
