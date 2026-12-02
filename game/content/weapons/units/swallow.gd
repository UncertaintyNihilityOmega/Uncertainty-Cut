extends WeaponDef
## Paper Swallow: a folded paper bird. It flies straight for a heartbeat, then turns toward
## the nearest robot in front of it, so it curves round cover and finds what you only aimed near.
## Skills v0.6:
##   Rhythm  "Flock": every 6th attack releases 5 swallows (the thrown one + 4 fanned out), each
##           locking onto a different robot when there are enough
##   Surge   "Migration": every 20 kills, 20 s of +20% projectile speed in which every throw
##           adds a second swallow aimed at a different robot
##   Mastery "Skylark": +10% projectile speed for good; Flock every 4th attack
## The extra swallows are children (they hit at 45% strength), so a flock on ONE robot stays
## under the 1.3x cycle rule; on a crowd it is worth more, which is the point of a flock.

const HOMING_DELAY := 0.15       # s of straight flight before it turns
const HOMING_RATE := 4.0         # rad/s
const SEEK_RANGE := 25.0         # m
const SEEK_CONE := 1.4           # rad (80 degrees) either side of its heading: it never turns back
const SEEK_EVERY := 0.1          # s between robot look-ups per swallow
# Rhythm: Flock
const FLOCK_EVERY := 6           # attacks
const FLOCK_EVERY_MASTERED := 4
const FLOCK_ANGLES := [-15.0, 15.0, -30.0, 30.0]   # degrees from where the player faces
const FLOCK_COLOR := Color("a46bff")
const CHILD_DAMAGE := 0.45       # extra swallows hit at 45%: a Flock all on ONE robot = (5 + 4 x 0.45) / 6 = 1.30x
# Surge: Migration
const MIGRATION_EVERY := 20      # kills
const MIGRATION_SECS := 20.0
const MIGRATION_MULTS := {"projectile_speed": 1.2}
const MIGRATION_COLOR := Color("e8f4ff")
const MIGRATION_ANGLE := 8.0     # degrees; the second swallow leaves to alternating sides
# Mastery: Skylark
const SKYLARK_MULTS := {"projectile_speed": 1.1}
const SKYLARK_COLOR := Color("bfe6ff")


func _init() -> void:
	id = "swallow"
	display_name = "Paper Swallow"
	description = "A folded paper bird that bends its flight toward the nearest robot ahead, so it finds targets round cover and corners."
	effects = ["Homing: after %.2f s it turns toward the nearest robot in front, within %d m" % [HOMING_DELAY, int(SEEK_RANGE)], "Flock swallows lock onto different robots when there are enough"]
	unlock_level = 45
	category = "blade"
	speed = 26.0
	gravity = 0.0
	damage = 1.3
	knockback = 2.0
	cooldown = 0.32
	lifetime = 3.0
	stick = true
	spin = 0.0
	align_to_velocity = true
	hit_radius = 0.12
	color = Color("f4f1e8")
	trail_color = Color(0.95, 0.95, 1.0, 0.55)
	sound_throw = "throw_light"
	skill_name = "Flock + Migration"
	skill_text = "Every 6 attacks: Flock, 5 swallows that each find a different robot. Every 20 kills: Migration, 20 s of +20% projectile speed and a second swallow with every throw."
	mastery_kills = 200
	mastery_name = "Skylark"
	mastery_text = "+10% projectile speed for good; Flock every 4th throw."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var paper := Color("f4f1e8")
	var fold := Color("e4dfd0")
	var gold := Color("f2b33d")
	# folded body: a long paper wedge, point toward -Z
	root.add_child(Mk.prism(Vector3(0.1, 0.34, 0.03), paper, Vector3(0, 0, -0.02), Vector3(-90, 0, 0), 0.0, 0.9))
	# two swept-back wings
	for s in [-1.0, 1.0]:
		root.add_child(Mk.prism(Vector3(0.2, 0.3, 0.012), fold, Vector3(s * 0.15, 0.01, 0.03), Vector3(-90, 0, s * -105.0), 0.0, 0.9))
	# forked tail
	root.add_child(Mk.prism(Vector3(0.08, 0.14, 0.012), paper, Vector3(0, 0.02, 0.2), Vector3(90, 0, 0), 0.0, 0.9))
	# the gold crease down the back, and a tiny beak
	root.add_child(Mk.box(Vector3(0.012, 0.012, 0.3), gold, Vector3(0, 0.022, -0.01), Vector3.ZERO, 0.0, 0.4, 0.6))
	root.add_child(Mk.cone(0.016, 0.06, gold, Vector3(0, 0, -0.21), Vector3(-90, 0, 0), 6))
	return root


# ---------------------------------------------------------------- flight

