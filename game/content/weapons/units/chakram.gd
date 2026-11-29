extends WeaponDef
## Lotus Chakram: a pink-and-white ring blade. It flies out to the aimed spot, hangs
## there spinning for a moment and shreds everything inside its ring, then drifts
## home to the player and vanishes. Crowd control that you place, not just throw.

const FLY_MIN := 4.0          # metres: it stops at the aimed spot, clamped to this range
const FLY_MAX := 16.0
const FLY_DEFAULT := 10.0     # when nothing says where it should stop
const HOVER_TIME := 1.5       # seconds it spins in place
const HOVER_EVERY := 0.3      # a pulse of damage every 0.3 s (5 pulses)
const HOVER_RADIUS := 1.6     # metres around the ring that every pulse reaches
const HOVER_PULL := 0.6       # tiny tug toward the ring so robots do not walk out of it
const RETURN_SPEED := 22.0
const CATCH_DIST := 1.2
## Skill "Lotus Guard": every 8 robots scrapped with it, two chakrams circle the player.
const GUARD_EVERY := 8
const GUARD_TIME := 10.0
const ORBIT_RADIUS := 1.8     # metres from the player
const ORBIT_TURN := 1.0       # seconds per turn
const ORBIT_DAMAGE := 0.6
const ORBIT_EVERY := 0.3      # per robot, per orbiting chakram
const ORBIT_TOUCH := 0.75     # metres of reach around an orbiting chakram
const ORBIT_HEIGHT := 1.0     # above the player's feet
const SKILL_GLOW := Color("a46bff")


func _init() -> void:
	id = "chakram"
	display_name = "Lotus Chakram"
	description = "A pink-and-white lotus ring blade. It flies out, hangs spinning in the air to shred a whole crowd, then glides home."
	unlock_level = 33
	category = "disc"
	speed = 32.0
	gravity = 0.0
	damage = 0.9
	knockback = 1.5
	cooldown = 0.9
	lifetime = 4.0
	stick = false
	pierce = 99
	spin = 24.0
	spin_axis = Vector3.UP
	align_to_velocity = false
	hit_radius = 0.45
	color = Color("f58ac0")
	trail_color = Color(1.0, 0.7, 0.88, 0.6)
	sound_throw = "whirr"
	skill_name = "Lotus Guard"
	skill_text = "Every 8 robots scrapped with it, two chakrams circle you for 10 seconds and shred anything that gets close."
	effects = ["Stops at the aimed spot and spins %.1f s: %.1f damage every %.1f s to every robot within %.1f m" % [HOVER_TIME, damage, HOVER_EVERY, HOVER_RADIUS]]


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var pink := Color("f58ac0")
	var white := Color("fff4f8")
	var gold := Color("f2b33d")
	# the flat ring blade (lies in the XZ plane and spins around Y): pink rim, white inner ring
	root.add_child(Mk.torus(0.25, 0.32, pink, Vector3.ZERO, Vector3.ZERO, 0.1, 0.35, 0.6))
	root.add_child(Mk.torus(0.12, 0.17, white, Vector3.ZERO, Vector3.ZERO, 0.0, 0.4, 0.5))
	# four petal spokes joining hub and rim
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		root.add_child(Mk.box(Vector3(0.045, 0.02, 0.16), white, Vector3(sin(a), 0, cos(a)) * 0.2, Vector3(0, rad_to_deg(a), 0), 0.0, 0.5, 0.2))
	# brass hub with a glowing lotus bud
	root.add_child(Mk.cyl(0.06, 0.05, gold, Vector3.ZERO, Vector3.ZERO, -1.0, 10, 0.0, 0.3, 0.8))
	root.add_child(Mk.glowing(Mk.sphere(0.035, pink, Vector3(0, 0.04, 0)), Color(1.0, 0.6, 0.85), 2.0))
	# four petal tips on the rim
	for i in 4:
		var a := i * PI * 0.5
		root.add_child(Mk.prism(Vector3(0.07, 0.1, 0.015), white, Vector3(sin(a), 0, cos(a)) * 0.33, Vector3(90, rad_to_deg(a), 0), 0.0, 0.5, 0.3))
	return root


## Where the chakram should stop: the aimed spot, on the flat distance from the hand.
func on_skill_throw(_t: Thrower, shots: Array, target: Vector3) -> void:
	for p in shots:
		var flat := Vector2(target.x - p.origin.x, target.z - p.origin.z).length()
		p.data["stop_at"] = clampf(flat, FLY_MIN, FLY_MAX) if flat > 0.1 else FLY_DEFAULT


# ---------------------------------------------------------------- flight

func on_tick(p: Projectile, dt: float) -> void:
	if p.data.get("orbit", false):
		_orbit(p, dt)
	elif p.data.get("back", false):
		_return(p, dt)
	elif p.data.get("hover", false):
		_hover(p, dt)
	else:
		var gone := Vector2(p.global_position.x - p.origin.x, p.global_position.z - p.origin.z).length()
		if gone >= float(p.data.get("stop_at", FLY_DEFAULT)):
			_begin_hover(p)


## A wall or the floor stops the outward flight too: the chakram hangs where it hit.
func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("orbit", false) or p.data.get("back", false) or p.data.get("hover", false):
		p._exclude.append(res.rid)     # the way home and the guard orbit slip through scenery
		return true
	_begin_hover(p)
	return true


