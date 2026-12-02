extends WeaponDef
## Bamboo Darts: three short bamboo darts thrown in a tight fan. Each is light
## on its own, but at close range the whole fan lands on one robot, and at
## range it covers a small crowd.

const VOLLEY_EVERY := 4       # every Nth attack is a volley
const MASTERY_EVERY := 3      # Mastery "Hawk Eye": every 3rd attack
## Surge "Bamboo Grove": every 40 hits, 20 s in which a normal throw fires 5 darts (same step) instead of 3.
const GROVE_EVERY := 40
const GROVE_SECS := 20.0
const GROVE_DARTS := 5
const GROVE_COLOR := Color("c9d77a")
const VOLLEY_DARTS := 7
const VOLLEY_FAN_DEG := 40.0  # edge to edge
const SKILL_GLOW := Color("a46bff")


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
	skill_name = "Volley + Bamboo Grove"
	skill_text = "Every 4th attack: 7 darts in a wide 40 degree fan. Every 40 hits: 20 s of Bamboo Grove, every throw fires 5 darts instead of 3."
	mastery_kills = 200
	mastery_name = "Hawk Eye"
	mastery_text = "+10% crit, +20% poison damage (not poisoning itself); Volley every 3rd attack."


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


# ---------------------------------------------------------------- skill

## Purple ring: full when the next attack is the volley, else the Surge (hits toward Bamboo Grove).
func skill_progress() -> float:
	var every := _every()
	if Skills.count(id, "throws") % every == every - 1:
		return 1.0
	return (Skills.count(id, "hits") % GROVE_EVERY) / float(GROVE_EVERY)


func _every() -> int:
	return MASTERY_EVERY if Skills.has_mastery(id) else VOLLEY_EVERY


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"crit_chance": 0.1, "poison_damage": 1.2}, GROVE_COLOR)


## The engine adds each dart's hit before this runs, one robot at a time, so a fan that crosses
## the 40th hit starts the buff exactly once.
func on_hit(_p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.robot
	if r == null or r.is_projectile:
		return
	if Skills.every(Skills.count(id, "hits"), GROVE_EVERY):
		Skills.add_buff("Bamboo Grove", GROVE_SECS, {}, GROVE_COLOR)
		Fx.burst(h.pos, GROVE_COLOR, 1.4, 0.4)
		Audio.play("charge", h.pos, -4.0)


## The 4th attack (3rd with Hawk Eye) spreads its 3 darts over a 40 degree fan and adds 4 more between them.
## With Bamboo Grove up, any other throw adds 2 darts at the same step (5 in all).
func on_skill_throw(t: Thrower, shots: Array, _target: Vector3) -> void:
	if shots.is_empty():
		return
	if not Skills.every(Skills.count(id, "throws"), _every()):
		if Skills.has_buff("Bamboo Grove") and shots.size() >= 3:
			_grove(t, shots)
		return
	var aim: Vector3 = (shots[shots.size() / 2] as Projectile).vel   # the middle dart flies along the aim
	var from: Vector3 = (shots[0] as Projectile).global_position
	var step: float = deg_to_rad(VOLLEY_FAN_DEG) / float(VOLLEY_DARTS - 1)
	var fan: Array = []
	for i in VOLLEY_DARTS:
		var v: Vector3 = aim.rotated(Vector3.UP, (i - (VOLLEY_DARTS - 1) * 0.5) * step)
		if i < shots.size():
			(shots[i] as Projectile).vel = v
			fan.append(shots[i])
		else:
			var extra: Projectile = t.launch(self, from, v / Skills.mult("projectile_speed"))   # launch() applies the speed buff itself
			extra.data["child"] = true
			fan.append(extra)
	for p in fan:
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	Fx.sparks(from, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", from, -4.0)


## Two more darts beside the three, one spread step further out on each side.
func _grove(t: Thrower, shots: Array) -> void:
	var aim: Vector3 = (shots[shots.size() / 2] as Projectile).vel
	var from: Vector3 = (shots[0] as Projectile).global_position
	var step: float = deg_to_rad(spread_deg)
	var reach: float = (shots.size() / 2 + 1) * step
	for sgn in [-1.0, 1.0]:
		var extra: Projectile = t.launch(self, from, aim.rotated(Vector3.UP, reach * sgn) / Skills.mult("projectile_speed"))
		extra.data["child"] = true
		extra.data["skill"] = true
