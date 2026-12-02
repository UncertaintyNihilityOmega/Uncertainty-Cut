extends WeaponDef
## Magnet Bola (v0.6, the user's own design): two magnets on a cord, one blue, one red.
##   Rhythm  Polarity   attacks alternate blue / red. A hit marks the robot with its colour; a hit of
##                      the other colour on another marked robot pulls the two together and they explode.
##   Surge   Hollows    every 10 kills the next attack opens a hollow blue (pulls robots in), every 20 a
##                      hollow red (pushes them out): a translucent sphere, radius 10 m, 20 s.
##   Mastery Magnetic   walk forward: a hollow blue on you, backward: red. Every 100 kills (any weapon):
##                      a hollow purple flies off in front of you.
## Every sphere and pair is ONE node that moves/ticks itself (no per-frame spawning); robots are
## looked up with robots_near every 0.1 s.

const POLE_BLUE := Color("4f8bff")
const POLE_RED := Color("ff4f4f")
const PURPLE := Color("b48cff")
const MARK_SECS := 6.0            # a pole mark lasts this long (robot age)
const PAIR_RANGE := 25.0          # a partner must be this close to the robot that was hit
const PAIR_SPEED := 8.0           # m/s toward the middle point (bosses 4)
const PAIR_BOSS_SPEED := 4.0
const PAIR_MAX_SECS := 3.0
const PAIR_MEET := 1.2            # they explode when closer than this
const PAIR_RADIUS := 3.0
# P20: the bola itself hits for 0.2 (the pair is the point, user design); every blast, hollow and purple keeps the
# old 2.2 through this constant, so none of them scale down with the base damage. They read area_damage / area_size.
const BLAST_BASE := 2.2
const PAIR_DAMAGE := 1.5          # x BLAST_BASE (LEAD numbers: the user gave none)
const PAIR_KNOCK := 6.0
const HOLLOW_BLUE_KILLS := 10
const HOLLOW_RED_KILLS := 20
const HOLLOW_RADIUS := 10.0
const HOLLOW_SECS := 20.0
const HOLLOW_PULL := 3.0          # m/s, robots stop 1 m from the centre
const HOLLOW_PUSH := 4.0          # m/s, robots are pushed out past the radius
const HOLLOW_STOP := 1.0
const HOLLOW_TICK := 0.1          # x BLAST_BASE per 0.5 s (= 20% of the damage per second)
const HOLLOW_MAX := 2             # hollows alive at once (the oldest is freed)
const MAGNETIC_RADIUS := 6.0
const PURPLE_EVERY := 100         # kills with any weapon
const PURPLE_RADIUS := 10.0
const PURPLE_SPEED := 30.0
const PURPLE_RANGE := 200.0
const PURPLE_DAMAGE := 66.66      # x BLAST_BASE (6666%), once per robot touched


