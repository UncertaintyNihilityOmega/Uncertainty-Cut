extends WeaponDef
## GOLD UNIT (weapons). The starting throwable: fast, straight, sticks in
## whatever it hits. Every other weapon is measured against this one.
## Also the gold for the 3-LAYER SKILLS (v0.6, PLAN 3.2; the user's own design for the kunai):
##   Rhythm  every 5 hits   -> buff "Projectile Control" 20 s (homing: every projectile chases robots)
##   Surge   every 20 hits  -> buff "Ninja" 20 s (+20% move speed, +20% crit chance, +20% attack speed)
##   Mastery 200 kills      -> "Ninja" for good (Skills.add_mastery_buff in on_mastery)
## Counters live in Skills (never in the def: it is shared, and counts must survive levels in
## Islands). The engine adds "hits" BEFORE on_hit runs, and never for enemy projectiles.
## Buffs are global: they act on every weapon you throw while they last.

const CONTROL_EVERY := 5         # hits
const CONTROL_SECS := 20.0
const NINJA_EVERY := 20          # hits
const NINJA_SECS := 20.0
const NINJA_MULTS := {"move_speed": 1.2, "crit_chance": 0.2, "attack_speed": 1.2}
const CONTROL_COLOR := Color("7fd8ff")
const NINJA_COLOR := Color("a46bff")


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
	skill_name = "Projectile Control + Ninja"
	skill_text = "Every 5 hits: 20 s of Projectile Control, everything you throw homes in on robots. Every 20 hits: 20 s of Ninja, +20% move speed, crit chance and attack speed."
	mastery_kills = 200
	mastery_name = "Ninja"
	mastery_text = "Ninja stays on for good."


# ---------------------------------------------------------------- skill

## The purple ring shows the Surge (hits toward the next Ninja); once Ninja is mastered,
## the Rhythm (hits toward the next Projectile Control).
func skill_progress() -> float:
	var n := Skills.count(id, "hits")
	if Skills.has_mastery(id):
		return (n % CONTROL_EVERY) / float(CONTROL_EVERY)
	return (n % NINJA_EVERY) / float(NINJA_EVERY)


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot")
	if r == null or r.is_projectile:
		return   # hits on enemy bolts never count (the engine did not add one either)
	var n := Skills.count(id, "hits")
	if Skills.every(n, CONTROL_EVERY):
		Skills.add_buff("Projectile Control", CONTROL_SECS, {"homing": 2.0}, CONTROL_COLOR)
		Fx.sparks(h.pos, CONTROL_COLOR, 10, 3.0)
	if Skills.every(n, NINJA_EVERY) and not Skills.has_mastery(id):
		Skills.add_buff("Ninja", NINJA_SECS, NINJA_MULTS, NINJA_COLOR)
		Fx.burst(p.player_eye() + Vector3.DOWN * 1.2, NINJA_COLOR, 1.6, 0.4)
		Audio.play("charge", h.pos, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, NINJA_MULTS, NINJA_COLOR)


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