func _begin_hover(p: Projectile) -> void:
	p.data["hover"] = true
	p.data["hover_t"] = 0.0
	p.data["next"] = HOVER_EVERY
	p.vel = Vector3.ZERO
	Fx.sparks(p.global_position, color, 8, 3.0)
	Audio.play("whirr", p.global_position, -4.0)


func _hover(p: Projectile, dt: float) -> void:
	p.vel = Vector3.ZERO
	var t: float = float(p.data["hover_t"]) + dt
	p.data["hover_t"] = t
	if t >= float(p.data["next"]) and float(p.data["next"]) <= HOVER_TIME + 0.001:
		p.data["next"] = float(p.data["next"]) + HOVER_EVERY
		_pulse(p)
	if t >= HOVER_TIME:
		p.data["back"] = true
		p.data["back_t"] = 0.0


## Every robot inside the ring takes a hit (the engine sweep only hits what it flies through).
func _pulse(p: Projectile) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	var at := p.global_position
	Fx.burst(at, color, HOVER_RADIUS, 0.25)
	for r in lvl.robots():
		if not is_instance_valid(r) or r.dead:
			continue
		var c := Projectile.chest(r)
		if c.distance_to(at) > HOVER_RADIUS * maxf(1.0, r.scale_factor):
			continue
		if not p.hit_robots.has(r):
			p.hit_robots.append(r)      # the way home does not hit it a second time
		var flat := Vector3(at.x - r.global_position.x, 0.0, at.z - r.global_position.z)
		var dir := flat.normalized() if flat.length() > 0.05 else Vector3.UP
		_cut(p, r, c, dir, damage * p.damage_mult, HOVER_PULL)


func _cut(p: Projectile, r: Robot, at: Vector3, dir: Vector3, dmg: float, kb: float) -> void:
	var h := {"pos": at, "dir": dir, "normal": -dir, "damage": dmg, "knockback": kb,
		"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": p,
		"killed": false, "sharp": true, "weapon": id}
	r.take_hit(h)
	Game.note("hits")
	if p.element != null and not p.data.get("child", false):
		p.element.on_hit(p, h)


func _return(p: Projectile, dt: float) -> void:
	var to: Vector3 = p.player_eye() - p.global_position
	if to.length() < CATCH_DIST:
		Fx.sparks(p.global_position, color, 4, 2.0)
		Audio.play("click", p.global_position, -6.0)
		p.finish()
		return
	var back_t: float = float(p.data["back_t"]) + dt
	p.data["back_t"] = back_t
	p.vel = to.normalized() * minf(RETURN_SPEED, 6.0 + back_t * 40.0)


# ---------------------------------------------------------------- skill

func skill_progress() -> float:
	return (Skills.count(id, "guard") % GUARD_EVERY) / float(GUARD_EVERY)


func on_any_kill(_r: Robot, by: String) -> void:
	if by != id:
		return
	if Skills.every(Skills.add(id, "guard"), GUARD_EVERY):
		_guard()


## Two skill chakrams that follow the player. A second guard while one is running only
## renews its time.
func _guard() -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.thrower == null:
		return
	var renewed := false
	for n in lvl.get_tree().get_nodes_in_group("projectiles"):
		var pr := n as Projectile
		if pr != null and pr.def == self and pr.data.get("orbit", false):
			pr.data["orbit_t"] = 0.0
			renewed = true
	if renewed:
		return
	for i in 2:
		var o := lvl.thrower.launch(self, lvl.player_eye(), Vector3.ZERO)
		o.hit_radius = 0.0
		o.data["orbit"] = true
		o.data["orbit_t"] = 0.0
		o.data["phase"] = i * PI
		o.data["next"] = {}
		o.data["child"] = true
		o.data["skill"] = true
		for mi in o.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	Fx.popup(lvl.player_eye() + Vector3.UP * 0.8, "LOTUS GUARD", SKILL_GLOW)
	Audio.play("charge", lvl.player_eye(), -4.0)


func _orbit(p: Projectile, dt: float) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		p.finish()
		return
	p.age = 0.0                     # the orbit lives by its own clock, not the def lifetime
	var t: float = float(p.data["orbit_t"]) + dt
	p.data["orbit_t"] = t
	if t >= GUARD_TIME:
		Fx.sparks(p.global_position, SKILL_GLOW, 8, 3.0)
		p.finish()
		return
	var centre := lvl.player_feet() + Vector3.UP * ORBIT_HEIGHT
	var a: float = float(p.data["phase"]) + t * TAU / ORBIT_TURN
	var pos := centre + Vector3(cos(a), 0.0, sin(a)) * ORBIT_RADIUS
	p.global_position = pos
	p.vel = Vector3.ZERO
	var next: Dictionary = p.data["next"]
	for r in lvl.robots():
		if not is_instance_valid(r) or r.dead:
			continue
		var off := r.global_position - pos
		var reach := ORBIT_TOUCH * maxf(1.0, r.scale_factor)
		if Vector2(off.x, off.z).length() > reach or absf(Projectile.chest(r).y - pos.y) > 1.3 * maxf(1.0, r.scale_factor):
			continue
		var rid := r.get_instance_id()
		if t < float(next.get(rid, 0.0)):
			continue
		next[rid] = t + ORBIT_EVERY
		var away := Vector3(r.global_position.x - centre.x, 0.0, r.global_position.z - centre.z)
		_cut(p, r, Projectile.chest(r), away.normalized() if away.length() > 0.05 else Vector3.FORWARD, ORBIT_DAMAGE * p.damage_mult, knockback)
