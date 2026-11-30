extends RefCounted
## Long Shot promise: 3-4 solid pillars 2-4 m tall and 1.2 m wide, at least half the robots start
## 2 m or more above the platform, they hold at first, wake when hit, and all come down in the end.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	for forced in [true, false]:
		var ov := {"biome": "verdant", "encounter": "sniper"}
		if forced:
			ov["enemy"] = "scout"
		var lvl: Level = c.make_level(19, ov)
		var st: Station = lvl.gen.stations[0]
		var d: Dictionary = st.data["sniper"]
		var pillars: Array = d["pillars"]
		if pillars.size() < 3 or pillars.size() > 4:
			errs.append("%d pillars (want 3-4)" % pillars.size())
		for i in pillars.size():
			var cs := pillars[i].get_child(0) as CollisionShape3D
			var sz: Vector3 = (cs.shape as BoxShape3D).size
			var h: float = d["heights"][i]
			if h < 2.0 or h > 4.0:
				errs.append("pillar %d is %.2f m high (want 2-4)" % [i, h])
			if absf(sz.x - 1.2) > 0.01 or absf(sz.z - 1.2) > 0.01:
				errs.append("pillar %d is %.2f x %.2f wide (want 1.2)" % [i, sz.x, sz.z])
		var high := 0
		for r in st.robots:
			if r.global_position.y - st.center.y >= 2.0:
				high += 1
		if st.robots.size() > 0 and high * 2 < st.robots.size():
			errs.append("only %d of %d robots start 2 m or more above the platform" % [high, st.robots.size()])
		await c.arrive(lvl)
		await c.frames(30)
		var still := 0
		for e in d["held"]:
			if is_instance_valid(e["r"]) and not e["r"].active:
				still += 1
		if d["held"].size() > 0 and still == 0:
			errs.append("robots on the pillars do not hold their post")
		# a hit wakes a robot at once
		if d["held"].size() > 0:
			var target = d["held"][0]["r"]
			for i in 6:
				if is_instance_valid(target) and not target.dead and not target.active:
					lvl.thrower.throw_toward(target.global_position + Vector3.UP * 1.1)
				await c.frames(20)
				if not is_instance_valid(target) or target.dead or target.hp < target.max_hp:
					break
			if is_instance_valid(target) and not target.dead and target.hp < target.max_hp and not target.active:
				errs.append("a hit robot stayed asleep on its pillar")
		# after the hold everybody is awake
		await c.frames(int(60.0 * 3.0))
		for r in st.robots:
			if is_instance_valid(r) and not r.dead and not r.active:
				errs.append("a robot is still held after the hold time")
				break
		if not forced:
			c.report["sniper_check"] = {"pillars": pillars.size(), "robots": st.robots.size(), "high": high, "heights": d["heights"].map(func(x): return snappedf(x, 0.1)), "nodes": c.count_nodes(lvl)}
		await c.free_level(lvl)
	return errs
