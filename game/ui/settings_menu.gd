class_name SettingsMenu
extends Control
## Settings page: Audio, Video, Gameplay, Controls (rebinding). Every change
## applies at once and is saved to user://settings.cfg.

var _waiting_action := ""
var _bind_buttons := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.55))
	var p := UiKit.panel(Vector2(760, 600))
	add_child(UiKit.center(p))
	var v := UiKit.vbox(10)
	p.add_child(v)
	v.add_child(UiKit.title("SETTINGS", 48, UiKit.SUN))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(720, 430)
	tabs.add_theme_font_size_override("font_size", 19)
	v.add_child(tabs)

	var audio := _page(tabs, "Audio")
	_slider(audio, "Master volume", "master", 0.0, 1.0, 0.05, true)
	_slider(audio, "Music", "music", 0.0, 1.0, 0.05, true)
	_slider(audio, "Sound effects", "sfx", 0.0, 1.0, 0.05, true)
	_slider(audio, "Menu sounds", "ui", 0.0, 1.0, 0.05, true)

	var video := _page(tabs, "Video")
	_choice(video, "Graphics quality", "quality", ["Low", "Medium", "High", "Custom"], [0, 1, 2, 3], true)
	_toggle(video, "Fullscreen", "fullscreen")
	_toggle(video, "V-Sync", "vsync")
	_choice(video, "Anti-aliasing", "msaa", ["Off", "MSAA 2x", "MSAA 4x"])
	_choice(video, "Shadows", "shadows", ["Off", "Sun only", "Everything"])
	_toggle(video, "Glow / bloom (can flicker bars on Intel GPUs)", "glow")
	_toggle(video, "Ambient occlusion (SSAO)", "ssao")
	_slider(video, "Brightness", "brightness", 0.5, 1.5, 0.02, true)
	_slider(video, "Fog", "fog", 0.0, 1.5, 0.05, true)
	_slider(video, "Render scale", "render_scale", 0.5, 1.0, 0.05, true)
	_slider(video, "Render distance (Open World, chunks of 32 m)", "render_distance", 2.0, 16.0, 1.0, false, "%d")
	_slider(video, "Simulation distance (full detail + physics, chunks)", "sim_distance", 2.0, 8.0, 1.0, false, "%d")
	_slider(video, "Scrap pieces kept", "scrap_max", 30.0, 200.0, 10.0, false, "%d")
	_choice(video, "Frame limit", "max_fps", ["Unlimited", "30", "60", "120", "144"], [0, 30, 60, 120, 144])
	_toggle(video, "Show FPS", "show_fps")
	var names: Array = preload("res://ui/cursor_themes.gd").names()
	var ids: Array = []
	for i in names.size():
		ids.append(i - 1)
	_choice(video, "Cursor", "cursor_theme", names, ids)

	var play := _page(tabs, "Gameplay")
	_slider(play, "Field of view", "fov", 55.0, 95.0, 1.0, false, "%d°")
	_slider(play, "Screen shake", "shake", 0.0, 1.5, 0.1, true)
	_slider(play, "Slow-mo speed (lower = slower)", "slowmo_scale", 0.1, 0.6, 0.05, true)
	_slider(play, "Slow-mo linger after a throw", "slowmo_linger", 0.1, 1.5, 0.05, false, "%.2f s")
	_toggle(play, "Slow-mo switch starts ON", "slowmo_start_on")
	_choice(play, "Crosshair", "crosshair", ["Leaf ring", "Dot", "Cross"])
	_toggle(play, "Weapon direction line", "aim_line")
	_toggle(play, "Weapon Mastery (off: Mastery skills and buffs do nothing; kills still count)", "mastery_on")
	_slider(play, "Mouse sensitivity", "mouse_sens", 0.2, 3.0, 0.05, false, "%.2fx")
	_toggle(play, "Invert mouse Y", "invert_y")
	play.add_child(UiKit.spacer(6))
	var creative := UiKit.label("Creative Mode", 24, UiKit.CLAY)
	creative.add_theme_font_override("font", UiKit.title_font())
	play.add_child(creative)
	_toggle(play, "Flying (Space up, hold Shift down)", "fly")
	play.add_child(UiKit.spacer(6))
	var wipe := UiKit.small_button("Reset progress…", _confirm_wipe, UiKit.CLAY)
	play.add_child(wipe)
	# user 2026-11-29: weapon Mastery kill counts are kept for good; this resets only them
	play.add_child(UiKit.small_button("Reset weapon kill counts…", _confirm_kills, UiKit.CLAY))

	var ctrl := _page(tabs, "Controls")
	ctrl.add_child(UiKit.label("Mouse: look.  Left mouse: throw (hold to keep throwing).  Wheel: switch item.", 16, Color(UiKit.MOSS, 0.8)))
	for action in Settings.REBINDABLE:
		var row := UiKit.hbox(12)
		var l := UiKit.label(Settings.REBINDABLE[action], 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UiKit.small_button("", func(): _start_rebind(action))
		b.custom_minimum_size.x = 180
		row.add_child(b)
		_bind_buttons[action] = b
		ctrl.add_child(row)
	_refresh_binds()

	var bottom := UiKit.hbox(12)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bottom)
	bottom.add_child(UiKit.small_button("Restore defaults", func():
		Settings.reset_defaults()
		_rebuild(), UiKit.CLAY))
	var back := UiKit.button("BACK", func(): (get_parent().get_parent() as UiRoot).back(), 200)
	bottom.add_child(back)


