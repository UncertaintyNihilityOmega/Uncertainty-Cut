class_name InventoryMenu
extends Control
## The satchel: every throwable and infusion, owned or still locked. Owned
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
	for k in [["throw", "Throwables"], ["infuse", "Infusions"]]:
		var b := UiKit.small_button(k[1], func(): _set_tab(k[0]))
		b.custom_minimum_size.x = 170
		tabs.add_child(b)
		_tab_btns[k[0]] = b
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
	_detail = UiKit.vbox(8)
	dp.add_child(_detail)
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


func _build_loadout() -> void:
	for c in _loadout_row.get_children():
		c.queue_free()
	_loadout_row.add_child(UiKit.label("Loadout:", 20))
	for i in 3:
		var id := Save.loadout_id(i)
		var b := UiKit.small_button("%d · %s" % [i + 1, Registry.item_name(id) if id != "" else "empty"], func():
			if id != "":
				_selected = id
				_set_tab("throw"), UiKit.LEAF if id != "" else Color(0.5, 0.55, 0.5))
		b.custom_minimum_size.x = 190
		_loadout_row.add_child(b)
	var inf: String = Save.data.infusion
	_loadout_row.add_child(UiKit.small_button("✦ " + (Registry.item_name(inf) if inf != "" else "no infusion"), func():
		if inf != "":
			_selected = inf
			_set_tab("infuse"), Color("8a5cc2") if inf != "" else Color(0.5, 0.55, 0.5)))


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
		card.pressed.connect(func():
			Audio.ui("click")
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
		var row := UiKit.hbox(8)
		for i in 3:
			var slot := i
			row.add_child(UiKit.small_button("Slot %d" % (i + 1), func():
				Save.equip(slot, d.id)
				Audio.ui("equip")
				Game.hud_refresh()
				refresh(), UiKit.LEAF))
		_detail.add_child(UiKit.label("Equip to:", 16))
		_detail.add_child(row)
	else:
		var on: bool = Save.data.infusion == d.id
		_detail.add_child(UiKit.small_button("Remove infusion" if on else "Infuse all throws", func():
			Save.set_infusion(d.id)
			Audio.ui("equip")
			Game.hud_refresh()
			refresh(), Color("8a5cc2")))
