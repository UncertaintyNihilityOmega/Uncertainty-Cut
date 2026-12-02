class_name InventoryMenu
extends Control
## The satchel: every weapon and infusion, owned or still locked. Owned
## items can be equipped into the 3 loadout slots / the infusion slot.

var _tab := "throw"           # throw | infuse
var _selected := ""
var _grid: GridContainer
var _detail: VBoxContainer
var _loadout_row: HBoxContainer
var _tab_btns := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.55))
	var p := UiKit.panel(Vector2(1180, 720))
	add_child(UiKit.center(p))
	var v := UiKit.vbox(10)
	p.add_child(v)
	var top := UiKit.hbox(16)
	v.add_child(top)
	var t := UiKit.title("SATCHEL", 46, UiKit.SUN)
	top.add_child(t)
	var tabs := UiKit.hbox(8)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(tabs)
	for k in [["throw", "Weapons"], ["infuse", "Infusions"]]:
		var b := UiKit.small_button(k[1], func(): _set_tab(k[0]))
		b.custom_minimum_size.x = 170
		tabs.add_child(b)
		_tab_btns[k[0]] = b
	top.add_child(UiKit.small_button("?  Hints", func(): (get_parent().get_parent() as UiRoot).show_hints(), UiKit.TEAL))
	top.add_child(UiKit.small_button("✕  Close", func(): (get_parent().get_parent() as UiRoot).back(), UiKit.CLAY))

	_loadout_row = UiKit.hbox(10)
	v.add_child(_loadout_row)

	var body := UiKit.hbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(730, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(_grid)
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.55), 16, Color(0, 0, 0, 0), 0, 16))
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(dp)
	# long descriptions scroll (user, v0.5: the Clockwork Mallet's text pushed the buttons off screen)
	var dsc := ScrollContainer.new()
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dsc.custom_minimum_size = Vector2(380, 520)
	dp.add_child(dsc)
	_detail = UiKit.vbox(8)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dsc.add_child(_detail)
	_selected = Save.loadout_id(0)
	_set_tab("throw")


func refresh() -> void:
	_build_loadout()
	_build_grid()
	_build_detail()


func _set_tab(k: String) -> void:
	_tab = k
	for key in _tab_btns:
		var on: bool = key == k
		var c := UiKit.LEAF if on else UiKit.TEAL.darkened(0.2)
		(_tab_btns[key] as Button).add_theme_stylebox_override("normal", UiKit.box(c, 10, UiKit.SUN if on else c.darkened(0.25), 2, 12))
	var list := _items()
	if not list.any(func(d): return d.id == _selected) and not list.is_empty():
		_selected = list[0].id
	refresh()


func _items() -> Array:
	return Registry.weapon_list() if _tab == "throw" else Registry.element_list()


## Slot-first equipping (user, v0.5): click a loadout slot (it lights up), then the next weapon you
## click goes into it. Clicking the slot again or anywhere else lets go of it. 0-2 = weapon slots,
## 3 = the infusion slot, -1 = none.
var _pick := -1
var _click_used := false


func _build_loadout() -> void:
	for c in _loadout_row.get_children():
		c.queue_free()
	_loadout_row.add_child(UiKit.label("Loadout:", 20))
	for i in 4:
		var slot := i
		var id := Save.loadout_id(i) if i < 3 else String(Save.data.infusion)
		var text := ("%d · %s" % [i + 1, Registry.item_name(id) if id != "" else "empty"]) if i < 3 else ("✦ " + (Registry.item_name(id) if id != "" else "no infusion"))
		var col := (UiKit.LEAF if i < 3 else Color("8a5cc2")) if id != "" else Color(0.5, 0.55, 0.5)
		var b := UiKit.small_button(text, func():
			_click_used = true
			_pick = -1 if _pick == slot else slot
			if _pick >= 0:
				_set_tab("throw" if slot < 3 else "infuse")
			else:
				refresh(), col)
		b.custom_minimum_size.x = 190 if i < 3 else 170
		if _pick == i:
			b.add_theme_stylebox_override("normal", UiKit.box(col.lightened(0.15), 10, UiKit.SUN, 4, 12))
			b.text = "▼ " + b.text
		_loadout_row.add_child(b)
	var hint := UiKit.label("pick an item for slot %d" % (_pick + 1) if _pick in [0, 1, 2] else ("pick an infusion" if _pick == 3 else ""), 15, UiKit.CLAY)
	_loadout_row.add_child(hint)


## A click that no slot or card used lets go of the picked slot (checked after the GUI handled it).
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_after_click.call_deferred()


