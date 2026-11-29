# REQUESTS (enemies)


- 2026-11-29 Organizer (user request): drone.gd climbs to hover height at CLIMB 1.2 m/s (was 3) and a dive rises at most DIVE_UP 1 m above its start; drones shot straight up at a flying player. Check still passes.
- 2026-11-29 REVIEW P1-P4: please add `Robot.break_off(mi: MeshInstance3D, impulse: Vector3) -> Scrap` to core/robot.gd; the same 25-line scrap code is now copied in shieldbot, stilt and boss_harvester.
  Done 2026-11-29 (Organizer): `Robot.break_off(mi, impulse) -> Scrap` is in core/robot.gd (impulse in m/s; it adds 3 m/s up). Switching shieldbot, stilt and boss_harvester to it is a FIX item for the area.

- 2026-11-29 FIX P1-P4: break_off() adopted in shieldbot, stilt, boss_harvester; no open engine/worlds requests.
