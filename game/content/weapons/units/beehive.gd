extends WeaponDef
## Beehive: a woven straw skep. Lobbed in an arc, it bursts the moment it touches
## anything and lets out five bees that each hunt the nearest robot. Throw it at
## the floor between robots and let the swarm sort them out.

const BEE_COUNT := 5              # under the 6-child cap
const BEE_SPEED := 14.0
const BEE_LIFETIME := 2.5
const BEE_DAMAGE := 0.5
const BEE_STEER := 6.0            # rad/s the bees can turn toward a target
const RETARGET_EVERY := 0.2       # seconds between target searches
const BEE_RANGE := 30.0
const BURST_COLOR := Color("ffd24a")

var bee_def: Bee = Bee.new()      # one shared def for every bee (state lives in p.data)


func _init() -> void:
	id = "beehive"
	display_name = "Beehive"
	description = "A woven straw hive that bursts on impact into a swarm of little bees. Each bee hunts the nearest robot, even around cover."
	effects = ["Bursts into %d bees on impact" % BEE_COUNT, "Each bee hunts the nearest robot within %d m for %.1f s, %.1f damage per sting" % [BEE_RANGE, BEE_LIFETIME, BEE_DAMAGE]]
	sharp = 0
	unlock_level = 21
	category = "special"
	speed = 24.0
	gravity = 10.0
	damage = 1.0
	knockback = 3.0
	cooldown = 0.8
	lifetime = 4.0
	stick = false
	spin = 7.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.0            # a ray: a 0.22 m sphere burst ~1.5 m short of the aimed floor point
	color = Color("e0b04a")
	trail_color = Color(1.0, 0.85, 0.35, 0.55)
	sound_throw = "throw_heavy"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var straw := Color("e0b04a")
	var dark := Color("b8832c")
	var wood := Color("5b7a4a")
	# a skep standing on its side so the entrance faces forward (-Z); tiers get smaller toward the back
	root.add_child(Mk.cyl(0.17, 0.12, straw, Vector3(0, 0, -0.1), Vector3(90, 0, 0), 0.15, 14, 0.0, 0.9))
	root.add_child(Mk.cyl(0.15, 0.1, dark, Vector3(0, 0, 0.0), Vector3(90, 0, 0), 0.12, 14, 0.0, 0.9))
	root.add_child(Mk.cyl(0.12, 0.09, straw, Vector3(0, 0, 0.09), Vector3(90, 0, 0), 0.08, 14, 0.0, 0.9))
	root.add_child(Mk.sphere(0.07, dark, Vector3(0, 0, 0.17), 10, 0.0, 0.9))
	# dark entrance hole on the front, with a sun-amber glow inside
	root.add_child(Mk.cyl(0.05, 0.02, Color("3a2a14"), Vector3(0, 0, -0.165), Vector3(90, 0, 0), -1.0, 10, 0.0, 0.95))
	root.add_child(Mk.glowing(Mk.sphere(0.025, Color("ffb13b"), Vector3(0, 0, -0.17), 8), Color(1.0, 0.75, 0.25), 2.0))
	# green reed binding band and a little hanging loop of reed on top
	root.add_child(Mk.torus(0.14, 0.17, wood, Vector3(0, 0, -0.04), Vector3(90, 0, 0), 0.0, 0.8))
	root.add_child(Mk.torus(0.02, 0.05, wood, Vector3(0, 0.17, 0.0), Vector3(0, 90, 0), 0.0, 0.8))
	return root


func on_hit(p: Projectile, h: Dictionary) -> void:
	_burst(p, h.pos, h.normal)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	_burst(p, res.position, res.normal)
	return true


func on_expire(p: Projectile) -> void:
	_burst(p, p.global_position, Vector3.UP)


## One burst per hive, whichever ending comes first. The hive is used up.
func _burst(p: Projectile, at: Vector3, normal: Vector3) -> void:
	if p.data.get("burst", false):
		return
	p.data["burst"] = true
	var from: Vector3 = at + normal * 0.3 + Vector3.UP * 0.2
	for i in BEE_COUNT:
		# a fan of directions around the hive, all tilted upward, so the swarm spreads
		var a: float = (float(i) + 0.5) * TAU / float(BEE_COUNT) + p.age * 3.0
		var dir := Vector3(cos(a) * 0.7, 0.7, sin(a) * 0.7).normalized()
		p.spawn_child(bee_def, from, dir * BEE_SPEED)
	Audio.play("bee_buzz", at, -2.0)
	Fx.burst(at, BURST_COLOR, 0.9, 0.3)
	Fx.sparks(at, Color("e0b04a"), 8, 3.0)
	p.finish()


## One bee: a tiny gold dot with two glowing wings. It homes on the nearest robot.
class Bee extends WeaponDef:
	func _init() -> void:
		id = "beehive_bee"
		display_name = "Bee"
		category = "special"
		speed = BEE_SPEED
		gravity = 0.0
		damage = BEE_DAMAGE
		knockback = 0.5
		lifetime = BEE_LIFETIME
		stick = false
		align_to_velocity = true
		hit_radius = 0.22
		color = Color("ffd24a")
		trail_color = Color(1.0, 0.85, 0.3, 0.4)
		sound_throw = ""
		sound_hit = ""

	func build_mesh() -> Node3D:
		var root := Node3D.new()
		root.add_child(Mk.sphere(0.055, Color("ffd24a"), Vector3(0, 0, 0.0), 8, 0.3, 0.6))
		root.add_child(Mk.torus(0.05, 0.062, Color("2b2216"), Vector3(0, 0, 0.0), Vector3(90, 0, 0), 0.0, 0.8))
		root.add_child(Mk.sphere(0.035, Color("2b2216"), Vector3(0, 0, -0.06), 6, 0.0, 0.8))
		root.add_child(Mk.glowing(Mk.box(Vector3(0.11, 0.008, 0.06), Color("dff8ff"), Vector3(0.07, 0.05, 0.01), Vector3(0, 0, -20)), Color(0.85, 0.97, 1.0, 0.7), 1.5))
		root.add_child(Mk.glowing(Mk.box(Vector3(0.11, 0.008, 0.06), Color("dff8ff"), Vector3(-0.07, 0.05, 0.01), Vector3(0, 0, 20)), Color(0.85, 0.97, 1.0, 0.7), 1.5))
		return root

	func on_throw(p: Projectile) -> void:
		p.data["is_bee"] = true
		p.data["child"] = true     # infusions that spawn or repeat things skip children
		p.data["retarget"] = 0.0

	func on_tick(p: Projectile, dt: float) -> void:
		p.data["retarget"] = float(p.data.get("retarget", 0.0)) - dt
		if p.data["retarget"] <= 0.0:
			p.data["retarget"] = RETARGET_EVERY
			var r: Robot = p.nearest_robot(BEE_RANGE)
			p.data["target"] = r
		var t = p.data.get("target", null)
		if t != null and is_instance_valid(t) and not t.dead:
			p.steer_to(Projectile.chest(t), BEE_STEER, dt)

	## A wall is no end for a bee: it turns away and keeps hunting.
	func on_world_hit(p: Projectile, res: Dictionary) -> bool:
		p.vel = p.vel.bounce(res.normal)
		return true


