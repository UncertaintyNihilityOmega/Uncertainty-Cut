extends RefCounted


func _area(r: Robot, want_weak: bool, in_leg: bool) -> Area3D:
	for p in r.parts:
		var leg := (p.get_parent() as Node3D).name.begins_with("stilt")
		if leg != in_leg:
			continue
		for a in p.get_children():
			if a is Area3D and bool(a.get_meta("weakspot", false)) == want_weak:
				return a
	return null


func _hit(r: Robot, a: Area3D, dmg: float) -> float:
	var h := {"damage": dmg, "weakspot": a.get_meta("weakspot", false), "armor": a.get_meta("armor", 1.0),
		"dir": Vector3.FORWARD, "pos": r.global_position + Vector3.UP, "knockback": 0.0,
		"part": a.get_meta("part"), "robot": r, "projectile": null, "killed": false}
	r.take_hit(h)
	return float(h.get("dealt", 0.0))


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(14, {"biome": "verdant", "encounter": "wave", "enemy": "stilt"})
	var r: Robot = lvl.gen.stations[0].robots[0]
	await c.arrive(lvl)
	await c.frames(30)
	var leg := _area(r, true, true)
	var head_a := _area(r, true, false)
	if leg == null or head_a == null:
		errs.append("stilt needs a weak-spot leg part (under a stilt_* pivot) and a weak-spot head")
		await c.free_level(lvl)
		return errs
	for o in lvl.robots():
		o.active = false
	var dmg: float = Registry.weapons["kunai"].damage
	var parts0 := r.parts.size()
	var head_n: Node3D = r.get("head")
	var head_y0: float = head_n.global_position.y
	var stand := head_y0 - r.global_position.y
	if stand < 2.2 or stand > 2.7:
		errs.append("standing head is %.2f m up (want about 2.4 m, total height 2.6 m)" % stand)
	# first leg hit: not yet toppled; the second topples it, and it survives both
	var d1 := _hit(r, leg, dmg)
	if r.toppled:
		errs.append("toppled after a single leg hit")
	var leg2 := _area(r, true, true)
	if leg2 == null:
		errs.append("no second leg part to hit")
		await c.free_level(lvl)
		return errs
	_hit(r, leg2, dmg)
	if r.dead:
		errs.append("two kunai leg hits killed the stilt (hp %.2f) instead of toppling it" % r.hp)
		await c.free_level(lvl)
		return errs
	if not r.toppled:
		errs.append("two leg hits did not topple it")
	await c.frames(40)
	var drop: float = head_y0 - head_n.global_position.y
	if drop < 1.0:
		errs.append("head dropped only %.2f m after toppling (want >= 1)" % drop)
	if r.parts.size() >= parts0:
		errs.append("leg parts still count as robot parts after the topple (%d -> %d)" % [parts0, r.parts.size()])
	if lvl.scrap_root.get_child_count() == 0:
		errs.append("the broken legs left no scrap behind")
	if is_instance_valid(leg) and not leg.is_queued_for_deletion():
		errs.append("a leg's hit area survives the topple")
	if r.speed > 1.0:
		errs.append("toppled stilt still walks at %.2f m/s (want about half)" % r.speed)
	# the head still works as a weak spot: double damage
	var hd := _area(r, true, false)
	var hp0 := r.hp
	var dh := _hit(r, hd, dmg)
	if absf(dh - dmg * 2.0) > 0.01:
		errs.append("head hit dealt %.2f (want %.2f)" % [dh, dmg * 2.0])
	if not r.dead and r.hp >= hp0:
		errs.append("toppled stilt took no damage from a head hit")
	if c.report.has("stilt"):
		c.report["stilt"]["leg_hit"] = snappedf(d1, 0.01)
		c.report["stilt"]["head_drop_m"] = snappedf(drop, 0.01)
		c.report["stilt"]["standing_head_m"] = snappedf(stand, 0.01)
		c.report["stilt"]["parts"] = parts0
	await c.free_level(lvl)
	return errs
