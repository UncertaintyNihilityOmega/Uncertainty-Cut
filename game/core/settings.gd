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
	"settings_version": 2,  # bumped when a default must change for existing players too
	"fullscreen": false,
	"vsync": true,
	"max_fps": 0,            # 0 = unlimited
	"msaa": 1,               # 0 off, 1 2x, 2 4x
	"shadows": 2,            # 0 off, 1 sun only, 2 everything
	"glow": false,           # off by default: on Intel UHD it smears moving bars at the screen edge
	"ssao": false,
	"render_scale": 1.0,
	"render_distance": 5,    # Open World: chunks (32 m) loaded around the player
	"fov": 72.0,
	"shake": 1.0,            # 0..1.5
	"slowmo_scale": 0.25,    # game speed while slow-mo is active
	"slowmo_linger": 0.5,    # real seconds slow-mo stays after the last throw
	"slowmo_start_on": false,
	"show_fps": false,
	"crosshair": 0,          # 0 leaf, 1 dot, 2 cross
	"damage_numbers": true,
	"aim_line": false,       # dotted line showing where the weapon will go (user: off by default)
	"mouse_sens": 1.0,       # mouse look speed multiplier
	"invert_y": false,
	"fly": false,            # Creative Mode: flying
	"key_forward": KEY_W,
	"key_back": KEY_S,
	"key_left": KEY_A,
	"key_right": KEY_D,
	"key_jump": KEY_SPACE,
	"key_down": KEY_SHIFT,
	"key_dash": KEY_E,
	"key_highlight": KEY_Z,
	"key_library": KEY_L,
	"key_slowmo": KEY_Q,
	"key_slot_1": KEY_1,
	"key_slot_2": KEY_2,
	"key_slot_3": KEY_3,
	"key_pause": KEY_ESCAPE,
	"key_inventory": KEY_TAB,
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
	"library": "Library (new robot)",
	"slowmo": "Slow-mo toggle",
	"slot_1": "Item slot 1",
	"slot_2": "Item slot 2",
	"slot_3": "Item slot 3",
	"inventory": "Inventory",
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
		if int(cf.get_value("s", "settings_version", 1)) < 2:
			values["glow"] = false
			values["settings_version"] = 2
			save.call_deferred()
	_setup_input()
	apply_all.call_deferred()


func v(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_v(key: String, value: Variant) -> void:
	values[key] = value
	_apply(key)
	save()
	changed.emit(key)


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
			Engine.max_fps = int(values[key])
		"msaa":
			var m := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
			get_viewport().msaa_3d = m[clampi(int(values[key]), 0, 2)]
		"render_scale":
			get_viewport().scaling_3d_scale = float(values[key])
		"glow", "ssao", "shadows", "fov":
			_apply_to_level()
		"render_distance":
			if Game.level is OpenWorld:
				(Game.level as OpenWorld).set_render_distance(int(values[key]))
		_:
			if key.begins_with("key_"):
				_setup_input()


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
	for c in lvl.get_children():
		if c is WorldEnvironment:
			apply_environment(c.environment)
		if c is DirectionalLight3D:
			c.shadow_enabled = int(v("shadows")) > 0
	if lvl.cam:
		lvl.cam.fov = float(v("fov"))


## Applies quality settings to an environment made by a biome.
func apply_environment(env: Environment) -> void:
	if env == null:
		return
	env.glow_enabled = bool(v("glow"))
	env.ssao_enabled = bool(v("ssao"))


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
