extends ElementDef
## Spore: a throw dusted with drifting seed-spores. A hit leaves a pale cloud that poisons every
## robot inside it for a few seconds. Clouds never stack damage on one robot, and only four
## clouds live at once (the oldest is freed first).

const CLOUD_RADIUS := 2.0
const CLOUD_SECONDS := 4.0
const TICK_EVERY := 0.5
const TICK_DAMAGE := 0.4
const MAX_CLOUDS := 4
const SPORE_PURPLE := Color("a46bff")


func _init() -> void:
	id = "spore"
	display_name = "Spore Infusion"
	description = "Seeds that burst into a drifting cloud. Hits leave a spore haze that poisons every robot standing in it."
	effects = ["Spore cloud: robots within %d m take %.1f damage every %.1f s for %d s" % [int(CLOUD_RADIUS), TICK_DAMAGE, TICK_EVERY, int(CLOUD_SECONDS)], "Clouds do not stack on one robot, at most %d at once" % MAX_CLOUDS, "Extra pieces (bees, darts, splits) leave no cloud"]
	unlock_level = 44
	color = Color("b0d06a")
	damage_mult = 0.85


func decorate(visual: Node3D) -> void:
	visual.add_child(Mk.glowing(Mk.sphere(0.11, color), Color(0.69, 0.82, 0.42, 0.45), 2.0))
	visual.add_child(Mk.glowing(Mk.torus(0.15, 0.18, SPORE_PURPLE, Vector3.ZERO, Vector3(90, 0, 0)), Color(0.64, 0.42, 1.0, 0.4), 1.6))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot", null)
	if r == null or not is_instance_valid(r) or r.is_projectile:
		return
	if p != null and p.data.get("child", false):
		return
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	var owner_id: String = p.owner_id if p != null else str(h.get("weapon", ""))
	# at most MAX_CLOUDS alive: free the oldest
	var alive: Array = []
	for c in lvl.get_meta("spore_clouds", []) as Array:
		if is_instance_valid(c) and not (c as Node).is_queued_for_deletion():
			alive.append(c)
	while alive.size() >= MAX_CLOUDS:
		var old: Node = alive.pop_front()
		old.queue_free()
	var cloud := Cloud.new()
	cloud.radius = CLOUD_RADIUS * Skills.mult("area_size")         # engine buff keys: area size ...
	cloud.life = CLOUD_SECONDS
	cloud.every = TICK_EVERY
	cloud.tick_damage = TICK_DAMAGE * Skills.mult("poison_damage")  # ... and poison damage
	cloud.weapon_id = owner_id
	cloud.tint = color
	cloud.tint2 = SPORE_PURPLE
	lvl.shots_root.add_child(cloud)
	cloud.global_position = h.get("pos", r.global_position + Vector3.UP)
	alive.append(cloud)
	lvl.set_meta("spore_clouds", alive)
	Fx.burst(cloud.global_position, color, 0.8, 0.25)
	Audio.play("hiss", cloud.global_position, -8.0)


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 6, 3.0)


## One translucent purple-green haze. Built once, only the scale and alpha move; it ticks every 0.5 s.
class Cloud extends Node3D:
	var radius := 2.0
	var life := 4.0
	var every := 0.5
	var tick_damage := 0.4
	var weapon_id := ""
	var tint := Color("b0d06a")
	var tint2 := Color("a46bff")
	var _t := 0.0
	var _next := 0.5
	var _outer: StandardMaterial3D
	var _inner: StandardMaterial3D
	var _body: Node3D

	func _ready() -> void:
		add_to_group("spore_cloud")
		_body = Node3D.new()
		add_child(_body)
		_outer = _haze(radius, tint)
		_inner = _haze(radius * 0.6, tint2)

	func _haze(r: float, c: Color) -> StandardMaterial3D:
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 20
		sm.rings = 10
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(c, 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(mi)
		return m

	func _process(dt: float) -> void:
		_t += dt
		var fade := clampf((life - _t) / 0.8, 0.0, 1.0)
		var grow := clampf(_t / 0.25, 0.08, 1.0)
		_outer.albedo_color = Color(tint, 0.16 * fade)
		_inner.albedo_color = Color(tint2, 0.13 * fade)
		_body.scale = Vector3.ONE * grow * (1.0 + 0.04 * sin(_t * 3.0))
		while _t >= _next and _next <= life:
			_next += every
			_tick()
		if _t >= life:
			queue_free()

	func _tick() -> void:
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl):
			return
		for r in lvl.robots_near(global_position, radius):
			if not is_instance_valid(r) or r.dead or r.is_projectile:
				continue
			var centre: Vector3 = r.global_position + Vector3.UP * (0.9 * r.scale_factor)
			if centre.distance_to(global_position) > radius:
				continue
			# clouds do not stack: a robot is poisoned at most once per tick time
			if r.age < float(r.get_meta("spore_ready", -1.0)):
				continue
			r.set_meta("spore_ready", r.age + every * 0.9)
			Fx.sparks(centre, tint, 3, 1.2)
			r.take_hit({"pos": centre, "dir": Vector3.UP, "normal": Vector3.UP, "damage": tick_damage,
				"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r,
				"projectile": null, "killed": false, "sharp": false, "weapon": weapon_id})
