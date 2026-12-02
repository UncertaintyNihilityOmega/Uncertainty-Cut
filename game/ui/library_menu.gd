class_name LibraryMenu
extends Control
## The Library: every robot, item and world in the game, in three tabs (Enemies,
## Items, Maps). A list on the left with small live previews; the selected entry
## on the right with a big preview, its description and every stat.

const TABS := [["enemies", "Enemies"], ["items", "Items"], ["plants", "Buff Plants"], ["maps", "Maps"]]

var _tab := "enemies"
var _selected := ""
var _list: VBoxContainer
var _detail: VBoxContainer
var _tab_btns := {}
var _rows := {}
var _focus := ""


func _init(focus_id := "") -> void:
	_focus = focus_id


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.55))
	var p := UiKit.panel(Vector2(1180, 720))
	add_child(UiKit.center(p))
	var v := UiKit.vbox(10)
	p.add_child(v)
	var top := UiKit.hbox(16)
	v.add_child(top)
	top.add_child(UiKit.title("LIBRARY", 46, UiKit.SUN))
	var tabs := UiKit.hbox(8)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(tabs)
	for k in TABS:
		var key: String = k[0]
		var b := UiKit.small_button(k[1], func(): _set_tab(key))
		b.custom_minimum_size.x = 160
		tabs.add_child(b)
		_tab_btns[key] = b
	top.add_child(UiKit.small_button("✕  Close", func(): (get_parent().get_parent() as UiRoot).back(), UiKit.CLAY))

	var body := UiKit.hbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(470, 600)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	_list = UiKit.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_list)
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.55), 16, Color(0, 0, 0, 0), 0, 16))
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(dp)
	var dsc := ScrollContainer.new()
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dp.add_child(dsc)
	_detail = UiKit.vbox(8)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dsc.add_child(_detail)
	_set_tab("enemies")
	if _focus != "" and Registry.enemies.has(_focus):
		_selected = _focus
		refresh()


func refresh() -> void:
	_build_list()
	_build_detail()


func _set_tab(k: String) -> void:
	_tab = k
	for key in _tab_btns:
		var on: bool = key == k
		var c := UiKit.LEAF if on else UiKit.TEAL.darkened(0.2)
		(_tab_btns[key] as Button).add_theme_stylebox_override("normal", UiKit.box(c, 10, UiKit.SUN if on else c.darkened(0.25), 2, 12))
	var ids := _entries().filter(func(e): return e[0] != "#")
	_selected = ids[0][1] if not ids.is_empty() else ""
	refresh()


## The list for the current tab: ["#", header] or [kind, id].
func _entries() -> Array:
	var out := []
	match _tab:
		"enemies":
			var normal := []
			var bosses := []
			for id in Registry.enemies:
				var info: Dictionary = Registry.enemies[id]
				(bosses if info.boss else normal).append(info)
			var by_level := func(a, b): return a.min_level < b.min_level or (a.min_level == b.min_level and a.id < b.id)
			normal.sort_custom(by_level)
			bosses.sort_custom(by_level)
			out.append(["#", "Robots (%d)" % normal.size()])
			for info in normal:
				out.append(["enemy", info.id])
			if not bosses.is_empty():
				out.append(["#", "Bosses (%d)" % bosses.size()])
				for info in bosses:
					out.append(["enemy", info.id])
		"items":
			out.append(["#", "Weapons (%d)" % Registry.weapon_list().size()])
			for d in Registry.weapon_list():
				out.append(["weapon", d.id])
			out.append(["#", "Infusions (%d)" % Registry.element_list().size()])
			for d in Registry.element_list():
				out.append(["element", d.id])
		"plants":
			out.append(["#", "Buff Plants (%d)" % BuffPlant.KINDS.size()])
			for k in BuffPlant.KINDS:
				out.append(["plant", "plant:" + k])
		"maps":
			out.append(["#", "Worlds (%d)" % Registry.biome_list().size()])
			for b in Registry.biome_list():
				out.append(["biome", b.id])
			var encs := Registry.encounter_list()
			encs.sort_custom(func(a, b): return a.min_level < b.min_level or (a.min_level == b.min_level and a.id < b.id))
			out.append(["#", "Open World structures (%d)" % (Landmarks.NAMES.size() + Landmarks.SMALL.size())])
			for k in Landmarks.NAMES:
				out.append(["structure", "landmark:" + k])
			for k in Landmarks.SMALL:
				out.append(["structure", "small:" + k])
			out.append(["#", "Encounters (%d)" % encs.size()])
			for e in encs:
				out.append(["encounter", e.id])
	return out


