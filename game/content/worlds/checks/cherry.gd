extends RefCounted
## Cherry promise: >= 6 blossom clusters per station on average, a structure at every
## station, falling petals (<= 60 particles), pink sky and canopy music, light levels.

func _count(node: Node, nm: String) -> int:
	var k := 0
	for ch in node.get_children():
		if ch.has_meta(nm):
			k += 1
		k += _count(ch, nm)
	return k


func run(c) -> Array:
	var errs: Array = []
	for n in [21, 28]:
		var lvl: Level = c.make_level(n, {"biome": "cherry", "encounter": "wave", "enemy": "scout"})
		await c.arrive(lvl)
		var sts: Array = lvl.gen.stations
		var blossoms := 0
		for st in sts:
			blossoms += _count(st, "blossom")
		var avg := float(blossoms) / maxf(1.0, sts.size())
		if avg < 6.0:
			errs.append("level %d: only %.1f blossom clusters per station (want >= 6)" % [n, avg])
		var petals := 0
		for ch in lvl.get_children():
			if ch is CPUParticles3D:
				petals += (ch as CPUParticles3D).amount
		if petals < 20 or petals > 60:
			errs.append("level %d: %d falling-petal particles (want 20-60)" % [n, petals])
		var b: BiomeDef = lvl.gen.biome
		if b.id != "cherry":
			errs.append("level %d built biome %s" % [n, b.id])
		if b.music != "music_canopy":
			errs.append("wrong music %s" % b.music)
		if b.fog_density > 0.007:
			errs.append("fog density %.4f too thick" % b.fog_density)
		if not (b.enemy_bias.has("drone") and b.enemy_bias.has("spitter")):
			errs.append("enemy_bias missing drone/spitter")
		var nodes: int = c.count_nodes(lvl)
		c.report["cherry_check_%d" % n] = {"blossom_avg": avg, "petals": petals, "nodes": nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs
