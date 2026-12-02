extends Node
## Game flow: menu -> level -> result -> next level. Owns the current Level and
## talks to the UI root. Content code calls: Game.level, Game.banner(text),
## Game.note(stat), Game.is_playing().

signal state_changed(state: String)

var level: Level
var main: Node            # main.gd (has .world and .ui)
var state := "boot"       # boot | menu | playing | paused | result
var test_overrides := {}  # headless checker: {biome, encounter, enemy}
var headless := false
var autopilot := false    # screenshot tour: levels glide perch to perch like the headless tests
var carry_allies: Array = []  # Islands: allies kept for the next level (Level._carry_allies_out / _in)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	headless = DisplayServer.get_name() == "headless"


func register_main(m: Node) -> void:
	main = m


func is_playing() -> bool:
	return state == "playing" and level != null and is_instance_valid(level) and not level.finished


func _set_state(s: String) -> void:
	state = s
	state_changed.emit(s)
	Settings.refresh_fps()


func _clear_level() -> void:
	if level and is_instance_valid(level) and not level.preview:
		Save.save()   # Mastery kill counts of a level left early
	get_tree().paused = false
	_freeze_world(false)   # RESTART / MAIN MENU from the pause menu left 3D drawing off (blue screen, user 2026-11-30)
	if main and main.ui and main.ui.hud:
		main.ui.hud.visible = true
	TimeCtl.reset()
	Fx.clear()
	if level and is_instance_valid(level):
		level.queue_free()
		# once the old level is really freed, drop the meshes/materials only it used
		get_tree().create_timer(0.5, true, false, true).timeout.connect(Mk.prune)
	level = null
	if main and main.backdrop:
		main.backdrop.stop()


func start_level(n: int) -> void:
	_clear_level()
	level = Level.new(n)
	level.won.connect(_on_won)
	level.lost.connect(_on_lost)
	main.world.add_child(level)
	_set_state("playing")
	if main.ui:
		main.ui.show_hud()


## resume = a saved world (Save.data.ow_save: seed, pos, kills, time) or {} for a new run.
func start_open_world(seed_text: String, resume := {}) -> void:
	_clear_level()
	level = OpenWorld.new(seed_text)
	(level as OpenWorld).resume = resume
	level.won.connect(_on_won)
	level.lost.connect(_on_lost)
	main.world.add_child(level)
	_set_state("playing")
	if main.ui:
		main.ui.show_hud()


func restart() -> void:
	if level is OpenWorld:
		start_open_world((level as OpenWorld).seed_text)
		return
	start_level(level.n if level else int(Save.data.level))


func next_level() -> void:
	start_level(level.n + 1 if level and is_instance_valid(level) and not (level is OpenWorld) else int(Save.data.level))


func show_menu() -> void:
	_clear_level()
	# the menu background follows the last mode played: pre-rendered pictures (PLAN 1.3 step 2);
	# the live world only when there are no pictures yet, headless, or for the picture tool itself
	var mode := String(Save.data.get("mode", "islands"))
	if not headless and not main.menu_pictures_off and MenuBackdrop.available():
		main.backdrop.start(mode)
	elif mode == "open":
		var st := String(Save.data.get("seed_text", ""))
		level = OpenWorld.new(st if st != "" else "menu", true)
	else:
		level = Level.new(maxi(1, int(Save.data.level)), true)
	if level:
		main.world.add_child(level)
	Audio.music("music_menu" if Audio.has_sound("music_menu") else "music_verdant")
	_set_state("menu")
	if main.ui:
		main.ui.show_menu()


func pause(on: bool) -> void:
	if on and state == "playing":
		_freeze_world(true)
		get_tree().paused = true
		_set_state("paused")
		main.ui.show_pause()
	elif not on and state == "paused":
		_freeze_world(false)
		get_tree().paused = false
		_set_state("playing")
		main.ui.show_hud()


## While paused the 3D world is not drawn at all: the last frame stays on screen as a still picture
## (PLAN 1.3: menus over a paused level cost as much as playing before).
func _freeze_world(on: bool) -> void:
	if headless or main == null or main.backdrop == null:
		return
	var vp := main.get_viewport()
	if on:
		var img := vp.get_texture().get_image()
		if img == null or img.is_empty():
			return
		main.backdrop.freeze(ImageTexture.create_from_image(img))
		main.ui.hud.visible = false   # it is in the still picture
		vp.disable_3d = true
	else:
		vp.disable_3d = false
		main.backdrop.stop()


func _on_won(stats: Dictionary) -> void:
	var newly := Save.record(stats)
	_set_state("result")
	main.ui.show_result(stats, newly)


func _on_lost(stats: Dictionary) -> void:
	if stats.get("mode", "") == "open":
		stats["daily_new_best"] = Save.record_open(stats)
		# dying loses the world (user 2026-12-02): a saved copy of this world is deleted
		if String((Save.data.get("ow_save", {}) as Dictionary).get("seed", "")) == String(stats.get("seed", "")):
			Save.data.erase("ow_save")
			Save.save()
	else:
		Save.record(stats)
	_set_state("result")
	main.ui.show_result(stats, [])


func note(stat: String) -> void:
	var s: Dictionary = Save.data.stats
	s[stat] = int(s.get(stat, 0)) + 1


func banner(text: String) -> void:
	if main and main.ui:
		main.ui.banner(text)
	Audio.play("banner")


func hud_refresh() -> void:
	if main and main.ui:
		main.ui.hud_refresh()


func pointer_over_ui() -> bool:
	if main and main.ui:
		return main.ui.pointer_over_ui()
	return false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if state == "playing":
			pause(true)
		elif state == "paused":
			main.ui.back()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("inventory") and state in ["playing", "paused", "menu"]:
		# Tab again closes the inventory (user, v0.5); back to play if Tab opened it from play
		if not main.ui._stack.is_empty() and main.ui._stack.back() is InventoryMenu:
			main.ui.back()
			if state == "paused" and _inv_paused:
				pause(false)
			_inv_paused = false
		else:
			_inv_paused = state == "playing"
			if state == "playing":
				pause(true)
			main.ui.show_inventory()
		get_viewport().set_input_as_handled()


var _inv_paused := false   # the inventory paused the game (Tab from play)
