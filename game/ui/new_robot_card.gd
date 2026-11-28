class_name NewRobotCard
extends PanelContainer
## The first time a robot type comes within MEET_DIST of the player, this card slides
## in on the right with its Library entry (live preview, description, key stats) for
## a few seconds. L ("library") opens the full Library page at that robot. Types met
## are saved (Save.data.seen_robots), so each one is introduced once.

const MEET_DIST := 30.0
const SHOW_FOR := 7.0

var _queue: Array[String] = []
var _current := ""
var _t := 0.0
var _scan := 0.0
var _body: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.PAPER, 0.95), 16, UiKit.CLAY, 3, 14))
	custom_minimum_size = Vector2(330, 0)
	# right edge, a little above the middle
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -350.0
	offset_right = -20.0
	offset_top = -230.0
	offset_bottom = -230.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN   # wider content grows to the left, never off screen
	_body = UiKit.vbox(4)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	visible = false


func _process(dt: float) -> void:
	var lvl: Level = Game.level
	if Game.state != "playing" or lvl == null or not is_instance_valid(lvl) or lvl.preview:
		return
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.5
		_look_for_new(lvl)
	if _current != "":
		_t -= TimeCtl.real_dt
		if _t <= 0.0:
			_hide()
	elif not _queue.is_empty():
		_show(_queue.pop_front())


func _look_for_new(lvl: Level) -> void:
	var seen: Array = Save.data.get("seen_robots", [])
	var eye := lvl.player_eye()
	for r in lvl.robots():
		if r.id in seen or r.id in _queue or r.id == _current or not Registry.enemies.has(r.id):
			continue
		if r.global_position.distance_to(eye) <= MEET_DIST:
			_queue.append(r.id)
			seen.append(r.id)
			Save.data.seen_robots = seen
			Save.save()


func _show(id: String) -> void:
	_current = id
	_t = SHOW_FOR
	for c in _body.get_children():
		c.queue_free()
	var info: Dictionary = Registry.enemies[id]
	_body.add_child(UiKit.label("NEW ROBOT" if not info.boss else "NEW BOSS", 15, UiKit.CLAY))
	var row := UiKit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pv := ItemPreview.new(id, 86)
	row.add_child(pv)
	var nv := UiKit.vbox(2)
	nv.add_child(UiKit.title(String(info.name), 24, UiKit.CREAM))
	var desc := UiKit.label(String(info.description), 14)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 200
	nv.add_child(desc)
	row.add_child(nv)
	_body.add_child(row)
	var lines: Array = LibraryMenu.enemy_stats(id).slice(0, 3)
	_body.add_child(UiKit.stat_list(lines, 13))
	_body.add_child(UiKit.label("%s: open in the Library" % Settings.key_name(int(Settings.v("key_library"))), 13, Color(UiKit.MOSS, 0.7)))
	visible = true
	modulate.a = 0.0
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.25)
	Audio.ui("unlock", -6.0)


func _hide() -> void:
	_current = ""
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): visible = _current != "")


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("library") and Game.state == "playing":
		var id := _current
		if id == "":
			var seen: Array = Save.data.get("seen_robots", [])
			id = String(seen.back()) if not seen.is_empty() else ""
		Game.pause(true)
		(Game.main.ui as UiRoot).show_library(id)
		get_viewport().set_input_as_handled()
