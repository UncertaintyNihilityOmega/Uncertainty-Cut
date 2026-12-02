extends WeaponDef
## Rust Wrench: a big brass-and-rust spanner that spins as it flies. Plain hits are
## ordinary, but a hit on armour (a shield, a chest plate) tears the plate off the robot
## as loose scrap. The answer to everything that plinks off the kunai.

const BREAK_IMPULSE := 4.0    # m/s the torn-off plate flies away with
## Skill "Strip Down": every 5 plates torn off (counter "plates") charge the next wrench.
const PLATE_EVERY := 5
const PLATE_EVERY_MASTERED := 3   # Mastery "Mechanic": Strip Down every 3 plates
## Surge "Overhaul": every 20 kills, 20 s of +20% damage and attack speed.
const OVERHAUL_EVERY := 20
const OVERHAUL_SECS := 20.0
const OVERHAUL_MULTS := {"damage": 1.2, "attack_speed": 1.2}
const OVERHAUL_COLOR := Color("b86a3c")
const MECHANIC_MULTS := {"damage": 1.1}
const STRIP_RADIUS := 4.0     # metres around where the charged wrench lands
const SKILL_GLOW := Color("a46bff")


func _init() -> void:
	id = "wrench"
	display_name = "Rust Wrench"
	description = "A big spinning spanner. Hit a shield or an armour plate with it and the plate is torn right off the robot."
	effects = ["A hit on armour or a shield rips it off the robot"]
	unlock_level = 39
	category = "blunt"
	speed = 30.0
	gravity = 6.0
	damage = 1.8
	knockback = 6.0
	cooldown = 0.5
	lifetime = 4.0
	stick = false
	spin = 18.0
	spin_axis = Vector3.UP
	align_to_velocity = false
	hit_radius = 0.2
	color = Color("c9a24a")
	trail_color = Color(0.95, 0.8, 0.45, 0.55)
	sound_throw = "whirr"
	sound_hit = "metal_heavy"
	skill_name = "Strip Down + Overhaul"
	skill_text = "Every 5 plates torn off: the next wrench strips all armour within 4 m. Every 20 kills: 20 s of Overhaul, +20% damage and attack speed."
	mastery_kills = 200
	mastery_name = "Mechanic"
	mastery_text = "+10% damage for good; Strip Down every 3 plates."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var brass := Color("c9a24a")
	var rust := Color("8a4b2a")
	var grey := Color("7d8a8f")
	# long handle along -Z with a rust-red grip band
	root.add_child(Mk.box(Vector3(0.07, 0.035, 0.5), brass, Vector3(0, 0, 0.0), Vector3.ZERO, 0.0, 0.4, 0.8))
	root.add_child(Mk.box(Vector3(0.075, 0.04, 0.16), rust, Vector3(0, 0, 0.14), Vector3.ZERO, 0.0, 0.8, 0.2))
	# open jaw at the front: a cross piece and two prongs
	root.add_child(Mk.box(Vector3(0.22, 0.035, 0.07), brass, Vector3(0, 0, -0.27), Vector3.ZERO, 0.0, 0.4, 0.8))
	root.add_child(Mk.box(Vector3(0.06, 0.035, 0.14), brass, Vector3(0.08, 0, -0.35), Vector3.ZERO, 0.0, 0.4, 0.8))
	root.add_child(Mk.box(Vector3(0.06, 0.035, 0.14), brass, Vector3(-0.08, 0, -0.35), Vector3.ZERO, 0.0, 0.4, 0.8))
	# ring end at the back and an adjusting nut
	root.add_child(Mk.torus(0.035, 0.085, brass, Vector3(0, 0, 0.3), Vector3.ZERO, 0.0, 0.4, 0.8))
	root.add_child(Mk.cyl(0.05, 0.05, grey, Vector3(0, 0, -0.17), Vector3.ZERO, -1.0, 6, 0.0, 0.5, 0.7))
	return root


# ---------------------------------------------------------------- armour

## Hit part's armour: the Area3D child that part() adds carries the "armor" meta.
static func armor_of(part) -> float:
	if part == null or not is_instance_valid(part):
		return 1.0
	for ch in part.get_children():
		if ch is Area3D:
			return float(ch.get_meta("armor", 1.0))
	return 1.0