func _init() -> void:
	id = "magnet_bola"
	display_name = "Magnet Bola"
	description = "A bola with a blue and a red magnet. Opposite poles drag two robots together into a blast; later it opens hollows that pull or push whole crowds."
	effects = ["Attacks alternate blue and red: opposite marks fly together and explode (%.1f m)" % PAIR_RADIUS, "Hollow blue pulls robots in, hollow red pushes them out (%d m, %d s)" % [int(HOLLOW_RADIUS), int(HOLLOW_SECS)]]
	unlock_level = 29
	category = "special"
	sharp = 0
	speed = 30.0
	gravity = 6.0
	damage = 0.2                # single target 0.33 dps: the bola is only the marker, the pair blast (3.3 each) is the point (user design)
	knockback = 0.0
	cooldown = 0.6
	lifetime = 3.0
	stick = true
	spin = 16.0
	spin_axis = Vector3.UP
	align_to_velocity = false
	hit_radius = 0.2
	color = Color("f2b33d")
	trail_color = Color(1.0, 0.85, 0.45, 0.5)
	sound_throw = "whirr"
	sound_hit = "metal_heavy"
	skill_name = "Polarity + Hollows"
	skill_text = "Attacks alternate blue and red: a red-hit and a blue-hit robot fly together and explode. Every 10 kills: a hollow blue pulls in; every 20: a hollow red pushes out."
	mastery_kills = 200
	mastery_name = "Magnetic"
	mastery_text = "Walk forward: hollow blue on you, backward: red. Every 100 kills: a hollow purple."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var brass := color
	# two magnets at the ends of the cord: one blue-capped, one red-capped
	var caps := [POLE_BLUE, POLE_RED]
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		root.add_child(Mk.sphere(0.075, brass, Vector3(s * 0.28, 0, 0), 12, 0.0, 0.3, 0.85))
		root.add_child(Mk.cyl(0.05, 0.03, caps[i], Vector3(s * 0.34, 0, 0), Vector3(0, 0, 90), -1.0, 10, 0.6, 0.5, 0.2))
	# the cord: a thin glowing bar between them, plus a knot in the middle
	root.add_child(Mk.glowing(Mk.box(Vector3(0.5, 0.012, 0.012), Color("ffe6a0")), Color(1.0, 0.9, 0.6), 1.5))
	root.add_child(Mk.torus(0.016, 0.04, Color("5b7a4a"), Vector3.ZERO, Vector3(0, 0, 90), 0.0, 0.8))
	return root


# ---------------------------------------------------------------- helper nodes

## A translucent sphere that pulls or pushes the robots inside it, hurts them, and (purple) flies on.
## ONE mesh, moved by its owner; looks robots up every 0.1 s.
class BolaHollow extends Node3D:
	static var _mats := {}
	var kind := "blue"            # blue | red | purple
	var radius := 10.0
	var life := 20.0              # INF = stays (the Magnetic hollow on the player)
	var dmg := 0.0                # damage per 0.5 s (purple: once per robot)
	var pull := 3.0
	var push := 4.0
	var stop := 1.0
	var weapon_id := ""
	var enabled := true
	var dir := Vector3.FORWARD
	var speed := 0.0              # purple only
	var range_left := 0.0
	var mastery_of := ""          # the Magnetic hollow: hides itself while that Mastery is off (setting)
	var _mi: MeshInstance3D
	var _scan := 0.0
	var _near: Array = []
	var _hit := {}

	func setup(k: String, rad: float, alpha: float) -> void:
		radius = rad
		_mi = MeshInstance3D.new()
		_mi.mesh = Mk.sphere_mesh(1.0, 20)
		_mi.scale = Vector3.ONE * rad
		_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mi)
		set_style(k, alpha)

	func set_style(k: String, alpha: float) -> void:
		kind = k
		var key := "%s|%.2f" % [k, alpha]
		if not _mats.has(key):
			var c := Color("4f8bff") if k == "blue" else (Color("ff4f4f") if k == "red" else Color("b48cff"))
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(c.r, c.g, c.b, alpha)
			_mats[key] = m
		_mi.material_override = _mats[key]

	## area_size changes the radius while the node lives (the Magnetic hollow): rescale the one mesh.
	func set_radius(rad: float) -> void:
		if absf(rad - radius) < 0.001:
			return
		radius = rad
		_mi.scale = Vector3.ONE * rad

	func set_enabled(on: bool) -> void:
		enabled = on
		visible = on

	func _end() -> void:
		Fx.burst(global_position, Color("4f8bff") if kind == "blue" else (Color("ff4f4f") if kind == "red" else Color("b48cff")), minf(radius, 5.0), 0.4)
		queue_free()

	func _physics_process(dt: float) -> void:
		if mastery_of != "" and enabled and not Skills.has_mastery(mastery_of):
			set_enabled(false)      # mastery_tick stops when "Weapon Mastery" is turned off
		if not enabled:
			return
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl):
			return
		if life != INF:
			life -= dt
			if life <= 0.0:
				_end()
				return
		if kind == "purple":
			global_position += dir * speed * dt
			range_left -= speed * dt
			if range_left <= 0.0:
				_end()
				return
		_scan -= dt
		if _scan <= 0.0:
			_scan = 0.1
			_near = lvl.robots_near(global_position, radius)
			if kind == "purple":
				_strike()
			elif dmg > 0.0:
				_hurt()
		if kind != "purple":
			_move(dt)

	## Blue pulls toward the centre (stops 1 m away), red pushes out past the radius. Bosses at half speed.
	func _move(dt: float) -> void:
		for r in _near:
			if not is_instance_valid(r) or r.dead or r.is_projectile:
				continue
			var off: Vector3 = r.global_position - global_position
			var flat := Vector3(off.x, 0.0, off.z)
			var len := flat.length()
			if r.global_position.distance_to(global_position) > radius:
				continue
			var k := 0.5 if r.boss else 1.0
			if kind == "blue":
				if len > stop:
					r.global_position -= flat / len * minf(pull * k * dt, len - stop)
			else:
				var way := flat / len if len > 0.05 else Vector3.RIGHT
				r.global_position += way * push * k * dt

	## 20% of the bola damage per second, no stacking: a robot is hurt at most every 0.5 s of its own age.
	func _hurt() -> void:
		for r in _near:
			if not is_instance_valid(r) or r.dead or r.is_projectile:
				continue
			if r.global_position.distance_to(global_position) > radius:
				continue
			if r.age < float(r.get_meta("hollow_ready", 0.0)):
				continue
			r.set_meta("hollow_ready", r.age + 0.5)
			_hurt_robot(r)

	func _hurt_robot(r: Robot) -> void:
		var d: Vector3 = r.global_position + Vector3.UP - global_position
		r.take_hit({"pos": r.global_position + Vector3.UP, "dir": d.normalized(), "normal": -d.normalized(),
			"damage": dmg, "knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r,
			"projectile": null, "killed": false, "sharp": false, "weapon": weapon_id})

	## The purple hollow hits every robot it touches once.
	func _strike() -> void:
		for r in _near:
			if not is_instance_valid(r) or r.dead or r.is_projectile:
				continue
			if r.global_position.distance_to(global_position) > radius or _hit.has(r.get_instance_id()):
				continue
			_hit[r.get_instance_id()] = true
			Fx.burst(r.global_position + Vector3.UP, Color("b48cff"), 2.0, 0.3)
			_hurt_robot(r)


