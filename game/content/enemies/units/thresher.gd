extends Robot
## Thresher. A low, wide harvester on four wheels with a roller of spinning
## blades at the front (armor 6: straight throws just plink off) and a fuel tank
## on its back (the weak spot). It trundles toward you, stops and revs for
## 1.5 s (blades scream, tank glows, the body shakes), then rushes along the
## line it locked at 4 m/s for 1.5 s. Sidestep the rush, then lob over the
## blades or hit the tank from above. After a rush it sits and steams.

const REV_TIME := 1.5         # seconds of revving before the rush (= attack_windup)
const RUSH_TIME := 1.5
const RUSH_SPEED := 4.0       # m/s
const LOCK_AT := 0.7          # rev progress at which the rush line locks
const START_DIST := 7.0       # it starts revving when the player is this close (flat metres)
const HIT_DIST := 1.5         # flat metres from its centre that the blades reach in a rush
const TANK_Y := 1.12          # fuel tank height (unscaled)

var _mode := "stalk"          # stalk | rev | rush | recover
var _t := 0.0                 # timer inside rev / rush / recover
var _cd := 1.0                # seconds until it may rev again
var _dir := Vector3.FORWARD   # locked rush direction
var _locked := false
var _hit_done := false
var _wheels: Array[Node3D] = []
var _roller: Node3D
var _tank: MeshInstance3D
var _wheel_phase := 0.0
var _roller_speed := 0.0
var _steam := 0.0


func _init() -> void:
	id = "thresher"
	display_name = "Thresher"
	description = "Harvester that revs, then rushes in a straight line. Dodge sideways; the front blades are armoured, so hit the fuel tank on its back."
	min_level = 27
	threat = 2.8
	max_hp = 7.0
	speed = 1.0
	mass = 3.0
	attack_range = START_DIST
	attack_windup = REV_TIME
	attack_cooldown = 2.0      # halved by ATTACK_RATE: about 1 s sitting after a rush
	accent = Color("ff5b2e")   # (package says ff8a3d, which the scout already uses)


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	var steel := Color("8a9aa0")
	# chassis and cab: low and wide
	part(Mk.box(Vector3(1.4, 0.3, 1.7), rust, Vector3(0, 0.55, 0.05), Vector3.ZERO, 0.0, 0.7, 0.3))
	var cab := part(Mk.box(Vector3(1.2, 0.34, 0.9), shell, Vector3(0, 0.85, 0.3), Vector3.ZERO, 0.0, 0.6, 0.2))
	cab.name = "Cab"
	part(Mk.box(Vector3(1.22, 0.07, 0.92), teal, Vector3(0, 1.04, 0.3), Vector3.ZERO, 0.0, 0.5, 0.4))
	# little solar panel on the back and an exhaust pipe
	part(Mk.box(Vector3(0.6, 0.03, 0.4), Color("2d5d8a"), Vector3(0.0, 1.1, 0.7), Vector3(-12, 0, 0), 0.2, 0.2, 0.6))
	part(Mk.cyl(0.05, 0.5, joint, Vector3(0.5, 1.2, 0.55), Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6))
	part(Mk.cyl(0.075, 0.05, rust, Vector3(0.5, 1.47, 0.55), Vector3.ZERO, -1.0, 8))
	# four wheels (they turn while it moves)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var w := limb("wheel", Vector3(sx * 0.82, 0.34, sz * 0.5 + 0.05))
			part(Mk.cyl(0.34, 0.26, Color("3a4a45"), Vector3.ZERO, Vector3(0, 0, 90), -1.0, 12, 0.0, 0.9, 0.1), w)
			part(Mk.box(Vector3(0.3, 0.1, 0.1), steel, Vector3(0, 0, 0), Vector3.ZERO, 0.0, 0.5, 0.7), w)
			_wheels.append(w)
	# the blade roller in front (armor 6): axle, three crossed plates and two side guards
	_roller = limb("roller", Vector3(0, 0.55, -1.0))
	part(Mk.cyl(0.07, 1.6, joint, Vector3.ZERO, Vector3(0, 0, 90), -1.0, 8, 0.0, 0.4, 0.8), _roller, false, 6.0)
	for i in 3:
		part(Mk.box(Vector3(1.5, 0.7, 0.05), steel, Vector3.ZERO, Vector3(60.0 * i, 0, 0), 0.0, 0.4, 0.8), _roller, false, 6.0)
	for side in [-1.0, 1.0]:
		part(Mk.box(Vector3(0.08, 0.5, 0.6), rust, Vector3(side * 0.78, 0.5, -0.78), Vector3.ZERO, 0.0, 0.6, 0.4), null, false, 6.0)
	# headlights: they glow, they are not weak spots
	for side in [-1.0, 1.0]:
		part(Mk.sphere(0.07, accent, Vector3(side * 0.45, 0.88, -0.2), 8, 2.0))
	# the fuel tank on top (weak spot): a lying drum with two straps and a gauge
	_tank = part(Mk.cyl(0.27, 0.8, accent, Vector3(0, TANK_Y, 0.3), Vector3(0, 0, 90), -1.0, 12, 0.9, 0.5, 0.3), null, true)
	_tank.name = "Tank"
	for x in [-0.22, 0.22]:
		part(Mk.cyl(0.285, 0.05, joint, Vector3(x, TANK_Y, 0.3), Vector3(0, 0, 90), -1.0, 12, 0.0, 0.5, 0.6))
	part(Mk.cyl(0.06, 0.06, rust, Vector3(0, TANK_Y + 0.29, 0.3), Vector3.ZERO, -1.0, 8))