## True when the robot carries a shield it can drop whole (the shieldbot).
static func _has_shield(r: Robot) -> bool:
	return r.has_method("_knock_off_shield") and bool(r.get("_shield_on"))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r = h.get("robot", null)
	if r != null and is_instance_valid(r) and r.is_projectile:
		return      # enemy bolts: no plates, no strip (BRIEF)
	if r != null and is_instance_valid(r) and not r.dead:
		var part = h.get("part", null)
		var dir: Vector3 = h.get("dir", Vector3.FORWARD)
		var shield_part: bool = _has_shield(r) and part != null and (r.get("_shield_parts") as Array).has(part)
		if shield_part:
			r._knock_off_shield(h)
			_plates(1)
		elif float(h.get("armor", 1.0)) > 1.0 and part != null:
			var arm := float(h["armor"])
			r.break_off(part, dir * BREAK_IMPULSE)
			_plates(1)
			Fx.sparks(h.pos, color, 10, 5.0)
			Audio.play("metal_heavy", h.pos, -2.0)
			# the plate no longer soaks the blow: the rest of the damage goes through
			r.take_hit({"pos": h.pos, "dir": dir, "normal": -dir, "damage": float(h.damage) * (1.0 - 1.0 / arm),
				"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r,
				"projectile": p, "killed": false, "sharp": false, "weapon": id})
	if p.data.get("strip", false):
		_strip_area(p, h.pos)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	if p.data.get("strip", false):
		_strip_area(p, Vector3(res.position))
	return false


func on_expire(p: Projectile) -> void:
	if p.data.get("strip", false):
		_strip_area(p, p.global_position)


func _plates(n: int) -> void:
	if n > 0:
		Skills.add(id, "plates", n)


## Everything armoured within STRIP_RADIUS (x area_size) of `at` loses it (once per wrench).
func _strip_area(p: Projectile, at: Vector3) -> void:
	if p.data.get("stripped", false):
		return
	p.data["stripped"] = true
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	var rad: float = STRIP_RADIUS * Skills.mult("area_size")     # engine key: area units read it
	var total := 0
	for r in lvl.robots():
		if not is_instance_valid(r) or r.dead:
			continue
		var mid: Vector3 = r.global_position + Vector3.UP * 0.8 * r.scale_factor
		if mid.distance_to(at) > rad * maxf(1.0, r.scale_factor):
			continue
		var away := Vector3(mid.x - at.x, 0.0, mid.z - at.z)
		total += _strip(r, away.normalized() if away.length() > 0.05 else Vector3.FORWARD)
	Fx.burst(at, SKILL_GLOW, rad, 0.4)
	Audio.play("rumble", at, -4.0)
	_plates(total)


## Takes the shield and every armoured part off one robot. Returns how many came off.
func _strip(r: Robot, dir: Vector3) -> int:
	var n := 0
	if _has_shield(r):
		r._knock_off_shield({"dir": dir})
		n += 1
	for mi in r.parts.duplicate():
		if is_instance_valid(mi) and armor_of(mi) > 1.0:
			r.break_off(mi, dir * BREAK_IMPULSE)
			Fx.sparks(mi.global_position, SKILL_GLOW, 8, 4.0)
			n += 1
	return n


# ---------------------------------------------------------------- skill

## Plates needed to charge the next wrench (3 once Mechanic is mastered).
func _plate_every() -> int:
	return PLATE_EVERY_MASTERED if Skills.has_mastery(id) else PLATE_EVERY


## Purple ring: 1.0 when the next wrench is the strip wrench, else the Surge (kills % 20 / 20).
func skill_progress() -> float:
	if Skills.count(id, "plates") >= _plate_every():
		return 1.0
	return (Skills.count(id, "kills") % OVERHAUL_EVERY) / float(OVERHAUL_EVERY)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	var need := _plate_every()
	if Skills.count(id, "plates") < need:
		return
	Skills.put(id, "plates", Skills.count(id, "plates") - need)
	for p in shots:
		p.data["strip"] = true
		p.data["skill"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
	if shots.size() > 0:
		Audio.play("charge", shots[0].global_position, -4.0)


## Surge: every 20 of the wrench's own kills.
func on_any_kill(r: Robot, by: String) -> void:
	if by != id or not Skills.every(Skills.count(id, "kills"), OVERHAUL_EVERY):
		return
	Skills.add_buff("Overhaul", OVERHAUL_SECS, OVERHAUL_MULTS, OVERHAUL_COLOR)
	var lvl: Level = Game.level
	var at: Vector3 = lvl.player_feet() + Vector3.UP * 0.4 if lvl != null and is_instance_valid(lvl) else r.global_position
	Fx.burst(at, OVERHAUL_COLOR, 1.6, 0.4)
	Audio.play("charge", at, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, MECHANIC_MULTS, OVERHAUL_COLOR)
