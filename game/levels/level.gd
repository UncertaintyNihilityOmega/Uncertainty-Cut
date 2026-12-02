class_name Level
extends Node3D
const Difficulty := preload("res://core/difficulty.gd")  # no class_name: works before an editor import
## A running level: builds itself with LevelGen, puts the player on the start pad,
## wakes each station when the player walks up to it, tracks hearts and reports
## win/loss to Game. The level is won when every station is cleared.
## Autopilot (headless tests, screenshot tour): the player is glided from perch to
## perch and each station wakes on arrival, in order, as before walking existed.

signal won(stats: Dictionary)
signal lost(stats: Dictionary)

var n := 1
var gen: LevelGen
var cam: Camera3D
var thrower: Thrower
var player: PlayerBody
var autopilot := false        # tests / screenshot tour: glide perch to perch
var cleared: Array[bool] = []
var beacon: MeshInstance3D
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
# v0.6 skills (core/skills.gd): run_skills = Open World counters for this run; run_buffs = timed
# buffs (and run-permanent ones in Open World); bonus/shield hearts are taken before hearts.
var run_skills := {}
var run_buffs := {}
var aura_t := {}
var bonus_hearts := 0
var shield := 0
var shield_max := 0
var shield_t := 60.0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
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
	for i in gen.stations.size():
		cleared.append(false)
	cam = Camera3D.new()
	cam.fov = Settings.v("fov")
	cam.far = 600.0
	var first := gen.stations[0]
	if preview:
		add_child(cam)
		cam.current = true
		cam.global_transform = _look_xf(gen.start_perch + Vector3(0, 4, 6), first.look_target())
		return
	autopilot = (Game.headless or Game.autopilot) and not Game.test_overrides.get("walk", false)
	player = PlayerBody.new()
	player.level = self
	player.autopilot = autopilot
	add_child(player)
	player.global_position = gen.start_perch + Vector3.UP * 0.05
	player.look_at_point(first.look_target())
	player.head.add_child(cam)
	cam.current = true
	thrower = Thrower.new()
	thrower.level = self
	cam.add_child(thrower)
	start_skill_hearts()
	_carry_allies_in()
	_make_beacon()
	Audio.music(gen.biome.music)
	if autopilot:
		_go_to(0, 1.6)
	else:
		current = 0
		traveling = true


## Hooks for the headless checker (Game.test_overrides).
func _apply_test_overrides() -> void:
	var o: Dictionary = Game.test_overrides
	gen.forced_biome = o.get("biome", "")
	gen.forced_encounter = o.get("encounter", "")
	gen.forced_enemy = o.get("enemy", "")
	if gen.forced_biome == "" and not Game.headless:
		gen.forced_biome = String(Save.data.get("island_biome", ""))


func _look_xf(from: Vector3, target: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(target - from, Vector3.UP), from)


func _go_to(i: int, seconds := 1.4) -> void:
	current = i
	traveling = true
	var st := gen.stations[i]
	_from = player.global_position
	_to = st.perch
	_travel_t = 0.0
	_travel_len = seconds


