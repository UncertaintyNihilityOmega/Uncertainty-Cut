extends Robot
## Pollen Drone. A four-rotor crop duster that hovers over the station, drifts
## side to side while closing in, then telegraphs (rotors scream, body flashes)
## and dives at the player. The glowing pollen tank underneath is the weak spot.
## The body sits ~1 m above the node origin; the origin hovers above the floor.

const CLIMB := 1.2         # m/s up or down to its hover height (was 3; user: drones rose too fast, 2026-11-29)
const DIVE_UP := 1.0       # m a dive may rise above where it started
const CHASE_CLIMB := 3.0   # m/s when climbing toward a player in the air (PLAN 2.7)
const TERRAIN_CLIMB := 4.0 # m/s when the ground rises under it (PLAN 2.6)
const STANDOFF := 3.0     # horizontal distance at which it starts to dive
const DIVE_TIME := 0.4    # seconds from windup end to impact
const BODY_Y := 1.0       # body centre above the origin (metres, unscaled)

var _floor_y := INF       # y of the floor where it spawned (set on first think)
var _ground_t := 0.0       # seconds to the next ground sample
var _t := 0.0             # timer inside windup / dive
var _cd := 1.2            # seconds until it may wind up again
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _rotor_speed := 0.0
var _puff := 0.0
var _rotors: Array[Node3D] = []


func _init() -> void:
	id = "drone"
	display_name = "Pollen Drone"
	description = "Hovering crop duster that dives at you. Shoot the glowing pollen tank under its belly."
	min_level = 3
	threat = 1.2
	max_hp = 2.0
	speed = 2.6      # was 1.3: drones drifted around instead of coming to attack (user 2026-12-02)
	mass = 0.6
	flying = true
	hover_height = 2.0
	attack_range = STANDOFF
	attack_windup = 0.8
	attack_cooldown = 2.2
	accent = Color("ffd34d")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	# disc body with a teal rim and a little solar roof
	part(Mk.cyl(0.34, 0.14, shell, Vector3(0, BODY_Y, 0), Vector3.ZERO, -1.0, 16, 0.0, 0.6, 0.2))
	part(Mk.torus(0.31, 0.37, teal, Vector3(0, BODY_Y - 0.02, 0), Vector3.ZERO, 0.0, 0.5, 0.4))
	part(Mk.box(Vector3(0.36, 0.03, 0.36), Color("2d5d8a"), Vector3(0, BODY_Y + 0.09, 0), Vector3.ZERO, 0.2, 0.2, 0.6))
	# two little antenna eyes on the front
	for side in [-1.0, 1.0]:
		part(Mk.cyl(0.012, 0.2, joint, Vector3(side * 0.1, BODY_Y + 0.1, -0.28), Vector3(-25, 0, 0), -1.0, 6))
		part(Mk.sphere(0.04, accent, Vector3(side * 0.1, BODY_Y + 0.2, -0.33), 8, 2.0))
	# four arms, each ending in a motor and a spinning rotor pivot
	for i in 4:
		var yaw := 45.0 + 90.0 * i
		var dir := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
		part(Mk.box(Vector3(0.05, 0.04, 0.5), joint, dir * 0.45 + Vector3(0, BODY_Y + 0.02, 0), Vector3(0, yaw, 0), 0.0, 0.5, 0.6))
		part(Mk.cyl(0.06, 0.09, rust, dir * 0.7 + Vector3(0, BODY_Y + 0.04, 0), Vector3.ZERO, -1.0, 8))
		var rotor := limb("rotor_%d" % i, dir * 0.7 + Vector3(0, BODY_Y + 0.1, 0))
		part(Mk.box(Vector3(0.5, 0.012, 0.06), teal, Vector3.ZERO, Vector3.ZERO, 0.0, 0.4, 0.3), rotor)
		part(Mk.box(Vector3(0.06, 0.012, 0.5), teal, Vector3.ZERO, Vector3.ZERO, 0.0, 0.4, 0.3), rotor)
		_rotors.append(rotor)
	# pollen tank underneath (weak spot) with a neck and a spray nozzle
	part(Mk.cyl(0.07, 0.1, joint, Vector3(0, BODY_Y - 0.12, 0), Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6))
	part(Mk.sphere(0.2, accent, Vector3(0, BODY_Y - 0.3, 0), 12, 1.6), null, true)
	part(Mk.cyl(0.03, 0.1, joint, Vector3(0, BODY_Y - 0.54, 0), Vector3.ZERO, -1.0, 6))


