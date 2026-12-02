class_name UiRoot
extends Control
const HintsMenu := preload("res://ui/hints_menu.gd")
const StatsMenu := preload("res://ui/stats_menu.gd")
## Holds the HUD and a stack of menu screens. Game calls show_*().

var hud: Hud
var _stack: Array[Control] = []
var _screen_layer: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	hud = Hud.new()
	add_child(hud)
	hud.visible = false
	_screen_layer = Control.new()
	_screen_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_layer)
	add_child(MouseTrail.new())   # also sets the cursor of the theme (ui/cursor_themes.gd)


func _clear() -> void:
	for s in _stack:
		if is_instance_valid(s):
			s.queue_free()
	_stack.clear()


func push(screen: Control) -> void:
	if not _stack.is_empty():
		_stack.back().visible = false
	_stack.append(screen)
	_screen_layer.add_child(screen)
	_update_mouse()


## Closes the top screen (Esc / Back). Closing the pause menu resumes play.
func back() -> void:
	if _stack.is_empty():
		return
	var top: Control = _stack.pop_back()
	top.queue_free()
	if _stack.is_empty():
		if Game.state == "paused":
			Game.pause(false)
	else:
		_stack.back().visible = true
		if _stack.back().has_method("refresh"):
			_stack.back().refresh()
	_update_mouse()


func show_menu() -> void:
	_clear()
	hud.visible = false
	push(MainMenu.new())


func show_hud() -> void:
	_clear()
	hud.visible = true
	hud.refresh()
	_update_mouse()


func show_pause() -> void:
	_clear()
	push(PauseMenu.new())


func show_settings() -> void:
	push(SettingsMenu.new())


func show_inventory() -> void:
	for s in _stack:
		if s is InventoryMenu:
			return
	push(InventoryMenu.new())


func show_stats() -> void:
	for s in _stack:
		if s is StatsMenu:
			return
	push(StatsMenu.new())


func show_hints() -> void:
	for s in _stack:
		if s is HintsMenu:
			return
	push(HintsMenu.new())


func show_play() -> void:
	push(PlayMenu.new())


func show_library(focus_id := "") -> void:
	for s in _stack:
		if s is LibraryMenu:
			return
	push(LibraryMenu.new(focus_id))


func show_result(stats: Dictionary, newly: Array) -> void:
	_clear()
	hud.visible = false
	push(ResultScreen.new(stats, newly))


func banner(text: String) -> void:
	hud.show_banner(text)


func hud_refresh() -> void:
	if hud.visible:
		hud.refresh()


func pointer_over_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null or not _stack.is_empty()


func _update_mouse() -> void:
	if Game.headless:
		return
	var playing := hud.visible and _stack.is_empty()
	var walk := playing and Game.level != null and is_instance_valid(Game.level) and not Game.level.autopilot
	if walk:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if playing else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not _stack.is_empty() and Game.state != "paused" and Game.state != "playing":
		if _stack.size() > 1:
			back()
			get_viewport().set_input_as_handled()
