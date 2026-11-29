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
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
