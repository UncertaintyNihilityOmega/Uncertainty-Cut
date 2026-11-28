extends ElementDef
## Vine: a living seed. A hit wraps the robot in roots that pin it in place and
## poison it a little. A seed that lands on the floor sprouts a vine snare that
## roots any robot walking into it, so it also fences a lane.

const ROOT_SECONDS := 1.4
const BOSS_ROOT_SECONDS := 0.7       # big machines snap the roots sooner
const REGROW_SECONDS := 1.0          # after the roots let go, hits cannot root that robot again for this long
const POISON_DPS := 0.6
const POISON_SECONDS := 3.0
const SNARE_RADIUS := 1.5            # metres, centre to the edge where it grabs
const SNARE_SECONDS := 4.0
const MAX_SNARES := 3                # alive at once, so a fast thrower cannot carpet the floor


func _init() -> void:
	id = "vine"
	display_name = "Vine Infusion"
	description = "A living seed. Hits root robots in place and poison them, and seeds that land on the floor sprout a snare."
	effects = ["Root: robots are held in place for %.1f s (bosses %.1f s)" % [ROOT_SECONDS, BOSS_ROOT_SECONDS], "Poison: %.1f damage per second for %d s" % [POISON_DPS, POISON_SECONDS], "Snare: seeds that land on the floor sprout a %.1f m snare for %d s (up to %d at once)" % [SNARE_RADIUS, SNARE_SECONDS, MAX_SNARES]]
	unlock_level = 23
	color = Color("7ee06a")
	damage_mult = 0.9


func decorate(visual: Node3D) -> void:
	# a glowing seed with two small glowing leaves sprouting from it
	visual.add_child(Mk.glowing(Mk.sphere(0.1, color), Color(0.5, 0.9, 0.4, 0.5), 2.0))
	visual.add_child(Mk.glowing(Mk.prism(Vector3(0.1, 0.14, 0.015), color, Vector3(0.07, 0.09, 0.0), Vector3(0, 0, -50)), Color(0.5, 0.9, 0.4, 0.6), 1.8))
	visual.add_child(Mk.glowing(Mk.prism(Vector3(0.1, 0.14, 0.015), color, Vector3(-0.07, 0.09, 0.0), Vector3(0, 0, 50)), Color(0.5, 0.9, 0.4, 0.6), 1.8))


func on_hit(_p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.robot
	if not is_instance_valid(r) or r.dead:
		return
	# roots once, then a short break, so a fast thrower cannot pin a robot (or a boss) forever
	if r.age >= float(r.get_meta("vine_root_ready", -1.0)):
		var secs: float = BOSS_ROOT_SECONDS if r.boss else ROOT_SECONDS
		r.add_status("root", secs)
		r.set_meta("vine_root_ready", r.age + secs + REGROW_SECONDS)
	r.add_status("poison", POISON_SECONDS, {"dps": POISON_DPS})
	Fx.burst(h.pos, color, 0.8, 0.3)
	Audio.play("vine", h.pos, -4.0)


func on_world_hit(p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 5, 3.0)
	# only floors grow snares, only thrown items (not bees or other children) and not too many
	var normal: Vector3 = res.normal
	var lvl: Level = Game.level
	if lvl == null or normal.y < 0.7 or p.data.get("is_bee", false) or p.data.get("child", false) or p.data.get("vine_snare", false):
		return
	p.data["vine_snare"] = true
	if lvl.get_tree().get_nodes_in_group("vine_snares").size() >= MAX_SNARES:
		return
	var snare := Snare.new()
	snare.radius = SNARE_RADIUS
	snare.seconds = SNARE_SECONDS
	snare.color = color
	lvl.add_child(snare)
	snare.global_position = Vector3(res.position) + Vector3.UP * 0.02
	Audio.play("vine", res.position, -2.0)


## The snare on the floor: a ring of green tendrils that roots every robot that
## walks into it, once each, then withers away.
class Snare extends Node3D:
	var radius := 1.5
	var seconds := 4.0
	var color := Color("7ee06a")
	var _t := 0.0
	var _grabbed: Array = []
	var _ring: Node3D

	func _ready() -> void:
		add_to_group("vine_snares")
		_ring = Node3D.new()
		add_child(_ring)
		var dark := Color("3f8a38")
		# tendrils: cones leaning outward round the rim, and a few short ones near the middle
		for i in 10:
			var a: float = i * TAU / 10.0
			var r: float = radius * 0.8
			var cone := Mk.cone(0.07, 0.5 + 0.1 * float(i % 3), dark if i % 2 == 0 else color, Vector3(sin(a) * r, 0.22, cos(a) * r), Vector3.ZERO, 6)
			_ring.add_child(cone)
		_ring.add_child(Mk.torus(radius * 0.72, radius * 0.86, dark, Vector3(0, 0.03, 0), Vector3.ZERO, 0.0, 0.8))
		_ring.add_child(Mk.glowing(Mk.torus(radius * 0.4, radius * 0.46, color, Vector3(0, 0.05, 0), Vector3.ZERO), Color(0.5, 0.9, 0.4, 0.5), 1.5))
		_ring.scale = Vector3(0.1, 0.1, 0.1)

	func _physics_process(dt: float) -> void:
		_t += dt
		if _t >= seconds:
			queue_free()
			return
		# grow in quickly, shrink away at the end
		var s: float = clampf(minf(_t / 0.3, (seconds - _t) / 0.5), 0.05, 1.0)
		_ring.scale = Vector3(s, s, s)
		var lvl: Level = Game.level
		if lvl == null or _t < 0.15:
			return
		for r in lvl.robots_near(global_position, radius):
			if not is_instance_valid(r) or r.dead or _grabbed.has(r):
				continue
			if absf(r.global_position.y - global_position.y) > 1.5:
				continue
			_grabbed.append(r)
			r.add_status("root", 1.4 if not r.boss else 0.7)
			Fx.burst(r.global_position + Vector3.UP * 0.4, color, 0.8, 0.3)
			Audio.play("vine", r.global_position, -3.0)
