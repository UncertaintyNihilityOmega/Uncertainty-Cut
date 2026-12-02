extends WeaponDef
## Lotus Chakram: a pink-and-white ring blade. It flies out to the aimed spot, hangs
## there spinning for a moment and shreds everything inside its ring, then drifts
## home to the player and vanishes. Crowd control that you place, not just throw.

const FLY_MIN := 4.0          # metres: it stops at the aimed spot, clamped to this range
const FLY_MAX := 16.0
const FLY_DEFAULT := 10.0     # when nothing says where it should stop
const HOVER_TIME := 1.5       # seconds it spins in place
const HOVER_EVERY := 0.3      # a pulse of damage every 0.3 s (5 pulses)
const HOVER_RADIUS := 1.6     # metres around the ring that every pulse reaches
const HOVER_PULL := 0.6       # tiny tug toward the ring so robots do not walk out of it
const RETURN_SPEED := 22.0
const CATCH_DIST := 1.2
## Rhythm "Lotus Guard": every 8 kills, two chakrams circle the player for 20 s.
## Surge "Lotus Ring": every 24 kills, a wheel of six (two spokes of three at 1.8 / 3.6 / 5.4 m:
## a circle 3x wider) turns around the player for 30 s. Mastery doubles both times.
const GUARD_EVERY := 8
const GUARD_TIME := 20.0
const RING_EVERY := 24
const RING_TIME := 30.0
const RING_RADII := [1.8, 3.6, 5.4]
const ORBIT_RADIUS := 1.8     # metres from the player
const ORBIT_TURN := 1.0       # seconds per turn (the Ring turns 1.5x slower)
const RING_TURN := 1.5
const ORBIT_DAMAGE := 0.6
const ORBIT_EVERY := 0.3      # per robot, per orbiting chakram
const ORBIT_TOUCH := 0.75     # metres of reach around an orbiting chakram
const ORBIT_HEIGHT := 1.0     # above the player's feet
const SKILL_GLOW := Color("a46bff")
## Mastery "Lotus": a flat, see-through lotus 12 m across (P20: 2x) follows the player; robots scrapped on it
## explode. The flower and the blast both reach LOTUS_RADIUS x area_size (user design: above the 3.5 m blast cap).
const LOTUS_RADIUS := 6.0
const LOTUS_BASE_RADIUS := 3.0     # the flower mesh is built 3 m per side and scaled by LOTUS_RADIUS / this
const LOTUS_ALPHA := 0.45
const LOTUS_BOOM_DAMAGE := 1.2     # x chakram damage x area_damage, to every other robot within the blast
const LOTUS_BOOMS_PER_SEC := 4
const LOTUS_COLOR := Color("ff9ed8")


func _init() -> void:
	id = "chakram"
	display_name = "Lotus Chakram"
	description = "A pink-and-white lotus ring blade. It flies out, hangs spinning in the air to shred a whole crowd, then glides home."
	unlock_level = 33
	category = "disc"
	speed = 32.0
	gravity = 0.0
	damage = 0.9
	knockback = 1.5
	cooldown = 0.9
	lifetime = 4.0
	stick = false
	pierce = 99
	spin = 24.0
	spin_axis = Vector3.UP
	align_to_velocity = false
	hit_radius = 0.45
	color = Color("f58ac0")
	trail_color = Color(1.0, 0.7, 0.88, 0.6)
	sound_throw = "whirr"
	skill_name = "Lotus Guard + Lotus Ring"
	skill_text = "Every 8 kills: 2 chakrams circle you for 20 s. Every 24 kills: 6 chakrams circle you in a ring 3x wider for 30 s."
	mastery_kills = 200
	mastery_name = "Lotus"
	mastery_text = "Big lotus: kills on it explode. Circles last 2x, +20% projectile speed, 2x jump."
	effects = ["Stops at the aimed spot and spins %.1f s: %.1f damage every %.1f s to every robot within %.1f m" % [HOVER_TIME, damage, HOVER_EVERY, HOVER_RADIUS]]


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var pink := Color("f58ac0")
	var white := Color("fff4f8")
	var gold := Color("f2b33d")
	# the flat ring blade (lies in the XZ plane and spins around Y): pink rim, white inner ring
	root.add_child(Mk.torus(0.25, 0.32, pink, Vector3.ZERO, Vector3.ZERO, 0.1, 0.35, 0.6))
	root.add_child(Mk.torus(0.12, 0.17, white, Vector3.ZERO, Vector3.ZERO, 0.0, 0.4, 0.5))
	# four petal spokes joining hub and rim
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		root.add_child(Mk.box(Vector3(0.045, 0.02, 0.16), white, Vector3(sin(a), 0, cos(a)) * 0.2, Vector3(0, rad_to_deg(a), 0), 0.0, 0.5, 0.2))
	# brass hub with a glowing lotus bud
	root.add_child(Mk.cyl(0.06, 0.05, gold, Vector3.ZERO, Vector3.ZERO, -1.0, 10, 0.0, 0.3, 0.8))
	root.add_child(Mk.glowing(Mk.sphere(0.035, pink, Vector3(0, 0.04, 0)), Color(1.0, 0.6, 0.85), 2.0))
	# four petal tips on the rim
	for i in 4:
		var a := i * PI * 0.5
		root.add_child(Mk.prism(Vector3(0.07, 0.1, 0.015), white, Vector3(sin(a), 0, cos(a)) * 0.33, Vector3(90, rad_to_deg(a), 0), 0.0, 0.5, 0.3))
	return root


