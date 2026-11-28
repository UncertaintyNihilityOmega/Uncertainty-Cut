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
