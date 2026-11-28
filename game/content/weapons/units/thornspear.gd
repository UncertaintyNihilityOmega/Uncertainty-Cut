extends WeaponDef
## Thorn Javelin: a long reed shaft with a barbed thorn tip. Heavy and fast,
## it skewers through up to three robots in a line and pins each one to the
## spot for a moment, so a whole row stands still while you pick them off.

const PIN_SECONDS := 1.2      # root duration, under the 2 s cap
const BOSS_PIN_SECONDS := 0.6 # bosses are pinned for half as long, so 0.62 s throws cannot hold one forever


func _init() -> void:
	id = "thornspear"
	display_name = "Thorn Javelin"
	description = "A long thorn-tipped javelin that skewers through robots in a line and pins each one in place, so they stand still while you finish them."
	effects = ["Pins every robot it hits in place for %.1f s (bosses %.1f s)" % [PIN_SECONDS, BOSS_PIN_SECONDS]]
	unlock_level = 10
	category = "blade"
	speed = 44.0
	gravity = 4.0
	damage = 3.0
	knockback = 6.0
	cooldown = 0.62
	pierce = 2
	stick = true
	align_to_velocity = true
	color = Color("8fbf6a")
	trail_color = Color(0.7, 1.0, 0.5, 0.55)
	sound_throw = "throw_heavy"
	sound_hit = "stick"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var reed := Color("8fbf6a")
	var thorn := Color("d9c58a")
	var gold := Color("f2b33d")
	# long reed shaft, 0.7 m, with a darker node mark near the middle
	root.add_child(Mk.cyl(0.014, 0.7, reed, Vector3(0, 0, 0.05), Vector3(90, 0, 0), -1.0, 8))
	root.add_child(Mk.torus(0.012, 0.024, Color("5b7a4a"), Vector3(0, 0, 0.12), Vector3(90, 0, 0), 0.0, 0.7))
	# thorn tip: a long cone, then two small barbs folded back along its sides
	root.add_child(Mk.cone(0.03, 0.22, thorn, Vector3(0, 0, -0.41), Vector3(-90, 0, 0), 8))
	root.add_child(Mk.prism(Vector3(0.05, 0.09, 0.014), thorn, Vector3(0.035, 0, -0.33), Vector3(90, 0, 0), 0.0, 0.5))
	root.add_child(Mk.prism(Vector3(0.05, 0.09, 0.014), thorn, Vector3(-0.035, 0, -0.33), Vector3(90, 0, 0), 0.0, 0.5))
	# brass binding where the tip meets the shaft
	root.add_child(Mk.torus(0.014, 0.034, gold, Vector3(0, 0, -0.29), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	# two leaf fletchings at the back
	root.add_child(Mk.prism(Vector3(0.08, 0.16, 0.012), Color("7ee06a"), Vector3(0.04, 0, 0.32), Vector3(-90, 0, 0), 0.0, 0.6))
	root.add_child(Mk.prism(Vector3(0.08, 0.16, 0.012), Color("7ee06a"), Vector3(0, 0.04, 0.32), Vector3(-90, 0, 90), 0.0, 0.6))
	return root


func on_hit(_p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.robot
	if is_instance_valid(r) and not r.dead:
		r.add_status("root", BOSS_PIN_SECONDS if r.boss else PIN_SECONDS)
		Fx.sparks(h.pos, Color("9fd36a"), 6, 3.0)
