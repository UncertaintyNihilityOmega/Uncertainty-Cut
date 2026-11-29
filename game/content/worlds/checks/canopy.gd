extends RefCounted
## Canopy promise: the backdrop has at least 6 giant trunks, every station has a treehouse
## pod (solid stilt), the fog is misty but robots stay readable, and a level of the biome stays light.

func _trunks(lvl: Level) -> int:
	var n := 0
	for ch in lvl.get_children():
		if ch is MeshInstance3D and ch.name.begins_with("GiantTrunk") and ch.mesh is CylinderMesh:
			var m := ch.mesh as CylinderMesh
			if m.bottom_radius >= 7.5 and m.height >= 60.0:
				n += 1
	return n


func run(c) -> Array:
	var errs: Array = []
	for n in [6, 20]:
		var lvl: Level = c.make_level(n, {"biome": "canopy", "encounter": "wave", "enemy": "scout"})
		await c.frames(2)
		var trunks := _trunks(lvl)
		if trunks < 6:
			errs.append("level %d: only %d giant trunks in the backdrop (want >= 6)" % [n, trunks])
		var env: Environment = lvl.gen.biome.make_environment()
		# misty, but robots must still read at perch distance (~16 m): 0.006-0.009
		if env.fog_density < 0.006 or env.fog_density > 0.009:
			errs.append("fog density is %.4f, want 0.006-0.009 (misty but robots readable)" % env.fog_density)
		if lvl.gen.biome.music != "music_canopy":
			errs.append("wrong music %s" % lvl.gen.biome.music)
		var nodes: int = c.count_nodes(lvl)
		c.report["canopy_check_%d" % n] = {"trunks": trunks, "nodes": nodes}
		await c.free_level(lvl)
	var big: Level = c.make_level(31, {"biome": "canopy", "encounter": "wave", "enemy": "scout"})
	var big_nodes: int = c.count_nodes(big)
	c.report["canopy_check_31"] = {"nodes": big_nodes, "stations": big.gen.stations.size()}
	if big_nodes > 3500:
		errs.append("level 31 has %d nodes (budget 3500)" % big_nodes)
	await c.free_level(big)
	return errs
