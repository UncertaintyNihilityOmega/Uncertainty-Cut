extends RefCounted


func _area(r: Robot, want_weak: bool, min_armor: float) -> Area3D:
	for p in r.parts:
		for a in p.get_children():
			if a is Area3D and bool(a.get_meta("weakspot", false)) == want_weak and float(a.get_meta("armor", 1.0)) >= min_armor:
				return a
	return null


func _hit(r: Robot, a: Area3D, dmg: float) -> float:
	var h := {"damage": dmg, "weakspot": a.get_meta("weakspot", false), "armor": a.get_meta("armor", 1.0),
		"dir": Vector3.FORWARD, "pos": r.global_position + Vector3.UP, "knockback": 0.0,
		"part": a.get_meta("part"), "robot": r, "projectile": null, "killed": false}
	r.take_hit(h)
	return float(h.get("dealt", 0.0))


## One rev-and-rush with the player standing 5 m in front, or sidestepping 3 m once the line is locked.
func _cycle(c, lvl: Level, r: Robot, dodge: bool) -> Dictionary:
	r.hp = r.max_hp
	r._mode = "stalk"
	r._cd = 0.0
	r._hit_done = false
	r.active = true
	var hearts0 := lvl.hearts
	var start := lvl.player.global_position
	var basis := Basis(Vector3.UP, r.station.yaw)
	lvl.player.global_position = r.global_position + basis * Vector3(0, 0.05, 5.0)
	lvl.player.velocity = Vector3.ZERO
	var spot := lvl.player.global_position
	await c.frames(2)
	var t := 0.0
	var t_rev := -1.0
	var t_hurt := -1.0
	var t_rush := -1.0
	var p_rush := Vector3.ZERO
	var rush_speed := 0.0
	var dodged := false
	while t < 7.0 and t_hurt < 0.0 and not (r._mode == "recover"):
		await c.frames(1)
		t += 1.0 / 60.0
		if t_rev < 0.0 and r._mode == "rev":
			t_rev = t
		if t_rush < 0.0 and r._mode == "rush":
			t_rush = t
			p_rush = r.global_position
		if t_rush >= 0.0 and rush_speed == 0.0 and t - t_rush >= 0.5:
			rush_speed = (r.global_position - p_rush).length() / (t - t_rush)
		if dodge and not dodged and r._locked:
			dodged = true
			lvl.player.global_position = spot + basis * Vector3(3.0, 0, 0)
			lvl.player.velocity = Vector3.ZERO
		if lvl.hearts < hearts0:
			t_hurt = t
	lvl.player.global_position = start
	lvl.player.velocity = Vector3.ZERO
	return {"rev_at": t_rev, "hurt_after": (t_hurt - t_rev) if t_hurt >= 0.0 and t_rev >= 0.0 else -1.0, "rush_speed": rush_speed}


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(27, {"biome": "verdant", "encounter": "wave", "enemy": "thresher"})
	var r: Robot = lvl.gen.stations[0].robots[0]
	await c.arrive(lvl)
	await c.frames(10)
	for o in lvl.robots():
		if o != r:
			o.active = false
	r.active = false
	var roller := _area(r, false, 5.5)
	var tank := _area(r, true, 1.0)
	if roller == null or tank == null:
		errs.append("thresher needs an armor>=6 blade roller and a weak-spot fuel tank")
		await c.free_level(lvl)
		return errs
	if float(tank.get_meta("armor", 1.0)) > 1.0:
		errs.append("the fuel tank (weak spot) must not be armoured")
	var dmg: float = Registry.weapons["kunai"].damage
	var d_roller := _hit(r, roller, dmg)
	if d_roller > dmg / 5.0 + 0.001:
		errs.append("a hit on the blade roller dealt %.2f (want <= %.2f, 1/5 of %.1f)" % [d_roller, dmg / 5.0, dmg])
	var d_tank := _hit(r, tank, dmg)
	if absf(d_tank - dmg * 2.0) > 0.01:
		errs.append("a hit on the fuel tank dealt %.2f (want %.2f, double)" % [d_tank, dmg * 2.0])
	# the rev is telegraphed >= 0.6 s (melee rule); a sidestep after the lock dodges the rush
	lvl.god = false
	var dodge := await _cycle(c, lvl, r, true)
	if dodge.rev_at < 0.0:
		errs.append("the thresher never started revving with the player 5 m away")
	if float(dodge.hurt_after) >= 0.0:
		errs.append("a 3 m sidestep after the lock still got hit")
	var stand := await _cycle(c, lvl, r, false)
	if float(stand.hurt_after) < 0.0:
		errs.append("a player standing in the rush path was never hit")
	elif float(stand.hurt_after) < 1.0:
		errs.append("the rush hit only %.2f s after revving began (telegraph must be >= 0.6 s, plan says 1.5 s rev)" % float(stand.hurt_after))
	if float(stand.rush_speed) < 3.0 or float(stand.rush_speed) > 4.6:
		errs.append("rush speed %.2f m/s (want about 4)" % float(stand.rush_speed))
	lvl.god = true
	if c.report.has("thresher"):
		c.report["thresher"]["roller_hit"] = snappedf(d_roller, 0.01)
		c.report["thresher"]["tank_hit"] = snappedf(d_tank, 0.01)
		c.report["thresher"]["telegraph_s"] = snappedf(float(stand.hurt_after), 0.01)
		c.report["thresher"]["rush_ms"] = snappedf(float(stand.rush_speed), 0.01)
	await c.free_level(lvl)
	return errs
