extends Node
## Player settings (user://settings.cfg) and the input map.
## Read with Settings.v("key"); change with Settings.set_v("key", value), which
## applies and saves at once.

signal changed(key: String)

const PATH := "user://settings.cfg"

const DEFAULTS := {
	"master": 0.9,
	"music": 0.6,
	"sfx": 0.9,
	"ui": 0.8,
	"settings_version": 3,  # bumped when a default must change for existing players too
	"fullscreen": false,
	"vsync": true,
	"max_fps": 60,           # 0 = unlimited (v0.5 performance: 60 by default)
	"msaa": 1,               # 0 off, 1 2x, 2 4x
	"shadows": 2,            # 0 off, 1 sun only, 2 everything
	"glow": false,           # off by default: on Intel UHD it smears moving bars at the screen edge
	"ssao": false,
	"brightness": 0.92,      # user 2026-12-02: the game felt too bright; 1.0 = old look
	"fog": 0.55,
	"cursor_theme": -1,      # -1 = a random cursor + tail theme every start (user 2026-12-02), 0..5 = that one
	# Stats page challenge (user 2026-12-02): debuffs for you / allies (negative), buffs for robots
	"ch_damage": 0.0, "ch_attack_speed": 0.0, "ch_move_speed": 0.0, "ch_jump": 0.0,
	"ch_ally_damage": 0.0, "ch_ally_hp": 0.0,
	"ch_robot_hp": 0.0, "ch_robot_speed": 0.0, "ch_robot_attack": 0.0, "ch_robot_damage": 0.0,             # x the biome / render-distance fog; 1.0 = old look, 0 = no fog
	"render_scale": 1.0,
	"render_distance": 5,    # Open World: chunks (32 m) loaded around the player
	"sim_distance": 4,       # Open World: chunks with full detail + physics (the rest: coarse, no physics)
	"scrap_max": 160,        # scrap pieces kept at once
	"quality": 2,            # 0 Low, 1 Medium, 2 High, 3 Custom (a preset sets the values below)
	"fov": 72.0,
	"shake": 1.0,            # 0..1.5
	"slowmo_scale": 0.25,    # game speed while slow-mo is active
	"slowmo_linger": 0.5,    # real seconds slow-mo stays after the last throw
	"slowmo_start_on": false,
	"show_fps": false,
	"crosshair": 0,          # 0 leaf, 1 dot, 2 cross
	"damage_numbers": true,
	"mastery_on": true,      # weapon Mastery effects + buffs (user 2026-11-30: a switch to turn them off)
	"aim_line": false,       # dotted line showing where the weapon will go (user: off by default)
	"mouse_sens": 1.0,       # mouse look speed multiplier
	"invert_y": false,
	"fly": false,            # Creative Mode: flying
	"third_person": false,   # F3: camera behind the player (v0.5)
	"key_forward": KEY_W,
	"key_back": KEY_S,
	"key_left": KEY_A,
	"key_right": KEY_D,
	"key_jump": KEY_SPACE,
	"key_down": KEY_SHIFT,
	"key_dash": KEY_E,
	"key_highlight": KEY_Z,
	"key_allies": KEY_X,
	"key_library": KEY_L,
	"key_slowmo": KEY_Q,
	"key_slot_1": KEY_1,
	"key_slot_2": KEY_2,
	"key_slot_3": KEY_3,
	"key_pause": KEY_ESCAPE,
	"key_inventory": KEY_TAB,
	"key_camera_view": KEY_F3,
}

## Actions that the settings page lets the player rebind (action -> label).
const REBINDABLE := {
	"forward": "Walk forward",
	"back": "Walk back",
	"left": "Walk left",
	"right": "Walk right",
	"jump": "Jump / fly up",
	"dash": "Dash (tap) / sprint (hold)",
	"down": "Fly down (Creative)",
	"highlight": "Highlight robots",
	"allies": "Highlight allies",
	"library": "Library (new robot)",
	"slowmo": "Slow-mo toggle",
	"slot_1": "Item slot 1",
	"slot_2": "Item slot 2",
	"slot_3": "Item slot 3",
	"inventory": "Inventory",
	"camera_view": "Camera: first / third person",
	"pause": "Pause",
}

## Settings key suffix -> input action, where they differ.
const ACTION_NAMES := {"forward": "move_forward", "back": "move_back", "left": "move_left", "right": "move_right", "down": "move_down"}

