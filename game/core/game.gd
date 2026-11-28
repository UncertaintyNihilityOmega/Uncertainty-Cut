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


func _clear_level() -> void:
	get_tree().paused = false
	TimeCtl.reset()
	Fx.clear()
	if level and is_instance_valid(level):
		level.queue_free()
	level = null


func start_level(n: int) -> void:
	_clear_level()
	level = Level.new(n)
	level.won.connect(_on_won)
	level.lost.connect(_on_lost)
	main.world.add_child(level)
	_set_state("playing")
	if main.ui:
		main.ui.show_hud()


func start_open_world(seed_text: String) -> void:
	_clear_level()
	level = OpenWorld.new(seed_text)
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
	start_level(int(Save.data.level))


func show_menu() -> void:
	_clear_level()
	# the menu background follows the last mode played
	if Save.data.get("mode", "islands") == "open":
		var st := String(Save.data.get("seed_text", ""))
		level = OpenWorld.new(st if st != "" else "menu", true)
	else:
		level = Level.new(maxi(1, int(Save.data.level)), true)
	main.world.add_child(level)
	Audio.music("music_menu" if Audio.has_sound("music_menu") else "music_verdant")
	_set_state("menu")
	if main.ui:
		main.ui.show_menu()


func pause(on: bool) -> void:
	if on and state == "playing":
		get_tree().paused = true
		_set_state("paused")
		main.ui.show_pause()
	elif not on and state == "paused":
		get_tree().paused = false
		_set_state("playing")
		main.ui.show_hud()


func _on_won(stats: Dictionary) -> void:
	var newly := Save.record(stats)
	_set_state("result")
	main.ui.show_result(stats, newly)


func _on_lost(stats: Dictionary) -> void:
	if stats.get("mode", "") == "open":
		stats["daily_new_best"] = Save.record_open(stats)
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
		if state == "playing":
			pause(true)
		main.ui.show_inventory()
		get_viewport().set_input_as_handled()
