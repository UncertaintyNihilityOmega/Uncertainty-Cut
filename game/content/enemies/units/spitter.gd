extends Robot
## Sprinkler Turret. A stationary lawn-sprinkler head on a tripod. It turns to
## face the player, charges for a moment (the nozzle glows, the sprinkler
## spins up), then lobs a slow glowing seed bolt at the player's eye. The bolt
## is a tiny flying robot: shoot it down before it arrives. Hitting the nozzle
## while it charges throws the shot off. The nozzle is the weak spot.

const BOLT_SPEED := 7.0
const CYCLE := 3.0            # seconds between the starts of two charges
const NOZZLE_Z := -0.56       # nozzle tip in head-pivot space
const HEAD_Y := 1.3

var _head: Node3D
var _spin_arm: Node3D
var _nozzle: MeshInstance3D
var _tank: MeshInstance3D
var _charging := false
var _t := 0.0                 # charge timer
var _cd := 1.4                # seconds until the next charge may start
var _spin := 2.0


func _init() -> void:
	id = "spitter"
	display_name = "Sprinkler Turret"
	description = "Stationary sprinkler that lobs slow seed bolts. Shoot the bolts down, or hit the glowing nozzle."
	min_level = 9
	threat = 1.6
	max_hp = 3.0
	speed = 0.0
	mass = 1.5
	attack_range = 30.0
	attack_windup = 0.9
	attack_cooldown = CYCLE - 0.9
	accent = Color("7ee06a")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	# tripod: three tilted legs with flat feet, a hub and a riser pipe
	for i in 3:
		var a := 60.0 + 120.0 * i
		var out := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		part(Mk.cyl(0.035, 0.95, joint, out * 0.145 + Vector3(0, 0.45, 0), Vector3(-18, a, 0), -1.0, 8, 0.0, 0.5, 0.6))
		part(Mk.cyl(0.09, 0.04, rust, out * 0.3 + Vector3(0, 0.02, 0), Vector3.ZERO, -1.0, 8))
	part(Mk.cyl(0.13, 0.12, teal, Vector3(0, 0.92, 0), Vector3.ZERO, -1.0, 10, 0.0, 0.6, 0.3))
	part(Mk.cyl(0.05, 0.3, joint, Vector3(0, 1.1, 0), Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6))
	part(Mk.torus(0.07, 0.12, rust, Vector3(0, 1.22, 0), Vector3.ZERO, 0.0, 0.7, 0.3))
	# swivelling head: barrel, water tank, counterweight, nozzle
	_head = limb("head", Vector3(0, HEAD_Y, 0))
	part(Mk.cyl(0.1, 0.5, shell, Vector3(0, 0, -0.1), Vector3(90, 0, 0), -1.0, 12, 0.0, 0.6, 0.2), _head)
	part(Mk.torus(0.09, 0.13, teal, Vector3(0, 0, -0.25), Vector3(90, 0, 0), 0.0, 0.5, 0.4), _head)
	_tank = part(Mk.sphere(0.2, teal, Vector3(0, 0.2, 0.06), 12, 0.0, 0.5, 0.3), _head)
	part(Mk.box(Vector3(0.2, 0.14, 0.16), rust, Vector3(0, 0, 0.26), Vector3.ZERO, 0.0, 0.7, 0.3), _head)
	part(Mk.cyl(0.085, 0.14, accent, Vector3(0, 0, NOZZLE_Z + 0.05), Vector3(90, 0, 0), 0.05, 10, 1.4), _head, true).name = "Nozzle"
	_nozzle = _head.get_child(_head.get_child_count() - 1) as MeshInstance3D
	# little spinning sprinkler arm on top of the tank
	_spin_arm = limb("spin", Vector3(0, 0.42, 0.06), _head)
	part(Mk.box(Vector3(0.44, 0.025, 0.04), joint, Vector3.ZERO, Vector3.ZERO, 0.0, 0.5, 0.6), _spin_arm)
	for x in [-0.22, 0.22]:
		part(Mk.sphere(0.04, accent, Vector3(x, 0, 0), 6, 1.2), _spin_arm)


func think(dt: float) -> Vector3:
	var eye := level.player_eye()
	var sm := speed_mult()
	_spin = move_toward(_spin, (12.0 if _charging else 2.5) * sm, 20.0 * dt)
	_spin_arm.rotation.y += _spin * dt
	_head.position.z = move_toward(_head.position.z, 0.0, 0.6 * dt)
	if sm <= 0.0:
		return Vector3.ZERO  # frozen / shocked: no aiming, no charging
	face(eye, dt, 4.0)
	var flat := eye - global_position
	flat.y = 0.0
	var pitch := atan2(eye.y - (global_position.y + HEAD_Y * scale_factor), maxf(flat.length(), 0.5))
	_head.rotation.x = lerpf(_head.rotation.x, clampf(pitch, -0.6, 0.6), clampf(5.0 * dt, 0.0, 1.0))
	if _charging:
		state = "windup"
		_t += dt * sm
		telegraph(clampf(_t / attack_windup, 0.0, 1.0))
		if _t >= attack_windup:
			_fire()
	else:
		state = "idle"
		_cd -= dt * sm
		if _cd <= 0.0 and flat.length() <= attack_range:
			_charging = true
			_t = 0.0
			Audio.play("charge", global_position)
	return Vector3.ZERO


