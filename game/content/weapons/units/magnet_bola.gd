extends WeaponDef
## Magnet Bola: two brass magnets on a reed cord. It wraps the robot it hits,
## holds it still for a moment and drags every robot nearby in toward it, so
## the crowd ends up in one tight bunch for the area weapons to finish.

const PULL_RADIUS := 5.0      # metres from the robot that was hit
const PULL_SPEED := 6.0       # peak speed of the tug; closer robots get less, so they stop beside it
const ROOT_SECONDS := 2.0
const BOSS_ROOT_SECONDS := 1.0
const REGROW_SECONDS := 1.5   # the cord has to slacken before the same robot can be rooted again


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


func on_hit(p: Projectile, h: Dictionary) -> void:
	var lvl: Level = Game.level
	var src: Robot = h.robot
	if lvl == null or not is_instance_valid(src) or src.dead:
		return
	# pin: once, then the cord needs a moment to slacken so a fast thrower cannot lock a robot forever
	if src.age >= float(src.get_meta("bola_root_ready", -1.0)):
		var secs: float = BOSS_ROOT_SECONDS if src.boss else ROOT_SECONDS
		src.add_status("root", secs)
		src.set_meta("bola_root_ready", src.age + secs + REGROW_SECONDS)
	# gather: every robot in range is dragged toward the one that was hit
	var centre: Vector3 = src.global_position
	for r in lvl.robots_near(centre, PULL_RADIUS):
		if r == src or not is_instance_valid(r) or r.dead or r.boss:
			continue
		var to: Vector3 = centre - r.global_position
		to.y = 0.0
		var dist: float = to.length()
		if dist < 0.9:
			continue
		# knockback friction is 5 m/s^2, so v = sqrt(2 * 5 * d) coasts exactly d metres: stop beside the pinned robot
		var v: float = minf(PULL_SPEED, sqrt(10.0 * (dist - 0.8)))
		r.vel += to.normalized() * v / r.mass * p.damage_mult
		r.vel.y += 0.4
	Audio.play("hit_metal", centre, -2.0)
	Fx.burst(centre + Vector3.UP, color, PULL_RADIUS * 0.5, 0.25)
