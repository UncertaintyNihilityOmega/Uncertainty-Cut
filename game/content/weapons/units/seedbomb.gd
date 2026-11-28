extends WeaponDef
## Seed Bomb: a fat seed pod with a glowing fuse sprout. Lobbed in an arc, it
## bursts on the first thing it touches (robot, floor or wall) and the blast
## catches everything standing close. Built for crowds, weak against one target.

const BLAST_RADIUS := 2.6     # metres, under the 3.5 m cap
const BLAST_DAMAGE := 2.4     # to every robot except the one the pod hit directly
const BLAST_KNOCKBACK := 8.0
const BLAST_COLOR := Color("9fd36a")


func _init() -> void:
	id = "seedbomb"
	display_name = "Seed Bomb"
	description = "A fat seed pod with a glowing fuse sprout. It bursts the moment it lands and blasts every robot standing close together."
	unlock_level = 8
	category = "explosive"
	speed = 22.0
	gravity = 13.0
	damage = 1.0
	knockback = 3.0
	cooldown = 0.75
	lifetime = 3.0
	stick = false
	spin = 6.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.2
	color = Color("9fd36a")
	trail_color = Color(0.7, 1.0, 0.45, 0.55)
	sound_throw = "throw_heavy"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var husk := Color("6f8f3a")
	var gold := Color("f2b33d")
	# the pod itself: a plump green seed with a darker husk band round the middle
	root.add_child(Mk.sphere(0.15, color, Vector3(0, 0, -0.04), 14, 0.0, 0.6))
	root.add_child(Mk.torus(0.135, 0.17, husk, Vector3(0, 0, -0.04), Vector3(90, 0, 0), 0.0, 0.7))
	# two husk ribs crossing over the pod
	root.add_child(Mk.box(Vector3(0.03, 0.34, 0.03), husk, Vector3(0, 0, -0.04), Vector3.ZERO, 0.0, 0.7))
	root.add_child(Mk.box(Vector3(0.34, 0.03, 0.03), husk, Vector3(0, 0, -0.04), Vector3.ZERO, 0.0, 0.7))
	# brass collar and the fuse sprout out the back
	root.add_child(Mk.cyl(0.06, 0.05, gold, Vector3(0, 0, 0.12), Vector3(90, 0, 0), -1.0, 10, 0.0, 0.3, 0.8))
	root.add_child(Mk.cyl(0.012, 0.16, Color("5b7a4a"), Vector3(0, 0, 0.22), Vector3(90, 0, 0), -1.0, 6))
	# two sprout leaves
	root.add_child(Mk.prism(Vector3(0.07, 0.1, 0.012), Color("7ee06a"), Vector3(0.04, 0.0, 0.26), Vector3(90, 0, -60), 0.0, 0.6))
	root.add_child(Mk.prism(Vector3(0.07, 0.1, 0.012), Color("7ee06a"), Vector3(-0.04, 0.0, 0.26), Vector3(90, 0, 60), 0.0, 0.6))
	# glowing fuse bud
	root.add_child(Mk.glowing(Mk.sphere(0.035, Color("ffb13b"), Vector3(0, 0, 0.32)), Color(1.0, 0.75, 0.25), 2.5))
	return root


func on_hit(p: Projectile, _h: Dictionary) -> void:
	_burst(p)


func on_world_hit(p: Projectile, _res: Dictionary) -> bool:
	_burst(p)
	return true


func on_expire(p: Projectile) -> void:
	_burst(p)


## One blast per pod, whichever of the three endings comes first.
func _burst(p: Projectile) -> void:
	if p.data.get("burst", false):
		return
	p.data["burst"] = true
	var at := p.global_position
	p.explode(BLAST_RADIUS, BLAST_DAMAGE, BLAST_KNOCKBACK, BLAST_COLOR)
	Fx.sparks(at, BLAST_COLOR, 5, 4.0)
	Audio.play("wood_break", at, -3.0)
	p.finish()