var values := {}
var disabled := false     # tests: never write the player's settings file


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	values = DEFAULTS.duplicate()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k in DEFAULTS:
			if cf.has_section_key("s", k):
				values[k] = cf.get_value("s", k)
		# v2 (2026-11-28): glow off for everyone once (it caused moving bars); they can turn it back on
		var ver := int(cf.get_value("s", "settings_version", 1))
		if ver < 2:
			values["glow"] = false
		# v3 (2026-11-29, performance): unlimited frame rate -> 60 once
		if ver < 3 and int(values["max_fps"]) == 0:
			values["max_fps"] = 60
		if ver < 3:
			# performance update: start on the preset that fits this GPU once (the player can change it)
			_apply_preset(auto_quality())
			values["settings_version"] = 3
			save.call_deferred()
	else:
		_apply_preset(auto_quality())   # first start ever
	_setup_input()
	apply_all.call_deferred()


func v(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_v(key: String, value: Variant) -> void:
	values[key] = value
	if key == "quality":
		if int(value) < 3:
			_apply_preset(int(value))
			apply_all()
	elif PRESETS[0].has(key):
		values["quality"] = 3   # one value changed by hand: Custom
	_apply(key)
	save()
	changed.emit(key)


## Graphics presets (PLAN 1.3 step 9). Measured on Intel UHD at 1600x900: shadows are the biggest cost
## (Islands 23 -> 12.5 ms GPU without), then MSAA 2x and render scale (~4.5 ms each).
const PRESETS := [
	{"shadows": 0, "msaa": 0, "render_scale": 0.75, "render_distance": 4, "sim_distance": 3, "scrap_max": 60, "ssao": false, "glow": false},
	{"shadows": 1, "msaa": 0, "render_scale": 0.9, "render_distance": 5, "sim_distance": 3, "scrap_max": 110, "ssao": false, "glow": false},
	{"shadows": 2, "msaa": 1, "render_scale": 1.0, "render_distance": 5, "sim_distance": 4, "scrap_max": 160, "ssao": false, "glow": false},
]


func _apply_preset(q: int) -> void:
	q = clampi(q, 0, 2)
	for k in PRESETS[q]:
		values[k] = PRESETS[q][k]
	values["quality"] = q


## Medium on integrated GPUs (Intel, AMD APUs "Radeon(TM) Graphics"), High otherwise; Low never by itself.
static func auto_quality() -> int:
	if DisplayServer.get_name() == "headless":
		return 2
	var name := RenderingServer.get_video_adapter_name().to_lower()
	var vendor := RenderingServer.get_video_adapter_vendor().to_lower()
	var integrated := RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	if integrated or "intel" in vendor or "intel" in name or name.contains("radeon(tm) graphics"):
		return 1
	return 2


func reset_defaults() -> void:
	values = DEFAULTS.duplicate()
	_setup_input()
	apply_all()
	save()
	changed.emit("")


func save() -> void:
	if disabled:
		return
	var cf := ConfigFile.new()
	for k in values:
		cf.set_value("s", k, values[k])
	cf.save(PATH)


func apply_all() -> void:
	for k in values:
		_apply(k)


func _apply(key: String) -> void:
	match key:
		"master", "music", "sfx", "ui":
			Audio.set_bus_volume(key, float(values[key]))
		"fullscreen":
			if DisplayServer.get_name() != "headless":
				var was_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values[key] else DisplayServer.WINDOW_MODE_WINDOWED)
				if was_full and not values[key]:
					fit_window()
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[key] else DisplayServer.VSYNC_DISABLED)
		"max_fps":
			refresh_fps()
		"msaa":
			var m := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
			get_viewport().msaa_3d = m[clampi(int(values[key]), 0, 2)]
		"render_scale":
			var s := float(values[key])
			get_viewport().scaling_3d_scale = s
			# FSR 1 upscaling looks sharper than plain bilinear below 100%
			get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR
		"sim_distance":
			if Game.level is OpenWorld:
				(Game.level as OpenWorld).set_sim_distance(int(values[key]))
		"glow", "ssao", "shadows", "fov", "brightness", "fog":
			_apply_to_level()
		"render_distance":
			if Game.level is OpenWorld:
				(Game.level as OpenWorld).set_render_distance(int(values[key]))
		_:
			if key.begins_with("key_"):
				_setup_input()


