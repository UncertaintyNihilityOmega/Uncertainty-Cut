extends Robot
## Mender. A hovering repair drone with a big glowing lens and a green cross on
## its flanks. It never attacks: it floats 4 m behind the nearest other robot of
## its station (the far side from the player) and every 2.5 s patches up the most
## damaged robot within 8 m for 1.5 hp, shown by a green beam. Pop the lens (the
## weak spot) first, or finish a hurt robot before the next beam lands.
## The body sits ~1 m above the node origin; the origin hovers above the floor.

const BODY_Y := 1.0         # body centre above the origin (metres, unscaled)
const FOLLOW_DIST := 4.0    # how far behind its charge it floats
const HEAL_EVERY := 2.5     # seconds between two repairs (not an attack: ATTACK_RATE does not apply)
const HEAL_AMOUNT := 1.5    # hp restored per repair
const HEAL_RANGE := 8.0     # metres to the patient
const BEAM_TIME := 0.3      # seconds the green beam stays
const CLIMB := 1.5          # m/s up or down to its hover height
const TERRAIN_CLIMB := 4.0  # m/s when the ground rises under it
const KEEP_AWAY := 3.0      # it drifts off when the player is closer than this

var _floor_y := INF         # y of the floor under it (sampled)
var _ground_t := 0.0
var _cd := 1.0              # seconds until the next repair
var _beam: MeshInstance3D
var _beam_t := 0.0
var _beam_to: Robot = null
var _lens: MeshInstance3D
var _fan: Node3D
var _fan_speed := 0.0


func _init() -> void:
	id = "mender"
	display_name = "Mender"
	description = "Hovering repair drone that heals other robots every few seconds. Shoot its glowing lens first."
	min_level = 23
	threat = 1.5
	max_hp = 2.5
	speed = 2.2
	mass = 0.6
	flying = true
	hover_height = 1.5     # body at about 2.5 m over the floor
	attack_range = HEAL_RANGE
	attack_windup = 0.3
	attack_cooldown = HEAL_EVERY
	accent = Color("9fd36a")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	# round body with a teal belt
	part(Mk.sphere(0.3, shell, Vector3(0, BODY_Y, 0), 14, 0.0, 0.6, 0.2))
	part(Mk.torus(0.27, 0.35, teal, Vector3(0, BODY_Y - 0.02, 0), Vector3.ZERO, 0.0, 0.5, 0.4))
	# the lens (weak spot): a glowing disc in a ring on the front
	_lens = part(Mk.cyl(0.14, 0.1, accent, Vector3(0, BODY_Y + 0.02, -0.29), Vector3(90, 0, 0), -1.0, 12, 2.2), null, true)
	_lens.name = "Lens"
	part(Mk.torus(0.14, 0.2, joint, Vector3(0, BODY_Y + 0.02, -0.27), Vector3(90, 0, 0), 0.0, 0.5, 0.6))
	# green repair crosses on both flanks
	for side in [-1.0, 1.0]:
		part(Mk.box(Vector3(0.03, 0.2, 0.07), accent, Vector3(side * 0.3, BODY_Y + 0.02, 0.05), Vector3.ZERO, 1.6))
		part(Mk.box(Vector3(0.03, 0.07, 0.2), accent, Vector3(side * 0.3, BODY_Y + 0.02, 0.05), Vector3.ZERO, 1.6))
	# halo ring held over the body on three spokes, with a spinning fan inside
	part(Mk.torus(0.4, 0.46, joint, Vector3(0, BODY_Y + 0.42, 0), Vector3.ZERO, 0.0, 0.5, 0.6))
	for i in 3:
		var yaw := 120.0 * i
		var dir := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
		part(Mk.box(Vector3(0.04, 0.04, 0.3), joint, dir * 0.25 + Vector3(0, BODY_Y + 0.3, 0), Vector3(-25, yaw, 0), 0.0, 0.5, 0.6))
	_fan = limb("fan", Vector3(0, BODY_Y + 0.42, 0))
	part(Mk.box(Vector3(0.7, 0.012, 0.07), teal, Vector3.ZERO, Vector3.ZERO, 0.0, 0.4, 0.3), _fan)
	part(Mk.box(Vector3(0.07, 0.012, 0.7), teal, Vector3.ZERO, Vector3.ZERO, 0.0, 0.4, 0.3), _fan)
	# two dangling repair arms with clamps
	for side in [-1.0, 1.0]:
		var tool := limb("tool_l" if side < 0.0 else "tool_r", Vector3(side * 0.18, BODY_Y - 0.28, -0.08))
		part(Mk.cyl(0.018, 0.26, joint, Vector3(0, -0.13, 0), Vector3.ZERO, -1.0, 6), tool)
		part(Mk.box(Vector3(0.09, 0.06, 0.07), rust, Vector3(0, -0.28, 0)), tool)
	# tail antenna with a beacon
	part(Mk.cyl(0.012, 0.3, joint, Vector3(0, BODY_Y + 0.12, 0.38), Vector3(60, 0, 0), -1.0, 6))
	part(Mk.sphere(0.04, accent, Vector3(0, BODY_Y + 0.25, 0.53), 8, 2.0))
	# the repair beam (not a part: it cannot be hit and never becomes scrap)
	_beam = Mk.box(Vector3(1, 1, 1), accent, Vector3.ZERO, Vector3.ZERO, 3.5)
	_beam.top_level = true
	_beam.visible = false
	add_child(_beam)


