extends WeaponDef
## Thorn Javelin: a long reed shaft with a barbed thorn tip. Heavy and fast,
## it skewers through up to three robots in a line and pins each one to the
## spot for a moment, so a whole row stands still while you pick them off.

const PIN_SECONDS := 1.2      # root duration, under the 2 s cap
const BOSS_PIN_SECONDS := 0.6 # bosses are pinned for half as long, so 0.62 s throws cannot hold one forever
const LINE_EVERY := 4         # Rhythm "Bramble Line": hits that charge the next javelin
const MASTERY_EVERY := 3      # Mastery "Briar": every 3rd hit
## Surge "Thorn Rain": every 15 kills the next javelin drops 6 thorns from 6 m up onto 6 points within 3 m.
const RAIN_EVERY := 15
const RAIN_THORNS := 6
const RAIN_HEIGHT := 6.0
const RAIN_RADIUS := 3.0      # x area_size
const RAIN_DAMAGE := 1.0      # per thorn
const RAIN_ROOT := 1.0        # bosses RAIN_BOSS_ROOT
const RAIN_BOSS_ROOT := 0.5
const RAIN_BREAK := 1.0       # a robot stands free this long after a thorn root ended (no lock)
const RAIN_COLOR := Color("7ee06a")
const LINE_GAP := 0.8         # metres between thorns
const LINE_LENGTH := 14.0     # metres of thorn line per charged javelin
const LINE_TIME := 4.0        # seconds the line stays
const LINE_ROOT := 1.2        # root of a robot that walks into the line (bosses half)
const LINE_DAMAGE := 0.5
const SKILL_GLOW := Color("a46bff")
## Briar aura (Mastery, from mastery_tick, no weapon needed): a robot that newly comes within 6 m is stunned
## (the engine has no stun status: root) for 5 s, each robot at most once every 20 s (bosses 1 s).
const BRIAR_RADIUS := 6.0
const BRIAR_STUN := 5.0
const BRIAR_BOSS_STUN := 1.0
const BRIAR_COOLDOWN := 20.0
const BRIAR_SCAN := 0.1
const BRIAR_PLANT_EVERY := 100   # kills (any weapon, counted after the Mastery) -> a random buff plant effect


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
	skill_name = "Bramble Line + Thorn Rain"
	skill_text = "Every 4 hits: the next javelin leaves a 4 s line of thorns that roots and hurts. Every 15 kills: the next javelin drops 6 thorns that root and hurt."
	mastery_kills = 200
	mastery_name = "Briar"
	mastery_text = "+10% crit; Line every 3rd hit; 6 m stun aura; plant buff every 100 kills."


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


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.robot
	if r == null or r.is_projectile:
		return   # hits on enemy bolts never count and are never pinned
	# Rhythm: the engine added this hit already; every 4th (3rd with Briar) charges the next javelin
	if p != null and Skills.every(Skills.count(id, "hits"), _every()):
		Skills.put(id, "charged", 1)
		Fx.sparks(h.pos, SKILL_GLOW, 8, 3.0)
	if p != null and p.data.get("rain_thorn", false):
		_thorn_root(r)
		Fx.sparks(h.pos, RAIN_COLOR, 4, 2.0)
		p.queue_free()   # a thorn is done once it has struck
		return
	if p != null and p.data.get("rain", false) and not p.data.get("rained", false):
		_rain(p, h.pos)
	if is_instance_valid(r) and not r.dead:
		r.add_status("root", BOSS_PIN_SECONDS if r.boss else PIN_SECONDS)
		Fx.sparks(h.pos, Color("9fd36a"), 6, 3.0)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("rain_thorn", false):
		Fx.sparks(res.position, RAIN_COLOR, 4, 2.0)
		p.queue_free()   # rain thorns never stay stuck in the floor
		return true
	if p.data.get("rain", false) and not p.data.get("rained", false):
		_rain(p, res.position)
	return false


# ---------------------------------------------------------------- skill

## Purple ring: full when the next javelin is charged (line or rain), else the Surge (kills toward Thorn Rain).
func skill_progress() -> float:
	if Skills.count(id, "charged") > 0 or Skills.count(id, "rain") > 0:
		return 1.0
	return (Skills.count(id, "kills") % RAIN_EVERY) / float(RAIN_EVERY)


func _every() -> int:
	return MASTERY_EVERY if Skills.has_mastery(id) else LINE_EVERY


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"crit_chance": 0.1}, RAIN_COLOR)


