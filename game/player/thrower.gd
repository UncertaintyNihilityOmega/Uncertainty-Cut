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
var _shown := ""   # "<weapon id>|<infusion id>" of the mesh in hand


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
	_shown = _hand_key()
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


func _hand_key() -> String:
	return "%s|%s" % [weapon().id, String(Save.data.infusion)]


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
		and TimeCtl.real_now() >= _next_ok and level.shots_root.get_child_count() < Skills.MAX_SHOTS


func _process(dt: float) -> void:
	var real_dt := TimeCtl.real_dt
	if level and not level.preview and not level.finished:
		Skills.tick(level, real_dt)
		weapon().on_held(self, real_dt)
	# the inventory can change the item in the current slot (or the infusion) without select_slot:
	# rebuild the mesh in hand whenever it no longer matches (user bug 2026-11-30)
	if _hand_key() != _shown:
		_refresh_hand()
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
	if w.on_attack(self, target):
		_set_cooldown(w, e)
		return [] as Array[Projectile]
	if w.melee:
		swing()
		return [] as Array[Projectile]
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
	_set_cooldown(w, e)
	_pop = 0.0
	level.stats.throws += 1
	Game.note("throws")
	TimeCtl.notify_throw()
	Audio.play(w.sound_throw, start, -2.0)
	Skills.add(w.id, "throws")
	w.on_skill_throw(self, out, target)
	return out


## Cooldown after a throw or swing: faster with attack-speed buffs, never below the cap.
func _set_cooldown(w: WeaponDef, e: ElementDef) -> void:
	var cd := w.cooldown * (e.cooldown_mult if e else 1.0) / maxf(Skills.mult("attack_speed"), 0.01)
	_next_ok = TimeCtl.real_now() + maxf(cd, Skills.MIN_COOLDOWN)


## Launches one more projectile of an item from a skill (with the current infusion).
func launch(w: WeaponDef, from: Vector3, velocity: Vector3) -> Projectile:
	var p := Projectile.new()
	p.setup(w, infusion(), from, velocity)
	level.add_projectile(p)
	return p


## Where the player faces right now, flat (angles of skill blades are measured from it).
func facing() -> Vector3:
	var cam := level.cam if level and level.cam else get_viewport().get_camera_3d()
	var f := -cam.global_basis.z if cam else Vector3.FORWARD
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


## Melee (prism sword, scythe): hits every robot within reach inside the arc in front.
func swing() -> Array:
	var w := weapon()
	var e := infusion()
	var shape := w.swing_shape()
	var reach_m := float(shape.get("reach", w.reach)) * Skills.mult("weapon_size")
	var half := deg_to_rad(float(shape.get("arc_deg", w.arc_deg))) * 0.5
	var eye := level.player_eye()
	var fwd := facing()
	var hits: Array = []
	var proxy: Projectile = null
	for r in level.robots_near(eye, reach_m + 2.0):
		var c := Projectile.chest(r)
		var flat := Vector3(c.x - eye.x, 0.0, c.z - eye.z)
		if flat.length() > reach_m + 0.4 * r.scale_factor or absf(c.y - eye.y) > 2.5 * r.scale_factor:
			continue
		if flat.length() > 0.3 and fwd.angle_to(flat.normalized()) > half:
			continue
		var dir := flat.normalized() if flat.length() > 0.01 else fwd
		var h := {"pos": c, "dir": dir, "normal": -dir,
			"damage": w.damage * float(shape.get("damage_mult", 1.0)) * Skills.mult("damage") * (e.damage_mult if e else 1.0) * Skills.crit_roll(),
			"knockback": w.knockback * Skills.mult("knockback"), "weakspot": false, "armor": 1.0, "part": null, "robot": r,
			"projectile": null, "killed": false, "sharp": w.is_sharp(), "weapon": w.id}
		if e:
			# infusions act through a projectile: one parked, invisible stand-in per swing
			if proxy == null:
				proxy = _melee_proxy(w, e, c)
			h["projectile"] = proxy
		if not r.is_projectile:
			Skills.add(w.id, "hits")
		r.take_hit(h)
		if e:
			e.on_hit(proxy, h)
		hits.append(h)
	# swings also break breakables in the arc (glass, buff plants)
	for b in get_tree().get_nodes_in_group("breakables"):
		var bn := b as Node3D
		if bn == null or (b is Breakable and (b as Breakable).is_broken):
			continue
		var bf := Vector3(bn.global_position.x - eye.x, 0.0, bn.global_position.z - eye.z)
		if bf.length() <= reach_m + 0.5 and absf(bn.global_position.y + 0.5 - eye.y) < 2.6 and (bf.length() < 0.3 or fwd.angle_to(bf.normalized()) <= half):
			b.shatter(bn.global_position + Vector3.UP * 0.5, fwd * 4.0)
	_swing_fx(w, fwd, eye, reach_m, half)
	_set_cooldown(w, e)
	_pop = 0.0
	level.stats.throws += 1
	level.stats.hits += hits.size()
	Game.note("throws")
	TimeCtl.notify_throw()
	Audio.play(w.sound_throw, eye, -2.0)
	Skills.add(w.id, "throws")
	w.on_swing(self, hits)
	return hits


## A projectile that never flies or shows, so ElementDef.on_hit(p, h) works for swings.
func _melee_proxy(w: WeaponDef, e: ElementDef, at: Vector3) -> Projectile:
	var p := Projectile.new()
	p.setup(w, e, at, Vector3.ZERO)
	p.stuck = true
	p.spent = true
	p.visible = false
	p.data["melee"] = true
	level.add_projectile(p)
	p.get_tree().create_timer(1.5, false).timeout.connect(func(): if is_instance_valid(p): p.queue_free())
	return p


func _swing_fx(w: WeaponDef, fwd: Vector3, eye: Vector3, reach_m: float, half: float) -> void:
	for k in 7:
		var a := lerpf(half, -half, k / 6.0)
		Fx.sparks(eye + fwd.rotated(Vector3.UP, a) * reach_m * 0.8 + Vector3.DOWN * 0.35, w.trail_color, 3, 2.5)
	if _hand_mesh:
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		_hand_mesh.rotation_degrees = Vector3(12, 70, -25)
		tw.tween_property(_hand_mesh, "rotation_degrees", Vector3(12, -60, -25), w.swing_time * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_hand_mesh, "rotation_degrees", Vector3(12, 18, -25), w.swing_time * 0.4)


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
