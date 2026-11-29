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
			want = _dash_dir * DASH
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
				velocity.y = JUMP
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
	# an item can stretch the dash while held (the scythe: x2 range)
	_dash_t = DASH_TIME * (level.thrower.weapon().dash_mult if level and level.thrower else 1.0)
	_dash_cd = DASH_COOLDOWN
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


## True while a dash is running (tests, effects).
func dashing() -> bool:
	return _dash_t > 0.0


func _fell() -> void:
	_respawn_cd = 1.0
	level.player_fell()
	global_position = safe_spot + Vector3.UP * 0.2
	velocity = Vector3.ZERO
