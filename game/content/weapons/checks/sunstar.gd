extends RefCounted
## One throw must damage both of two scouts standing in a line (pierce 1).


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["sunstar", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	a.active = false
	var hand: Vector3 = lvl.thrower.hand.global_position
	var dir: Vector3 = a.global_position - hand
	dir.y = 0.0
	dir = dir.normalized()
	var b: Robot = st.spawn_robot("scout", a.global_position + dir * 1.3)
	b.active = false
	await c.frames(3)
	var hp_a: float = a.hp
	var hp_b: float = b.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(45)
	var da: float = hp_a - (a.hp if not a.dead else 0.0)
	var db: float = hp_b - (b.hp if not b.dead else 0.0)
	print("DATA sunstar: damage first=%.2f second=%.2f (def %.2f)" % [da, db, Registry.weapons["sunstar"].damage])
	if da <= 0.01:
		errs.append("the first scout took no damage")
	if db <= 0.01:
		errs.append("the second scout in line took no damage: the star did not pierce (first %.2f, second %.2f)" % [da, db])
	errs.append_array(await _storm(c, lvl))
	await c.free_level(lvl)
	return errs


## Skill: the 30th star halves the cooldown for 3 s and pierces 3 scouts in a line.
func _storm(c, lvl: Level) -> Array:
	var errs: Array = []
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["sunstar"]
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var hand: Vector3 = lvl.thrower.hand.global_position
	var dir: Vector3 = a.global_position - hand
	dir.y = 0.0
	dir = dir.normalized()
	var line: Array = [a]
	for k in 2:
		line.append(st.spawn_robot("scout", a.global_position + dir * (1.3 * (k + 1))))
	for r in line:
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
	await c.frames(3)
	var hp0: Array = []
	for r in line:
		hp0.append(r.hp)
	Skills.put("sunstar", "throws", 29)
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(Projectile.chest(a))
	var cd_storm: float = lvl.thrower._next_ok - TimeCtl.real_now()
	var pierce: int = shots[0].pierce_left if shots.size() > 0 else 0
	var prog: float = w.skill_progress()
	await c.frames(45)
	var hit := 0
	for i in line.size():
		if line[i].hp < hp0[i] - 0.01:
			hit += 1
	# wait for the storm to end, then one normal throw
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3200:
		await c.frames(5)
	var prog_after: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	var cd_normal: float = lvl.thrower._next_ok - TimeCtl.real_now()
	var ratio: float = cd_normal / maxf(cd_storm, 0.001)
	print("DATA sunstar skill: storm star pierce %d, hit %d of 3 scouts, cooldown storm %.3f vs normal %.3f (rate x%.2f), ring %.2f in storm / %.2f after" % [pierce, hit, cd_storm, cd_normal, ratio, prog, prog_after])
	if pierce < 3:
		errs.append("a storm star has pierce_left %d (expected 3)" % pierce)
	if hit < 3:
		errs.append("the storm star damaged only %d of 3 scouts in a line" % hit)
	if ratio < 1.8:
		errs.append("the storm gives only %.2fx throws per second (expected 1.8+)" % ratio)
	if prog < 1.0:
		errs.append("the ring is %.2f during the storm (expected 1.0)" % prog)
	if prog_after >= 0.5:
		errs.append("the ring is %.2f after the storm (expected near 0)" % prog_after)
	Save.data.skills = {}
	return errs
