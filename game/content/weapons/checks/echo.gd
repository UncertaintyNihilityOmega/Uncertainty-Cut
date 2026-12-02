extends RefCounted
## One kunai hit comes back as a ghost hit 0.4 s later for half of the damage, on the same
## robot. Extra pieces (children) and enemy bolts do not echo.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "echo"
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var e = Registry.elements["echo"]
	var base: float = Registry.weapons["kunai"].damage * e.damage_mult
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	a.hp = 30.0
	a.active = false
	await c.frames(5)
	var hp0: float = a.hp
	await _hit(c, lvl, a)
	await c.frames(2)
	var first: float = hp0 - a.hp
	await c.frames(10)
	var early: float = hp0 - a.hp
	var waited: int = 0
	while waited < 120 and hp0 - a.hp < first * 1.4:
		await c.frames(1)
		waited += 1
	var total: float = hp0 - a.hp
	var ratio: float = total / maxf(first, 0.001)
	print("DATA echo: base %.2f, first hit %.2f, total %.2f (x%.2f of the first), ghost landed after %d frames, damage_mult %.2f, cooldown_mult %.2f" % [base, first, total, ratio, waited, e.damage_mult, e.cooldown_mult])
	if first < base - 0.05:
		errs.append("the first hit dealt %.2f, expected at least %.2f" % [first, base])
	if absf(early - first) > 0.05:
		errs.append("the ghost hit landed too early (%.2f before vs %.2f at the hit)" % [early, first])
	if absf(ratio - 1.5) > 0.05:
		errs.append("hit + ghost dealt x%.2f of the first hit, expected x1.5 (%.2f vs %.2f)" % [ratio, total, first])
	# a child piece does not echo
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.5, 0, -1.0)))
	b.hp = 30.0
	b.active = false
	await c.frames(3)
	var kid: Projectile = Projectile.new()
	kid.data["child"] = true
	var h := {"pos": b.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": 2.0, "knockback": 0.0,
		"weakspot": false, "armor": 1.0, "part": null, "robot": b, "projectile": kid, "weapon": "kunai", "dealt": 2.0, "killed": false}
	e.on_hit(kid, h)
	# an enemy bolt never echoes either
	var bolt: Robot = st.spawn_robot("scout", st.to_world(Vector3(-1.5, 0, -1.0)))
	bolt.hp = 30.0
	bolt.active = false
	bolt.is_projectile = true
	await c.frames(3)
	h["robot"] = bolt
	h["projectile"] = null
	e.on_hit(null, h)
	await c.frames(60)
	if b.hp < 30.0 - 0.001:
		errs.append("a child piece echoed (hp %.2f)" % b.hp)
	if bolt.hp < 30.0 - 0.001:
		errs.append("an enemy bolt echoed (hp %.2f)" % bolt.hp)
	kid.free()
	# a robot that dies before the ghost lands: nothing breaks
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -2.0)))
	d.hp = 30.0
	d.active = false
	await c.frames(3)
	e.on_hit(null, {"pos": d.global_position, "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": 2.0, "knockback": 0.0,
		"weakspot": false, "armor": 1.0, "part": null, "robot": d, "projectile": null, "weapon": "kunai", "killed": false})
	d.die(Vector3.ZERO, "kill", d.global_position)
	await c.frames(60)
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA echo pairing: seedbomb/leafrang hurt a scout in %d of 2" % odd)
	if odd < 2:
		errs.append("echo with seedbomb/leafrang hurt scouts in only %d of 2 tries" % odd)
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
