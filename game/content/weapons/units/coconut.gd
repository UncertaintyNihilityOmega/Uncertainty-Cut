extends WeaponDef
## Cannon Coconut: a brass-banded coconut lobbed in a heavy arc. It cracks on the first
## robot or floor it touches and the milk splashes: everything within 3 m is slowed and
## shoved back. Built to break up a rush and clear space, not for single targets.
## Skills v0.6:
##   Rhythm  "Bounce": every 3rd attack bounces twice more, each bounce a small splash
##   Surge   "Coconut Milk": every 15 kills, 20 s of +20% damage and a milk splash that slows 60%
##   Mastery "Palm Shade": +10% miss chance, +10% knockback and +2 bounces for bouncing weapons for good, and Bounce comes every 2nd attack

const SPLASH_RADIUS := 3.0    # metres, under the 3.5 m cap
const SPLASH_PUSH := 8.0      # knockback of the splash (robots shoved away from the crack)
const SLOW_FACTOR := 0.7      # 30% slower ...
const SLOW_TIME := 3.0        # ... for 3 s
## Skill "Bounce": every 3rd coconut bounces twice more before it cracks; each bounce is a small splash.
const BOUNCE_EVERY := 3
const BOUNCES := 2            # contacts that only bounce; the next one cracks
const SMALL := 0.5            # a bounce splash: 50% of the push and of the damage
const SMALL_RADIUS := 2.0
const REBOUND_BACK := 2.0     # off a robot the coconut hops back and up
const REBOUND_UP := 6.0
const SKILL_GLOW := Color("a46bff")
const MILK := Color("f4f1e6")
const MASTERY_BOUNCE_EVERY := 2   # Bounce every 2nd coconut once mastered
# surge: Coconut Milk
const MILK_EVERY := 15            # kills
const MILK_SECS := 20.0
const MILK_MULTS := {"damage": 1.2}
const MILK_COLOR := Color("f5f0e1")
const MILK_SLOW_FACTOR := 0.4     # 60% slower while Coconut Milk is up (still SLOW_TIME)
# mastery: Palm Shade
# "bounces" is an engine sum key (only weapons that already bounce, e.g. the gear saw); knockback adds on the base
const PALM_MULTS := {"miss_physical": 0.1, "miss_projectile": 0.1, "bounces": 2, "knockback": 1.1}


