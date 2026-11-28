extends EncounterDef
## Ambush (special). The platform looks empty. When the station wakes, a rumble and
## dust warn for a moment, then robots climb up over the left and right edges: the
## first group at once, the second 1.5 s later. They start 1.2 m below the platform,
## outside the edge, and are flung up and inward so they land on the sand. Grapple
## hooks stay behind where they came up. Budget is 1.2x the station's.

const START_DELAY := 0.9         # seconds from waking to the first group
const GAP := 1.5                 # seconds between the two groups
const WARN := 0.5                # dust and clank this long before a group
const DEPTH := 1.2               # metres below the platform top where they start
const POP_SPEED := 7.0           # upward speed: apex about 1.35 m, lands them on the top
const IN_SPEED := 2.0            # inward speed
const OUT := 0.45                # metres outside the edge where they start
const DUST := Color(0.95, 0.85, 0.6)
const HOOK := Color("3a3a40")


func _init() -> void:
	id = "ambush"
	display_name = "Ambush"
	description = "The platform looks empty, then robots climb over the edges from both sides, in two groups a moment apart."
	min_level = 14
	weight = 1.0
	every = 0
	banner = "AMBUSH!"
	budget_mult = 1.2


func setup(st: Station, gen: LevelGen) -> void:
	var ids := gen.pick_enemies(st.budget * budget_mult)
	while ids.size() < 2:
		var cheap := gen.pick_enemies(0.0)
		if cheap.is_empty():
			break
		ids.append(cheap[0])
	var half := (ids.size() + 1) / 2
	var groups: Array = []
	for g in 2:
		var members: Array = []
		var from := 0 if g == 0 else half
		var to := half if g == 0 else ids.size()
		for i in range(from, to):
			members.append({"id": ids[i], "side": -1.0 if (i - from) % 2 == 0 else 1.0})
		# spread each side's robots along the edge, planned now so the level repeats
		var per_side := {-1.0: 0, 1.0: 0}
		for m in members:
			per_side[m["side"]] += 1
		var used := {-1.0: 0, 1.0: 0}
		for m in members:
			var k: int = used[m["side"]]
			used[m["side"]] = k + 1
			var cnt: int = per_side[m["side"]]
			var hz := st.size.z * 0.5
			m["z"] = lerpf(-hz * 0.5, hz * 0.05, (k + 0.5) / cnt) + gen.rng.randf_range(-0.3, 0.3)
		groups.append(members)
	st.data["ambush"] = {
		"groups": groups,
		"next": 0,              # index of the next group to climb up
		"timer": 0.0,           # seconds since the station woke
		"warned": [false, false],
	}


func tick(st: Station, dt: float) -> void:
	if not st.active or not st.data.has("ambush"):
		return
	var d: Dictionary = st.data["ambush"]
	var groups: Array = d["groups"]
	if d["next"] >= groups.size():
		return
	d["timer"] += dt
	var i: int = d["next"]
	var at := START_DELAY + i * GAP
	if not d["warned"][i] and d["timer"] >= at - WARN:
		d["warned"][i] = true
		_warn(st, groups[i])
	if d["timer"] >= at:
		_climb(st, groups[i])
		d["next"] = i + 1


func is_cleared(st: Station) -> bool:
	if not st.data.has("ambush"):
		return st.active and st.alive_count() == 0
	var d: Dictionary = st.data["ambush"]
	return st.active and d["next"] >= d["groups"].size() and st.alive_count() == 0


## Dust and a clank at each edge point, just before the robots appear.
func _warn(st: Station, members: Array) -> void:
	Audio.play("rumble", st.center, -4.0)
	Fx.shake(0.08)
	for m in members:
		Fx.burst(_edge_point(st, m, 0.1), DUST, 1.2, 0.4)
	Audio.play("metal_heavy", st.center, -8.0)


func _climb(st: Station, members: Array) -> void:
	var hx := st.size.x * 0.5
	for m in members:
		var side: float = m["side"]
		var z: float = m["z"]
		var pos := st.to_world(Vector3(side * (hx + OUT), -DEPTH, z))
		var r := st.spawn_robot(m["id"], pos, true)
		if r == null:
			continue
		var inward := Basis(Vector3.UP, st.yaw) * Vector3(-side, 0, 0)
		if r.flying:
			r.vel = inward * 1.5 + Vector3.UP * 4.5
		else:
			r.vel = inward * IN_SPEED + Vector3.UP * POP_SPEED
		_hook(st, side, z)
		Fx.sparks(_edge_point(st, m, 0.2), DUST, 8, 3.0)
	Audio.play("thud_heavy", st.center, -6.0)
	Fx.shake(0.1)


func _edge_point(st: Station, m: Dictionary, y: float) -> Vector3:
	var side: float = m["side"]
	return st.to_world(Vector3(side * (st.size.x * 0.5 + 0.1), y, m["z"]))


## A grapple hook over the edge and its rope hanging down the cliff.
func _hook(st: Station, side: float, z: float) -> void:
	var hx := st.size.x * 0.5
	st.gen.add_deco(Mk.box(Vector3(0.34, 0.1, 0.24), HOOK, Vector3(side * (hx - 0.05), 0.05, z)), st)
	st.gen.add_deco(Mk.box(Vector3(0.1, 0.25, 0.24), HOOK, Vector3(side * (hx + 0.1), -0.05, z)), st)
	st.gen.add_deco(Mk.cyl(0.03, 1.6, Color("8a7550"), Vector3(side * (hx + 0.14), -0.9, z), Vector3.ZERO, -1.0, 5), st)
