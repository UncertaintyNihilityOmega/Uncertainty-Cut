extends Robot
## GOLD UNIT (enemies). The Sprocket Scout: a light walker made from salvaged
## irrigation parts. Walks up and swipes. Head (glowing visor) is a weak spot.


func _init() -> void:
	id = "scout"
	display_name = "Sprocket Scout"
	description = "Light walker. Comes straight at you and swipes. Aim for the visor."
	min_level = 1
	threat = 1.0
	max_hp = 3.0
	speed = 1.7
	mass = 1.0
	attack_range = 1.7
	attack_windup = 0.9
	accent = Color("ff8a3d")


func build() -> void:
	var shell := Color("e6dcc3")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	# hips and torso
	part(Mk.box(Vector3(0.42, 0.18, 0.28), joint, Vector3(0, 0.82, 0), Vector3.ZERO, 0.0, 0.5, 0.6))
	var torso := part(Mk.box(Vector3(0.5, 0.52, 0.34), shell, Vector3(0, 1.17, 0), Vector3.ZERO, 0.0, 0.6, 0.2))
	part(Mk.box(Vector3(0.52, 0.1, 0.36), rust, Vector3(0, 1.4, 0), Vector3.ZERO, 0.0, 0.7, 0.3))
	# head with visor (weak spot)
	part(Mk.box(Vector3(0.34, 0.26, 0.3), shell, Vector3(0, 1.6, 0), Vector3.ZERO, 0.0, 0.6, 0.2), null, true)
	part(Mk.box(Vector3(0.28, 0.07, 0.04), accent, Vector3(0, 1.62, -0.16), Vector3.ZERO, 3.0), null, true)
	part(Mk.cyl(0.015, 0.22, joint, Vector3(0.1, 1.83, 0), Vector3.ZERO, -1.0, 6))
	part(Mk.sphere(0.035, accent, Vector3(0.1, 1.95, 0), 8, 2.0))
	# little solar panel backpack
	part(Mk.box(Vector3(0.44, 0.3, 0.03), Color("2d5d8a"), Vector3(0, 1.25, 0.2), Vector3(15, 0, 0), 0.2, 0.2, 0.6))
	# legs
	for side in [-1.0, 1.0]:
		var leg := limb("leg_l" if side < 0 else "leg_r", Vector3(side * 0.13, 0.8, 0))
		part(Mk.box(Vector3(0.12, 0.42, 0.12), joint, Vector3(0, -0.2, 0), Vector3.ZERO, 0.0, 0.5, 0.6), leg)
		part(Mk.box(Vector3(0.14, 0.36, 0.14), shell, Vector3(0, -0.58, 0), Vector3.ZERO, 0.0, 0.6, 0.2), leg)
		part(Mk.box(Vector3(0.16, 0.06, 0.24), rust, Vector3(0, -0.78, -0.03)), leg)
	# arms with blunt claws
	for side in [-1.0, 1.0]:
		var arm := limb("arm_l" if side < 0 else "arm_r", Vector3(side * 0.32, 1.36, 0))
		part(Mk.box(Vector3(0.1, 0.4, 0.1), joint, Vector3(0, -0.2, 0), Vector3.ZERO, 0.0, 0.5, 0.6), arm)
		part(Mk.box(Vector3(0.14, 0.16, 0.14), rust, Vector3(0, -0.46, 0)), arm)
	torso.name = "Torso"