func _build_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	for e in _entries():
		if e[0] == "#":
			var h := UiKit.label(e[1], 18, UiKit.CLAY)
			_list.add_child(h)
			continue
		_list.add_child(_row(e[0], e[1]))


func _row(kind: String, id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(440, 76)
	var sel := id == _selected
	var bg := Color(1, 1, 1, 0.8 if sel else 0.6)
	b.add_theme_stylebox_override("normal", UiKit.box(bg, 12, UiKit.SUN if sel else Color(0, 0, 0, 0.08), 3 if sel else 1, 6))
	b.add_theme_stylebox_override("hover", UiKit.box(Color(1, 1, 1, 0.9), 12, UiKit.SUN, 2, 6))
	b.add_theme_stylebox_override("pressed", UiKit.box(bg, 12, UiKit.SUN, 3, 6))
	b.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 12, UiKit.SUN, 2, 6))
	var h := UiKit.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	b.add_child(h)
	if kind == "encounter":
		var badge := UiKit.label("⚑", 36, UiKit.TEAL, HORIZONTAL_ALIGNMENT_CENTER)
		badge.custom_minimum_size = Vector2(64, 64)
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(badge)
	else:
		var pv := ItemPreview.new(id, 64)
		pv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pv)
	var tv := UiKit.vbox(0)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tv)
	var nm := UiKit.label(_name(kind, id), 19)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(nm)
	var sub := UiKit.label(_subtitle(kind, id), 14, Color(UiKit.MOSS, 0.7))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(sub)
	b.pressed.connect(func():
		Audio.ui("click")
		_selected = id
		refresh())
	_rows[id] = b
	return b


func _kind_of(id: String) -> String:
	if Registry.enemies.has(id):
		return "enemy"
	if Registry.weapons.has(id):
		return "weapon"
	if Registry.elements.has(id):
		return "element"
	if Registry.biomes.has(id):
		return "biome"
	if Registry.encounters.has(id):
		return "encounter"
	if id.begins_with("plant:"):
		return "plant"
	if id.begins_with("landmark:") or id.begins_with("small:"):
		return "structure"
	return ""


func _name(kind: String, id: String) -> String:
	match kind:
		"plant":
			return String(BuffPlant.KINDS[id.trim_prefix("plant:")].name)
		"structure":
			if id.begins_with("landmark:"):
				return String(Landmarks.NAMES[id.trim_prefix("landmark:")])
			return String(SMALL_NAMES.get(id.trim_prefix("small:"), id))
		"enemy":
			return String(Registry.enemies[id].name)
		"weapon", "element":
			return Registry.item_name(id)
		"biome":
			return Registry.biomes[id].display_name
		"encounter":
			return Registry.encounters[id].display_name
	return id


func _subtitle(kind: String, id: String) -> String:
	match kind:
		"plant":
			return "Buff plant · break it with any attack"
		"structure":
			return "Landmark · Open World" if id.begins_with("landmark:") else "Small structure · Open World"
		"enemy":
			var info: Dictionary = Registry.enemies[id]
			return "%s · from level %d" % ["Boss" if info.boss else "Robot", info.min_level]
		"weapon":
			var w: WeaponDef = Registry.weapons[id]
			return "Weapon · %s · level %d" % ["sharp" if w.is_sharp() else "blunt", w.unlock_level]
		"element":
			return "Infusion · level %d" % Registry.elements[id].unlock_level
		"biome":
			return "World · from level %d" % Registry.biomes[id].min_level if Registry.biomes[id].islands else "World · Open World only"
		"encounter":
			var e: EncounterDef = Registry.encounters[id]
			if e.every > 0:
				return "Encounter · every %d levels from %d" % [e.every, e.min_level]
			return "Encounter · from level %d" % e.min_level
	return ""


func _build_detail() -> void:
	for c in _detail.get_children():
		c.queue_free()
	if _selected == "":
		return
	var kind := _kind_of(_selected)
	if kind != "encounter":
		var pv := ItemPreview.new(_selected, 240)
		pv.spin_speed = 0.6
		pv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_detail.add_child(pv)
	_detail.add_child(UiKit.title(_name(kind, _selected), 34, UiKit.CREAM))
	_detail.add_child(UiKit.label(_subtitle(kind, _selected), 16, UiKit.CLAY))
	var desc := UiKit.label(_description(kind, _selected), 17)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 380
	_detail.add_child(desc)
	_detail.add_child(UiKit.stat_list(_stats(kind, _selected)))
	if kind == "weapon":
		_detail.add_child(UiKit.skill_block(Registry.weapons[_selected]))


