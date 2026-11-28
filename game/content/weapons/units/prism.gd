extends WeaponDef
## Prism Shard: a cut-glass prism on a brass cap. It stops inside the robot it
## hits and bends the light out of it in three coloured beams, each one jumping
## to another robot nearby. A crowd opener that needs robots to stand together.

const BEAM_TARGETS := 3
const BEAM_RANGE := 9.0       # metres from the robot that was hit
const BEAM_DAMAGE := 0.7      # per beam; three beams add 2.1 on top of the hit
const BEAM_SECONDS := 0.15
const BEAM_COLORS := [Color("ff5a5a"), Color("6dff7a"), Color("5aa8ff")]


func _init() -> void:
	id = "prism"
	display_name = "Prism Shard"
	description = "A cut-glass prism that bends light. Every robot it strikes shoots three beams at the robots around it."
	effects = ["Refract: a hit splits into %d beams to the nearest other robots within %d m" % [BEAM_TARGETS, int(BEAM_RANGE)], "Each beam deals %.1f damage instantly and never misses" % BEAM_DAMAGE]
	unlock_level = 27
	category = "special"
	sharp = 1                   # cut glass
	speed = 48.0
	gravity = 1.0
	damage = 1.8                # single target 3.6 dps; beams only add in a crowd (up to 7.8)
	knockback = 2.0
	cooldown = 0.5
	stick = false
	spin = 6.0
	spin_axis = Vector3.FORWARD
	align_to_velocity = true
	hit_radius = 0.12
	color = Color("9be8ff")
	trail_color = Color(0.7, 0.95, 1.0, 0.6)
	sound_throw = "throw_light"
	sound_hit = "crystal"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var glass := Color(0.6, 0.93, 1.0, 0.6)
	var brass := Color("f2b33d")
	# the prism: a three-sided glass bar pointing along -Z
	root.add_child(Mk.cyl(0.07, 0.42, glass, Vector3(0, 0, -0.1), Vector3(90, 0, 0), -1.0, 3, 0.8, 0.1, 0.1))
	# a pointed glass tip
	root.add_child(Mk.cone(0.07, 0.14, Color(0.75, 0.97, 1.0, 0.8), Vector3(0, 0, -0.38), Vector3(-90, 0, 0), 3))
	# brass cap and a short grip behind it
	root.add_child(Mk.cyl(0.085, 0.05, brass, Vector3(0, 0, 0.12), Vector3(90, 0, 0), -1.0, 3, 0.0, 0.3, 0.8))
	root.add_child(Mk.cyl(0.02, 0.12, Color("5b7a4a"), Vector3(0, 0, 0.2), Vector3(90, 0, 0), -1.0, 8))
	# a small rainbow glint inside the glass
	root.add_child(Mk.glowing(Mk.box(Vector3(0.02, 0.02, 0.3), Color("ffd0f0"), Vector3(0, 0, -0.1)), Color(1.0, 0.85, 0.95, 0.8), 2.5))
	return root


func on_hit(p: Projectile, h: Dictionary) -> void:
	var lvl: Level = Game.level
	if lvl == null:
		return
	var src: Robot = h.robot
	var from: Vector3 = h.pos
	var found: Array = []
	for r in lvl.robots_near(from, BEAM_RANGE):
		if r == src or not is_instance_valid(r) or r.dead:
			continue
		found.append([r.global_position.distance_to(from), r])
	if found.is_empty():
		return
	found.sort_custom(func(a, b): return a[0] < b[0])
	Audio.play("crystal", from, -2.0)
	for i in mini(BEAM_TARGETS, found.size()):
		var r: Robot = found[i][1]
		var col: Color = BEAM_COLORS[i % BEAM_COLORS.size()]
		var to: Vector3 = r.global_position + Vector3.UP * (1.0 * r.scale_factor)
		var dir: Vector3 = (to - from).normalized()
		r.take_hit({"pos": to, "dir": dir, "normal": -dir, "damage": BEAM_DAMAGE * p.damage_mult, "knockback": 0.0,
			"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": null, "killed": false, "sharp": true})
		_draw_beam(lvl, from, to, col)
		Fx.sparks(to, col, 4, 3.0)


## A thin glowing bar stretched between two points; it frees itself after a blink.
func _draw_beam(lvl: Level, a: Vector3, b: Vector3, col: Color) -> void:
	var seg_len: float = a.distance_to(b)
	if seg_len < 0.05:
		return
	var beam := Mk.glowing(Mk.box(Vector3(0.05, 0.05, seg_len), col), Color(col.r, col.g, col.b, 0.9), 3.5)
	lvl.add_child(beam)
	var fwd: Vector3 = (b - a).normalized()
	var up := Vector3.UP if absf(fwd.y) < 0.98 else Vector3.RIGHT
	beam.global_transform = Transform3D(Basis.looking_at(fwd, up), a.lerp(b, 0.5))
	var tw := lvl.create_tween()
	tw.tween_interval(BEAM_SECONDS)
	tw.tween_callback(beam.queue_free)
