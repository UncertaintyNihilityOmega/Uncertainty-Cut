extends RefCounted
## Barrels promise: 3-5 amber barrels, every robot stands within blast range of one, one
## throw at a barrel breaks it and hurts a robot, and a direct break damages robots by itself.

func _hp(st: Station) -> float:
	var s := 0.0
	for r in st.robots:
		if is_instance_valid(r) and not r.dead:
			s += r.hp
	return s


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(9, {"biome": "verdant", "encounter": "barrels", "enemy": "scout"})
	var st: Station = lvl.gen.stations[0]
	var d: Dictionary = st.data["barrels"]
	var barrels: Array = d["barrels"]
	if barrels.size() < 3 or barrels.size() > 5:
		errs.append("%d barrels (want 3-5)" % barrels.size())
	for r in st.robots:
		var near := 99.0
		for b in barrels:
			near = minf(near, r.global_position.distance_to(b.global_position))
		if near > 1.6:
			errs.append("a robot stands %.2f m from the nearest barrel" % near)
			break
	await c.arrive(lvl)
	# one throw at the barrel next to the most robots
	var target: Breakable = null
	var best := -1
	for b in barrels:
		var n := 0
		for r in st.robots:
			if r.global_position.distance_to(b.global_position) < 2.4:
				n += 1
		if n > best:
			best = n
			target = b
	var hp0 := _hp(st)
	var robots0 := st.alive_count()
	lvl.thrower.throw_toward(target.global_position)
	await c.frames(60)
	var broke := not is_instance_valid(target) or target.is_broken
	var hp1 := _hp(st)
	if not broke:
		errs.append("a throw at a barrel did not break it")
	if hp1 >= hp0 - 0.1 and st.alive_count() >= robots0:
		errs.append("breaking a barrel hurt no robot (hp %.1f -> %.1f)" % [hp0, hp1])
	var blasts: int = d["blasts"]
	await c.free_level(lvl)
	# direct break on a fresh level: the blast alone must damage robots
	var lvl2: Level = c.make_level(9, {"biome": "verdant", "encounter": "barrels", "enemy": "scout"})
	var st2: Station = lvl2.gen.stations[0]
	await c.arrive(lvl2)
	var hpa := _hp(st2)
	var b0: Breakable = st2.data["barrels"]["barrels"][0]
	b0.shatter(b0.global_position, Vector3.UP)
	await c.frames(3)
	var hpb := _hp(st2)
	if hpb >= hpa - 0.5:
		errs.append("a direct barrel blast dealt %.2f damage in total" % (hpa - hpb))
	c.report["barrels_check"] = {"barrels": barrels.size(), "robots": robots0, "throw_blasts": blasts, "throw_dmg": snappedf(hp0 - hp1, 0.1), "direct_dmg": snappedf(hpa - hpb, 0.1)}
	await c.free_level(lvl2)
	return errs
