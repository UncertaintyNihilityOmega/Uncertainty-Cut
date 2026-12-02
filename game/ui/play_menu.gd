class_name PlayMenu
extends Control
## Choose how to play. Islands: "PLAY LV XXX" (the highest level reached) and, after level 100,
## "PLAY LV N" (any level; it never changes the highest level). Open World: a new world (seed box,
## empty = random), the saved world (pause menu > SAVE WORLD), and the daily seed.
## Short labels only (user 2026-12-02): explanations live on the Hints page.

const LV_N_FROM := 100   # "Play LV N" unlocks after this level

var _biome: OptionButton
var _seed: LineEdit
var _lv: LineEdit
var _biome_ids: Array[String] = [""]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.5))
	var p := UiKit.panel(Vector2(900, 0))
	add_child(UiKit.center(p))
	var v := UiKit.vbox(14)
	p.add_child(v)
	v.add_child(UiKit.title("CHOOSE A WORLD", 46, UiKit.SUN))
	var row := UiKit.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)

	# Islands
	var a := _card(row, "ISLANDS")
	var brow := UiKit.hbox(8)
	brow.add_child(UiKit.label("Biome:", 18))
	_biome = OptionButton.new()
	_biome.add_item("Mixed")
	for b in Registry.biome_list():
		if not b.islands:
			continue   # Open World only (volcano)
		_biome.add_item(b.display_name)
		_biome_ids.append(b.id)
	_biome.select(maxi(0, _biome_ids.find(String(Save.data.get("island_biome", "")))))
	_biome.custom_minimum_size.x = 250
	brow.add_child(_biome)
	a.add_child(brow)
	var top := int(Save.data.level)
	var go_a := UiKit.button("PLAY LV %d" % top, func(): _play_islands(top), 360)
	a.add_child(go_a)
	if int(Save.data.best) >= LV_N_FROM:
		var nrow := UiKit.hbox(8)
		_lv = LineEdit.new()
		_lv.placeholder_text = "N"
		_lv.text = ""          # never saved (user): empty every time
		_lv.custom_minimum_size = Vector2(110, 44)
		_lv.add_theme_font_size_override("font_size", 18)
		var go_n := UiKit.button("PLAY LV N", func():
			var n := _lv.text.strip_edges().to_int()
			if n >= 1:
				_play_islands(n), 240)
		nrow.add_child(go_n)
		nrow.add_child(_lv)
		_lv.text_submitted.connect(func(_t): go_n.pressed.emit())
		a.add_child(nrow)

	# Open World
	var b := _card(row, "OPEN WORLD")
	var srow := UiKit.hbox(8)
	srow.add_child(UiKit.label("Seed:", 18))
	_seed = LineEdit.new()
	_seed.text = ""   # never pre-filled (user 2026-11-30): an empty box = a new random world
	_seed.custom_minimum_size = Vector2(250, 40)
	_seed.add_theme_font_size_override("font_size", 18)
	srow.add_child(_seed)
	b.add_child(srow)
	var go_b := UiKit.button("PLAY NEW WORLD", func():
		Save.data.seed_text = _seed.text.strip_edges()
		Save.data.mode = "open"
		Save.save()
		Game.start_open_world(_seed.text), 360)
	b.add_child(go_b)
	_seed.text_submitted.connect(func(_t): go_b.pressed.emit())
	var saved: Dictionary = Save.data.get("ow_save", {})
	var go_s := UiKit.button("PLAY SAVED WORLD", func():
		Save.data.mode = "open"
		Save.save()
		Game.start_open_world(String(saved.get("seed", "")), saved), 360)
	go_s.disabled = saved.is_empty()
	b.add_child(go_s)
	if not saved.is_empty():
		var t := float(saved.get("time", 0.0))
		b.add_child(UiKit.label("%d:%02d  ·  %d robots" % [int(t) / 60, int(t) % 60, int(saved.get("kills", 0))], 15, UiKit.CLAY))
	var date := Save.today()
	var daily := UiKit.button("DAILY  ·  %s" % date, func():
		Save.data.mode = "open"
		Save.save()
		Game.start_open_world(date), 360)
	daily.add_theme_stylebox_override("normal", UiKit.box(UiKit.SUN.darkened(0.15), 12, UiKit.SUN.darkened(0.4), 2, 16))
	daily.add_theme_stylebox_override("hover", UiKit.box(UiKit.SUN, 12, UiKit.CREAM, 2, 16))
	b.add_child(daily)
	var dl := PlayMenu.daily_line(date)
	if dl != "":
		b.add_child(UiKit.label(dl, 15, UiKit.CLAY))

	var back := UiKit.small_button("Back", func(): (get_parent().get_parent() as UiRoot).back(), UiKit.CLAY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 160
	v.add_child(back)
	(go_b if Save.data.get("mode", "islands") == "open" else go_a).grab_focus.call_deferred()


func _play_islands(n: int) -> void:
	Save.data.island_biome = _biome_ids[_biome.selected]
	Save.data.mode = "islands"
	Save.save()
	Game.start_level(n)


func _card(parent: Control, title: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.55), 16, Color(0, 0, 0, 0), 0, 18))
	pc.custom_minimum_size = Vector2(410, 300)
	parent.add_child(pc)
	var v := UiKit.vbox(10)
	pc.add_child(v)
	v.add_child(UiKit.title(title, 34, UiKit.CREAM))
	return v


## "Today's best: 3:42 · 27 robots · 410 m", or "" when there is no daily run today.
static func daily_line(date: String) -> String:
	var d := Save.daily_best(date)
	if d.is_empty():
		return ""
	var t := float(d.get("time", 0.0))
	return "Today's best: %d:%02d  ·  %d robots  ·  %d m" % [int(t) / 60, int(t) % 60, int(d.get("kills", 0)), int(d.get("distance", 0.0))]


func refresh() -> void:
	pass
