class_name PlayerBody
extends CharacterBody3D
## The player on foot: WASD to walk, Space to jump, mouse to look (mouse captured
## while playing). E: tap to dash (also once in the air), hold to sprint. Creative Mode "Flying": no gravity, Space up, hold Shift down.
## The level camera hangs from `head`, and the Thrower from the camera.
## Falling below the level's kill height costs a heart and puts the player back
## on the last safe ground. In autopilot (tests, screenshot tour) the Level moves
## the body itself and this script only keeps the camera attached.

const EYE := 1.65
const RADIUS := 0.35
const HEIGHT := 1.8
const WALK := 6.0
const AIR_CONTROL := 0.35
const ACCEL := 45.0
const JUMP := 6.8
const FLY := 9.0
const SPRINT := 1.5            # walk speed x this while Shift is held
const DASH := 17.0             # m/s during a dash
const DASH_TIME := 0.2
const DASH_COOLDOWN := 0.75
const PITCH_LIMIT := deg_to_rad(86.0)
const LAYER := 16              # collision layer of the player (nothing else uses it)

var level: Level
var head: Node3D
var autopilot := false
var safe_spot := Vector3.ZERO  # last solid ground, for falls
var _safe_t := 0.0
var _respawn_cd := 0.0
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector3.ZERO
var _dash_speed := DASH
var _air_dash_used := false


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 1 | 32       # world + bridge rail walls
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	cs.shape = cap
	cs.position = Vector3(0, HEIGHT * 0.5, 0)
	add_child(cs)
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, EYE, 0)
	add_child(head)
	safe_spot = global_position


## Turns the body and head to look at a world point.
func look_at_point(target: Vector3) -> void:
	var to := target - (global_position + Vector3.UP * EYE)
	if to.length() < 0.01:
		return
	rotation.y = atan2(-to.x, -to.z)
	head.rotation.x = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -PITCH_LIMIT, PITCH_LIMIT)


func eye() -> Vector3:
	return head.global_position


func _unhandled_input(e: InputEvent) -> void:
	if autopilot or level == null or level.finished:
		return
	if e.is_action_pressed("camera_view"):
		_toggle_view()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := e as InputEventMouseMotion
		var k := 0.0022 * float(Settings.v("mouse_sens"))
		rotation.y -= m.relative.x * k
		var dy := m.relative.y * k * (-1.0 if Settings.v("invert_y") else 1.0)
		head.rotation.x = clampf(head.rotation.x - dy, -PITCH_LIMIT, PITCH_LIMIT)


func _physics_process(dt: float) -> void:
	if autopilot or level == null:
		return
	_respawn_cd = maxf(0.0, _respawn_cd - dt)
	var flying := bool(Settings.v("fly"))
	var input := Vector2.ZERO
	if not level.finished and not get_tree().paused:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := (global_basis * Vector3(input.x, 0.0, input.y))
	wish.y = 0.0
	if wish.length() > 1.0:
		wish = wish.normalized()
	if flying:
		var up := 0.0
		if not level.finished:
			if Input.is_action_pressed("jump"):
				up += 1.0
			if Input.is_action_pressed("move_down"):
				up -= 1.0
		var want := wish * FLY + Vector3.UP * up * FLY * 0.8
		velocity = velocity.move_toward(want, ACCEL * 1.4 * dt)
	else:
		_dash_cd = maxf(0.0, _dash_cd - dt)
		if is_on_floor():
			_air_dash_used = false
		if Input.is_action_just_pressed("dash") and not level.finished and _dash_cd <= 0.0 and (is_on_floor() or not _air_dash_used):
			_start_dash(wish)
		var sprinting := Input.is_action_pressed("dash") and is_on_floor()
		var want := wish * WALK * Skills.mult("move_speed") * (SPRINT if sprinting else 1.0)
		var acc := ACCEL if is_on_floor() else ACCEL * AIR_CONTROL
		if _dash_t > 0.0:
			_dash_t -= dt
			want = _dash_dir * _dash_speed
			acc = 400.0
			if _dash_t <= 0.0:
				# leave the dash at sprint speed, not with a sudden stop
				var keep := _dash_dir * WALK * SPRINT
				velocity.x = keep.x
				velocity.z = keep.z
		var hv := Vector2(velocity.x, velocity.z).move_toward(Vector2(want.x, want.z), acc * dt)
		velocity.x = hv.x
		velocity.z = hv.y
		if _dash_t > 0.0:
			velocity.y = maxf(velocity.y, -1.0)
		elif is_on_floor():
			if Input.is_action_just_pressed("jump") and not level.finished:
				velocity.y = JUMP * sqrt(Skills.mult("jump"))   # buff "jump" = height x (v0.6)
				Audio.play("boing", global_position, -18.0)
		else:
			velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0)) * dt
	move_and_slide()
	if is_on_floor() and not flying:
		_safe_t += dt
		if _safe_t > 0.25:
			_safe_t = 0.0
			safe_spot = global_position
	if global_position.y < level.kill_y and _respawn_cd <= 0.0:
		_fell()


