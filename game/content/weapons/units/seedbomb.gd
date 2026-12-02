extends WeaponDef
## Seed Bomb: a fat seed pod with a glowing fuse sprout. Lobbed in an arc, it
## bursts on the first thing it touches (robot, floor or wall) and the blast
## catches everything standing close. Built for crowds, weak against one target.

const BLAST_RADIUS := 2.6     # metres, under the 3.5 m cap
const BLAST_DAMAGE := 2.4     # to every robot in range, the one hit directly included
const BLAST_KNOCKBACK := 8.0
const BLAST_COLOR := Color("9fd36a")
## Pollen splash (always): every burst leaves a yellow-green floor disc that hurts robots standing in it.
const SPLASH_RADIUS := 3.0
const SPLASH_SMALL := 2.0     # the small bombs of the Brood
const SPLASH_TIME := 3.0
const SPLASH_EVERY := 0.5
const SPLASH_FRAC := 0.25     # of BLAST_DAMAGE per tick (0.6 for 6 ticks; the direct hit alone is only 0.6)
const SPLASH_COLOR := Color(0.78, 0.9, 0.22, 0.35)
## Skill "Brood": every 5th bomb sheds two small bombs 0.35 s after it leaves the hand.
const BROOD_EVERY := 5
const BROOD_AT := 0.35
const BROOD_ANGLE := 25.0
const BROOD_SIZE := 0.6
const SKILL_GLOW := Color("a46bff")
## Surge "Bloom Season": every 15 kills, 20 s in which new splashes last 6 s and slow robots inside.
const BLOOM_EVERY := 15
const BLOOM_SECS := 20.0
const BLOOM_TIME := 6.0
const BLOOM_COLOR := Color("e9f27a")
## Mastery "Gardener": Brood sheds 4 small bombs (2 each side).
const BROOD_ANGLES := [20.0, 35.0]


func _init() -> void:
	id = "seedbomb"
	display_name = "Seed Bomb"
	description = "A fat seed pod with a glowing fuse sprout. It bursts the moment it lands and blasts every robot standing close together."
	effects = ["Bursts on landing: %.1f damage to every robot within %.1f m" % [BLAST_DAMAGE, BLAST_RADIUS], "Blast knockback %d" % BLAST_KNOCKBACK]
	unlock_level = 8
	category = "explosive"
	speed = 22.0
	gravity = 13.0
	damage = 0.6                # direct hit; the blast adds up to 2.4 (single target 4.0 dps)
	knockback = 3.0
	cooldown = 0.75
	lifetime = 3.0
	stick = false
	spin = 6.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.0            # a ray: a 0.2 m sphere grazed the floor ~1.5 m short on a flat arc
	color = Color("9fd36a")
	trail_color = Color(0.7, 1.0, 0.45, 0.55)
	sound_throw = "throw_heavy"
	skill_name = "Brood + Bloom Season"
	skill_text = "Every 5th attack: 2 small bombs. Every 15 kills: 20 s of Bloom Season, pollen splashes last 6 s and slow robots."
	mastery_kills = 200
	mastery_name = "Gardener"
	mastery_text = "A pollen aura, Brood sheds 4 bombs, +10% damage to splash areas."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var husk := Color("6f8f3a")
	var gold := Color("f2b33d")
	# the pod itself: a plump green seed with a darker husk band round the middle
	root.add_child(Mk.sphere(0.15, color, Vector3(0, 0, -0.04), 14, 0.0, 0.6))
	root.add_child(Mk.torus(0.135, 0.17, husk, Vector3(0, 0, -0.04), Vector3(90, 0, 0), 0.0, 0.7))
	# two husk ribs crossing over the pod
	root.add_child(Mk.box(Vector3(0.03, 0.34, 0.03), husk, Vector3(0, 0, -0.04), Vector3.ZERO, 0.0, 0.7))
	root.add_child(Mk.box(Vector3(0.34, 0.03, 0.03), husk, Vector3(0, 0, -0.04), Vector3.ZERO, 0.0, 0.7))
	# brass collar and the fuse sprout out the back
	root.add_child(Mk.cyl(0.06, 0.05, gold, Vector3(0, 0, 0.12), Vector3(90, 0, 0), -1.0, 10, 0.0, 0.3, 0.8))
	root.add_child(Mk.cyl(0.012, 0.16, Color("5b7a4a"), Vector3(0, 0, 0.22), Vector3(90, 0, 0), -1.0, 6))
	# two sprout leaves
	root.add_child(Mk.prism(Vector3(0.07, 0.1, 0.012), Color("7ee06a"), Vector3(0.04, 0.0, 0.26), Vector3(90, 0, -60), 0.0, 0.6))
	root.add_child(Mk.prism(Vector3(0.07, 0.1, 0.012), Color("7ee06a"), Vector3(-0.04, 0.0, 0.26), Vector3(90, 0, 60), 0.0, 0.6))
	# glowing fuse bud
	root.add_child(Mk.glowing(Mk.sphere(0.035, Color("ffb13b"), Vector3(0, 0, 0.32)), Color(1.0, 0.75, 0.25), 2.5))
	return root


## The engine steps gravity before moving, so a lobbed throw lands g*dt*t/2 low
## (~0.4 m short on a flat arc). This small lift puts the pod on the aimed point.
func on_throw(_p: Projectile) -> void:
	pass  # the Thrower now compensates the gravity step (Organizer, REQUESTS 2026-11-28)


func on_hit(p: Projectile, h: Dictionary) -> void:
	_burst(p, h.pos)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	_burst(p, Vector3(res.position) + Vector3(res.normal) * 0.1)
	return true


func on_expire(p: Projectile) -> void:
	_burst(p, p.global_position)


## One blast per pod, whichever of the three endings comes first. It goes off at the
## impact point (the pod itself still sits at the start of this tick's move).
## The robot hit directly is caught by the blast too.
func _burst(p: Projectile, at: Vector3) -> void:
	if p.data.get("burst", false):
		return
	p.data["burst"] = true
	var small: bool = p.data.get("small", false)
	var size := BROOD_SIZE if small else 1.0
	Fx.source_weapon = id
	Fx.explode(at, BLAST_RADIUS * size, BLAST_DAMAGE * p.damage_mult, BLAST_KNOCKBACK * size, BLAST_COLOR)
	Fx.source_weapon = ""
	Fx.sparks(at, BLAST_COLOR, 5, 4.0)
	Audio.play("wood_break", at, -3.0)
	_splash(at, SPLASH_SMALL if small else SPLASH_RADIUS, BLAST_DAMAGE * p.damage_mult * SPLASH_FRAC)
	if p.data.get("brood", false) and not p.data.get("brooded", false):
		_brood(p, at, Vector3.UP * 3.0, 6.0)   # burst before 0.35 s: the pods come out of the blast
	p.finish()


# ---------------------------------------------------------------- splash

## The pollen disc on the floor under a burst: robots standing in it take a little damage every 0.5 s.
func _splash(at: Vector3, radius: float, tick_damage: float) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	var floor_y := at.y
	var space := lvl.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 4.0, 1)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		floor_y = float(hit.position.y)
	var sp := Splash.new()
	sp.radius = radius * Skills.mult("area_size")   # engine keys: area_size, area_damage, splash_duration
	sp.bloom = Skills.has_buff("Bloom Season")
	sp.life = (BLOOM_TIME if sp.bloom else SPLASH_TIME) * Skills.mult("splash_duration")
	sp.every = SPLASH_EVERY
	sp.tick_damage = tick_damage * Skills.mult("area_damage")
	sp.weapon_id = id
	sp.tint = SPLASH_COLOR
	lvl.shots_root.add_child(sp)
	sp.global_position = Vector3(at.x, floor_y + 0.04, at.z)


