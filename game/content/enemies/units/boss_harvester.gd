extends Robot
## BOSS (level 10). The Grand Harvester: a four-legged orchard harvester mech, 4.5 m tall.
## Walks at you and swipes with two scythe arms. Every few seconds it stops, opens the hopper
## on its back and tips out two Sprocket Scouts. Below half health it throws two guard plates
## off the cockpit, speeds up and harvests faster. The glass cockpit and its glowing core are
## the weak spot; legs and scythe blades are heavily armoured.

const PHASE2_FRACTION := 0.5
const HARVEST_PAUSE := 1.0       # seconds standing still with the hopper open (warning)
const MAX_MINIONS := 4           # live scouts at once; no harvest while at the cap

var phase := 1
var scouts_spawned := 0
var _plates: Array[MeshInstance3D] = []
var _lid: Node3D
var _hopper_glow: MeshInstance3D
var _core: MeshInstance3D
var _harvest_in := 5.0           # seconds of walking until the next harvest (the first one is early)
var _harvest_t := -1.0           # >= 0 while harvesting
var _harvested := false          # scouts of the current harvest already dropped
var _step_sign := 1.0


func _init() -> void:
	id = "boss_harvester"
	display_name = "Grand Harvester"
	description = "Giant orchard harvester. Its legs and scythes are armour: shoot the glass cockpit and the glowing core inside. It tips scouts out of its hopper, and loses its guard plates when hurt."
	min_level = 10
	boss = true
	threat = 99.0  # boss encounter places it; a high value keeps pick_enemies to one boss
	max_hp = 40.0
	speed = 0.8
	mass = 6.0
	attack_range = 3.2
	attack_windup = 1.2
	attack_cooldown = 2.4
	damage = 1
	scale_factor = 1.0
	accent = Color("ffd34d")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	var glass := Color("8fd3c9")
	# four legs: thigh, shin and a flat foot each. The front pair is animated by the base class,
	# the back pair is mirrored in think().
	for lname in ["leg_l", "leg_r", "leg_bl", "leg_br"]:
		var sx := -1.0 if lname.ends_with("l") else 1.0
		var sz := -1.0 if (lname == "leg_l" or lname == "leg_r") else 1.0
		var leg := limb(lname, Vector3(sx * 1.25, 2.4, sz * 1.0))
		part(Mk.box(Vector3(0.4, 1.3, 0.4), joint, Vector3(sx * 0.1, -0.6, 0), Vector3(0, 0, sx * -6.0), 0.0, 0.5, 0.6), leg, false, 4.0)
		part(Mk.box(Vector3(0.34, 1.2, 0.34), shell, Vector3(sx * 0.22, -1.65, 0), Vector3(0, 0, sx * 6.0), 0.0, 0.6, 0.2), leg, false, 4.0)
		part(Mk.box(Vector3(0.7, 0.14, 0.9), rust, Vector3(sx * 0.2, -2.32, -0.08), Vector3.ZERO, 0.0, 0.7, 0.3), leg, false, 2.0)
	# chassis with a rust belly, a top deck and a glowing headlight bar
	var chassis := part(Mk.box(Vector3(2.7, 1.0, 3.0), shell, Vector3(0, 2.9, 0), Vector3.ZERO, 0.0, 0.6, 0.2), null, false, 2.0)
	chassis.name = "Chassis"
	part(Mk.box(Vector3(2.8, 0.22, 3.1), rust, Vector3(0, 2.34, 0), Vector3.ZERO, 0.0, 0.7, 0.3), null, false, 2.0)
	part(Mk.box(Vector3(2.8, 0.14, 3.1), joint, Vector3(0, 3.44, 0), Vector3.ZERO, 0.0, 0.5, 0.6), null, false, 2.0)
	part(Mk.box(Vector3(1.2, 0.2, 0.1), accent, Vector3(0, 2.85, -1.52), Vector3.ZERO, 1.2), null, false, 2.0)
	# front grain header: a low cutter drum on two struts (armour 2, the easy low target)
	var drum := part(Mk.cyl(0.45, 2.3, rust, Vector3(0, 1.1, -1.95), Vector3(0, 0, 90), -1.0, 12, 0.0, 0.7, 0.3), null, false, 2.0)
	drum.name = "Header"
	for side in [-1.0, 1.0]:
		part(Mk.box(Vector3(0.16, 0.2, 1.6), joint, Vector3(side * 0.9, 1.5, -1.3), Vector3(-25, 0, 0), 0.0, 0.5, 0.6), null, false, 2.0)
		part(Mk.box(Vector3(0.12, 0.7, 0.12), accent, Vector3(side * 0.6, 1.1, -2.45), Vector3.ZERO, 0.6), null, false, 2.0)
	# cockpit: glass dome (weak spot) with a glowing core inside, flanked by two guard plates
	part(Mk.cyl(0.8, 0.2, joint, Vector3(0, 3.62, -0.7), Vector3.ZERO, -1.0, 12, 0.0, 0.5, 0.6), null, false, 2.0)
	part(Mk.sphere(0.65, glass, Vector3(0, 3.85, -0.7), 14, 0.35, 0.1, 0.0), null, true, 1.0)
	_core = part(Mk.sphere(0.3, accent, Vector3(0, 3.85, -0.7), 10, 2.5), null, true, 1.0)
	for side in [-1.0, 1.0]:
		var plate := part(Mk.box(Vector3(0.12, 0.95, 1.2), joint, Vector3(side * 0.78, 3.95, -0.6), Vector3(0, side * -12.0, side * 8.0), 0.0, 0.4, 0.8), null, false, 4.0)
		_plates.append(plate)
	part(Mk.cyl(0.08, 0.7, joint, Vector3(0.9, 4.0, 0.8), Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6), null, false, 2.0)
	part(Mk.sphere(0.07, accent, Vector3(0.9, 4.4, 0.8), 6, 2.0))
	# hopper on its back, with a lid that tips open when it harvests
	part(Mk.box(Vector3(1.9, 0.9, 1.1), teal, Vector3(0, 3.95, 1.0), Vector3.ZERO, 0.0, 0.7, 0.2), null, false, 2.0)
	_hopper_glow = part(Mk.box(Vector3(1.5, 0.06, 0.7), accent, Vector3(0, 4.4, 1.0), Vector3.ZERO, 0.2))
	_lid = limb("hopper_lid", Vector3(0, 4.46, 1.55))
	part(Mk.box(Vector3(1.9, 0.08, 1.2), rust, Vector3(0, 0.0, -0.6), Vector3.ZERO, 0.0, 0.7, 0.3), _lid, false, 2.0)
	# two scythe arms: shoulder, upper arm, long blade (armour)
	for side in [-1.0, 1.0]:
		var arm := limb("arm_l" if side < 0 else "arm_r", Vector3(side * 1.55, 3.3, -0.6))
		part(Mk.sphere(0.3, joint, Vector3.ZERO, 8, 0.0, 0.5, 0.6), arm, false, 2.0)
		part(Mk.box(Vector3(0.3, 1.5, 0.3), joint, Vector3(side * 0.1, -0.75, 0), Vector3.ZERO, 0.0, 0.5, 0.6), arm, false, 2.0)
		part(Mk.box(Vector3(0.12, 0.2, 1.9), rust, Vector3(side * 0.1, -1.55, -0.85), Vector3(-10, 0, 0), 0.0, 0.5, 0.7), arm, false, 4.0)
		part(Mk.box(Vector3(0.1, 0.18, 0.9), rust, Vector3(side * 0.1, -1.35, -2.0), Vector3(25, 0, 0), 0.0, 0.5, 0.7), arm, false, 4.0)


