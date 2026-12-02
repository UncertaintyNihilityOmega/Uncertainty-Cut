class_name PauseMenu
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.5))
	var p := UiKit.panel(Vector2(380, 0))
	add_child(UiKit.center(p))
	var v := UiKit.vbox(12)
	p.add_child(v)
	v.add_child(UiKit.title("PAUSED", 52, UiKit.SUN))
	var sub := "Level %d" % (Game.level.n if Game.level else 0)
	if Game.level is OpenWorld:
		sub = "Open World  ·  seed %s" % (Game.level as OpenWorld).seed_text
	v.add_child(UiKit.label(sub, 18, UiKit.MOSS, HORIZONTAL_ALIGNMENT_CENTER))
	var resume := UiKit.button("RESUME", func(): Game.pause(false))
	v.add_child(resume)
	v.add_child(UiKit.button("INVENTORY", func(): _root().show_inventory()))
	v.add_child(UiKit.button("SETTINGS", func(): _root().show_settings()))
	v.add_child(UiKit.button("STATS", func(): _root().show_stats()))
	v.add_child(UiKit.button("HINTS", func(): _root().show_hints()))
	if Game.level is OpenWorld:
		var sv: Button
		sv = UiKit.button("SAVE WORLD", func():
			(Game.level as OpenWorld).save_world()
			sv.text = "WORLD SAVED"
			Audio.ui("equip"))
		v.add_child(sv)
	v.add_child(UiKit.button("RESTART" if Game.level is OpenWorld else "RESTART LEVEL", func(): Game.restart()))
	v.add_child(UiKit.button("MAIN MENU", func(): Game.show_menu()))
	resume.grab_focus.call_deferred()


func _root() -> UiRoot:
	return get_parent().get_parent() as UiRoot


func refresh() -> void:
	pass
