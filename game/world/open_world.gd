class_name OpenWorld
extends Level
## Open World mode: an endless world made from a seed (the same seed always gives
## the same world). Terrain is built in 32 m chunks around the player on worker
## threads and dropped beyond the render distance (Settings > Video). Biomes
## (WorldGen) blend into each other by smooth temperature / moisture noise. Robots
## spawn in a ring around the player, more the longer you survive, and far ones are
## removed. The run ends when the hearts run out.

const SPAWN_MIN := 26.0
const SPAWN_MAX := 44.0
const DESPAWN := 110.0
const REGEN_EVERY := 45.0      # seconds without damage for one heart back

var seed_text := ""
var wg: WorldGen
var chunks := {}               # Vector2i -> Node3D
var _tasks := {}               # Vector2i -> WorkerThreadPool task id
var _results := {}             # Vector2i -> Dictionary (filled by worker threads)
var _mutex := Mutex.new()
var _env: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _water: MeshInstance3D
var _spawn_t := 2.0
var _regen_t := 0.0
var _last_pos := Vector3.ZERO
var _biome_now := ""
var _shared := {}              # prop meshes and materials, built once
var render_chunks := 6
var sim_chunks := 4            # full detail + physics within this many chunks (Settings > Video)
var chunk_lod := {}            # Vector2i -> 0 full / 1 far
var spawn_dists: Array[float] = []   # distance of each spawn from the player (tests)
var pods_taken := {}           # landmark id -> true once visited (its +10 seeds given; this run)
var plants_broken := {}        # BuffPlant.plant_id -> run time it was broken (regrows after 10 min)
var guarded := {}              # landmark id -> true once its guards came
var named := {}                # landmark id -> true once its name banner showed
var _lm_t := 0.0
var _sky_blend := 0.0          # seconds of sky blending left after a biome change
var resume := {}               # a saved world to continue (set by Game before _ready): seed, pos, kills, time
var _elite_due := 300.0        # Difficulty: one Elite every 5 minutes, one boss every 10 (run time, s)
var _boss_due := 600.0


func _init(text := "", is_preview := false) -> void:
	seed_text = text.strip_edges()
	if seed_text == "":
		seed_text = str(randi() % 1000000000)
	preview = is_preview
	n = 1
	name = "OpenWorld"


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
	wg = WorldGen.new(WorldGen.seed_from_text(seed_text))
	render_chunks = int(Settings.v("render_distance"))
	sim_chunks = int(Settings.v("sim_distance"))
	kill_y = -60.0
	max_hearts = 5
	hearts = 5
	_make_sky()
	_make_water()
	_shared = WorldGen.shared_props()
	var spawn := wg.find_land(Vector2.ZERO)
	if resume.has("pos"):
		var rp: Array = resume.pos
		spawn = Vector3(float(rp[0]), 0.0, float(rp[2]))
		spawn.y = maxf(wg.height_at(spawn.x, spawn.z), float(rp[1]) - 0.5)
		stats.kills = int(resume.get("kills", 0))
		stats.time = float(resume.get("time", 0.0))
		_elite_due = (floorf(stats.time / 300.0) + 1.0) * 300.0
		_boss_due = (floorf(stats.time / 600.0) + 1.0) * 600.0
	# build the chunks under the spawn point at once, so the player lands on ground
	var c0 := chunk_of(spawn)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			_add_chunk(c0 + Vector2i(dx, dz), wg.build_chunk(c0 + Vector2i(dx, dz)))
	cam = Camera3D.new()
	cam.fov = Settings.v("fov")
	cam.far = 1200.0
	if preview:
		add_child(cam)
		cam.current = true
		_last_pos = spawn
		_fly_focus = spawn
		return
	player = PlayerBody.new()
	player.level = self
	add_child(player)
	player.global_position = spawn + Vector3.UP * 0.5
	player.head.add_child(cam)
	cam.current = true
	thrower = Thrower.new()
	thrower.level = self
	cam.add_child(thrower)
	start_skill_hearts()
	_last_pos = player.global_position
	current = -1
	traveling = false
	Audio.music(WorldGen.BIOMES[wg.biome_at(spawn.x, spawn.z)].music)
	Game.banner("SEED %s" % seed_text)


