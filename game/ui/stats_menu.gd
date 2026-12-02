extends Control
## Stats page (user 2026-12-02): every current stat of the player, allies and robots, with the base and
## the max value, plus challenge sliders: debuffs for you and your allies, buffs for robots. Opened from
## the main menu and the pause menu. Challenge values are settings ("ch_*"), read by Skills.mult and
## Difficulty.apply.

const Difficulty := preload("res://core/difficulty.gd")

## [settings key, label, min, max]: player/ally values are negative (debuffs), robot values positive.
const CHALLENGES := [
	["ch_damage", "Your damage", -0.9, 0.0],
	["ch_attack_speed", "Your attack speed", -0.9, 0.0],
	["ch_move_speed", "Your move speed", -0.6, 0.0],
	["ch_jump", "Your jump", -0.6, 0.0],
	["ch_ally_damage", "Ally damage", -0.9, 0.0],
	["ch_ally_hp", "Ally health", -0.9, 0.0],
	["ch_robot_hp", "Robot health", 0.0, 5.0],
	["ch_robot_speed", "Robot move speed", 0.0, 1.0],
	["ch_robot_attack", "Robot attack speed", 0.0, 2.0],
	["ch_robot_damage", "Robot damage", 0.0, 2.0],
]

var _body: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.dim(0.6))
	var p := UiKit.panel(Vector2(1080, 720))
	add_child(UiKit.center(p))
	var v := UiKit.vbox(10)
	p.add_child(v)
	var top := UiKit.hbox(16)
	v.add_child(top)
	var t := UiKit.title("STATS", 46, UiKit.SUN)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(UiKit.small_button("Reset challenge", func():
		for c in CHALLENGES:
			Settings.set_v(c[0], 0.0)
		_build(), UiKit.TEAL))
	top.add_child(UiKit.small_button("✕  Close", func(): (get_parent().get_parent() as UiRoot).back(), UiKit.CLAY))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1040, 610)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_body = UiKit.vbox(8)
	_body.custom_minimum_size.x = 1000
	sc.add_child(_body)
	_build()


func _build() -> void:
	for c in _body.get_children():
		c.queue_free()
	_head("You")
	var lvl: Level = Game.level if Game.level and is_instance_valid(Game.level) and not Game.level.preview else null
	var open := lvl is OpenWorld or (lvl == null and String(Save.data.get("mode", "islands")) == "open")
	_row(["Stat", "Base", "Now", "Max"], true)
	_row(["Hearts", "5" if open else "3", str(lvl.hearts) if lvl else "-", "5" if open else "3"])
	_row(["Bonus hearts", "0", str(lvl.bonus_hearts) if lvl else str(Skills.count("_player", "bonus_max")), str(Skills.BONUS_CAP)])
	_row(["Shields", "0", str(lvl.shield_max) if lvl else str(int(Skills.sum("shield_bonus"))), "-"])
	for k in [["damage", "Damage"], ["attack_speed", "Attack speed"], ["move_speed", "Move speed"], ["jump", "Jump"],
			["projectile_speed", "Projectile speed"], ["knockback", "Knockback"], ["weapon_size", "Weapon size"],
			["area_size", "Area size"], ["area_damage", "Area damage"], ["poison_damage", "Poison damage"]]:
		var cap := "1 attack / 0.03 s" if k[0] == "attack_speed" else "-"
		_row([k[1], "100%", "%d%%" % int(round(Skills.mult(k[0]) * 100.0)), cap])
	_row(["Physical miss", "0%", "%d%%" % int(round(Skills.miss_chance(false) * 100.0)), "90%"])
	_row(["Projectile miss", "0%", "%d%%" % int(round(Skills.miss_chance(true) * 100.0)), "90%"])
	_row(["Critical chance", "0%", "%d%%" % int(round(Skills.sum("crit_chance") * 100.0)), "100%"])
	_row(["Extra bounces", "0", str(int(Skills.sum("bounces"))), "-"])

	_head("Allies")
	var allies: Array = []
	if lvl:
		allies = lvl.get_tree().get_nodes_in_group("allies")
	if allies.is_empty():
		_body.add_child(UiKit.label("No allies right now.", 17, Color(UiKit.MOSS, 0.75)))
	else:
		_row(["Ally", "HP", "Damage x", ""], true)
		for a in allies:
			_row([String(a.get("display_name") if a.get("display_name") else a.name), "%d / %d" % [int(a.get("hp")), int(a.get("max_hp"))] if a.get("max_hp") != null else "-", "%.2f" % float(a.get("dmg_mult") if a.get("dmg_mult") != null else 1.0), ""])

	_head("Robots")
	var where := "Open World, %d min" % int(float(lvl.stats.time) / 60.0) if lvl is OpenWorld else ("Level %d" % (lvl.n if lvl else int(Save.data.level)))
	var s: Dictionary = {"hp": 1.0, "rate": 1.0, "dmg": 1.0}
	if lvl:
		s = Difficulty.scale_for(lvl)
	_body.add_child(UiKit.label("%s: health x%.2f, speed and attack speed x%.2f, damage x%.2f (challenge included)" % [where,
		float(s.hp) + float(Settings.v("ch_robot_hp")), float(s.rate) + float(Settings.v("ch_robot_speed")), float(s.dmg) + float(Settings.v("ch_robot_damage"))], 16, UiKit.CLAY))
	_row(["Robot", "Base HP", "Now HP", "Speed", "Attack every"], true)
	var ids: Array = Registry.enemies.keys()
	ids.sort()
	for id in ids:
		var r: Robot = Registry.make_enemy(id)
		if r == null:
			continue
		var hp_now := r.max_hp * (float(s.hp) + float(Settings.v("ch_robot_hp")))
		var cd := r.attack_cooldown * Robot.ATTACK_RATE / (float(s.rate) + float(Settings.v("ch_robot_attack")))
		_row([r.display_name + ("  (boss)" if r.boss else ""), "%.1f" % r.max_hp, "%.1f" % hp_now, "%.1f m/s" % (r.speed * (float(s.rate) + float(Settings.v("ch_robot_speed")))), "%.2f s" % cd])
		r.free()

	_head("Challenge")
	_body.add_child(UiKit.label("Make the game harder: weaken yourself and your allies, or strengthen the robots.", 16, Color(UiKit.MOSS, 0.8)))
	for c in CHALLENGES:
		_slider(c)


func _head(text: String) -> void:
	_body.add_child(UiKit.spacer(6))
	_body.add_child(UiKit.title(text, 26, UiKit.CLAY))


func _row(cells: Array, header := false) -> void:
	var h := UiKit.hbox(8)
	for i in cells.size():
		var l := UiKit.label(str(cells[i]), 16 if not header else 15, UiKit.CLAY if header else UiKit.MOSS)
		l.custom_minimum_size.x = 300.0 if i == 0 else 170.0
		h.add_child(l)
	_body.add_child(h)


func _slider(c: Array) -> void:
	var h := UiKit.hbox(12)
	var l := UiKit.label(String(c[1]), 17)
	l.custom_minimum_size.x = 300
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = float(c[2])
	s.max_value = float(c[3])
	s.step = 0.05
	s.value = float(Settings.v(c[0]))
	s.custom_minimum_size = Vector2(420, 28)
	h.add_child(s)
	var val := UiKit.label("%+d%%" % int(round(s.value * 100.0)), 17, UiKit.CLAY)
	h.add_child(val)
	s.value_changed.connect(func(x: float):
		Settings.set_v(c[0], x)
		val.text = "%+d%%" % int(round(x * 100.0)))
	_body.add_child(h)