func _description(kind: String, id: String) -> String:
	match kind:
		"plant":
			return String(BuffPlant.KINDS[id.trim_prefix("plant:")].text)
		"structure":
			if id.begins_with("landmark:"):
				var k := id.trim_prefix("landmark:")
				var where := ""
				for b in Landmarks.BY_BIOME:
					if Landmarks.BY_BIOME[b] == k:
						where = b
				return "A big landmark of the %s biome. Robots guard it; your first visit gives 10 seeds, and its green Glowcap gives a heart." % where.capitalize()
			return "A small structure that can stand anywhere on land, so the world never feels empty."
		"enemy":
			return String(Registry.enemies[id].description)
		"weapon":
			return Registry.weapons[id].description
		"element":
			return Registry.elements[id].description
		"biome":
			return Registry.biomes[id].description
		"encounter":
			return Registry.encounters[id].description
	return ""


const SMALL_NAMES := {"ruin_wall": "Ruined Wall", "solar_shed": "Solar Shed", "watchtower": "Watchtower", "campfire": "Campfire Ring", "old_robot": "Overgrown Robot"}


func _stats(kind: String, id: String) -> Array:
	match kind:
		"structure":
			return ["One per 128 m square (75%)" if id.begins_with("landmark:") else "In about 3 of 10 chunks of land (32 m)", "Same seed, same places"]
		"plant":
			return ["Grows: " + String(BuffPlant.KINDS[id.trim_prefix("plant:")].where), "Grows back 10 minutes after it is broken", "Same seed, same plants"]
		"weapon", "element":
			var d = Registry.weapons.get(id, Registry.elements.get(id))
			var out: Array = d.stat_lines()
			out.append("Unlocks: level %d (%s)" % [d.unlock_level, "in your satchel" if Save.owns(d.unlock_level) else "not found yet"])
			return out
		"enemy":
			return enemy_stats(id)
		"biome":
			var b: BiomeDef = Registry.biomes[id]
			var out := ["First world: level %d" % b.min_level]
			var more: Array[String] = []
			for eid in b.enemy_bias:
				if float(b.enemy_bias[eid]) > 1.0 and Registry.enemies.has(eid):
					more.append(String(Registry.enemies[eid].name))
			if not more.is_empty():
				out.append("More common here: " + ", ".join(more))
			return out
		"encounter":
			var e: EncounterDef = Registry.encounters[id]
			var out := ["From level %d" % e.min_level]
			if e.every > 0:
				out.append("Always the last station of every %dth level" % e.every)
			elif e.weight > 0.0:
				out.append("How often: %s" % ("common" if e.weight >= 1.0 else ("sometimes" if e.weight >= 0.5 else "rare")))
			if e.budget_mult != 1.0:
				out.append("Robots: x%s the usual amount" % WeaponDef.num(e.budget_mult))
			if not e.allow_first:
				out.append("Never the first station of a level")
			return out
	return []


## Reads a robot's stats from a fresh instance (not added to the tree).
static func enemy_stats(id: String) -> Array:
	var r := Registry.make_enemy(id)
	if r == null:
		return []
	var out := []
	out.append("Health: %s" % WeaponDef.num(r.max_hp))
	if r.flying:
		out.append("Flies %s m up, moves %s m/s" % [WeaponDef.num(r.hover_height), WeaponDef.num(r.speed)])
	elif r.speed > 0.0:
		out.append("Speed: %s m/s" % WeaponDef.num(r.speed))
	else:
		out.append("Speed: stands its ground")
	out.append("Attack: %d heart%s, %s s wind-up, then %s s rest" % [r.damage, "" if r.damage == 1 else "s", WeaponDef.num(r.attack_windup), WeaponDef.num(r.attack_cooldown)])
	out.append("Reach: %s m" % WeaponDef.num(r.attack_range))
	out.append("Weight: %s (knockback is divided by it)" % WeaponDef.num(r.mass))
	out.append("Threat: %s (its cost in a station's robot budget)" % WeaponDef.num(r.threat))
	out.append("First appears: level %d" % r.min_level)
	if r.boss:
		out.append("Boss: guards the last station of a 10th level")
	r.free()
	return out
