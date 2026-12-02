class_name Hud
extends Control
## In-level overlay: level and station progress, hearts, slow-mo switch,
## loadout bar, crosshair, banners, hurt flash and the slow-mo vignette.

const VIGNETTE := """
shader_type canvas_item;
uniform float amount = 0.0;
uniform vec4 tint : source_color = vec4(0.12, 0.55, 0.5, 1.0);
void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= 1.6;
	float v = smoothstep(0.35, 0.95, length(uv));
	float lines = step(0.985, fract(UV.y * 90.0 + TIME * 0.6)) * 0.08;
	COLOR = vec4(tint.rgb, (v * 0.6 + lines) * amount);
}
"""

var _level_lbl: Label
var _pips: Label
var _hearts: Label
var _extra: RichTextLabel     # bonus hearts (gold) and shield hearts (cyan)
var _buffs: RichTextLabel     # active buffs with time left
var _events: VBoxContainer    # Mastery event bars (WeaponDef.event_bars)
var _rings: Array[SkillRing] = []
var _slow_switch: CheckButton
var _slow_panel: PanelContainer
var _slots: Array[PanelContainer] = []
var _slot_prev: Array[ItemPreview] = []
var _slot_names: Array[Label] = []
var _inf_prev: ItemPreview
var _inf_panel: PanelContainer
const TOAST_TOP := 146.0     # just under the compass semicircle
const TOAST_MAX := 2
const TOAST_TIME := 2.5
var _toasts: VBoxContainer
var _flash: ColorRect
var _vig: ColorRect
var _vig_mat: ShaderMaterial
var _cross: Crosshair
var _fps: Label
var _combo_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_vig = ColorRect.new()
	_vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VIGNETTE
	_vig_mat = ShaderMaterial.new()
	_vig_mat.shader = sh
	_vig.material = _vig_mat
	add_child(_vig)

	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.85, 0.15, 0.1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	# top-left: level, stations, hearts
	var tl := UiKit.vbox(2)
	tl.position = Vector2(28, 18)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tl)
	_level_lbl = UiKit.title("LEVEL 1", 40)
	_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tl.add_child(_level_lbl)
	_pips = UiKit.label("", 22, UiKit.CREAM)
	_pips.add_theme_color_override("font_outline_color", UiKit.MOSS)
	_pips.add_theme_constant_override("outline_size", 6)
	tl.add_child(_pips)
	_hearts = UiKit.label("", 34, Color("ff6b5a"))
	_hearts.add_theme_color_override("font_outline_color", UiKit.MOSS)
	_hearts.add_theme_constant_override("outline_size", 8)
	tl.add_child(_hearts)
	_extra = _rich(24)
	tl.add_child(_extra)
	_buffs = _rich(19)
	tl.add_child(_buffs)
	_events = UiKit.vbox(4)
	tl.add_child(_events)

	# top-right: slow-mo switch + pause
	_slow_panel = UiKit.panel()
	_slow_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 14, UiKit.TEAL, 2, 14))
	_slow_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_slow_panel.position = Vector2(-300, 18)
	add_child(_slow_panel)
	var sr := UiKit.vbox(0)
	_slow_panel.add_child(sr)
	_slow_switch = CheckButton.new()
	_slow_switch.text = "SLOW-MO"
	_slow_switch.focus_mode = Control.FOCUS_NONE
	_slow_switch.add_theme_font_size_override("font_size", 22)
	_slow_switch.toggled.connect(_on_switch)
	sr.add_child(_slow_switch)
	TimeCtl.toggled.connect(_on_slow_toggled)

	var pause_btn := UiKit.small_button("II", func(): Game.pause(true), UiKit.MOSS)
	pause_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.position = Vector2(-70, 24)
	pause_btn.custom_minimum_size = Vector2(46, 46)
	pause_btn.focus_mode = Control.FOCUS_NONE
	add_child(pause_btn)

	# bottom: loadout
	var bar := UiKit.hbox(10)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.position.y -= 118
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	for i in 3:
		var p := UiKit.panel(Vector2(96, 96))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := UiKit.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(v)
		var pv := ItemPreview.new("", 62)
		v.add_child(pv)
		var ring := SkillRing.new()
		p.add_child(ring)
		_rings.append(ring)
		var nm := UiKit.label("%d" % (i + 1), 13, UiKit.MOSS, HORIZONTAL_ALIGNMENT_CENTER)
		v.add_child(nm)
		bar.add_child(p)
		_slots.append(p)
		_slot_prev.append(pv)
		_slot_names.append(nm)
	_inf_panel = UiKit.panel(Vector2(80, 96))
	_inf_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var iv := UiKit.vbox(0)
	_inf_panel.add_child(iv)
	_inf_prev = ItemPreview.new("", 50)
	iv.add_child(_inf_prev)
	iv.add_child(UiKit.label("infusion", 12, UiKit.MOSS, HORIZONTAL_ALIGNMENT_CENTER))
	bar.add_child(_inf_panel)

	# top-line popups (v0.5): small lines under the compass instead of a centre banner
	_toasts = VBoxContainer.new()
	_toasts.anchor_left = 0.5
	_toasts.anchor_right = 0.5
	_toasts.offset_left = -300.0
	_toasts.offset_right = 300.0
	_toasts.offset_top = TOAST_TOP
	_toasts.add_theme_constant_override("separation", 4)
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)

	_combo_lbl = UiKit.title("", 34, UiKit.SUN)
	_combo_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_combo_lbl.position = Vector2(-320, -40)
	add_child(_combo_lbl)

	_fps = UiKit.label("", 16, UiKit.CREAM)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_fps.position = Vector2(12, -30)
	add_child(_fps)

	add_child(AimLine.new())
	add_child(RobotMarkers.new())
	add_child(CompassStrip.new())
	add_child(NewRobotCard.new())
	_cross = Crosshair.new()
	add_child(_cross)

	Fx.hurt.connect(_on_hurt)
	refresh()


func refresh() -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.preview:
		return
	_level_lbl.text = "OPEN WORLD" if lvl is OpenWorld else "LEVEL %d" % lvl.n
	_slow_switch.set_pressed_no_signal(TimeCtl.enabled)
	_update_slow_hint()
	var cur := 0
	if lvl.thrower:
		cur = lvl.thrower.slot
	for i in 3:
		var id := Save.loadout_id(i)
		_slot_prev[i].set_item(id)
		_rings[i].weapon_id = id
		_slot_names[i].text = "%d  %s" % [i + 1, Registry.item_name(id) if id != "" else "-"]
		var on := i == cur
		_slots[i].add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER if on else Color(UiKit.PAPER, 0.55), 14, UiKit.SUN if on else Color(0, 0, 0, 0), 3 if on else 0, 8))
		_slots[i].visible = id != "" or i == 0
	var inf: String = Save.data.infusion
	_inf_prev.set_item(inf)
	_inf_panel.visible = inf != ""


func _on_switch(on: bool) -> void:
	if on != TimeCtl.enabled:
		TimeCtl.set_enabled(on)


func _on_slow_toggled(on: bool) -> void:
	_slow_switch.set_pressed_no_signal(on)
	_update_slow_hint()


func _update_slow_hint() -> void:
	_slow_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER if not TimeCtl.enabled else Color("d9f2ea"), 14, UiKit.TEAL if TimeCtl.enabled else Color(0, 0, 0, 0.15), 3, 14))


func _process(_dt: float) -> void:
	if not visible:
		return
	var lvl: Level = Game.level
	if lvl and is_instance_valid(lvl) and not lvl.preview:
		_hearts.text = hearts_text(lvl.hearts, lvl.max_hearts)
		var ex := ""
		if lvl.bonus_hearts > 0:
			ex += "[color=#f2b33d]%s[/color]  " % (("♥ x %d" % lvl.bonus_hearts) if lvl.bonus_hearts > 10 else "♥".repeat(lvl.bonus_hearts))
		if lvl.shield_max > 0:
			ex += "[color=#7fe3ff]%s[/color][color=#7fe3ff80]%s[/color]" % ["♦".repeat(lvl.shield), "♢".repeat(maxi(0, lvl.shield_max - lvl.shield))]
			if lvl.shield < lvl.shield_max:
				ex += " [color=#7fe3ff]%ds[/color]" % int(ceil(lvl.shield_t))
		_extra.text = ex
		# one buff bar (user OK 2026-11-29): timed buffs sorted by time left, then permanent ones;
		# more than 4 permanent ones fold into "★ x N" so the row stays short
		var bt := ""
		var timed: Array[Dictionary] = []
		var perm: Array[Dictionary] = []
		for b in Skills.all_buffs():
			(perm if b.left == INF else timed).append(b)
		timed.sort_custom(func(a, b): return float(a.left) < float(b.left))
		for b in timed:
			var left: float = b.left
			bt += "[color=#%s]%s %d:%02d[/color]   " % [Color(b.color).to_html(false), b.name, int(left) / 60, int(left) % 60]
		if perm.size() > 4:
			bt += "[color=#a05cff]★ x %d[/color]" % perm.size()
		else:
			for b in perm:
				bt += "[color=#%s]★ %s[/color]   " % [Color(b.color).to_html(false), b.name]
		_buffs.text = bt
		_update_events()
		if lvl is OpenWorld:
			var ow := lvl as OpenWorld
			_pips.text = "%s  ·  seed %s  ·  %d scrapped  ·  %d:%02d" % [ow.biome_name(), ow.seed_text, int(lvl.stats.kills), int(lvl.stats.time) / 60, int(lvl.stats.time) % 60]
		else:
			var p := ""
			for i in lvl.gen.stations.size():
				p += ("●" if i < lvl.current else ("◉" if i == lvl.current else "○")) + " "
			_pips.text = p
	_vig_mat.set_shader_parameter("amount", TimeCtl.slowness)
	_fps.visible = Settings.v("show_fps")
	if _fps.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()


