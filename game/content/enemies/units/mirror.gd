extends Robot
## Glint Sentinel. A mirrored, egg-shaped sentry on a tripod. Its polished shell
## deflects almost everything (25% damage, sparks) and the glowing core inside
## is the only weak spot. Every few seconds the shell swings open, the core
## charges (a thin aim line shows where the shot will go and locks a moment
## before it fires), then a short laser cuts along that line. Sidestep it, break
## the line of fire with cover, or hit the open core, which also knocks the
## shot off. Between shots it creeps closer with the shell shut.

const DEFLECT := 0.25         # share of damage a hit on the shell deals
const OPEN_TIME := 1.5        # seconds the shell stays open per cycle
const OPEN_ANGLE := 72.0      # degrees each shell half swings out
const LOCK_AT := 0.55         # windup progress at which the aim line locks
const LASER_RANGE := 16.0     # beam length (m)
const HIT_RADIUS := 0.7       # m from the beam line that still burns the player
const CORE_Y := 1.15          # core height above the feet (unscaled)
const KEEP_DIST := 9.0        # it creeps closer until this far from the player

var _sh_l: Node3D
var _sh_r: Node3D
var _core: MeshInstance3D
var _beam: MeshInstance3D
var _mode := "closed"         # closed | open
var _open_k := 0.0            # 0 shut .. 1 wide open
var _t := 0.0                 # seconds since the shell started opening
var _cd := 1.2                # seconds until the next opening
var _fired := false
var _locked := false
var _aim := Vector3.FORWARD
var _beam_t := 0.0            # seconds the fired beam stays visible
var _deflect_cd := 0.0
var _step_sign := 1.0


func _init() -> void:
	id = "mirror"
	display_name = "Glint Sentinel"
	description = "Mirror shell shrugs off hits. Wait for it to open, then strike the glowing core (and sidestep the laser)."
	min_level = 20
	threat = 2.2
	max_hp = 4.0
	speed = 1.1
	mass = 1.5
	attack_range = 14.0
	attack_windup = 0.9
	attack_cooldown = 2.5     # halved by ATTACK_RATE: about 1.25 s shut, 1.5 s open
	accent = Color("c8fff0")


func build() -> void:
	var silver := Color("dfeeee")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	# tripod base: three splayed legs, a hub and a collar the egg sits in
	for i in 3:
		var a := 90.0 + 120.0 * i
		var out := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		part(Mk.cyl(0.04, 0.62, joint, out * 0.22 + Vector3(0, 0.3, 0), Vector3(-22, a, 0), -1.0, 8, 0.0, 0.5, 0.6))
		part(Mk.cyl(0.09, 0.04, rust, out * 0.4 + Vector3(0, 0.02, 0), Vector3.ZERO, -1.0, 8))
	part(Mk.cyl(0.14, 0.12, teal, Vector3(0, 0.55, 0), Vector3.ZERO, -1.0, 10, 0.0, 0.6, 0.3))
	part(Mk.torus(0.2, 0.3, rust, Vector3(0, 0.62, 0), Vector3.ZERO, 0.0, 0.7, 0.3))
	# the glowing core, hidden inside the shut shell (weak spot)
	_core = part(Mk.sphere(0.2, accent, Vector3(0, CORE_Y, 0), 12, 2.6), null, true)
	_core.name = "Core"
	# lens ring around the core, glimpsed when the shell is open
	part(Mk.torus(0.2, 0.27, teal, Vector3(0, CORE_Y, -0.1), Vector3(90, 0, 0), 0.0, 0.5, 0.4))
	# the two mirrored shell halves, hinged low on each side so they swing outward
	for side in [-1.0, 1.0]:
		var hinge := limb("shell_l" if side < 0.0 else "shell_r", Vector3(side * 0.46, CORE_Y - 0.5, 0))
		var half := Mk.sphere(0.5, silver, Vector3(-side * 0.26, 0.5, 0), 16, 0.0, 0.06, 1.0)
		half.scale = Vector3(0.55, 1.1, 0.9)
		part(half, hinge)
		var rim := Mk.box(Vector3(0.05, 0.06, 0.5), teal, Vector3(-side * 0.04, 0.5, 0.0), Vector3.ZERO, 0.0, 0.5, 0.4)
		part(rim, hinge)
		if side < 0.0:
			_sh_l = hinge
		else:
			_sh_r = hinge
	# antenna and a little solar fin on top
	part(Mk.cyl(0.015, 0.3, joint, Vector3(0, 1.85, 0.05), Vector3.ZERO, -1.0, 6))
	part(Mk.sphere(0.04, accent, Vector3(0, 2.02, 0.05), 8, 2.0))
	part(Mk.box(Vector3(0.3, 0.03, 0.22), Color("2d5d8a"), Vector3(0, 1.74, 0.2), Vector3(-20, 0, 0), 0.2, 0.2, 0.6))
	# laser beam / aim line (not a part: it cannot be hit and never becomes scrap)
	_beam = Mk.box(Vector3(1, 1, 1), accent, Vector3.ZERO, Vector3.ZERO, 4.0)
	_beam.top_level = true
	_beam.visible = false
	add_child(_beam)


func think(dt: float) -> Vector3:
	var eye := level.player_eye()
	var sm := speed_mult()
	var flat := eye - global_position
	flat.y = 0.0
	var d := flat.length()
	_deflect_cd = maxf(_deflect_cd - dt, 0.0)
	_set_shell(dt)
	_draw_beam(dt)
	if sm <= 0.0:
		if _mode == "open" and not _fired:
			_close(1.0)   # frozen / shocked: the charge is lost
		return Vector3.ZERO
	if _mode == "open":
		return _think_open(dt, sm, eye)
	# shut: creep closer, open when ready, in range and with a clear shot
	face(eye, dt, 3.0)
	_cd -= dt * sm
	state = "idle"
	if _cd <= 0.0 and d <= attack_range and _clear_shot(eye):
		_mode = "open"
		_t = 0.0
		_fired = false
		_locked = false
		state = "windup"
		Audio.play("charge", global_position, -2.0)
		return Vector3.ZERO
	if d > KEEP_DIST:
		state = "walk"
		var s := signf(sin(_walk_phase))
		if s != _step_sign and s != 0.0:
			_step_sign = s
		return flat / maxf(d, 0.001) * speed * sm
	return Vector3.ZERO


