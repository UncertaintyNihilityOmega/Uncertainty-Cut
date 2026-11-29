class_name Thrower
extends Node3D
## The player's throwing arm. Child of the level camera. Aims at the mouse,
## throws the equipped item (hold to keep throwing), switches the 3 loadout
## slots, shows the item in hand. Cooldowns run on real time, so slow-mo lets
## the player throw much more per game-second.

var level: Level
var slot := 0
var hand: Node3D
var _hand_mesh: Node3D
var _next_ok := 0.0
var _bob := 0.0
var _pop := 1.0


func _ready() -> void:
	hand = Node3D.new()
	hand.position = Vector3(0.3, -0.27, -0.75)
	add_child(hand)
	slot = clampi(Save.data.slot, 0, 2)
	_refresh_hand()


func weapon() -> WeaponDef:
	var id: String = Save.loadout_id(slot)
	if Registry.weapons.has(id):
		return Registry.weapons[id]
	return Registry.weapons.values()[0]


func infusion() -> ElementDef:
	var id: String = Save.data.infusion
	return Registry.elements.get(id, null)


func select_slot(i: int) -> void:
	if i == slot or Save.loadout_id(i) == "":
		return
	slot = i
	Save.data.slot = i
	_refresh_hand()
	Audio.ui("swap")
	Game.hud_refresh()


func _refresh_hand() -> void:
	if _hand_mesh:
		_hand_mesh.queue_free()
	_hand_mesh = weapon().build_mesh()
	var e := infusion()
	if e:
		e.decorate(_hand_mesh)
	_hand_mesh.rotation_degrees = Vector3(12, 18, -25)
	hand.add_child(_hand_mesh)
	_set_no_shadow(_hand_mesh)
	_pop = 0.0


func _set_no_shadow(nd: Node) -> void:
	if nd is GeometryInstance3D:
		(nd as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in nd.get_children():
		_set_no_shadow(c)


func _unhandled_input(e: InputEvent) -> void:
	if level == null or level.finished:
		return
	for i in 3:
		if e.is_action_pressed("slot_%d" % (i + 1)):
			select_slot(i)
	if e.is_action_pressed("next_slot"):
		_cycle(1)
	elif e.is_action_pressed("prev_slot"):
		_cycle(-1)
	if e.is_action_pressed("slowmo"):
		TimeCtl.toggle()


func _cycle(d: int) -> void:
	for k in 3:
		var i := posmod(slot + d * (k + 1), 3)
		if Save.loadout_id(i) != "":
			select_slot(i)
			return


func can_throw() -> bool:
	var gliding := level != null and level.autopilot and level.traveling
	return level != null and not gliding and not level.finished and not get_tree().paused \
		and TimeCtl.real_now() >= _next_ok


func _process(dt: float) -> void:
	var real_dt := TimeCtl.real_dt
	_bob += real_dt
	_pop = minf(1.0, _pop + real_dt * 7.0)
	hand.position = Vector3(0.3, -0.27 + sin(_bob * 2.0) * 0.01, -0.75)
	hand.scale = Vector3.ONE * (0.15 + 0.5 * _pop)
	if _hand_mesh:
		_hand_mesh.rotation_degrees.y = 15 + sin(_bob * 1.3) * 4
	if Input.is_action_pressed("throw") and can_throw() and not Game.pointer_over_ui():
		throw_at(aim_screen_point())


## Where the player aims on screen: the centre while the mouse is captured (walking),
## otherwise the mouse.
func aim_screen_point() -> Vector2:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return get_viewport().get_visible_rect().size * 0.5
	return get_viewport().get_mouse_position()


## Throws the equipped item toward a screen point. Returns the projectiles.
func throw_at(screen_pos: Vector2) -> Array[Projectile]:
	var cam := get_viewport().get_camera_3d()
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	return throw_toward(_aim_point(origin, dir))


## Throws toward a world point (used by input and by the headless tests).
func throw_toward(target: Vector3) -> Array[Projectile]:
	var w := weapon()
	var e := infusion()
	var start := hand.global_position
	var spd := w.speed * (e.speed_mult if e else 1.0)
	var to := target - start
	var t := maxf(to.length() / spd, 0.02)
	var v := to / t
	# Projectile applies gravity before it moves (semi-implicit Euler), so add half a tick of lift
	var tick := Engine.time_scale / float(Engine.physics_ticks_per_second)
	v.y += 0.5 * w.gravity * (t + tick)
	var out: Array[Projectile] = []
	for k in w.count:
		var off := (k - (w.count - 1) * 0.5) * deg_to_rad(w.spread_deg)
		var p := Projectile.new()
		p.setup(w, e, start, v.rotated(Vector3.UP, off))
		level.add_projectile(p)
		out.append(p)
	_next_ok = TimeCtl.real_now() + w.cooldown * (e.cooldown_mult if e else 1.0)
	_pop = 0.0
	level.stats.throws += 1
	Game.note("throws")
	TimeCtl.notify_throw()
	Audio.play(w.sound_throw, start, -2.0)
	return out


## The current weapon's path from the hand to where the player aims (direction line).
func aim_path() -> PackedVector3Array:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return PackedVector3Array()
	var sp := aim_screen_point()
	var target := _aim_point(cam.project_ray_origin(sp), cam.project_ray_normal(sp))
	var w := weapon()
	var e := infusion()
	return w.aim_path(hand.global_position, target, w.speed * (e.speed_mult if e else 1.0))


func _aim_point(origin: Vector3, dir: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * 200.0, Projectile.MASK)
	q.collide_with_areas = true
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return origin + dir * 60.0
	return hit.position
