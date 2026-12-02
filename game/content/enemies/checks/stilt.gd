extends RefCounted
## Stilt Picker: two phases. Phase 1 (5 hp) never dies to a hit, blast or burn: it drops to a legless
## crawler with 3 hp. Only phase 2's death is the kill.

var _died := 0


func _on_died(_r, _how) -> void:
	_died += 1


func _area(r: Robot, want_weak: bool, in_leg: bool) -> Area3D:
	for p in r.parts:
		var leg := (p.get_parent() as Node3D).name.begins_with("stilt")
		if leg != in_leg:
			continue
		for a in p.get_children():
			if a is Area3D and bool(a.get_meta("weakspot", false)) == want_weak:
				return a
	return null


func _torso(r: Robot) -> Area3D:
	for p in r.parts:
		if p.name == "Torso":
			for a in p.get_children():
				if a is Area3D:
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
	var leg := _area(r, false, true)
	var head_a := _area(r, true, false)
	var torso := _torso(r)
	if leg == null or head_a == null or torso == null:
		errs.append("stilt needs a leg part under a stilt_* pivot, a weak-spot head and a part named Torso")
		await c.free_level(lvl)
		return errs
	if _area(r, true, true) != null:
		errs.append("a leg is still a weak spot (the leg rule is gone)")
	for o in lvl.robots():
		o.active = false
	var dmg: float = Registry.weapons["kunai"].damage
	var parts0 := r.parts.size()
	var head_n: Node3D = r.get("head")
	var head_y0: float = head_n.global_position.y
	var stand := head_y0 - r.global_position.y
	if stand < 2.2 or stand > 2.7:
		errs.append("standing head is %.2f m up (want about 2.4 m, total height 2.6 m)" % stand)
	if absf(r.hp - 5.0) > 0.01 or absf(r.max_hp - 5.0) > 0.01:
		errs.append("phase 1 has hp %.1f / max %.1f (want 5)" % [r.hp, r.max_hp])
	r.died.connect(_on_died)
	var kills0: int = lvl.stats.kills
	# (0) legs are plain parts now: normal damage, no topple, however often they are hit
	var d_leg := _hit(r, leg, dmg)
	if absf(d_leg - dmg) > 0.01:
		errs.append("leg hit dealt %.2f (want plain %.2f)" % [d_leg, dmg])
	var leg2 := _area(r, false, true)
	if leg2 != null:
		_hit(r, leg2, dmg)
	if r.toppled or r.phase != 1:
		errs.append("leg hits changed the phase (legs are no longer special)")
	# (1) one huge hit on phase 1 leaves a living phase 2 with 3 hp and no legs
	_hit(r, torso, 50.0)
	if r.dead or not is_instance_valid(r):
		errs.append("a 50 damage hit killed phase 1 (it must go to phase 2)")
		await c.free_level(lvl)
		return errs
	if r.phase != 2 or not r.toppled:
		errs.append("phase 1 emptied but phase is %d, toppled %s" % [r.phase, r.toppled])
	if absf(r.hp - 3.0) > 0.01 or absf(r.max_hp - 3.0) > 0.01:
		errs.append("phase 2 hp %.2f / max %.2f (want 3 / 3)" % [r.hp, r.max_hp])
	if _died != 0 or lvl.stats.kills != kills0:
		errs.append("phase change counted as a kill (died %d, kills +%d)" % [_died, lvl.stats.kills - kills0])
	await c.frames(40)
	var drop: float = head_y0 - head_n.global_position.y
	if drop < 1.0:
		errs.append("head dropped only %.2f m in phase 2 (want >= 1)" % drop)
	if r.parts.size() >= parts0:
		errs.append("leg parts still count as robot parts in phase 2 (%d -> %d)" % [parts0, r.parts.size()])
	if lvl.scrap_root.get_child_count() == 0:
		errs.append("the broken legs left no scrap behind")
	if is_instance_valid(leg) and not leg.is_queued_for_deletion():
		errs.append("a leg's hit area survives the phase change")
	if r.speed > 1.0:
		errs.append("crawler still walks at %.2f m/s (want about half)" % r.speed)
	# phase 2: the head is still a weak spot (double damage)
	var hd := _area(r, true, false)
	var hp0 := r.hp
	var dh := _hit(r, hd, dmg)
	if absf(dh - dmg * 2.0) > 0.01:
		errs.append("head hit dealt %.2f (want %.2f)" % [dh, dmg * 2.0])
	if not r.dead and r.hp >= hp0:
		errs.append("crawler took no damage from a head hit")
	# (2) phase 2 dies to its remaining hp; exactly one kill
	if is_instance_valid(r) and not r.dead:
		_hit(r, torso, 50.0)
	await c.frames(5)
	if is_instance_valid(r) and not r.dead:
		errs.append("phase 2 survived a 50 damage hit")
	if _died != 1:
		errs.append("died emitted %d times (want exactly 1)" % _died)
	if lvl.stats.kills != kills0 + 1:
		errs.append("kill count rose by %d (want exactly 1)" % (lvl.stats.kills - kills0))
	# (3) burn that empties phase 1 also leads to phase 2, not death
	var st: Station = lvl.gen.stations[0]
	var b: Robot = st.spawn_robot("stilt", st.to_world(Vector3(1.5, 0, -1.0)), false)
	if b == null:
		errs.append("could not spawn a second stilt for the burn test")
	else:
		await c.frames(5)
		b.add_status("burn", 0.6, {"dps": 100.0})
		await c.frames(45)
		if b.dead or not is_instance_valid(b):
			errs.append("burn killed phase 1 outright (must go to phase 2)")
		elif b.phase != 2 or absf(b.hp - 3.0) > 0.01:
			errs.append("after burn: phase %d hp %.2f (want phase 2, hp 3)" % [b.phase, b.hp])
		else:
			b.die(Vector3.ZERO, "fall", b.global_position)   # a fall still kills at once
	if c.report.has("stilt"):
		c.report["stilt"]["leg_hit"] = snappedf(d_leg, 0.01)
		c.report["stilt"]["head_drop_m"] = snappedf(drop, 0.01)
		c.report["stilt"]["standing_head_m"] = snappedf(stand, 0.01)
		c.report["stilt"]["parts"] = parts0
		c.report["stilt"]["hp_phases"] = "5+3"
	await c.free_level(lvl)
	return errs