class Splash extends Node3D:
	var radius := 3.0
	var life := 3.0
	var bloom := false
	var every := 0.5
	var tick_damage := 0.6
	var weapon_id := ""
	var tint := Color(0.78, 0.9, 0.22, 0.35)
	var _t := 0.0
	var _next := 0.5
	var _mat: StandardMaterial3D

	func _ready() -> void:
		add_to_group("seed_splash")
		_next = every
		var disc := CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.02
		disc.radial_segments = 36
		disc.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = disc
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_color = tint
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	func _process(dt: float) -> void:
		_t += dt
		# full for two seconds, then it fades out
		_mat.albedo_color = Color(tint, tint.a * clampf((life - _t) / 1.0, 0.0, 1.0))
		while _t >= _next and _next <= life:
			_next += every
			_tick()
		if _t >= life:
			queue_free()

	func _tick() -> void:
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl):
			return
		for r in lvl.robots():
			if not is_instance_valid(r) or r.dead:
				continue
			var off: Vector3 = r.global_position - global_position
			if Vector2(off.x, off.z).length() > radius or absf(off.y) > 2.0:
				continue
			# splashes do not stack: a robot takes pollen at most once per tick time, however many
			# discs overlap (4 bombs a cooldown apart would otherwise add 4.8 dps on a rooted robot)
			if bloom and not r.is_projectile:
				r.add_status("slow", 1.0, {"factor": 0.7})   # Bloom Season: refreshed every tick
			if r.age < float(r.get_meta("seed_splash_ready", -1.0)):
				continue
			r.set_meta("seed_splash_ready", r.age + every * 0.9)
			Fx.sparks(r.global_position + Vector3.UP * 0.3, tint, 3, 1.5)
			r.take_hit({"pos": r.global_position + Vector3.UP, "dir": Vector3.UP, "normal": Vector3.UP,
				"damage": tick_damage, "knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null,
				"robot": r, "projectile": null, "killed": false, "sharp": false, "weapon": weapon_id})


# ---------------------------------------------------------------- skill

## Purple ring (BRIEF "Ring"): the Surge (kills toward Bloom Season); full when the next bomb is the 5th (Brood).
func skill_progress() -> float:
	if Skills.count(id, "throws") % BROOD_EVERY == BROOD_EVERY - 1:
		return 1.0
	return (Skills.count(id, "kills") % BLOOM_EVERY) / float(BLOOM_EVERY)


## Surge: every 15 kills by this item (its splashes count).
func on_any_kill(_r: Robot, by: String) -> void:
	if by == id and Skills.every(Skills.count(id, "kills"), BLOOM_EVERY):
		Skills.add_buff("Bloom Season", BLOOM_SECS, {}, BLOOM_COLOR)
		Audio.play("charge", Game.level.player.global_position, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"aura_damage": 0.3, "aura_radius": 2.5, "aura_every": 2.0, "area_damage": 1.1}, BLOOM_COLOR)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if not Skills.every(Skills.count(id, "throws"), BROOD_EVERY):
		return
	for p in shots:
		p.data["brood"] = true
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	if shots.size() > 0:
		Audio.play("charge", shots[0].global_position, -4.0)


func on_tick(p: Projectile, _dt: float) -> void:
	if p.data.get("brood", false) and not p.data.get("brooded", false) and p.age >= BROOD_AT:
		_brood(p, p.global_position, p.vel, Vector2(p.vel.x, p.vel.z).length())


## Two small bombs leave the main one at +-25 degrees from where the player faces now,
## keeping its speed and its fall.
func _brood(p: Projectile, from: Vector3, vel: Vector3, flat_speed: float) -> void:
	p.data["brooded"] = true
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.thrower == null:
		return
	var fwd: Vector3 = lvl.thrower.facing()
	var angles: Array = BROOD_ANGLES if Skills.has_mastery(id) else [BROOD_ANGLE]
	for ang in angles:
		for side in [-1.0, 1.0]:
			var dir := fwd.rotated(Vector3.UP, deg_to_rad(float(ang) * side))
			var b := lvl.thrower.launch(self, from, dir * flat_speed + Vector3.UP * vel.y)
			b.damage_mult = p.damage_mult * BROOD_SIZE
			b.data["small"] = true
			b.data["child"] = true
			b.data["skill"] = true
			_shrink(b.visual, BROOD_SIZE)
	Fx.sparks(from, SKILL_GLOW, 8, 3.0)
	Audio.play("click", from, -4.0)


## Scales the parts of an item's mesh (the visual root itself is reset every tick by align_to_velocity).
static func _shrink(visual: Node3D, f: float) -> void:
	for ch in visual.get_children():
		if ch is Node3D:
			(ch as Node3D).position *= f
			(ch as Node3D).scale *= f
