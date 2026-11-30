class_name PlayMenu
extends Control
## Choose how to play: Islands (the levels, with an optional biome) or Open World
## (an endless world from a seed; an empty seed box picks a random seed).

var _biome: OptionButton
var _seed: LineEdit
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
	var a := _card(row, "ISLANDS", "Floating gardens joined by bridges. Clear every island to finish the level; new items unlock as you go.")
	a.add_child(UiKit.label("Level %d" % int(Save.data.level), 20, UiKit.CLAY))
	var brow := UiKit.hbox(8)
	brow.add_child(UiKit.label("Biome:", 18))
	_biome = OptionButton.new()
	_biome.add_item("Any (changes every few levels)")
	for b in Registry.biome_list():
		_biome.add_item(b.display_name)
		_biome_ids.append(b.id)
	_biome.select(maxi(0, _biome_ids.find(String(Save.data.get("island_biome", "")))))
	_biome.custom_minimum_size.x = 250
	brow.add_child(_biome)
	a.add_child(brow)
	var go_a := UiKit.button("PLAY ISLANDS", func():
		Save.data.island_biome = _biome_ids[_biome.selected]
		Save.data.mode = "islands"
		Save.save()
		Game.start_level(int(Save.data.level)), 360)
	a.add_child(go_a)

	# Open World
	var b := _card(row, "OPEN WORLD", "An endless world of meadows, misty woods, dunes, fjords and rust flats. Robots come from all around; survive as long as you can.")
	var srow := UiKit.hbox(8)
	srow.add_child(UiKit.label("Seed:", 18))
	_seed = LineEdit.new()
	_seed.placeholder_text = "empty = random"
	_seed.text = ""   # never pre-filled (user 2026-11-30): an empty box = a new random world
	_seed.custom_minimum_size = Vector2(250, 40)
	_seed.add_theme_font_size_override("font_size", 18)
	srow.add_child(_seed)
	b.add_child(srow)
	b.add_child(UiKit.label("The same seed always makes the same world.", 14, Color(UiKit.MOSS, 0.7)))
	var go_b := UiKit.button("PLAY OPEN WORLD", func():
		Save.data.seed_text = _seed.text.strip_edges()
		Save.data.mode = "open"
		Save.save()
		Game.start_open_world(_seed.text), 360)
	b.add_child(go_b)
	_seed.text_submitted.connect(func(_t): go_b.pressed.emit())
	# the daily seed: today's date, the same world for everyone today
	var date := Save.today()
	var daily := UiKit.button("DAILY  ·  %s" % date, func():
		Save.data.mode = "open"
		Save.save()
		Game.start_open_world(date), 360)
	daily.add_theme_stylebox_override("normal", UiKit.box(UiKit.SUN.darkened(0.15), 12, UiKit.SUN.darkened(0.4), 2, 16))
	daily.add_theme_stylebox_override("hover", UiKit.box(UiKit.SUN, 12, UiKit.CREAM, 2, 16))
	b.add_child(daily)
	b.add_child(UiKit.label(PlayMenu.daily_line(date), 15, UiKit.CLAY))

	var back := UiKit.small_button("Back", func(): (get_parent().get_parent() as UiRoot).back(), UiKit.CLAY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 160
	v.add_child(back)
	(go_b if Save.data.get("mode", "islands") == "open" else go_a).grab_focus.call_deferred()


func _card(parent: Control, title: String, text: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.55), 16, Color(0, 0, 0, 0), 0, 18))
	pc.custom_minimum_size = Vector2(410, 300)
	parent.add_child(pc)
	var v := UiKit.vbox(10)
	pc.add_child(v)
	v.add_child(UiKit.title(title, 34, UiKit.CREAM))
	var l := UiKit.label(text, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 370
	v.add_child(l)
	return v


## "Today: 3:42 · 27 robots · 410 m" or "No daily run yet today".
static func daily_line(date: String) -> String:
	var d := Save.daily_best(date)
	if d.is_empty():
		return "No daily run yet today: same world for everyone today."
	var t := float(d.get("time", 0.0))
	return "Today's best: %d:%02d  ·  %d robots  ·  %d m" % [int(t) / 60, int(t) % 60, int(d.get("kills", 0)), int(d.get("distance", 0.0))]


func refresh() -> void:
	pass
