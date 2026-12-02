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

## v0.6 weapon rework (LEAD 2026-11-30)
- [ ] Mastery hooks that run whatever the loadout: `WeaponDef.mastery_tick(lvl: Level, dt: float)` called every frame (real dt) by Skills.tick for every weapon with Skills.has_mastery(id), and `WeaponDef.on_mastery_kill(r: Robot, by: String)` called from Skills.on_kill for every mastered weapon (slotted or not). Needed by chakram "Lotus" (flower follows you, kills inside explode), magnet_bola "Magnetic" (hollow blue/red while walking, hollow purple every 100 kills with any weapon) and solar_spear "Corona" (ghost spear when not held). Units already use these names; checks call them directly until then.
- [ ] Solar Spear (P15): `WeaponDef.on_held(t: Thrower, dt: float)` every frame while the item is held (contact hits while running), a public `PlayerBody.is_dashing() -> bool` (or an `on_dash(t)` hook, for Flare's sunfire trail), and the player's speed as `lvl.player.velocity` (already readable). Workaround until then: the spear reads `lvl.player._dash_t` and does its contact hits from `skill_progress()` (called every frame by the HUD) — ugly, replace when the hooks exist.
- [ ] Prism (P13) reach 2.2 -> 2.4 and arc_deg 100 -> 120 is done in the unit; check.gd attack() steps to 1.3 m, fine.
- [ ] Optional: a "knockback" buff key would let Surges like Deep Anchor skip custom code (not blocking).
- 2026-11-30 Organizer: done. WeaponDef.mastery_tick(lvl, dt) (Skills.tick, every mastered weapon), on_mastery_kill(r, by) (Skills.on_kill, every mastered weapon), on_held(t, dt) (Thrower._process, the item in hand), PlayerBody.is_dashing(), buff key "knockback" (thrown hits). Replace the workarounds (direct calls in checks are still fine; the spear should drop the _dash_t / skill_progress trick).
- [x] 2026-11-30 REVIEW P9-P13: the checker (game/tools/check.gd) should force `Settings` "mastery_on" = true while checks run (and restore it): every Mastery test asserts `Skills.has_mastery(id)`, which is false when the player turned "Weapon Mastery" off, so all 17 weapon checks would fail on such a machine.
- [x] 2026-11-30 REVIEW P9-P13 (optional): `Fx.explode` and plain `take_hit` knockback still shove enemy bolts (`is_projectile`); BRIEF says never push them. An engine-side `if is_projectile: kb = 0` in Robot.take_hit would cover every weapon at once.
- 2026-11-30 Organizer: done. check.gd already runs on Settings.DEFAULTS (mastery_on = true) whatever the player chose. Robot.take_hit now gives enemy bolts (is_projectile) no knockback, so Fx.explode and every weapon are covered.
- [x] (Organizer 2026-12-02, user bug) magnet_bola Hollow Purple fired at 98 and 100 with the Echo Glowcap: now counts kills since the last purple (Skills 'purple_at'); Skills.every ignores combo_minus for n >= 50.
- [x] (REVIEW P14-P17, 2026-12-02; done by the Organizer) Thrower.swing builds the hit with `"knockback": w.knockback`; projectiles use `def.knockback * Skills.mult("knockback")`. Multiply the swing knockback by the knockback key too, so Tick-Tock / coconut Mastery knockback reaches melee.

- 2026-12-02 P18 Writer: core/projectile.gd `_homing` (Projectile Control) still chases the nearest robot's chest, enemy bolts (`is_projectile`) included, and orbits small robots, for every weapon but the kunai (the kunai now steers itself and sets `p._homing = false` in on_throw). Optional: skip `is_projectile` robots there, aim at weak spots, and lock straight on inside ~2.5 m, so every weapon gets the fix. `Robot.weak_points()` does not exist (the kunai reads `r.parts` Area3D meta "weakspot").
- 2026-12-02 Organizer (run 8): done. Engine homing (core/projectile.gd) now locks on the real robot a shot points at best (never `is_projectile`), aims at `Projectile.weak_point(r, from)` (nearest weakspot shape, else the chest) and flies straight inside 2.5 m; checker test "homing". The kunai may keep its own steering or drop it. New engine pieces this run: `WeaponDef.on_attack(t, target) -> bool`, `PlayerBody.dash(dir, dist_mult, speed_mult)`, keys `projectile_damage` and thrown `weapon_size`, the ally engine (see packages/P22.md header).

- [ ] (REVIEW P18-P21, 2026-12-02) Skills.tick's engine aura (aura_damage / aura_radius / aura_every: Halo buff, Beekeeper, seedbomb Gardener) hits with `"weapon": "aura"`, so its kills count for no weapon. PLAN Part 1 section 5: aura kills count for the weapon in your hand and its Mastery: use `held().id` there.
- [ ] (REVIEW P18-P21, optional) game/tools/check.gd: make `TimeCtl.hitstop` a no-op while checks run (or reset TimeCtl before each unit check). A test kill's real-time hitstop made frame-counted windows flaky in the full area run (beehive, magnet_bola); the weapons checks now measure game time, but other areas may hit the same.
- 2026-12-02 Organizer (run 8): done. The engine aura (Skills.tick aura_damage) now passes the held weapon's id as "weapon", so aura kills count for the weapon in hand (PLAN Part 1 section 5).
