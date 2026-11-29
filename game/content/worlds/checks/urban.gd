extends RefCounted
## Urban promise: >= 10 towers taller than 20 m in the backdrop, >= 1 broken robot per
## station on average, a structure (glass stub or scrapyard) at every station, dust
## (<= 60 particles), city music, light haze, node budget.

func _count(node: Node, key: String) -> int:
	var k := 0
	for ch in node.get_children():
		if ch.has_meta(key):
			k += 1
		k += _count(ch, key)
	return k


func run(c) -> Array:
	var errs: Array = []
	for n in [24, 31]:
		var lvl: Level = c.make_level(n, {"biome": "urban", "encounter": "wave", "enemy": "scout"})
		await c.arrive(lvl)
		var sts: Array = lvl.gen.stations
		var robots := 0
		var structs := 0
		for st in sts:
			robots += _count(st, "broken_robot")
			var has := _count(st, "tower_stub") + _count(st, "scrapyard")
			if has < 1:
				errs.append("level %d: station %d has no glass stub or scrapyard" % [n, st.index])
			structs += has
		var avg := float(robots) / maxf(1.0, sts.size())
		if avg < 1.0:
			errs.append("level %d: only %.2f broken robots per station (want >= 1)" % [n, avg])
		var towers := 0
		var dust := 0
		for ch in lvl.get_children():
			if ch is MeshInstance3D and ch.has_meta("tower") and ch.mesh is BoxMesh:
				if (ch.mesh as BoxMesh).size.y > 20.0:
					towers += 1
			elif ch is CPUParticles3D:
				dust += (ch as CPUParticles3D).amount
		if towers < 10:
			errs.append("level %d: only %d towers taller than 20 m (want >= 10)" % [n, towers])
		if dust < 10 or dust > 60:
			errs.append("level %d: %d dust particles (want 10-60)" % [n, dust])
		var b: BiomeDef = lvl.gen.biome
		if b.id != "urban":
			errs.append("level %d built biome %s" % [n, b.id])
		if b.music != "music_city":
			errs.append("wrong music %s" % b.music)
		if b.fog_density > 0.007:
			errs.append("fog density %.4f too thick" % b.fog_density)
		if not (b.enemy_bias.has("shieldbot") and b.enemy_bias.has("spitter")):
			errs.append("enemy_bias missing shieldbot/spitter")
		var nodes: int = c.count_nodes(lvl)
		c.report["urban_check_%d" % n] = {"towers": towers, "robots_avg": avg, "structures": structs, "dust": dust, "nodes": nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs
