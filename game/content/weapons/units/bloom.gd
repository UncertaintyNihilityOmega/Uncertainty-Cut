extends ElementDef
## Bloom: a throw that leaves flowers behind. A robot scrapped by a bloom-infused hit drops a
## pink petal that floats for a while. Walk into it and it heals a quarter heart; four quarters
## make a whole heart. Eight petals at most, the oldest is freed first.

const PETAL_SECONDS := 10.0
const PICKUP_RADIUS := 1.2
const MAX_PETALS := 8
const FLOAT_HEIGHT := 0.5


func _init() -> void:
	id = "bloom"
	display_name = "Bloom Infusion"
	description = "A throw wrapped in blossom. Robots it scraps drop a petal, and walking through it mends a little of your heart."
	effects = ["Petal: a scrapped robot drops a petal for %d s, a quarter heart when you touch it" % int(PETAL_SECONDS), "Four petals heal a whole heart, at most %d petals at once" % MAX_PETALS, "Extra pieces (bees, darts, splits) drop no petals"]
	unlock_level = 47
	color = Color("ff9ec8")
	damage_mult = 0.9


func decorate(visual: Node3D) -> void:
	visual.add_child(Mk.glowing(Mk.sphere(0.1, color), Color(1.0, 0.62, 0.78, 0.45), 2.0))
	visual.add_child(Mk.glowing(Mk.torus(0.14, 0.17, Color("ffd9ea"), Vector3.ZERO, Vector3(90, 0, 0)), Color(1.0, 0.85, 0.92, 0.35), 1.6))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot", null)
	if r == null or not is_instance_valid(r) or r.is_projectile:
		return
	if p != null and p.data.get("child", false):
		return
	if not bool(h.get("killed", false)):
		return
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	# at most MAX_PETALS alive: free the oldest
	var alive: Array = []
	for n in lvl.get_meta("bloom_petals", []) as Array:
		if is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			alive.append(n)
	while alive.size() >= MAX_PETALS:
		var old: Node = alive.pop_front()
		old.queue_free()
	var petal := Petal.new()
	petal.life = PETAL_SECONDS
	petal.pickup_radius = PICKUP_RADIUS
	petal.tint = color
	lvl.shots_root.add_child(petal)
	petal.global_position = r.global_position + Vector3.UP * FLOAT_HEIGHT
	petal.anchor()
	alive.append(petal)
	lvl.set_meta("bloom_petals", alive)
	Fx.burst(petal.global_position, color, 0.8, 0.3)


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 6, 3.0)


## One floating flower. Built once; it bobs and turns, looks for the player every 0.1 s and frees itself.
class Petal extends Node3D:
	var life := 10.0
	var pickup_radius := 1.2
	var tint := Color("ff9ec8")
	var _t := 0.0
	var _scan := 0.0
	var _anchor_y := 0.0
	var _body: Node3D

	func _ready() -> void:
		add_to_group("bloom_petal")
		_body = Node3D.new()
		add_child(_body)
		_body.add_child(Mk.sphere(0.05, Color("ffd34d"), Vector3.ZERO, 8, 1.2))
		for i in 5:
			var a := TAU * i / 5.0
			var pt := Mk.sphere(0.06, tint, Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), 8, 0.8)
			pt.scale = Vector3(1.5, 0.35, 0.8)
			pt.rotation.y = -a
			_body.add_child(pt)
		_body.add_child(Mk.glowing(Mk.torus(0.17, 0.19, tint, Vector3.ZERO, Vector3(90, 0, 0)), Color(1.0, 0.62, 0.78, 0.3), 1.2))
		_body.rotation.x = 0.35

	## Called once the petal is placed: the height it bobs around.
	func anchor() -> void:
		_anchor_y = global_position.y

	func _process(dt: float) -> void:
		_t += dt
		global_position.y = _anchor_y + 0.06 * sin(_t * 3.0)
		_body.rotation.y += dt * 1.6
		_body.scale = Vector3.ONE * maxf(0.2, clampf((life - _t) / 1.5, 0.0, 1.0))
		_scan -= dt
		if _scan <= 0.0:
			_scan = 0.1
			_look_for_player()
		if _t >= life:
			queue_free()

	func _look_for_player() -> void:
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl) or lvl.finished:
			return
		if global_position.y < lvl.kill_y:
			queue_free()
			return
		if lvl.hearts >= lvl.max_hearts:
			return   # nothing to mend: the petal waits
		if (lvl.player_feet() + Vector3.UP * 0.9).distance_to(global_position) > pickup_radius:
			return
		# a quarter heart per petal, four make one heart
		var q: int = int(lvl.get_meta("bloom_quarters", 0)) + 1
		if q >= 4:
			q = 0
			lvl.hearts = mini(lvl.hearts + 1, lvl.max_hearts)
			Fx.popup(global_position + Vector3.UP * 0.5, "+1♥", Color("ff9ec8"))
		else:
			Fx.popup(global_position + Vector3.UP * 0.5, "+¼♥", Color("ff9ec8"))
		lvl.set_meta("bloom_quarters", q)
		Fx.burst(global_position, tint, 0.9, 0.3)
		Audio.play("heal", global_position, -4.0)
		queue_free()