func _process(dt: float) -> void:
	if preview:
		_drift(dt)
		return
	if not finished:
		stats.time += dt
	_hurt_cd = maxf(0.0, _hurt_cd - dt)
	if autopilot and traveling and current >= 0:
		_travel_t += dt
		var k := clampf(_travel_t / _travel_len, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		player.global_position = _from.lerp(_to, e) + Vector3.UP * sin(e * PI) * 0.6
		player.look_at_point(gen.stations[current].look_target())
		if k >= 1.0:
			traveling = false
			_arrive()
	_update_beacon(dt)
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
	_wake(current)


func _wake(i: int) -> void:
	var st := gen.stations[i]
	if st.active:
		return
	if st.encounter.banner != "":
		Game.banner(st.encounter.banner)
	if st.is_last and gen.stations.size() > 1:
		Audio.play("ui_alert")
	st.activate()


## True when the player stands on the station's platform (with a margin) or at its perch.
func near_station(st: Station) -> bool:
	var feet := player.global_position
	var flat := Vector3(feet.x - st.perch.x, 0.0, feet.z - st.perch.z)
	if flat.length() < 2.6 and absf(feet.y - st.perch.y) < 4.0:
		return true
	var local := Basis(Vector3.UP, -st.yaw) * (feet - st.center)
	return absf(local.x) < st.size.x * 0.5 + 1.5 and absf(local.z) < st.size.z * 0.5 + 1.5 and absf(local.y) < 5.0


func _physics_process(dt: float) -> void:
	if preview or finished or current < 0:
		return
	if autopilot:
		if traveling:
			return
		var st := gen.stations[current]
		st.encounter.tick(st, dt)
		if st.encounter.is_cleared(st):
			cleared[current] = true
			_station_cleared()
		return
	# on foot: stations wake as the player walks up; any order, all must be cleared
	if stats.time > 0.8:
		for i in gen.stations.size():
			if not cleared[i] and not gen.stations[i].active and near_station(gen.stations[i]):
				_wake(i)
	for i in gen.stations.size():
		var st := gen.stations[i]
		if cleared[i] or not st.active:
			continue
		st.encounter.tick(st, dt)
		if st.encounter.is_cleared(st):
			cleared[i] = true
			if cleared.all(func(c): return c):
				_win()
				return
			Audio.play("station_clear")
			Game.banner("ISLAND CLEAR")
	current = cleared.find(false)
	traveling = current >= 0 and not gen.stations[current].active


func _station_cleared() -> void:
	if current >= gen.stations.size() - 1:
		_win()
	else:
		Audio.play("station_clear")
		_go_to(current + 1)


## A soft pillar of light over the next island to clear (on foot only).
func _make_beacon() -> void:
	beacon = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 0.7
	cm.height = 60.0
	cm.radial_segments = 16
	cm.cap_top = false
	cm.cap_bottom = false
	beacon.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.45, 1.0, 0.7, 0.16)
	beacon.material_override = m
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.visible = false
	add_child(beacon)


func _update_beacon(_dt: float) -> void:
	if beacon == null:
		return
	var on: bool = not autopilot and not finished and current >= 0 and traveling and stats.time > 1.0
	beacon.visible = on
	if on:
		var st := gen.stations[current]
		beacon.global_position = st.center + Vector3.UP * 30.0
		(beacon.material_override as StandardMaterial3D).albedo_color.a = 0.12 + 0.06 * sin(stats.time * 3.0)


func _win() -> void:
	finished = true
	result = "won"
	_carry_allies_out()
	TimeCtl.dramatic(1.1)
	Audio.play("level_complete")
	Fx.confetti(cam.global_position + cam.global_basis * Vector3(0, 0.5, -6))
	await get_tree().create_timer(1.3, true, false, true).timeout
	won.emit(_final_stats(true))


func _lose() -> void:
	finished = true
	result = "lost"
	Game.carry_allies = []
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
	return s


## Bonus hearts earned so far, and a full shield from the items in the slots.
func start_skill_hearts() -> void:
	bonus_hearts = Skills.count("_player", "bonus_max")
	shield_max = int(Skills.sum("shield_bonus"))
	for w in Skills.slotted():
		shield_max += w.slot_shield
		if w.slot_shield > 0:
			shield_t = w.shield_regen
	shield = shield_max


