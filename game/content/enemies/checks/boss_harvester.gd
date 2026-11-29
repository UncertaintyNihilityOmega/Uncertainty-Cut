extends RefCounted


func _area(r: Robot, want_weak: bool, min_armor: float) -> Area3D:
	for p in r.parts:
		for a in p.get_children():
			if a is Area3D and bool(a.get_meta("weakspot", false)) == want_weak and float(a.get_meta("armor", 1.0)) >= min_armor:
				return a
	return null


func _hit(r: Robot, a: Area3D, dmg: float) -> float:
	var h := {"damage": dmg, "weakspot": a.get_meta("weakspot", false), "armor": a.get_meta("armor", 1.0),
		"dir": Vector3.FORWARD, "pos": r.global_position + Vector3.UP * 3.0, "knockback": 0.0,
		"part": a.get_meta("part"), "robot": r, "projectile": null, "killed": false}
	r.take_hit(h)
	return float(h.get("dealt", 0.0))


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(10, {"biome": "verdant", "encounter": "wave", "enemy": "boss_harvester"})
	var r: Robot = lvl.gen.stations[0].robots[0]
	await c.arrive(lvl)
	lvl.god = true
	if r.id != "boss_harvester":
		errs.append("first robot is %s, not the boss" % r.id)
		await c.free_level(lvl)
		return errs
	if r.max_hp != 40.0 or not r.boss:
		errs.append("boss must be boss=true with hp 40 (hp %.1f)" % r.max_hp)
	var weak := _area(r, true, 1.0)
	var armoured := _area(r, false, 4.0)
	if weak == null or armoured == null:
		errs.append("boss needs a weak spot (cockpit) and armour >= 4 parts (legs/blades)")
		await c.free_level(lvl)
		return errs
	if float(weak.get_meta("armor", 1.0)) > 1.0:
		errs.append("the cockpit weak spot must not be armoured")
	# armour: the same hit does much less on an armoured leg than on the cockpit
	var d_arm := _hit(r, armoured, 1.0)
	var d_weak := _hit(r, weak, 1.0)
	if d_weak < d_arm * 6.0:
		errs.append("cockpit hit %.2f vs armour hit %.2f: weak spot should do >= 6x" % [d_weak, d_arm])
	r.hp = r.max_hp
	# scouts: within 8 s of activation at least one scout is spawned by the hopper
	var scouts0 := 0
	var t := 0.0
	var spawned := false
	while t < 8.0 and not spawned:
		await c.frames(10)
		t += 10.0 / 60.0
		spawned = int(r.get("scouts_spawned")) > 0
	if not spawned:
		errs.append("boss spawned no scout within 8 s of activation")
	elif lvl.gen.stations[0].alive_count() < 2:
		errs.append("spawned scouts are not counted by the station (alive %d)" % lvl.gen.stations[0].alive_count())
	# phase 2 after 21 damage, with the plates gone and a banner
	if int(r.get("phase")) != 1:
		errs.append("boss should start in phase 1")
	var sp0 := r.speed
	r.hp = r.max_hp
	_hit(r, weak, 5.25)
	if int(r.get("phase")) != 1:
		errs.append("boss entered phase 2 too early (hp %.1f)" % r.hp)
	_hit(r, weak, 5.25)
	if int(r.get("phase")) != 2:
		errs.append("after 21 damage the boss is not in phase 2 (hp %.1f, phase %s)" % [r.hp, str(r.get("phase"))])
	var hidden := 0
	for p in r.get("_plates"):
		if not r.parts.has(p):  # broken off as scrap
			hidden += 1
	if hidden < 2:
		errs.append("phase 2 must break off 2 armour plates as scrap (off %d)" % hidden)
	if r.speed <= sp0:
		errs.append("phase 2 must be faster (%.2f -> %.2f)" % [sp0, r.speed])
	print("DATA boss_harvester hp=%.0f speed=%.1f/%.1f mass=%.0f weak_dmg=%.2f armor_dmg=%.2f parts=%d" % [r.max_hp, sp0, r.speed, r.mass, d_weak, d_arm, r.parts.size()])
	await c.free_level(lvl)
	return errs
