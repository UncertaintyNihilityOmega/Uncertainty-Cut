extends WeaponDef
## Moss Anchor: a mossy iron ship anchor. Slow to throw and heavy in the air, it
## flattens whatever it lands on and sends a shockwave through the floor that
## shoves and bruises every robot standing near the crash.
## Skills v0.6:
##   Rhythm  "Undertow": every 4th attack drags robots within 5 m in before the shockwave
##   Surge   "Deep Anchor": every 15 kills, 20 s of +30% miss chance and a wider shockwave
##   Mastery "Moss Heart": +10% miss chance and +1 shield heart (no weapon needed) for good, and Undertow every 3rd attack

const QUAKE_RADIUS := 2.8     # metres, under the 3.5 m cap
const QUAKE_DAMAGE := 1.5     # to every robot in range except the one the anchor hit
const QUAKE_KNOCKBACK := 9.0
const QUAKE_COLOR := Color("7f9a4a")
# skill: Undertow
const CYCLE := 4              # every 4th anchor
const PULL_RADIUS := 5.0      # robots this close to the impact are dragged in
const PULL_SPEED := 6.0       # m/s, the most any robot is yanked
const PULL_LEAD := 0.45      # seconds between the pull and the shockwave (6 m/s needs this long to close 1.5 m)
const SKILL_GLOW := Color("a46bff")
const MASTERY_CYCLE := 3      # Undertow every 3rd anchor once mastered
# surge: Deep Anchor
const DEEP_EVERY := 15        # kills
const DEEP_SECS := 20.0
const DEEP_MULTS := {"miss_physical": 0.3, "miss_projectile": 0.3}
const DEEP_COLOR := Color("7f9a4a")
const DEEP_RADIUS := 3.5      # min(3.5, QUAKE_RADIUS x 1.5)
# mastery: Moss Heart
const MOSS_MULTS := {"miss_physical": 0.1, "miss_projectile": 0.1, "shield_bonus": 1}


