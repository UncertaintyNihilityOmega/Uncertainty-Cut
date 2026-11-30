extends RefCounted
## Foundry promise: levels 36 and 45 build with the foundry music and brute/thresher bias, stay
## readable (ambient >= 0.6), every platform deck has >= 2 hazard stripe parts, and the far scenery
## has dormant giant frames, turning cranes and gears, god rays, a molten pit and embers.

func _walk(n: Node, out: Array) -> void:
	out.append(n)
	for ch in n.get_children():
		_walk(ch, out)


func run(c) -> Array:
	var errs: Array = []
	for n in [36, 45]:
		var lvl: Level = c.make_level(n, {"biome": "foundry", "encounter": "wave", "enemy": "scout"})
		await c.frames(2)
		var all: Array = []
		_walk(lvl, all)
		var tags := {"stripe": 0, "frame": 0, "ray": 0, "crane": 0, "smelter": 0, "ember": 0, "window": 0, "vine": 0, "moss": 0, "edge_glow": 0}
		var decks := {}
		var pits := 0
		var spinners := 0
		for nd in all:
			if nd is Node3D and nd.has_meta("foundry"):
				var tag := String(nd.get_meta("foundry"))
				tags[tag] = int(tags.get(tag, 0)) + 1
				if tag == "stripe":
					var pid: int = nd.get_parent().get_instance_id()
					decks[pid] = int(decks.get(pid, 0)) + 1
			if nd.name == "SmelterPit":
				pits += 1
			if nd is Spinner:
				spinners += 1
		var sts: Array = lvl.gen.stations
		if decks.size() < sts.size():
			errs.append("level %d: only %d striped decks for %d stations" % [n, decks.size(), sts.size()])
		for pid in decks:
			if int(decks[pid]) < 2:
				errs.append("level %d: a deck has only %d hazard stripe parts" % [n, int(decks[pid])])
		if tags["frame"] < 4:
			errs.append("level %d: only %d dormant robot frames (want >= 4)" % [n, tags["frame"]])
		if tags["ray"] < 6:
			errs.append("level %d: only %d god rays (want >= 6)" % [n, tags["ray"]])
		if tags["crane"] < 3:
			errs.append("level %d: only %d cranes (want >= 3)" % [n, tags["crane"]])
		if spinners < 8:
			errs.append("level %d: only %d moving scenery parts (want >= 8)" % [n, spinners])
		if tags["smelter"] < sts.size():
			errs.append("level %d: only %d glowing smelter pots for %d stations" % [n, tags["smelter"], sts.size()])
		if tags["moss"] < sts.size() * 4:
			errs.append("level %d: only %d moss patches" % [n, tags["moss"]])
		if tags["ember"] < 10 or tags["vine"] < 10:
			errs.append("level %d: embers %d / vines %d too few" % [n, tags["ember"], tags["vine"]])
		if pits != 1:
			errs.append("level %d: %d molten pits (want 1)" % [n, pits])
		var b: BiomeDef = lvl.gen.biome
		if b.id != "foundry" or b.music != "music_foundry":
			errs.append("wrong biome/music %s / %s" % [b.id, b.music])
		if b.ambient_energy < 0.6:
			errs.append("ambient %.2f too dark (want >= 0.6)" % b.ambient_energy)
		if not (b.enemy_bias.has("brute") and b.enemy_bias.has("thresher")):
			errs.append("enemy_bias missing brute/thresher")
		var nodes: int = c.count_nodes(lvl)
		c.report["foundry_check_%d" % n] = {"decks": decks.size(), "frames": tags["frame"], "rays": tags["ray"], "cranes": tags["crane"], "embers": tags["ember"], "nodes": nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs
