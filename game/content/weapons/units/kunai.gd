extends WeaponDef
## GOLD UNIT (weapons). The starting throwable: fast, straight, sticks in
## whatever it hits. Every other weapon is measured against this one.


func _init() -> void:
	id = "kunai"
	display_name = "Reed Kunai"
	description = "A leaf-shaped blade of pressed reed-steel. Flies straight, bites deep and stays where it lands."
	unlock_level = 1
	category = "blade"
	speed = 40.0
	gravity = 2.5
	damage = 1.5
	knockback = 4.0
	cooldown = 0.26
	stick = true
	color = Color("cfe3d4")
	trail_color = Color(0.85, 1.0, 0.9, 0.6)
	sound_throw = "throw_light"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	# leaf blade: two flattened prisms back to back, tip toward -Z
	var blade := Mk.prism(Vector3(0.11, 0.34, 0.02), color, Vector3(0, 0, -0.2), Vector3(-90, 0, 0), 0.0, 0.25, 0.7)
	root.add_child(blade)
	var vein := Mk.box(Vector3(0.012, 0.024, 0.3), Color("7fae8a"), Vector3(0, 0, -0.17), Vector3.ZERO, 0.0, 0.4, 0.5)
	root.add_child(vein)
	# guard ring and wrapped handle
	root.add_child(Mk.torus(0.018, 0.04, Color("f2b33d"), Vector3(0, 0, -0.02), Vector3(90, 0, 0), 0.4, 0.3, 0.8))
	root.add_child(Mk.cyl(0.022, 0.2, Color("5b7a4a"), Vector3(0, 0, 0.09), Vector3(90, 0, 0), -1.0, 8))
	root.add_child(Mk.torus(0.022, 0.045, Color("f2b33d"), Vector3(0, 0, 0.21), Vector3(90, 0, 0), 0.4, 0.3, 0.8))
	return root
