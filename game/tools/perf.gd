extends Node
## Performance tour (needs a real window, not --headless):
##   godot --path game --resolution 1600x900 res://tools/perf.tscn -- [--out <abs dir>] [--only place] [--set key=value]
## Visits 9 places and prints one "PERF <place> k=v ..." line per place: fps (V-Sync off, no frame limit),
## GPU and CPU frame time (ms, every viewport summed), draw calls, primitives, objects drawn, video /
## texture / buffer memory (MB), static memory (MB), nodes, live sub-viewports. engine/perf.mjs turns the
## lines into shots/perf.md.

const SETTLE := 1.5
const SAMPLE := 2.5

var only := ""
var main: Node


func _ready() -> void:
	Save.disabled = true
	Game.autopilot = true
	Save.data = Save.defaults()
	Save.data.best = 60            # everything unlocked: full inventory and Library
	Save.data.loadout = ["kunai", "sunstar", "leafrang"]
	Settings.disabled = true
	Settings.values = Settings.DEFAULTS.duplicate()
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--only" and i + 1 < a.size():
			only = a[i + 1]
		elif a[i] == "--set" and i + 1 < a.size():
			var kv := a[i + 1].split("=")
			Settings.values[kv[0]] = str_to_var(kv[1])
	# measure the real cost: no V-Sync, no frame limit
	Settings.values["vsync"] = false
	Settings.values["max_fps"] = 0
	Settings.fps_caps_off = true
	Settings.apply_all()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await wait(1.0)
	await _tour()
	print("PERF_DONE")
	get_tree().quit()


func _tour() -> void:
	# 1-2 menu backgrounds
	if _want("menu_islands"):
		Save.data.mode = "islands"
		Game.show_menu()
		await measure("menu_islands")
	if _want("menu_open"):
		Save.data.mode = "open"
		Save.data.seed_text = "perf"
		Game.show_menu()
		await wait(4.0)   # let the fly-over ring load
		await measure("menu_open")
	Save.data.mode = "islands"
	Game.show_menu()
	await wait(0.5)
	# 3-4 Library from the menu
	if _want("library"):
		main.ui.show_library()
		await measure("library_enemies")
		var lib = main.ui._stack.back()
		lib._set_tab("items")
		await measure("library_items")
		lib._set_tab("maps")
		await measure("library_maps")
		main.ui.back()
	# 5 Islands level, standing still
	if _want("islands") or _want("inventory") or _want("scrap"):
		Game.start_level(4)
		var lvl: Level = Game.level
		lvl.god = true
		while lvl.traveling:
			await get_tree().process_frame
		if _want("islands"):
			await measure("islands_l4")
		if _want("inventory"):
			Game.pause(true)
			main.ui.show_inventory()
			await measure("inventory")
			main.ui.back()
			Game.pause(false)
		if _want("scrap"):
			await _make_scrap(lvl, 100)
			await measure("scrap_100")
	# 6-7 Open World at render distance 5 and 8
	for rd in [5, 8]:
		var place := "open_rd%d" % rd
		if not _want(place) and not _want("open"):
			continue
		Settings.values["render_distance"] = rd
		Game.start_open_world("perf")
		var ow := Game.level as OpenWorld
		ow.god = true
		var want: int = (2 * rd + 1) * (2 * rd + 1)
		var t := 0.0
		while ow.chunks.size() < want and t < 30.0:
			await wait(0.25)
			t += 0.25
		await measure(place, {"chunks": ow.chunks.size(), "load_s": snappedf(t, 0.1)})


func _want(place: String) -> bool:
	return only == "" or place.begins_with(only) or only == place


func _make_scrap(lvl: Level, count: int) -> void:
	var st := lvl.current_station()
	var fwd := -lvl.cam.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var made := 0
	var guard := 0
	while Fx._scrap.size() < count and guard < 80:
		guard += 1
		var side := lvl.cam.global_basis.x * randf_range(-3.0, 3.0)
		var r := st.spawn_robot("scout", lvl.player_feet() + fwd * randf_range(4.0, 7.0) + side)
		r.active = false
		await get_tree().process_frame
		if not is_instance_valid(r) or r.dead:
			continue
		var ch := Projectile.chest(r)
		r.take_hit({"pos": ch, "dir": fwd, "normal": -fwd, "damage": 99.0, "knockback": 2.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": null, "killed": false, "sharp": true})
		made += 1
		await wait(0.05)
	await wait(1.0)


## Every viewport in the tree (the main one first), with time measuring on.
func _viewports() -> Array:
	var out: Array = [get_viewport()]
	_collect(get_tree().root, out)
	for vp in out:
		RenderingServer.viewport_set_measure_render_time((vp as Viewport).get_viewport_rid(), true)
	return out


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is SubViewport:
			out.append(c)
		_collect(c, out)


func measure(place: String, extra := {}) -> void:
	_viewports()
	await wait(SETTLE)
	var frames := 0
	var gpu := 0.0
	var cpu := 0.0
	var draws := 0.0
	var prims := 0.0
	var objs := 0.0
	var t0 := Time.get_ticks_usec()
	var vps: Array = []
	while Time.get_ticks_usec() - t0 < int(SAMPLE * 1000000.0):
		await get_tree().process_frame
		vps = _viewports()
		var g := 0.0
		var c := 0.0
		for vp in vps:
			var rid: RID = (vp as Viewport).get_viewport_rid()
			g += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			c += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += g
		cpu += c + RenderingServer.get_frame_setup_time_cpu()
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		frames += 1
	var secs := (Time.get_ticks_usec() - t0) / 1000000.0
	var f := maxf(frames, 1)
	var mb := 1.0 / (1024.0 * 1024.0)
	var line := "PERF %s fps=%.1f gpu_ms=%.2f cpu_ms=%.2f draws=%d prims=%d objs=%d vmem=%.0f tex=%.0f buf=%.0f static=%.0f nodes=%d subviewports=%d" % [
		place, frames / secs, gpu / f, cpu / f, int(draws / f), int(prims / f), int(objs / f),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) * mb,
		Performance.get_monitor(Performance.MEMORY_STATIC) * mb,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), vps.size() - 1]
	for k in extra:
		line += " %s=%s" % [k, str(extra[k])]
	print(line)


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout
