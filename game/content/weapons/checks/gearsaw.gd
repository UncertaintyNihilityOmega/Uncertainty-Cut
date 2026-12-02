extends RefCounted
## One throw at the nearest of three scouts must hurt at least one other scout
## the saw was not aimed at (it ricochets on).


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["gearsaw", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(-2.2, 0, -2.2)))
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(2.4, 0, -3.0)))
	for r in [a, b, d]:
		r.active = false
		r.hp = 9.0
	await c.frames(10)
	var hp: Array = [a.hp, b.hp, d.hp]
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(120)
	var robots: Array = [a, b, d]
	var loss: Array = []
	var hurt: int = 0
	for i in 3:
		var r: Robot = robots[i]
		var l: float = hp[i] - (r.hp if is_instance_valid(r) and not r.dead else 0.0)
		loss.append(l)
		if l > 0.01:
			hurt += 1
	var w: WeaponDef = Registry.weapons["gearsaw"]
	print("DATA gearsaw: loss first=%.2f second=%.2f third=%.2f, robots hurt %d/3, dps %.2f" % [loss[0], loss[1], loss[2], hurt, w.damage / w.cooldown])
	if loss[0] <= 0.01:
		errs.append("the saw did not hurt the scout it was thrown at")
	if hurt < 2:
		errs.append("the saw hurt only %d scout(s): it did not ricochet to a second robot" % hurt)
	# ---- skill "Overclock": ricochets are counted; after 10 the next saw is bigger and cuts through 6 robots
	var counted: int = Skills.count("gearsaw", "bounces")
	if counted < 1:
		errs.append("ricochets between robots were not counted (bounces %d)" % counted)
	_park(lvl)
	Save.data.skills = {}
	Skills.put("gearsaw", "bounces", 10)
	var ring: Array = []
	for k in 6:
		var ang: float = k * TAU / 6.0
		var rb: Robot = st.spawn_robot("scout", st.to_world(Vector3(sin(ang) * 3.0, 0, -1.2 - cos(ang) * 3.0)))
		rb.active = false
		rb.max_hp = 99.0
		rb.hp = 99.0
		ring.append(rb)
	await c.frames(70)
	var prog: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	var sh: Array = lvl.thrower.throw_toward(Projectile.chest(ring[0]))
	var big: Projectile = sh[0] if sh.size() > 0 else null
	var pl: int = big.pierce_left if big else 0
	var hr: float = big.hit_radius if big else 0.0
	var sc: float = 0.0
	if big and big.visual.get_child_count() > 0:
		sc = (big.visual.get_child(0) as Node3D).scale.x
	await c.frames(150)
	var cut: int = 0
	for rb in ring:
		if is_instance_valid(rb) and not rb.dead and rb.hp < 99.0 - 0.01:
			cut += 1
		elif is_instance_valid(rb) and rb.dead:
			cut += 1
	print("DATA gearsaw skill: progress %.2f, overclocked pierce %d (normal %d), hit_radius %.2f, part scale %.2f, scouts of 6 cut %d, bounces left %d" % [prog, pl, w.pierce, hr, sc, cut, Skills.count("gearsaw", "bounces")])
	if prog < 1.0:
		errs.append("10 ricochets gave skill_progress %.2f (expected 1.0)" % prog)
	if pl != 6 or hr < w.hit_radius * 1.4 or sc < 1.4:
		errs.append("the overclocked saw is not bigger / does not carry 6 cuts (pierce %d, hit_radius %.2f, scale %.2f)" % [pl, hr, sc])
	if cut < 5:
		errs.append("the overclocked saw cut only %d of 6 scouts 3 m apart (expected 5+)" % cut)
	if Skills.count("gearsaw", "bounces") >= 10:
		errs.append("the charge was not used up by the overclocked saw")
	if Registry.weapons["gearsaw"].pierce != 3:
		errs.append("the shared def was changed at runtime")
	errs.append_array(await _layers(c, lvl))
	await c.free_level(lvl)
	return errs


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