## Where the chakram should stop: the aimed spot, on the flat distance from the hand.
func on_skill_throw(_t: Thrower, shots: Array, target: Vector3) -> void:
	for p in shots:
		var flat := Vector2(target.x - p.origin.x, target.z - p.origin.z).length()
		p.data["stop_at"] = clampf(flat, FLY_MIN, FLY_MAX) if flat > 0.1 else FLY_DEFAULT


# ---------------------------------------------------------------- flight

func on_tick(p: Projectile, dt: float) -> void:
	if p.data.get("orbit", false):
		_orbit(p, dt)
	elif p.data.get("back", false):
		_return(p, dt)
	elif p.data.get("hover", false):
		_hover(p, dt)
	else:
		var gone := Vector2(p.global_position.x - p.origin.x, p.global_position.z - p.origin.z).length()
		if gone >= float(p.data.get("stop_at", FLY_DEFAULT)):
			_begin_hover(p)


## A wall or the floor stops the outward flight too: the chakram hangs where it hit.
func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("orbit", false) or p.data.get("back", false) or p.data.get("hover", false):
		p._exclude.append(res.rid)     # the way home and the guard orbit slip through scenery
		return true
	_begin_hover(p)
	return true


func _begin_hover(p: Projectile) -> void:
	p.data["hover"] = true
	p.data["hover_t"] = 0.0
	p.data["next"] = HOVER_EVERY
	p.vel = Vector3.ZERO
	Fx.sparks(p.global_position, color, 8, 3.0)
	Audio.play("whirr", p.global_position, -4.0)


func _hover(p: Projectile, dt: float) -> void:
	p.vel = Vector3.ZERO
	var t: float = float(p.data["hover_t"]) + dt
	p.data["hover_t"] = t
	if t >= float(p.data["next"]) and float(p.data["next"]) <= HOVER_TIME + 0.001:
		p.data["next"] = float(p.data["next"]) + HOVER_EVERY
		_pulse(p)
	if t >= HOVER_TIME:
		p.data["back"] = true
		p.data["back_t"] = 0.0


## Every robot inside the ring takes a hit (the engine sweep only hits what it flies through).
func _pulse(p: Projectile) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	var at := p.global_position
	Fx.burst(at, color, HOVER_RADIUS, 0.25)
	for r in lvl.robots():
		if not is_instance_valid(r) or r.dead:
			continue
		var c := Projectile.chest(r)
		if c.distance_to(at) > HOVER_RADIUS * maxf(1.0, r.scale_factor):
			continue
		if not p.hit_robots.has(r):
			p.hit_robots.append(r)      # the way home does not hit it a second time
		var flat := Vector3(at.x - r.global_position.x, 0.0, at.z - r.global_position.z)
		var dir := flat.normalized() if flat.length() > 0.05 else Vector3.UP
		_cut(p, r, c, dir, damage * p.damage_mult, HOVER_PULL)


func _cut(p: Projectile, r: Robot, at: Vector3, dir: Vector3, dmg: float, kb: float) -> void:
	var h := {"pos": at, "dir": dir, "normal": -dir, "damage": dmg, "knockback": 0.0 if r.is_projectile else kb,
		"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": p,
		"killed": false, "sharp": true, "weapon": id}     # enemy bolts are cut, never pulled or pushed
	if not r.is_projectile:
		Skills.add(id, "hits")      # the engine only counts the first touch; pulses and orbits are hits too
	r.take_hit(h)
	Game.note("hits")
	if p.element != null and not p.data.get("child", false):
		p.element.on_hit(p, h)


