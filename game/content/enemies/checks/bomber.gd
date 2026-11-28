extends RefCounted


func _weak(r: Robot) -> Area3D:
	for p in r.parts:
		for a in p.get_children():
			if a is Area3D and a.get_meta("weakspot", false):
				return a
	return null


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(16, {"biome": "verdant", "encounter": "wave", "enemy": "bomber"})
	var st := lvl.gen.stations[0]
	var r: Robot = st.robots[0]
	await c.arrive(lvl)
	await c.frames(20)
	var fuse_s: float = r.attack_windup
	var n_parts := r.parts.size()
	if fuse_s < 0.6:
		errs.append("bomber fuse time %.2f s is under 0.6 s" % fuse_s)
	var weak := _weak(r)
	if weak == null:
		errs.append("bomber's fuse is not a weak spot")
		await c.free_level(lvl)
		return errs
	for o in lvl.robots():
		o.active = false
	# 1) killing a beetle next to a scout damages the scout
	var scout := st.spawn_robot("scout", r.global_position + Vector3(1.2, 0.0, 0.0), false)
	await c.frames(10)
	var scout_hp0 := scout.hp
	var dmg: float = Registry.weapons["kunai"].damage
	var h := {"damage": dmg, "weakspot": true, "armor": 1.0, "dir": Vector3.FORWARD,
		"pos": r.global_position + Vector3.UP, "knockback": 0.0, "part": weak.get_meta("part"),
		"robot": r, "projectile": null, "killed": false}
	r.take_hit(h)
	if not r.dead:
		errs.append("a kunai hit on the fuse (%.2f) did not kill the beetle (hp %.2f)" % [float(h.get("dealt", 0.0)), r.hp])
	var scout_loss := 0.0
	if is_instance_valid(scout) and not scout.dead:
		scout_loss = scout_hp0 - scout.hp
	else:
		scout_loss = scout_hp0
	if scout_loss <= 0.1:
		errs.append("the dying beetle's blast did not hurt the scout 1.2 m away (lost %.2f hp)" % scout_loss)
	if is_instance_valid(scout) and not scout.dead:
		scout.die(Vector3.ZERO, "kill", scout.global_position)
	# 2) chain reaction: a second beetle beside the first goes off too
	var a := st.spawn_robot("bomber", lvl.player_feet() + Vector3(0, 0, -6), false)
	var b := st.spawn_robot("bomber", a.global_position + Vector3(1.0, 0, 0), false)
	await c.frames(10)
	b.hp = 0.5
	a.die(Vector3.ZERO, "kill", a.global_position + Vector3.UP)
	if not b.dead and b.hp >= 0.5:
		errs.append("a neighbouring beetle was not hurt by the first beetle's blast")
	# 3) a live beetle at the player: warns >= 0.6 s, then costs the player a heart and dies
	lvl.god = false
	var hearts0 := lvl.hearts
	var v := st.spawn_robot("bomber", lvl.player_feet() + Vector3(0, 0, -1.2), false)
	var t_wind := -1.0
	var t_end := -1.0
	var t := 0.0
	v.active = true
	while t < 4.0 and is_instance_valid(v) and not v.dead:
		await c.frames(1)
		t += 1.0 / 60.0
		if t_wind < 0.0 and is_instance_valid(v) and v.state == "windup":
			t_wind = t
		if is_instance_valid(v) and v.dead:
			t_end = t
	if is_instance_valid(v) and not v.dead:
		errs.append("the beetle next to the player never blew up within 4 s")
	else:
		var lost := hearts0 - lvl.hearts
		if lost != 1:
			errs.append("the beetle's blast cost the player %d hearts (want 1)" % lost)
		if t_wind < 0.0 or t - t_wind < 0.6:
			errs.append("fuse warning was only %.2f s (want >= 0.6)" % (t - t_wind))
	lvl.god = true
	if c.report.has("bomber"):
		c.report["bomber"]["scout_hp_lost"] = snappedf(scout_loss, 0.01)
		c.report["bomber"]["fuse_s"] = snappedf(fuse_s, 0.01)
		c.report["bomber"]["parts"] = n_parts
	await c.free_level(lvl)
	return errs