func think(dt: float) -> Vector3:
	var feet := level.player_feet()
	# the floor under the drone now, not where it spawned (v0.5: drones sank into Open World hills)
	_ground_t -= dt
	if _floor_y == INF or _ground_t <= 0.0:
		_ground_t = 0.2
		var g := _ground_y()
		if g != INF:
			_floor_y = g
		elif _floor_y == INF:
			_floor_y = global_position.y
		if global_position.y < _floor_y + 0.3:
			global_position.y = _floor_y + 0.3   # never inside a slope
	if global_position.y < _floor_y:  # a fallen (frozen) drone rests on the floor
		global_position.y = _floor_y
		vel.y = maxf(vel.y, 0.0)
	var sm := speed_mult()
	_spin(dt, sm)
	if sm <= 0.0:
		return Vector3.ZERO  # frozen / shocked: no steering, the base class lets it drop
	face(feet, dt)
	var to := feet - global_position
	to.y = 0.0
	var d := to.length()
	var dir := to / maxf(d, 0.001)
	var drift := dir.cross(Vector3.UP) * cos(age * 1.7) * 0.35 * sm
	_cd = maxf(_cd - dt * sm, 0.0)
	_puff -= dt
	if _puff <= 0.0 and state != "dive":
		_puff = 0.7
		Fx.sparks(global_position + Vector3.UP * (BODY_Y - 0.4) * scale_factor, accent, 2, 1.0)
	match state:
		"windup":
			_rise(dt, sm)
			_t += dt * sm
			telegraph(clampf(_t / attack_windup, 0.0, 1.0))
			if _t >= attack_windup:
				state = "dive"
				_t = 0.0
				_from = global_position
				_to = level.player_eye() - Vector3.UP * BODY_Y * scale_factor
				# the dive may climb at most DIVE_UP (user: drones shot up at a flying player)
				_to.y = minf(_to.y, _from.y + DIVE_UP)
				Audio.play("hiss", global_position)
			return Vector3.ZERO
		"dive":
			_t += dt * sm
			var k := clampf(_t / DIVE_TIME, 0.0, 1.0)
			global_position = _from.lerp(_to, k * k)
			if k >= 1.0:
				_impact()
			return Vector3.ZERO
		"recover":
			_rise(dt, sm)
			if _cd <= 0.0:
				state = "hover"
			if d < 2.0:
				return -dir * 1.5 * sm + drift * 0.5
			return drift * 0.5
	# hover: close in while drifting sideways, dive once near enough
	state = "hover"
	_rise(dt, sm)
	if d > STANDOFF:
		return dir * speed * sm + drift
	if _cd > 0.0:
		return -dir * 0.6 * sm + drift   # wait close by for the next dive (it used to fly off and circle)
	state = "windup"
	_t = 0.0
	Audio.play("charge", global_position)
	return Vector3.ZERO


func _rise(dt: float, sm: float) -> void:
	var want := _floor_y + hover_height + sin(age * 2.0) * 0.4
	var rate := CLIMB
	# a player up in the air: climb toward them, to about 1 m below their feet (v0.5: drones flew for real)
	var feet := level.player_feet()
	var chase := feet.y - 1.0 - BODY_Y * scale_factor
	if chase > want:
		want = chase
		rate = CHASE_CLIMB
	# rising ground: climb quickly so the drone never cuts through a hill
	if global_position.y < _floor_y + hover_height * 0.6:
		rate = maxf(rate, TERRAIN_CLIMB)
	global_position.y = move_toward(global_position.y, want, rate * dt * sm)


## Height of the ground under the drone: the terrain in the Open World, a ray in Islands. INF over the void.
func _ground_y() -> float:
	if level is OpenWorld:
		var wg: WorldGen = (level as OpenWorld).wg
		return maxf(wg.height_at(global_position.x, global_position.z), WorldGen.SEA)
	if not is_inside_tree():
		return INF
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.0, global_position + Vector3.DOWN * 30.0, 1)
	var hit := space.intersect_ray(q)
	return INF if hit.is_empty() else float(hit.position.y)


func _spin(dt: float, sm: float) -> void:
	var target := 0.0
	if sm > 0.0:
		target = 30.0 + (45.0 * clampf(_t / attack_windup, 0.0, 1.0) if state == "windup" else 0.0)
	_rotor_speed = move_toward(_rotor_speed, target, 90.0 * dt)
	for i in _rotors.size():
		_rotors[i].rotation.y += _rotor_speed * dt * (1.0 if i % 2 == 0 else -1.0)


func _impact() -> void:
	# the dive is aimed where the player was: a sidestep or a jump during it dodges the hit
	var body := global_position + Vector3.UP * BODY_Y * scale_factor
	if body.distance_to(level.player_eye()) < 1.3:
		level.hurt_player(damage, self)
		Fx.sparks(level.player_eye(), accent, 12, 5.0)
	else:
		Fx.sparks(body, accent, 6, 3.0)
	Audio.play("metal_heavy", global_position, -4.0)
	state = "recover"
	_cd = attack_cooldown
	set_overlay(_status_overlay())


## A solid hit during the windup or the dive knocks the attack off.
func on_hit(_h: Dictionary) -> void:
	if state == "windup" or state == "dive":
		state = "recover"
		_cd = 1.6
		_t = 0.0


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * BODY_Y, accent, 1.2, 0.35)
