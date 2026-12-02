extends WeaponDef
## Gear Saw: a toothed brass disc that spins through a robot and then swings
## round to the nearest other robot, up to three times, before it drops. Throw
## it into the middle of a crowd and let it do the walking.

const RICOCHET_RANGE := 8.0   # metres from the saw to the next robot it may chase
const OVERCLOCK_AT := 10      # ricochets between robots that charge the next saw
const MASTERY_AT := 6         # Mastery "Gearhead": Overclock after only 6 ricochets
## Surge "Full Throttle": every 20 kills, 20 s of +30% attack speed.
const THROTTLE_EVERY := 20
const THROTTLE_SECS := 20.0
const THROTTLE_MULTS := {"attack_speed": 1.3}
const THROTTLE_COLOR := Color("f2b33d")
const BIG_SCALE := 1.5        # size of the overclocked saw
const BIG_PIERCE := 6         # robots it passes after the first (6 ricochets instead of 3)
const SKILL_GLOW := Color("a46bff")


func _init() -> void:
	id = "gearsaw"
	display_name = "Gear Saw"
	description = "A toothed brass disc that spins through a robot, then swings round to the nearest one still standing, up to three times."
	effects = ["Ricochet hunt: after each robot it swings to the nearest one within %d m" % RICOCHET_RANGE]
	unlock_level = 13
	category = "disc"
	speed = 34.0
	gravity = 0.5
	damage = 1.6
	knockback = 2.0
	cooldown = 0.45
	stick = false
	pierce = 3
	bounces = 1
	bounce_keep = 0.7
	spin = 26.0
	spin_axis = Vector3.UP
	align_to_velocity = true
	hit_radius = 0.22
	color = Color("f2b33d")
	trail_color = Color(1.0, 0.85, 0.4, 0.6)
	sound_throw = "whirr"
	sound_hit = "saw_spin"
	skill_name = "Overclock + Full Throttle"
	skill_text = "After 10 ricochets: the next saw is 1.5x bigger and swings on to 6 robots. Every 20 kills: 20 s of Full Throttle, +30% attack speed."
	mastery_kills = 200
	mastery_name = "Gearhead"
	mastery_text = "+10% projectile damage and speed; Overclock after 6 ricochets."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var brass := Color("f2b33d")
	var dark := Color("b57f1d")
	var iron := Color("6d7a73")
	# flat brass disc, 0.4 m across, lying flat so it spins around Y
	root.add_child(Mk.cyl(0.2, 0.035, brass, Vector3.ZERO, Vector3.ZERO, -1.0, 24, 0.0, 0.35, 0.85))
	# eight teeth around the rim, each a little diamond block turned 45 degrees
	for i in 8:
		var a: float = i * TAU / 8.0
		var pos := Vector3(sin(a) * 0.215, 0.0, -cos(a) * 0.215)
		root.add_child(Mk.box(Vector3(0.07, 0.03, 0.07), dark, pos, Vector3(0, rad_to_deg(-a) + 45.0, 0), 0.0, 0.4, 0.8))
	# hub: an iron boss with a sun-amber ring around it
	root.add_child(Mk.cyl(0.055, 0.07, iron, Vector3.ZERO, Vector3.ZERO, -1.0, 10, 0.0, 0.4, 0.8))
	root.add_child(Mk.torus(0.05, 0.1, Color("ffb13b"), Vector3(0, 0.02, 0), Vector3.ZERO, 0.25, 0.4, 0.6))
	return root


func on_hit(p: Projectile, h: Dictionary) -> void:
	if h.robot == null or h.robot.is_projectile:
		return   # enemy bolts are never chased and never count
	if p.pierce_left <= 0:
		return  # the last cut: the saw drops where it is
	var next: Robot = _next_target(p, h)
	if next == null:
		p.pierce_left = 0  # nobody left to chase: drop here
		return
	var speed_now: float = maxf(p.vel.length(), 1.0)
	p.vel = (Projectile.chest(next) - p.global_position).normalized() * speed_now
	p.data["ricochets"] = int(p.data.get("ricochets", 0)) + 1
	if not p.data.get("overclock", false):
		Skills.add(id, "bounces")   # the overclocked saw itself does not count
	Fx.sparks(h.pos, color, 8, 4.0)
	Audio.play("hit_metal", h.pos, -6.0)


## The nearest living robot the saw has not cut yet, within range.
func _next_target(p: Projectile, h: Dictionary) -> Robot:
	var lvl: Level = Game.level
	if lvl == null:
		return null
	var from: Vector3 = p.global_position
	var best: Robot = null
	var best_d: float = RICOCHET_RANGE
	for r in lvl.robots():
		if not is_instance_valid(r) or r.dead or r.is_projectile or r == h.robot or p.hit_robots.has(r):
			continue
		var d: float = r.global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = r
	return best


# ---------------------------------------------------------------- skill

## Purple ring: full when the next saw is the overclocked one, else the Surge (kills toward Full Throttle).
func skill_progress() -> float:
	if Skills.count(id, "bounces") >= _at():
		return 1.0
	return (Skills.count(id, "kills") % THROTTLE_EVERY) / float(THROTTLE_EVERY)


func _at() -> int:
	return MASTERY_AT if Skills.has_mastery(id) else OVERCLOCK_AT


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"projectile_speed": 1.1, "projectile_damage": 1.1}, THROTTLE_COLOR)


## The engine counts "kills" before this runs; every 20th one starts Full Throttle.
func on_any_kill(r: Robot, by: String) -> void:
	if by == id and Skills.every(Skills.count(id, "kills"), THROTTLE_EVERY):
		Skills.add_buff("Full Throttle", THROTTLE_SECS, THROTTLE_MULTS, THROTTLE_COLOR)
		if is_instance_valid(r):
			Fx.burst(r.global_position + Vector3.UP, THROTTLE_COLOR, 1.6, 0.4)
		Audio.play("charge", r.global_position if is_instance_valid(r) else Vector3.ZERO, -4.0)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if Skills.count(id, "bounces") < _at():
		return
	Skills.put(id, "bounces", 0)
	for p in shots:
		p.data["overclock"] = true
		p.data["skill"] = true
		p.pierce_left = BIG_PIERCE
		p.hit_radius = hit_radius * BIG_SCALE
		# the engine re-aims the visual root every tick, so the parts are scaled one by one
		var kids: Array[Node] = p.visual.get_children()
		for i in kids.size():
			var part := kids[i] as Node3D
			part.scale *= BIG_SCALE
			part.position *= BIG_SCALE
			if part is MeshInstance3D and i >= 1 and i <= 8:   # the eight teeth
				(part as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.5)
		Fx.sparks(p.global_position, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)
