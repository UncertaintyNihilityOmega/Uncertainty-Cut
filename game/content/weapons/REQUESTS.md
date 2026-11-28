# REQUESTS (weapons)

- [x] (REVIEW P1-P4) Thrower.throw_toward: Projectile applies gravity before moving, so lobbed throws land g*dt*t/2 low. Use `v.y += 0.5 * w.gravity * (t + 1.0 / Engine.physics_ticks_per_second)`. When done, remove the on_throw lift in units/seedbomb.gd (and beehive if added).
- [ ] (REVIEW P1-P4) Optional: for weapons with hit_radius > 0 and gravity, aim at target + UP * hit_radius so sphere-swept lobs land on the aimed point.
- [ ] (REVIEW P1-P4) A "poison" status (dps, green overlay) or Robot._status_overlay showing root above burn: vine's poison now reads as solar's burn.
  - Organizer 2026-11-28: root above burn is done (game/core/robot.gd _status_overlay, commit d1a5510). A separate "poison" status is still open.
  - Organizer 2026-11-28: gravity step fixed in game/player/thrower.gd; seedbomb on_throw lift removed; BRIEF rule updated.