## Two robots with opposite poles fly to the middle point between them and explode.
class BolaPair extends Node3D:
	var a: Robot
	var b: Robot
	var centre := Vector3.ZERO
	var t := 0.0
	var dmg := 0.0
	var weapon_id := ""
	var speed := 8.0
	var boss_speed := 4.0
	var meet := 1.2
	var max_secs := 3.0
	var radius := 3.0
	var knock := 6.0

	func _alive(r: Robot) -> bool:
		return is_instance_valid(r) and not r.dead

	func _release() -> void:
		for r in [a, b]:
			if is_instance_valid(r):
				r.set_meta("bola_paired", false)
		queue_free()

	func _physics_process(dt: float) -> void:
		t += dt
		if not _alive(a) or not _alive(b):
			_release()
			return
		for r in [a, b]:
			var to: Vector3 = centre - r.global_position
			to.y = 0.0
			var len := to.length()
			if len > 0.01:
				r.global_position += to / len * minf((boss_speed if r.boss else speed) * dt, len)
		var gap := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
		if gap < meet or t >= max_secs:
			_explode()

	func _explode() -> void:
		var lvl: Level = Game.level
		var at := (a.global_position + b.global_position) * 0.5 + Vector3.UP
		Fx.burst(at, Color("b48cff"), radius, 0.4)
		Fx.sparks(at, Color("ffffff"), 22, 9.0)
		Audio.play("explode", at, -2.0)
		Fx.shake(0.3)
		if lvl != null and is_instance_valid(lvl):
			for r in lvl.robots_near(at, radius):
				if not is_instance_valid(r) or r.dead or r.is_projectile:
					continue
				var chest := Projectile.chest(r)
				if chest.distance_to(at) > radius * maxf(1.0, r.scale_factor):
					continue
				var d := chest - at
				r.take_hit({"pos": chest, "dir": d.normalized(), "normal": -d.normalized(), "damage": dmg,
					"knockback": knock, "weakspot": false, "armor": 1.0, "part": null, "robot": r,
					"projectile": null, "killed": false, "sharp": false, "weapon": weapon_id})
		_release()