func think(dt: float) -> Vector3:
	var feet := level.player_feet()
	var sm := speed_mult()
	var flat := feet - global_position
	flat.y = 0.0
	var d := flat.length()
	_spin_parts(dt, sm)
	if sm <= 0.0:
		return Vector3.ZERO       # frozen / shocked: everything stops, even a rev
	match _mode:
		"rev":
			return _think_rev(dt, sm, feet)
		"rush":
			return _think_rush(dt, sm, feet)
		"recover":
			state = "idle"
			_t += dt * sm
			_steam -= dt
			if _steam <= 0.0:
				_steam = 0.25
				Fx.sparks(global_position + Vector3.UP * 1.3, Color("dfe8e4"), 2, 1.5)
			if _t >= attack_cooldown:
				_mode = "stalk"
				_cd = 0.3
			return Vector3.ZERO
	# stalk: trundle toward the player, rev when close enough with the player at a reachable height
	face(feet, dt, 3.0)
	_cd = maxf(_cd - dt * sm, 0.0)
	if d <= START_DIST and _cd <= 0.0 and absf(feet.y - global_position.y) <= reach_height() + 1.0:
		_mode = "rev"
		_t = 0.0
		_locked = false
		state = "windup"
		Audio.play("saw_spin", global_position, -2.0)
		return Vector3.ZERO
	state = "walk"
	return flat / maxf(d, 0.001) * speed * sm


func _think_rev(dt: float, sm: float, feet: Vector3) -> Vector3:
	_t += dt * sm
	state = "windup"
	var progress := clampf(_t / attack_windup, 0.0, 1.0)
	if not _locked:
		face(feet, dt, 5.0)
		if progress >= LOCK_AT:
			_locked = true
			var to := feet - global_position
			to.y = 0.0
			_dir = to.normalized() if to.length() > 0.1 else -global_transform.basis.z
			Audio.play("hiss", global_position, -4.0)
	telegraph(progress)
	if _t >= attack_windup:
		_mode = "rush"
		_t = 0.0
		_hit_done = false
		body_root.position.x = 0.0
		set_overlay(_status_overlay())
		Audio.play("rumble", global_position, -2.0)
	return Vector3.ZERO


func _think_rush(dt: float, sm: float, feet: Vector3) -> Vector3:
	_t += dt * sm
	state = "rush"
	rotation.y = lerp_angle(rotation.y, atan2(-_dir.x, -_dir.z), clampf(10.0 * dt, 0.0, 1.0))
	# the blades hit once if the player is still in their path (at their height) when they arrive
	if not _hit_done:
		var to := feet - global_position
		var dy := absf(to.y)
		to.y = 0.0
		if to.length() <= HIT_DIST and dy <= reach_height():
			_hit_done = true
			level.hurt_player(damage, self)
			Fx.sparks(feet + Vector3.UP * 0.8, accent, 14, 6.0)
			Audio.play("metal_heavy", global_position)
			_end_rush()
			return Vector3.ZERO
	if _t >= RUSH_TIME:
		_end_rush()
		return Vector3.ZERO
	return _dir * RUSH_SPEED * sm


func _end_rush() -> void:
	_mode = "recover"
	_t = 0.0
	state = "idle"
	set_overlay(_status_overlay())


## Revving: the whole body shakes, the tank and blades glow brighter.
func telegraph(progress: float) -> void:
	super.telegraph(progress)
	body_root.position.x = sin(age * 70.0) * 0.025 * progress
	var k := snappedf(progress, 0.125)
	_tank.material_overlay = Mk.glow(Color(1.0, 0.4, 0.15, snappedf(0.2 + 0.5 * k, 0.1)), 1.0 + 3.0 * k)


func _spin_parts(dt: float, sm: float) -> void:
	var moving := 0.0
	if _mode == "rush":
		moving = RUSH_SPEED
	elif _mode == "stalk" and state == "walk":
		moving = speed
	_wheel_phase += moving * sm * dt / 0.34
	for w in _wheels:
		if is_instance_valid(w):
			w.rotation.x = _wheel_phase
	var want := 6.0
	if _mode == "rev":
		want = 10.0 + 40.0 * clampf(_t / attack_windup, 0.0, 1.0)
	elif _mode == "rush":
		want = 50.0
	_roller_speed = move_toward(_roller_speed, want * sm, 60.0 * dt)
	if is_instance_valid(_roller):
		_roller.rotation.x -= _roller_speed * dt
	if _mode != "rev" and body_root.position.x != 0.0:
		body_root.position.x = 0.0


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * TANK_Y, Color("ff9a3d"), 1.6, 0.4)
	Fx.shake(0.12)
