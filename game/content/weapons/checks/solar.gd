extends RefCounted
## Solar infusion: a kunai hit sets the scout burning (1 dps) and the sunburst burns a close neighbour (0.8 dps)
## but not one 2.5 m away. The burst is an area: with area_size x1.5 the far scout burns too, and area_damage x2
## doubles the neighbour's burn.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _bot(st: Station, x: float) -> Robot:
	var r: Robot = st.spawn_robot("scout", st.to_world(Vector3(x, 0, -3.0)))
	r.active = false
	r.max_hp = 99.0
	r.hp = 99.0
	return r


func _dps(r: Robot) -> float:
	if not is_instance_valid(r) or r.dead or not r.has_status("burn"):
		return 0.0
	return float(r.statuses["burn"].get("dps", 0.0))


## Throws one kunai at `a` until it has taken the hit (up to 3 tries).
func _hit(c, lvl: Level, a: Robot) -> void:
	for k in 3:
		var hp0: float = a.hp
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(a))
		await c.frames(40)
		if a.hp < hp0 - 0.01 or a.has_status("burn"):
			return


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "solar"
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# plain: the hit robot burns 1.0, a neighbour 1.2 m away 0.8, one 2.5 m away not at all
	var a: Robot = _bot(st, 0.0)
	var near: Robot = _bot(st, 1.2)
	var far: Robot = _bot(st, 2.5)
	await c.frames(5)
	await _hit(c, lvl, a)
	var a1 := _dps(a)
	var n1 := _dps(near)
	var f1 := _dps(far)
	if absf(a1 - 1.0) > 0.01:
		errs.append("the hit scout burns %.2f dps (expected 1.0)" % a1)
	if absf(n1 - 0.8) > 0.01:
		errs.append("a scout 1.2 m away burns %.2f dps (expected 0.8)" % n1)
	if f1 > 0.0:
		errs.append("a scout 2.5 m away burns %.2f dps without area_size (expected none)" % f1)
	# with the area keys: radius x1.5 reaches the far scout, area_damage x2 doubles the neighbour's burn
	_park(lvl)
	await c.frames(2)
	Skills.add_buff("TestArea", 30.0, {"area_size": 1.5, "area_damage": 2.0}, Color.WHITE)
	var a2r: Robot = _bot(st, 0.0)
	var near2: Robot = _bot(st, 1.2)
	var far2: Robot = _bot(st, 2.5)
	await c.frames(5)
	await _hit(c, lvl, a2r)
	var a2 := _dps(a2r)
	var n2 := _dps(near2)
	var f2 := _dps(far2)
	Skills.remove_buff("TestArea")
	if absf(a2 - 1.0) > 0.01:
		errs.append("the hit scout's own burn changed with the area keys (%.2f, expected 1.0)" % a2)
	if absf(n2 - 1.6) > 0.01:
		errs.append("with area_damage x2 the neighbour burns %.2f dps (expected 1.6)" % n2)
	if f2 <= 0.0:
		errs.append("with area_size x1.5 a scout 2.5 m away did not burn (the sunburst radius ignored area_size)")
	print("DATA solar: plain hit %.2f near %.2f far %.2f dps; area x1.5 / x2: hit %.2f near %.2f far %.2f dps" % [a1, n1, f1, a2, n2, f2])
	await c.free_level(lvl)
	return errs