## A small glowing bead above a marked robot; it frees itself when the mark runs out.
class BolaMark extends MeshInstance3D:
	var robot: Robot

	func _process(_dt: float) -> void:
		if not is_instance_valid(robot) or robot.age >= float(robot.get_meta("bola_until", 0.0)):
			queue_free()


# ---------------------------------------------------------------- Rhythm: Polarity

func _pole_color(pole: String) -> Color:
	return POLE_BLUE if pole == "blue" else POLE_RED


func _tint(p: Projectile, c: Color, alpha: float, energy: float) -> void:
	for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = Mk.glow(Color(c.r, c.g, c.b, alpha), energy)


## Attack 1, 3, 5... is blue, 2, 4... red. A charged hollow attack is tinted solid in its colour.
func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	var n := Skills.count(id, "throws")
	var pole := "blue" if n % 2 == 1 else "red"
	var hollow := Skills.count(id, "hollow")
	if hollow > 0:
		Skills.put(id, "hollow", 0)
		Audio.play("charge", Vector3.ZERO, -4.0)
	for p in shots:
		p.data["pole"] = pole
		if hollow > 0:
			p.data["hollow"] = "red" if hollow >= 2 else "blue"
			p.data["skill"] = true
			_tint(p, _pole_color(p.data["hollow"]), 1.0, 2.5)
			Fx.sparks(p.global_position, _pole_color(p.data["hollow"]), 12, 3.0)
		else:
			_tint(p, _pole_color(pole), 0.5, 1.5)


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot")
	var lvl: Level = Game.level
	if r == null or r.is_projectile or lvl == null or not is_instance_valid(lvl):
		return   # hits on enemy bolts never count
	var at: Vector3 = h.get("pos", r.global_position + Vector3.UP)
	if p.data.has("hollow") and not p.data.get("opened", false):
		p.data["opened"] = true
		_open_hollow(lvl, str(p.data["hollow"]), at, p.damage_mult)
	var pole: String = str(p.data.get("pole", ""))
	if pole == "" or r.dead or bool(r.get_meta("bola_paired", false)):
		return
	var other := "red" if pole == "blue" else "blue"
	var partner: Robot = null
	var best := PAIR_RANGE
	for o in lvl.robots():
		if o == r or o.dead or o.is_projectile or bool(o.get_meta("bola_paired", false)):
			continue
		if str(o.get_meta("bola_pole", "")) != other or o.age >= float(o.get_meta("bola_until", 0.0)):
			continue
		var d := o.global_position.distance_to(r.global_position)
		if d <= best:
			best = d
			partner = o
	if partner != null:
		_pair(lvl, r, partner, BLAST_BASE * p.damage_mult * PAIR_DAMAGE * Skills.mult("area_damage"))
	else:
		_mark(r, pole)


func _mark(r: Robot, pole: String) -> void:
	r.set_meta("bola_pole", pole)
	r.set_meta("bola_until", r.age + MARK_SECS)
	var m := r.get_node_or_null("BolaMark") as BolaMark
	if m == null:
		m = BolaMark.new()
		m.name = "BolaMark"
		m.mesh = Mk.sphere_mesh(0.13, 8)
		m.robot = r
		m.position = Vector3(0, 2.3 * r.scale_factor, 0)
		r.add_child(m)
	m.material_override = Mk.glow(_pole_color(pole), 2.5)


func _unmark(r: Robot) -> void:
	r.set_meta("bola_pole", "")
	r.set_meta("bola_until", 0.0)
	var m := r.get_node_or_null("BolaMark")
	if m != null:
		m.queue_free()


