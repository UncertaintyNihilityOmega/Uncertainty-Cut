extends RefCounted


func _area(r: Robot, want_weak: bool) -> Area3D:
	for p in r.parts:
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


## Runs one laser cycle with the player standing still or sidestepping after the aim locks.
## Returns {wind, hurt_after, opened}: seconds from opening to the hit (-1 = no hit).
func _cycle(c, lvl: Level, r: Robot, dodge: bool) -> Dictionary:
	r.hp = r.max_hp
	r._mode = "closed"
	r._open_k = 0.0
	r._fired = false
	r._cd = 0.0
	r.active = true
	var hearts0 := lvl.hearts
	var start := lvl.player.global_position
	var basis := Basis(Vector3.UP, r.station.yaw)
	lvl.player.global_position = r.global_position + basis * Vector3(0, 0.05, 4.5)
	lvl.player.velocity = Vector3.ZERO
	var spot := lvl.player.global_position
	await c.frames(3)
	var t := 0.0
	var t_open := -1.0
	var t_hurt := -1.0
	var opened := 0.0
	var dodged := false
	while t < 4.0 and t_hurt < 0.0 and not (t_open >= 0.0 and t - t_open > 2.2):
		await c.frames(1)
		t += 1.0 / 60.0
		if t_open < 0.0 and r._mode == "open":
			t_open = t
		if r._mode == "open":
			opened = maxf(opened, r._open_k)
		if dodge and not dodged and r._locked:
			dodged = true
			lvl.player.global_position = spot + basis * Vector3(2.5, 0, 0)
			lvl.player.velocity = Vector3.ZERO
		if lvl.hearts < hearts0:
			t_hurt = t
	# put the player back for the next run
	lvl.player.global_position = start
	lvl.player.velocity = Vector3.ZERO
	return {"opened_at": t_open, "hurt_after": (t_hurt - t_open) if t_hurt >= 0.0 and t_open >= 0.0 else -1.0, "open": opened}


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(20, {"biome": "verdant", "encounter": "wave", "enemy": "mirror"})
	var r: Robot = lvl.gen.stations[0].robots[0]
	await c.arrive(lvl)
	await c.frames(10)
	for o in lvl.robots():
		if o != r:
			o.active = false
	r.active = false          # frozen in place: only the stat checks below
	var body := _area(r, false)
	var core := _area(r, true)
	if body == null or core == null:
		errs.append("mirror needs a plain part and a weak-spot core")
		await c.free_level(lvl)
		return errs
	var dmg: float = Registry.weapons["kunai"].damage
	# shut shell: plain and even core hits deal at most 25% of the weapon damage
	var d_body := _hit(r, body, dmg)
	if d_body > dmg * 0.25 + 0.001:
		errs.append("a closed-shell body hit dealt %.2f (want <= %.2f)" % [d_body, dmg * 0.25])
	var d_core_shut := _hit(r, core, dmg)
	if d_core_shut > dmg * 0.25 + 0.001:
		errs.append("a hit on the core behind the shut shell dealt %.2f (want <= %.2f)" % [d_core_shut, dmg * 0.25])
	# open shell: the core takes the double weak-spot damage
	r._mode = "open"
	r._open_k = 1.0
	r._fired = true           # no charge to knock off during this hit
	var hp0 := r.hp
	var d_core_open := _hit(r, core, dmg)
	if absf(d_core_open - dmg * 2.0) > 0.01:
		errs.append("an open-core hit dealt %.2f (want %.2f)" % [d_core_open, dmg * 2.0])
	if not r.dead and r.hp > hp0 - 0.1:
		errs.append("the open-core hit did not cost hp")
	if r.dead:
		# a fresh mirror for the laser tests
		await c.free_level(lvl)
		lvl = c.make_level(20, {"biome": "verdant", "encounter": "wave", "enemy": "mirror"})
		r = lvl.gen.stations[0].robots[0]
		await c.arrive(lvl)
		await c.frames(10)
		for o in lvl.robots():
			if o != r:
				o.active = false
	# the laser: shell opens, the shot is telegraphed >= 0.8 s, a sidestep after the lock dodges it
	lvl.god = false
	var dodge := await _cycle(c, lvl, r, true)
	if dodge.opened_at < 0.0:
		errs.append("the mirror never opened its shell next to the player")
	elif float(dodge.open) < 0.9:
		errs.append("the shell only opened to %.2f" % float(dodge.open))
	if float(dodge.hurt_after) >= 0.0:
		errs.append("a sidestep after the aim locked still got hit (%.2f s after opening)" % float(dodge.hurt_after))
	var stand := await _cycle(c, lvl, r, false)
	if float(stand.hurt_after) < 0.0:
		errs.append("a player standing in the beam was never hit")
	elif float(stand.hurt_after) < 0.8:
		errs.append("the laser hit only %.2f s after the shell opened (telegraph must be >= 0.8 s)" % float(stand.hurt_after))
	lvl.god = true
	if c.report.has("mirror"):
		c.report["mirror"]["closed_hit"] = snappedf(d_body, 0.01)
		c.report["mirror"]["open_core_hit"] = snappedf(d_core_open, 0.01)
		c.report["mirror"]["telegraph_s"] = snappedf(float(stand.hurt_after), 0.01)
	await c.free_level(lvl)
	return errs
