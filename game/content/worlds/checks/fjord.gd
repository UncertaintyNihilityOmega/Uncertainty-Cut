extends RefCounted
## Fjord promise: levels 18 and 31 build with a bluish fog, dim cold sun, the fjord music, a frozen
## sea, snow-capped mountains, an aurora of translucent glowing boxes, warm geothermal domes,
## falling snow of at most 300 particles, and stay light.

func _walk(n: Node, out: Array) -> void:
	out.append(n)
	for ch in n.get_children():
		_walk(ch, out)


func run(c) -> Array:
	var errs: Array = []
	for n in [18, 31]:
		var lvl: Level = c.make_level(n, {"biome": "fjord", "encounter": "wave", "enemy": "scout"})
		await c.frames(2)
		var all: Array = []
		_walk(lvl, all)
		var aurora := 0
		var mountains := 0
		var domes := 0
		var snow_amount := 0
		var sea := 0
		var env: Environment = null
		for nd in all:
			if nd is WorldEnvironment:
				env = nd.environment
			elif nd is MeshInstance3D:
				var nm := String(nd.get_meta("fjord", nd.name))
				if nm == "aurora":
					aurora += 1
					var m := (nd as MeshInstance3D).material_override as StandardMaterial3D
					if m == null or absf(m.albedo_color.a - 0.35) > 0.01:
						errs.append("level %d: aurora box is not translucent (alpha 0.35)" % n)
				elif nm == "mountain":
					mountains += 1
				elif nm == "dome":
					domes += 1
				elif nm.contains("FrozenSea") and nd.mesh is PlaneMesh:
					sea += 1
			elif nd is CPUParticles3D:
				snow_amount += nd.amount
		if env == null:
			errs.append("level %d: no environment" % n)
		elif env.fog_light_color.b <= env.fog_light_color.r:
			errs.append("level %d: fog colour is not bluish (r %.2f, b %.2f)" % [n, env.fog_light_color.r, env.fog_light_color.b])
		if aurora < 24:
			errs.append("level %d: only %d aurora boxes (want >= 24)" % [n, aurora])
		if mountains < 8:
			errs.append("level %d: only %d mountains (want >= 8)" % [n, mountains])
		if domes < 2:
			errs.append("level %d: only %d geothermal domes (want >= 2)" % [n, domes])
		if sea != 1:
			errs.append("level %d: %d frozen sea planes (want 1)" % [n, sea])
		if snow_amount < 100 or snow_amount > 300:
			errs.append("level %d: snowfall has %d particles (want 100-300)" % [n, snow_amount])
		var b: BiomeDef = lvl.gen.biome
		if b.id != "fjord" or b.music != "music_fjord":
			errs.append("wrong biome/music %s / %s" % [b.id, b.music])
		if b.sun_energy > 0.65:
			errs.append("sun energy %.2f is not dim" % b.sun_energy)
		var nodes: int = c.count_nodes(lvl)
		c.report["fjord_check_%d" % n] = {"aurora": aurora, "mountains": mountains, "domes": domes, "snow": snow_amount, "nodes": nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs
