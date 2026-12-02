extends ElementDef
## Storm: a bottled thunderhead. A hit robot is struck and the lightning leaps
## on to the two nearest robots around it, shocking each for a moment. Best
## against crowds; each jump is weaker than the throw that started it.

const CHAIN_RANGE := 4.5      # metres from the robot that was hit
const CHAIN_TARGETS := 2
const CHAIN_DAMAGE := 0.8     # at most; a jump deals CHAIN_SHARE of the hit that started it
const CHAIN_SHARE := 0.6      # so bees, darts and other small hits do not chain 0.8 each
const SHOCK_SECONDS := 0.5
const BOLT_SECONDS := 0.12


func _init() -> void:
	id = "storm"
	display_name = "Storm Infusion"
	description = "A bottled thunderhead. Every hit sends lightning leaping to the two nearest robots, shocking them stiff for a moment."
	effects = ["Chain lightning: jumps to %d robots within %.1f m" % [CHAIN_TARGETS, CHAIN_RANGE], "Each jump deals %d%% of the hit (at most %.1f) and shocks the robot stiff for %.1f s" % [int(CHAIN_SHARE * 100), CHAIN_DAMAGE, SHOCK_SECONDS]]
	unlock_level = 11
	color = Color("b48cff")
	damage_mult = 0.9


func decorate(visual: Node3D) -> void:
	visual.add_child(Mk.glowing(Mk.sphere(0.1, color), Color(0.71, 0.55, 1.0, 0.4), 2.5))
	# a small crossed spark of two thin glowing bars
	visual.add_child(Mk.glowing(Mk.box(Vector3(0.02, 0.3, 0.02), color, Vector3.ZERO, Vector3(0, 0, 30)), Color(0.8, 0.7, 1.0, 0.8), 3.0))
	visual.add_child(Mk.glowing(Mk.box(Vector3(0.3, 0.02, 0.02), color, Vector3.ZERO, Vector3(0, 0, 30)), Color(0.8, 0.7, 1.0, 0.8), 3.0))


func on_hit(_p: Projectile, h: Dictionary) -> void:
	var lvl: Level = Game.level
	if lvl == null:
		return
	var src: Robot = h.robot
	var from: Vector3 = h.pos
	# the nearest other robots around the one that was hit
	var found: Array = []
	for r in lvl.robots_near(from, CHAIN_RANGE):
		if r == src or not is_instance_valid(r) or r.dead:
			continue
		var d: float = r.global_position.distance_to(from)
		if d <= CHAIN_RANGE:
			found.append([d, r])
	if found.is_empty():
		return
	found.sort_custom(func(a, b): return a[0] < b[0])
	var jump_dmg: float = minf(CHAIN_DAMAGE, float(h.get("damage", 0.0)) * CHAIN_SHARE)
	Audio.play("zap", from, -3.0)
	Fx.burst(from, color, 0.9, 0.2)
	for i in mini(CHAIN_TARGETS, found.size()):
		var r: Robot = found[i][1]
		var to: Vector3 = r.global_position + Vector3.UP * (1.0 * r.scale_factor)
		var dir: Vector3 = (to - from).normalized()
		r.take_hit({"pos": to, "dir": dir, "normal": -dir, "damage": jump_dmg * (2.0 if r.has_meta("wet_until") and float(r.get_meta("wet_until")) > r.age else 1.0), "knockback": 0.0,
			"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": null, "killed": false})
		if is_instance_valid(r) and not r.dead:
			r.add_status("shock", SHOCK_SECONDS)
		_draw_bolt(lvl, from, to)
		for k in 4:
			Fx.sparks(from.lerp(to, (k + 1) / 5.0), color, 2, 2.5)


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 5, 3.0)


## A two-piece jagged bolt that lives for a blink and then frees itself.
func _draw_bolt(lvl: Level, a: Vector3, b: Vector3) -> void:
	var dir: Vector3 = b - a
	if dir.length() < 0.05:
		return
	var side: Vector3 = dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	var mid: Vector3 = a.lerp(b, 0.5) + side.normalized() * 0.25 * signf(sin(a.x * 7.0 + a.z * 3.0))
	var bolt := Node3D.new()
	lvl.add_child(bolt)
	_segment(bolt, a, mid)
	_segment(bolt, mid, b)
	var tw := lvl.create_tween()
	tw.tween_interval(BOLT_SECONDS)
	tw.tween_callback(bolt.queue_free)


func _segment(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var seg_len: float = a.distance_to(b)
	if seg_len < 0.02:
		return
	var seg := Mk.glowing(Mk.box(Vector3(0.05, 0.05, seg_len), color), Color(0.8, 0.7, 1.0), 3.5)
	parent.add_child(seg)
	var fwd: Vector3 = (b - a).normalized()
	var up := Vector3.UP if absf(fwd.y) < 0.98 else Vector3.RIGHT
	seg.global_transform = Transform3D(Basis.looking_at(fwd, up), a.lerp(b, 0.5))
