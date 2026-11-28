extends RefCounted


func _hit(r: Robot, a: Area3D, dmg: float) -> float:
	var h := {"damage": dmg, "weakspot": a.get_meta("weakspot", false), "armor": a.get_meta("armor", 1.0),
		"dir": Vector3.FORWARD, "pos": r.global_position + Vector3.UP * 0.4, "knockback": 0.0,
		"part": a.get_meta("part"), "robot": r, "projectile": null, "killed": false}
	r.take_hit(h)
	return float(h.get("dealt", 0.0))


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(11, {"biome": "verdant", "encounter": "wave", "enemy": "mite"})
	var st := lvl.gen.stations[0]
	var n_mites := 0
	for r in st.robots:
		if r.id == "mite":
			n_mites += 1
	if n_mites < 4:
		errs.append("only %d mites at the first station (threat %.2f should buy a swarm of 4+)" % [n_mites, st.robots[0].threat])
	var r: Robot = st.robots[0]
	await c.arrive(lvl)
	if r.attack_windup < 0.6:
		errs.append("mite windup %.2f s is under 0.6 s" % r.attack_windup)
	# zigzag: sideways wander relative to the straight line to the player
	var feet := lvl.player_feet()
	var p0 := r.global_position
	var line := feet - p0
	line.y = 0.0
	line = line.normalized()
	var side := Vector3(-line.z, 0.0, line.x)
	var lo := 0.0
	var hi := 0.0
	var t := 0.0
	while t < 1.6 and is_instance_valid(r) and not r.dead and r.global_position.distance_to(feet) > 3.0:
		await c.frames(3)
		t += 3.0 / 60.0
		var off: float = (r.global_position - p0).dot(side)
		lo = minf(lo, off)
		hi = maxf(hi, off)
	var wander := hi - lo
	if wander < 0.2:
		errs.append("the mite does not zigzag (sideways range %.2f m)" % wander)
	# one hit on the head pops it
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var dmg: float = Registry.weapons["kunai"].damage
	var head: Area3D = null
	var body: Area3D = null
	for p in r.parts:
		for a in p.get_children():
			if a is Area3D:
				if a.get_meta("weakspot", false) and p.name == "Head":
					head = a
				elif not a.get_meta("weakspot", false) and p.name == "Abdomen":
					body = a
	if head == null or body == null:
		errs.append("mite needs a weak-spot part named Head and a plain part named Abdomen")
		await c.free_level(lvl)
		return errs
	for o in lvl.robots():
		o.active = false
	var dealt := _hit(r, head, dmg)
	if not r.dead:
		errs.append("a kunai hit on the head did not pop the mite (dealt %.2f, hp %.2f)" % [dealt, r.hp])
	if c.report.has("mite"):
		c.report["mite"]["swarm_at_first_station"] = n_mites
		c.report["mite"]["zigzag_m"] = snappedf(wander, 0.01)
		c.report["mite"]["head_hit"] = snappedf(dealt, 0.01)
		c.report["mite"]["parts"] = r.parts.size()
	await c.free_level(lvl)
	return errs