## Frame limits (PLAN 1.3 step 3, like Minecraft's inactivity limit): play uses the "Frame limit"
## setting; menus at most 60; the pause menu 30; a window in the background 15; minimised 5.
var fps_caps_off := false     # tools/perf.gd measures without limits
var _focused := true


func refresh_fps() -> void:
	if fps_caps_off or DisplayServer.get_name() == "headless":
		Engine.max_fps = 0 if fps_caps_off else Engine.max_fps
		return
	var user := int(v("max_fps"))
	var cap := user
	var st := String(Game.state)
	if st == "paused":
		cap = 30
	elif st != "playing":
		cap = 60 if user == 0 else mini(user, 60)
	if not _focused:
		cap = 15
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		cap = 5
	Engine.max_fps = cap


var _min_t := 0.0
var _was_min := false


func _process(dt: float) -> void:
	_min_t += dt
	if _min_t < 1.0:
		return
	_min_t = 0.0
	if DisplayServer.get_name() == "headless":
		return
	var m := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED
	if m != _was_min:
		_was_min = m
		refresh_fps()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		refresh_fps()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
		refresh_fps()


## Sizes the window to fit the screen it is on (16:9, at most 1600x900, at most 90% of the
## usable area so the title bar and the taskbar stay visible) and centres it.
func fit_window() -> void:
	if DisplayServer.get_name() == "headless" or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	var k := minf(1.0, minf(usable.size.x * 0.92 / 1600.0, (usable.size.y * 0.9 - 32.0) / 900.0))
	var want := Vector2i(int(1600.0 * k), int(900.0 * k))
	DisplayServer.window_set_size(want)
	DisplayServer.window_set_position(usable.position + (usable.size - want) / 2 + Vector2i(0, 16))


func _apply_to_level() -> void:
	var lvl: Level = Game.level if Game.level else null
	if lvl == null:
		return
	for c in lvl.find_children("*", "WorldEnvironment", true, false):
		apply_environment((c as WorldEnvironment).environment)
	for c in lvl.find_children("*", "DirectionalLight3D", true, false):
		apply_sun(c)
	if lvl.cam:
		lvl.cam.fov = float(v("fov"))


## Shadow quality on a level's sun (PLAN 1.3 step 7): "Sun only" = 2 cascades on a 2048 map,
## "Everything" = 4 cascades on 4096.
func apply_sun(sun: DirectionalLight3D) -> void:
	var s := int(v("shadows"))
	sun.shadow_enabled = s > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if s >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if DisplayServer.get_name() != "headless":
		RenderingServer.directional_shadow_atlas_set_size(4096 if s >= 2 else 2048, true)


## Applies quality settings to an environment made by a biome.
func apply_environment(env: Environment) -> void:
	if env == null:
		return
	env.glow_enabled = bool(v("glow"))
	env.ssao_enabled = bool(v("ssao"))
	# Brightness and fog (user 2026-12-02 "the game feels so bright and foggy"): the fog was real
	# exponential fog (Open World rd 5: ~50% at 50 m) taking the bright sky colour; the light came from a
	# bright sky ambient under a soft filmic tonemap. The base fog of the biome is kept in meta "fog_base".
	if not env.has_meta("fog_base"):
		env.set_meta("fog_base", env.fog_density)
	var fog := float(v("fog"))
	env.fog_enabled = fog > 0.01
	env.fog_density = float(env.get_meta("fog_base")) * fog
	env.adjustment_enabled = true
	env.adjustment_brightness = float(v("brightness"))
	env.adjustment_contrast = 1.06


func _setup_input() -> void:
	_bind("throw", [_mouse(MOUSE_BUTTON_LEFT)])
	_bind("next_slot", [_mouse(MOUSE_BUTTON_WHEEL_DOWN)])
	_bind("prev_slot", [_mouse(MOUSE_BUTTON_WHEEL_UP)])
	for action in REBINDABLE:
		var evs: Array = [_key(int(v("key_" + action)))]
		if action == "slowmo":
			evs.append(_mouse(MOUSE_BUTTON_RIGHT))
		_bind(ACTION_NAMES.get(action, action), evs)


func _bind(action: String, events: Array) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
	for e in events:
		InputMap.action_add_event(action, e)


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	return e


func _mouse(button: int) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button as MouseButton
	return e


static func key_name(code: int) -> String:
	return OS.get_keycode_string(code as Key)