static func chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / WorldGen.CHUNK), floori(p.z / WorldGen.CHUNK))


func focus() -> Vector3:
	if player and is_instance_valid(player):
		return player.global_position
	return _fly_focus


# ---------------------------------------------------------------- frame

func _process(dt: float) -> void:
	if preview:
		_fly_over(dt)
	elif not finished:
		stats.time += dt
		var p := player.global_position
		var step := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length()
		if step < 20.0:
			stats["distance"] = float(stats.get("distance", 0.0)) + step
		_last_pos = p
		_regen_t += dt
		if _regen_t >= REGEN_EVERY and hearts < max_hearts:
			_regen_t = 0.0
			hearts += 1
			Fx.popup(player.eye() + player.global_basis * Vector3(0, 0.2, -2), "+♥", Color("ff8a8a"))
			Audio.play("heal")
	_stream_chunks()
	_follow_world(dt)
	_apply_shake()


func _physics_process(dt: float) -> void:
	if preview or finished:
		return
	_lm_t -= dt
	if _lm_t <= 0.0:
		_lm_t = 0.25
		_tick_landmarks()
	_spawn_t -= dt
	if _spawn_t <= 0.0:
		_spawn_t = 1.1
		_try_spawn()
	_tick_specials()
	for r in robots():
		if r.global_position.distance_to(player.global_position) > DESPAWN:
			r.counts_as_kill = false
			r.queue_free()


## Live from Settings > Video.
func set_render_distance(c: int) -> void:
	render_chunks = clampi(c, 2, 16)
	_update_fog()


func set_sim_distance(c: int) -> void:
	sim_chunks = clampi(c, 2, 8)


# ---------------------------------------------------------------- chunks

## Detail a chunk should have now: full (with physics) inside the simulation distance, far (coarse,
## no physics) beyond it (PLAN 1.3 steps 5-6, like Minecraft's simulation vs render distance).
func lod_for(k: Vector2i, c: Vector2i) -> int:
	return 0 if maxi(absi(k.x - c.x), absi(k.y - c.y)) <= sim_chunks else 1


func _stream_chunks() -> void:
	var c := chunk_of(focus())
	var r := render_chunks
	# drop far chunks
	for key in chunks.keys():
		var k: Vector2i = key
		if absi(k.x - c.x) > r + 1 or absi(k.y - c.y) > r + 1:
			chunks[k].queue_free()
			chunks.erase(k)
			chunk_lod.erase(k)
	# release finished worker tasks
	for key in _tasks.keys():
		if WorkerThreadPool.is_task_completed(_tasks[key]):
			WorkerThreadPool.wait_for_task_completion(_tasks[key])
			_tasks.erase(key)
	# turn built data into nodes, nearest first, at most 6 per frame
	_mutex.lock()
	var ready_keys := _results.keys()
	_mutex.unlock()
	ready_keys.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	var added := 0
	for key in ready_keys:
		var k: Vector2i = key
		if _tasks.has(k):
			continue
		_mutex.lock()
		var data: Dictionary = _results[k]
		var far := absi(k.x - c.x) > r + 1 or absi(k.y - c.y) > r + 1
		var stale := int(data.get("lod", 0)) != lod_for(k, c)
		if far or stale or added < 6:
			_results.erase(k)
		_mutex.unlock()
		if far or stale:
			continue
		if chunks.has(k):
			if int(chunk_lod.get(k, 0)) == int(data.get("lod", 0)):
				continue
			# detail changed: swap the node
			chunks[k].queue_free()
			chunks.erase(k)
		if added >= 6:
			break
		_add_chunk(k, data)
		added += 1
	# ask for the nearest missing chunks (a few tasks at a time)
	if _tasks.size() >= 8:
		return
	var want: Array[Vector2i] = []
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var k := c + Vector2i(dx, dz)
			if _tasks.has(k) or _results.has(k):
				continue
			if not chunks.has(k) or int(chunk_lod.get(k, 0)) != lod_for(k, c):
				want.append(k)
	want.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	for k in want.slice(0, 8 - _tasks.size()):
		var gen_ref := wg
		var lod := lod_for(k, c)
		_tasks[k] = WorkerThreadPool.add_task(func():
			var data := gen_ref.build_chunk(k, lod)
			_mutex.lock()
			_results[k] = data
			_mutex.unlock())