func _pair(lvl: Level, a: Robot, b: Robot, dmg: float) -> void:
	for r in [a, b]:
		_unmark(r)
		r.set_meta("bola_paired", true)
	var pr := BolaPair.new()
	pr.a = a
	pr.b = b
	pr.dmg = dmg
	pr.weapon_id = id
	pr.speed = PAIR_SPEED
	pr.boss_speed = PAIR_BOSS_SPEED
	pr.meet = PAIR_MEET
	pr.max_secs = PAIR_MAX_SECS
	pr.radius = PAIR_RADIUS * Skills.mult("area_size")
	pr.knock = PAIR_KNOCK
	pr.name = "MagnetPair"
	lvl.shots_root.add_child(pr)
	pr.global_position = (a.global_position + b.global_position) * 0.5
	pr.centre = pr.global_position
	Audio.play("charge", pr.global_position, -4.0)
	Fx.sparks(a.global_position + Vector3.UP, POLE_BLUE, 8, 3.0)
	Fx.sparks(b.global_position + Vector3.UP, POLE_RED, 8, 3.0)


# ---------------------------------------------------------------- Surge: Hollow Blue / Hollow Red

## The ring shows the Surge: kills toward the next hollow (full when one is charged).
func skill_progress() -> float:
	if Skills.count(id, "hollow") > 0:
		return 1.0
	return (Skills.count(id, "kills") % HOLLOW_BLUE_KILLS) / float(HOLLOW_BLUE_KILLS)


func on_any_kill(_r: Robot, by: String) -> void:
	if by != id:
		return
	var n := Skills.count(id, "kills")
	var now := Skills.count(id, "hollow")
	if Skills.every(n, HOLLOW_RED_KILLS):
		Skills.put(id, "hollow", 2)          # at 20 the red wins
	elif Skills.every(n, HOLLOW_BLUE_KILLS):
		Skills.put(id, "hollow", maxi(now, 1))
	else:
		return
	Audio.play("charge", Vector3.ZERO, -6.0)
	var lvl: Level = Game.level
	if lvl != null and is_instance_valid(lvl) and lvl.player != null:
		var red := Skills.count(id, "hollow") >= 2
		Fx.popup(lvl.player_eye() + Vector3.FORWARD * 0.6, "HOLLOW RED" if red else "HOLLOW BLUE", POLE_RED if red else POLE_BLUE, 44)


## Where a charged bola lands (robot or world) or runs out of time, the hollow opens.
func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.has("hollow") and not p.data.get("opened", false) and Game.level != null:
		p.data["opened"] = true
		_open_hollow(Game.level, str(p.data["hollow"]), res.position + res.normal * 0.3, p.damage_mult)
	return false


func on_expire(p: Projectile) -> void:
	if p.data.has("hollow") and not p.data.get("opened", false) and Game.level != null:
		p.data["opened"] = true
		_open_hollow(Game.level, str(p.data["hollow"]), p.global_position, p.damage_mult)


func _open_hollow(lvl: Level, kind: String, at: Vector3, dmg_mult: float) -> BolaHollow:
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return null
	var alive: Array = []
	for n in lvl.get_tree().get_nodes_in_group("bola_hollows"):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			alive.append(n)
	while alive.size() >= HOLLOW_MAX:
		alive[0].queue_free()
		alive.remove_at(0)
	var h := BolaHollow.new()
	h.setup(kind, HOLLOW_RADIUS * Skills.mult("area_size"), 0.12)
	h.life = HOLLOW_SECS
	h.dmg = BLAST_BASE * dmg_mult * HOLLOW_TICK * Skills.mult("area_damage")
	h.pull = HOLLOW_PULL
	h.push = HOLLOW_PUSH
	h.stop = HOLLOW_STOP
	h.weapon_id = id
	h.name = "BolaHollow"
	h.add_to_group("bola_hollows")
	lvl.shots_root.add_child(h)
	h.global_position = at
	Fx.burst(at, _pole_color(kind), 4.0, 0.5)
	Audio.play("charge", at, -2.0)
	return h


# ---------------------------------------------------------------- Mastery: Magnetic

