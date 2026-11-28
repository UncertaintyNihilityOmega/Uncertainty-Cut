extends Node
## Visual effects shared by all content: sparks, glow bursts, floating text,
## camera shake, explosions (with damage), robot shattering into scrap.

signal hurt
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
			"part": null, "robot": r, "projectile": null, "killed": false})
	for b in get_tree().get_nodes_in_group("breakables"):
		if b is Node3D and (b as Node3D).global_position.distance_to(pos) < radius + 0.5 and b.has_method("shatter"):
			b.shatter(pos, (b.global_position - pos).normalized() * 8.0)


func confetti(pos: Vector3) -> void:
	for c in [Color("ffd34d"), Color("8ef0c8"), Color("ff8ab0"), Color("9fd36a")]:
		sparks(pos + Vector3(randf_range(-2, 2), randf_range(0, 1), 0), c, 14, 7.0)


## Breaks a robot into loose physical scrap: every part becomes a rigid body.
func shatter(robot: Robot, impulse: Vector3, at: Vector3) -> void:
	var root := _parent()
	if root == null:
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
		rb.global_transform = Transform3D(xf.basis.orthonormalized(), center)
		mi.reparent(rb, true)
		var away := (center - at)
		away = away.normalized() if away.length() > 0.01 else Vector3.UP
		rb.linear_velocity = robot.vel * 0.5
		rb.apply_central_impulse((impulse * 0.35 + away * 2.5 + Vector3.UP * 2.0) * rb.mass * randf_range(0.6, 1.2))
		rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		_add_scrap(rb)


func _add_scrap(rb: RigidBody3D) -> void:
	_scrap = _scrap.filter(func(s): return is_instance_valid(s))
	_scrap.append(rb)
	while _scrap.size() > MAX_SCRAP:
		var old = _scrap.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func clear() -> void:
	_scrap.clear()
	trauma = 0.0