## Briar aura: every 0.1 s real time, a robot that was outside 6 m at the last scan and is inside now is
## stunned (root, 5 s; bosses 1 s) unless Briar stunned it in the last 20 s (robot meta "briar_next").
func mastery_tick(lvl: Level, dt: float) -> void:
	if lvl == null or lvl.player == null or not is_instance_valid(lvl.player):
		return
	var left: float = float(lvl.get_meta("briar_scan", 0.0)) - dt
	if left > 0.0:
		lvl.set_meta("briar_scan", left)
		return
	lvl.set_meta("briar_scan", BRIAR_SCAN)
	var at: Vector3 = lvl.player.global_position
	for r in lvl.robots_near(at, BRIAR_RADIUS * 2.0):
		if not is_instance_valid(r) or r.dead or r.is_projectile:
			continue
		var inside: bool = r.global_position.distance_to(at) <= BRIAR_RADIUS
		var was_in: bool = bool(r.get_meta("briar_in", false))
		r.set_meta("briar_in", inside)
		if not inside or was_in or r.age < float(r.get_meta("briar_next", -1.0)):
			continue
		r.set_meta("briar_next", r.age + BRIAR_COOLDOWN)
		r.add_status("root", BRIAR_BOSS_STUN if r.boss else BRIAR_STUN, {"weapon": id})
		Fx.sparks(r.global_position + Vector3.UP, RAIN_COLOR, 8, 3.0)


## Every 100th robot scrapped with any weapon after the Mastery gives a random buff-plant effect.
func on_mastery_kill(_r: Robot, _by: String) -> void:
	var n := Skills.add(id, "briar_kills")
	if n % BRIAR_PLANT_EVERY == 0:
		var kinds: Array = BuffPlant.KINDS.keys()
		BuffPlant.apply(kinds[randi() % kinds.size()])


## Event bar for the Briar plant buff (kills / 100).
func event_bars() -> Array:
	var n := Skills.count(id, "briar_kills") % BRIAR_PLANT_EVERY
	return [{"name": "Briar", "icon": "*", "color": RAIN_COLOR, "value": n / float(BRIAR_PLANT_EVERY), "text": "%d/%d" % [n, BRIAR_PLANT_EVERY]}]


## The engine counts "kills" before this runs; every 15th one charges Thorn Rain.
func on_any_kill(_r: Robot, by: String) -> void:
	if by == id and Skills.every(Skills.count(id, "kills"), RAIN_EVERY):
		Skills.put(id, "rain", 1)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	var line := Skills.count(id, "charged") > 0
	var rain := Skills.count(id, "rain") > 0
	if not line and not rain:
		return
	Skills.put(id, "charged", 0)
	Skills.put(id, "rain", 0)
	for p in shots:
		if line:
			p.data["thorn_line"] = true
		if rain:
			p.data["rain"] = true
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
		Fx.sparks(p.global_position, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)


## Thorn Rain: 6 thorns fall from 6 m up where the javelin landed, first onto the robots within 3 m
## (nearest first), the rest onto a ring of points around the landing spot.
func _rain(p: Projectile, at: Vector3) -> void:
	p.data["rained"] = true
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	var near: Array = []
	var rain_r: float = RAIN_RADIUS * Skills.mult("area_size")
	for r in lvl.robots_near(at, rain_r):
		if is_instance_valid(r) and not r.dead and not r.is_projectile \
				and Vector2(r.global_position.x - at.x, r.global_position.z - at.z).length() <= rain_r:
			near.append(r)
	near.sort_custom(func(a: Robot, b: Robot) -> bool: return a.global_position.distance_to(at) < b.global_position.distance_to(at))
	var points: Array[Vector3] = []
	for r in near:
		if points.size() >= RAIN_THORNS:
			break
		points.append(Projectile.chest(r))
	var k := 0
	while points.size() < RAIN_THORNS:
		var ang := 0.5 + k * TAU / float(RAIN_THORNS)
		var rad := (1.0 + 1.4 * float(k % 2)) * Skills.mult("area_size")
		points.append(at + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad))
		k += 1
	for pt in points:
		var t: Projectile = p.spawn_child(self, Vector3(pt.x, pt.y + RAIN_HEIGHT, pt.z), Vector3.DOWN * 30.0)
		t.data["child"] = true
		t.data["skill"] = true
		t.data["rain_thorn"] = true
		t.pierce_left = 0
		t.damage_mult *= RAIN_DAMAGE * Skills.mult("area_damage") / damage
		t.age = maxf(t.age, lifetime - 3.0)   # a thorn lives 3 s at most
		for mi in t.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(RAIN_COLOR, 1.5)
	Fx.burst(at + Vector3.UP * 0.1, RAIN_COLOR, rain_r, 0.4)
	Audio.play("vine", at, -4.0)


## A thorn from the rain roots the robot it strikes (bosses half as long), then it stands free for a second.
func _thorn_root(r: Robot) -> void:
	if not is_instance_valid(r) or r.dead:
		return
	if r.age < float(r.get_meta("rain_free_until", -1.0)):
		return
	var secs := RAIN_BOSS_ROOT if r.boss else RAIN_ROOT
	r.add_status("root", secs)
	r.set_meta("rain_free_until", r.age + secs + RAIN_BREAK)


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
	var _scan := 0.0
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
		_scan -= dt
		if _scan > 0.0:
			return
		_scan = 0.1               # BRIEF performance rule: robots looked up at most every 0.1 s
		for r in lvl.robots():
			if not is_instance_valid(r) or r.dead or r.is_projectile or _done.has(r.get_instance_id()):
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
