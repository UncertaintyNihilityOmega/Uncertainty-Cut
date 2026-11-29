extends Robot
## Stilt Picker. A fruit-picking robot on two very long telescopic legs, 2.6 m
## tall, swinging a hooked picking pole. The thin lower legs are weak spots:
## two leg hits snap them off and it topples to crawl on its belly at half
## speed, head now at kunai height. The head is a weak spot too.

const LEG_HITS := 2              # hits on the legs before it topples
const HIP_Y := 1.62              # height of the leg pivots
const TOPPLE_DROP := 1.3         # how far the upper body falls (m)
const CRAWL_SPEED := 0.8

var toppled := false
var head: MeshInstance3D         # the head part, read by the unit check
var _upper: Node3D               # everything above the hips; drops when the legs go
var _leg_parts: Array[MeshInstance3D] = []
var _leg_hits := 0
var _step_sign := 1.0
var _lean := 0.0                 # windup progress 0..1


func _init() -> void:
	id = "stilt"
	display_name = "Stilt Picker"
	description = "Tall and wobbly. Hit its thin lower legs twice to topple it, or go for the head."
	min_level = 14
	threat = 1.8
	max_hp = 5.0
	speed = 1.6
	mass = 1.5
	attack_range = 2.2
	attack_windup = 1.0
	attack_cooldown = 1.8
	accent = Color("ffb13b")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	_upper = Node3D.new()
	_upper.name = "Upper"
	body_root.add_child(_upper)
	# pelvis and torso, high above the ground
	part(Mk.box(Vector3(0.5, 0.16, 0.3), joint, Vector3(0, 1.68, 0), Vector3.ZERO, 0.0, 0.5, 0.6), _upper)
	var torso := part(Mk.box(Vector3(0.46, 0.5, 0.32), shell, Vector3(0, 2.0, 0), Vector3.ZERO, 0.0, 0.6, 0.2), _upper)
	torso.name = "Torso"
	part(Mk.box(Vector3(0.48, 0.08, 0.34), rust, Vector3(0, 2.27, 0), Vector3.ZERO, 0.0, 0.7, 0.3), _upper)
	# head with a glowing lens (weak spot)
	head = part(Mk.box(Vector3(0.3, 0.22, 0.28), shell, Vector3(0, 2.42, 0), Vector3.ZERO, 0.0, 0.6, 0.2), _upper, true)
	head.name = "Head"
	part(Mk.box(Vector3(0.24, 0.07, 0.04), accent, Vector3(0, 2.44, -0.15), Vector3.ZERO, 3.0), _upper, true)
	part(Mk.cyl(0.012, 0.1, joint, Vector3(0.09, 2.55, 0), Vector3.ZERO, -1.0, 6), _upper)
	# fruit basket on the back
	part(Mk.box(Vector3(0.4, 0.34, 0.2), teal, Vector3(0, 2.0, 0.27), Vector3.ZERO, 0.0, 0.8, 0.1), _upper)
	part(Mk.sphere(0.09, accent, Vector3(-0.08, 2.2, 0.27), 8, 0.6), _upper)
	part(Mk.sphere(0.08, rust, Vector3(0.1, 2.21, 0.28), 8, 0.2), _upper)
	# long picking-pole arms with hooks
	for side in [-1.0, 1.0]:
		var arm := limb("arm_l" if side < 0 else "arm_r", Vector3(side * 0.32, 2.17, 0), _upper)
		part(Mk.box(Vector3(0.08, 0.5, 0.08), joint, Vector3(0, -0.25, 0), Vector3.ZERO, 0.0, 0.5, 0.6), arm)
		part(Mk.box(Vector3(0.06, 0.5, 0.06), shell, Vector3(0, -0.7, 0), Vector3.ZERO, 0.0, 0.6, 0.2), arm)
		part(Mk.box(Vector3(0.16, 0.08, 0.1), rust, Vector3(0, -1.0, 0)), arm)
	# telescopic stilts: fat upper tube, collar, thin lower leg (weak spot), foot
	for side in [-1.0, 1.0]:
		var leg := limb("stilt_l" if side < 0 else "stilt_r", Vector3(side * 0.1, HIP_Y, 0))
		_leg_part(Mk.box(Vector3(0.2, 0.56, 0.16), joint, Vector3(0, -0.3, 0), Vector3.ZERO, 0.0, 0.5, 0.6), leg, false)
		_leg_part(Mk.cyl(0.11, 0.07, rust, Vector3(0, -0.6, 0), Vector3.ZERO, -1.0, 10, 0.0, 0.7, 0.3), leg, false)
		_leg_part(Mk.box(Vector3(0.13, 0.95, 0.1), shell, Vector3(0, -1.12, 0), Vector3.ZERO, 0.0, 0.5, 0.5), leg, true)
		_leg_part(Mk.sphere(0.08, accent, Vector3(0, -0.85, -0.04), 8, 1.4), leg, true)
		_leg_part(Mk.box(Vector3(0.16, 0.05, 0.28), rust, Vector3(0, -1.6, -0.04)), leg, false)