## The nozzle and tank pulse brighter as the shot charges.
func telegraph(progress: float) -> void:
	var k := snappedf(progress, 0.125)
	var pulse := 0.6 + 0.4 * sin(age * 30.0)
	_nozzle.material_overlay = Mk.glow(Color(accent.r, accent.g, accent.b, snappedf(0.2 + 0.6 * k * pulse, 0.1)), 1.0 + 3.0 * k)
	_tank.material_overlay = Mk.glow(Color(accent.r, accent.g, accent.b, 0.35 * k), 1.0)
	_head.position.x = sin(age * 50.0) * 0.012 * k


func _fire() -> void:
	_charging = false
	_t = 0.0
	_cd = attack_cooldown
	state = "idle"
	_head.position.x = 0.0
	_head.position.z = 0.1  # recoil
	set_overlay(_status_overlay())
	var from: Vector3 = _head.global_transform * Vector3(0, 0, NOZZLE_Z - 0.1)
	var bolt := SeedBolt.new()
	bolt.target = level.player_eye()
	bolt.dir = (bolt.target - from).normalized()
	bolt.accent = accent
	level.add_robot(bolt)
	bolt.global_position = from
	bolt.launch()
	Fx.sparks(from, accent, 8, 4.0)
	Audio.play("laser", from, -2.0)


## Hitting the nozzle while it charges knocks the shot off.
func on_hit(h: Dictionary) -> void:
	if _charging and h.get("weakspot", false):
		_charging = false
		_t = 0.0
		_cd = 1.6
		state = "idle"
		_head.position.x = 0.0
		set_overlay(_status_overlay())  # drop the charge glow on nozzle and tank
		Audio.play("power_down", global_position, -4.0)


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * HEAD_Y, accent, 1.0, 0.3)


## The seed bolt: a tiny flying robot that can be shot down. Not part of the
## station, never counts as a kill. Hurts the player on arrival, gone after 6 s.
class SeedBolt extends Robot:
	var dir := Vector3.FORWARD
	var target := Vector3.ZERO
	var _spark := 0.0
	var _last := Vector3.ZERO
	var _has_last := false

	func _init() -> void:
		id = "seed_bolt"
		display_name = "Seed Bolt"
		description = "A slow glowing seed. Shoot it down before it reaches you."
		min_level = 9
		threat = 0.1
		max_hp = 0.5
		speed = 7.0
		mass = 1.0
		flying = true
		counts_as_kill = false
		is_projectile = true   # no debuff slows or freezes it (v0.6 rule)
		accent = Color("7ee06a")

	func build() -> void:
		part(Mk.sphere(0.17, Color("3f8f8a"), Vector3.ZERO, 8, 0.8, 0.4, 0.2))
		part(Mk.sphere(0.1, accent, Vector3.ZERO, 8, 3.0))
		part(Mk.cone(0.09, 0.4, accent, Vector3(0, 0, 0.28), Vector3(90, 0, 0), 6, 1.5))

	func launch() -> void:
		active = true
		if absf(dir.y) < 0.99:
			look_at(global_position + dir, Vector3.UP)

	func think(dt: float) -> Vector3:
		_spark -= dt
		if _spark <= 0.0:
			_spark = 0.12
			Fx.sparks(global_position, accent, 1, 1.0)
		if age > 6.0:
			_vanish()
			return Vector3.ZERO
		if global_position.distance_to(level.player_eye()) < 0.8:
			level.hurt_player(1, self)
			Fx.sparks(global_position, accent, 14, 5.0)
			Audio.play("hiss", global_position)
			_vanish()
			return Vector3.ZERO
		# cover stops the bolt: ray (layer 1) from the last to the new position
		if _has_last:
			var q := PhysicsRayQueryParameters3D.create(_last, global_position, 1)
			var res := get_world_3d().direct_space_state.intersect_ray(q)
			if not res.is_empty():
				Fx.sparks(res.position, accent, 8, 3.0)
				_vanish()
				return Vector3.ZERO
		_last = global_position
		_has_last = true
		return dir * speed * speed_mult()

	func _vanish() -> void:
		dead = true
		active = false
		queue_free()

	func on_death(_how: String) -> void:
		Fx.burst(global_position, accent, 0.5, 0.2)
