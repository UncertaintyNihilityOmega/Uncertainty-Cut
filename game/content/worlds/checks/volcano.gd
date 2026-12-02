extends RefCounted
## Volcano promise: Islands build (no green, burned trees without crowns, lava sea, far volcano), the Open World
## data (world_entry, world_meshes, world_prop), the Obsidian Forge landmark and the gigantic hollow volcano
## (tunnel open, hall, empty Lava Scythe spot, node and shape budgets). Builders are called through .call so the
## check also runs before the engine adds the Open World hook to BiomeDef.

func _scan(node: Node, tags: Dictionary, greens: Array) -> void:
	if node is Robot or node is Projectile or node is CharacterBody3D:
		return
	if node is Node3D and not (node as Node3D).visible:
		return
	if node.has_meta("volcano"):
		var k := str(node.get_meta("volcano"))
		tags[k] = int(tags.get(k, 0)) + 1
	if node.has_meta("plant") or node.has_meta("flower") or node.has_meta("crown"):
		greens.append("tagged plant or crown: %s" % node.name)
	if node is MeshInstance3D:
		var m := (node as MeshInstance3D).material_override
		if m is StandardMaterial3D:
			var col: Color = (m as StandardMaterial3D).albedo_color
			if col.g > col.r + 0.08 and col.g > col.b + 0.08 and col.g > 0.3:
				greens.append("green part %s %s" % [node.name, col.to_html()])
	for ch in node.get_children():
		_scan(ch, tags, greens)


func _find_meta(node: Node, key: String, value: String) -> Node:
	if node.has_meta(key) and str(node.get_meta(key)) == value:
		return node
	for ch in node.get_children():
		var r := _find_meta(ch, key, value)
		if r != null:
			return r
	return null


func _collect(node: Node, out: Array, cls: String) -> void:
	if node.is_class(cls):
		out.append(node)
	for ch in node.get_children():
		_collect(ch, out, cls)


func run(c) -> Array:
	var errs: Array = []
	var data := {}
	# ---------------------------------------------------------------- Islands levels
	for n in [24, 33]:
		var lvl: Level = c.make_level(n, {"biome": "volcano", "encounter": "wave", "enemy": "scout"})
		await c.arrive(lvl)
		var gen: LevelGen = lvl.gen
		var tags := {}
		var greens: Array = []
		_scan(lvl, tags, greens)
		if not greens.is_empty():
			errs.append("level %d: %d plant-like parts, e.g. %s" % [n, greens.size(), greens[0]])
		var trees := 0
		for st in gen.stations:
			var sc := {}
			_scan(st, sc, [])
			trees += int(sc.get("burnt_tree", 0))
		var avg := float(trees) / maxf(1.0, gen.stations.size())
		if avg < 2.0:
			errs.append("level %d: %.2f burned trees per station (want >= 2)" % [n, avg])
		var vents := int(tags.get("vent", 0))
		if vents > 2:
			errs.append("level %d: %d steaming vents (max 2)" % [n, vents])
		var sea: Node = gen.root.get_node_or_null("Lava")
		if sea == null:
			errs.append("level %d: no lava sea named Lava" % n)
		else:
			var sm := (sea as MeshInstance3D).material_override as StandardMaterial3D
			if sm == null or not sm.emission_enabled:
				errs.append("level %d: the lava sea does not glow" % n)
		var bs := gen.level_bounds().size
		var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
		var ctr := gen.center_of_level()
		var vol := _find_meta(gen.root, "volcano", "mountain") as Node3D
		var vdist := 0.0
		if vol == null:
			errs.append("level %d: no far volcano" % n)
		else:
			vdist = Vector2(vol.global_position.x - ctr.x, vol.global_position.z - ctr.z).length()
			var rad: float = float(vol.get_meta("rad"))
			if vdist < reach + rad * 0.5:
				errs.append("level %d: volcano at %.0f m with radius %.0f is inside the reach %.0f" % [n, vdist, rad, reach])
		var nodes: int = c.count_nodes(lvl)
		if nodes > 3500:
			errs.append("level %d has %d nodes (budget 3500)" % [n, nodes])
		var b: BiomeDef = gen.biome
		if b.id != "volcano":
			errs.append("level %d built biome %s" % [n, b.id])
		if b.music != "music_foundry":
			errs.append("wrong music %s" % b.music)
		var lights: Array = []
		_collect(lvl, lights, "OmniLight3D")
		_collect(lvl, lights, "SpotLight3D")
		if lights.size() > gen.stations.size():
			errs.append("level %d: %d extra lights" % [n, lights.size()])
		data["islands_%d" % n] = {"nodes": nodes, "trees_per_station": avg, "vents": vents, "volcano_dist": int(vdist), "reach": int(reach)}
		await c.free_level(lvl)
	# ---------------------------------------------------------------- Open World data (needs a biome instance)
	var lv: Level = c.make_level(24, {"biome": "volcano", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lv)
	var bd: BiomeDef = lv.gen.biome
	var e: Dictionary = bd.call("world_entry")
	if e.get("liquid", "") != "lava":
		errs.append("world_entry liquid is %s" % str(e.get("liquid", "")))
	if e.get("plant", "") != "amber":
		errs.append("world_entry plant is %s" % str(e.get("plant", "")))
	if int(e.get("plants_per_square", 0)) < 2:
		errs.append("plants_per_square %s (want >= 2)" % str(e.get("plants_per_square", 0)))
	if not is_equal_approx(float(e.get("feature_chance", 0.0)), 0.2):
		errs.append("feature_chance %s (want 0.2)" % str(e.get("feature_chance", 0.0)))
	for key in ["id", "name", "music", "t", "m", "base", "amp", "rough", "top", "top2", "cliff", "sand", "sky_top", "sky_horizon", "sky_ground", "fog", "sun", "props", "bias", "landmark", "feature_radius", "no_flora"]:
		if not e.has(key):
			errs.append("world_entry lacks key %s" % key)
	var props: Dictionary = e.get("props", {})
	if not props.has("burnt_tree"):
		errs.append("props lack burnt_tree")
	for bad in ["tree", "tall", "pine", "blossom", "flower", "mushroom", "cactus"]:
		if props.has(bad):
			errs.append("props contain %s" % bad)
	var meshes: Dictionary = bd.call("world_meshes")
	if meshes.size() > 4:
		errs.append("%d new parts (max 4)" % meshes.size())
	var known: Array = WorldGen.shared_props().meshes.keys()
	for part in meshes.keys():
		var pd: Dictionary = meshes[part]
		if pd.get("mesh") == null or not (str(pd.get("mat", "")) in ["mat", "glossy", "lit"]):
			errs.append("world_meshes part %s is malformed" % part)
		known.append(part)
	var puts_count := {}
	for kind in ["burnt_tree", "obsidian", "stump", "patch"]:
		var total := 0
		var trunk_shapes := 0
		for seed_i in 40:
			var rng := RandomNumberGenerator.new()
			rng.seed = 1000 + seed_i
			var puts: Array = []
			var shapes: Array = []
			var put := func(part: String, xf: Transform3D, col: Color) -> void:
				puts.append([part, xf, col])
			bd.call("world_prop", put, shapes, kind, Vector3(10, 5, 20), rng.randf() * TAU, rng.randf_range(0.8, 1.2), rng)
			if puts.is_empty():
				errs.append("%s put nothing (seed %d)" % [kind, seed_i])
				break
			total += puts.size()
			for p in puts:
				var col: Color = p[2]
				if col.g > col.r + 0.08 and col.g > col.b + 0.08:
					errs.append("%s has a green colour %s" % [kind, col.to_html()])
				if not (p[0] in known):
					errs.append("%s uses unknown part %s" % [kind, p[0]])
				if p[0] == "crown":
					errs.append("%s puts a crown" % kind)
			for sh in shapes:
				if not (sh[0] in ["trunk", "rock", "box"]):
					errs.append("%s: unknown shape kind %s" % [kind, sh[0]])
				if sh[0] == "trunk":
					trunk_shapes += 1
		puts_count[kind] = total
		if kind == "burnt_tree" and trunk_shapes < 20:
			errs.append("burnt_tree: only %d trunk shapes in 40 trees (fallen logs are rare)" % trunk_shapes)
	# ---------------------------------------------------------------- the Obsidian Forge
	var lroot := Node3D.new()
	var lbody := StaticBody3D.new()
	lroot.add_child(lbody)
	var lrng := RandomNumberGenerator.new()
	lrng.seed = 7
	bd.call("build_world_landmark", lroot, lbody, lrng, {"id": "t", "kind": "forge", "yaw": 0.0})
	var lnodes: int = c.count_nodes(lroot)
	var lshapes: Array = []
	_collect(lbody, lshapes, "CollisionShape3D")
	if lnodes > 120:
		errs.append("landmark has %d nodes (max 120)" % lnodes)
	if lshapes.size() > 25:
		errs.append("landmark has %d shapes (max 25)" % lshapes.size())
	var llights: Array = []
	_collect(lroot, llights, "OmniLight3D")
	_collect(lroot, llights, "SpotLight3D")
	if not llights.is_empty():
		errs.append("landmark has lights")
	var smoke: Array = []
	_collect(lroot, smoke, "CPUParticles3D")
	for s in smoke:
		if (s as CPUParticles3D).amount > 12:
			errs.append("landmark smoke has %d particles (max 12)" % (s as CPUParticles3D).amount)
	if smoke.is_empty():
		errs.append("landmark has no chimney smoke")
	for cs in lshapes:
		var sz: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size
		var bb: AABB = (cs as CollisionShape3D).transform * AABB(-sz * 0.5, sz)
		# the Pod stands at the origin: keep a 1.2 m circle free above the apron
		if bb.end.y > 0.3 and bb.position.y < 2.5 and Vector2(clampf(0.0, bb.position.x, bb.end.x), clampf(0.0, bb.position.z, bb.end.z)).length() < 1.2:
			errs.append("a landmark solid blocks the Pod spot at %s" % str(bb))
	lroot.free()
	# ---------------------------------------------------------------- the gigantic volcano
	var foot := 6.0
	var frng := RandomNumberGenerator.new()
	frng.seed = 11
	var vf: Node3D = bd.call("build_world_feature", {"pos": Vector3(0, -400, 0), "foot": foot, "yaw": 0.0, "id": "t"}, frng)
	lv.add_child(vf)
	await c.frames(3)
	var o := vf.global_position
	var fnodes: int = c.count_nodes(vf)
	var fshapes: Array = []
	_collect(vf, fshapes, "CollisionShape3D")
	var fh: float = float(vf.get_meta("height", 0.0))
	if fh < 80.0:
		errs.append("volcano height %.0f m (want >= 80)" % fh)
	if fnodes > 300:
		errs.append("volcano has %d nodes (max 300)" % fnodes)
	if fshapes.size() > 80:
		errs.append("volcano has %d collision shapes (max 80)" % fshapes.size())
	for cs in fshapes:
		if not ((cs as CollisionShape3D).shape is BoxShape3D):
			errs.append("volcano has a non-box collision shape")
			break
	var fl: Array = []
	_collect(vf, fl, "OmniLight3D")
	_collect(vf, fl, "SpotLight3D")
	if not fl.is_empty():
		errs.append("volcano has %d lights (use emission)" % fl.size())
	var emitters: Array = []
	_collect(vf, emitters, "CPUParticles3D")
	if emitters.size() > 2:
		errs.append("volcano has %d emitters (max 2)" % emitters.size())
	for em in emitters:
		if (em as CPUParticles3D).amount > 40:
			errs.append("volcano emitter %s has %d particles (max 40)" % [em.name, (em as CPUParticles3D).amount])
	var ftags := {}
	var fgreens: Array = []
	_scan(vf, ftags, fgreens)
	if not fgreens.is_empty():
		errs.append("volcano: %s" % fgreens[0])
	for tg in ["slab", "tunnel", "hall", "pool", "dais", "lava"]:
		if int(ftags.get(tg, 0)) < 1:
			errs.append("volcano has no part tagged %s" % tg)
	# glow stays at or under 2 everywhere; lava streams are wide
	var meshes_all: Array = []
	_collect(vf, meshes_all, "MeshInstance3D")
	var lowest := 1.0e9
	for mi in meshes_all:
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m != null and m.emission_enabled and m.emission_energy_multiplier > 2.0:
			errs.append("volcano part %s glows at %.1f (max 2)" % [mi.name, m.emission_energy_multiplier])
		if mi.has_meta("volcano") and str(mi.get_meta("volcano")) == "slab":
			var wb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_aabb()
			lowest = minf(lowest, wb.position.y)
	if lowest > o.y - foot:
		errs.append("the lowest slab stands at %.1f m, not below the ground drop of %.1f m" % [lowest - o.y, -foot])
	# the Lava Scythe spot stays empty
	var marker := vf.get_node_or_null("LavaScytheSpot") as Marker3D
	var keep_clear := true
	if marker == null or not marker.has_meta("lava_scythe_spot"):
		errs.append("no LavaScytheSpot marker with meta lava_scythe_spot")
		keep_clear = false
	else:
		var mp := marker.global_position
		for cs in fshapes:
			var cn := cs as CollisionShape3D
			var sz: Vector3 = (cn.shape as BoxShape3D).size
			var wb: AABB = cn.global_transform * AABB(-sz * 0.5, sz)
			if wb.end.y <= mp.y + 0.05:
				continue
			var dx := maxf(maxf(wb.position.x - mp.x, mp.x - wb.end.x), 0.0)
			var dz := maxf(maxf(wb.position.z - mp.z, mp.z - wb.end.z), 0.0)
			if Vector2(dx, dz).length() < 6.0:
				errs.append("a solid stands %.1f m from the Lava Scythe spot above the dais (%s)" % [Vector2(dx, dz).length(), str(wb)])
				keep_clear = false
				break
	# physics: tunnel is open, the dais is solid
	var ray_len := 0.0
	var space := vf.get_world_3d().direct_space_state
	var z_end: float = float(vf.get_meta("tunnel_end", 90.0))
	var from := o + Vector3(0, 2.0, z_end + 8.0)
	var rq := PhysicsRayQueryParameters3D.create(from, o + Vector3(0, 2.0, -60.0), 1)
	var hit := space.intersect_ray(rq)
	if hit.is_empty():
		ray_len = from.z - (o.z - 60.0)
	else:
		ray_len = from.z - (hit.position as Vector3).z
	var into_hall := ray_len - (from.z - (o.z + 28.0))
	if into_hall < 8.0:
		errs.append("the tunnel ray stops %.1f m into the hall (want >= 8; hit at %s)" % [into_hall, str(hit.get("position", "none"))])
	if marker != null:
		var mp2 := marker.global_position
		var dq := PhysicsRayQueryParameters3D.create(mp2 + Vector3(0, 3.0, 0), mp2 + Vector3(0, -3.0, 0), 1)
		var dh := space.intersect_ray(dq)
		if dh.is_empty() or absf((dh.position as Vector3).y - mp2.y) > 0.2:
			errs.append("nothing solid under the Lava Scythe spot: %s" % str(dh.get("position", "no hit")))
	var pool := _find_meta(vf, "volcano", "pool")
	var in_group := false
	var pools: Array = []
	_collect(vf, pools, "Area3D")
	for a in pools:
		if (a as Node).is_in_group("lava"):
			in_group = true
	if not in_group:
		errs.append("no Area3D in group lava (the pool)")
	if pool == null:
		errs.append("no pool part")
	data["feature"] = {"nodes": fnodes, "shapes": fshapes.size(), "height": fh, "tunnel_ray_m": ray_len, "emitters": emitters.size(), "scythe_clear": keep_clear}
	vf.queue_free()
	await c.free_level(lv)
	data["landmark"] = {"nodes": lnodes, "shapes": lshapes.size()}
	data["puts"] = puts_count
	c.report["volcano_check"] = data
	return errs