func _leg_part(mi: MeshInstance3D, parent: Node3D, weak := false) -> void:
	part(mi, parent, weak)
	_leg_parts.append(mi)


func think(dt: float) -> Vector3:
	if state != "windup":
		_lean = 0.0
	return super.think(dt)


## Body pose runs every frame (even while inactive): the topple must always play out.
func _animate(dt: float) -> void:
	super._animate(dt)
	var k := clampf(12.0 * dt, 0.0, 1.0)
	if toppled:
		# the body falls to the floor and drags itself along
		_upper.position.y = lerpf(_upper.position.y, -TOPPLE_DROP, k)
		_upper.rotation.x = lerpf(_upper.rotation.x, -0.12, k)
	else:
		# gentle stilt walk: small strokes, body sways, heavy footfalls
		var moving := state == "walk"
		var swing := sin(_walk_phase) * 0.22 if moving else 0.0
		if limbs.has("stilt_l"):
			limbs["stilt_l"].rotation.x = lerpf(limbs["stilt_l"].rotation.x, swing, 0.3)
		if limbs.has("stilt_r"):
			limbs["stilt_r"].rotation.x = lerpf(limbs["stilt_r"].rotation.x, -swing, 0.3)
		_upper.rotation.z = lerpf(_upper.rotation.z, sin(_walk_phase * 0.5) * 0.05 if moving else 0.0, k)
		_upper.rotation.x = lerpf(_upper.rotation.x, 0.2 * _lean, k)   # rocks back to swing
		if moving:
			var s := signf(sin(_walk_phase))
			if s != _step_sign and s != 0.0:
				_step_sign = s
				if level != null and global_position.distance_to(level.player_feet()) < 8.0:
					Fx.shake(0.03)


func telegraph(progress: float) -> void:
	_lean = progress
	super.telegraph(progress)


func attack_player() -> void:
	Fx.sparks(global_position + -global_transform.basis.z * 1.6 + Vector3.UP * 0.8, accent, 8, 4.0)
	Audio.play("metal_heavy", global_position, -4.0)
	if level and _player_in_reach(0.9):  # on foot you can step back out of reach
		level.hurt_player(damage, self)


## Thin pipes: a leg hit is soft, so legs never kill before they topple.
func modify_damage(dmg: float, h: Dictionary) -> float:
	var p = h.get("part", null)
	if not toppled and p != null and _leg_parts.has(p):
		return dmg * 0.5
	return dmg


func on_hit(h: Dictionary) -> void:
	if toppled:
		return
	var p = h.get("part", null)
	if p == null or not _leg_parts.has(p):
		return
	_leg_hits += 1
	Audio.play("hit_metal", global_position, -4.0)
	if _leg_hits >= LEG_HITS:
		_topple(h)


## The legs snap off as scrap; the upper body drops to the floor.
func _topple(h: Dictionary) -> void:
	toppled = true
	var dir: Vector3 = h.get("dir", Vector3.FORWARD)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else -global_transform.basis.z
	for mi in _leg_parts:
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
		rb.mass = clampf(size.x * size.y * size.z * 30.0, 0.3, 4.0)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		rb.add_child(cs)
		var holder: Node3D = level.scrap_root if level else get_parent()
		holder.add_child(rb)
		rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * mi.mesh.get_aabb().get_center())
		mi.reparent(rb, true)
		rb.apply_central_impulse((dir * 2.5 + Vector3.UP * 2.5) * rb.mass)
		rb.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
		parts.erase(mi)
	_leg_parts.clear()
	for n in ["stilt_l", "stilt_r"]:
		if limbs.has(n):
			(limbs[n] as Node3D).queue_free()
			limbs.erase(n)
	Fx.sparks(global_position + Vector3.UP * 1.0, accent, 20, 7.0)
	Fx.popup(global_position + Vector3.UP * 2.2, "TOPPLED!", accent)
	Fx.shake(0.3)
	Audio.play("metal_heavy", global_position)
	# crawling on its belly: slow, short reach, easier to push around
	speed = CRAWL_SPEED
	attack_range = 1.5
	attack_windup = 0.9
	mass = 1.0
	_upper.rotation.z = 0.0


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * (0.8 if toppled else 2.0), accent, 0.9, 0.3)
