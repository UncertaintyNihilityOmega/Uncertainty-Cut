extends Robot
## Compost Brute. A slow, heavy compost-bin robot that lumbers up and slams with
## both shovel hands. The chest plate is armoured; the glowing exhaust vent on
## top of its lid is the weak spot (lobbed arcs and headshots).

var _chest: MeshInstance3D
var _rusted := false
var _step_sign := 1.0


func _init() -> void:
	id = "brute"
	display_name = "Compost Brute"
	description = "Slow armoured bin-bot with a big slam. Skip the chest plate and hit the glowing vent on its lid."
	min_level = 5
	threat = 2.6
	max_hp = 8.0
	speed = 1.0
	mass = 3.0
	attack_range = 2.0
	attack_windup = 1.1
	attack_cooldown = 2.0
	scale_factor = 1.25
	accent = Color("ff6b3d")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	# legs: thick pistons with flat feet
	part(Mk.box(Vector3(0.72, 0.2, 0.5), joint, Vector3(0, 0.72, 0), Vector3.ZERO, 0.0, 0.5, 0.6))
	for side in [-1.0, 1.0]:
		var leg := limb("leg_l" if side < 0 else "leg_r", Vector3(side * 0.27, 0.68, 0))
		part(Mk.box(Vector3(0.28, 0.42, 0.3), joint, Vector3(0, -0.22, 0), Vector3.ZERO, 0.0, 0.5, 0.6), leg)
		part(Mk.box(Vector3(0.34, 0.12, 0.5), rust, Vector3(0, -0.6, -0.06), Vector3.ZERO, 0.0, 0.7, 0.3), leg)
	# barrel torso with two rusty bands
	var barrel := part(Mk.cyl(0.46, 0.85, teal, Vector3(0, 1.15, 0), Vector3.ZERO, -1.0, 14, 0.0, 0.7, 0.2))
	barrel.name = "Barrel"
	part(Mk.torus(0.44, 0.5, rust, Vector3(0, 0.86, 0), Vector3.ZERO, 0.0, 0.7, 0.3))
	part(Mk.torus(0.44, 0.5, rust, Vector3(0, 1.45, 0), Vector3.ZERO, 0.0, 0.7, 0.3))
	# armoured chest plate (armor 3); sits above the belly so low throws hit the barrel
	_chest = part(Mk.box(Vector3(0.5, 0.34, 0.06), joint, Vector3(0, 1.32, -0.47), Vector3.ZERO, 0.0, 0.4, 0.8), null, false, 3.0)
	# lid head, glowing eye slit, exhaust vent (weak spot) and a stack
	part(Mk.cyl(0.34, 0.16, shell, Vector3(0, 1.67, 0), Vector3.ZERO, -1.0, 14, 0.0, 0.6, 0.2))
	part(Mk.box(Vector3(0.3, 0.06, 0.04), accent, Vector3(0, 1.68, -0.33), Vector3.ZERO, 3.0))
	part(Mk.cyl(0.15, 0.12, accent, Vector3(0, 1.8, 0.02), Vector3.ZERO, 0.1, 10, 1.8), null, true)
	part(Mk.cyl(0.06, 0.24, joint, Vector3(0.2, 1.86, 0.15), Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6))
	# arms: shoulder, forearm, shovel hand
	for side in [-1.0, 1.0]:
		var arm := limb("arm_l" if side < 0 else "arm_r", Vector3(side * 0.6, 1.4, 0))
		part(Mk.sphere(0.14, joint, Vector3.ZERO, 8, 0.0, 0.5, 0.6), arm)
		part(Mk.box(Vector3(0.18, 0.55, 0.18), joint, Vector3(0, -0.3, 0), Vector3.ZERO, 0.0, 0.5, 0.6), arm)
		part(Mk.box(Vector3(0.32, 0.1, 0.36), rust, Vector3(0, -0.64, -0.08), Vector3(-15, 0, 0), 0.0, 0.7, 0.3), arm)


func think(dt: float) -> Vector3:
	var v := super.think(dt)
	if state == "walk":  # each footfall gives a small thump of camera shake when it is close
		var s := signf(sin(_walk_phase))
		if s != _step_sign and s != 0.0:
			_step_sign = s
			if global_position.distance_to(level.player_feet()) < 10.0:
				Fx.shake(0.05)
	return v


func attack_player() -> void:
	# the slam: both arms crash forward, the ground sparks
	for n in ["arm_l", "arm_r"]:
		if limbs.has(n):
			limbs[n].rotation.x = 1.3
	var fwd := -global_transform.basis.z
	Fx.sparks(global_position + fwd * 1.3 + Vector3.UP * 0.1, accent, 12, 4.0)
	Audio.play("metal_heavy", global_position)
	if level and _player_in_reach(0.9):  # on foot you can step back out of reach
		level.hurt_player(damage, self)


func on_hit(_h: Dictionary) -> void:
	# loosened plates: below half hp the chest plate rusts (cosmetic)
	if not _rusted and hp < max_hp * 0.5 and is_instance_valid(_chest):
		_rusted = true
		_chest.material_overlay = Mk.glow(Color(0.7, 0.3, 0.1, 0.55), 0.3)


func set_overlay(m: Material) -> void:
	super.set_overlay(m)
	if _rusted and m == null and is_instance_valid(_chest):
		_chest.material_overlay = Mk.glow(Color(0.7, 0.3, 0.1, 0.55), 0.3)


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * 2.2, accent, 1.0, 0.3)
