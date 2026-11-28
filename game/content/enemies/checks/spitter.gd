extends RefCounted


func _bolts(lvl: Level) -> Array:
	var out: Array = []
	for o in lvl.robots():
		if not o.counts_as_kill:
			out.append(o)
	return out


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(9, {"biome": "verdant", "encounter": "wave", "enemy": "spitter"})
	var st := lvl.gen.stations[0]
	var r: Robot = st.robots[0]
	await c.arrive(lvl)
	var p0 := r.global_position
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var dmg: float = Registry.weapons["kunai"].damage
	# weak spot: the nozzle
	var weak := 0
	for p in r.parts:
		for a in p.get_children():
			if a is Area3D and a.get_meta("weakspot", false) and p.name == "Nozzle":
				weak += 1
	if weak == 0:
		errs.append("spitter's nozzle is not a weak spot")
	# within 4 s it charges (>= 0.8 s warning) and fires a bolt
	var t := 0.0
	var t_wind := -1.0
	var t_fire := -1.0
	var bolt: Robot = null
	while t < 4.0 and bolt == null:
		await c.frames(1)
		t += 1.0 / 60.0
		if t_wind < 0.0 and r.state == "windup":
			t_wind = t
		var bl := _bolts(lvl)
		if not bl.is_empty():
			bolt = bl[0]
			t_fire = t
	if bolt == null:
		errs.append("no seed bolt appeared within 4 s")
		await c.free_level(lvl)
		return errs
	if t_wind < 0.0 or t_fire - t_wind < 0.8:
		errs.append("the bolt came only %.2f s after the charge began (telegraph must be >= 0.8 s)" % (t_fire - t_wind))
	if st.robots.has(bolt):
		errs.append("the bolt must not be in station.robots")
	var speed: float = bolt.speed
	# shoot it down with a kunai, aimed ahead of the bolt
	var downed := false
	for tries in 4:
		if not is_instance_valid(bolt) or bolt.dead:
			downed = true
			break
		var dist: float = bolt.global_position.distance_to(lvl.thrower.hand.global_position)
		var ahead: Vector3 = bolt.global_position + (bolt.get("dir") as Vector3) * speed * dist / Registry.weapons["kunai"].speed
		lvl.thrower.throw_toward(ahead)
		await c.frames(25)
		if not is_instance_valid(bolt) or bolt.dead:
			downed = true
			break
	if not downed:
		errs.append("a kunai thrown at the bolt did not destroy it")
	# the turret never walks
	if r.global_position.distance_to(p0) > 0.3:
		errs.append("the turret moved %.2f m" % r.global_position.distance_to(p0))
	# a bolt that is left alone reaches the player and costs a heart
	lvl.god = false
	var hearts0 := lvl.hearts
	var t2 := 0.0
	while t2 < 8.0 and lvl.hearts >= hearts0:
		await c.frames(1)
		t2 += 1.0 / 60.0
	if lvl.hearts >= hearts0:
		errs.append("an unanswered bolt never hurt the player within 8 s")
	lvl.god = true
	# bolts are freed: none may linger beyond their 6 s
	for o in _bolts(lvl):
		o.age = 7.0
	await c.frames(10)
	for o in _bolts(lvl):
		if o.age >= 7.0 and not o.dead:
			errs.append("an overaged bolt was not freed")
	# a hit on the nozzle while charging cancels the shot
	var wnode: MeshInstance3D = null
	for p in r.parts:
		if p.name == "Nozzle":
			wnode = p
	var cancelled := true
	if wnode != null:
		await c.frames(1)
		r._charging = true
		r._t = 0.3
		var h := {"damage": 0.1, "weakspot": true, "armor": 1.0, "dir": Vector3.FORWARD, "pos": r.global_position + Vector3.UP, "knockback": 0.0, "part": wnode}
		r.take_hit(h)
		cancelled = not r._charging
	if not cancelled:
		errs.append("a nozzle hit did not cancel the charge")
	if c.report.has("spitter"):
		c.report["spitter"]["first_bolt_s"] = snappedf(t_fire, 0.01)
		c.report["spitter"]["charge_s"] = snappedf(t_fire - t_wind, 0.01)
		c.report["spitter"]["bolt_speed"] = speed
		c.report["spitter"]["kunai_dmg"] = dmg
	await c.free_level(lvl)
	return errs
