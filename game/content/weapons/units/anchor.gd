extends WeaponDef
## Moss Anchor: a mossy iron ship anchor. Slow to throw and heavy in the air, it
## flattens whatever it lands on and sends a shockwave through the floor that
## shoves and bruises every robot standing near the crash.

const QUAKE_RADIUS := 2.8     # metres, under the 3.5 m cap
const QUAKE_DAMAGE := 1.5     # to every robot in range except the one the anchor hit
const QUAKE_KNOCKBACK := 9.0
const QUAKE_COLOR := Color("7f9a4a")


func _init() -> void:
	id = "anchor"
	display_name = "Moss Anchor"
	description = "A mossy ship anchor that falls like a dropped boulder. It crushes one robot and shakes the floor under its neighbours."
	effects = ["Crash: landing on the floor sends a shockwave of %.1f damage to every robot within %.1f m" % [QUAKE_DAMAGE, QUAKE_RADIUS], "Shockwave knockback %d; the robot it hit directly is spared the quake" % QUAKE_KNOCKBACK, "Heavy: slow flight, very hard hit"]
	unlock_level = 25
	category = "blunt"
	sharp = 0
	speed = 22.0
	gravity = 16.0
	damage = 5.0                # single target 4.5 dps (heavy + area item)
	knockback = 11.0
	cooldown = 1.1
	lifetime = 3.5
	stick = false
	spin = 8.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.05           # near-ray: a fat sphere would touch the floor short of the aimed point
	color = Color("7b8087")
	trail_color = Color(0.75, 0.9, 0.55, 0.5)
	sound_throw = "throw_heavy"
	sound_hit = "metal_heavy"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var iron := color
	var dark := Color("565b61")
	var moss := Color("6f9a4a")
	var brass := Color("f2b33d")
	# shank: a thick iron bar along the flight line, flukes at the -Z end
	root.add_child(Mk.cyl(0.04, 0.6, iron, Vector3(0, 0, -0.02), Vector3(90, 0, 0), -1.0, 10, 0.0, 0.5, 0.7))
	# stock: the crossbar near the ring, with a knob on each end
	root.add_child(Mk.box(Vector3(0.36, 0.05, 0.05), dark, Vector3(0, 0, 0.18), Vector3.ZERO, 0.0, 0.6, 0.6))
	for s in [-1.0, 1.0]:
		root.add_child(Mk.sphere(0.04, dark, Vector3(s * 0.18, 0, 0.18), 8, 0.0, 0.6, 0.6))
	# brass ring at the tail
	root.add_child(Mk.torus(0.018, 0.06, brass, Vector3(0, 0, 0.36), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	# crown arms sweeping back from the tip, a fluke at the end of each
	for s in [-1.0, 1.0]:
		root.add_child(Mk.box(Vector3(0.2, 0.045, 0.045), iron, Vector3(s * 0.1, 0, -0.27), Vector3(0, s * -25, 0), 0.0, 0.5, 0.7))
		root.add_child(Mk.prism(Vector3(0.1, 0.12, 0.04), dark, Vector3(s * 0.2, 0, -0.34), Vector3(-90, 0, s * 35), 0.0, 0.5, 0.6))
	# moss growing on the shank and over the crown
	root.add_child(Mk.sphere(0.07, moss, Vector3(0.03, 0.04, -0.12), 8, 0.0, 0.9))
	root.add_child(Mk.sphere(0.055, moss, Vector3(-0.02, 0.05, 0.08), 8, 0.0, 0.9))
	return root


func on_hit(_p: Projectile, h: Dictionary) -> void:
	Fx.shake(0.2)
	Fx.sparks(h.pos, color, 8, 4.0)


## The crash: once per anchor, at the point it touched down.
func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("quake", false) or p.spent:
		return false
	p.data["quake"] = true
	var at: Vector3 = Vector3(res.position) + Vector3(res.normal) * 0.15
	Fx.explode(at, QUAKE_RADIUS, QUAKE_DAMAGE * p.damage_mult, QUAKE_KNOCKBACK, QUAKE_COLOR, p.hit_robots)
	Audio.play("metal_heavy", at, -1.0)
	Fx.shake(0.4)
	return false
