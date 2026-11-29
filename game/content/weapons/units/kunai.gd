extends WeaponDef
## GOLD UNIT (weapons). The starting throwable: fast, straight, sticks in
## whatever it hits. Every other weapon is measured against this one.
## Also the gold for SKILLS (v0.6): counters live in Skills (never in the def, it is
## shared and the count must survive levels in Islands), skill_progress() fills the
## purple HUD ring, on_skill_throw() changes the shots of a charged throw.

const STREAK := 5            # hits in a row that charge the next kunai
const SKILL_GLOW := Color("a46bff")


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
	skill_name = "Clean Streak"
	skill_text = "Land 5 hits in a row without a miss: the next kunai pierces every robot in its line for double damage."


# ---------------------------------------------------------------- skill

func skill_progress() -> float:
	return minf(1.0, Skills.count(id, "streak") / float(STREAK))


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if Skills.count(id, "streak") < STREAK:
		return
	Skills.put(id, "streak", 0)
	for p in shots:
		p.data["streak_shot"] = true
		p.pierce_left = 99
		p.damage_mult *= 2.0
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
		Fx.sparks(p.global_position, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)


## A robot hit adds one to the streak (once per kunai; the charged shot does not count).
func on_hit(p: Projectile, _h: Dictionary) -> void:
	if p.data.get("streak_shot", false) or p.data.get("counted", false):
		return
	p.data["counted"] = true
	Skills.put(id, "streak", mini(STREAK, Skills.count(id, "streak") + 1))


## A kunai that lands without hitting a robot breaks the streak.
func on_world_hit(p: Projectile, _res: Dictionary) -> bool:
	_missed(p)
	return false


func on_expire(p: Projectile) -> void:
	_missed(p)


func _missed(p: Projectile) -> void:
	if p.hit_robots.is_empty() and not p.data.get("streak_shot", false) and not p.data.get("missed", false):
		p.data["missed"] = true
		Skills.put(id, "streak", 0)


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
