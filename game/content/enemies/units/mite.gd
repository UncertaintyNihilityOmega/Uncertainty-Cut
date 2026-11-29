extends Robot
## Seed Mite. A palm-sized orchard seed-collector with six wiry legs and a jar of
## stolen seeds on its back. Arrives in swarms, zigzags so a lone throw misses,
## then rears up and bites. One hit anywhere on the glowing head pops it.

const LEG_ROWS := [-0.16, 0.0, 0.17]   # z of the three leg pairs

var _mite_legs: Array[Node3D] = []
var _leg_side: Array[float] = []
var _leg_group: Array[int] = []         # tripod gait: legs of one group move together
var _zig := 0.0                         # per-mite phase so a swarm does not zigzag in step
var _rear := 0.0                        # windup progress 0..1 (the mite rears up)


func _init() -> void:
	id = "mite"
	display_name = "Seed Mite"
	description = "Tiny and quick, and they come in swarms. One hit on the glowing head pops a mite."
	min_level = 11
	threat = 0.5
	max_hp = 1.0
	speed = 3.2
	mass = 0.5
	attack_range = 0.9
	attack_windup = 0.6
	attack_cooldown = 1.8
	scale_factor = 0.55
	accent = Color("ff8ad8")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	_zig = float(get_instance_id() % 628) / 100.0
	# seed-shaped abdomen with a rust cap and a jar of stolen seeds
	var abd := part(Mk.sphere(0.3, shell, Vector3(0, 0.5, 0.2), 12, 0.0, 0.6, 0.2))
	abd.scale = Vector3(0.95, 0.8, 1.25)
	abd.name = "Abdomen"
	part(Mk.sphere(0.22, rust, Vector3(0, 0.58, 0.38), 10, 0.0, 0.7, 0.3))
	part(Mk.cyl(0.11, 0.2, teal, Vector3(0, 0.82, 0.12), Vector3.ZERO, -1.0, 10, 0.3, 0.2, 0.1))
	# thorax
	part(Mk.box(Vector3(0.26, 0.2, 0.26), joint, Vector3(0, 0.46, -0.12), Vector3.ZERO, 0.0, 0.5, 0.6))
	# big head with two glowing eyes (the whole head is the weak spot)
	var head := part(Mk.sphere(0.2, shell, Vector3(0, 0.52, -0.36), 12, 0.0, 0.6, 0.2), null, true)
	head.name = "Head"
	for side in [-1.0, 1.0]:
		part(Mk.sphere(0.065, accent, Vector3(side * 0.1, 0.57, -0.52), 8, 2.2), null, true)
		part(Mk.cyl(0.012, 0.22, joint, Vector3(side * 0.07, 0.8, -0.4), Vector3(-20, 0, side * 14), -1.0, 6))
	# six legs: two bent segments each, three pairs
	var i := 0
	for z in LEG_ROWS:
		for side in [-1.0, 1.0]:
			var leg := limb("mleg%d" % i, Vector3(side * 0.16, 0.42, z))
			part(Mk.box(Vector3(0.04, 0.24, 0.04), joint, Vector3(side * 0.098, -0.069, 0), Vector3(0, 0, side * 55), 0.0, 0.5, 0.6), leg)
			part(Mk.box(Vector3(0.035, 0.3, 0.035), rust, Vector3(side * 0.236, -0.283, 0), Vector3(0, 0, side * 15)), leg)
			_mite_legs.append(leg)
			_leg_side.append(side)
			_leg_group.append((i + (1 if side > 0.0 else 0)) % 2)
			i += 1


func think(dt: float) -> Vector3:
	var v := super.think(dt)
	if state == "walk" and v.length() > 0.01:
		# skitter: a side sine on top of the straight run
		var side := Vector3(-v.z, 0.0, v.x).normalized()
		v += side * sin(age * 7.0 + _zig) * speed * 0.55 * speed_mult()
	# tripod gait with fast tiny strokes
	var moving := state == "walk"
	for k in _mite_legs.size():
		var leg := _mite_legs[k]
		var ph := _walk_phase + (PI if _leg_group[k] == 1 else 0.0)
		var swing := sin(ph) * 0.4 if moving else 0.0
		var lift := maxf(cos(ph), 0.0) * 0.22 * _leg_side[k] if moving else 0.0
		leg.rotation.y = lerpf(leg.rotation.y, swing, clampf(20.0 * dt, 0.0, 1.0))
		leg.rotation.z = lerpf(leg.rotation.z, lift, clampf(20.0 * dt, 0.0, 1.0))
	# rear up while winding up the bite, then settle
	if state != "windup":
		_rear = 0.0
	body_root.rotation.x = lerpf(body_root.rotation.x, 0.55 * _rear, clampf(14.0 * dt, 0.0, 1.0))
	return v


func telegraph(progress: float) -> void:
	_rear = progress
	super.telegraph(progress)


func attack_player() -> void:
	Fx.sparks(global_position + -global_transform.basis.z * 0.5 + Vector3.UP * 0.3, accent, 6, 3.0)
	Audio.play("beep", global_position, -4.0)
	if level and _player_in_reach(0.9):  # on foot you can step back out of reach
		level.hurt_player(damage, self)


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * 0.3, accent, 0.5, 0.25)