func _return(p: Projectile, dt: float) -> void:
	var to: Vector3 = p.player_eye() - p.global_position
	if to.length() < CATCH_DIST:
		Fx.sparks(p.global_position, color, 4, 2.0)
		Audio.play("click", p.global_position, -6.0)
		p.finish()
		return
	var back_t: float = float(p.data["back_t"]) + dt
	p.data["back_t"] = back_t
	p.vel = to.normalized() * minf(RETURN_SPEED, 6.0 + back_t * 40.0)


# ---------------------------------------------------------------- skill

const NEAR_EVERY := 6           # physics frames (0.1 s): orbiters look robots up this often (BRIEF performance rule)
var _near_ms := -1000           # physics frame of the last look-up; scratch shared by every orbiter
var _near: Array = []


## The ring shows the Surge: kills toward the next Lotus Ring.
func skill_progress() -> float:
	return (Skills.count(id, "kills") % RING_EVERY) / float(RING_EVERY)


func on_any_kill(_r: Robot, by: String) -> void:
	if by != id:
		return
	var n := Skills.count(id, "kills")
	if Skills.every(n, GUARD_EVERY):
		_circle("guard")
	if Skills.every(n, RING_EVERY):
		_circle("ring")


func _time_of(kind: String) -> float:
	var t := RING_TIME if kind == "ring" else GUARD_TIME
	return t * (2.0 if Skills.has_mastery(id) else 1.0)


## "guard": 2 chakrams opposite each other at 1.8 m. "ring": 2 spokes x 3 chakrams at 1.8 / 3.6 / 5.4 m.
## Orbiters are launched once and moved every tick. A second one of the same kind while it runs
## only renews its time.
func _circle(kind: String) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.thrower == null:
		return
	var renewed := false
	for n in lvl.get_tree().get_nodes_in_group("projectiles"):
		var pr := n as Projectile
		if pr != null and pr.def == self and pr.data.get("orbit", false) and pr.data.get("kind", "") == kind:
			pr.data["orbit_t"] = 0.0
			pr.data["orbit_len"] = _time_of(kind)
			renewed = true
	if renewed:
		return
	var slots: Array = []     # [phase, radius]
	if kind == "guard":
		slots = [[0.0, ORBIT_RADIUS], [PI, ORBIT_RADIUS]]
	else:
		for spoke in 2:
			for rad in RING_RADII:
				slots.append([spoke * PI, rad])
	for s in slots:
		var o := lvl.thrower.launch(self, lvl.player_eye(), Vector3.ZERO)
		o.hit_radius = 0.0
		o.data["orbit"] = true
		o.data["kind"] = kind
		o.data["orbit_t"] = 0.0
		o.data["orbit_len"] = _time_of(kind)
		o.data["phase"] = float(s[0])
		o.data["rad"] = float(s[1])
		o.data["next"] = {}
		o.data["child"] = true
		o.data["skill"] = true
		for mi in o.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	Fx.popup(lvl.player_eye() + Vector3.UP * 0.8, "LOTUS RING" if kind == "ring" else "LOTUS GUARD", SKILL_GLOW)
	Audio.play("charge", lvl.player_eye(), -4.0)


## Robots near the player, listed every 0.1 s for all orbiters (the reach test below uses live positions).
func _near_robots(lvl: Level, centre: Vector3) -> Array:
	var now := Engine.get_physics_frames()
	if now - _near_ms >= NEAR_EVERY or now < _near_ms:
		_near_ms = now
		_near = lvl.robots_near(centre, RING_RADII[2] + ORBIT_TOUCH + 3.0)
	return _near


func _orbit(p: Projectile, dt: float) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		p.finish()
		return
	p.age = 0.0                     # the orbit lives by its own clock, not the def lifetime
	var t: float = float(p.data["orbit_t"]) + dt
	p.data["orbit_t"] = t
	if t >= float(p.data["orbit_len"]):
		Fx.sparks(p.global_position, SKILL_GLOW, 8, 3.0)
		p.finish()
		return
	var centre := lvl.player_feet() + Vector3.UP * ORBIT_HEIGHT
	var turn := RING_TURN if p.data["kind"] == "ring" else ORBIT_TURN
	var a: float = float(p.data["phase"]) + t * TAU / turn
	var pos := centre + Vector3(cos(a), 0.0, sin(a)) * float(p.data["rad"])
	p.global_position = pos
	p.vel = Vector3.ZERO
	var next: Dictionary = p.data["next"]
	for r in _near_robots(lvl, centre):
		if not is_instance_valid(r) or r.dead:
			continue
		var off: Vector3 = r.global_position - pos
		var reach: float = ORBIT_TOUCH * maxf(1.0, r.scale_factor)
		if Vector2(off.x, off.z).length() > reach or absf(Projectile.chest(r).y - pos.y) > 1.3 * maxf(1.0, r.scale_factor):
			continue
		var rid: int = r.get_instance_id()
		if t < float(next.get(rid, 0.0)):
			continue
		next[rid] = t + ORBIT_EVERY
		var away := Vector3(r.global_position.x - centre.x, 0.0, r.global_position.z - centre.z)
		_cut(p, r, Projectile.chest(r), away.normalized() if away.length() > 0.05 else Vector3.FORWARD, ORBIT_DAMAGE * p.damage_mult, knockback)


