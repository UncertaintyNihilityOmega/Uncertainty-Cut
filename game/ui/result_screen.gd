class_name ResultScreen
extends Control
const Difficulty := preload("res://core/difficulty.gd")  # no class_name: works before an editor import
## Level Complete / Wilted screen with stars, stats and newly unlocked items.

var stats := {}
var newly: Array = []


func _init(s: Dictionary = {}, unlocked: Array = []) -> void:
	stats = s
	newly = unlocked


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.35))
	var won: bool = stats.get("won", false)
	if stats.get("mode", "") == "open":
		_open_world()
		return
	var col := UiKit.vbox(14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(UiKit.center(col))
	var t := UiKit.title("Level Complete" if won else "Wilted...", 96, UiKit.CREAM if won else Color("ff9a8a"))
	col.add_child(t)
	t.pivot_offset = Vector2(400, 60)
	t.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(t, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if won:
		var st := UiKit.title(UiKit.stars_text(int(stats.stars)), 64, UiKit.SUN)
		col.add_child(st)
	var p := UiKit.panel(Vector2(520, 0))
	var pc := CenterContainer.new()
	pc.add_child(p)
	col.add_child(pc)
	var v := UiKit.vbox(6)
	p.add_child(v)
	v.add_child(UiKit.label("Robots scrapped: %d   (ring-outs %d)" % [stats.get("kills", 0), stats.get("falls", 0)], 20))
	v.add_child(UiKit.label("Attacks: %d" % stats.get("throws", 0), 20))
	v.add_child(UiKit.label("Time: %.1f s    Hearts left: %d" % [float(stats.get("time", 0.0)), int(stats.get("hearts", 0))], 20))
	if won:
		v.add_child(UiKit.label("+%d ✿ seeds" % int(round((int(stats.get("kills", 0)) + int(stats.stars) * 5) * Difficulty.seeds_mult(int(stats.get("level", 1))))), 20, UiKit.LEAF))
	for id in newly:
		var row := UiKit.hbox(12)
		row.add_child(ItemPreview.new(id, 80))
		var rv := UiKit.vbox(0)
		rv.add_child(UiKit.label("NEW ITEM UNLOCKED", 15, UiKit.CLAY))
		rv.add_child(UiKit.label(Registry.item_name(id), 24))
		row.add_child(rv)
		v.add_child(row)
	if not newly.is_empty():
		Audio.ui("unlock")
	var btns := UiKit.hbox(12)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(btns)
	var main_btn: Button
	if won:
		main_btn = UiKit.button("NEXT LEVEL", func(): Game.next_level(), 240)
	else:
		main_btn = UiKit.button("TRY AGAIN", func(): Game.restart(), 240)
	btns.add_child(main_btn)
	btns.add_child(UiKit.button("INVENTORY", func(): (get_parent().get_parent() as UiRoot).show_inventory(), 200))
	btns.add_child(UiKit.button("MENU", func(): Game.show_menu(), 160))
	main_btn.grab_focus.call_deferred()


## End of an Open World run.
func _open_world() -> void:
	var col := UiKit.vbox(14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(UiKit.center(col))
	col.add_child(UiKit.title("Wilted...", 96, Color("ff9a8a")))
	var p := UiKit.panel(Vector2(560, 0))
	var pc := CenterContainer.new()
	pc.add_child(p)
	col.add_child(pc)
	var v := UiKit.vbox(6)
	p.add_child(v)
	var t := float(stats.get("time", 0.0))
	v.add_child(UiKit.label("Survived: %d:%02d    in %s" % [int(t) / 60, int(t) % 60, stats.get("biome", "")], 20))
	v.add_child(UiKit.label("Robots scrapped: %d    Walked: %d m" % [stats.get("kills", 0), int(stats.get("distance", 0.0))], 20))
	v.add_child(UiKit.label("Attacks: %d" % stats.get("throws", 0), 20))
	v.add_child(UiKit.label("Seed: %s" % stats.get("seed", ""), 20, UiKit.TEAL))
	if String(stats.get("seed", "")) == Save.today():
		if stats.get("daily_new_best", false):
			v.add_child(UiKit.label("NEW DAILY BEST!", 22, UiKit.SUN))
		v.add_child(UiKit.label("Daily " + Save.today() + "  ·  " + PlayMenu.daily_line(Save.today()), 16, UiKit.CLAY))
	var best: Dictionary = Save.data.get("open_best", {})
	v.add_child(UiKit.label("Best: %d:%02d, %d robots, %d m" % [int(best.get("time", 0.0)) / 60, int(best.get("time", 0.0)) % 60, int(best.get("kills", 0)), int(best.get("distance", 0.0))], 16, Color(UiKit.MOSS, 0.7)))
	v.add_child(UiKit.label("+%d ✿ seeds" % int(stats.get("kills", 0)), 20, UiKit.LEAF))
	var btns := UiKit.hbox(12)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(btns)
	var again := UiKit.button("SAME SEED", func(): Game.start_open_world(String(stats.get("seed", ""))), 220)
	btns.add_child(again)
	btns.add_child(UiKit.button("NEW SEED", func(): Game.start_open_world(""), 200))
	if String(stats.get("seed", "")) != Save.today():
		btns.add_child(UiKit.button("DAILY", func(): Game.start_open_world(Save.today()), 160))
	btns.add_child(UiKit.button("MENU", func(): Game.show_menu(), 160))
	again.grab_focus.call_deferred()


func refresh() -> void:
	pass
