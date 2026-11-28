extends WeaponDef
## Clockwork Mallet: a brass gear-hammer on a reed handle. Slow, tumbling arc
## and a huge shove: built for knocking robots off the edge of the platform.

const SHOVE_RADIUS := 1.2     # robots this close to the impact get a smaller shove
const SHOVE_FORCE := 4.0


func _init() -> void:
	id = "mallet"
	display_name = "Clockwork Mallet"
	description = "A brass gear-hammer that tumbles through a high arc. Hits so hard that robots fly backward, so aim for the edge of the platform."
	effects = ["Shockwave: robots within %.1f m of the hit are shoved too (force %d)" % [SHOVE_RADIUS, SHOVE_FORCE], "Built for ring-outs: knock robots off the platform edge"]
	unlock_level = 6
	category = "blunt"
	speed = 26.0
	gravity = 11.0
	damage = 2.5
	knockback = 13.0
	cooldown = 0.6
	stick = false
	bounces = 1
	bounce_keep = 0.4
	spin = 14.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.18
	color = Color("f2b33d")
	trail_color = Color(1.0, 0.85, 0.45, 0.55)
	sound_throw = "throw_heavy"
	sound_hit = "thud_heavy"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var brass := Color("f2b33d")
	var dark := Color("b9801f")
	# gear head: a drum on the X axis ringed with six teeth, with amber caps on the faces
	root.add_child(Mk.cyl(0.1, 0.2, brass, Vector3(0, 0, -0.22), Vector3(0, 0, 90), -1.0, 16, 0.0, 0.3, 0.85))
	for k in 6:
		var a := k * 60.0
		var pos := Vector3(0, 0.115 * cos(deg_to_rad(a)), -0.22 + 0.115 * sin(deg_to_rad(a)))
		root.add_child(Mk.box(Vector3(0.2, 0.045, 0.05), dark, pos, Vector3(a, 0, 0), 0.0, 0.35, 0.8))
	for s in [-1.0, 1.0]:
		root.add_child(Mk.cyl(0.045, 0.012, Color("ffb13b"), Vector3(s * 0.106, 0, -0.22), Vector3(0, 0, 90), -1.0, 10, 0.8))
	# reed handle with a brass pommel ring
	root.add_child(Mk.cyl(0.024, 0.5, Color("5b7a4a"), Vector3(0, 0, 0.0), Vector3(90, 0, 0), -1.0, 8))
	root.add_child(Mk.torus(0.022, 0.045, brass, Vector3(0, 0, 0.26), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	return root


func on_hit(_p: Projectile, h: Dictionary) -> void:
	Fx.shake(0.25)
	Fx.sparks(h.pos, color, 8, 4.0)
	var hit_robot: Robot = h.robot
	var lvl: Level = Game.level
	if lvl == null:
		return
	# a small shockwave shoves robots standing right next to the one that was hit
	for other in lvl.robots_near(h.pos, SHOVE_RADIUS):
		if other == hit_robot:
			continue
		var away: Vector3 = other.global_position - h.pos
		away.y = 0.0
		if away.length() < 0.05:
			away = Vector3(h.dir.x, 0.0, h.dir.z)
		other.vel += away.normalized() * SHOVE_FORCE / other.mass + Vector3.UP * 0.8


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.vel.length() > 8.0 and not p.spent:
		Fx.sparks(res.position, color, 4, 2.5)
		Fx.shake(0.08)
	return false