## After a short straight run the swallow turns toward its locked robot, or toward the nearest
## robot ahead (looked up every 0.1 s, never a robot bolt).
func on_tick(p: Projectile, dt: float) -> void:
	if p.spent or p.age < HOMING_DELAY:
		return
	var tv = p.data.get("target", null)
	var tgt: Robot = null
	if tv != null and is_instance_valid(tv) and not (tv as Robot).dead:
		tgt = tv as Robot
	else:
		var left: float = float(p.data.get("seek", 0.0)) - dt
		if left <= 0.0:
			p.data["seek"] = SEEK_EVERY
			p.data["pick"] = _pick(p)
		else:
			p.data["seek"] = left
		var pv = p.data.get("pick", null)
		if pv != null and is_instance_valid(pv) and not (pv as Robot).dead:
			tgt = pv as Robot
	if tgt != null:
		p.steer_to(Projectile.chest(tgt), HOMING_RATE, dt)


## The nearest living robot ahead of the swallow (within the seek cone).
func _pick(p: Projectile) -> Robot:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or p.vel.length() < 0.5:
		return null
	var fwd: Vector3 = p.vel.normalized()
	var best: Robot = null
	var bd := SEEK_RANGE
	for r in lvl.robots_near(p.global_position, SEEK_RANGE):
		if not is_instance_valid(r) or r.dead or r.is_projectile:
			continue
		var to: Vector3 = Projectile.chest(r) - p.global_position
		var d: float = to.length()
		if d >= bd or d < 0.01 or fwd.angle_to(to) > SEEK_CONE:
			continue
		bd = d
		best = r
	return best


# ---------------------------------------------------------------- skill

func _flock_every() -> int:
	return FLOCK_EVERY_MASTERED if Skills.has_mastery(id) else FLOCK_EVERY


## 1.0 while the next attack is a Flock or Migration is up (every throw is special), else the
## Surge: kills toward Migration.
func skill_progress() -> float:
	if Skills.has_buff("Migration") or Skills.every(Skills.count(id, "throws") + 1, _flock_every()):
		return 1.0
	return (Skills.count(id, "kills") % MIGRATION_EVERY) / float(MIGRATION_EVERY)


func on_any_kill(_r: Robot, by: String) -> void:
	if by != id:
		return
	if Skills.every(Skills.count(id, "kills"), MIGRATION_EVERY):
		Skills.add_buff("Migration", MIGRATION_SECS, MIGRATION_MULTS, MIGRATION_COLOR)
		Audio.play("charge", Vector3.ZERO, -4.0)
		if Game.level != null and is_instance_valid(Game.level):
			Fx.burst(Game.level.player_eye() + Vector3.DOWN * 1.0, MIGRATION_COLOR, 1.6, 0.4)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, SKYLARK_MULTS, SKYLARK_COLOR)


## The 6th attack (4th with Skylark) is a Flock: the thrown swallow plus four fanned ±15° and
## ±30° from where the player faces now. With Migration up, any other throw adds one swallow.
## Each one locks onto a different robot (the nearest to the aim first) while there are enough.
func on_skill_throw(t: Thrower, shots: Array, target: Vector3) -> void:
	if shots.is_empty():
		return
	var first: Projectile = shots[0]
	var flock: bool = Skills.every(Skills.count(id, "throws"), _flock_every())
	var migration: bool = Skills.has_buff("Migration")
	if not flock and not migration:
		return
	var cands: Array = _candidates(first.global_position, target)
	var angles: Array = []
	if flock:
		angles = FLOCK_ANGLES
	else:
		angles = [MIGRATION_ANGLE if Skills.count(id, "throws") % 2 == 0 else -MIGRATION_ANGLE]
	var glow_col: Color = FLOCK_COLOR if flock else MIGRATION_COLOR
	first.data["skill"] = true
	if not cands.is_empty():
		first.data["target"] = cands[0]
	if flock:
		_glow(first, glow_col)
	var spd: float = first.vel.length()
	var pitch: float = asin(clampf(first.vel.y / maxf(spd, 0.01), -1.0, 1.0))
	var base: Vector3 = t.facing()
	for i in angles.size():
		var flat: Vector3 = base.rotated(Vector3.UP, deg_to_rad(float(angles[i])))
		var dir: Vector3 = flat * cos(pitch) + Vector3.UP * sin(pitch)
		var extra: Projectile = t.launch(self, first.global_position, dir * (spd / Skills.mult("projectile_speed")))
		extra.data["child"] = true
		extra.data["skill"] = true
		extra.damage_mult *= CHILD_DAMAGE
		if not cands.is_empty():
			extra.data["target"] = cands[(i + 1) % cands.size()]
		_glow(extra, glow_col)
	Audio.play("charge", first.global_position, -4.0)
	Fx.sparks(first.global_position, glow_col, 8, 3.0)


## Living robots within seek range of the hand, the nearest to the aim point first.
func _candidates(from: Vector3, aim: Vector3) -> Array:
	var out: Array = []
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return out
	for r in lvl.robots_near(from, SEEK_RANGE):
		if is_instance_valid(r) and not r.dead and not r.is_projectile:
			out.append(r)
	out.sort_custom(func(a, b): return a.global_position.distance_to(aim) < b.global_position.distance_to(aim))
	return out


func _glow(p: Projectile, col: Color) -> void:
	var g := Mk.glow(col, 2.0)
	for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = g
