extends RefCounted


func _area(r: Robot, want_weak: bool, min_armor: float, only_part := "") -> Area3D:
	for p in r.parts:
		if only_part != "" and p.name != only_part:
			continue
		for a in p.get_children():
			if a is Area3D and bool(a.get_meta("weakspot", false)) == want_weak and float(a.get_meta("armor", 1.0)) >= min_armor:
				return a
	return null


func _hit(r: Robot, a: Area3D, dmg: float) -> float:
	var h := {"damage": dmg, "weakspot": a.get_meta("weakspot", false), "armor": a.get_meta("armor", 1.0),
		"dir": Vector3.FORWARD, "pos": r.global_position + Vector3.UP, "knockback": 0.0}
	r.take_hit(h)
	return float(h.get("dealt", 0.0))


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(6, {"biome": "verdant", "encounter": "wave", "enemy": "brute"})
	var r: Robot = lvl.gen.stations[0].robots[0]
	await c.arrive(lvl)
	var chest := _area(r, false, 2.5)
	var weak := _area(r, true, 1.0)
	var body := _area(r, false, 1.0, "Barrel")
	if chest == null or weak == null or body == null:
		errs.append("brute needs an armoured chest plate (armor>=2.5), a weak spot and a plain barrel part")
		await c.free_level(lvl)
		return errs
	if float(weak.get_meta("armor", 1.0)) > 1.0:
		errs.append("the weak spot must not be armoured")
	# the slam is telegraphed: windup start -> hurt >= 1.1 s
	for o in lvl.robots():
		if o != r:
			o.active = false  # other brutes must not hit the player during the timing
	lvl.god = false
	var hearts0 := lvl.hearts
	var feet := lvl.player_feet()
	r.global_position = Vector3(feet.x + 6.0, r.global_position.y, feet.z)
	await c.frames(3)
	r.global_position = Vector3(feet.x + 1.5, r.global_position.y, feet.z)
	var t := 0.0
	var t_wind := -1.0
	var t_hurt := -1.0
	while t < 4.0 and t_hurt < 0.0:
		await c.frames(1)
		t += 1.0 / 60.0
		if t_wind < 0.0 and r._attack_t > 0.0:
			t_wind = t
		if lvl.hearts < hearts0:
			t_hurt = t
	if t_wind < 0.0:
		errs.append("brute never started a windup next to the player")
	elif t_hurt < 0.0:
		errs.append("brute never slammed the player")
	elif t_hurt - t_wind < 1.0:
		errs.append("brute slammed only %.2f s after windup start (telegraph must be >= 1.1 s)" % (t_hurt - t_wind))
	lvl.god = true
	# armour: chest < plain body < weak spot, and the plate rusts below half hp
	var dmg: float = Registry.weapons["kunai"].damage
	var d_chest := _hit(r, chest, dmg)
	var d_body := _hit(r, body, dmg)
	if r.dead:
		errs.append("brute died from two kunai hits (%.1f + %.1f of %.0f hp)" % [d_chest, d_body, r.max_hp])
		await c.free_level(lvl)
		return errs
	var d_weak := _hit(r, weak, dmg)
	if not (d_chest < d_body and d_body < d_weak):
		errs.append("armour order wrong: chest %.2f, body %.2f, weak %.2f (want chest < body < weak)" % [d_chest, d_body, d_weak])
	if not r.dead and r.hp < r.max_hp * 0.5:
		var m = r.get("_chest").material_overlay
		if m == null:
			errs.append("chest plate did not rust below half hp (hp %.1f)" % r.hp)
		r.set_overlay(null)
		if r.get("_chest").material_overlay == null:
			errs.append("rust overlay was lost after a flash reset")
	if c.report.has("brute"):
		c.report["brute"]["chest_hit"] = snappedf(d_chest, 0.01)
		c.report["brute"]["body_hit"] = snappedf(d_body, 0.01)
		c.report["brute"]["weak_hit"] = snappedf(d_weak, 0.01)
		c.report["brute"]["telegraph_s"] = snappedf(t_hurt - t_wind, 0.01)
	await c.free_level(lvl)
	return errs
