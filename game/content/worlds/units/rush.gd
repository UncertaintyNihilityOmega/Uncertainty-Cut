extends EncounterDef
## Enemy Rush (special, forced on the last station of every 5th level). What the sub-waves
## leave of the budget waits on the platform; then three more sub-waves of 2-4 robots drop out of
## the sky. The next sub-wave comes when the current one is nearly dead (<= 1 alive)
## or after 6 s, so standing still never helps. Total budget is 1.6x the station's.

const WAVES := 3                 # sub-waves after the first group
const DROP_HEIGHT := 8.0         # metres above the landing point
const MAX_WAIT := 6.0            # seconds before the next sub-wave comes anyway
const LANDING_COLOR := Color(1.0, 0.82, 0.4)


func _init() -> void:
	id = "rush"
	display_name = "Enemy Rush"
	description = "The last station of every 5th level: a few robots wait, then three more waves drop out of the sky, faster if you clear them fast."
	min_level = 5
	weight = 1.0
	every = 5
	banner = "ENEMY RUSH"
	budget_mult = 1.6
	allow_first = false


func setup(st: Station, gen: LevelGen) -> void:
	var total := st.budget * budget_mult
	var wave_budget := total * 2.0 / 3.0 / float(WAVES)
	# the sub-waves are planned first (ids and landing points) so the level repeats exactly;
	# each has 2-4 robots, and the first group gets what is left of the 1.6x budget
	var spent := 0.0
	var waves: Array = []
	for w in WAVES:
		var ids := gen.pick_enemies(wave_budget)
		while ids.size() < 2:
			ids.append(gen.pick_enemies(0.0)[0])    # cheapest robot of the level
		if ids.size() > 4:
			ids.resize(4)
		var pts: Array = []
		for i in ids.size():
			pts.append(st.spawn_point(i, ids.size(), gen.rng))
			spent += _threat(ids[i])
		waves.append({"ids": ids, "pts": pts})
	# first group stands on the platform like a normal station (at least one robot)
	var picks := gen.pick_enemies(total - spent)
	for i in picks.size():
		st.spawn_robot(picks[i], st.spawn_point(i, picks.size(), gen.rng))
	st.data["rush"] = {
		"waves": waves,
		"next": 0,                          # index of the next sub-wave to drop
		"timer": 0.0,                       # seconds since the last sub-wave began
		"current": st.robots.duplicate(),   # robots of the sub-wave being fought
		"landing": [],                      # [{r, p}] robots still falling
	}


func tick(st: Station, dt: float) -> void:
	if not st.active or not st.data.has("rush"):
		return
	var d: Dictionary = st.data["rush"]
	_watch_landings(d)
	var waves: Array = d["waves"]
	if d["next"] >= waves.size():
		return
	d["timer"] += dt
	var alive := 0
	for r in d["current"]:
		if is_instance_valid(r) and not r.dead:
			alive += 1
	# "nearly dead": one robot left of a bigger group, or none left of a lone robot
	var cur: Array = d["current"]
	if alive <= mini(1, cur.size() - 1) or d["timer"] >= MAX_WAIT:
		_drop_wave(st, d, waves[d["next"]])
		d["next"] += 1
		d["timer"] = 0.0


func is_cleared(st: Station) -> bool:
	if not st.data.has("rush"):
		return st.alive_count() == 0
	var d: Dictionary = st.data["rush"]
	return d["next"] >= d["waves"].size() and st.alive_count() == 0


func _drop_wave(st: Station, d: Dictionary, wave: Dictionary) -> void:
	Audio.play("alarm")
	Fx.shake(0.1)
	var ids: Array = wave["ids"]
	var pts: Array = wave["pts"]
	var group: Array = []
	for i in ids.size():
		var ground: Vector3 = pts[i]
		var r := st.spawn_robot(ids[i], ground + Vector3.UP * DROP_HEIGHT, true)
		if r == null:
			continue
		group.append(r)
		if r.flying:
			# flyers do not fall: they sweep in at their own height instead
			r.global_position = ground
			Fx.burst(ground + Vector3.UP * 1.0, LANDING_COLOR, 1.2, 0.3)
		else:
			d["landing"].append({"r": r, "p": ground})
	d["current"] = group


## A dust burst where each falling robot touches down.
func _watch_landings(d: Dictionary) -> void:
	var list: Array = d["landing"]
	for i in range(list.size() - 1, -1, -1):
		var r = list[i]["r"]
		var p: Vector3 = list[i]["p"]
		if not is_instance_valid(r) or r.dead:
			list.remove_at(i)
		elif r.global_position.y <= p.y + 0.2:
			Fx.burst(p + Vector3.UP * 0.1, LANDING_COLOR, 1.6, 0.35)
			Audio.play("thud_heavy", p, -8.0)
			Fx.shake(0.06)
			list.remove_at(i)


func _threat(enemy_id: String) -> float:
	if Registry.enemies.has(enemy_id):
		return float(Registry.enemies[enemy_id].threat)
	return 1.0
