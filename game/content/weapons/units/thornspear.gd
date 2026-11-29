extends WeaponDef
## Thorn Javelin: a long reed shaft with a barbed thorn tip. Heavy and fast,
## it skewers through up to three robots in a line and pins each one to the
## spot for a moment, so a whole row stands still while you pick them off.

const PIN_SECONDS := 1.2      # root duration, under the 2 s cap
const BOSS_PIN_SECONDS := 0.6 # bosses are pinned for half as long, so 0.62 s throws cannot hold one forever
const LINE_EVERY := 3         # robots scrapped by the javelin that charge the next one
const LINE_GAP := 0.8         # metres between thorns
const LINE_LENGTH := 14.0     # metres of thorn line per charged javelin
const LINE_TIME := 4.0        # seconds the line stays
const LINE_ROOT := 1.2        # root of a robot that walks into the line (bosses half)
const LINE_DAMAGE := 0.5
const SKILL_GLOW := Color("a46bff")


func _init() -> void:
	id = "thornspear"
	display_name = "Thorn Javelin"
	description = "A long thorn-tipped javelin that skewers through robots in a line and pins each one in place, so they stand still while you finish them."
	effects = ["Pins every robot it hits in place for %.1f s (bosses %.1f s)" % [PIN_SECONDS, BOSS_PIN_SECONDS]]
	unlock_level = 10
	category = "blade"
	speed = 44.0
	gravity = 4.0
	damage = 3.0
	knockback = 6.0
	cooldown = 0.62
	pierce = 2
	stick = true
	align_to_velocity = true
	color = Color("8fbf6a")
	trail_color = Color(0.7, 1.0, 0.5, 0.55)
	sound_throw = "throw_heavy"
	sound_hit = "stick"
	skill_name = "Bramble Line"
	skill_text = "Every 3rd robot the javelin scraps charges it: the next javelin leaves a line of thorns for 4 s that roots and hurts any robot walking into it."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var reed := Color("8fbf6a")
	var thorn := Color("d9c58a")
	var gold := Color("f2b33d")
	# long reed shaft, 0.7 m, with a darker node mark near the middle
	root.add_child(Mk.cyl(0.014, 0.7, reed, Vector3(0, 0, 0.05), Vector3(90, 0, 0), -1.0, 8))
	root.add_child(Mk.torus(0.012, 0.024, Color("5b7a4a"), Vector3(0, 0, 0.12), Vector3(90, 0, 0), 0.0, 0.7))
	# thorn tip: a long cone, then two small barbs folded back along its sides
	root.add_child(Mk.cone(0.03, 0.22, thorn, Vector3(0, 0, -0.41), Vector3(-90, 0, 0), 8))
	root.add_child(Mk.prism(Vector3(0.05, 0.09, 0.014), thorn, Vector3(0.035, 0, -0.33), Vector3(90, 0, 0), 0.0, 0.5))
	root.add_child(Mk.prism(Vector3(0.05, 0.09, 0.014), thorn, Vector3(-0.035, 0, -0.33), Vector3(90, 0, 0), 0.0, 0.5))
	# brass binding where the tip meets the shaft
	root.add_child(Mk.torus(0.014, 0.034, gold, Vector3(0, 0, -0.29), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	# two leaf fletchings at the back
	root.add_child(Mk.prism(Vector3(0.08, 0.16, 0.012), Color("7ee06a"), Vector3(0.04, 0, 0.32), Vector3(-90, 0, 0), 0.0, 0.6))
	root.add_child(Mk.prism(Vector3(0.08, 0.16, 0.012), Color("7ee06a"), Vector3(0, 0.04, 0.32), Vector3(-90, 0, 90), 0.0, 0.6))
	return root


func on_hit(_p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.robot
	if is_instance_valid(r) and not r.dead:
		r.add_status("root", BOSS_PIN_SECONDS if r.boss else PIN_SECONDS)
		Fx.sparks(h.pos, Color("9fd36a"), 6, 3.0)


# ---------------------------------------------------------------- skill

## Purple ring: full when the next javelin is charged, else how close the 3-robot count is.
func skill_progress() -> float:
	if Skills.count(id, "charged") > 0:
		return 1.0
	return (Skills.count(id, "kills") % LINE_EVERY) / float(LINE_EVERY)


## The engine counts "kills" before this runs; every 3rd one charges the next throw.
func on_any_kill(_r: Robot, by: String) -> void:
	if by == id and Skills.every(Skills.count(id, "kills"), LINE_EVERY):
		Skills.put(id, "charged", 1)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if Skills.count(id, "charged") < 1:
		return
	Skills.put(id, "charged", 0)
	for p in shots:
		p.data["thorn_line"] = true
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
		Fx.sparks(p.global_position, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)


## A charged javelin drops a thorn on the floor under its path every LINE_GAP metres.
func on_tick(p: Projectile, _dt: float) -> void:
	if not p.data.get("thorn_line", false):
		return
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	if not p.data.has("line"):
		var ln := ThornLine.new()
		ln.weapon_id = id
		ln.life = LINE_TIME
		ln.root_secs = LINE_ROOT
		ln.boss_secs = LINE_ROOT * 0.5
		ln.tick_damage = LINE_DAMAGE
		lvl.shots_root.add_child(ln)
		p.data["line"] = ln
		p.data["t_last"] = p.global_position
		p.data["t_len"] = 0.0
		p.data["t_mark"] = LINE_GAP
	var line: ThornLine = p.data["line"]
	if not is_instance_valid(line):
		return
	var last: Vector3 = p.data["t_last"]
	var cur: Vector3 = p.global_position
	var seg: Vector3 = cur - last
	var seg_len: float = seg.length()
	var start_len: float = p.data["t_len"]
	var mark: float = p.data["t_mark"]
	var total: float = start_len + seg_len
	var space := lvl.get_world_3d().direct_space_state
	while seg_len > 0.001 and mark <= total and mark <= LINE_LENGTH:
		var at: Vector3 = last + seg * ((mark - start_len) / seg_len)
		var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 12.0, 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			line.add_thorn(hit.position)
		mark += LINE_GAP
	p.data["t_last"] = cur
	p.data["t_len"] = total
	p.data["t_mark"] = mark


## The thorn row on the floor: roots and hurts each robot that walks into it, once.
class ThornLine extends Node3D:
	var weapon_id := ""
	var life := 4.0
	var root_secs := 1.2
	var boss_secs := 0.6
	var tick_damage := 0.5
	var spots: Array[Vector3] = []
	var _age := 0.0
	var _done := {}

	func add_thorn(floor_pos: Vector3) -> void:
		spots.append(floor_pos)
		var thorn := Node3D.new()
		thorn.add_child(Mk.cone(0.06, 0.45, Color("7ee06a"), Vector3(0, 0.22, 0), Vector3.ZERO, 6))
		thorn.add_child(Mk.cone(0.04, 0.3, Color("5b7a4a"), Vector3(0.07, 0.14, 0.03), Vector3(0, 0, -18), 6))
		thorn.add_child(Mk.cone(0.04, 0.3, Color("5b7a4a"), Vector3(-0.06, 0.14, -0.04), Vector3(0, 0, 18), 6))
		add_child(thorn)
		thorn.global_position = floor_pos
		thorn.rotation.y = spots.size() * 1.3

	func _process(dt: float) -> void:
		_age += dt
		if _age > life:
			queue_free()
			return
		if _age > life - 0.5:
			var k: float = clampf((life - _age) / 0.5, 0.05, 1.0)
			for c in get_children():
				(c as Node3D).scale = Vector3(1, k, 1)
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl):
			return
		for r in lvl.robots():
			if not is_instance_valid(r) or r.dead or _done.has(r.get_instance_id()):
				continue
			for s in spots:
				var off: Vector3 = r.global_position - s
				if Vector2(off.x, off.z).length() < 0.55 and absf(off.y) < 1.5:
					_done[r.get_instance_id()] = true
					r.add_status("root", boss_secs if r.boss else root_secs)
					Fx.sparks(s + Vector3.UP * 0.3, Color("7ee06a"), 6, 3.0)
					r.take_hit({"pos": r.global_position + Vector3.UP, "dir": Vector3.UP, "normal": Vector3.UP,
						"damage": tick_damage, "knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null,
						"robot": r, "projectile": null, "killed": false, "sharp": true, "weapon": weapon_id})
					break