func _init() -> void:
	id = "coconut"
	display_name = "Cannon Coconut"
	description = "A brass-banded coconut lobbed in a heavy arc. It cracks on landing and the splash slows and shoves back every robot around."
	effects = ["Cracks on the first contact: robots within %.0f m slowed 30%% for %.0f s and pushed back" % [SPLASH_RADIUS, SLOW_TIME]]
	unlock_level = 36
	category = "blunt"
	speed = 25.0
	gravity = 12.0
	damage = 2.9                # single target 3.6 dps; the splash is crowd control, no damage
	knockback = 10.0
	cooldown = 0.8
	lifetime = 4.0
	stick = false
	spin = 10.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.0            # lobbed rule: a ray, so it cracks where it touches
	color = Color("7a4a2b")
	trail_color = Color(0.95, 0.9, 0.75, 0.55)
	sound_throw = "throw_heavy"
	sound_hit = "thud_heavy"
	skill_name = "Bounce + Coconut Milk"
	skill_text = "Every 3rd attack: the coconut bounces twice more, each bounce a small splash. Every 15 kills: 20 s of Coconut Milk, +20% damage and the splash slows 60%."
	mastery_kills = 200
	mastery_name = "Palm Shade"
	mastery_text = "+10% miss chance and knockback, +2 bounces; every 2nd coconut bounces."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var husk := Color("7a4a2b")
	var gold := Color("f2b33d")
	var dark := Color("2e1c10")
	root.add_child(Mk.sphere(0.17, husk, Vector3.ZERO, 14, 0.0, 0.85))
	# two brass bands round the belly
	root.add_child(Mk.torus(0.145, 0.19, gold, Vector3(0, 0, -0.07), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	root.add_child(Mk.torus(0.145, 0.19, gold, Vector3(0, 0, 0.07), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	# the three dark "eyes" of the nut on the front
	root.add_child(Mk.sphere(0.03, dark, Vector3(0.0, 0.05, -0.165), 8))
	root.add_child(Mk.sphere(0.03, dark, Vector3(0.045, -0.03, -0.165), 8))
	root.add_child(Mk.sphere(0.03, dark, Vector3(-0.045, -0.03, -0.165), 8))
	# fibre tufts at the back
	root.add_child(Mk.cone(0.05, 0.13, Color("a9784a"), Vector3(0.03, 0.0, 0.2), Vector3(90, 0, 0), 6))
	root.add_child(Mk.cone(0.04, 0.11, Color("a9784a"), Vector3(-0.04, 0.03, 0.2), Vector3(90, 0, 20), 6))
	return root


# ---------------------------------------------------------------- contacts

func on_hit(p: Projectile, h: Dictionary) -> void:
	var hr = h.get("robot", null)
	if hr != null and is_instance_valid(hr) and hr.is_projectile:
		return      # an enemy bolt is cut, no splash (BRIEF)
	var done := _contact(p, h.pos, hr)
	if done:
		p.finish()
	else:
		# the engine is about to drop the coconut; on the next tick it hops back up instead
		var flat := Vector3(h.dir.x, 0.0, h.dir.z)
		flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
		p.data["rebound"] = -flat * REBOUND_BACK + Vector3.UP * REBOUND_UP
		p.data["age0"] = p.age


func on_tick(p: Projectile, _dt: float) -> void:
	if p.data.has("rebound"):
		p.spent = false
		p.gravity = gravity
		p.vel = p.data["rebound"]
		p.age = float(p.data["age0"])
		p.data.erase("rebound")


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	var normal: Vector3 = res.normal
	if _contact(p, Vector3(res.position) + normal * 0.1, null):
		p.finish()
		return true
	p.vel = p.vel.bounce(normal) * 0.55
	if normal.y > 0.5 and p.vel.y < 4.0:
		p.vel.y = 4.0
	return true


func on_expire(p: Projectile) -> void:
	_contact(p, p.global_position, null)


## One contact. Returns true when the coconut cracks (the caller finishes it), false when it bounces on.
func _contact(p: Projectile, at: Vector3, direct) -> bool:
	if p.data.get("cracked", false):
		return true
	var n := int(p.data.get("contacts", 0)) + 1
	p.data["contacts"] = n
	if p.data.get("bouncy", false) and n <= BOUNCES:
		_splash(at, SMALL_RADIUS, SPLASH_PUSH * SMALL, damage * SMALL * p.damage_mult, direct)
		return false
	p.data["cracked"] = true
	_splash(at, SPLASH_RADIUS, SPLASH_PUSH, 0.0, direct)
	return true


## The milk: a ring on the floor, every robot in range slowed, all but the one hit directly shoved.
func _splash(at: Vector3, radius: float, push: float, dmg: float, direct) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	var slow_factor: float = MILK_SLOW_FACTOR if Skills.has_buff("Coconut Milk") else SLOW_FACTOR
	radius *= Skills.mult("area_size")
	dmg *= Skills.mult("area_damage")
	push *= Skills.mult("knockback")
	var floor_y := at.y
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 4.0, 1)
	var hit := lvl.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		floor_y = float(hit.position.y)
	var ring := Ring.new()
	ring.radius = radius
	lvl.shots_root.add_child(ring)
	ring.global_position = Vector3(at.x, floor_y + 0.05, at.z)
	Fx.sparks(at, MILK, 8, 4.0)
	Audio.play("splash", at, -2.0)
	for r in lvl.robots():
		if not is_instance_valid(r) or r.dead or r.is_projectile:
			continue      # enemy bolts are never slowed or shoved
		var off: Vector3 = r.global_position - at
		if Vector2(off.x, off.z).length() > radius * maxf(1.0, r.scale_factor) or absf(r.global_position.y - floor_y) > 2.5:
			continue
		r.add_status("slow", SLOW_TIME, {"factor": slow_factor})
		if r == direct:
			continue
		var dir := Vector3(off.x, 0.0, off.z)
		dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
		r.vel += dir * push / r.mass + Vector3.UP * push * 0.25 / r.mass
		# bounce splashes hurt a little, but never twice in the same instant on one robot
		if dmg > 0.0 and r.age >= float(r.get_meta("coconut_splash_ready", -1.0)):
			r.set_meta("coconut_splash_ready", r.age + 0.2)
			r.take_hit({"pos": r.global_position + Vector3.UP, "dir": dir, "normal": -dir, "damage": dmg,
				"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r,
				"projectile": null, "killed": false, "sharp": false, "weapon": id})


## A milk-white disc that opens up to the splash radius and fades.
class Ring extends Node3D:
	var radius := 3.0
	var _t := 0.0
	var _mat: StandardMaterial3D
	var _mesh: MeshInstance3D

	func _ready() -> void:
		add_to_group("coconut_splash")
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 0.02
		disc.radial_segments = 32
		disc.rings = 1
		_mesh = MeshInstance3D.new()
		_mesh.mesh = disc
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_color = Color(0.96, 0.95, 0.88, 0.6)
		_mesh.material_override = _mat
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mesh)

	func _process(dt: float) -> void:
		_t += dt
		var k := clampf(_t / 0.35, 0.0, 1.0)
		var s := radius * (0.2 + 0.8 * k)
		_mesh.scale = Vector3(s, 1.0, s)
		_mat.albedo_color = Color(0.96, 0.95, 0.88, 0.6 * (1.0 - clampf((_t - 0.1) / 0.5, 0.0, 1.0)))
		if _t > 0.65:
			queue_free()


# ---------------------------------------------------------------- skill

func _cycle() -> int:
	return MASTERY_BOUNCE_EVERY if Skills.has_mastery(id) else BOUNCE_EVERY


## Purple ring: the Surge (kills toward Coconut Milk); full instead when the next coconut is a Bounce.
func skill_progress() -> float:
	var c: int = _cycle()
	if Skills.count(id, "throws") % c == c - 1:
		return 1.0
	return (Skills.count(id, "kills") % MILK_EVERY) / float(MILK_EVERY)


## Surge: every 15 kills (the coconut's own, splash victims included).
func on_any_kill(r: Robot, by: String) -> void:
	if by != id or not Skills.every(Skills.count(id, "kills"), MILK_EVERY):
		return
	Skills.add_buff("Coconut Milk", MILK_SECS, MILK_MULTS, MILK_COLOR)
	Fx.sparks(r.global_position + Vector3.UP, MILK_COLOR, 12, 4.0)
	Audio.play("splash", r.global_position, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, PALM_MULTS, MILK_COLOR)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if not Skills.every(Skills.count(id, "throws"), _cycle()):
		return
	for p in shots:
		p.data["bouncy"] = true
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	if shots.size() > 0:
		Audio.play("charge", shots[0].global_position, -4.0)
