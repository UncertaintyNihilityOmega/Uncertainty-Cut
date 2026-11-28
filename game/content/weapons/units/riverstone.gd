extends WeaponDef
## River Stone: a flat grey skipping stone. Thrown low it skips along the floor
## like it would on a pond, clipping every robot in its path. It trades the
## kunai's damage for reach: four skips carry it across a whole station.

const SKIP_SOUND_MIN_SPEED := 6.0   # no splash once the stone has nearly stopped
const SKIP_HOP := 3.0               # m/s of downward speed at least, so every skip hops knee high


func _init() -> void:
	id = "riverstone"
	display_name = "River Stone"
	description = "A flat grey stone worn smooth by the river. Throw it low and it skips along the floor, clipping robots on the way."
	effects = ["Skips along the floor, hopping knee high, clipping robots on the way"]
	unlock_level = 19
	category = "blunt"
	speed = 36.0
	gravity = 9.0
	damage = 1.6
	knockback = 5.0
	cooldown = 0.4
	lifetime = 4.0
	stick = false
	pierce = 1
	bounces = 4
	bounce_keep = 0.85
	spin = 20.0
	spin_axis = Vector3.UP
	align_to_velocity = false
	hit_radius = 0.15
	color = Color("8a9a9c")
	trail_color = Color(0.75, 0.9, 0.95, 0.5)
	sound_throw = "throw_light"
	sound_hit = "thud_heavy"


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var grey := Color("8a9a9c")
	var pale := Color("c4d0cf")
	var moss := Color("5b7a4a")
	# the stone: a flat disc with a slightly smaller, paler top so the edge looks worn round
	root.add_child(Mk.cyl(0.17, 0.05, grey, Vector3.ZERO, Vector3.ZERO, -1.0, 16, 0.0, 0.9))
	root.add_child(Mk.cyl(0.14, 0.03, pale, Vector3(0, 0.03, 0), Vector3.ZERO, 0.11, 16, 0.0, 0.85))
	# a pale quartz band across the middle, like river stones have
	root.add_child(Mk.box(Vector3(0.3, 0.012, 0.045), Color("eef3ee"), Vector3(0.0, 0.047, 0.01), Vector3(0, 28, 0), 0.0, 0.7))
	# a tuft of moss and a drop of sun-amber, so it reads as made for a garden
	root.add_child(Mk.sphere(0.04, moss, Vector3(0.07, 0.05, -0.06), 8, 0.0, 0.9))
	root.add_child(Mk.sphere(0.022, Color("ffb13b"), Vector3(-0.08, 0.05, 0.05), 8, 0.4, 0.5))
	return root


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	# a skip: the engine's bounce does the rest (return false). A flat throw would slide
	# along the floor under every robot hitbox, so make sure each skip hops knee high.
	if res.normal.y > 0.7 and p.vel.y > -SKIP_HOP:
		p.vel.y = -SKIP_HOP
	if p.bounces_left > 0 and not p.spent and p.vel.length() > SKIP_SOUND_MIN_SPEED:
		Audio.play("splash", res.position, -10.0)
		Fx.sparks(res.position, Color("bfe8f0"), 4, 2.0)
	return false


func on_hit(_p: Projectile, h: Dictionary) -> void:
	Fx.sparks(h.pos, color, 5, 3.0)
