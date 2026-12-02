extends WeaponDef
## Leafrang: a curved leaf boomerang. Flies straight out about 15 m, swings round and
## comes back to the thrower on the mirrored side: thrown N degrees right of where
## the player looks, it comes home from N degrees left (straight out = straight back).
## It can hit every robot again on the way home.

const OUT_TIME := 0.55        # seconds (or OUT_DIST metres) before it turns back
const OUT_DIST := 15.0
const OVERSHOOT := 3.0        # metres it keeps going while it swings round
const MIRROR_AT := 0.75       # the return path passes the mirror point at this share of the outward distance
const RETURN_SPEED := 24.0    # m/s along the return path
const CATCH_DIST := 1.2
## Skill "Leaf Dance" (counter: throws). Every 3rd throw 3 leafrangs, every 6th 6 all round, every 12th a spinning line.
const FAN_ANGLE := 60.0       # degrees between the blades of the 3rd and 6th throw
const SPIN_TIME := 1.2        # seconds the line of blades turns
const SPIN_TURNS := 3.0
const SPIN_SPACING := 0.8     # metres between the six blades on the line (-2.0 .. +2.0)
const SPIN_RESET := SPIN_TIME / SPIN_TURNS / 3.0   # seconds per 120 degrees of the spin: the blades may hit a robot again
const SKILL_GLOW := Color("a46bff")
## Surge "Tailwind": every 30 hits, 20 s of +20% move speed and projectile speed (the return pass counts hits again).
const TAIL_EVERY := 30
const TAIL_SECS := 20.0
const TAIL_COLOR := Color("7ee06a")
const MASTERY_TURNS := 5.0    # Evergreen: the 12th-attack line spins 5 times instead of 3


func _init() -> void:
	id = "leafrang"
	display_name = "Leafrang"
	description = "A curved leaf boomerang that flies out, swings round and comes back to you. Robots in its path are hit going and coming."
	effects = ["Boomerang: flies out up to %d m, then comes back to you" % OUT_DIST, "Comes home on the mirrored side: thrown 15° right, it returns from 15° left", "Hits every robot again on the way back"]
	sharp = 1
	unlock_level = 4
	category = "special"
	speed = 30.0
	gravity = 0.0
	damage = 1.6                 # 3.6 dps on one pass, 7.1 if both passes land (1.22x kunai)
	knockback = 3.0
	cooldown = 0.45
	lifetime = 4.0
	stick = false
	pierce = 99
	spin = 18.0
	spin_axis = Vector3.UP
	align_to_velocity = false
	hit_radius = 0.2
	color = Color("7fbf5a")
	trail_color = Color(0.7, 1.0, 0.55, 0.55)
	sound_throw = "whirr"
	skill_name = "Leaf Dance + Tailwind"
	skill_text = "Every 3rd/6th/12th attack: 3 blades, 6 blades, a spinning line. Every 30 hits: 20 s of Tailwind, +20% move speed and projectile speed."
	mastery_kills = 200
	mastery_name = "Evergreen"
	mastery_text = "+10% move speed and weapon size; the 12th-attack line spins 5 times."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	# two leaf-shaped wings in a V, flat in the XZ plane, joined at a brass elbow
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0, 0.1)
		pivot.rotation_degrees = Vector3(0, side * 38.0, 0)
		pivot.add_child(Mk.prism(Vector3(0.11, 0.4, 0.02), color, Vector3(0, 0, -0.2), Vector3(-90, 0, 0), 0.0, 0.6, 0.0))
		pivot.add_child(Mk.box(Vector3(0.012, 0.012, 0.34), Color("3f7a3a"), Vector3(0, 0.011, -0.2), Vector3.ZERO, 0.0, 0.7, 0.0))
		root.add_child(pivot)
	root.add_child(Mk.cyl(0.045, 0.035, Color("f2b33d"), Vector3(0, 0, 0.1), Vector3.ZERO, -1.0, 12, 0.0, 0.3, 0.85))
	root.add_child(Mk.torus(0.05, 0.075, Color("d9952a"), Vector3(0, 0, 0.1), Vector3.ZERO, 0.0, 0.35, 0.8))
	return root


