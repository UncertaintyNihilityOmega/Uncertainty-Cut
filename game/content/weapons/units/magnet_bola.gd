extends WeaponDef
## Magnet Bola: two brass magnets on a reed cord. It wraps the robot it hits,
## holds it still for a moment and drags every robot nearby in toward it, so
## the crowd ends up in one tight bunch for the area weapons to finish.

const PULL_RADIUS := 5.0      # metres from the robot that was hit
const PULL_SPEED := 6.0       # peak speed of the tug; closer robots get less, so they stop beside it
const ROOT_SECONDS := 2.0
const BOSS_ROOT_SECONDS := 1.0
const REGROW_SECONDS := 1.5   # the cord has to slacken before the same robot can be rooted again
# skill: Overcharge (3 robots scrapped with any item charge the next bola)
const CHARGE_NEEDED := 3
const OVER_SPEED := 1.6       # x flight speed
const OVER_LIFE := 2.0        # x lifetime (the age runs at half speed on the shot itself: the def is shared)
const OVER_POWER := 3.0       # x damage
const OVER_RADIUS := 15.0     # pull radius (3x)
const OVER_PULL := 9.0        # strongest tug in m/s (3x of 6 would be 18, capped)
const SKILL_GLOW := Color("a46bff")


func _init() -> void:
	id = "magnet_bola"
	display_name = "Magnet Bola"
	description = "Two brass magnets on a cord. They pin the robot they hit and drag its friends in close, setting up a perfect blast."
	effects = ["Pins the robot it hits for %d s (bosses %d s)" % [int(ROOT_SECONDS), int(BOSS_ROOT_SECONDS)], "Gather: pulls every robot within %d m toward it" % int(PULL_RADIUS), "Pin cannot be repeated on the same robot for %.1f s" % REGROW_SECONDS]
	unlock_level = 29
	category = "special"
	sharp = 0
	speed = 30.0
	gravity = 6.0
	damage = 2.2                # single target 3.7 dps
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
	skill_name = "Overcharge"
	skill_text = "Every 3 robots scrapped with any item charge the bola: the next one flies faster and twice as long, hits for triple damage and drags in robots from three times as far."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var brass := color
	var red := Color("d9534a")
	# two magnets at the ends of the cord (the root spins around Y, so the cord sweeps round)
	for s in [-1.0, 1.0]:
		root.add_child(Mk.sphere(0.075, brass, Vector3(s * 0.28, 0, 0), 12, 0.0, 0.3, 0.85))
		# a red cap on each magnet
		root.add_child(Mk.cyl(0.05, 0.03, red, Vector3(s * 0.34, 0, 0), Vector3(0, 0, 90), -1.0, 10, 0.0, 0.5, 0.2))
	# the cord: a thin glowing bar between them, plus a knot in the middle
	root.add_child(Mk.glowing(Mk.box(Vector3(0.5, 0.012, 0.012), Color("ffe6a0")), Color(1.0, 0.9, 0.6), 1.5))
	root.add_child(Mk.torus(0.016, 0.04, Color("5b7a4a"), Vector3.ZERO, Vector3(0, 0, 90), 0.0, 0.8))
	return root


# ---------------------------------------------------------------- skill

func skill_progress() -> float:
	return minf(1.0, Skills.count(id, "charge") / float(CHARGE_NEEDED))


## Every robot scrapped by anything counts while the bola is in a slot.
func on_any_kill(_r: Robot, _by: String) -> void:
	var n: int = Skills.count(id, "charge")
	if n >= CHARGE_NEEDED:
		return
	Skills.put(id, "charge", n + 1)
	if n + 1 >= CHARGE_NEEDED:
		Audio.play("charge", Vector3.ZERO, -6.0)
		var lvl: Level = Game.level
		if lvl != null and is_instance_valid(lvl) and lvl.player != null:
			Fx.popup(lvl.player_eye() + Vector3.FORWARD * 0.6, "OVERCHARGE", SKILL_GLOW, 44)


## A charged bola: re-aimed at 1.6x speed, 3x damage, the charge is used up.
func on_skill_throw(_t: Thrower, shots: Array, target: Vector3) -> void:
	if Skills.count(id, "charge") < CHARGE_NEEDED:
		return
	Skills.put(id, "charge", 0)
	var tick: float = Engine.time_scale / float(Engine.physics_ticks_per_second)
	for p in shots:
		p.data["over"] = true
		p.data["skill"] = true
		p.damage_mult *= OVER_POWER
		var spd: float = speed * OVER_SPEED * (p.element.speed_mult if p.element else 1.0)
		var to: Vector3 = target - p.global_position
		var tm: float = maxf(to.length() / spd, 0.02)
		var v: Vector3 = to / tm
		v.y += 0.5 * p.gravity * (tm + tick)
		p.vel = v
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
		Fx.sparks(p.global_position, SKILL_GLOW, 12, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)


## A charged bola ages at half speed: twice the lifetime without touching the shared def.
func on_tick(p: Projectile, dt: float) -> void:
	if p.data.get("over", false):
		p.age -= dt * (1.0 - 1.0 / OVER_LIFE)


func on_hit(p: Projectile, h: Dictionary) -> void:
	var lvl: Level = Game.level
	var src: Robot = h.robot
	if lvl == null or not is_instance_valid(src) or src.dead:
		return
	var over: bool = p.data.get("over", false)
	var radius: float = OVER_RADIUS if over else PULL_RADIUS
	var cap: float = OVER_PULL if over else PULL_SPEED
	# the charge's own 3x damage must not triple the tug again (it has its own cap)
	var pull_mult: float = p.damage_mult / OVER_POWER if over else p.damage_mult
	# pin: once, then the cord needs a moment to slacken so a fast thrower cannot lock a robot forever
	if src.age >= float(src.get_meta("bola_root_ready", -1.0)):
		var secs: float = BOSS_ROOT_SECONDS if src.boss else ROOT_SECONDS
		src.add_status("root", secs)
		src.set_meta("bola_root_ready", src.age + secs + REGROW_SECONDS)
	# gather: every robot in range is dragged toward the one that was hit
	var centre: Vector3 = src.global_position
	for r in lvl.robots_near(centre, radius):
		if r == src or not is_instance_valid(r) or r.dead or r.boss:
			continue
		var to: Vector3 = centre - r.global_position
		to.y = 0.0
		var dist: float = to.length()
		if dist < 0.9:
			continue
		# knockback friction is 5 m/s^2, so v = sqrt(2 * 5 * d) coasts exactly d metres: stop beside the pinned robot
		var v: float = minf(cap, sqrt(10.0 * (dist - 0.8)))
		r.vel += to.normalized() * v / r.mass * pull_mult
		r.vel.y += 0.4
	Audio.play("hit_metal", centre, -2.0)
	Fx.burst(centre + Vector3.UP, SKILL_GLOW if over else color, minf(radius, 6.0) * 0.5, 0.25)
