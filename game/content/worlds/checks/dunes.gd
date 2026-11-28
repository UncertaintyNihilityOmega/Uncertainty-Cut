extends RefCounted
## Dunes promise: the backdrop has a solar tower taller than 30 m with a receiver, a field
## of mirrors, the fog is thin, the music is right, and levels stay light.

func run(c) -> Array:
	var errs: Array = []
	for n in [12, 25]:
		var lvl: Level = c.make_level(n, {"biome": "dunes", "encounter": "wave", "enemy": "scout"})
		await c.frames(2)
		var tower_h := 0.0
		var receivers := 0
		var mirrors := 0
		for ch in lvl.get_children():
			if ch is MeshInstance3D:
				if ch.name == "SolarTower" and ch.mesh is CylinderMesh:
					tower_h = maxf(tower_h, (ch.mesh as CylinderMesh).height)
				elif ch.name == "Receiver":
					receivers += 1
				elif ch.mesh is BoxMesh and (ch.mesh as BoxMesh).size.is_equal_approx(Vector3(6.0, 0.2, 4.2)):
					mirrors += 1
		if tower_h <= 30.0:
			errs.append("level %d: solar tower height %.1f m (want > 30)" % [n, tower_h])
		if receivers < 1:
			errs.append("level %d: no glowing receiver on the tower" % n)
		if mirrors < 40:
			errs.append("level %d: only %d heliostat mirrors (want >= 40)" % [n, mirrors])
		var b: BiomeDef = lvl.gen.biome
		if b.music != "music_dunes":
			errs.append("wrong music %s" % b.music)
		if b.fog_density > 0.005:
			errs.append("fog density %.4f is too thick for a desert" % b.fog_density)
		var nodes: int = c.count_nodes(lvl)
		c.report["dunes_check_%d" % n] = {"tower_h": tower_h, "mirrors": mirrors, "nodes": nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs
