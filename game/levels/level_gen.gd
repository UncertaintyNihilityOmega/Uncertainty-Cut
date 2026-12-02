class_name LevelGen
extends RefCounted
## Builds a seeded random level: a start pad, then 2-4 stations (robot
## platforms) joined by bridges, each with an encounter, plus biome scenery.
## The same level number always gives the same layout (retry = same level).

const EYE := 1.65

var n := 1
var rng := RandomNumberGenerator.new()
var root: Node3D
var biome: BiomeDef
var stations: Array[Station] = []
var bridges: Array[Dictionary] = []   # {a, b, width}: top-surface ends, for robot routing
var start_perch := Vector3.ZERO
var kill_y := -20.0
var forced_biome := ""        # tests: build a given biome
var forced_encounter := ""    # tests: use a given encounter on every station
var forced_enemy := ""        # tests: only this enemy
var _min_y := 0.0
var _max_y := 0.0
var _bounds := AABB()


func _init(level_n: int, parent: Node3D, salt := 0) -> void:
	n = maxi(1, level_n)
	root = parent
	rng.seed = hash(n * 7919 + 104729 * salt + 17)


func build() -> void:
	biome = pick_biome()
	var we := WorldEnvironment.new()
	we.environment = biome.make_environment()
	Settings.apply_environment(we.environment)
	root.add_child(we)
	var sun := biome.make_sun()
	Settings.apply_sun(sun)
	root.add_child(sun)
	_layout()
	_bounds = AABB(start_perch, Vector3.ZERO)
	for st in stations:
		_bounds = _bounds.expand(st.center)
	kill_y = _min_y - 14.0
	for st in stations:
		biome.decorate_station(self, st)
	biome.build_backdrop(self)
	_place_plants()


## Buff plants in Islands (user 2026-12-02): a 10% chance of ONE random plant on island 4, 5 or 6 (the
## last island when a level has fewer); 90% of levels have none. Its own RNG, so the rest is unchanged.
var plants: Array[BuffPlant] = []


func _place_plants() -> void:
	# headless unit tests run without plants (a broken Echo Glowcap would change every combo count),
	# unless the test asks for them with test_overrides {"plants": true}
	if Game.headless and not bool(Game.test_overrides.get("plants", false)):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(n, 991))
	if stations.is_empty() or (r.randf() >= 0.1 and not bool(Game.test_overrides.get("plants", false))):
		return
	var pool := stations.filter(func(s): return s.index >= 3 and s.index <= 5)
	if pool.is_empty():
		pool = [stations[stations.size() - 1]]
	for i in 1:
		var st: Station = pool[r.randi() % pool.size()]
		var hx := maxf(st.size.x * 0.5 - 1.3, 0.5)
		var hz := maxf(st.size.z * 0.5 - 1.3, 0.5)
		var kinds: Array = BuffPlant.KINDS.keys()
		var kind: String = kinds[r.randi() % kinds.size()]
		var p := BuffPlant.make_plant(kind, "isl_%d_%d" % [n, st.index])
		root.add_child(p)
		p.global_position = st.to_world(Vector3(r.randf_range(-hx, hx), 0.0, r.randf_range(-hz, hz)))
		plants.append(p)


func pick_biome() -> BiomeDef:
	if forced_biome != "" and Registry.biomes.has(forced_biome):
		return Registry.biomes[forced_biome]
	var avail: Array = Registry.biome_list().filter(func(b): return b.islands and b.min_level <= n)
	if avail.is_empty():
		avail = Registry.biome_list().filter(func(b): return b.islands)
	# a new biome debuts on its first three levels
	for b in avail:
		if n - b.min_level < 3 and b.min_level > 1:
			return b
	var chunk := (n - 1) / 3
	return avail[chunk % avail.size()]


func station_count() -> int:
	var c := 2
	if n >= 4:
		c += 1
	if n >= 12 and rng.randf() < 0.6:
		c += 1
	return c


func budget_for(i: int) -> float:
	return minf(2.0 + n * 0.32 + i * 0.6, 16.0)


func _layout() -> void:
	var feet := Vector3.ZERO
	biome.build_platform(self, feet, Vector3(4.2, 3.0, 4.2), 0.0)
	start_perch = feet
	var yaw := 0.0
	var edge := 2.0
	_min_y = 0.0
	_max_y = 0.0
	var count := station_count()
	for i in count:
		yaw += rng.randf_range(-0.32, 0.32)
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var size := Vector3(rng.randf_range(8.0, 10.5), 4.0, rng.randf_range(8.0, 10.0))
		var bridge_len := rng.randf_range(6.5, 9.0)
		var dy := rng.randf_range(-1.4, 1.6)
		var center := feet + fwd * (edge + bridge_len + size.z * 0.5) + Vector3.UP * dy
		var a := feet + fwd * edge
		var b := center - fwd * (size.z * 0.5) + Vector3.UP * 0.0
		biome.build_bridge(self, a, b)
		bridges.append({"a": a, "b": b, "width": 2.4})
		biome.build_platform(self, center, size, yaw)
		var st := Station.new()
		st.index = i
		st.center = center
		st.size = size
		st.yaw = yaw
		st.perch = feet
		st.budget = budget_for(i)
		st.gen = self
		st.name = "Station%d" % i
		st.position = center
		st.rotation.y = yaw
		root.add_child(st)
		stations.append(st)
		_min_y = minf(_min_y, center.y)
		_max_y = maxf(_max_y, center.y)
		feet = center + fwd * (size.z * 0.5 - 1.3)
		edge = 1.3
	var final_st := stations[stations.size() - 1]
	final_st.is_last = true
	for st in stations:
		st.encounter = pick_encounter(st)
		st.encounter.setup(st, self)


func pick_encounter(st: Station) -> EncounterDef:
	if forced_encounter != "" and Registry.encounters.has(forced_encounter):
		return Registry.encounters[forced_encounter]
	var list: Array = Registry.encounter_list().filter(func(e): return e.min_level <= n)
	if st.is_last:
		var forced: EncounterDef = null
		for e in list:
			if e.every > 0 and n % e.every == 0:
				if forced == null or e.every > forced.every:
					forced = e
		if forced:
			return forced
	var pool: Array = list.filter(func(e): return e.every == 0 and e.weight > 0.0 and (e.allow_first or st.index > 0))
	if pool.is_empty():
		return Registry.encounters.get("wave", list[0])
	var total := 0.0
	for e in pool:
		total += e.weight
	var r := rng.randf() * total
	for e in pool:
		r -= e.weight
		if r <= 0.0:
			return e
	return pool[pool.size() - 1]


## Random robot ids for a threat budget, from robots allowed at this level.
func pick_enemies(budget: float, allow_boss := false) -> Array[String]:
	var out: Array[String] = []
	var pool: Array = []
	for id in Registry.enemies:
		var info: Dictionary = Registry.enemies[id]
		if forced_enemy != "" and id != forced_enemy:
			continue
		if info.min_level <= n and (allow_boss or forced_enemy != "" or not info.boss):
			pool.append(info)
	if pool.is_empty():
		return out
	var left := budget
	while out.size() < 9:
		var afford := pool.filter(func(e): return e.threat <= left + 0.01)
		if afford.is_empty():
			break
		var total := 0.0
		for e in afford:
			total += _weight(e)
		var r := rng.randf() * total
		var chosen: Dictionary = afford[afford.size() - 1]
		for e in afford:
			r -= _weight(e)
			if r <= 0.0:
				chosen = e
				break
		out.append(chosen.id)
		left -= chosen.threat
	if out.is_empty():
		pool.sort_custom(func(a, b): return a.threat < b.threat)
		out.append(pool[0].id)
	return out


func _weight(info: Dictionary) -> float:
	var w := 1.0
	# newer robots show up more right after they unlock
	if n - int(info.min_level) < 4:
		w *= 1.8
	return w * float(biome.enemy_bias.get(info.id, 1.0))


## Adds a mesh with a matching box collider (walkable / stops projectiles).
func add_solid(mi: MeshInstance3D, parent: Node3D = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mi.position
	body.rotation = mi.rotation
	mi.position = Vector3.ZERO
	mi.rotation = Vector3.ZERO
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	var aabb := mi.mesh.get_aabb()
	sh.size = aabb.size * mi.scale.abs()
	cs.shape = sh
	cs.position = aabb.get_center() * mi.scale
	body.add_child(cs)
	body.add_child(mi)
	(parent if parent != null else root).add_child(body)
	return body


## Adds a mesh with no collision (scenery).
func add_deco(n3d: Node3D, parent: Node3D = null) -> Node3D:
	(parent if parent != null else root).add_child(n3d)
	if n3d is GeometryInstance3D and Settings.v("shadows") < 2:
		(n3d as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n3d


func center_of_level() -> Vector3:
	return _bounds.get_center()


func level_bounds() -> AABB:
	return _bounds
