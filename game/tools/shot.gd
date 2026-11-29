extends Node
## Screenshot tour (needs a real window, not --headless):
##   godot --path game res://tools/shot.tscn -- [--level n] [--out <abs dir>] [--only name]
## Saves menu, play, slowmo, hit, inventory, settings, library(_items, _maps), result PNGs.

var out_dir := "user://shots"
var level_n := 4
var only := ""
var main: Node


func _ready() -> void:
	Save.disabled = true
	Game.autopilot = true
	Save.data = Save.defaults()
	Save.data.best = 12
	Save.data.loadout = ["kunai", "", ""]
	# the tour runs on default settings, never the player's own (and never saves them)
	Settings.disabled = true
	Settings.values = Settings.DEFAULTS.duplicate()
	Settings.apply_all()
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out_dir = a[i + 1]
		elif a[i] == "--level" and i + 1 < a.size():
			level_n = int(a[i + 1])
		elif a[i] == "--only" and i + 1 < a.size():
			only = a[i + 1]
		elif a[i] == "--set" and i + 1 < a.size():
			# --set key=value: a Settings value for this tour only (not saved)
			var kv := a[i + 1].split("=")
			Settings.values[kv[0]] = str_to_var(kv[1])
			Settings.apply_all()
	DirAccess.make_dir_recursive_absolute(out_dir)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await wait(1.2)
	# sweep the mouse so the menu trail shows
	var vs := get_viewport().get_visible_rect().size
	for i in 14:
		var k := i / 13.0
		get_viewport().warp_mouse(Vector2(vs.x * (0.45 + 0.35 * k), vs.y * (0.62 - 0.25 * sin(k * PI))))
		await get_tree().process_frame
	await snap("menu")
	Game.start_level(level_n)
	var lvl: Level = Game.level
	lvl.god = true
	while lvl.traveling:
		await get_tree().process_frame
	await wait(0.4)
	Game.banner("ISLAND CLEAR")   # shows the top-line popup in the shot
	if "--skills-demo" in OS.get_cmdline_user_args():
		# v0.6 HUD pieces: bonus hearts, a shield heart, two buffs
		for i in 3:
			Skills.grant_bonus_heart()
		lvl.shield_max = 1
		lvl.shield = 1
		Skills.add_buff("SolarVampire", 42.0, {"attack_speed": 20.0}, Color("ff5a7a"))
		Skills.add_buff("SolarAegis", 0.0, {"damage_taken": 0.7}, Color("f2b33d"), true)
	await wait(0.3)
	await snap("play")
	TimeCtl.set_enabled(true)
	for i in 5:
		var r := _target(lvl)
		if r:
			lvl.thrower.throw_toward(r.global_position + Vector3.UP * 1.2)
		TimeCtl.notify_throw()
		await wait(0.12)
	await snap("slowmo")
	await wait(0.6)
	await snap("hit")
	# close-up of a clean cut: a scout 3.5 m ahead, finished by a sharp hit
	if only == "" or only == "cut":
		var cst := lvl.current_station()
		var fwd := -lvl.cam.global_basis.z
		fwd.y = 0.0
		var cs := cst.spawn_robot("scout", lvl.player_feet() + fwd.normalized() * 3.5)
		cs.active = false
		cs.rotation.y = lvl.player.rotation.y
		await wait(0.2)
		if not is_instance_valid(cs) or cs.dead:
			cs = cst.spawn_robot("scout", lvl.player_feet() + fwd.normalized() * 3.5)
			cs.active = false
			await get_tree().process_frame
		var ch := Projectile.chest(cs)
		cs.take_hit({"pos": ch, "dir": fwd.normalized(), "normal": -fwd, "damage": 99.0, "knockback": 2.0, "weakspot": false, "armor": 1.0, "part": null, "robot": cs, "projectile": null, "killed": false, "sharp": true})
		Engine.time_scale = 0.15
		await wait(0.12)
		await snap("cut")
		Engine.time_scale = 1.0
	TimeCtl.set_enabled(false)
	Game.pause(true)
	main.ui.show_inventory()
	await wait(0.5)
	await snap("inventory")
	main.ui.back()
	main.ui.show_settings()
	await wait(0.3)
	await snap("settings")
	main.ui.back()
	main.ui.show_library()
	await wait(0.6)
	await snap("library")
	var lib = main.ui._stack.back()
	for tab in ["items", "maps"]:
		lib._set_tab(tab)
		await wait(0.5)
		await snap("library_" + tab)
	main.ui.back()
	Game.pause(false)
	var t := 0.0
	while lvl.result == "" and t < 60.0:
		var r := _target(lvl)
		if r and not lvl.traveling:
			lvl.thrower.throw_toward(r.global_position + Vector3.UP * 1.2)
		await wait(0.25)
		t += 0.25
	await wait(2.2)
	await snap("result")
	# on foot: Z boxes on the robots, then a look along the first bridge
	Game.autopilot = false
	Game.start_level(level_n)
	var wl: Level = Game.level
	wl.god = true
	RobotMarkers.enabled = true
	await wait(0.3)
	wl.player.look_at_point(wl.gen.stations[0].look_target())
	await wait(1.4)
	var wf0 := Engine.get_frames_drawn()
	var wt := TimeCtl.real_now()
	await wait(1.5)
	print("DATA islands walk: %.0f fps" % ((Engine.get_frames_drawn() - wf0) / (TimeCtl.real_now() - wt)))
	await snap("walk")
	RobotMarkers.enabled = false
	var st1: Station = wl.gen.stations[1] if wl.gen.stations.size() > 1 else wl.gen.stations[0]
	wl.player.global_position = st1.perch + (st1.perch - st1.center).normalized() * 1.5 + Vector3.UP * 0.1
	wl.player.look_at_point(st1.perch.lerp(st1.center, 0.35) + Vector3.UP * 0.4)
	wl.player.rotation.y += 0.5
	await wait(0.5)
	await snap("bridge")
	# Open World: the mode picker, then a world, timed
	if only == "" or only.begins_with("open") or only == "play_menu" or only == "landmark":
		Game.show_menu()
		await wait(0.5)
		Save.data.daily = {Save.today(): {"time": 222.0, "kills": 27, "distance": 410.0}}
		main.ui.show_play()
		await wait(0.4)
		await snap("play_menu")
		var t0 := TimeCtl.real_now()
		Game.start_open_world("uncertainty")
		var ow: OpenWorld = Game.level
		ow.god = true
		var full := (ow.render_chunks * 2 + 1) * (ow.render_chunks * 2 + 1)
		while ow.chunks.size() < full and TimeCtl.real_now() - t0 < 20.0:
			await get_tree().process_frame
		var load_s := TimeCtl.real_now() - t0
		ow.player.head.rotation.x = -0.08
		await wait(2.0)
		var frames0 := Engine.get_frames_drawn()
		var tf := TimeCtl.real_now()
		await wait(2.0)
		var sun_shadow := false
		for ch in ow.get_children():
			if ch is DirectionalLight3D:
				sun_shadow = ch.shadow_enabled
				ch.shadow_enabled = false
		var f1 := Engine.get_frames_drawn()
		var t1 := TimeCtl.real_now()
		await wait(1.5)
		print("DATA open without sun shadows: %.0f fps" % ((Engine.get_frames_drawn() - f1) / (TimeCtl.real_now() - t1)))
		for ch in ow.get_children():
			if ch is DirectionalLight3D:
				ch.shadow_enabled = sun_shadow
		print("DATA open: %d chunks (render distance %d) in %.2f s, %.0f fps" % [ow.chunks.size(), ow.render_chunks, load_s, (Engine.get_frames_drawn() - frames0) / (TimeCtl.real_now() - tf)])
		await snap("open")
		print("DATA yaw before ", ow.player.rotation.y)
		ow.player.rotation.y += 2.2
		ow.player.head.rotation.x = -0.2
		await wait(0.6)
		print("DATA yaw after wait ", ow.player.rotation.y, " basis ", ow.player.global_basis.z)
		await snap("open_2")
		# the nearest landmark, seen from 20 m, with the compass and a new-robot card
		var lms: Array = ow.wg.landmarks_near(ow.player.global_position, 900.0)
		if not lms.is_empty():
			lms.sort_custom(func(x, y): return Vector3(x.pos).distance_to(ow.player.global_position) < Vector3(y.pos).distance_to(ow.player.global_position))
			var lm: Dictionary = lms[0]
			var from := Vector3(lm.pos) + Vector3(14.0, 0.0, 14.0)
			from.y = ow.wg.height_at(from.x, from.z) + 0.5
			ow.player.global_position = from
			ow.player.velocity = Vector3.ZERO
			ow.player.look_at_point(Vector3(lm.pos) + Vector3.UP * 4.0)
			ow.player.rotation.y += 0.25
			var tl := TimeCtl.real_now()
			while TimeCtl.real_now() - tl < 6.0:
				ow.player.look_at_point(Vector3(lm.pos) + Vector3.UP * 4.0)
				ow.player.rotation.y += 0.25
				await get_tree().process_frame
			await snap("landmark")
		Save.data.mode = "open"
		Save.data.seed_text = "uncertainty"
		Game.show_menu()
		await wait(2.5)
		await snap("open_menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()


func _target(lvl: Level) -> Robot:
	var st := lvl.current_station()
	for r in lvl.robots():
		if r.station == st:
			return r
	var all := lvl.robots()
	return all[0] if not all.is_empty() else null


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func snap(shot_name: String) -> void:
	if only != "" and only != shot_name:
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(shot_name + ".png"))
	print("SHOT ", out_dir.path_join(shot_name + ".png"))