## A small one-line popup under the compass for 2.5 s; at most TOAST_MAX at once
## (the oldest goes first). Replaces the old centre banner (user, 2026-11-29).
## Hearts as symbols, or "♥ x N" once there are more than 10 (user, 2026-11-29).
static func hearts_text(have: int, most: int) -> String:
	if most > 10:
		return "♥ x %d" % have
	return "♥".repeat(have) + "♡".repeat(maxi(0, most - have))


func _rich(size: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.custom_minimum_size = Vector2(420, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_color_override("font_outline_color", UiKit.MOSS)
	r.add_theme_constant_override("outline_size", 6)
	return r


func show_banner(text: String) -> void:
	while _toasts.get_child_count() >= TOAST_MAX:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var band := PanelContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.MOSS, 0.55)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	band.add_theme_stylebox_override("panel", sb)
	var lbl := UiKit.title(text.capitalize() if text == text.to_upper() else text, 24)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(lbl)
	_toasts.add_child(band)
	band.modulate.a = 0.0
	var tw := band.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(band, "modulate:a", 1.0, 0.15)
	tw.tween_interval(TOAST_TIME)
	tw.tween_property(band, "modulate:a", 0.0, 0.35)
	tw.tween_callback(band.queue_free)


## The newest popup's text ("" if none), for checks.
func last_toast() -> String:
	if _toasts.get_child_count() == 0:
		return ""
	var band := _toasts.get_child(_toasts.get_child_count() - 1)
	return (band.get_child(0) as Label).text


func _on_hurt() -> void:
	_flash.color.a = 0.45
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_flash, "color:a", 0.0, 0.45)


## Mastery event bars: an icon, a thin bar in the event's colour and a count (user 2026-12-02).
## Rows are reused; only the values change each frame.
func _update_events() -> void:
	var bars: Array = []
	var seen := {}
	for w in Skills.slotted():
		seen[w.id] = true
		bars.append_array(w.event_bars())
	for wid in Skills._live("mastered"):
		if not seen.has(wid) and Registry.weapons.has(wid):
			bars.append_array(Registry.weapons[wid].event_bars())
	while _events.get_child_count() < bars.size():
		var row := UiKit.hbox(6)
		var ic := UiKit.label("", 18)
		ic.name = "Icon"
		row.add_child(ic)
		var pb := ProgressBar.new()
		pb.name = "Bar"
		pb.show_percentage = false
		pb.max_value = 1.0
		pb.custom_minimum_size = Vector2(150, 10)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pb)
		var tx := UiKit.label("", 15)
		tx.name = "Text"
		row.add_child(tx)
		_events.add_child(row)
	for i in _events.get_child_count():
		var row := _events.get_child(i)
		row.visible = i < bars.size()
		if not row.visible:
			continue
		var b: Dictionary = bars[i]
		var c: Color = b.get("color", Color.WHITE)
		var ic := row.get_node("Icon") as Label
		ic.text = String(b.get("icon", "●"))
		ic.add_theme_color_override("font_color", c)
		var pb := row.get_node("Bar") as ProgressBar
		pb.value = clampf(float(b.get("value", 0.0)), 0.0, 1.0)
		if pb.get_meta("col", Color.BLACK) != c:
			pb.set_meta("col", c)
			pb.add_theme_stylebox_override("fill", UiKit.box(c, 4, Color(0, 0, 0, 0), 0, 0))
			pb.add_theme_stylebox_override("background", UiKit.box(Color(0, 0, 0, 0.35), 4, Color(0, 0, 0, 0), 0, 0))
		var tx := row.get_node("Text") as Label
		tx.text = "%s  %s" % [String(b.get("name", "")), String(b.get("text", ""))]
		tx.add_theme_color_override("font_color", c)
