extends RefCounted
## A scout hit with kunai + gale is blown at least 2.5 m away from the player; an airborne
## robot (a drone) takes at least 1.45x the damage. Children and enemy bolts are not blown.


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "gale"
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var e = Registry.elements["gale"]
	var base: float = Registry.weapons["kunai"].damage * e.damage_mult
	var feet: Vector3 = lvl.player_feet()
	# a scout on the ground
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	a.hp = 30.0
	a.active = false
	await c.frames(5)
	var d0: float = _flat(a.global_position - feet)
	var hp0: float = a.hp
	await _hit(c, lvl, a)
	var loss_scout: float = hp0 - a.hp
	await c.frames(60)
	var moved: float = _flat(a.global_position - feet) - d0
	a.set_physics_process(false)
	a.global_position += Vector3(0, 80, 0)
	# a drone in the air
	var dr: Robot = st.spawn_robot("drone", st.to_world(Vector3(0, 0, -1.0)))
	dr.hp = 30.0
	dr.active = false
	await c.frames(10)
	var airborne: bool = dr.flying or dr.vel.y > 1.0
	var hp1: float = dr.hp
	await _hit(c, lvl, dr)
	var loss_drone: float = hp1 - dr.hp
	await c.frames(5)
	print("DATA gale: scout blown %.2f m (loss %.2f), drone (flying=%s) loss %.2f = x%.2f of %.2f, damage_mult %.2f, speed_mult %.2f" % [moved, loss_scout, str(airborne), loss_drone, loss_drone / maxf(base, 0.001), base, e.damage_mult, e.speed_mult])
	if moved < 2.5:
		errs.append("the scout was blown only %.2f m away from the player, expected >= 2.5" % moved)
	if loss_scout > base * 1.2:
		errs.append("a grounded scout took %.2f, expected about %.2f (no air bonus on the ground)" % [loss_scout, base])
	if not airborne:
		errs.append("the drone is not counted as airborne")
	if loss_drone < base * 1.45:
		errs.append("the drone took %.2f, expected >= %.2f (x1.45 of %.2f)" % [loss_drone, base * 1.45, base])
	dr.set_physics_process(false)
	dr.global_position += Vector3(0, 80, 0)
	# a child piece and an enemy bolt are not blown
	Save.data.infusion = ""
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
	if f.vel.length() > 0.01:
		errs.append("a child piece blew a robot away")
	if g.vel.length() > 0.01:
		errs.append("an enemy bolt was blown away")
	kid.free()
	_park(lvl)
	Save.data.infusion = "gale"
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA gale pairing: seedbomb/leafrang hurt a scout in %d of 2" % odd)
	if odd < 2:
		errs.append("gale with seedbomb/leafrang hurt scouts in only %d of 2 tries" % odd)
	Save.data.infusion = ""
	await c.free_level(lvl)
	return errs


func _flat(v: Vector3) -> float:
	v.y = 0.0
	return v.length()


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
		var hp2: float = 0.0
		for x in [r, r2]:
			if is_instance_valid(x) and not x.dead:
				hp2 += x.hp
				x.set_physics_process(false)
				x.global_position += Vector3(0, 80, 0)
		if hp2 < hp0 - 0.01:
			hurt += 1
	Save.data.loadout = ["kunai", "", ""]
	return hurt
