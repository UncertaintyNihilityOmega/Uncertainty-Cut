extends Robot
## Bulwark. A trellis-carrying farm bot that marches behind a big woven-steel
## shield (armor 8). Straight throws just plink off; four hits knock the shield
## clean off and it falls away as scrap, leaving a lighter, faster walker.
## Explosions and lobbed arcs reach the head, which sits above the shield rim.

const SHIELD_HITS := 4        # hits on the shield before it comes off
const SHIELD_Z := -0.42       # shield pivot z while carried
const SHIELD_Y := 1.0

var _shield: Node3D
var _shield_parts: Array[MeshInstance3D] = []
var _shield_on := true
var _shield_hits := 0
var _prog := 0.0              # windup progress 0..1 (drives the shield pull-back)
var _bash := 0.0              # seconds left of the forward lunge after a hit lands
var _step_sign := 1.0


func _init() -> void:
	id = "shieldbot"
	display_name = "Bulwark"
	description = "Hides behind a woven-steel shield. Lob over it at the head, or hit the shield four times to knock it off."
	min_level = 7
	threat = 2.0
	max_hp = 4.0
	speed = 1.3
	mass = 1.6
	attack_range = 1.8
	attack_windup = 1.0
	attack_cooldown = 1.8
	accent = Color("5fd3ff")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	var steel := Color("8a9aa0")
	# hips and sturdy legs
	part(Mk.box(Vector3(0.46, 0.18, 0.3), joint, Vector3(0, 0.78, 0), Vector3.ZERO, 0.0, 0.5, 0.6))
	for side in [-1.0, 1.0]:
		var leg := limb("leg_l" if side < 0 else "leg_r", Vector3(side * 0.15, 0.76, 0))
		part(Mk.box(Vector3(0.14, 0.4, 0.14), joint, Vector3(0, -0.2, 0), Vector3.ZERO, 0.0, 0.5, 0.6), leg)
		part(Mk.box(Vector3(0.17, 0.32, 0.17), teal, Vector3(0, -0.52, 0), Vector3.ZERO, 0.0, 0.6, 0.2), leg)
		part(Mk.box(Vector3(0.2, 0.07, 0.3), rust, Vector3(0, -0.72, -0.04)), leg)
	# torso behind the shield, with a solar backpack
	var torso := part(Mk.box(Vector3(0.52, 0.56, 0.34), shell, Vector3(0, 1.14, 0.05), Vector3.ZERO, 0.0, 0.6, 0.2))
	torso.name = "Torso"
	part(Mk.box(Vector3(0.54, 0.1, 0.36), rust, Vector3(0, 1.4, 0.05), Vector3.ZERO, 0.0, 0.7, 0.3))
	part(Mk.box(Vector3(0.46, 0.34, 0.03), Color("2d5d8a"), Vector3(0, 1.2, 0.25), Vector3(12, 0, 0), 0.2, 0.2, 0.6))
	# head with a glowing visor, sitting above the shield rim (weak spot)
	part(Mk.cyl(0.06, 0.12, joint, Vector3(0, 1.5, 0.02), Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6))
	part(Mk.box(Vector3(0.36, 0.26, 0.3), shell, Vector3(0, 1.7, 0.02), Vector3.ZERO, 0.0, 0.6, 0.2), null, true)
	part(Mk.box(Vector3(0.3, 0.07, 0.04), accent, Vector3(0, 1.72, -0.14), Vector3.ZERO, 3.0), null, true)
	part(Mk.box(Vector3(0.38, 0.05, 0.32), teal, Vector3(0, 1.85, 0.02), Vector3.ZERO, 0.0, 0.5, 0.4))
	# bracing arms holding the shield (not walk-animated, so the shield stays put)
	for side in [-1.0, 1.0]:
		var brace := limb("brace_l" if side < 0 else "brace_r", Vector3(side * 0.34, 1.3, 0))
		part(Mk.box(Vector3(0.1, 0.1, 0.5), joint, Vector3(0, -0.05, -0.22), Vector3(8, 0, 0), 0.0, 0.5, 0.6), brace)
		part(Mk.box(Vector3(0.14, 0.14, 0.14), rust, Vector3(0, -0.08, -0.48)), brace)
	# the shield: woven plate, rim, cross bars and a glowing boss. All armor 8.
	_shield = limb("shield", Vector3(0, SHIELD_Y, SHIELD_Z))
	_shield_part(Mk.box(Vector3(0.9, 1.0, 0.07), steel, Vector3.ZERO, Vector3.ZERO, 0.0, 0.45, 0.8))
	for y in [-0.5, 0.5]:
		_shield_part(Mk.box(Vector3(0.98, 0.07, 0.12), teal, Vector3(0, y, -0.02), Vector3.ZERO, 0.0, 0.5, 0.5))
	for x in [-0.46, 0.46]:
		_shield_part(Mk.box(Vector3(0.07, 1.0, 0.12), teal, Vector3(x, 0, -0.02), Vector3.ZERO, 0.0, 0.5, 0.5))
	_shield_part(Mk.box(Vector3(0.84, 0.06, 0.05), rust, Vector3(0, 0.0, -0.05), Vector3.ZERO, 0.0, 0.6, 0.4))
	_shield_part(Mk.box(Vector3(0.06, 0.94, 0.05), rust, Vector3(0, 0.0, -0.05), Vector3.ZERO, 0.0, 0.6, 0.4))
	_shield_part(Mk.sphere(0.12, accent, Vector3(0, 0.0, -0.08), 10, 1.6))