func think(dt: float) -> Vector3:
	var feet := level.player_feet()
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
	if global_position.y < _floor_y:  # a fallen (frozen) mender rests on the floor
		global_position.y = _floor_y
		vel.y = maxf(vel.y, 0.0)
	var sm := speed_mult()
	_spin(dt, sm)
	_draw_beam(dt)
	if sm <= 0.0:
		return Vector3.ZERO  # frozen / shocked: no steering, no repairs, the base class lets it drop
	face(feet, dt, 3.0)
	_rise(dt, sm)
	_cd = maxf(_cd - dt * sm, 0.0)
	if _cd <= 0.0:
		var patient := _patient()
		if patient != null:
			_heal(patient)
	return _steer(sm, feet)


## Floats behind its charge, away from the player; with nobody to tend it keeps its distance.
func _steer(sm: float, feet: Vector3) -> Vector3:
	var ally := _nearest_ally()
	var want: Vector3
	if ally != null:
		var away := ally.global_position - feet
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else Vector3.BACK.rotated(Vector3.UP, rotation.y)
		want = ally.global_position + away * FOLLOW_DIST
	else:
		var out := global_position - feet
		out.y = 0.0
		out = out.normalized() if out.length() > 0.1 else Vector3.BACK
		want = feet + out * 7.0
	var to := want - global_position
	to.y = 0.0
	var dist := to.length()
	var move := Vector3.ZERO
	if dist > 0.4:
		move = to / dist * speed * clampf(dist / 1.5, 0.0, 1.0) * sm
		state = "walk"
	else:
		state = "idle"
	# never hover right over the player
	var from_player := global_position - feet
	from_player.y = 0.0
	if from_player.length() < KEEP_AWAY:
		move += from_player.normalized() * speed * sm
	return move


## Nearest other robot of its own station (others than menders first).
func _nearest_ally() -> Robot:
	var best: Robot = null
	var best_d := INF
	var best_mender: Robot = null
	var best_md := INF
	var pool: Array = []
	if station != null and is_instance_valid(station):
		pool = station.robots
	else:
		pool = level.robots()
	for o in pool:
		if o == self or not is_instance_valid(o) or o.dead or o.is_projectile or not o.counts_as_kill:
			continue
		var d: float = o.global_position.distance_to(global_position)
		if o.id == "mender":
			if d < best_md:
				best_md = d
				best_mender = o
		elif d < best_d:
			best_d = d
			best = o
	return best if best != null else best_mender


## The most damaged robot in reach (not bosses, bolts or itself).
func _patient() -> Robot:
	var best: Robot = null
	var worst := 0.05
	for o in level.robots():
		if o == self or o.dead or o.is_projectile or o.boss or not o.counts_as_kill:
			continue
		if o.global_position.distance_to(global_position) > HEAL_RANGE:
			continue
		var missing: float = o.max_hp - o.hp
		if missing > worst:
			worst = missing
			best = o
	return best


func _heal(o: Robot) -> void:
	_cd = HEAL_EVERY
	var gain := minf(HEAL_AMOUNT, o.max_hp - o.hp)
	o.hp += gain
	_beam_to = o
	_beam_t = BEAM_TIME
	Audio.play("heal", global_position, -2.0)
	var chest := o.global_position + Vector3.UP * 1.0 * o.scale_factor
	Fx.sparks(chest, accent, 8, 2.5)
	Fx.popup(chest + Vector3.UP * 0.5, "+%.1f" % gain, accent)


func _draw_beam(dt: float) -> void:
	if not is_instance_valid(_beam):
		return
	if _beam_t > 0.0:
		_beam_t -= dt
	if _beam_t <= 0.0 or _beam_to == null or not is_instance_valid(_beam_to) or _beam_to.dead:
		_beam.visible = false
		return
	var a := _lens.global_position
	var b := _beam_to.global_position + Vector3.UP * 1.0 * _beam_to.scale_factor
	var dir := b - a
	var len := dir.length()
	if len < 0.05:
		_beam.visible = false
		return
	dir /= len
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var w := 0.1 * clampf(_beam_t / BEAM_TIME + 0.3, 0.3, 1.0)
	_beam.global_transform = Transform3D(Basis.looking_at(dir, up).scaled(Vector3(w, w, len)), (a + b) * 0.5)
	_beam.visible = true


func _rise(dt: float, sm: float) -> void:
	var want := _floor_y + hover_height + sin(age * 2.0) * 0.25
	var rate := CLIMB
	# rising ground: climb quickly so it never cuts through a hill
	if global_position.y < _floor_y + hover_height * 0.6:
		rate = maxf(rate, TERRAIN_CLIMB)
	global_position.y = move_toward(global_position.y, want, rate * dt * sm)


## Height of the ground under it: the terrain in the Open World, a ray in Islands. INF over the void.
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
	_fan_speed = move_toward(_fan_speed, 28.0 * sm, 90.0 * dt)
	if is_instance_valid(_fan):
		_fan.rotation.y += _fan_speed * dt
	# the lens glows brighter just before a repair
	if _cd < 0.5 and sm > 0.0 and fmod(age, 0.2) < 0.1:
		_lens.material_overlay = Mk.glow(Color(accent.r, accent.g, accent.b, 0.5), 2.0)
	elif _flash_t <= 0.0:
		_lens.material_overlay = _status_overlay()


func on_death(_how: String) -> void:
	if is_instance_valid(_beam):
		_beam.visible = false
	Fx.burst(global_position + Vector3.UP * BODY_Y, accent, 1.0, 0.3)