func _after_click() -> void:
	if not _click_used and _pick >= 0:
		_pick = -1
		_build_loadout()
	_click_used = false


## Puts item id into the picked slot; true if it did.
func _equip_picked(id: String, owned: bool) -> bool:
	if _pick < 0 or not owned:
		return false
	if _pick < 3 and Registry.weapons.has(id):
		Save.equip(_pick, id)
	elif _pick == 3 and Registry.elements.has(id):
		if Save.data.infusion != id:
			Save.set_infusion(id)
	else:
		return false
	_pick = -1
	Audio.ui("equip")
	Game.hud_refresh()
	return true


func _build_grid() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for d in _items():
		var owned := Save.owns(d.unlock_level)
		var card := Button.new()
		card.custom_minimum_size = Vector2(134, 160)
		card.toggle_mode = false
		var sel: bool = d.id == _selected
		var bg := Color(1, 1, 1, 0.75) if owned else Color(0.2, 0.25, 0.22, 0.6)
		card.add_theme_stylebox_override("normal", UiKit.box(bg, 14, UiKit.SUN if sel else Color(0, 0, 0, 0.1), 3 if sel else 1, 6))
		card.add_theme_stylebox_override("hover", UiKit.box(bg.lightened(0.1), 14, UiKit.SUN, 3, 6))
		card.add_theme_stylebox_override("pressed", UiKit.box(bg, 14, UiKit.SUN, 3, 6))
		card.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 14, UiKit.SUN, 2, 6))
		var cv := UiKit.vbox(2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_child(cv)
		var pv := ItemPreview.new(d.id, 104, not owned)
		pv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(pv)
		var nm := UiKit.label(d.display_name if owned else "Level %d" % d.unlock_level, 15, UiKit.MOSS if owned else UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(nm)
		if _equipped_mark(d.id) != "":
			var badge := UiKit.label(_equipped_mark(d.id), 14, UiKit.CLAY, HORIZONTAL_ALIGNMENT_CENTER)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(badge)
		var id: String = d.id
		if owned and d is WeaponDef and Skills.is_mastered(id):
			# purple star (user 2026-12-02): full = Mastery on, hollow = off; click to switch
			var star := Button.new()
			star.text = "☆" if Skills.mastery_switched_off(id) else "★"
			star.flat = true
			star.focus_mode = Control.FOCUS_NONE
			star.tooltip_text = "Mastery on / off"
			star.add_theme_font_size_override("font_size", 26)
			for st_name in ["font_color", "font_hover_color", "font_pressed_color"]:
				star.add_theme_color_override(st_name, Color("a05cff"))
			star.position = Vector2(100, -2)
			star.pressed.connect(func():
				_click_used = true
				Skills.toggle_mastery(id)
				Audio.ui("click")
				Game.hud_refresh()
				refresh())
			card.add_child(star)
		card.pressed.connect(func():
			_click_used = true
			if not _equip_picked(id, owned):
				Audio.ui("click")
				_pick = -1
			_selected = id
			refresh())
		_grid.add_child(card)


func _equipped_mark(id: String) -> String:
	for i in 3:
		if Save.loadout_id(i) == id:
			return "slot %d" % (i + 1)
	if Save.data.infusion == id:
		return "infused"
	return ""


func _build_detail() -> void:
	for c in _detail.get_children():
		c.queue_free()
	var d = Registry.weapons.get(_selected, Registry.elements.get(_selected, null))
	if d == null:
		return
	var owned := Save.owns(d.unlock_level)
	var pv := ItemPreview.new(d.id, 220, not owned)
	pv.spin_speed = 1.2
	pv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_detail.add_child(pv)
	_detail.add_child(UiKit.title(d.display_name if owned else "???", 34, UiKit.CREAM))
	if not owned:
		_detail.add_child(UiKit.label("Found after level %d." % (d.unlock_level - 1), 18, UiKit.CLAY))
		return
	var desc := UiKit.label(d.description, 17)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 340
	_detail.add_child(desc)
	_detail.add_child(UiKit.stat_list(d.stat_lines()))
	_detail.add_child(UiKit.skill_block(d))
	if d is WeaponDef:
		pass   # how to equip: Hints page (user 2026-12-02: no repeated help lines)
	elif Save.data.infusion == d.id:
		_detail.add_child(UiKit.small_button("Remove infusion", func():
			_click_used = true
			Save.set_infusion(d.id)
			Audio.ui("equip")
			Game.hud_refresh()
			refresh(), Color("8a5cc2")))
	else:
		pass
