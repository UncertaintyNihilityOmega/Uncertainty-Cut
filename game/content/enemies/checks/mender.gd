extends RefCounted


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(23, {"biome": "verdant", "encounter": "wave", "enemy": "mender"})
	var st := lvl.gen.stations[0]
	var r: Robot = st.robots[0]
	await c.arrive(lvl)
	await c.frames(60)
	for o in lvl.robots():
		if o != r:
			o.active = false      # other menders stay out of the way
	# it hovers about 2.5 m over the floor
	var lift: float = r.global_position.y + r.scale_factor * 1.0 - st.center.y
	if lift < 2.0:
		errs.append("mender body only %.2f m above the floor (want ~2.5)" % lift)
	# a damaged scout beside it regains hp within 4 s; repeated repairs are ~2.5 s apart
	var scout := st.spawn_robot("scout", Vector3(r.global_position.x + 1.5, st.center.y, r.global_position.z), false)
	await c.frames(5)
	scout.hp = 1.0
	var hp0 := scout.hp
	var t := 0.0
	var heal_times: Array = []
	var last := scout.hp
	var gain_first := 0.0
	while t < 9.0 and heal_times.size() < 3:
		await c.frames(1)
		t += 1.0 / 60.0
		if scout.hp > last + 0.01:
			heal_times.append(t)
			if heal_times.size() == 1:
				gain_first = scout.hp - last
			scout.hp = 1.0     # hurt it again for the next repair
		last = scout.hp
	if heal_times.is_empty() or float(heal_times[0]) > 4.0:
		errs.append("a hurt scout beside the mender was not healed within 4 s (hp %.2f -> %.2f)" % [hp0, scout.hp])
	else:
		if absf(gain_first - 1.5) > 0.05:
			errs.append("one repair restored %.2f hp (want 1.5)" % gain_first)
		if heal_times.size() >= 2:
			var gap: float = float(heal_times[1]) - float(heal_times[0])
			if gap < 2.2 or gap > 3.0:
				errs.append("repairs came %.2f s apart (want about 2.5)" % gap)
	# never over max hp
	scout.hp = scout.max_hp - 0.2
	r._cd = 0.0
	await c.frames(10)
	if scout.hp > scout.max_hp + 0.001:
		errs.append("a repair pushed the scout over its max hp (%.2f)" % scout.hp)
	# it never hurts the player
	lvl.god = false
	var hearts0 := lvl.hearts
	await c.frames(180)
	if lvl.hearts < hearts0:
		errs.append("the mender hurt the player")
	lvl.god = true
	# the lens is a weak spot: one kunai kills it, a body hit does not
	var dmg: float = Registry.weapons["kunai"].damage
	var weak := 0
	var body_hit := 0.0
	for p in r.parts:
		for a in p.get_children():
			if a is Area3D and a.get_meta("weakspot", false):
				weak += 1
	if weak == 0:
		errs.append("mender has no weak spot (the lens)")
	var h := {"damage": dmg, "weakspot": false, "armor": 1.0, "dir": Vector3.FORWARD, "pos": r.global_position}
	r.take_hit(h)
	body_hit = float(h.get("dealt", 0.0))
	if r.dead:
		errs.append("a plain kunai body hit (%.1f) killed a hp-%.1f mender" % [body_hit, r.max_hp])
	else:
		var hw := {"damage": dmg, "weakspot": true, "armor": 1.0, "dir": Vector3.FORWARD, "pos": r.global_position}
		r.take_hit(hw)
		if not r.dead:
			errs.append("a kunai hit on the lens (%.1f) did not finish a mender with hp left %.1f" % [float(hw.get("dealt", 0.0)), r.hp])
	if c.report.has("mender"):
		c.report["mender"]["lift_m"] = snappedf(lift, 0.01)
		c.report["mender"]["first_heal_s"] = snappedf(float(heal_times[0]) if not heal_times.is_empty() else -1.0, 0.01)
		c.report["mender"]["body_hit"] = snappedf(body_hit, 0.01)
	await c.free_level(lvl)
	return errs