# ---------------------------------------------------------------- mastery "Lotus"

func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"projectile_speed": 1.2, "jump": 2.0}, LOTUS_COLOR)


## ONE flat lotus (12 m across, see-through) under the player's feet, built once and moved every frame.
func mastery_tick(lvl: Level, dt: float) -> void:
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	var flower := lvl.shots_root.get_node_or_null("LotusFlower") as Node3D
	if flower == null:
		flower = _build_flower()
		lvl.shots_root.add_child(flower)
	flower.global_position = lvl.player_feet() + Vector3.UP * 0.05
	flower.rotation.y += dt * 0.4
	flower.scale = Vector3.ONE * (LOTUS_RADIUS * Skills.mult("area_size") / LOTUS_BASE_RADIUS)


## The flower hides itself while "Weapon Mastery" is off (mastery_tick then stops moving it).
class LotusFlower extends Node3D:
	func _process(_dt: float) -> void:
		visible = Skills.has_mastery("chakram")


## A see-through material for the flower (alpha LOTUS_ALPHA); made once per flower, never per frame.
func _flower_mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, LOTUS_ALPHA)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.6
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _build_flower() -> Node3D:
	var f := LotusFlower.new()
	f.name = "LotusFlower"
	var pink := _flower_mat(Color("f58ac0"))
	var white := _flower_mat(Color("fff4f8"))
	for i in 6:     # six flat petals, tips reaching 3 m (the node is scaled up to LOTUS_RADIUS)
		var a := i * PI / 3.0
		var petal := Mk.sphere(1.0, Color("f58ac0"), Vector3(sin(a), 0.0, cos(a)) * 1.9, 10, 0.4, 0.6)
		petal.scale = Vector3(0.45, 0.02, 1.1)
		petal.rotation_degrees.y = rad_to_deg(a)
		petal.material_override = pink if i % 2 == 0 else white
		petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(petal)
	var disc := Mk.cyl(0.9, 0.04, LOTUS_COLOR, Vector3(0, 0.02, 0), Vector3.ZERO, -1.0, 16, 0.5, 0.6)
	disc.material_override = _flower_mat(LOTUS_COLOR)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(disc)
	var heart := Mk.glowing(Mk.cyl(0.4, 0.06, Color("f2b33d"), Vector3(0, 0.05, 0), Vector3.ZERO, -1.0, 12), Color("ffd34d"), 1.5)
	heart.material_override = _flower_mat(Color("ffd34d"), 1.5)
	heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(heart)
	f.set_meta("booms", [])
	return f


## A robot scrapped on the flower explodes: 6 m x area_size, 1.2x damage x area_damage to everyone else. Chains are allowed,
## at most 4 explosions a second.
func on_mastery_kill(r: Robot, _by: String) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or r == null or not is_instance_valid(r) or r.is_projectile:
		return
	var flower := lvl.shots_root.get_node_or_null("LotusFlower") as Node3D
	if flower == null:
		return
	var off := r.global_position - flower.global_position
	var radius: float = LOTUS_RADIUS * Skills.mult("area_size")
	if Vector2(off.x, off.z).length() > radius:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var booms: Array = flower.get_meta("booms")
	while booms.size() > 0 and now - float(booms[0]) > 1.0:
		booms.remove_at(0)
	if booms.size() >= LOTUS_BOOMS_PER_SEC:
		return
	booms.append(now)
	var at := r.global_position + Vector3.UP * 0.5
	Fx.burst(at, LOTUS_COLOR, minf(radius, 8.0), 0.4)
	Fx.sparks(at, LOTUS_COLOR, 16, 6.0)
	Audio.play("explode", at, -4.0)
	for o in lvl.robots_near(at, radius):
		if o == r or not is_instance_valid(o) or o.dead:
			continue
		var d := o.global_position + Vector3.UP - at
		o.take_hit({"pos": o.global_position + Vector3.UP, "dir": d.normalized(), "normal": -d.normalized(),
			"damage": damage * LOTUS_BOOM_DAMAGE * Skills.mult("area_damage"), "knockback": 2.0, "weakspot": false, "armor": 1.0,
			"part": null, "robot": o, "projectile": null, "killed": false, "sharp": false, "weapon": id})