func hurt_player(dmg: int, _source: Node) -> void:
	if finished or _hurt_cd > 0.0 or god:
		return
	if Skills.mult("damage_taken") <= 0.0:
		_hurt_cd = 0.4
		Audio.play("hit_metal")   # Invincible (green plant at full health)
		return
	_hurt_cd = 0.4
	# a shield heart takes the whole hit, then comes back after shield_regen s
	if shield > 0:
		shield -= 1
		Fx.popup(player_eye() + Vector3.FORWARD * 0.5, "SHIELD", Color("7fe3ff"), 44)
		Audio.play("hit_metal")
		return
	# miss chance (user rule 2026-12-02): every hit costs a heart, so buffs give a chance to dodge it
	var from_bolt: bool = _source is Robot and (_source as Robot).is_projectile
	if randf() < Skills.miss_chance(from_bolt):
		Fx.popup(player_eye() + Vector3.FORWARD * 0.5, "MISS", Color("c8f0ff"), 40)
		Audio.play("throw_light", null, -6.0)
		return
	var from_bonus := mini(bonus_hearts, dmg)
	bonus_hearts -= from_bonus
	dmg -= from_bonus
	hearts -= dmg
	stats.hurt += dmg
	Fx.shake(0.6)
	Fx.hurt_flash()
	Audio.play("player_hurt")
	if hearts <= 0:
		hearts = 0
		_lose()


func player_feet() -> Vector3:
	if player and is_instance_valid(player):
		return player.global_position
	return gen.start_perch


func player_eye() -> Vector3:
	if player and is_instance_valid(player):
		return player.eye()
	return player_feet() + Vector3.UP * LevelGen.EYE


## The player fell off the world: one heart, then back on the last safe ground.
func player_fell() -> void:
	Fx.popup(player.safe_spot + Vector3.UP * 2.2, "FELL!", Color("ff8a6a"))
	_hurt_cd = 0.0
	hurt_player(1, null)


func current_station() -> Station:
	return gen.stations[current] if current >= 0 and current < gen.stations.size() else null


func add_robot(r: Robot) -> void:
	r.level = self
	if not preview:
		Difficulty.apply(r, self)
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


## ---------------------------------------------------------------- allies (v0.8 ally engine, PLAN rule 6)
const MAX_ALLIES := 12      # a 13th replaces the oldest one; Mastery allies never count
var allies_root: Node3D     # made on first use (OpenWorld has its own _ready)


func _allies_node() -> Node3D:
	if allies_root == null or not is_instance_valid(allies_root):
		allies_root = Node3D.new()
		allies_root.name = "Allies"
		add_child(allies_root)
	return allies_root


## Living allies (robots fighting for the player).
func allies() -> Array[Robot]:
	var out: Array[Robot] = []
	if allies_root == null or not is_instance_valid(allies_root):
		return out
	for c in allies_root.get_children():
		if c is Robot and not c.dead:
			out.append(c)
	return out


var _ally_buffs := {}        # name -> {"until": real seconds, "mults": {key: bonus}}


## A timed buff for every ally (Gear Halo, paper egg): mults are bonuses that add up, e.g.
## {"damage": 0.2, "move_speed": 0.2, "attack_speed": 0.2, "miss_physical": 0.2}. Same name = refreshed.
func add_ally_buff(buff_name: String, secs: float, mults: Dictionary) -> void:
	_ally_buffs[buff_name] = {"until": TimeCtl.real_now() + secs, "mults": mults}


## Summed bonus of the live ally buffs for key (0.2 = +20%).
func ally_bonus(key: String) -> float:
	if _ally_buffs.is_empty():
		return 0.0
	var now := TimeCtl.real_now()
	var s := 0.0
	for k in _ally_buffs.keys():
		var b: Dictionary = _ally_buffs[k]
		if now > float(b["until"]):
			_ally_buffs.erase(k)
			continue
		s += float((b["mults"] as Dictionary).get(key, 0.0))
	return s


## Adds a new robot (not yet in the tree) as an ally at world position at. kind: normal | immortal | special.
## mastery = a Mastery ally (never counted, never replaced, not carried: its weapon summons it again).
func add_ally(r: Robot, at: Vector3, kind := "normal", mastery := false) -> Robot:
	r.level = self
	if not mastery:
		_make_room_for_ally()
	_allies_node().add_child(r)
	r.global_position = at
	r.become_ally(kind, mastery)
	return r


## Turns a living enemy robot into an ally (Hacked Bots): it leaves its station (which can clear without it).
func make_ally(r: Robot, kind := "normal") -> Robot:
	if r == null or r.dead or r.ally:
		return r
	if r.station != null and is_instance_valid(r.station):
		r.station.robots.erase(r)
	_make_room_for_ally()
	var xf := r.global_transform
	r.get_parent().remove_child(r)
	_allies_node().add_child(r)
	r.global_transform = xf
	r.become_ally(kind, false)
	return r


func _make_room_for_ally() -> void:
	var counted: Array[Robot] = []
	for a in allies():
		if not a.ally_mastery:
			counted.append(a)
	while counted.size() >= MAX_ALLIES:
		var old: Robot = counted.pop_front()   # oldest first (tree order)
		old.dead = true
		old.queue_free()


## A robot for ally a to fight: within Robot.ALLY_SEEK m of the player, one no other ally fights when there
## is one (rule 6: allies pick different targets), nearest to the ally first. null = none.
func pick_ally_target(a: Robot) -> Robot:
	var taken := {}
	for o in allies():
		if o != a and o.aggro != null and is_instance_valid(o.aggro):
			taken[o.aggro] = true
	var best: Robot = null
	var best_d := INF
	var free_best: Robot = null
	var free_d := INF
	for r in robots_near(player_feet(), Robot.ALLY_SEEK):
		if r.is_projectile or not r.active:
			continue
		var d := r.global_position.distance_squared_to(a.global_position)
		if d < best_d:
			best_d = d
			best = r
		if not taken.has(r) and d < free_d:
			free_d = d
			free_best = r
	return free_best if free_best != null else best


## Islands (rule 6): allies come with you to the next level. Mastery allies are summoned again by their
## weapon, so only the others are kept: robot id, hp, damage and the unit's own "ally_carry" meta.
func _carry_allies_out() -> void:
	Game.carry_allies = []
	if self is OpenWorld:
		return
	for a in allies():
		if a.ally_mastery or not Registry.enemies.has(a.id):
			continue
		Game.carry_allies.append({"id": a.id, "hp": a.hp, "max_hp": a.max_hp, "damage": a.damage,
			"dmg_mult": a.dmg_mult, "kind": a.ally_kind, "carry": a.get_meta("ally_carry", {})})


func _carry_allies_in() -> void:
	var list: Array = Game.carry_allies
	Game.carry_allies = []
	if self is OpenWorld or preview:
		return
	for e in list:
		var r := Registry.make_enemy(str(e.get("id", "")))
		if r == null:
			continue
		r.max_hp = float(e.get("max_hp", r.max_hp))
		r.damage = int(e.get("damage", r.damage))
		r.dmg_mult = float(e.get("dmg_mult", 1.0))
		r.set_meta("ally_carry", e.get("carry", {}))
		var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(1.5, 3.0)
		add_ally(r, gen.start_perch + side + Vector3.UP * 0.3, str(e.get("kind", "normal")))
		r.hp = minf(float(e.get("hp", r.max_hp)), r.max_hp)


func _on_robot_died(_r: Robot, how: String) -> void:
	if _r.ally or not _r.counts_as_kill:
		return
	stats.kills += 1
	# every kill counts for a weapon (user 2026-11-30): falls, statuses, pushes, chain effects… go to
	# the item that last touched the robot, else to the item in hand
	var wid := _r.last_weapon_id
	if wid == "" and thrower != null and is_instance_valid(thrower):
		wid = thrower.weapon().id
	Skills.on_kill(_r, wid)
	Game.note("kills")
	if how == "fall":
		stats.falls += 1
		Fx.popup(_r.global_position + Vector3.UP * 2.0, "RING OUT!", Color("8ef0c8"))
	Audio.play("robot_break", _r.global_position)