func _target(c, lvl: Level, hp: float, local: Vector3) -> Robot:
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(local))
	a.active = false
	a.max_hp = hp
	a.hp = hp
	await c.frames(3)
	return a


## Surge "Full Throttle" (20th kill: +30% attack speed for 20 s) and Mastery "Gearhead".
func _layers(c, lvl: Level) -> Array:
	var errs: Array = []
	_clear(lvl)
	_park(lvl)
	var w: WeaponDef = Registry.weapons["gearsaw"]
	var a: Robot = await _target(c, lvl, 1.0, Vector3(0, 0, -3.0))
	Skills.put("gearsaw", "kills", 19)
	for k in 3:
		if not is_instance_valid(a) or a.dead:
			break
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(a))
		await c.frames(50)
	var on := Skills.has_buff("Full Throttle")
	var left := Skills.buff_left("Full Throttle")
	var spd := Skills.mult("attack_speed")
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	var cd: float = lvl.thrower._next_ok - TimeCtl.real_now()
	print("DATA gearsaw layers: Full Throttle %s (%.1f s), attack speed x%.2f, cooldown %.3f s (normal %.2f)" % [str(on), left, spd, cd, w.cooldown])
	if not on or left > 20.0 or left < 15.0:
		errs.append("the 20th kill did not start a 20 s Full Throttle (on %s, left %.1f, kills %d)" % [str(on), left, Skills.count("gearsaw", "kills")])
	if absf(spd - 1.3) > 0.01:
		errs.append("Full Throttle attack speed x%.2f (expected 1.3)" % spd)
	if cd > w.cooldown / 1.29:
		errs.append("the cooldown after a throw with Full Throttle is %.3f s (expected %.3f or less)" % [cd, w.cooldown / 1.29])
	Skills.remove_buff("Full Throttle")
	# Mastery: 199 lifetime kills + one kill
	_park(lvl)
	Save.data.skills = {}
	Save.data["kills_total"] = {"gearsaw": w.mastery_kills - 1}
	var v: Robot = await _target(c, lvl, 1.0, Vector3(0, 0, -3.0))
	for k in 3:
		if not is_instance_valid(v) or v.dead:
			break
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(v))
		await c.frames(50)
	var mastered := Skills.has_mastery("gearsaw")
	var perm := Skills.buff_left("Gearhead")
	var ps := Skills.mult("projectile_speed")
	var pd := Skills.mult("projectile_damage")
	if not mastered or perm != INF or absf(ps - 1.1) > 0.01 or absf(pd - 1.1) > 0.01:
		errs.append("Mastery: mastered %s, Gearhead left %s, projectile speed x%.2f, projectile damage x%.2f (expected permanent, 1.1 and 1.1)" % [str(mastered), str(perm), ps, pd])
	# Overclock after 6 ricochets: 5 + one real ricochet between two scouts
	_park(lvl)
	Save.data.skills = {}
	Skills.put("gearsaw", "bounces", 5)
	var before := w.skill_progress()
	var s1: Robot = await _target(c, lvl, 99.0, Vector3(0, 0, -2.0))
	var s2: Robot = await _target(c, lvl, 99.0, Vector3(-2.2, 0, -3.0))
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(s1))
	await c.frames(100)
	var after := w.skill_progress()
	var rico := Skills.count("gearsaw", "bounces")
	print("DATA gearsaw mastery: mastered %s, projectile speed x%.2f, projectile damage x%.2f, ring %.2f -> %.2f after a ricochet (bounces %d)" % [str(mastered), ps, pd, before, after, rico])
	if before >= 1.0 or after < 1.0 or rico < 6:
		errs.append("Gearhead: ring %.2f -> %.2f, ricochets %d (expected <1, 1.0, 6+)" % [before, after, rico])
	await c.frames(10)
	_clear(lvl)
	return errs