func _add_chunk(k: Vector2i, data: Dictionary) -> void:
	if chunks.has(k):
		return
	var node := WorldGen.make_chunk_node(data, _shared)
	add_child(node)
	chunks[k] = node
	chunk_lod[k] = int(data.get("lod", 0))
	# a plant broken less than 10 minutes ago is still broken when its chunk is built again
	for p in node.find_children("*", "BuffPlant", true, false):
		var bp := p as BuffPlant
		if plants_broken.has(bp.plant_id):
			var left := BuffPlant.REGROW - (float(stats.time) - float(plants_broken[bp.plant_id]))
			if left > 0.0:
				bp.set_broken.call_deferred(left)


func _exit_tree() -> void:
	for key in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[key])
	_tasks.clear()


# ---------------------------------------------------------------- sky, water, biome

func _make_sky() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	var sky := Sky.new()
	_sky = ProceduralSkyMaterial.new()
	_sky.sun_angle_max = 25.0
	sky.sky_material = _sky
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL   # the sky changes slowly at biome borders
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.9
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.6
	_env.glow_hdr_threshold = 1.1
	_env.fog_enabled = true
	_env.fog_aerial_perspective = 0.5
	_env.fog_sky_affect = 0.35
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.08
	Settings.apply_environment(_env)
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, -35, 0)
	_sun.light_energy = 1.2
	Settings.apply_sun(_sun)
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)
	_apply_biome_look(WorldGen.BIOMES[0], 1.0)
	_update_fog()


func _update_fog() -> void:
	if _env:
		# fog thickens so the edge of the loaded world fades out
		_env.set_meta("fog_base", 2.2 / (render_chunks * WorldGen.CHUNK))
		Settings.apply_environment(_env)


func _apply_biome_look(b: Dictionary, k: float) -> void:
	_sky.sky_top_color = _sky.sky_top_color.lerp(b.sky_top, k)
	_sky.sky_horizon_color = _sky.sky_horizon_color.lerp(b.sky_horizon, k)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = _sky.ground_bottom_color.lerp(b.sky_ground, k)
	_env.fog_light_color = _env.fog_light_color.lerp(b.fog, k)
	_sun.light_color = _sun.light_color.lerp(b.sun, k)


func _make_water() -> void:
	_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	_water.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.6, 0.68, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.12
	m.metallic = 0.2
	_water.material_override = m
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)


func _follow_world(dt: float) -> void:
	var p := focus()
	_water.global_position = Vector3(snappedf(p.x, 8.0), WorldGen.SEA - 0.15, snappedf(p.z, 8.0))
	var bi := wg.biome_at(p.x, p.z)
	var b: Dictionary = WorldGen.BIOMES[bi]
	# the sky only changes while a biome change is blending in (3 s), never every frame: each change
	# makes Godot re-filter the sky's reflection map (PLAN 1.3 step 4)
	if _sky_blend > 0.0:
		_sky_blend -= dt
		_apply_biome_look(b, 1.0 if _sky_blend <= 0.0 else clampf(dt * 1.6, 0.0, 1.0))
	if b.id != _biome_now:
		var first := _biome_now == ""
		_biome_now = b.id
		_sky_blend = 3.0
		if first:
			_apply_biome_look(b, 1.0)
			_sky_blend = 0.0
		if not preview and not first:
			# no banner: the HUD's top-left corner already names the biome (user, 2026-11-29)
			Audio.music(b.music)