func _start_dash(wish: Vector3) -> void:
	var d := wish
	if d.length() < 0.1:
		d = -global_basis.z
	d.y = 0.0
	_dash_dir = d.normalized()
	_dash_speed = DASH
	# an item can stretch the dash while held (the scythe: x2 range)
	_dash_t = DASH_TIME * (level.thrower.weapon().dash_mult if level and level.thrower else 1.0)
	_dash_cd = DASH_COOLDOWN
	_dash_fx()


## A dash started by an item (Solar Spear click): any time, no dash cooldown used; dist_mult x the normal
## distance, speed_mult x the normal speed. dir is flattened to the floor plane.
func dash(dir: Vector3, dist_mult := 1.0, speed_mult := 1.0) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.1:
		d = -global_basis.z
		d.y = 0.0
	_dash_dir = d.normalized()
	_dash_speed = DASH * maxf(speed_mult, 0.1)
	_dash_t = DASH_TIME * dist_mult / maxf(speed_mult, 0.1)
	_dash_fx()


func _dash_fx() -> void:
	if not is_on_floor():
		_air_dash_used = true
		velocity.y = maxf(velocity.y, 1.5)
	Audio.play("whoosh_big", global_position, -14.0)
	Fx.sparks(global_position + Vector3.UP * 0.2, Color("d8f5c0"), 8, 3.0)
	# a quick FOV kick sells the burst of speed
	if level and level.cam:
		var base := float(Settings.v("fov"))
		var tw := create_tween()
		tw.tween_property(level.cam, "fov", base + 9.0, 0.08)
		tw.tween_property(level.cam, "fov", base, 0.3)


## ---------------------------------------------------------------- camera view (F3, v0.5)
## First person: the camera sits in the head. Third person: it hangs THIRD behind and above the head,
## pulled in when a wall is in the way; the Thrower (child of the camera) is moved back to the head so
## throws still start from the player, and the player's figure becomes visible.
const THIRD := Vector3(0.55, 0.55, 3.4)
var _figure: Node3D
var _cam_dist := 0.0


func third_person() -> bool:
	return bool(Settings.v("third_person")) and not Game.headless


func _process(_dt: float) -> void:
	if level == null or level.cam == null or level.cam.get_parent() != head:
		return
	var cam := level.cam
	var third := third_person()
	if third:
		var want := THIRD
		var space := get_world_3d().direct_space_state
		var from := head.global_position
		var to := head.global_transform * want
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 32)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		var k := 1.0
		if not hit.is_empty():
			k = clampf((from.distance_to(hit.position) - 0.25) / want.length(), 0.1, 1.0)
		_cam_dist = k if _cam_dist <= 0.0 else minf(k, lerpf(_cam_dist, k, 0.15))
		cam.position = want * _cam_dist
	else:
		cam.position = Vector3.ZERO
		_cam_dist = 0.0
	if level.thrower:
		level.thrower.position = -cam.position if third else Vector3.ZERO
	if third and _figure == null:
		_figure = _build_figure()
		add_child(_figure)
	if _figure:
		_figure.visible = third


## A simple solarpunk figure for the third-person view: leaf cloak, sun hood, satchel.
func _build_figure() -> Node3D:
	var f := Node3D.new()
	f.name = "Figure"
	var cloak := Color("4f8a4a")
	var skin := Color("e0b48a")
	f.add_child(Mk.cyl(0.3, 1.05, cloak, Vector3(0, 0.62, 0), Vector3.ZERO, 0.22, 10))
	f.add_child(Mk.cyl(0.12, 0.42, Color("5e452f"), Vector3(-0.12, 0.2, 0), Vector3.ZERO, -1.0, 6))
	f.add_child(Mk.cyl(0.12, 0.42, Color("5e452f"), Vector3(0.12, 0.2, 0), Vector3.ZERO, -1.0, 6))
	f.add_child(Mk.sphere(0.2, skin, Vector3(0, 1.38, 0), 12))
	f.add_child(Mk.cone(0.27, 0.36, Color("f2b33d"), Vector3(0, 1.55, 0.02), Vector3.ZERO, 10))
	f.add_child(Mk.box(Vector3(0.3, 0.32, 0.14), Color("8a6a4a"), Vector3(0, 0.85, 0.3)))
	f.add_child(Mk.sphere(0.06, Color("b8ff6a"), Vector3(0, 0.95, -0.3), 8, 2.0))
	return f


func _toggle_view() -> void:
	Settings.set_v("third_person", not bool(Settings.v("third_person")))


## True while a dash is running (tests, effects).
func dashing() -> bool:
	return _dash_t > 0.0


func is_dashing() -> bool:
	return _dash_t > 0.0


func _fell() -> void:
	_respawn_cd = 1.0
	level.player_fell()
	global_position = safe_spot + Vector3.UP * 0.2
	velocity = Vector3.ZERO
