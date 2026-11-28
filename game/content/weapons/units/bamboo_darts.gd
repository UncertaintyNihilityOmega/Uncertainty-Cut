extends WeaponDef
## Bamboo Darts: three short bamboo darts thrown in a tight fan. Each is light
## on its own, but at close range the whole fan lands on one robot, and at
## range it covers a small crowd.


func _init() -> void:
	id = "bamboo_darts"
	display_name = "Bamboo Darts"
	description = "Three feathered bamboo darts thrown in a fan. Deadly up close, and wide enough to catch robots standing side by side."
	unlock_level = 15
	category = "blade"
	speed = 42.0
	gravity = 2.0
	damage = 0.8
	knockback = 1.5
	cooldown = 0.32
	stick = true
	count = 3
	spread_deg = 4.0
	color = Color("c9d77a")
	trail_color = Color(0.8, 1.0, 0.55, 0.5)
	sound_throw = "throw_light"
	sound_hit = "stick"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var bamboo := Color("c9d77a")
	var joint := Color("7d9a3e")
	var feather := Color("7ee06a")
	# the bamboo tube, 0.3 m long, pointing along -Z
	root.add_child(Mk.cyl(0.018, 0.3, bamboo, Vector3.ZERO, Vector3(90, 0, 0), -1.0, 8, 0.0, 0.6))
	# a sharpened tip
	root.add_child(Mk.cone(0.018, 0.12, Color("e8e2a8"), Vector3(0, 0, -0.21), Vector3(-90, 0, 0), 8))
	# two darker joint rings, as on a real cane
	root.add_child(Mk.torus(0.016, 0.026, joint, Vector3(0, 0, -0.07), Vector3(90, 0, 0), 0.0, 0.7))
	root.add_child(Mk.torus(0.016, 0.026, joint, Vector3(0, 0, 0.09), Vector3(90, 0, 0), 0.0, 0.7))
	# green feather fletching: two crossed leaf fins at the tail
	root.add_child(Mk.prism(Vector3(0.07, 0.15, 0.01), feather, Vector3(0, 0.03, 0.2), Vector3(-90, 0, 0), 0.0, 0.6))
	root.add_child(Mk.prism(Vector3(0.07, 0.15, 0.01), feather, Vector3(0.03, 0, 0.2), Vector3(-90, 0, 90), 0.0, 0.6))
	return root
