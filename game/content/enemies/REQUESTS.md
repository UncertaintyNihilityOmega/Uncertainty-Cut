# REQUESTS (enemies)


- 2026-11-29 Organizer (user request): drone.gd climbs to hover height at CLIMB 1.2 m/s (was 3) and a dive rises at most DIVE_UP 1 m above its start; drones shot straight up at a flying player. Check still passes.
- 2026-11-29 REVIEW P1-P4: please add `Robot.break_off(mi: MeshInstance3D, impulse: Vector3) -> Scrap` to core/robot.gd; the same 25-line scrap code is now copied in shieldbot, stilt and boss_harvester.
  Done 2026-11-29 (Organizer): `Robot.break_off(mi, impulse) -> Scrap` is in core/robot.gd (impulse in m/s; it adds 3 m/s up). Switching shieldbot, stilt and boss_harvester to it is a FIX item for the area.

- 2026-11-29 FIX P1-P4: break_off() adopted in shieldbot, stilt, boss_harvester; no open engine/worlds requests.
- 2026-11-30 Organizer (user request, PLAN 2.6-2.7): drone.gd samples the ground under it every 0.2 s (Open World terrain height, a ray in Islands) instead of keeping the floor height of its spawn point, climbs at 4 m/s when the ground rises, and climbs at 3 m/s toward a player in the air (to ~1 m below their feet). tools/check.gd open_world now spawns 12 drones over hills: none inside the ground, they climb 7 m toward a lifted player.
- 2026-11-30 Organizer (v0.6 rule, PLAN 3.1): SeedBolt sets Robot.is_projectile = true (new engine flag): no debuff changes it; hits on it do not count as weapon hits.
- [x] (Organizer 2026-12-02, user list 3) drone: speed 1.3 -> 2.6, sideways drift 0.9 -> 0.35, waits close by
  between dives instead of flying off (users saw drones circling instead of attacking). Engine: every robot's
  attack_cooldown x0.5 (Robot.ATTACK_RATE), melee hits need the player within reach_height() (1.5 m x scale)
  in height, flyers spawn 1.5 m above the island top inside its footprint (Station.spawn_robot).