func on_throw(p: Projectile) -> void:
	p.data["back"] = false
	# 'centre' = where the player looks, flattened; the signed angle of the throw from it
	var fwd := Vector3(p.vel.x, 0.0, p.vel.z)
	var cam := p.get_viewport().get_camera_3d() if p.is_inside_tree() else null
	if cam:
		var f := -cam.global_basis.z
		f.y = 0.0
		if f.length() > 0.01:
			fwd = f
	if fwd.length() < 0.01:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var dir := Vector3(p.vel.x, 0.0, p.vel.z)
	p.data["fwd"] = fwd
	p.data["angle"] = fwd.signed_angle_to(dir.normalized(), Vector3.UP) if dir.length() > 0.01 else 0.0


func on_tick(p: Projectile, dt: float) -> void:
	if p.data.get("spin", false):
		_spin_tick(p, dt)
		return
	if not p.data.get("back", false):
		if p.age > OUT_TIME or p.global_position.distance_to(p.origin) > OUT_DIST:
			_turn_back(p)
		return
	var eye: Vector3 = p.player_eye()
	if p.global_position.distance_to(eye) < CATCH_DIST or float(p.data["t"]) >= 1.0:
		Fx.sparks(p.global_position, color, 4, 2.0)
		Audio.play("click", p.global_position, -6.0)
		p.finish()
		return
	# follow a cubic Bezier: turn point -> overshoot -> mirror point -> the player's eye (live)
	p.data["t"] = minf(1.0, float(p.data["t"]) + dt / float(p.data["dur"]))
	var target := bezier(p.data["b0"], p.data["b1"], p.data["b2"], eye, ease_t(float(p.data["t"])))
	p.vel = (target - p.global_position) / maxf(dt, 0.0001)


## Eases in and out a little so the swing reads as a throw-and-catch.
static func ease_t(t: float) -> float:
	return lerpf(t, t * t * (3.0 - 2.0 * t), 0.35)


static func bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t


## The point the return path swings through: same distance from the player, mirrored angle.
static func mirror_point(eye: Vector3, fwd: Vector3, angle: float, turn_at: Vector3) -> Vector3:
	var flat := Vector3(turn_at.x - eye.x, 0.0, turn_at.z - eye.z)
	var m := eye + fwd.rotated(Vector3.UP, -angle) * flat.length() * MIRROR_AT
	m.y = lerpf(turn_at.y, eye.y, 0.3)
	return m


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("spin", false):
		p._exclude.append(res.rid)       # the spinning line slips through leaves and railings
		return true
	if not p.data.get("back", false):
		_turn_back(p)
	# on the way home it slips through leaves and railings instead of getting stuck
	p._exclude.append(res.rid)
	return true


func _turn_back(p: Projectile) -> void:
	if p.data.get("back", false):
		return
	p.data["back"] = true
	p.reset_hits()
	var eye: Vector3 = p.player_eye()
	var out := p.vel.normalized() if p.vel.length() > 0.1 else Vector3(p.data["fwd"])
	var b0 := p.global_position
	var b1 := b0 + out * OVERSHOOT
	var b2 := mirror_point(eye, p.data["fwd"], float(p.data["angle"]), b0)
	p.data["b0"] = b0
	p.data["b1"] = b1
	p.data["b2"] = b2
	p.data["t"] = 0.0
	var length := b0.distance_to(b1) + b1.distance_to(b2) + b2.distance_to(eye)
	p.data["dur"] = maxf(0.3, length / RETURN_SPEED)
	Audio.play("whoosh_big", p.global_position, -10.0)


# ---------------------------------------------------------------- skill

## Purple ring (BRIEF "Ring"): the Surge (hits toward Tailwind); full when the next attack is a Leaf Dance (every 3rd).
func skill_progress() -> float:
	if Skills.count(id, "throws") % 3 == 2:
		return 1.0
	return (Skills.count(id, "hits") % TAIL_EVERY) / float(TAIL_EVERY)


func on_hit(_p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot")
	if r == null or r.is_projectile:
		return   # hits on enemy bolts never count
	if Skills.every(Skills.count(id, "hits"), TAIL_EVERY):
		Skills.add_buff("Tailwind", TAIL_SECS, {"move_speed": 1.2, "projectile_speed": 1.2}, TAIL_COLOR)
		Audio.play("charge", h.pos, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"move_speed": 1.1, "weapon_size": 1.1}, TAIL_COLOR)