func biome_name() -> String:
	var p := focus()
	return String(WorldGen.BIOMES[wg.biome_at(p.x, p.z)].name)


# ---------------------------------------------------------------- robots

## Landmarks: a name banner when you get close, guards when you come within 45 m,
## and the seed pod (a heart back and 10 seeds) when you walk into it.
func _tick_landmarks() -> void:
	var p := player.global_position
	for lm in wg.landmarks_near(p, 60.0):
		var d := Vector2(lm.pos.x - p.x, lm.pos.z - p.z).length()
		if d < 35.0 and not named.has(lm.id):
			named[lm.id] = true
			Game.banner(String(lm.name).to_upper())
		if d < 45.0 and not guarded.has(lm.id):
			guarded[lm.id] = true
			_spawn_guards(lm)
		if not pods_taken.has(lm.id) and d < 12.0:
			_take_pod(lm)


func _spawn_guards(lm: Dictionary) -> void:
	var count := 2 + mini(int(float(stats.time) / 90.0), 3)
	for i in count:
		var a := TAU * i / count + randf() * 0.5
		var at := Vector3(lm.pos) + Vector3(cos(a), 0.0, sin(a)) * randf_range(6.0, 9.0)
		var h := wg.height_at(at.x, at.z)
		if h < WorldGen.SEA + 0.5:
			continue
		at.y = h
		var id := _pick_enemy(wg.biome_at(at.x, at.z))
		if id == "":
			return
		var r := Registry.make_enemy(id)
		r.position = at + Vector3.UP * 0.2
		add_robot(r)
		r.activate()


## First visit of a landmark (within 12 m): +10 seeds. Its green Glowcap is broken by attacking it.
func _take_pod(lm: Dictionary) -> void:
	pods_taken[lm.id] = true
	stats["pods"] = int(stats.get("pods", 0)) + 1
	Save.data.seeds = int(Save.data.seeds) + 10
	Save.save()
	Fx.popup(player.eye() + player.global_basis * Vector3(0, 0.3, -2.0), "+10 ✿", Color("b8ff6a"))
	Audio.play("heal")


## Landmarks (not yet emptied) within radius, for the compass.
func landmark_marks(radius := 500.0) -> Array:
	var out := []
	for lm in wg.landmarks_near(focus(), radius):
		if not pods_taken.has(lm.id):
			out.append(lm)
	return out


## Difficulty grows with time survived, like a level number.
func danger_level() -> int:
	return 1 + int(float(stats.time) / 35.0)


func robot_cap() -> int:
	return mini(4 + int(float(stats.time) / 30.0), 16)


## The timed specials of the difficulty rules (Difficulty): an Elite every 5 minutes, a boss every 10.
func _tick_specials() -> void:
	if float(stats.time) >= _boss_due:
		_boss_due += 600.0
		var bosses := Registry.enemies.keys().filter(func(id): return bool(Registry.enemies[id].boss))
		if not bosses.is_empty():
			var r := _try_spawn(bosses[randi() % bosses.size()], true)
			if r:
				Fx.popup(player_eye() + Vector3.FORWARD, "BOSS INCOMING", Color("ff4a4a"), 48)
	if float(stats.time) >= _elite_due:
		_elite_due += 300.0
		_try_spawn("", true, true)


