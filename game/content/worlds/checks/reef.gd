extends RefCounted
## Reef promise: levels 30 and 40 build with the reef sky, low orange sun, the reef music, a cloud
## sea below (no water plane), at least 5 glowing jellyfish, coral islands, mantas and bioluminescent
## spots, and stay light.

func _walk(n: Node, out: Array) -> void:
	out.append(n)
	for ch in n.get_children():
		_walk(ch, out)


func run(c) -> Array:
	var errs: Array = []
	for n in [30, 40]:
		var lvl: Level = c.make_level(n, {"biome": "reef", "encounter": "wave", "enemy": "scout"})
		await c.frames(2)
		var all: Array = []
		_walk(lvl, all)
		var jelly := 0
		var clouds := 0
		var spires := 0
		var spots := 0
		var floors := 0
		var spinners := 0
		for nd in all:
			if nd is MeshInstance3D:
				var tag := String(nd.get_meta("reef", ""))
				if tag == "jelly":
					var m := (nd as MeshInstance3D).material_override as StandardMaterial3D
					if m != null and m.emission_enabled:
						jelly += 1
				elif tag == "cloud":
					clouds += 1
				elif tag == "spire":
					spires += 1
				elif tag == "spot":
					spots += 1
				elif nd.name == "CloudFloor":
					floors += 1
			elif nd is Spinner:
				spinners += 1
		if jelly < 5:
			errs.append("level %d: only %d glowing jellyfish (want >= 5)" % [n, jelly])
		if clouds < 20:
			errs.append("level %d: only %d cloud puffs (want >= 20)" % [n, clouds])
		if floors != 1:
			errs.append("level %d: %d cloud floors (want 1)" % [n, floors])
		if spires < 8:
			errs.append("level %d: only %d coral spires on islands (want >= 8)" % [n, spires])
		if spots < 20:
			errs.append("level %d: only %d bioluminescent spots (want >= 20)" % [n, spots])
		if spinners < 20:
			errs.append("level %d: only %d moving scenery parts (want >= 20)" % [n, spinners])
		var b: BiomeDef = lvl.gen.biome
		if b.id != "reef" or b.music != "music_reef":
			errs.append("wrong biome/music %s / %s" % [b.id, b.music])
		if b.sun_pitch < -20.0 or b.sun_pitch > -5.0 or b.sun_color.r < b.sun_color.b:
			errs.append("sun is not low and orange (pitch %.1f)" % b.sun_pitch)
		var nodes: int = c.count_nodes(lvl)
		c.report["reef_check_%d" % n] = {"jelly": jelly, "clouds": clouds, "spires": spires, "spots": spots, "spinners": spinners, "nodes": nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs
