extends RefCounted
## Crimson promise: a volcano taller than 40 m with a glowing crater, crimson trees and ember
## rocks at the stations, embers (<= 60 particles), foundry music, light levels.

func _count(node: Node, key: String) -> int:
	var k := 0
	for ch in node.get_children():
		if ch.has_meta(key):
			k += 1
		k += _count(ch, key)
	return k


func run(c) -> Array:
	var errs: Array = []
	for n in [27, 34]:
		var lvl: Level = c.make_level(n, {"biome": "crimson", "encounter": "wave", "enemy": "scout"})
		await c.arrive(lvl)
		var vol_h := 0.0
		var craters := 0
		var embers := 0
		for ch in lvl.get_children():
			if ch is MeshInstance3D:
				if ch.name == "Volcano" and ch.mesh is CylinderMesh:
					vol_h = maxf(vol_h, (ch.mesh as CylinderMesh).height)
				elif ch.name == "Crater":
					craters += 1
			elif ch is CPUParticles3D:
				embers += (ch as CPUParticles3D).amount
		if vol_h <= 40.0:
			errs.append("level %d: volcano height %.1f m (want > 40)" % [n, vol_h])
		if craters < 1:
			errs.append("level %d: no glowing crater" % n)
		if embers < 20 or embers > 60:
			errs.append("level %d: %d ember particles (want 20-60)" % [n, embers])
		var crowns := 0
		var rocks := 0
		var sts: Array = lvl.gen.stations
		for st in sts:
			crowns += _count(st, "crown")
			rocks += _count(st, "ember")
		if float(crowns) / maxf(1.0, sts.size()) < 6.0:
			errs.append("level %d: %d crimson crowns over %d stations (want >= 6 each)" % [n, crowns, sts.size()])
		if rocks < sts.size() * 2:
			errs.append("level %d: only %d ember rocks" % [n, rocks])
		var b: BiomeDef = lvl.gen.biome
		if b.id != "crimson":
			errs.append("level %d built biome %s" % [n, b.id])
		if b.music != "music_foundry":
			errs.append("wrong music %s" % b.music)
		if not (b.enemy_bias.has("brute") and b.enemy_bias.has("bomber")):
			errs.append("enemy_bias missing brute/bomber")
		var nodes: int = c.count_nodes(lvl)
		c.report["crimson_check_%d" % n] = {"volcano_h": vol_h, "crowns": crowns, "embers": embers, "nodes": nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs
