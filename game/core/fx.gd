extends Node
## Visual effects shared by all content: sparks, glow bursts, floating text,
## camera shake, explosions (with damage), robot shattering into scrap.

signal hurt

var source_weapon := ""   # set around explode() by projectiles, so kills count for that item
signal popup_text(text: String)

const MAX_SCRAP := 160

var trauma := 0.0
var _scrap: Array = []


func _process(_dt: float) -> void:
	trauma = maxf(0.0, trauma - TimeCtl.real_dt * 1.8)


func _parent() -> Node3D:
	var lvl: Level = Game.level
	if lvl and is_instance_valid(lvl):
		return lvl
	return null


func shake(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func hurt_flash() -> void:
	hurt.emit()


## A burst of glowing sparks.
func sparks(pos: Vector3, color: Color, amount := 10, spd := 6.0) -> void:
	var root := _parent()
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 1.0
	var q := BoxMesh.new()
	q.size = Vector3(0.05, 0.05, 0.16)
	p.mesh = q
	p.material_override = Mk.glow(color, 3.0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = spd * 0.4
	p.initial_velocity_max = spd
	p.gravity = Vector3(0, -14, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


## An expanding glowing sphere (flashes, explosions, infusion pops).
func burst(pos: Vector3, color: Color, radius := 1.5, seconds := 0.35) -> void:
	var root := _parent()
	if root == null:
		return
	var s := MeshInstance3D.new()
	s.mesh = Mk.sphere_mesh(1.0, 16)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color, 0.7)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.5
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(s)
	s.global_position = pos
	s.scale = Vector3.ONE * 0.1
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * radius, seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, seconds)
	tw.chain().tween_callback(s.queue_free)


## Floating text in the world (CRIT!, RING OUT!, damage numbers).
func popup(pos: Vector3, text: String, color := Color.WHITE, size := 64) -> void:
	var root := _parent()
	if root == null:
		return
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.outline_modulate = Color(0.1, 0.12, 0.1, 0.9)
	l.outline_size = 12
	l.font_size = size
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	root.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position", pos + Vector3.UP * 1.0, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)
	popup_text.emit(text)


## Damages and pushes every robot within radius. exclude = robots to skip.
func explode(pos: Vector3, radius: float, dmg: float, kb: float, color: Color, exclude: Array = []) -> void:
	radius *= Skills.mult("area_size")
	dmg *= Skills.mult("area_damage")
	burst(pos, color, radius, 0.4)
	sparks(pos, color, 22, 9.0)
	Audio.play("explode", pos)
	shake(0.35)
	var lvl: Level = Game.level
	if lvl == null:
		return
	for r in lvl.robots_near(pos, radius):
		if r in exclude:
			continue
		var dir := (r.global_position + Vector3.UP - pos)
		var falloff := clampf(1.0 - dir.length() / (radius + 0.5), 0.3, 1.0)
		r.take_hit({"pos": r.global_position + Vector3.UP, "dir": dir.normalized(), "normal": -dir.normalized(),
			"damage": dmg * falloff, "knockback": kb * falloff, "weakspot": false, "armor": 1.0,
			"part": null, "robot": r, "projectile": null, "killed": false, "sharp": false, "weapon": source_weapon})
	for b in get_tree().get_nodes_in_group("breakables"):
		if b is Node3D and (b as Node3D).global_position.distance_to(pos) < radius + 0.5 and b.has_method("shatter"):
			b.shatter(pos, (b.global_position - pos).normalized() * 8.0)


func confetti(pos: Vector3) -> void:
	for c in [Color("ffd34d"), Color("8ef0c8"), Color("ff8ab0"), Color("9fd36a")]:
		sparks(pos + Vector3(randf_range(-2, 2), randf_range(0, 1), 0), c, 14, 7.0)


## Frame budget for wrecks (run 7, Prism lag: one swing killed 30 robots and took 4-5 s, mostly convex
## hulls). Per physics frame at most CUTS_PER_FRAME robots are sliced and WRECKS_PER_FRAME break into scrap;
## more deaths in the same frame only flash (sparks + burst).
const CUTS_PER_FRAME := 2
const WRECKS_PER_FRAME := 4
var _budget_frame := -1
var _cuts_n := 0
var _wrecks_n := 0


func _budget_tick() -> void:
	var f := Engine.get_physics_frames()
	if f != _budget_frame:
		_budget_frame = f
		_cuts_n = 0
		_wrecks_n = 0


## Breaks a robot into loose physical scrap: every part becomes a rigid body.
func shatter(robot: Robot, impulse: Vector3, at: Vector3) -> void:
	var root := _parent()
	if root == null:
		return
	_budget_tick()
	_wrecks_n += 1
	if _wrecks_n > WRECKS_PER_FRAME:
		sparks(at, robot.accent, 10, 7.0)
		burst(at, robot.accent, 1.1, 0.3)
		return
	var holder: Node3D = robot.level.scrap_root if robot.level else root
	sparks(at, robot.accent, 18, 8.0)
	burst(at, robot.accent, 0.9, 0.25)
	for mi in robot.parts:
		if not is_instance_valid(mi):
			continue
		for c in mi.get_children():
			if c is Area3D:
				c.queue_free()
		var xf := mi.global_transform
		var sc := xf.basis.get_scale()
		var rb := Scrap.new()
		rb.collision_layer = 4
		rb.collision_mask = 1 | 4
		var size := (mi.mesh.get_aabb().size * sc).max(Vector3.ONE * 0.08) if mi.mesh else Vector3.ONE * 0.2
		rb.mass = clampf(size.x * size.y * size.z * 30.0, 0.2, 8.0)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		rb.add_child(cs)
		holder.add_child(rb)
		var center := xf * (mi.mesh.get_aabb().get_center() if mi.mesh else Vector3.ZERO)
		rb.global_transform = Transform3D(_safe_basis(xf.basis), center)
		mi.material_overlay = null
		mi.reparent(rb, true)
		var away := (center - at)
		away = away.normalized() if away.length() > 0.01 else Vector3.UP
		rb.linear_velocity = _finite(robot.vel) * 0.5
		rb.apply_central_impulse((_finite(impulse) * 0.35 + away * 2.5 + Vector3.UP * 2.0) * rb.mass * randf_range(0.6, 1.2))
		rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		_add_scrap(rb)


## Cuts a robot clean in two along a plane through the last hit (sharp items): every part
## the plane crosses is sliced (Slicer), each half becomes physical scrap with a glowing
## cut face, and the two sides spring apart. The plane holds the flight direction and is
## tilted at random around it, so cuts land diagonal, like a blade stroke.
func cut(robot: Robot, impulse: Vector3, at: Vector3, dir: Vector3) -> void:
	var root := _parent()
	if root == null:
		return
	_budget_tick()
	if _cuts_n >= CUTS_PER_FRAME or _wrecks_n >= WRECKS_PER_FRAME:
		shatter(robot, impulse, at)
		return
	_cuts_n += 1
	_wrecks_n += 1
	var holder: Node3D = robot.level.scrap_root if robot.level else root
	var chest := robot.global_position + Vector3.UP * robot.scale_factor * 1.0
	if at.distance_to(chest) > 1.6 * robot.scale_factor:
		at = chest
	var d := dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var side := d.cross(Vector3.UP)
	if side.length() < 0.05:
		side = d.cross(Vector3.RIGHT)
	side = side.normalized().rotated(d, deg_to_rad(randf_range(-60.0, 60.0)))
	var plane := Plane(side, at)
	_slash(at, side.cross(d).normalized(), robot.accent)
	sparks(at, robot.accent, 22, 9.0)
	sparks(at, Color("fff3c4"), 10, 6.0)
	Audio.play("saw_spin", at, -8.0)
	for mi in robot.parts:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		for c in mi.get_children():
			if c is Area3D:
				c.queue_free()
		var halves: Array = [mi, null]
		if _crosses(mi, plane):
			halves = Slicer.cut_meshinstance(mi, plane, _cut_material())
		for k in 2:
			var half: MeshInstance3D = halves[k]
			if half == null:
				continue
			var sgn := 1.0 if plane.is_point_over((mi.global_transform * half.get_aabb()).get_center()) else -1.0
			_cut_piece(holder, mi, half, side * sgn, impulse, robot.vel)


func _crosses(mi: MeshInstance3D, plane: Plane) -> bool:
	var box: AABB = mi.global_transform * mi.mesh.get_aabb()
	var above := false
	var below := false
	for k in 8:
		if plane.is_point_over(box.get_endpoint(k)):
			above = true
		else:
			below = true
	return above and below


## One piece of a cut robot as scrap: its own (sliced or whole) mesh, a convex hull.
func _cut_piece(holder: Node3D, src: MeshInstance3D, piece: MeshInstance3D, push: Vector3, impulse: Vector3, robot_vel: Vector3) -> void:
	var xf := src.global_transform
	var sc := xf.basis.get_scale()
	var rb := Scrap.new()
	rb.collision_layer = 4
	rb.collision_mask = 1 | 4
	var cs := CollisionShape3D.new()
	var shape := _hull(piece.mesh, piece == src)
	var pts := shape.points
	for i in pts.size():
		pts[i] = pts[i] * sc
	shape.points = pts
	cs.shape = shape
	rb.add_child(cs)
	var size := (piece.mesh.get_aabb().size * sc).max(Vector3.ONE * 0.06)
	rb.mass = clampf(size.x * size.y * size.z * 30.0, 0.15, 8.0)
	holder.add_child(rb)
	rb.global_transform = Transform3D(_safe_basis(xf.basis), xf.origin)
	piece.material_overlay = null   # no hit flash or status glow on scrap
	if piece == src:
		src.reparent(rb, true)
	else:
		piece.transform = Transform3D(Basis.from_scale(sc), Vector3.ZERO)
		rb.add_child(piece)
	rb.linear_velocity = _finite(robot_vel) * 0.5
	rb.apply_central_impulse((_finite(push) * 3.0 + _finite(impulse) * 0.25 + Vector3.UP * 1.4) * rb.mass * randf_range(0.8, 1.15))
	rb.angular_velocity = _finite(push).cross(Vector3.UP) * randf_range(2.0, 5.0) + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
	_add_scrap(rb)


## Uncut parts share their mesh with every robot of the kind: their hull is computed once and kept.
static var _hulls := {}


func _hull(mesh: Mesh, shared: bool) -> ConvexPolygonShape3D:
	if not shared:
		# a fresh cut half: the 8 corners of its box (a vertex hull in GDScript cost ~5 ms a piece)
		var box := mesh.get_aabb()
		var corners := PackedVector3Array()
		for k in 8:
			corners.append(box.get_endpoint(k))
		var fresh := ConvexPolygonShape3D.new()
		fresh.points = corners
		return fresh
	var key := mesh.get_rid()
	if not _hulls.has(key):
		if _hulls.size() > 2000:
			_hulls.clear()
		_hulls[key] = Slicer.convex_shape(mesh).points
	var shape := ConvexPolygonShape3D.new()
	shape.points = (_hulls[key] as PackedVector3Array).duplicate()
	return shape


static var _cut_mat: StandardMaterial3D

## The fresh cut face: hot pale gold, glowing a little.
func _cut_material() -> StandardMaterial3D:
	if _cut_mat == null:
		_cut_mat = Mk.mat(Color("ffe2a8"), 1.2, 0.35, 0.6)
	return _cut_mat


## A bright streak across the cut, fading in a fifth of a second.
func _slash(pos: Vector3, along: Vector3, color: Color) -> void:
	var root := _parent()
	if root == null or along.length() < 0.01:
		return
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 2.4)
	m.mesh = bm
	var mat := Mk.glow(Color(1, 1, 0.92), 4.0).duplicate() as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	var up := Vector3.UP if absf(along.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	m.global_transform = Transform3D(Basis.looking_at(along, up), pos)
	m.scale = Vector3(1, 1, 0.2)
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(1, 1, 1.0), 0.08)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22).set_delay(0.06)
	tw.chain().tween_callback(m.queue_free)


