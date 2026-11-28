extends WeaponDef
## Leafrang: a curved leaf boomerang. Flies out about 14 m, swings round and
## comes back to the thrower, able to hit every robot again on the way home.

const OUT_TIME := 0.5         # seconds (or OUT_DIST metres) before it turns back; the U-turn adds ~1.5 m
const OUT_DIST := 15.0
const CURVE_FROM := 0.3       # the sideways bend starts late so aimed throws still land
const CURVE_RATE := 1.2       # rad/s around UP during the late outward flight
const CATCH_DIST := 1.2


func _init() -> void:
	id = "leafrang"
	display_name = "Leafrang"
	description = "A curved leaf boomerang that flies out, swings round and comes back to you. Robots in its path are hit going and coming."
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
	p.data["back_t"] = 0.0


func on_tick(p: Projectile, dt: float) -> void:
	if not p.data.get("back", false):
		if p.age > CURVE_FROM:
			p.vel = p.vel.rotated(Vector3.UP, CURVE_RATE * dt)
		if p.age > OUT_TIME or p.global_position.distance_to(p.origin) > OUT_DIST:
			_turn_back(p)
		return
	var eye: Vector3 = p.player_eye()
	var dist: float = p.global_position.distance_to(eye)
	if dist < CATCH_DIST:
		Fx.sparks(p.global_position, color, 4, 2.0)
		Audio.play("click", p.global_position, -6.0)
		p.finish()
		return
	# swing round slowly, speed up on the straight, then ease in and turn sharper near the player
	p.data["back_t"] = float(p.data.get("back_t", 0.0)) + dt
	var spd: float = minf(12.0 + float(p.data["back_t"]) * 40.0, 28.0)
	spd = minf(spd, 8.0 + dist * 3.0)
	var rate: float = 10.0 + 14.0 * (1.0 - clampf(dist / 6.0, 0.0, 1.0))
	p.vel = p.vel.normalized() * spd
	p.steer_to(eye, rate, dt)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("back", false):
		p.vel = p.vel.bounce(res.normal)
	else:
		_turn_back(p)
		p.vel = p.vel.bounce(res.normal)
	return true


func _turn_back(p: Projectile) -> void:
	if p.data.get("back", false):
		return
	p.data["back"] = true
	p.data["back_t"] = 0.0
	p.reset_hits()
	Audio.play("whoosh_big", p.global_position, -10.0)
