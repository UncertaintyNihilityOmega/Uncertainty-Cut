# REQUESTS (weapons)

- [x] (REVIEW P1-P4) Thrower.throw_toward: Projectile applies gravity before moving, so lobbed throws land g*dt*t/2 low. Use `v.y += 0.5 * w.gravity * (t + 1.0 / Engine.physics_ticks_per_second)`. When done, remove the on_throw lift in units/seedbomb.gd (and beehive if added).
- [ ] (REVIEW P1-P4) Optional: for weapons with hit_radius > 0 and gravity, aim at target + UP * hit_radius so sphere-swept lobs land on the aimed point.
- [ ] (REVIEW P1-P4) A "poison" status (dps, green overlay) or Robot._status_overlay showing root above burn: vine's poison now reads as solar's burn.
  - Organizer 2026-11-28: root above burn is done (game/core/robot.gd _status_overlay, commit d1a5510). A separate "poison" status is still open.
  - Organizer 2026-11-28: gravity step fixed in game/player/thrower.gd; seedbomb on_throw lift removed; BRIEF rule updated.

## Organizer edits (v0.1, 2026-11-28, user request)
- WeaponDef/ElementDef: `effects` (special-effect lines for the item card), `sharp` (-1 auto from category:
  blade/disc sharp), `is_sharp()`, `stat_lines()`. Every unit with a special effect got an `effects = [...]`
  line built from its constants; leafrang `sharp = 1`, beehive `sharp = 0`.
- leafrang: outward flight is straight; return follows a Bezier through the mirror point (thrown N° right of
  the camera's forward → comes home from N° left). Check extended with three mirror throws (-20°, 0°, 25°).
- v0.3: vine poisons with the new "poison" status (was "burn"); its check reads "poison".

- 2026-11-29 Organizer → weapons P6: WeaponDef has a new virtual `aim_path(start, target, spd) -> PackedVector3Array` (the Settings direction line; default = the ballistic arc). Override it in leafrang.gd (its out-and-back loop) and in any item whose flight is not a plain arc (riverstone skips, gearsaw bounce is fine as an arc).

- 2026-11-29 Organizer: Projectile.hit_radius (copied from the def in setup) is now what the sweep uses; mallet.gd sets p.hit_radius for the big mallet instead of changing the shared def each tick.

- [ ] (P8 Writer, 2026-11-29) game/tools/check.gd check_weapon() has no melee path: for a melee item ("prism") the 12 straight throws at the nearest Scout never come within reach (2.2 m), so it fails "12 throws straight at a Scout did no damage", and then the script ERRORS at check.gd:285 (`report[id]["clear_s"]`, report[id] was never set because the else branch was skipped) so the unit check checks/prism.gd is never run. Needed: for `w.melee`, teleport/spawn a Scout 1.5 m in front of the player (or `lvl.thrower.facing()` * 1.5) before the 12 swings, and set `report[id]` before the autoplay line. With reach/arc temporarily widened the prism passes everything (autoplay clears level 3 in 3 s, unit check 0 FAIL).

- 2026-11-29 Organizer: done. check.gd attack(lvl, r) steps a melee item to 1.3 m from the robot and swings; check_weapon and autoplay use it, and report[id] no longer crashes when the first-damage test fails.
