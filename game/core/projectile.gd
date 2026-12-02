class_name Projectile
extends Node3D
## A thrown item in flight. Created by the Thrower from a WeaponDef (+ optional
## ElementDef). Moves with a swept ray (or sphere when def.hit_radius > 0) each
## physics tick, so fast items never pass through thin robots.
## Weapon hooks may read/change: vel, gravity, pierce_left, bounces_left,
## damage_mult, data (free scratch dictionary), age, origin, spent.

const MASK := 1 | 2 | 8   # world, robot parts, breakables

var def: WeaponDef
var element: ElementDef
var vel := Vector3.ZERO
var gravity := 0.0
var age := 0.0
var origin := Vector3.ZERO
var pierce_left := 0
var bounces_left := 0
var damage_mult := 1.0
var size_mult := 1.0      # weapon_size buff on thrown items: the mesh is scaled by this in _ready
var stuck := false
var spent := false        # no longer deals damage (bounced off, dropping)
var data := {}
var visual: Node3D
var hit_robots: Array = []
var hit_radius := 0.0        # sweep sphere radius (from the def; a skill may grow it per projectile)
var owner_id := ""         # the thrown item this came from (child pieces keep it): skills count its kills

var _exclude: Array[RID] = []
var _stuck_t := 0.0
var _trail: CPUParticles3D


func setup(d: WeaponDef, e: ElementDef, from: Vector3, velocity: Vector3) -> void:
	def = d
	element = e
	position = from
	origin = from
	vel = velocity
	gravity = d.gravity
	pierce_left = d.pierce
	bounces_left = d.bounces + (int(Skills.sum("bounces")) if d.bounces > 0 else 0)
	owner_id = d.id
	hit_radius = d.hit_radius
	damage_mult *= Skills.mult("damage")
	if not d.melee:
		# thrown items only (v0.6 Mastery keys): projectile_damage, and weapon_size grows the sweep + mesh
		damage_mult *= Skills.mult("projectile_damage")
		var ws := Skills.mult("weapon_size")
		if ws > 1.001:
			hit_radius = d.hit_radius * ws if d.hit_radius > 0.0 else 0.25 * (ws - 1.0)
			size_mult = ws
	if e:
		damage_mult *= e.damage_mult
	# buff keys (v0.6): projectile_speed scales the throw; homing > 1 makes it chase robots
	vel *= Skills.mult("projectile_speed")
	_homing = Skills.mult("homing") > 1.0 and not d.melee


func _ready() -> void:
	visual = def.build_mesh()
	if size_mult != 1.0:
		visual.scale *= size_mult
	add_child(visual)
	if element:
		element.decorate(visual)
	_trail = _make_trail(element.color if element else def.trail_color)
	add_child(_trail)
	_orient(0.0)
	def.on_throw(self)
	add_to_group("projectiles")


func _make_trail(c: Color) -> CPUParticles3D:
	var t := CPUParticles3D.new()
	t.amount = 28
	t.lifetime = 0.22
	t.local_coords = false
	t.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	t.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c, 0.5)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	t.material_override = m
	t.direction = Vector3.ZERO
	t.spread = 180.0
	t.initial_velocity_min = 0.0
	t.initial_velocity_max = 0.3
	t.gravity = Vector3.ZERO
	t.scale_amount_min = 0.6
	t.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	t.scale_amount_curve = curve
	return t


func _physics_process(dt: float) -> void:
	if stuck:
		_stuck_t += dt
		if _stuck_t > 7.0:
			queue_free()
		return
	age += dt
	if age > def.lifetime:
		def.on_expire(self)
		queue_free()
		return
	if age > 0.06 and not _trail.emitting and not spent:
		_trail.emitting = true
	def.on_tick(self, dt)
	if element:
		element.on_tick(self, dt)
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if _homing and not spent and age > 0.08:
		# Projectile Control (homing buff, playtest A6): lock on the real robot it points at best (never enemy
		# bolts), aim at its nearest weak spot, turn harder close in and fly straight inside 2.5 m (no orbits)
		var tgt := _home_target()
		if tgt:
			var aim := Projectile.weak_point(tgt, global_position)
			var to_aim := aim - global_position
			var d := to_aim.length()
			if d > 0.05:
				steer_to(aim, 14.0 + clampf(8.0 - d, 0.0, 8.0) * 6.0, dt)
				if d < 2.5:
					vel = to_aim / d * vel.length()
			vel.y += gravity * dt   # no drop while homing
	vel.y -= gravity * dt
	var from := global_position
	var to := from + vel * dt
	_sweep(from, to)
	if not stuck and is_inside_tree():
		_orient(dt)


