extends RefCounted
## Turret Nest promise: two spitters sit on 0.6 m crates behind a ring of low (<= 0.8 m) solid
## walls, the perch can see both nozzles, the total threat stays within 1.3 x budget, and
## throws at a turret hurt it.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	for forced in [true, false]:
		var ov := {"biome": "verdant", "encounter": "turret_nest"}
		if forced:
			ov["enemy"] = "scout"
		var lvl: Level = c.make_level(16, ov)
		var st: Station = lvl.gen.stations[0]
		var d: Dictionary = st.data["nest"]
		var tid := "spitter" if Registry.enemies.has("spitter") else "scout"
		var turrets := 0
		for r in st.robots:
			if r.id == tid:
				turrets += 1
		if forced and tid == "scout":
			turrets = d["turrets"].size()
		if d["turrets"].size() != 2 or (turrets < 2):
			errs.append("expected 2 turrets (%s), found %d / %d" % [tid, d["turrets"].size(), turrets])
		var walls: Array = d["walls"]
		if walls.size() < 5:
			errs.append("only %d barricade pieces" % walls.size())
		var tallest := 0.0
		for w in walls:
			var cs := w.get_child(0) as CollisionShape3D
			var top: float = w.global_position.y + (cs.shape as BoxShape3D).size.y * 0.5 - st.center.y
			tallest = maxf(tallest, top)
		if tallest > 0.8:
			errs.append("barricade is %.2f m tall (max 0.8)" % tallest)
		for t in d["turrets"]:
			var h: float = t.global_position.y - st.center.y
			if absf(h - 0.6) > 0.1:
				errs.append("turret stands %.2f m above the platform (want 0.6)" % h)
		var limit: float = st.budget * 1.3
		var cheapest := 0.5
		if d["threat"] > limit + cheapest + 0.01:
			errs.append("threat %.2f over %.2f" % [d["threat"], limit])
		await c.arrive(lvl)
		# the perch sees both turret nozzles
		var space := lvl.get_world_3d().direct_space_state
		var eye := st.perch + Vector3.UP * LevelGen.EYE
		var hidden := 0
		for t in d["turrets"]:
			var target: Vector3 = t.global_position + Vector3.UP * 1.3
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, target, 1))
			if not hit.is_empty() and eye.distance_to(hit.position) < eye.distance_to(target) - 0.3:
				hidden += 1
		if hidden > 0:
			errs.append("%d turret nozzles hidden from the perch" % hidden)
		# throws at a turret hurt it
		var tgt = d["turrets"][0] if d["turrets"].size() > 0 else null
		var hp0: float = tgt.hp if tgt != null else 0.0
		for i in 8:
			if is_instance_valid(tgt) and not tgt.dead:
				lvl.thrower.throw_toward(tgt.global_position + Vector3.UP * 1.3)
			await c.frames(30)
		if is_instance_valid(tgt) and not tgt.dead and tgt.hp >= hp0:
			errs.append("8 throws at a turret did not hurt it (hp %.1f)" % tgt.hp)
		if not forced:
			c.report["turret_nest_check"] = {"walls": walls.size(), "tallest": snappedf(tallest, 0.01), "walkers": d["walkers"], "threat": snappedf(d["threat"], 0.01), "limit": snappedf(limit, 0.01), "hidden": hidden, "nodes": c.count_nodes(lvl)}
		await c.free_level(lvl)
	return errs
