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


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


## One throw at the sky; says how many darts it made.
func _darts(c, lvl: Level, aim_to: Vector3) -> int:
	var b4: Array = lvl.shots_root.get_children()
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(aim_to)
	var n := 0
	for ch in lvl.shots_root.get_children():
		if ch is Projectile and not b4.has(ch):
			n += 1
	await c.frames(2)
	return n


## Surge "Bamboo Grove" (the 40th hit; a fan crosses it) and Mastery "Hawk Eye".
func _layers(c, lvl: Level) -> Array:
	var errs: Array = []
	await c.frames(90)   # darts of the earlier tests land first
	_clear(lvl)
	_park(lvl)
	var w: WeaponDef = Registry.weapons["bamboo_darts"]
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
		r.max_hp = 999.0
		r.hp = 999.0
		pair.append(r)
	await c.frames(10)
	# a miss is an attack and no hit
	var sky: Vector3 = lvl.player_eye() + Vector3(0, 60, 0)
	await _darts(c, lvl, sky)
	if Skills.count("bamboo_darts", "throws") != 1 or Skills.count("bamboo_darts", "hits") != 0:
		errs.append("a miss gave throws %d hits %d (expected 1 and 0)" % [Skills.count("bamboo_darts", "throws"), Skills.count("bamboo_darts", "hits")])
	Skills.put("bamboo_darts", "hits", 38)
	Skills.put("bamboo_darts", "throws", 0)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(o + Vector3(0, 0.9, 0))
	var grove := false
	for i in 40:
		await c.frames(1)
		if Skills.has_buff("Bamboo Grove"):
			grove = true
			break
	var hits_now := Skills.count("bamboo_darts", "hits")
	var left := Skills.buff_left("Bamboo Grove")
	if not grove or left > 20.0 or left < 15.0:
		errs.append("crossing the 40th hit did not start a 20 s Bamboo Grove (on %s, left %.1f, hits %d)" % [str(grove), left, hits_now])
	await c.frames(30)
	# while up: a normal throw fires 5 darts at the same step, the volley stays 7
	Skills.put("bamboo_darts", "throws", 0)
	var five: int = await _darts(c, lvl, sky)
	Skills.put("bamboo_darts", "throws", 3)
	var seven: int = await _darts(c, lvl, sky)
	Skills.remove_buff("Bamboo Grove")
	Skills.put("bamboo_darts", "throws", 0)
	var plain: int = await _darts(c, lvl, sky)
	print("DATA bamboo_darts layers: Grove %s (%.1f s) after hits %d, darts with Grove %d, volley with Grove %d, without %d" % [str(grove), left, hits_now, five, seven, plain])
	if five != w.GROVE_DARTS or seven != w.VOLLEY_DARTS or plain != 3:
		errs.append("darts with Grove / volley with Grove / plain were %d / %d / %d (expected 5 / 7 / 3)" % [five, seven, plain])
	# Mastery: 199 lifetime kills + one kill
	_park(lvl)
	Save.data.skills = {}
	Save.data["kills_total"] = {"bamboo_darts": w.mastery_kills - 1}
	var v: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	v.active = false
	v.max_hp = 1.0
	v.hp = 1.0
	await c.frames(3)
	for k in 3:
		if not is_instance_valid(v) or v.dead:
			break
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(v))
		await c.frames(30)
	var mastered := Skills.has_mastery("bamboo_darts")
	var perm := Skills.buff_left("Hawk Eye")
	var crit := Skills.sum("crit_chance")
	if not mastered or perm != INF or absf(crit - 0.1) > 0.001:
		errs.append("Mastery: mastered %s, Hawk Eye left %s, crit %.2f (expected permanent, 0.1)" % [str(mastered), str(perm), crit])
	Skills.put("bamboo_darts", "throws", 2)
	var third: int = await _darts(c, lvl, sky)
	Skills.put("bamboo_darts", "throws", 3)
	var fourth: int = await _darts(c, lvl, sky)
	print("DATA bamboo_darts mastery: mastered %s, crit %.2f, 3rd attack %d darts, 4th %d darts" % [str(mastered), crit, third, fourth])
	if third != w.VOLLEY_DARTS or fourth != 3:
		errs.append("with Hawk Eye the 3rd attack fired %d darts and the 4th %d (expected 7 and 3)" % [third, fourth])
	# +20% poison damage: a poisoned scout loses 1.2x per tick; the darts themselves never poison
	var pm := Skills.mult("poison_damage")
	var ps: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -4.0)))
	ps.active = false
	ps.max_hp = 99.0
	ps.hp = 99.0
	await c.frames(3)
	var p_hit_before: bool = ps.has_status("poison")
	ps.add_status("poison", 3.0, {"dps": 2.0})
	var hp0: float = ps.hp
	ps._tick_statuses(0.5)
	var tick: float = hp0 - ps.hp
	print("DATA bamboo_darts mastery: poison_damage x%.2f, a dps-2 poison tick took %.2f (plain 1.00), darts poison on their own: %s" % [pm, tick, str(p_hit_before)])
	if absf(pm - 1.2) > 0.001 or absf(tick - 1.2) > 0.01:
		errs.append("poison_damage x%.2f, poison tick %.2f (expected 1.2 and 1.2)" % [pm, tick])
	lvl.thrower._next_ok = 0.0
	var pk: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -2.0)))
	pk.active = false
	pk.max_hp = 99.0
	pk.hp = 99.0
	await c.frames(3)
	lvl.thrower.throw_toward(Projectile.chest(pk))
	await c.frames(40)
	if pk.has_status("poison"):
		errs.append("the darts poisoned a scout (they must not)")
	await c.frames(10)
	_clear(lvl)
	return errs
