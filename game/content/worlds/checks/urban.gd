extends RefCounted
## Urban promise (rework): no plants (no part tagged plant, no green material outside robots),
## grey ground plane, long roads, wrecked cars, >= 3 building kinds, >= 2 giant robots used as
## buildings (standing at reach + radius or further, on the ground), >= 1 broken robot per
## station, city music, light haze, dust <= 60 particles, node budget.

func _scan(node: Node, tags: Dictionary, greens: Array) -> void:
	if node is Robot or node is Projectile or node is CharacterBody3D:
		return
	if node is Node3D and not (node as Node3D).visible:
		return   # hidden engine helpers (the level's green travel beacon)
	if node.has_meta("urban"):
		var k := str(node.get_meta("urban"))
		tags[k] = int(tags.get(k, 0)) + 1
	if node.has_meta("plant") or node.has_meta("flower"):
		greens.append("tagged plant: %s" % node.name)
	if node is MeshInstance3D:
		var m := (node as MeshInstance3D).material_override
		if m is StandardMaterial3D:
			var col: Color = (m as StandardMaterial3D).albedo_color
			if col.g > col.r + 0.08 and col.g > col.b + 0.08 and col.g > 0.3:
				greens.append("green part %s %s under %s at %s" % [node.name, col.to_html(), _chain(node), (node as Node3D).global_position])
	for ch in node.get_children():
		_scan(ch, tags, greens)


func _count(node: Node, key: String) -> int:
	var k := 0
	for ch in node.get_children():
		if ch.has_meta(key):
			k += 1
		k += _count(ch, key)
	return k


func _find(node: Node, nm: String) -> Node:
	for ch in node.get_children():
		if ch.name == nm:
			return ch
	return null


func run(c) -> Array:
	var errs: Array = []
	for n in [24, 33]:
		var lvl: Level = c.make_level(n, {"biome": "urban", "encounter": "wave", "enemy": "scout"})
		await c.arrive(lvl)
		var gen: LevelGen = lvl.gen
		var tags := {}
		var greens: Array = []
		_scan(lvl, tags, greens)
		if not greens.is_empty():
			errs.append("level %d: %d plant-like parts, e.g. %s" % [n, greens.size(), greens[0]])
		var roads := int(tags.get("road", 0))
		var cars := int(tags.get("car", 0))
		var giants := int(tags.get("giant", 0))
		var kinds := 0
		for k in ["tower", "block", "giant", "deck"]:
			if int(tags.get(k, 0)) > 0:
				kinds += 1
		if roads < 3:
			errs.append("level %d: only %d road parts (want >= 3)" % [n, roads])
		if cars < 4:
			errs.append("level %d: only %d cars (want >= 4)" % [n, cars])
		if giants < 2:
			errs.append("level %d: only %d giant robot buildings (want >= 2)" % [n, giants])
		if kinds < 3:
			errs.append("level %d: only %d building kinds (want >= 3)" % [n, kinds])
		# every station: a road strip, >= 2 cars, a ruin or giant part
		var robots := 0
		for st in gen.stations:
			robots += _count(st, "broken_robot")
			var sc := {}
			_scan(st, sc, [])
			if int(sc.get("road", 0)) < 1:
				errs.append("level %d: station %d has no road strip" % [n, st.index])
			if int(sc.get("car", 0)) < 2:
				errs.append("level %d: station %d has %d cars (want >= 2)" % [n, st.index, int(sc.get("car", 0))])
			if int(sc.get("tower", 0)) + int(sc.get("block", 0)) + int(sc.get("giantpart", 0)) < 1:
				errs.append("level %d: station %d has no ruin or giant part" % [n, st.index])
		var avg := float(robots) / maxf(1.0, gen.stations.size())
		if avg < 1.0:
			errs.append("level %d: only %.2f broken robots per station (want >= 1)" % [n, avg])
		# ground plane is grey (low saturation) and named Ground
		var ground := _find(lvl, "Ground")
		if ground == null:
			ground = _find(gen.root, "Ground")
		if ground == null:
			errs.append("level %d: no Ground plane" % n)
		else:
			var gm := (ground as MeshInstance3D).material_override as StandardMaterial3D
			if gm == null or gm.albedo_color.s > 0.12:
				errs.append("level %d: ground is not grey" % n)
		# buildings: outside the station reach, on the ground, giants tall
		var bs := gen.level_bounds().size
		var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
		var ctr := gen.center_of_level()
		var ground_y := gen.kill_y - 6.0
		var tallest := 0.0
		var stack: Array = [lvl]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			for ch in nd.get_children():
				stack.append(ch)
			if nd is Node3D and nd.has_meta("urban") and str(nd.get_meta("urban")) in ["tower", "block", "giant", "deck"] and nd.has_meta("rad"):
				var gp: Vector3 = (nd as Node3D).global_position
				if nd.get_parent() is Station:
					continue
				var dist := Vector2(gp.x - ctr.x, gp.z - ctr.z).length()
				var rad: float = float(nd.get_meta("rad"))
				if dist < reach + rad * 0.5:
					errs.append("level %d: %s at %.0f m with radius %.0f is inside the reach %.0f" % [n, nd.get_meta("urban"), dist, rad, reach])
				if gp.y > ground_y + 0.6:
					errs.append("level %d: %s floats %.1f m over the ground" % [n, nd.get_meta("urban"), gp.y - ground_y])
				if str(nd.get_meta("urban")) == "giant":
					tallest = maxf(tallest, float(nd.get_meta("height")))
		if giants >= 1 and tallest < 40.0:
			errs.append("level %d: tallest giant only %.0f m" % [n, tallest])
		# dust, theme, node budget
		var dust := 0
		for ch in lvl.get_children():
			if ch is CPUParticles3D:
				dust += (ch as CPUParticles3D).amount
		if dust < 10 or dust > 60:
			errs.append("level %d: %d dust particles (want 10-60)" % [n, dust])
		var b: BiomeDef = gen.biome
		if b.id != "urban":
			errs.append("level %d built biome %s" % [n, b.id])
		if b.music != "music_city":
			errs.append("wrong music %s" % b.music)
		if b.fog_density > 0.007:
			errs.append("fog density %.4f too thick" % b.fog_density)
		if not (b.enemy_bias.has("shieldbot") and b.enemy_bias.has("spitter")):
			errs.append("enemy_bias missing shieldbot/spitter")
		var nodes: int = c.count_nodes(lvl)
		var city_nodes := 0
		var cn := _find(gen.root, "City")
		if cn == null:
			cn = _find(lvl, "City")
		if cn != null:
			city_nodes = c.count_nodes(cn)
		var big := []
		for ch in gen.root.get_children():
			var cc: int = c.count_nodes(ch)
			if cc > 60:
				big.append("%s:%d" % [ch.name, cc])
		c.report["urban_big_%d" % n] = big
		var st_nodes := 0
		for st in gen.stations:
			st_nodes += c.count_nodes(st)
		c.report["urban_check_%d" % n] = {"roads": roads, "cars": cars, "giants": giants, "kinds": kinds, "robots_avg": avg, "dust": dust, "nodes": nodes, "city_nodes": city_nodes, "station_nodes": st_nodes}
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		await c.free_level(lvl)
	return errs


func _chain(node: Node) -> String:
	var s := ""
	var p := node.get_parent()
	while p != null and s.length() < 200:
		s += "%s(%s)<" % [p.name, p.get_class() if p.get_script() == null else str(p.get_script().resource_path.get_file())]
		p = p.get_parent()
	return s
