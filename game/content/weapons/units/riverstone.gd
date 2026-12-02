extends WeaponDef
## River Stone: a flat grey skipping stone. Thrown low it skips along the floor
## like it would on a pond, clipping every robot in its path. It trades the
## kunai's damage for reach: four skips carry it across a whole station.

const SKIP_SOUND_MIN_SPEED := 6.0   # no splash once the stone has nearly stopped
const SKIP_HOP := 3.0               # m/s of downward speed at least, so every skip hops knee high
const RIPPLE_EVERY := 5             # every Nth attack is the long skipper
const MASTERY_EVERY := 4            # Mastery "Stepping Stones": every 4th attack
## Surge "Flood": every 30 hits, 20 s of 2.4 m skip rings that also slow robots they touch.
const FLOOD_EVERY := 30
const FLOOD_SECS := 20.0
const FLOOD_RADIUS := 2.4
const FLOOD_SLOW_SECS := 2.0
const FLOOD_SLOW := 0.7
const FLOOD_COLOR := Color("7fc8e8")
const RIPPLE_SKIPS := 8             # floor skips of that stone (the others use the def's bounces)
const RIPPLE_RADIUS := 1.2          # splash ring at every skip
const RIPPLE_DAMAGE := 0.4
const RIPPLE_AGE_RATE := 0.55       # the long skipper ages slower, so 8 skips fit in the lifetime
const SKILL_GLOW := Color("a46bff")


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
	skill_name = "Ripple + Flood"
	skill_text = "Every skip splashes a ring; every 5th attack skips up to 8 times. Every 30 hits: 20 s of Flood, skip rings are twice as wide and slow robots."
	mastery_kills = 200
	mastery_name = "Stepping Stones"
	mastery_text = "+25% jump, +10% weapon size; 4th attack skips 8x; Flood grows with speed."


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
		if res.normal.y > 0.7:
			_ripple(p, res.position)
	return false


func on_hit(_p: Projectile, h: Dictionary) -> void:
	Fx.sparks(h.pos, color, 5, 3.0)
	var r: Robot = h.robot
	if r == null or r.is_projectile:
		return   # hits on enemy bolts never count
	if Skills.every(Skills.count(id, "hits"), FLOOD_EVERY):
		Skills.add_buff("Flood", FLOOD_SECS, {}, FLOOD_COLOR)
		Fx.burst(h.pos, FLOOD_COLOR, 1.6, 0.4)
		Audio.play("charge", h.pos, -4.0)


# ---------------------------------------------------------------- skill

## Purple ring: full when the next stone is the long skipper, else the Surge (hits toward Flood).
func skill_progress() -> float:
	var every := _every()
	if Skills.count(id, "throws") % every == every - 1:
		return 1.0
	return (Skills.count(id, "hits") % FLOOD_EVERY) / float(FLOOD_EVERY)


func _every() -> int:
	return MASTERY_EVERY if Skills.has_mastery(id) else RIPPLE_EVERY


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"jump": 1.25, "weapon_size": 1.1}, Color("9fb4c4"))


## The 5th stone skips up to 8 times (its own count, the def stays at 4) and glows purple.
func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	if not Skills.every(Skills.count(id, "throws"), _every()):
		return
	for p in shots:
		p.data["long_skip"] = true
		p.data["skill"] = true
		p.bounces_left = RIPPLE_SKIPS
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
		Fx.sparks(p.global_position, SKILL_GLOW, 10, 3.0)
	Audio.play("charge", shots[0].global_position if shots.size() > 0 else Vector3.ZERO, -4.0)


## The long skipper ages slower (per projectile), so its 8 skips fit in the lifetime.
func on_tick(p: Projectile, dt: float) -> void:
	if p.data.get("long_skip", false) and not p.spent:
		p.age -= dt * (1.0 - RIPPLE_AGE_RATE)


## Ring radius in metres: 1.2 m, 2.4 m in a Flood, both x area_size. With Stepping Stones the Flood ring
## also grows with the move-speed stat (a +30% move speed buff makes it 1.3x wider).
func ring_radius(flood: bool) -> float:
	var radius := FLOOD_RADIUS if flood else RIPPLE_RADIUS
	if flood and Skills.has_mastery(id):
		radius *= Skills.mult("move_speed")
	return radius * Skills.mult("area_size")


## A splash ring where the stone touched the floor: robots within 1.2 m take a little damage
## (2.4 m and a slow while Flood is up). Robots the stone already hit are only slowed.
func _ripple(p: Projectile, at: Vector3) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	var flood := Skills.has_buff("Flood")
	var radius := ring_radius(flood)
	var dmg := RIPPLE_DAMAGE * Skills.mult("area_damage")
	Fx.burst(at + Vector3.UP * 0.05, FLOOD_COLOR if flood else Color("bfe8f0"), radius, 0.3)
	for r in lvl.robots_near(at, radius + 1.0):
		if not is_instance_valid(r) or r.dead or r.is_projectile:
			continue
		var off: Vector3 = r.global_position - at
		if Vector2(off.x, off.z).length() > radius or absf(off.y) > 1.5:
			continue
		if flood:
			r.add_status("slow", FLOOD_SLOW_SECS, {"factor": FLOOD_SLOW})
		if p.hit_robots.has(r):
			continue
		r.take_hit({"pos": r.global_position + Vector3.UP * 0.6, "dir": Vector3(off.x, 0, off.z), "normal": Vector3.UP,
			"damage": dmg * p.damage_mult, "knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null,
			"robot": r, "projectile": p, "killed": false, "sharp": false, "weapon": id})