## Scrap stays SCRAP_LIFE seconds, then sinks into the floor and is freed; at most Settings
## "scrap_max" pieces (60 / 110 / 160 by quality) live at once (PLAN 1.3 step 8).
const SCRAP_LIFE := 25.0


func _add_scrap(rb: RigidBody3D) -> void:
	_scrap = _scrap.filter(func(s): return is_instance_valid(s))
	_scrap.append(rb)
	var tw := rb.create_tween()
	tw.tween_interval(SCRAP_LIFE)
	tw.tween_callback(func():
		rb.freeze = true
		rb.collision_layer = 0)
	tw.tween_property(rb, "position", Vector3.DOWN * 0.8, 1.5).as_relative()
	tw.tween_callback(rb.queue_free)
	var cap := int(Settings.v("scrap_max")) if Settings.v("scrap_max") != null else MAX_SCRAP
	while _scrap.size() > cap:
		var old = _scrap.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func clear() -> void:
	_scrap.clear()
	trauma = 0.0


## Scrap guards (run 8: NaN scrap made thousands of "axis must be normalized" errors): a part with zero scale
## has no orthonormal basis, and a NaN push would poison the rigid body for good.
static func _safe_basis(b: Basis) -> Basis:
	var o := b.orthonormalized()
	return o if o.is_finite() else Basis()


static func _finite(v: Vector3) -> Vector3:
	return v if v.is_finite() else Vector3.ZERO
