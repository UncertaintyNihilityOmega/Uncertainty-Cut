class_name Level
extends Node3D
## A running level: builds itself with LevelGen, moves the camera from perch to
## perch, activates each station, tracks hearts and reports win/loss to Game.

signal won(stats: Dictionary)
signal lost(stats: Dictionary)

var n := 1
var gen: LevelGen
var cam: Camera3D
var thrower: Thrower
var hearts := 3
var max_hearts := 3
var current := -1
var traveling := true
var finished := false
var kill_y := -20.0
var preview := false          # menu backdrop: no robots activate, camera drifts
var god := false              # tests: the player cannot be hurt
var result := ""              # "" while playing, then "won" or "lost"
var robots_root: Node3D
var scrap_root: Node3D
var shots_root: Node3D
var stats := {"kills": 0, "throws": 0, "hits": 0, "falls": 0, "time": 0.0, "hurt": 0}

var _from := Transform3D()
var _to := Transform3D()
var _travel_t := 0.0
var _travel_len := 1.2
var _look := Vector3.ZERO
var _hurt_cd := 0.0


func _init(level_n := 1, is_preview := false) -> void:
	n = level_n
	preview = is_preview
	name = "Level%d" % n


func _ready() -> void:
	robots_root = Node3D.new()
	robots_root.name = "Robots"
	add_child(robots_root)
	scrap_root = Node3D.new()
	scrap_root.name = "Scrap"
	add_child(scrap_root)
	shots_root = Node3D.new()
	shots_root.name = "Shots"
	add_child(shots_root)
	gen = LevelGen.new(n, self)
	_apply_test_overrides()
	gen.build()
	kill_y = gen.kill_y
	cam = Camera3D.new()
	cam.fov = Settings.v("fov")
	cam.far = 600.0
	add_child(cam)
	cam.current = true
	var first := gen.stations[0]
	var eye := gen.start_perch + Vector3.UP * LevelGen.EYE
	var back := (gen.start_perch - first.center)
	back.y = 0.0
	back = back.normalized()
	cam.global_transform = _look_xf(eye + back * 6.0 + Vector3.UP * 3.0, first.look_target())
	if preview:
		return
	thrower = Thrower.new()
	thrower.level = self
	cam.add_child(thrower)
	Audio.music(gen.biome.music)
	_go_to(0, 1.6)


## Hooks for the headless checker (Game.test_overrides).
func _apply_test_overrides() -> void:
	var o: Dictionary = Game.test_overrides
	gen.forced_biome = o.get("biome", "")
	gen.forced_encounter = o.get("encounter", "")
	gen.forced_enemy = o.get("enemy", "")


func _look_xf(from: Vector3, target: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(target - from, Vector3.UP), from)


func _go_to(i: int, seconds := 1.4) -> void:
	current = i
	traveling = true
	var st := gen.stations[i]
	_from = cam.global_transform
	_to = _look_xf(st.perch + Vector3.UP * LevelGen.EYE, st.look_target())
	_travel_t = 0.0
	_travel_len = seconds


func _process(dt: float) -> void:
	if preview:
		_drift(dt)
		return
	if not finished:
		stats.time += dt
	_hurt_cd = maxf(0.0, _hurt_cd - dt)
	if traveling and current >= 0:
		_travel_t += dt
		var k := clampf(_travel_t / _travel_len, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var o := _from.origin.lerp(_to.origin, e) + Vector3.UP * sin(e * PI) * 0.6
		cam.global_transform = Transform3D(_from.basis.slerp(_to.basis, e), o)
		if k >= 1.0:
			traveling = false
			_arrive()
	_apply_shake()


func _drift(dt: float) -> void:
	_travel_t += dt * 0.06
	var c := gen.center_of_level()
	var r := 26.0
	var o := c + Vector3(cos(_travel_t) * r, 9.0 + sin(_travel_t * 0.7) * 2.0, sin(_travel_t) * r)
	cam.global_transform = _look_xf(o, c)


func _apply_shake() -> void:
	var t: float = Fx.trauma * Settings.v("shake")
	if t > 0.001:
		cam.h_offset = randf_range(-1, 1) * t * 0.35
		cam.v_offset = randf_range(-1, 1) * t * 0.35
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0


func _arrive() -> void:
	var st := gen.stations[current]
	if st.encounter.banner != "":
		Game.banner(st.encounter.banner)
	if st.is_last and gen.stations.size() > 1:
		Audio.play("ui_alert")
	st.activate()


func _physics_process(dt: float) -> void:
	if preview or finished or current < 0 or traveling:
		return
	var st := gen.stations[current]
	st.encounter.tick(st, dt)
	if st.encounter.is_cleared(st):
		_station_cleared()


func _station_cleared() -> void:
	if current >= gen.stations.size() - 1:
		_win()
	else:
		Audio.play("station_clear")
		_go_to(current + 1)


func _win() -> void:
	finished = true
	result = "won"
	TimeCtl.dramatic(1.1)
	Audio.play("level_complete")
	Fx.confetti(cam.global_position + cam.global_basis * Vector3(0, 0.5, -6))
	await get_tree().create_timer(1.3, true, false, true).timeout
	won.emit(_final_stats(true))


func _lose() -> void:
	finished = true
	result = "lost"
	TimeCtl.dramatic(0.8)
	Audio.play("level_fail")
	for r in robots():
		r.active = false
	await get_tree().create_timer(1.2, true, false, true).timeout
	lost.emit(_final_stats(false))


func _final_stats(did_win: bool) -> Dictionary:
	var s := stats.duplicate()
	s["won"] = did_win
	s["level"] = n
	s["hearts"] = hearts
	s["max_hearts"] = max_hearts
	s["stars"] = 0 if not did_win else (3 if hearts >= max_hearts else (2 if hearts >= max_hearts - 1 else 1))
	s["accuracy"] = float(stats.hits) / maxf(1.0, float(stats.throws))
	return s


func hurt_player(dmg: int, _source: Node) -> void:
	if finished or _hurt_cd > 0.0 or god:
		return
	_hurt_cd = 0.4
	hearts -= dmg
	stats.hurt += dmg
	Fx.shake(0.6)
	Fx.hurt_flash()
	Audio.play("player_hurt")
	if hearts <= 0:
		hearts = 0
		_lose()


func player_feet() -> Vector3:
	if current < 0:
		return gen.start_perch
	return gen.stations[current].perch


func player_eye() -> Vector3:
	return player_feet() + Vector3.UP * LevelGen.EYE


func current_station() -> Station:
	return gen.stations[current] if current >= 0 else null


func add_robot(r: Robot) -> void:
	r.level = self
	robots_root.add_child(r)
	r.died.connect(_on_robot_died)


func add_projectile(p: Node3D) -> void:
	shots_root.add_child(p)


func robots() -> Array[Robot]:
	var out: Array[Robot] = []
	for c in robots_root.get_children():
		if c is Robot and not c.dead:
			out.append(c)
	return out


## Living robots within radius of a point (for explosions, chain effects).
func robots_near(pos: Vector3, radius: float) -> Array[Robot]:
	var out: Array[Robot] = []
	for r in robots():
		if r.global_position.distance_to(pos) <= radius + 0.5:
			out.append(r)
	return out


func _on_robot_died(_r: Robot, how: String) -> void:
	if not _r.counts_as_kill:
		return
	stats.kills += 1
	Game.note("kills")
	if how == "fall":
		stats.falls += 1
		Fx.popup(_r.global_position + Vector3.UP * 2.0, "RING OUT!", Color("8ef0c8"))
	Audio.play("robot_break", _r.global_position)
