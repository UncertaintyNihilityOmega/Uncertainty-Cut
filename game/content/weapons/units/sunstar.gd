extends WeaponDef
## Sun Star: a four-pointed brass-and-reed throwing star. The fastest thrower
## in the pack; it slices through one robot and sticks in the next.


func _init() -> void:
	id = "sunstar"
	display_name = "Sun Star"
	description = "The fastest throw in the pack: a four-pointed brass star that whirrs out every 0.17 seconds and slices clean through one robot to hit the next."
	unlock_level = 2
	category = "disc"
	speed = 46.0
	gravity = 1.5
	damage = 1.0
	knockback = 2.5
	cooldown = 0.17
	stick = true
	pierce = 1
	spin = 22.0
	spin_axis = Vector3.UP
	align_to_velocity = true
	hit_radius = 0.12
	color = Color("f2b33d")
	trail_color = Color(1.0, 0.82, 0.4, 0.6)
	sound_throw = "whirr"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	# four flat brass points around the hub, each with a reed inlay; the star lies in the XZ plane
	for k in 4:
		var pivot := Node3D.new()
		pivot.rotation_degrees = Vector3(0, k * 90.0, 0)
		pivot.add_child(Mk.prism(Vector3(0.09, 0.15, 0.018), color, Vector3(0, 0, -0.105), Vector3(-90, 0, 0), 0.0, 0.3, 0.8))
		pivot.add_child(Mk.box(Vector3(0.014, 0.012, 0.08), Color("5b7a4a"), Vector3(0, 0.01, -0.1), Vector3.ZERO, 0.0, 0.7, 0.0))
		root.add_child(pivot)
	# brass hub ring around a sun-amber centre
	root.add_child(Mk.torus(0.032, 0.066, Color("d9952a"), Vector3.ZERO, Vector3.ZERO, 0.0, 0.3, 0.85))
	var core := Mk.sphere(0.045, Color("ffb13b"), Vector3.ZERO, 12, 1.8)
	core.scale = Vector3(1.0, 0.5, 1.0)
	root.add_child(core)
	return root


func on_hit(_p: Projectile, h: Dictionary) -> void:
	Fx.sparks(h.pos, color, 5, 3.5)