func _init() -> void:
	id = "anchor"
	display_name = "Moss Anchor"
	description = "A mossy ship anchor that falls like a dropped boulder. It crushes one robot and shakes the floor under its neighbours."
	effects = ["Crash: landing on the floor sends a shockwave of %.1f damage to every robot within %.1f m" % [QUAKE_DAMAGE, QUAKE_RADIUS], "Shockwave knockback %d; the robot it hit directly is spared (the quake starts at its feet)" % QUAKE_KNOCKBACK, "Heavy: slow flight, very hard hit"]
	unlock_level = 25
	category = "blunt"
	sharp = 0
	speed = 22.0
	gravity = 16.0
	damage = 5.0                # single target 4.5 dps (heavy + area item)
	knockback = 11.0
	cooldown = 1.1
	lifetime = 3.5
	stick = false
	spin = 8.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.05           # near-ray: a fat sphere would touch the floor short of the aimed point
	color = Color("7b8087")
	trail_color = Color(0.75, 0.9, 0.55, 0.5)
	sound_throw = "throw_heavy"
	sound_hit = "metal_heavy"
	skill_name = "Undertow + Deep Anchor"
	skill_text = "Every 4th attack: robots within 5 m are dragged in before the shockwave. Every 15 kills: 20 s of Deep Anchor, +30% miss chance and a wider shockwave."
	mastery_kills = 200
	mastery_name = "Moss Heart"
	mastery_text = "+10% miss chance and +1 shield heart; Undertow every 3rd anchor."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var iron := color
	var dark := Color("565b61")
	var moss := Color("6f9a4a")
	var brass := Color("f2b33d")
	# shank: a thick iron bar along the flight line, flukes at the -Z end
	root.add_child(Mk.cyl(0.04, 0.6, iron, Vector3(0, 0, -0.02), Vector3(90, 0, 0), -1.0, 10, 0.0, 0.5, 0.7))
	# stock: the crossbar near the ring, with a knob on each end
	root.add_child(Mk.box(Vector3(0.36, 0.05, 0.05), dark, Vector3(0, 0, 0.18), Vector3.ZERO, 0.0, 0.6, 0.6))
	for s in [-1.0, 1.0]:
		root.add_child(Mk.sphere(0.04, dark, Vector3(s * 0.18, 0, 0.18), 8, 0.0, 0.6, 0.6))
	# brass ring at the tail
	root.add_child(Mk.torus(0.018, 0.06, brass, Vector3(0, 0, 0.36), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	# crown arms sweeping back from the tip, a fluke at the end of each
	for s in [-1.0, 1.0]:
		root.add_child(Mk.box(Vector3(0.2, 0.045, 0.045), iron, Vector3(s * 0.1, 0, -0.27), Vector3(0, s * -25, 0), 0.0, 0.5, 0.7))
		root.add_child(Mk.prism(Vector3(0.1, 0.12, 0.04), dark, Vector3(s * 0.2, 0, -0.34), Vector3(-90, 0, s * 35), 0.0, 0.5, 0.6))
	# moss growing on the shank and over the crown
	root.add_child(Mk.sphere(0.07, moss, Vector3(0.03, 0.04, -0.12), 8, 0.0, 0.9))
	root.add_child(Mk.sphere(0.055, moss, Vector3(-0.02, 0.05, 0.08), 8, 0.0, 0.9))
	return root


## A direct hit crashes too: the quake starts at the hit robot's feet and spares that robot.
func on_hit(p: Projectile, h: Dictionary) -> void:
	Fx.shake(0.2)
	Fx.sparks(h.pos, color, 8, 4.0)
	var r: Robot = h.robot
	if r == null or not is_instance_valid(r) or r.is_projectile or p.data.get("quake", false):
		return
	p.data["quake"] = true
	var ex: Array = p.hit_robots.duplicate()
	ex.append(r)
	_crash(p, r.global_position + Vector3.UP * 0.15, ex)


# ---------------------------------------------------------------- skill

func _cycle() -> int:
	return MASTERY_CYCLE if Skills.has_mastery(id) else CYCLE


## The ring shows the Surge (kills toward Deep Anchor); when the next anchor is an Undertow
## it shows the Rhythm instead (full).
func skill_progress() -> float:
	var c: int = _cycle()
	if Skills.count(id, "throws") % c == c - 1:
		return 1.0
	return (Skills.count(id, "kills") % DEEP_EVERY) / float(DEEP_EVERY)


## Surge: every 15 kills (the anchor's own, crash victims included).
func on_any_kill(r: Robot, by: String) -> void:
	if by != id or not Skills.every(Skills.count(id, "kills"), DEEP_EVERY):
		return
	Skills.add_buff("Deep Anchor", DEEP_SECS, DEEP_MULTS, DEEP_COLOR)
	var lvl: Level = Game.level
	var at: Vector3 = lvl.player_feet() + Vector3.UP * 0.4 if lvl != null and is_instance_valid(lvl) else r.global_position
	Fx.burst(at, DEEP_COLOR, 1.6, 0.4)
	Audio.play("rumble", at, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, MOSS_MULTS, DEEP_COLOR)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if not Skills.every(Skills.count(id, "throws"), _cycle()):
		return
	for p in shots:
		p.data["undertow"] = true
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
		Fx.sparks(p.global_position, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)


## Yanks every non-boss robot near the impact toward it (a velocity kick, like the bola).
func _pull(at: Vector3) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	for r in lvl.robots_near(at, PULL_RADIUS):
		if not is_instance_valid(r) or r.dead or r.boss or r.is_projectile:
			continue      # enemy bolts are never pulled (BRIEF)
		var to: Vector3 = at - r.global_position
		to.y = 0.0
		var dist: float = to.length()
		if dist < 0.6:
			continue
		# friction is 5 m/s^2, so v = sqrt(10 d) coasts d metres: closer robots get a gentler tug and stop at the crater
		var v: float = minf(PULL_SPEED, sqrt(10.0 * (dist - 0.5)) * 1.15)
		r.vel += to.normalized() * v
		r.vel.y += 0.3
	Fx.burst(at, SKILL_GLOW, PULL_RADIUS * 0.6, 0.35)
	Audio.play("rumble", at, -4.0)


func _quake(at: Vector3, dmg: float, exclude: Array, radius: float) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	Fx.source_weapon = id
	Fx.explode(at, radius, dmg, QUAKE_KNOCKBACK, QUAKE_COLOR, exclude)
	Fx.source_weapon = ""
	Audio.play("metal_heavy", at, -1.0)
	Fx.shake(0.4)


## The crash: once per anchor, at the point it touched down (a direct robot hit does it from on_hit).
func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("quake", false) or p.spent:
		return false
	p.data["quake"] = true
	_crash(p, Vector3(res.position) + Vector3(res.normal) * 0.15, p.hit_robots)
	return false


## Pull (Undertow) then the shockwave at `at`; `ex` are spared. Fx.explode reads area_size / area_damage.
func _crash(p: Projectile, at: Vector3, ex: Array) -> void:
	var dmg: float = QUAKE_DAMAGE * p.damage_mult
	var radius: float = DEEP_RADIUS if Skills.has_buff("Deep Anchor") else QUAKE_RADIUS
	if p.data.get("undertow", false) and Game.level != null:
		_pull(at)
		Game.level.get_tree().create_timer(PULL_LEAD, false).timeout.connect(func(): _quake(at, dmg, ex, radius))
	else:
		_quake(at, dmg, ex, radius)