func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {}, PURPLE)


## ONE hollow on the player, built once: blue while walking forward, red backward, hidden otherwise.
func mastery_tick(lvl: Level, _dt: float) -> void:
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null or lvl.shots_root == null:
		return
	var hol := lvl.shots_root.get_node_or_null("MagneticHollow") as BolaHollow
	if hol == null:
		hol = BolaHollow.new()
		hol.setup("blue", MAGNETIC_RADIUS, 0.06)
		hol.life = INF
		hol.pull = HOLLOW_PULL
		hol.push = HOLLOW_PUSH
		hol.stop = HOLLOW_STOP
		hol.weapon_id = id
		hol.mastery_of = id
		hol.name = "MagneticHollow"
		hol.set_enabled(false)
		lvl.shots_root.add_child(hol)
	var v := lvl.player.velocity
	v.y = 0.0
	var face := lvl.thrower.facing() if lvl.thrower != null else Vector3.FORWARD
	var along := v.dot(face)
	hol.global_position = lvl.player_feet() + Vector3.UP * 1.0
	hol.set_radius(MAGNETIC_RADIUS * Skills.mult("area_size"))
	hol.dmg = BLAST_BASE * Skills.mult("damage") * HOLLOW_TICK * Skills.mult("area_damage")
	var held: WeaponDef = Skills.held()
	hol.weapon_id = held.id if held != null else id    # aura kills count for the weapon in your hand (PLAN 1.5)
	if along > 1.0:
		hol.set_style("blue", 0.06)
		hol.set_enabled(true)
	elif along < -1.0:
		hol.set_style("red", 0.06)
		hol.set_enabled(true)
	else:
		hol.set_enabled(false)


## Every 100 kills with any weapon: a hollow purple flies straight ahead from the player's eye.
## The Hollow Purple bar (user 2026-12-02): kills toward the next purple.
func event_bars() -> Array:
	if not Skills.has_mastery(id):
		return []
	var n := Skills.count("_any", "kills")
	var last := Skills.count(id, "purple_at")
	if not Skills.store().get(id, {}).has("purple_at"):
		last = n - n % PURPLE_EVERY
	var k := clampi(n - last, 0, PURPLE_EVERY)
	return [{"name": "Hollow Purple", "icon": "◉", "color": PURPLE, "value": k / float(PURPLE_EVERY), "text": "%d/%d" % [k, PURPLE_EVERY]}]


## Counted as kills since the last purple (not count % 100): the Echo Glowcap's "2 fewer" changed the
## modulo while it ran, so a purple came at 98 and again at 100 (user bug report, 2026-12-02).
func on_mastery_kill(_r: Robot, _by: String) -> void:
	var n := Skills.count("_any", "kills")
	var last := Skills.count(id, "purple_at")
	if not Skills.store().get(id, {}).has("purple_at"):
		last = n - 1 - (n - 1) % PURPLE_EVERY    # saves from before this counter keep their old rhythm
	if last > n:
		last = 0                  # a new Open World run or a reset
	if n - last < PURPLE_EVERY:
		return
	Skills.put(id, "purple_at", n)
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null or lvl.thrower == null:
		return
	var h := BolaHollow.new()
	h.setup("purple", PURPLE_RADIUS * Skills.mult("area_size"), 0.2)
	h.life = INF
	h.dmg = BLAST_BASE * Skills.mult("damage") * PURPLE_DAMAGE * Skills.mult("area_damage")
	h.weapon_id = id
	h.dir = lvl.thrower.facing()
	h.speed = PURPLE_SPEED
	h.range_left = PURPLE_RANGE
	h.name = "BolaPurple"
	h.add_to_group("bola_purple")
	lvl.shots_root.add_child(h)
	h.global_position = lvl.player_eye()
	Fx.burst(h.global_position, PURPLE, 3.0, 0.5)
	Audio.play("charge", h.global_position, -2.0)
	Fx.popup(lvl.player_eye() + h.dir * 1.5, "HOLLOW PURPLE", PURPLE, 56)
