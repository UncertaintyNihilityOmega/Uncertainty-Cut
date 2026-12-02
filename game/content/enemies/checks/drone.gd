extends RefCounted


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "drone"})
	var st := lvl.gen.stations[0]
	var r: Robot = st.robots[0]
	var y0 := st.center.y   # the island floor (flyers now spawn 1.5 m above it)
	await c.arrive(lvl)
	await c.frames(120)
	var lift: float = r.global_position.y + r.scale_factor * 1.0 - y0
	if lift < 2.5:
		errs.append("drone body only %.2f m above its spawn floor after 2 s (want >= 2.5)" % lift)
	# frozen drone drops, then recovers
	var yh := r.global_position.y
	r.add_status("freeze", 1.2)
	await c.frames(50)
	var drop := yh - r.global_position.y
	if drop < 0.5:
		errs.append("frozen drone did not fall (dropped %.2f m)" % drop)
	await c.frames(200)
	var back: float = r.global_position.y - y0
	if back < 1.4:
		errs.append("drone did not climb back after thawing (%.2f m over floor)" % back)
	# the dive is telegraphed: windup start -> hurt >= 0.8 s
	lvl.god = false
	var hearts0 := lvl.hearts
	var feet := lvl.player_feet()
	r.global_position = Vector3(feet.x + 2.6, y0 + 2.0, feet.z)
	r._cd = 0.0
	r.state = "hover"
	var t := 0.0
	var t_wind := -1.0
	var t_hurt := -1.0
	while t < 4.0 and t_hurt < 0.0:
		await c.frames(1)
		t += 1.0 / 60.0
		if t_wind < 0.0 and r.state == "windup":
			t_wind = t
		if lvl.hearts < hearts0:
			t_hurt = t
	if t_wind < 0.0:
		errs.append("drone never started a windup next to the player")
	elif t_hurt < 0.0:
		errs.append("drone never hit the player after its windup")
	elif t_hurt - t_wind < 0.8:
		errs.append("drone hit only %.2f s after windup start (telegraph must be >= 0.8 s)" % (t_hurt - t_wind))
	lvl.god = true
	# weak spot: one kunai hit on the tank kills it, a body hit does not
	var dmg: float = Registry.weapons["kunai"].damage
	var weak := 0
	for p in r.parts:
		for a in p.get_children():
			if a is Area3D and a.get_meta("weakspot", false):
				weak += 1
	if weak == 0:
		errs.append("drone has no weak spot part")
	var h := {"damage": dmg, "weakspot": false, "armor": 1.0, "dir": Vector3.FORWARD, "pos": r.global_position}
	r.take_hit(h)
	var body_hit: float = h.get("dealt", 0.0)
	if r.dead:
		errs.append("a plain kunai body hit (%.1f) killed a hp-%.0f drone" % [body_hit, r.max_hp])
	else:
		var hw := {"damage": dmg, "weakspot": true, "armor": 1.0, "dir": Vector3.FORWARD, "pos": r.global_position}
		r.take_hit(hw)
		if not r.dead:
			errs.append("a kunai weak-spot hit (%.1f) did not finish a drone with hp left %.1f" % [float(hw.get("dealt", 0.0)), r.hp])
	if c.report.has("drone"):
		c.report["drone"]["lift_m"] = snappedf(lift, 0.01)
		c.report["drone"]["telegraph_s"] = snappedf(t_hurt - t_wind, 0.01)
		c.report["drone"]["body_hit"] = body_hit
	await c.free_level(lvl)
	return errs