func _think_open(dt: float, sm: float, eye: Vector3) -> Vector3:
	_t += dt * sm
	state = "windup"
	var origin := _muzzle()
	if not _locked:
		face(eye, dt, 4.0)
		_aim = (eye - origin).normalized()
		if _t / attack_windup >= LOCK_AT:
			_locked = true
			Audio.play("beep", global_position, -4.0)
	if not _fired:
		telegraph(clampf(_t / attack_windup, 0.0, 1.0))
		if _t >= attack_windup:
			_fire(origin)
	if _t >= OPEN_TIME:
		_close(attack_cooldown)
	return Vector3.ZERO


## The core pulses brighter (and the shell glints) as the shot charges.
func telegraph(progress: float) -> void:
	var k := snappedf(progress, 0.125)
	var pulse := 0.6 + 0.4 * sin(age * 30.0)
	_core.material_overlay = Mk.glow(Color(1.0, 0.35, 0.25, snappedf(0.25 + 0.6 * k * pulse, 0.1)), 1.0 + 3.0 * k)


func _muzzle() -> Vector3:
	return global_position + Vector3.UP * CORE_Y * scale_factor


func _clear_shot(eye: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var o := _muzzle()
	var q := PhysicsRayQueryParameters3D.create(o, eye, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Swings the shell halves toward open (while charging) or shut.
func _set_shell(dt: float) -> void:
	var want := 1.0 if _mode == "open" else 0.0
	_open_k = move_toward(_open_k, want, 4.0 * dt)
	if is_instance_valid(_sh_l):
		_sh_l.rotation.z = deg_to_rad(OPEN_ANGLE) * _open_k
	if is_instance_valid(_sh_r):
		_sh_r.rotation.z = -deg_to_rad(OPEN_ANGLE) * _open_k


## Shuts the shell and waits cooldown seconds before the next opening.
func _close(cooldown: float) -> void:
	_mode = "closed"
	_cd = cooldown
	_t = 0.0
	_locked = false
	state = "idle"
	set_overlay(_status_overlay())


func _fire(origin: Vector3) -> void:
	_fired = true
	var q := PhysicsRayQueryParameters3D.create(origin, origin + _aim * LASER_RANGE, 1)
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = origin + _aim * LASER_RANGE if res.is_empty() else res.position
	_beam_t = 0.25
	set_overlay(_status_overlay())
	Audio.play("laser", origin, -1.0)
	Fx.sparks(end, accent, 8, 4.0)
	# the beam burns the player only where it really reaches: close to the line and not behind cover
	var eye := level.player_eye()
	var near := minf(Geometry3D.get_closest_point_to_segment(eye, origin, end).distance_to(eye),
		Geometry3D.get_closest_point_to_segment(eye - Vector3.UP * 0.7, origin, end).distance_to(eye - Vector3.UP * 0.7))
	if near <= HIT_RADIUS and _clear_shot(eye):
		level.hurt_player(damage, self)
		Fx.sparks(eye, accent, 12, 5.0)


func _draw_beam(dt: float) -> void:
	if not is_instance_valid(_beam):
		return
	var aiming := _mode == "open" and not _fired and _t > 0.1 and speed_mult() > 0.0
	if _beam_t > 0.0:
		_beam_t -= dt
	var firing := _beam_t > 0.0
	if not aiming and not firing:
		_beam.visible = false
		return
	var o := _muzzle()
	var q := PhysicsRayQueryParameters3D.create(o, o + _aim * LASER_RANGE, 1)
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = o + _aim * LASER_RANGE if res.is_empty() else res.position
	var w := 0.14 if firing else 0.02
	var len := o.distance_to(end)
	var up := Vector3.UP if absf(_aim.y) < 0.95 else Vector3.RIGHT
	_beam.global_transform = Transform3D(Basis.looking_at(_aim, up).scaled(Vector3(w, w, len)), (o + end) * 0.5)
	_beam.visible = true


## The shell deflects: a hit on any plain part (or on the core while the shell is shut)
## deals only DEFLECT of the weapon's damage. The open core takes the full weak-spot bonus.
func modify_damage(dmg: float, h: Dictionary) -> float:
	var weak := bool(h.get("weakspot", false))
	if weak and _open_k > 0.6:
		return dmg
	if weak:
		dmg *= 0.5   # undo the weak-spot doubling: a shut core is just shell to a thrown item
	if _deflect_cd <= 0.0:
		_deflect_cd = 0.15
		var p: Vector3 = h.get("pos", global_position + Vector3.UP)
		Fx.sparks(p, Color("ffffff"), 6, 5.0)
		Audio.play("gong", p, -12.0)
	return dmg * DEFLECT


## A hit on the open core before the shot knocks the charge off and the shell snaps shut.
func on_hit(h: Dictionary) -> void:
	if _mode == "open" and not _fired and bool(h.get("weakspot", false)) and _open_k > 0.6 and hp > 0.0:
		Audio.play("power_down", global_position, -4.0)
		_close(1.4)


func on_death(_how: String) -> void:
	if is_instance_valid(_beam):
		_beam.visible = false
	Fx.burst(global_position + Vector3.UP * CORE_Y, accent, 1.2, 0.3)
