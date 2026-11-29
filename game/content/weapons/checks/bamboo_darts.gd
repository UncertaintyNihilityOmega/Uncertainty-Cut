extends RefCounted
## One throw must make three darts that fly in slightly different directions.


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["bamboo_darts", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	var before: int = lvl.shots_root.get_child_count()
	var ps: Array = lvl.thrower.throw_toward(lvl.thrower.hand.global_position + Vector3(0, 0, -20))
	var after: int = lvl.shots_root.get_child_count()
	var widest: float = 0.0
	for i in ps.size():
		for k in ps.size():
			widest = maxf(widest, rad_to_deg(ps[i].vel.angle_to(ps[k].vel)))
	var w: WeaponDef = Registry.weapons["bamboo_darts"]
	print("DATA bamboo_darts: projectiles %d (shots_root %d -> %d), widest fan %.1f deg, dps single %.2f, dps all three %.2f" % [ps.size(), before, after, widest, w.damage / w.cooldown, w.damage * w.count / w.cooldown])
	if after - before != 3 or ps.size() != 3:
		errs.append("one throw made %d projectiles (expected 3)" % (after - before))
	if widest < 6.0 or widest > 10.0:
		errs.append("the fan is %.1f degrees wide (expected about 8)" % widest)
	# two scouts standing 1.2 m apart at about 6 m must both be hit by one throw
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)
	var st: Station = lvl.current_station()
	var hand: Vector3 = lvl.thrower.hand.global_position
	var fwd: Vector3 = st.to_world(Vector3(0, 0, -6.0)) - hand
	fwd.y = 0.0
	fwd = fwd.normalized()
	var o: Vector3 = Vector3(hand.x, st.to_world(Vector3.ZERO).y, hand.z) + fwd * 6.0
	var side: Vector3 = fwd.cross(Vector3.UP)
	var pair: Array = []
	for sgn in [-1.0, 1.0]:
		var r: Robot = st.spawn_robot("scout", o + side * 0.6 * sgn)
		r.active = false
		r.hp = 9.0
		pair.append(r)
	await c.frames(60)  # let the first throw's cooldown pass
	var fired: Array = lvl.thrower.throw_toward(o + Vector3(0, 0.9, 0))
	await c.frames(40)
	var hit: int = 0
	for r in pair:
		if not is_instance_valid(r) or r.dead or r.hp < 9.0 - 0.01:
			hit += 1
	print("DATA bamboo_darts: scouts hit by one throw at 6 m, 1.2 m apart: %d/2 (%d darts)" % [hit, fired.size()])
	if hit < 2:
		errs.append("one throw hit only %d of 2 scouts standing 1.2 m apart at 6 m" % hit)
	# ---- skill "Volley": the 4th throw fires 7 darts over a 40 degree fan
	Save.data.skills = {}
	Skills.put("bamboo_darts", "throws", 2)
	var aim_to: Vector3 = lvl.thrower.hand.global_position + Vector3(0, 0, -20)
	var sizes: Array = []
	var span: float = 0.0
	for n in 3:   # throws 3, 4 and 5
		lvl.thrower._next_ok = 0.0
		var b4: Array = lvl.shots_root.get_children()
		lvl.thrower.throw_toward(aim_to)
		var made: Array = []
		for ch in lvl.shots_root.get_children():
			if ch is Projectile and not b4.has(ch):
				made.append(ch)
		sizes.append(made.size())
		if n == 1:
			for i in made.size():
				for k in made.size():
					var a: Vector3 = Vector3(made[i].vel.x, 0, made[i].vel.z)
					var d: Vector3 = Vector3(made[k].vel.x, 0, made[k].vel.z)
					span = maxf(span, rad_to_deg(a.angle_to(d)))
		await c.frames(2)
	print("DATA bamboo_darts skill: darts per throw 3/4/5 = %s, volley span %.1f deg, progress now %.2f" % [str(sizes), span, w.skill_progress()])
	if sizes != [3, 7, 3]:
		errs.append("darts per throw 3/4/5 were %s (expected [3, 7, 3])" % str(sizes))
	if span < 36.0 or span > 44.0:
		errs.append("the volley fan spans %.1f degrees (expected 36 to 44)" % span)
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