func _orient(dt: float) -> void:
	if visual == null:
		return
	if def.align_to_velocity and vel.length() > 0.5:
		var b := Basis.looking_at(vel.normalized(), Vector3.UP if absf(vel.normalized().y) < 0.98 else Vector3.RIGHT)
		visual.basis = b
	if def.spin != 0.0:
		if def.align_to_velocity:
			visual.rotate_object_local(def.spin_axis, def.spin * age)
		else:
			visual.rotate_object_local(def.spin_axis, def.spin * dt)


func _query(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	if hit_radius > 0.0:
		var sp := SphereShape3D.new()
		sp.radius = hit_radius
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = sp
		sq.transform = Transform3D(Basis(), from)
		sq.motion = to - from
		sq.collision_mask = MASK
		sq.collide_with_areas = true
		sq.exclude = _exclude
		var frac := space.cast_motion(sq)
		if frac[1] >= 1.0:
			return {}
		var at := from + (to - from) * frac[1]
		sq.transform = Transform3D(Basis(), at)
		sq.motion = Vector3.ZERO
		var info := space.get_rest_info(sq)
		if info.is_empty():
			var hits := space.intersect_shape(sq, 1)
			if hits.is_empty():
				return {}
			return {"collider": hits[0].collider, "rid": hits[0].rid, "position": at, "normal": -(to - from).normalized()}
		var col: Object = instance_from_id(info.collider_id)
		return {"collider": col, "rid": info.rid, "position": info.point, "normal": info.normal}
	var q := PhysicsRayQueryParameters3D.create(from, to, MASK, _exclude)
	q.collide_with_areas = true
	q.hit_back_faces = false
	return space.intersect_ray(q)


func _sweep(from: Vector3, to: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var cur := from
	for _i in 6:
		var res := _query(space, cur, to)
		if res.is_empty():
			global_position = to
			return
		var col: Object = res.collider
		var hit_pos: Vector3 = res.position
		if col is Area3D and col.has_meta("robot"):
			var robot = col.get_meta("robot")
			_exclude.append(res.rid)
			if spent or not is_instance_valid(robot) or robot.dead or hit_robots.has(robot):
				cur = hit_pos
				continue
			hit_robots.append(robot)
			var part: Node3D = col.get_meta("part")
			_hit_robot(robot, col, part, hit_pos, res.normal)
			if not is_inside_tree() or is_queued_for_deletion():
				return
			if pierce_left > 0:
				pierce_left -= 1
				cur = hit_pos
				continue
			if def.stick and is_instance_valid(part):
				_stick_to(part, hit_pos)
				return
			_go_spent(res.normal)
			global_position = hit_pos
			return
		if col != null and col.has_meta("breakable"):
			_exclude.append(res.rid)
			var br = col.get_meta("breakable")
			if is_instance_valid(br) and br.has_method("shatter"):
				br.shatter(hit_pos, vel)
			vel *= 0.85
			cur = hit_pos
			continue
		# level geometry (physics props get pushed)
		if col is RigidBody3D and not spent:
			var rb := col as RigidBody3D
			rb.apply_impulse(vel.normalized() * def.knockback * 0.8, hit_pos - rb.global_position)
		if element:
			element.on_world_hit(self, res)
		if def.on_world_hit(self, res):
			if is_inside_tree() and not stuck:
				global_position = hit_pos + res.normal * 0.05
			return
		if bounces_left > 0 and not spent:
			bounces_left -= 1
			vel = vel.bounce(res.normal) * def.bounce_keep
			global_position = hit_pos + res.normal * 0.06
			Audio.play("bounce", hit_pos, -6.0)
			return
		if def.stick and not spent and vel.length() > 8.0:
			_stick_to(col as Node3D, hit_pos)
			Audio.play("stick", hit_pos, -4.0)
			return
		_go_spent(res.normal)
		global_position = hit_pos + res.normal * 0.06
		return
	global_position = to


var _homing := false


func hit_info(robot: Robot, area: Area3D, part: Node3D, pos: Vector3, normal: Vector3) -> Dictionary:
	return {
		"pos": pos,
		"dir": vel.normalized(),
		"normal": normal,
		"damage": def.damage * damage_mult * Skills.crit_roll(),
		"knockback": def.knockback * Skills.mult("knockback"),
		"weakspot": area.get_meta("weakspot", false) if area else false,
		"armor": area.get_meta("armor", 1.0) if area else 1.0,
		"part": part,
		"robot": robot,
		"projectile": self,
		"weapon": owner_id,
		"killed": false,
	}


func _hit_robot(robot: Robot, area: Area3D, part: Node3D, pos: Vector3, normal: Vector3) -> void:
	var h := hit_info(robot, area, part, pos, normal)
	if not robot.is_projectile and owner_id != "":
		Skills.add(owner_id, "hits")   # before on_hit, so skills can read the new count
	robot.take_hit(h)
	Game.note("hits")
	if def.sound_hit != "":
		Audio.play(def.sound_hit, pos)
	if element:
		element.on_hit(self, h)
	def.on_hit(self, h)
	if h.get("killed", false):
		TimeCtl.hitstop(0.045)
		Fx.shake(0.18)


func _stick_to(target: Node3D, at: Vector3) -> void:
	stuck = true
	global_position = at - vel.normalized() * 0.12
	_trail.emitting = false
	if target != null and is_instance_valid(target) and target.is_inside_tree():
		reparent(target, true)


func _go_spent(normal: Vector3) -> void:
	spent = true
	vel = vel.bounce(normal) * 0.25 + Vector3.UP * 2.0
	gravity = 22.0
	_trail.emitting = false
	if age < def.lifetime - 1.2:
		age = def.lifetime - 1.2


## Ends the projectile now (for explosives and one-shot effects).
func finish() -> void:
	queue_free()


## Area damage helper for weapons and infusions.
func explode(radius: float, dmg: float, kb: float, color: Color) -> void:
	Fx.source_weapon = owner_id
	Fx.explode(global_position, radius, dmg * damage_mult, kb, color, hit_robots)
	Fx.source_weapon = ""


# ---------------------------------------------------------------- helpers for weapon and infusion units

## Launches another projectile (bees, splits, shrapnel). It uses def `d`;
## the infusion is copied unless inherit_element is false.
func spawn_child(d: WeaponDef, from: Vector3, velocity: Vector3, inherit_element := true) -> Projectile:
	var p := Projectile.new()
	p.setup(d, element if inherit_element else null, from, velocity)
	p.damage_mult = damage_mult
	p.owner_id = owner_id
	if Game.level:
		Game.level.add_projectile(p)
	else:
		get_parent().add_child(p)
	return p


## Closest living robot within max_dist of the projectile, skipping `exclude`.
func nearest_robot(max_dist := 30.0, exclude: Array = []) -> Robot:
	var best: Robot = null
	var bd := max_dist
	if Game.level == null:
		return null
	for r in Game.level.robots():
		if r in exclude:
			continue
		var d := r.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = r
	return best


## Homing: the locked robot, else the real robot (not a bolt) within 40 m the shot points at best.
func _home_target() -> Robot:
	var t: Variant = data.get("_ht", null)
	if t != null and is_instance_valid(t) and not (t as Robot).dead:
		return t
	if Game.level == null or vel.length() < 0.1:
		return null
	var dir := vel.normalized()
	var best: Robot = null
	var bs := INF
	for r in Game.level.robots():
		if r.is_projectile:
			continue
		var to := Projectile.chest(r) - global_position
		var d := to.length()
		if d > 40.0 or d < 0.01:
			continue
		var score := dir.angle_to(to / d) + d * 0.02
		if score < bs:
			bs = score
			best = r
	if best:
		data["_ht"] = best
	return best


## The robot's weak spot nearest to a point (a part flagged weakspot), else its chest. Listed once per robot.
static func weak_point(r: Robot, from: Vector3) -> Vector3:
	if not r.has_meta("_weak_shapes"):
		var list: Array = []
		for mi in r.parts:
			if not is_instance_valid(mi):
				continue
			for ch in mi.get_children():
				if ch is Area3D and ch.get_meta("weakspot", false) and ch.get_child_count() > 0:
					list.append(ch.get_child(0))
		r.set_meta("_weak_shapes", list)
	var best := Projectile.chest(r)
	var bd := INF
	for cs in r.get_meta("_weak_shapes"):
		if not is_instance_valid(cs):
			continue
		var at: Vector3 = (cs as Node3D).global_position
		var dd := at.distance_squared_to(from)
		if dd < bd:
			bd = dd
			best = at
	return best


## Where to aim at a robot (its chest).
static func chest(r: Robot) -> Vector3:
	return r.global_position + Vector3.UP * (1.1 * r.scale_factor)


## Turns the velocity toward a point at `rate` radians per second, same speed.
func steer_to(target: Vector3, rate: float, dt: float) -> void:
	var want := (target - global_position).normalized()
	var spd := vel.length()
	var cur := vel.normalized()
	var ang := cur.angle_to(want)
	if ang < 0.0001:
		return
	var k := clampf(rate * dt / ang, 0.0, 1.0)
	vel = cur.slerp(want, k).normalized() * spd


## The player's eye position (for boomerangs coming back).
func player_eye() -> Vector3:
	return Game.level.player_eye() if Game.level else origin


## Lets the projectile hit robots it already hit (second pass of a boomerang).
func reset_hits() -> void:
	hit_robots.clear()
	_exclude.clear()