## A robot in a ring around the player. force_id: that robot (bosses too); special: ignore the cap;
## elite: spawn it as an Elite. Returns the robot or null.
func _try_spawn(force_id := "", special := false, elite := false) -> Robot:
	if not special and robots().size() >= robot_cap():
		return null
	var p := player.global_position
	var fwd := -player.global_basis.z
	for attempt in 6:
		var ang := randf() * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		# prefer the sides and the back, so robots walk in instead of popping up in view
		if dir.dot(fwd) > 0.55 and attempt < 4:
			continue
		var at := p + dir * randf_range(SPAWN_MIN, SPAWN_MAX)
		if not chunks.has(chunk_of(at)):
			continue
		var h := wg.height_at(at.x, at.z)
		if h < WorldGen.SEA + 0.6:
			continue
		at.y = h
		var id := force_id if force_id != "" else _pick_enemy(wg.biome_at(at.x, at.z))
		if id == "":
			return null
		var r := Registry.make_enemy(id)
		if r.boss and force_id != "":
			r.set_meta("diff_time", maxf(0.0, float(stats.time) - 1.0))
		if elite:
			r.set_meta("elite", true)
		r.position = at
		r.rotation.y = atan2(-(p.x - at.x), -(p.z - at.z))
		add_robot(r)
		r.activate()
		spawn_dists.append(Vector2(at.x - p.x, at.z - p.z).length())
		return r
	return null


func _pick_enemy(biome_i: int) -> String:
	var lvl := danger_level()
	var bias: Dictionary = WorldGen.BIOMES[biome_i].bias
	var pool := []
	var total := 0.0
	var all_bosses := float(stats.time) >= 14400.0   # after 4 hours every robot is a boss
	for id in Registry.enemies:
		var info: Dictionary = Registry.enemies[id]
		if bool(info.boss) != all_bosses or (not all_bosses and int(info.min_level) > lvl):
			continue
		var w := float(bias.get(id, 1.0))
		pool.append([id, w])
		total += w
	if pool.is_empty():
		return "scout" if Registry.enemies.has("scout") else ""
	var r := randf() * total
	for e in pool:
		r -= e[1]
		if r <= 0.0:
			return e[0]
	return pool[pool.size() - 1][0]


func hurt_player(dmg: int, source: Node) -> void:
	var before := hearts
	super.hurt_player(dmg, source)
	if hearts < before:
		_regen_t = 0.0


## Pause menu > SAVE WORLD (user 2026-12-02): one slot with the seed, where you stand, robots scrapped
## and time. Dying in this world deletes it (Game._on_lost).
func save_world() -> void:
	var p := player_feet()
	Save.data.ow_save = {"seed": seed_text, "pos": [p.x, p.y + 0.3, p.z], "kills": int(stats.kills), "time": float(stats.time)}
	Save.save()


func _final_stats(did_win: bool) -> Dictionary:
	var s := super._final_stats(did_win)
	s["mode"] = "open"
	s["seed"] = seed_text
	s["distance"] = float(stats.get("distance", 0.0))
	s["biome"] = biome_name()
	s["pods"] = int(stats.get("pods", 0))
	return s


# ---------------------------------------------------------------- menu background

var _fly_t := 0.0
var _fly_focus := Vector3.ZERO
var _fly_h := 0.0


## Menu background: a slow, smooth fly-over that keeps above the hills.
func _fly_over(dt: float) -> void:
	_fly_t += dt
	var heading := Vector3(0.6, 0.0, -0.8)
	var c := _last_pos + heading * _fly_t * 4.0
	var ground := maxf(maxf(wg.height_at(c.x, c.z), wg.height_at(c.x + heading.x * 25.0, c.z + heading.z * 25.0)), WorldGen.SEA)
	_fly_h = ground + 26.0 if _fly_t < 0.1 else lerpf(_fly_h, ground + 26.0, clampf(dt * 0.6, 0.0, 1.0))
	var eye := Vector3(c.x, _fly_h, c.z)
	var ahead := c + heading * 40.0
	ahead.y = maxf(wg.height_at(ahead.x, ahead.z), WorldGen.SEA) + 2.0
	cam.global_transform = Transform3D(Basis.looking_at(ahead - eye, Vector3.UP), eye)
	_fly_focus = c