func _shield_part(mi: MeshInstance3D) -> void:
	part(mi, _shield, false, 8.0)
	_shield_parts.append(mi)


func think(dt: float) -> Vector3:
	var v := super.think(dt)
	if state != "windup":
		_prog = 0.0
	_bash = maxf(_bash - dt, 0.0)
	# the shield draws back during the windup and slams forward on the bash
	if is_instance_valid(_shield):
		var want := SHIELD_Z + 0.32 * _prog
		if _bash > 0.0:
			want = SHIELD_Z - 0.35
		_shield.position.z = lerpf(_shield.position.z, want, clampf(14.0 * dt, 0.0, 1.0))
	body_root.position.z = lerpf(body_root.position.z, -0.25 if _bash > 0.0 else 0.0, clampf(14.0 * dt, 0.0, 1.0))
	if state == "walk":  # heavy footfalls
		var s := signf(sin(_walk_phase))
		if s != _step_sign and s != 0.0:
			_step_sign = s
			if global_position.distance_to(level.player_feet()) < 8.0:
				Fx.shake(0.03)
	return v


func telegraph(progress: float) -> void:
	_prog = progress
	super.telegraph(progress)


func attack_player() -> void:
	_bash = 0.3
	var fwd := -global_transform.basis.z
	Fx.sparks(global_position + fwd * 1.5 + Vector3.UP * 1.0, accent, 10, 4.0)
	Audio.play("metal_heavy", global_position, -2.0)
	if level and _player_in_reach(0.9):  # on foot you can step back out of reach
		level.hurt_player(damage, self)


func on_hit(h: Dictionary) -> void:
	if not _shield_on:
		return
	var p = h.get("part", null)
	if p == null or not _shield_parts.has(p):
		return
	_shield_hits += 1
	Audio.play("gong", global_position, -8.0)
	if _shield_hits >= SHIELD_HITS:
		_knock_off_shield(h)


## The shield breaks away as loose scrap and the Bulwark lightens up.
func _knock_off_shield(h: Dictionary) -> void:
	_shield_on = false
	var dir: Vector3 = h.get("dir", Vector3.FORWARD)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else -global_transform.basis.z
	for mi in _shield_parts:
		if not is_instance_valid(mi):
			continue
		for c in mi.get_children():
			if c is Area3D:
				c.queue_free()
		var xf := mi.global_transform
		var size := (mi.mesh.get_aabb().size * xf.basis.get_scale()).max(Vector3.ONE * 0.08)
		var rb := Scrap.new()
		rb.collision_layer = 4
		rb.collision_mask = 1 | 4
		rb.mass = clampf(size.x * size.y * size.z * 30.0, 0.3, 6.0)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		rb.add_child(cs)
		var holder: Node3D = level.scrap_root if level else get_parent()
		holder.add_child(rb)
		rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * mi.mesh.get_aabb().get_center())
		mi.reparent(rb, true)
		rb.apply_central_impulse((dir * 4.0 + Vector3.UP * 3.0) * rb.mass)
		rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
		parts.erase(mi)
	_shield_parts.clear()
	if is_instance_valid(_shield):
		_shield.queue_free()
	Fx.sparks(global_position + Vector3.UP * 1.0, accent, 20, 7.0)
	Fx.popup(global_position + Vector3.UP * 2.1, "SHIELD OFF!", accent)
	Fx.shake(0.25)
	Audio.play("metal_heavy", global_position)
	# lighter and quicker without the plate
	speed = 1.9
	mass = 1.0
	attack_windup = 0.8
	attack_cooldown = 1.4


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * 1.2, accent, 1.0, 0.3)