func think(dt: float) -> Vector3:
	_check_phase()
	var live := speed_mult() > 0.0
	_mirror_legs()
	var open := 0.0
	var move := Vector3.ZERO
	if _harvest_t >= 0.0:
		# harvesting: stand still, hopper open and glowing, then tip out the scouts
		state = "idle"
		face(level.player_feet(), dt, 2.0)
		if live:
			_harvest_t += dt
		open = clampf(_harvest_t / (HARVEST_PAUSE * 0.5), 0.0, 1.0)
		if int(age * 8.0) % 2 == 0:
			_hopper_glow.material_overlay = Mk.glow(Color(1, 0.8, 0.2, 0.6), 1.5)
		else:
			_hopper_glow.material_overlay = null
		if not _harvested and _harvest_t >= HARVEST_PAUSE * 0.6:
			_harvested = true
			_spawn_scouts()
		if _harvest_t >= HARVEST_PAUSE:
			_harvest_t = -1.0
			_harvest_in = 7.0 if phase == 1 else 5.0
			_hopper_glow.material_overlay = null
	else:
		move = super.think(dt)
		if state == "walk":
			if live:
				_harvest_in -= dt
			_footfall()
			if _harvest_in <= 0.0:
				if _minions_alive() < MAX_MINIONS:
					_harvest_t = 0.0
					_harvested = false
					Audio.play("charge", global_position)
				else:
					_harvest_in = 1.0
	_lid.rotation.x = lerpf(_lid.rotation.x, -1.2 * open, clampf(8.0 * dt, 0.0, 1.0))
	return move


