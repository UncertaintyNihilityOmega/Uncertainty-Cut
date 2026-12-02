extends RefCounted
## A hit scout is wet for 4 s and shoved at least 1.4x as far as without tide. Storm lightning
## deals double to a wet robot. Children and enemy bolts are not splashed.


## Hits a fresh scout with one kunai and returns [metres shoved after 1 s, wet, seconds of wet left].
func _push(c, lvl: Level, st: Station, infusion: String) -> Array:
	Save.data.infusion = infusion
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	a.hp = 30.0
	a.active = false
	await c.frames(5)
	var from: Vector3 = a.global_position
	await _hit(c, lvl, a)
	var is_wet: bool = a.has_meta("wet_until") and float(a.get_meta("wet_until")) > a.age
	var wet_left: float = (float(a.get_meta("wet_until")) - a.age) if a.has_meta("wet_until") else 0.0
	await c.frames(60)
	var moved: Vector3 = a.global_position - from
	moved.y = 0.0
	a.set_physics_process(false)
	a.global_position += Vector3(0, 80, 0)
	return [moved.length(), is_wet, wet_left]


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var dry: Array = await _push(c, lvl, st, "")
	var wet: Array = await _push(c, lvl, st, "tide")
	var ratio: float = float(wet[0]) / maxf(float(dry[0]), 0.001)
	print("DATA tide: pushed %.2f m with tide vs %.2f m without (x%.2f), wet=%s for %.1f s, damage_mult %.2f, speed_mult %.2f" % [wet[0], dry[0], ratio, str(wet[1]), wet[2], Registry.elements["tide"].damage_mult, Registry.elements["tide"].speed_mult])
	if not wet[1]:
		errs.append("the hit scout is not wet")
	if float(wet[2]) < 3.5 or float(wet[2]) > 4.05:
		errs.append("the scout is wet for %.2f s, expected about 4 s" % wet[2])
	if bool(dry[1]):
		errs.append("a scout hit without tide is wet")
	if ratio < 1.4:
		errs.append("tide pushed only x%.2f as far (%.2f m vs %.2f m), expected >= x1.4" % [ratio, wet[0], dry[0]])

	# storm: a chain onto a wet scout deals double the chain onto a dry one
	Save.data.infusion = "storm"
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(-1.6, 0, -1.8)))
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.6, 0, -2.2)))
	for r in [a, b, d]:
		r.hp = 30.0
		r.active = false
	await c.frames(5)
	b.set_meta("wet_until", b.age + 4.0)
	await _hit(c, lvl, a)
	await c.frames(20)
	var loss_b: float = 30.0 - b.hp
	var loss_d: float = 30.0 - d.hp
	print("DATA tide+storm: chain onto the wet scout %.2f, onto the dry scout %.2f" % [loss_b, loss_d])
	if loss_d <= 0.01 or loss_b <= 0.01:
		errs.append("storm chained to only one scout (wet %.2f, dry %.2f)" % [loss_b, loss_d])
	elif absf(loss_b / loss_d - 2.0) > 0.1:
		errs.append("the chain onto the wet scout dealt %.2f, the dry one %.2f (expected x2)" % [loss_b, loss_d])

	# a child piece and an enemy bolt are not splashed
	Save.data.infusion = ""
	var e = Registry.elements["tide"]
	var f: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.5)))
	var g: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.0, 0, -0.5)))
	for r in [f, g]:
		r.hp = 30.0
		r.active = false
	g.is_projectile = true
	await c.frames(3)
	var kid: Projectile = Projectile.new()
	kid.data["child"] = true
	var h := {"pos": f.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": 1.0, "knockback": 4.0,
		"weakspot": false, "armor": 1.0, "part": null, "robot": f, "projectile": kid, "weapon": "kunai", "dealt": 1.0, "killed": false}
	e.on_hit(kid, h)
	h["robot"] = g
	h["projectile"] = null
	e.on_hit(null, h)
	if f.has_meta("wet_until") or f.vel.length() > 0.01:
		errs.append("a child piece splashed (wet or pushed)")
	if g.has_meta("wet_until") or g.vel.length() > 0.01:
		errs.append("an enemy bolt was splashed")
	kid.free()
	_park(lvl)
	Save.data.infusion = "tide"
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA tide pairing: seedbomb/leafrang hurt a scout in %d of 2" % odd)
	if odd < 2:
		errs.append("tide with seedbomb/leafrang hurt scouts in only %d of 2 tries" % odd)
	Save.data.infusion = ""
	await c.free_level(lvl)
	return errs


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


## Throws one kunai at the robot and waits until it has taken the hit.
func _hit(c, lvl: Level, a: Robot) -> void:
	var hp0: float = a.hp
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and is_instance_valid(a) and not a.dead and a.hp >= hp0 - 0.01:
		await c.frames(1)
		waited += 1


## Pairing test: the infusion on the odd throwables (bomb, boomerang), once at a scout and once at
## the floor. Script errors show up as ENGINE errors; returns how many hurt.
func _odd_weapons(c, lvl: Level, st: Station) -> int:
	_park(lvl)
	await c.frames(2)
	var hurt: int = 0
	for w in ["seedbomb", "leafrang"]:
		Save.data.loadout = [w, "", ""]
		var r: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
		var r2: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.4, 0, -0.8)))
		for x in [r, r2]:
			x.hp = 30.0
			x.active = false
		await c.frames(5)
		var hp0: float = r.hp + r2.hp
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(r))
		await c.frames(150)
		lvl.thrower.throw_toward(st.to_world(Vector3(-1.5, 0, -1.0)))
		await c.frames(150)
		var hp1: float = 0.0
		for x in [r, r2]:
			if is_instance_valid(x) and not x.dead:
				hp1 += x.hp
				x.set_physics_process(false)
				x.global_position += Vector3(0, 80, 0)
		if hp1 < hp0 - 0.01:
			hurt += 1
	Save.data.loadout = ["kunai", "", ""]
	return hurt