func on_skill_throw(t: Thrower, shots: Array, _target: Vector3) -> void:
	if shots.is_empty():
		return
	var n := Skills.count(id, "throws")
	var kind := 0
	if Skills.every(n, 12):
		kind = 3
	elif Skills.every(n, 6):
		kind = 2
	elif Skills.every(n, 3):
		kind = 1
	if kind == 0:
		return
	var main: Projectile = shots[0]
	var fwd := t.facing()                    # where the player faces NOW
	var spd := Vector2(main.vel.x, main.vel.z).length()   # flat speed; the aimed climb or drop is kept
	var rise := Vector3.UP * main.vel.y
	var from := main.global_position
	# the thrown leafrang itself becomes the blade that goes where the player faces
	main.vel = fwd * spd + rise
	main.data["fwd"] = fwd
	main.data["angle"] = 0.0
	var blades: Array[Projectile] = [main]
	var degs: Array[float] = []
	match kind:
		1:
			degs = [FAN_ANGLE, -FAN_ANGLE]
		2:
			degs = [FAN_ANGLE, FAN_ANGLE * 2.0, FAN_ANGLE * 3.0, FAN_ANGLE * 4.0, FAN_ANGLE * 5.0]
		3:
			degs = [0.0, 0.0, 0.0, 0.0, 0.0]
	for d in degs:
		var p := t.launch(self, from, fwd.rotated(Vector3.UP, deg_to_rad(d)) * spd + rise)
		p.data["child"] = true
		p.data["skill"] = true
		blades.append(p)
	main.data["skill"] = true
	for p in blades:
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	if kind == 3:
		var right := fwd.cross(Vector3.UP).normalized()
		var y := t.level.player.global_position.y + 1.0
		for k in blades.size():
			var p: Projectile = blades[k]
			p.data["spin"] = true
			p.data["st"] = 0.0
			p.data["turns"] = MASTERY_TURNS if Skills.has_mastery(id) else SPIN_TURNS
			p.data["next_reset"] = SPIN_TIME / float(p.data["turns"]) / 3.0
			p.data["off"] = (k - (blades.size() - 1) * 0.5) * SPIN_SPACING
			p.data["right"] = right
			p.data["y"] = y
			p.vel = Vector3.ZERO
			p.global_position = _spin_spot(p, 0.0)
	Audio.play("charge", from, -4.0)


## Where blade p stands after st seconds of the spin: on the line through the player, turned round.
func _spin_spot(p: Projectile, st: float) -> Vector3:
	var centre: Vector3 = p.player_eye()
	centre.y = float(p.data["y"])
	var turn := TAU * float(p.data.get("turns", SPIN_TURNS)) * st / SPIN_TIME
	return centre + (Vector3(p.data["right"]) * float(p.data["off"])).rotated(Vector3.UP, turn)


func _spin_tick(p: Projectile, dt: float) -> void:
	var st := float(p.data["st"]) + dt
	p.data["st"] = st
	if st >= SPIN_TIME:
		Fx.sparks(p.global_position, SKILL_GLOW, 5, 2.5)
		p.finish()
		return
	if st >= float(p.data["next_reset"]):
		p.data["next_reset"] = float(p.data["next_reset"]) + SPIN_TIME / float(p.data["turns"]) / 3.0
		p.reset_hits()
	# the engine sweeps p from where it is along vel: steer it onto the turning line
	p.vel = (_spin_spot(p, st) - p.global_position) / maxf(dt, 0.0001)


## The direction line draws the real out-and-back loop: straight out, the swing round, home on the mirrored side.
func aim_path(start: Vector3, target: Vector3, _spd: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.thrower == null:
		return super.aim_path(start, target, _spd)
	var dir := target - start
	if dir.length() < 0.01:
		return out
	dir = dir.normalized()
	var fwd: Vector3 = lvl.thrower.facing()
	var flat := Vector3(dir.x, 0.0, dir.z)
	var angle := fwd.signed_angle_to(flat.normalized(), Vector3.UP) if flat.length() > 0.01 else 0.0
	var eye: Vector3 = lvl.player_eye()
	var b0 := start + dir * OUT_DIST
	var b1 := b0 + dir * OVERSHOOT
	var b2 := mirror_point(eye, fwd, angle, b0)
	for i in 9:
		out.append(start + dir * OUT_DIST * i / 8.0)
	for i in range(1, 25):
		out.append(bezier(b0, b1, b2, eye, ease_t(i / 24.0)))
	return out