func _mirror_legs() -> void:
	limbs["leg_bl"].rotation.x = -limbs["leg_l"].rotation.x
	limbs["leg_br"].rotation.x = -limbs["leg_r"].rotation.x


func _footfall() -> void:
	var s := signf(sin(_walk_phase))
	if s != _step_sign and s != 0.0:
		_step_sign = s
		if global_position.distance_to(level.player_feet()) < 14.0:
			Fx.shake(0.08)
			Audio.play("thud_heavy", global_position, -8.0)


func _minions_alive() -> int:
	var n := 0
	if station != null:
		for r in station.robots:
			if is_instance_valid(r) and not r.dead and r != self and r.id == "scout":
				n += 1
	return n


func _spawn_scouts() -> void:
	if station == null or not Registry.enemies.has("scout"):
		return
	var back := global_transform.basis.z
	var right := global_transform.basis.x
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var pos := global_position + back * 1.0 + right * side * 2.3
		pos.y = global_position.y + 0.2
		var s := station.spawn_robot("scout", pos, true)
		if s != null:
			scouts_spawned += 1
			Fx.burst(pos + Vector3.UP * 0.5, accent, 0.8, 0.25)
			Fx.sparks(pos + Vector3.UP * 0.5, accent, 8, 3.0)
	Audio.play("boing", global_position)


func attack_player() -> void:
	# the swipe: both scythes sweep down and forward
	for n in ["arm_l", "arm_r"]:
		if limbs.has(n):
			limbs[n].rotation.x = 1.0
	var fwd := -global_transform.basis.z
	Fx.sparks(global_position + fwd * 2.6 + Vector3.UP * 0.3, accent, 14, 5.0)
	Fx.shake(0.15)
	Audio.play("metal_heavy", global_position)
	if level and _player_in_reach(0.9):  # on foot you can step back out of reach
		level.hurt_player(damage, self)


func on_hit(_h: Dictionary) -> void:
	_check_phase()


func _check_phase() -> void:
	if phase == 1 and hp <= max_hp * PHASE2_FRACTION and not dead:
		_enter_phase2()


func _enter_phase2() -> void:
	phase = 2
	speed = 1.2
	_harvest_in = minf(_harvest_in, 5.0)
	# the two guard plates break off the cockpit and tumble away as loose scrap
	for p in _plates:
		if is_instance_valid(p) and parts.has(p):
			Fx.sparks(p.global_position, accent, 14, 6.0)
			_drop_as_scrap(p)
	Audio.play("metal_heavy", global_position)
	Fx.shake(0.3)
	Fx.burst(global_position + Vector3.UP * 3.8, accent, 1.6, 0.4)
	Game.banner("OVERDRIVE")


func telegraph(progress: float) -> void:
	# arms rise (the base class animates them) and the core flares before the swipe
	super.telegraph(progress)
	if progress > 0.0 and is_instance_valid(_core):
		_core.material_overlay = Mk.glow(Color(1, 0.4, 0.1, 0.5 * progress), 2.0)


## Same pattern as the Bulwark's shield: the part leaves the robot as a Scrap body.
func _drop_as_scrap(mi: MeshInstance3D) -> void:
	for c in mi.get_children():
		if c is Area3D:
			c.queue_free()
	var xf := mi.global_transform
	var size := (mi.mesh.get_aabb().size * xf.basis.get_scale()).max(Vector3.ONE * 0.08)
	var rb := Scrap.new()
	rb.collision_layer = 4
	rb.collision_mask = 1 | 4
	rb.mass = clampf(size.x * size.y * size.z * 30.0, 0.5, 6.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	rb.add_child(cs)
	var holder: Node3D = level.scrap_root if level else get_parent()
	holder.add_child(rb)
	var out := mi.global_position - global_position
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else global_transform.basis.x
	rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * mi.mesh.get_aabb().get_center())
	mi.reparent(rb, true)
	rb.apply_central_impulse((out * 4.0 + Vector3.UP * 3.0) * rb.mass)
	rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	parts.erase(mi)


func on_death(_how: String) -> void:
	Fx.burst(global_position + Vector3.UP * 3.0, accent, 2.5, 0.5)
	Fx.shake(0.4)
	Audio.play("explode", global_position)
