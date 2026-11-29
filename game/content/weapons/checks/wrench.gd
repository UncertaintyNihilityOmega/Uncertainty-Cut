extends RefCounted
## Rust Wrench: one hit on a shieldbot's shield takes the shield off (a second bot keeps
## its own), a brute loses its chest plate, and the charged wrench strips two shieldbots.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _alive(r) -> bool:
	return is_instance_valid(r) and not r.dead


func _shield(r) -> bool:
	return _alive(r) and bool(r.get("_shield_on"))


func _bot(st: Station, kind: String, local: Vector3) -> Robot:
	var r: Robot = st.spawn_robot(kind, st.to_world(local))
	r.active = false
	r.max_hp = 99.0
	r.hp = 99.0
	return r


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["wrench", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["wrench"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# ---- the trick: one wrench hit drops the shield of the bot it hits, not the one beside it
	var a: Robot = _bot(st, "shieldbot", Vector3(-0.4, 0, -3.5))
	var b: Robot = _bot(st, "shieldbot", Vector3(3.2, 0, -3.5))
	await c.frames(10)
	var heights := [1.0, 0.8, 1.2]
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(a.global_position + Vector3.UP * heights[k])
		await c.frames(50)
		if not _shield(a):
			break
	var a_off: bool = _alive(a) and not _shield(a)
	var b_on: bool = _shield(b)
	var plates: int = Skills.count("wrench", "plates")
	print("DATA wrench: shield off %s after the hit, neighbour shield still on %s, plates counted %d, single-target dps %.2f" % [str(a_off), str(b_on), plates, w.damage / w.cooldown])
	if not a_off:
		errs.append("a wrench hit did not knock the shieldbot's shield off")
	if not b_on:
		errs.append("the shield of a shieldbot that was not hit came off (a plain wrench must not strip an area)")
	if plates < 1:
		errs.append("a torn-off shield was not counted as a plate (counter %d)" % plates)
	# ---- ordinary armour plate: a brute loses its chest plate
	_park(lvl)
	var brute: Robot = _bot(st, "brute", Vector3(0, 0, -3.5))
	await c.frames(10)
	var parts0: int = brute.parts.size()
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(brute.global_position + Vector3.UP * 1.32)
		await c.frames(50)
		if brute.parts.size() < parts0:
			break
	print("DATA wrench brute: parts %d -> %d (a plate came off), plates counted %d" % [parts0, brute.parts.size(), Skills.count("wrench", "plates")])
	if brute.parts.size() >= parts0:
		errs.append("the wrench did not tear the brute's armour plate off (parts %d -> %d)" % [parts0, brute.parts.size()])
	# ---- skill: 5 plates charge the next wrench; it strips two shieldbots at once
	_park(lvl)
	Save.data.skills = {}
	var s1: Robot = _bot(st, "shieldbot", Vector3(-0.4, 0, -3.5))
	var s2: Robot = _bot(st, "shieldbot", Vector3(2.0, 0, -3.5))
	await c.frames(10)
	Skills.put("wrench", "plates", w.PLATE_EVERY)
	var charged: float = w.skill_progress()
	var glow := false
	var strip_shot := false
	for k in 3:
		lvl.thrower._next_ok = 0.0
		var shots: Array = lvl.thrower.throw_toward(s1.global_position + Vector3.UP * [1.0, 0.8, 1.2][k])
		if k == 0 and shots.size() > 0:
			strip_shot = shots[0].data.get("strip", false)
			for mi in shots[0].visual.find_children("*", "MeshInstance3D", true, false):
				if (mi as MeshInstance3D).material_overlay != null:
					glow = true
		await c.frames(50)
		if not _shield(s1):
			break
		Skills.put("wrench", "plates", w.PLATE_EVERY)    # a miss: charge again, never rely on one throw
	var both: bool = _alive(s1) and _alive(s2) and not _shield(s1) and not _shield(s2)
	print("DATA wrench skill: progress %.2f, strip shot %s (glow %s), both shields off %s, plates after %d" % [charged, str(strip_shot), str(glow), str(both), Skills.count("wrench", "plates")])
	if charged < 1.0:
		errs.append("skill_progress with 5 plates is %.2f (expected 1.0)" % charged)
	if not strip_shot or not glow:
		errs.append("the charged wrench is not flagged / purple")
	if not both:
		errs.append("the charged wrench did not strip both shieldbots (s1 shield %s, s2 shield %s)" % [str(_shield(s1)), str(_shield(s2))])
	if w.hit_radius != 0.2 or w.gravity != 6.0:
		errs.append("the shared def was changed at runtime")
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
