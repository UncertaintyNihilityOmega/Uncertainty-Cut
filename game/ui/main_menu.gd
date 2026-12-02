class_name MainMenu
extends Control
## Title screen over a slowly orbiting preview of the next level.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.08, 0.05, 0.18)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var col := UiKit.vbox(14)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	col.position = Vector2(90, -285)
	add_child(col)
	var t1 := UiKit.title("UNCERTAINTY", 84, UiKit.CREAM)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(t1)
	var t2 := UiKit.title("CUT", 110, UiKit.SUN)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t2.position.y -= 20
	col.add_child(t2)
	var sub := UiKit.label("scrap the rogue machines, keep the garden growing", 20, UiKit.CREAM)
	sub.add_theme_color_override("font_outline_color", UiKit.MOSS)
	sub.add_theme_constant_override("outline_size", 6)
	col.add_child(sub)
	col.add_child(UiKit.spacer(18))

	var play := UiKit.button("PLAY", func(): get_parent().get_parent().show_play(), 340)
	play.add_theme_font_size_override("font_size", 26)
	play.custom_minimum_size.y = 64
	col.add_child(play)
	col.add_child(UiKit.button("INVENTORY", func(): get_parent().get_parent().show_inventory(), 340))
	col.add_child(UiKit.button("LIBRARY", func(): get_parent().get_parent().show_library(), 340))
	col.add_child(UiKit.button("STATS", func(): get_parent().get_parent().show_stats(), 340))
	col.add_child(UiKit.button("HINTS", func(): get_parent().get_parent().show_hints(), 340))
	col.add_child(UiKit.button("SETTINGS", func(): get_parent().get_parent().show_settings(), 340))
	col.add_child(UiKit.button("QUIT", func(): get_tree().quit(), 340))
	play.grab_focus.call_deferred()

	var info := UiKit.panel()
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	info.position = Vector2(-420, -140)
	add_child(info)
	var iv := UiKit.vbox(2)
	info.add_child(iv)
	iv.add_child(UiKit.label("★ %d stars    ✿ %d seeds" % [Save.total_stars(), int(Save.data.seeds)], 20))
	var owned := 0
	for id in Registry.all_item_ids():
		if Save.owns_id(id):
			owned += 1
	iv.add_child(UiKit.label("%d / %d items found" % [owned, Registry.all_item_ids().size()], 16, Color(UiKit.MOSS, 0.75)))
	# best records (user 2026-12-02): best Islands level and the longest Open World run in minutes
	var ob := float((Save.data.get("open_best", {}) as Dictionary).get("time", 0.0))
	iv.add_child(UiKit.label("Best Islands: LV %d    Best Open World: %d min" % [int(Save.data.best), int(ob / 60.0)], 16, UiKit.CLAY))



func refresh() -> void:
	pass