func _rebuild() -> void:
	var root := get_parent().get_parent() as UiRoot
	root.back()
	root.show_settings()


func _page(tabs: TabContainer, title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(sc)
	var v := UiKit.vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(UiKit.spacer(4))
	return v


func _row(parent: Control, text: String) -> HBoxContainer:
	var row := UiKit.hbox(14)
	var l := UiKit.label(text, 19)
	l.custom_minimum_size.x = 330
	row.add_child(l)
	parent.add_child(row)
	return row


func _slider(parent: Control, text: String, key: String, lo: float, hi: float, step: float, percent: bool, fmt := "%.2f") -> void:
	var row := _row(parent, text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Settings.v(key))
	s.custom_minimum_size = Vector2(240, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var val := UiKit.label("", 18, UiKit.TEAL)
	val.custom_minimum_size.x = 70
	row.add_child(val)
	var show := func(x: float):
		val.text = ("%d%%" % int(round(x * 100.0))) if percent else (fmt % x)
	show.call(s.value)
	s.value_changed.connect(func(x: float):
		Settings.set_v(key, int(x) if key in ["render_distance", "sim_distance", "scrap_max"] else x)
		show.call(x)
		if key == "sfx" or key == "master":
			Audio.play("hit_metal", null, -6.0))


func _toggle(parent: Control, text: String, key: String) -> void:
	var row := _row(parent, text)
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.v(key))
	c.toggled.connect(func(on: bool):
		Audio.ui("click")
		Settings.set_v(key, on))
	row.add_child(c)


func _choice(parent: Control, text: String, key: String, labels: Array, values: Array = [], rebuild := false) -> void:
	var row := _row(parent, text)
	var o := OptionButton.new()
	o.custom_minimum_size.x = 200
	for i in labels.size():
		o.add_item(labels[i], i)
	var cur = Settings.v(key)
	var idx := values.find(cur) if not values.is_empty() else int(cur)
	o.select(maxi(0, idx))
	o.item_selected.connect(func(i: int):
		Audio.ui("click")
		Settings.set_v(key, values[i] if not values.is_empty() else i)
		if rebuild:
			_rebuild.call_deferred())   # a preset changed the other rows
	row.add_child(o)


func _start_rebind(action: String) -> void:
	_waiting_action = action
	(_bind_buttons[action] as Button).text = "press a key…"


func _refresh_binds() -> void:
	for action in _bind_buttons:
		(_bind_buttons[action] as Button).text = Settings.key_name(int(Settings.v("key_" + action)))


func _input(e: InputEvent) -> void:
	if _waiting_action == "" or not (e is InputEventKey) or not e.pressed:
		return
	var code := (e as InputEventKey).physical_keycode
	Settings.set_v("key_" + _waiting_action, int(code))
	_waiting_action = ""
	_refresh_binds()
	Audio.ui("click")
	get_viewport().set_input_as_handled()


func _confirm_wipe() -> void:
	var d := ConfirmationDialog.new()
	d.dialog_text = "Erase all progress (levels, stars, seeds, items)?\nSettings are kept. This cannot be undone."
	d.title = "Reset progress"
	add_child(d)
	d.confirmed.connect(func():
		Save.wipe()
		Audio.ui("slowmo_off"))
	d.popup_centered()


func _confirm_kills() -> void:
	var d := ConfirmationDialog.new()
	d.dialog_text = "Reset every weapon's kill count and Mastery buff?
Levels, items, seeds and settings are kept. This cannot be undone."
	d.title = "Reset weapon kill counts"
	add_child(d)
	d.confirmed.connect(func():
		Skills.reset_kill_counts()
		Audio.ui("slowmo_off"))
	d.popup_centered()


func refresh() -> void:
	pass
