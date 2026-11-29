extends WeaponDef
## Beehive: a woven straw skep. Lobbed in an arc, it bursts the moment it touches
## anything and lets out five bees that each hunt the nearest robot. Throw it at
## the floor between robots and let the swarm sort them out.
## Skill "Queen's Brood": every 6th hive also leaves a honey pool and a Queen Bee.

const BEE_COUNT := 5              # under the 6-child cap
const BEE_SPEED := 14.0
const BEE_LIFETIME := 2.5
const BEE_DAMAGE := 0.5
const BEE_STEER := 6.0            # rad/s the bees can turn toward a target
const RETARGET_EVERY := 0.2       # seconds between target searches
const BEE_RANGE := 30.0
const BURST_COLOR := Color("ffd24a")
# skill: Queen's Brood
const CYCLE := 6                  # every 6th hive
const QUEEN_BEES := 6             # bees in the special hive (plus the queen: 7 children, cap 12)
const QUEEN_SIZE := 2.0           # x the size of a bee
const QUEEN_DAMAGE_MULT := 3.0
const QUEEN_LIFE_MULT := 3.0
const HONEY_RADIUS := 3.0
const HONEY_SECONDS := 6.0
const HONEY_SLOW := 0.5           # speed factor of robots standing in the honey
const SKILL_GLOW := Color("a46bff")

var bee_def: Bee = Bee.new()      # one shared def for every bee (state lives in p.data)
var queen_def: QueenBee = QueenBee.new()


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
	skill_name = "Queen's Brood"
	skill_text = "Every 6th hive leaves a honey pool that slows robots by half for 6 s and frees 6 bees plus a giant Queen Bee that stings for triple damage and lives three times as long."


# ---------------------------------------------------------------- skill

## Fills with every hive; full on the 5th, because the next (6th) hive is the special one.
func skill_progress() -> float:
	var n: int = Skills.count(id, "throws") % CYCLE
	if n == CYCLE - 1:
		return 1.0
	return n / float(CYCLE)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if not Skills.every(Skills.count(id, "throws"), CYCLE):
		return
	for p in shots:
		p.data["queen"] = true
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
		Fx.sparks(p.global_position, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)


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
	var r: Robot = h.robot
	var feet: Vector3 = r.global_position if is_instance_valid(r) else h.pos
	_burst(p, h.pos, h.normal, feet)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	_burst(p, res.position, res.normal, res.position)
	return true


func on_expire(p: Projectile) -> void:
	_burst(p, p.global_position, Vector3.UP, p.global_position)


## One burst per hive, whichever ending comes first. The hive is used up.
func _burst(p: Projectile, at: Vector3, normal: Vector3, ground: Vector3) -> void:
	if p.data.get("burst", false):
		return
	p.data["burst"] = true
	var queen: bool = p.data.get("queen", false)
	var n: int = QUEEN_BEES if queen else BEE_COUNT
	var from: Vector3 = at + normal * 0.3 + Vector3.UP * 0.2
	for i in n:
		# a fan of directions around the hive, all tilted upward, so the swarm spreads
		var a: float = (float(i) + 0.5) * TAU / float(n) + p.age * 3.0
		var dir := Vector3(cos(a) * 0.7, 0.7, sin(a) * 0.7).normalized()
		var b: Projectile = p.spawn_child(bee_def, from, dir * BEE_SPEED)
		if queen:
			b.data["skill"] = true
	if queen:
		var q: Projectile = p.spawn_child(queen_def, from, Vector3(0, 0.9, 0).normalized() * BEE_SPEED * 0.8 + Vector3(0, 0, 0))
		q.data["skill"] = true
		_pour_honey(ground)
	Audio.play("bee_buzz", at, -2.0)
	Fx.burst(at, BURST_COLOR, 0.9, 0.3)
	Fx.sparks(at, Color("e0b04a"), 8, 3.0)
	p.finish()


