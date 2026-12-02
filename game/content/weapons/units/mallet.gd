extends WeaponDef
## Clockwork Mallet: a brass gear-hammer on a reed handle. Slow, tumbling arc
## and a huge shove: built for knocking robots off the edge of the platform.

const SHOVE_RADIUS := 1.2     # robots this close to the impact get a smaller shove
const SHOVE_FORCE := 4.0
## Skill "Overwind": every 4th mallet is big, shoves twice as hard and shakes the floor on its first contact.
const OVERWIND_EVERY := 4
const BIG_SCALE := 1.5
const BASE_RADIUS := 0.18     # hit_radius of a normal mallet (the big one sweeps 1.5x)
const QUAKE_RADIUS := 3.0
const QUAKE_DAMAGE := 1.0
const QUAKE_KNOCKBACK := 6.0
const SKILL_GLOW := Color("a46bff")
## Surge "Mainspring": every 25 hits, 20 s in which every mallet is wound up. Mastery "Tick-Tock": Overwind every 3rd attack.
const SPRING_EVERY := 25
const SPRING_SECS := 20.0
const MASTERY_EVERY := 3
const SPRING_COLOR := Color("f2b33d")


func _init() -> void:
	id = "mallet"
	display_name = "Clockwork Mallet"
	description = "A brass gear-hammer that tumbles through a high arc. Hits so hard that robots fly backward, so aim for the edge of the platform."
	effects = ["Shockwave: robots within %.1f m of the hit are shoved too (force %d)" % [SHOVE_RADIUS, SHOVE_FORCE], "Built for ring-outs: knock robots off the platform edge"]
	unlock_level = 6
	category = "blunt"
	speed = 26.0
	gravity = 11.0
	damage = 2.5
	knockback = 13.0
	cooldown = 0.6
	stick = false
	bounces = 1
	bounce_keep = 0.4
	spin = 14.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = BASE_RADIUS
	color = Color("f2b33d")
	trail_color = Color(1.0, 0.85, 0.45, 0.55)
	sound_throw = "throw_heavy"
	sound_hit = "thud_heavy"
	skill_name = "Overwind + Mainspring"
	skill_text = "Every 4th attack: a wound-up mallet, 50% bigger, double shove, shakes the floor. Every 25 hits: 20 s of Mainspring, every mallet is wound up."
	mastery_kills = 200
	mastery_name = "Tick-Tock"
	mastery_text = "+10% damage, knockback and projectile miss; Overwind every 3rd attack."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var brass := Color("f2b33d")
	var dark := Color("b9801f")
	# gear head: a drum on the X axis ringed with six teeth, with amber caps on the faces
	root.add_child(Mk.cyl(0.1, 0.2, brass, Vector3(0, 0, -0.22), Vector3(0, 0, 90), -1.0, 16, 0.0, 0.3, 0.85))
	for k in 6:
		var a := k * 60.0
		var pos := Vector3(0, 0.115 * cos(deg_to_rad(a)), -0.22 + 0.115 * sin(deg_to_rad(a)))
		root.add_child(Mk.box(Vector3(0.2, 0.045, 0.05), dark, pos, Vector3(a, 0, 0), 0.0, 0.35, 0.8))
	for s in [-1.0, 1.0]:
		root.add_child(Mk.cyl(0.045, 0.012, Color("ffb13b"), Vector3(s * 0.106, 0, -0.22), Vector3(0, 0, 90), -1.0, 10, 0.8))
	# reed handle with a brass pommel ring
	root.add_child(Mk.cyl(0.024, 0.5, Color("5b7a4a"), Vector3(0, 0, 0.0), Vector3(90, 0, 0), -1.0, 8))
	root.add_child(Mk.torus(0.022, 0.045, brass, Vector3(0, 0, 0.26), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	return root


func on_hit(p: Projectile, h: Dictionary) -> void:
	Fx.shake(0.25)
	Fx.sparks(h.pos, color, 8, 4.0)
	var hit_robot: Robot = h.robot
	if hit_robot == null or hit_robot.is_projectile:
		return   # hits on enemy bolts never count and are never shoved
	if Skills.every(Skills.count(id, "hits"), SPRING_EVERY):
		Skills.add_buff("Mainspring", SPRING_SECS, {}, SPRING_COLOR)
		Audio.play("charge", h.pos, -4.0)
	var lvl: Level = Game.level
	if lvl == null:
		return
	# a small shockwave shoves robots standing right next to the one that was hit
	for other in lvl.robots_near(h.pos, SHOVE_RADIUS):
		if other == hit_robot or other.is_projectile:
			continue
		var away: Vector3 = other.global_position - h.pos
		away.y = 0.0
		if away.length() < 0.05:
			away = Vector3(h.dir.x, 0.0, h.dir.z)
		other.vel += away.normalized() * SHOVE_FORCE / other.mass + Vector3.UP * 0.8
	if p.data.get("big", false):
		# the wound-up mallet shoves twice as hard: the engine applied one shove, add the second
		if is_instance_valid(hit_robot) and not hit_robot.dead:
			var kb := float(h.knockback) / hit_robot.mass
			var dir := Vector3(h.dir.x, 0.0, h.dir.z).normalized()
			hit_robot.vel += dir * kb + Vector3.UP * kb * 0.25
		_quake(p, h.pos, hit_robot)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("big", false):
		_quake(p, res.position, null)
	if p.vel.length() > 8.0 and not p.spent:
		Fx.sparks(res.position, color, 4, 2.5)
		Fx.shake(0.08)
	return false


# ---------------------------------------------------------------- skill

## Purple ring (BRIEF "Ring"): the Surge (hits toward Mainspring); full while Mainspring runs and
## when the next mallet is wound up (Overwind).
func skill_progress() -> float:
	var every := _every()
	if Skills.has_buff("Mainspring") or Skills.count(id, "throws") % every == every - 1:
		return 1.0
	return (Skills.count(id, "hits") % SPRING_EVERY) / float(SPRING_EVERY)


func _every() -> int:
	return MASTERY_EVERY if Skills.has_mastery(id) else OVERWIND_EVERY


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"damage": 1.1, "knockback": 1.1, "miss_projectile": 0.1}, SPRING_COLOR)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if not Skills.every(Skills.count(id, "throws"), _every()) and not Skills.has_buff("Mainspring"):
		return
	for p in shots:
		p.data["big"] = true
		p.data["skill"] = true
		_scale_parts(p.visual, BIG_SCALE)
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	if shots.size() > 0:
		Audio.play("charge", shots[0].global_position, -4.0)


## The big mallet's 1.5x hit sphere lives on its own projectile (the def is shared).
func on_tick(p: Projectile, _dt: float) -> void:
	if p.data.get("big", false):
		p.hit_radius = BASE_RADIUS * BIG_SCALE


## Scales the parts of an item's mesh (the visual root itself is reset every tick by align_to_velocity).
static func _scale_parts(visual: Node3D, f: float) -> void:
	for ch in visual.get_children():
		if ch is Node3D:
			(ch as Node3D).position *= f
			(ch as Node3D).scale *= f


## The first floor or robot contact of a wound-up mallet shakes a 3 m ring (the robot it hit is shoved already).
func _quake(p: Projectile, at: Vector3, hit_robot: Robot) -> void:
	if p.data.get("quaked", false):
		return
	p.data["quaked"] = true
	Fx.source_weapon = id
	Fx.explode(at, QUAKE_RADIUS, QUAKE_DAMAGE * p.damage_mult, QUAKE_KNOCKBACK, color, [hit_robot] if hit_robot != null else [])
	Fx.source_weapon = ""
	Fx.shake(0.5)