## The honey pool: a flat amber disc on the floor under the burst.
func _pour_honey(near: Vector3) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	var floor_at: Vector3 = near
	var q := PhysicsRayQueryParameters3D.create(near + Vector3.UP * 0.6, near + Vector3.DOWN * 6.0, 1)
	var res: Dictionary = lvl.get_world_3d().direct_space_state.intersect_ray(q)
	if not res.is_empty():
		floor_at = res.position
	var honey := Honey.new()
	lvl.shots_root.add_child(honey)
	honey.global_position = floor_at + Vector3.UP * 0.03
	Fx.burst(floor_at, Color("ffb13b"), HONEY_RADIUS * 0.6, 0.3)


## A honey pool on the floor: slows every robot standing in it, then dries up.
class Honey extends Node3D:
	var age := 0.0
	var _tick := 0.0
	var _disc: Node3D

	func _ready() -> void:
		add_to_group("beehive_honey")
		_disc = Node3D.new()
		add_child(_disc)
		_disc.add_child(Mk.glowing(Mk.cyl(HONEY_RADIUS, 0.03, Color(1.0, 0.69, 0.2, 0.55), Vector3.ZERO, Vector3.ZERO, -1.0, 32), Color(1.0, 0.7, 0.2, 0.55), 0.9))
		_disc.add_child(Mk.glowing(Mk.torus(HONEY_RADIUS - 0.08, HONEY_RADIUS, Color("ffd24a"), Vector3(0, 0.02, 0), Vector3.ZERO), Color(1.0, 0.85, 0.3, 0.8), 1.6))
		for i in 6:
			var a: float = float(i) * TAU / 6.0 + 0.4
			_disc.add_child(Mk.glowing(Mk.sphere(0.16, Color("ffd24a"), Vector3(cos(a) * HONEY_RADIUS * 0.55, 0.08, sin(a) * HONEY_RADIUS * 0.55), 8), Color(1.0, 0.8, 0.25, 0.8), 1.4))

	func _physics_process(dt: float) -> void:
		age += dt
		if age >= HONEY_SECONDS:
			queue_free()
			return
		var left: float = HONEY_SECONDS - age
		if left < 0.6:
			_disc.scale = Vector3(left / 0.6, 1.0, left / 0.6)
		_tick -= dt
		if _tick > 0.0:
			return
		_tick = 0.2
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl):
			return
		for r in lvl.robots_near(global_position, HONEY_RADIUS + 1.0):
			if not is_instance_valid(r) or r.dead:
				continue
			var d: Vector3 = r.global_position - global_position
			if absf(d.y) > 2.0 or Vector2(d.x, d.z).length() > HONEY_RADIUS:
				continue
			r.add_status("slow", 0.5, {"factor": HONEY_SLOW})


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


## The Queen Bee: a bee twice the size with a crown of three gold cones. Triple sting, triple life.
class QueenBee extends Bee:
	func _init() -> void:
		id = "beehive_queen"
		display_name = "Queen Bee"
		damage = BEE_DAMAGE * QUEEN_DAMAGE_MULT
		lifetime = BEE_LIFETIME * QUEEN_LIFE_MULT
		hit_radius = 0.22 * QUEEN_SIZE
		knockback = 1.5

	func build_mesh() -> Node3D:
		var root := Node3D.new()
		var body := super.build_mesh()
		body.scale = Vector3.ONE * QUEEN_SIZE      # scaled inside a wrapper: the engine re-aims the visual root
		root.add_child(body)
		var gold := Color("f2b33d")
		for i in 3:
			var a: float = float(i) * TAU / 3.0
			root.add_child(Mk.cone(0.022, 0.07, gold, Vector3(cos(a) * 0.045, 0.15, sin(a) * 0.045 + 0.0), Vector3.ZERO, 6, 0.6))
		root.add_child(Mk.torus(0.035, 0.06, gold, Vector3(0, 0.125, 0), Vector3.ZERO, 0.3, 0.3, 0.8))
		return root

	func on_throw(p: Projectile) -> void:
		super.on_throw(p)
		p.data["queen_bee"] = true
