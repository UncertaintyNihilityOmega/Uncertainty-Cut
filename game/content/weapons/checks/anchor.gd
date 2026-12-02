extends RefCounted
## An anchor dropped between three scouts: the floor crash must hurt at least two of them.
## Surge "Deep Anchor": the 15th kill gives +30% miss chance for 20 s and a 3.5 m shockwave (a scout
## 3.7 m from the impact is hurt only with the buff; the engine adds 0.5 m slack to every radius).
## Mastery "Moss Heart": the 200th kill gives +10% miss chance and +1 shield heart for good and Undertow every 3rd anchor.
## A direct hit starts the quake at the hit robot's feet: a second scout 2 m away is hurt.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


func _throw_at(c, lvl: Level, aim: Vector3) -> Vector3:
	var spot: Array = [Vector3.INF]
	lvl.thrower._next_ok = 0.0
	var p: Projectile = lvl.thrower.throw_toward(aim)[0]
	p.tree_exiting.connect(func(): spot[0] = p.global_position)
	for i in 150:
		if not is_instance_valid(p):
			break
		await c.frames(1)
	await c.frames(10)
	return spot[0]


func _kill_with_anchor(c, lvl: Level, st: Station, at: Vector3) -> void:
	var victim: Robot = st.spawn_robot("scout", at)
	victim.active = false
	victim.max_hp = 1.0
	victim.hp = 1.0
	await c.frames(3)
	for i in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(victim))
		await c.frames(70)
		if not is_instance_valid(victim) or victim.dead:
			break


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["anchor", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var bots: Array = []
	for local in [Vector3(-1.0, 0, -2.0), Vector3(1.0, 0, -2.0), Vector3(0, 0, -3.0)]:
		var r: Robot = st.spawn_robot("scout", st.to_world(local))
		r.active = false
		bots.append(r)
	await c.frames(10)
	var w = Registry.weapons["anchor"]
	var spot: Array = [Vector3.INF]
	var aim: Vector3 = st.to_world(Vector3(0, 0, -2.2))
	var ps: Array = lvl.thrower.throw_toward(aim)
	var p: Projectile = ps[0]
	p.tree_exiting.connect(func(): spot[0] = p.global_position)
	for i in 150:
		if not is_instance_valid(p):
			break
		await c.frames(1)
	await c.frames(10)
	var hurt: int = 0
	var loss: float = 0.0
	for r in bots:
		var hp: float = 0.0
		if is_instance_valid(r) and not r.dead:
			hp = r.hp
		loss += 3.0 - hp
		if hp < 3.0 - 0.01:
			hurt += 1
	var quake: float = w.get_script().get_script_constant_map()["QUAKE_DAMAGE"]
	print("DATA anchor: %d of 3 scouts hurt, total loss %.2f, landed at %s, dps single %.2f, quake dmg %.1f" % [hurt, loss, str(spot[0]), w.damage / w.cooldown, quake])
	if hurt < 2:
		errs.append("the anchor crash hurt only %d of 3 scouts (expected 2+, total loss %.2f)" % [hurt, loss])
	# ---- skill: the 4th anchor drags scouts 4 m away in before its shockwave
	for r in bots:
		if is_instance_valid(r):
			r.global_position += Vector3(0, 80, 0)
			r.set_physics_process(false)
	Skills.put("anchor", "throws", 2)
	var prog2: float = w.skill_progress()
	Skills.put("anchor", "throws", 3)
	var prog3: float = w.skill_progress()
	var aim2: Vector3 = st.to_world(Vector3(0, 0, -2.5))
	var pa: Robot = st.spawn_robot("scout", st.to_world(Vector3(-3.9, 0, -2.5)))
	var pb: Robot = st.spawn_robot("scout", st.to_world(Vector3(3.9, 0, -2.5)))
	for r in [pa, pb]:
		r.active = false
	await c.frames(10)
	var start_d: Array = [pa.global_position.distance_to(aim2), pb.global_position.distance_to(aim2)]
	var near_d: Array = [start_d[0], start_d[1]]
	var hurt_at: Array = [-1, -1]
	lvl.thrower._next_ok = 0.0
	var p4: Projectile = lvl.thrower.throw_toward(aim2)[0]
	var flagged: bool = p4.data.get("undertow", false)
	for i in 120:
		await c.frames(1)
		var rs: Array = [pa, pb]
		for k in 2:
			var r: Robot = rs[k]
			if hurt_at[k] < 0 and is_instance_valid(r) and r.hp >= 3.0 - 0.001:
				near_d[k] = minf(near_d[k], r.global_position.distance_to(aim2))
			elif hurt_at[k] < 0:
				hurt_at[k] = i
	var closer: float = minf(start_d[0] - near_d[0], start_d[1] - near_d[1])
	print("DATA anchor skill: progress at 2 throws %.2f, at 3 %.2f, 4th anchor flagged %s, scouts %.2f / %.2f m from the impact -> %.2f / %.2f before the quake hit them (frames %d / %d), pull lead %.2f s" % [prog2, prog3, str(flagged), start_d[0], start_d[1], near_d[0], near_d[1], hurt_at[0], hurt_at[1], w.PULL_LEAD])
	if prog3 < 0.99:
		errs.append("skill_progress after 3 anchors is %.2f (expected 1.0)" % prog3)
	if not flagged:
		errs.append("the 4th anchor was not marked as Undertow")
	if closer < 1.5:
		errs.append("the scouts were pulled only %.2f m closer before the shockwave (expected 1.5+)" % closer)
	if hurt_at[0] < 0 or hurt_at[1] < 0:
		errs.append("the shockwave did not hurt both pulled scouts (%d / %d)" % [hurt_at[0], hurt_at[1]])
	# ---- Surge: the 15th kill starts Deep Anchor
	for r in [pa, pb]:
		if is_instance_valid(r):
			r.queue_free()
	_clear(lvl)
	Skills.put("anchor", "kills", 14)
	var ring14: float = w.skill_progress()
	await _kill_with_anchor(c, lvl, st, st.to_world(Vector3(0, 0, -3.0)))
	var kills_now: int = Skills.count("anchor", "kills")
	var taken: float = Skills.miss_chance(false)
	var taken_p: float = Skills.miss_chance(true)
	var left_d: float = Skills.buff_left("Deep Anchor")
	# the anchor lands on the aimed floor point: put a scout 3.7 m from it (a first throw lets the floor settle)
	var aim3: Vector3 = st.to_world(Vector3(0, 0, -2.5))
	Skills.remove_buff("Deep Anchor")
	await _throw_at(c, lvl, aim3)
	var land: Vector3 = aim3
	var edge: Robot = st.spawn_robot("scout", land + Vector3(3.7, 0, 0))
	edge.active = false
	edge.max_hp = 99.0
	edge.hp = 99.0
	edge.set_physics_process(false)
	edge.global_position = Vector3(land.x + 3.7, land.y - 0.15, land.z)
	await c.frames(3)
	var d_edge: float = edge.global_position.distance_to(land)
	await _throw_at(c, lvl, aim3)
	var loss_plain: float = 99.0 - edge.hp
	Skills.add_buff("Deep Anchor", w.DEEP_SECS, w.DEEP_MULTS, w.DEEP_COLOR)
	await _throw_at(c, lvl, aim3)
	var loss_deep: float = 99.0 - edge.hp
	print("DATA anchor surge: ring at 14 kills %.2f, kills %d, miss %.2f / %.2f, buff %.1f s, scout %.2f m from the impact lost %.2f without the buff and %.2f with it" % [ring14, kills_now, taken, taken_p, left_d, d_edge, loss_plain, loss_deep])
	if kills_now != 15:
		errs.append("the test kill left %d kills (expected 15)" % kills_now)
	if absf(taken - 0.3) > 0.01 or absf(taken_p - 0.3) > 0.01 or left_d > 20.0 or left_d < 15.0:
		errs.append("the 15th kill gave miss chance %.2f / %.2f for %.1f s (expected 0.3 for 20)" % [taken, taken_p, left_d])
	if loss_plain > 0.01:
		errs.append("a scout %.2f m from the impact was hurt without Deep Anchor (%.2f)" % [d_edge, loss_plain])
	if loss_deep <= 0.01:
		errs.append("Deep Anchor's 3.5 m shockwave did not reach a scout %.2f m from the impact" % d_edge)
	if is_instance_valid(edge):
		edge.queue_free()

	# ---- Mastery: the 200th kill gives Moss Heart and Undertow every 3rd anchor
	_clear(lvl)
	var cyc_before: int = w._cycle()
	Save.data["kills_total"] = {"anchor": w.mastery_kills - 1}
	await _kill_with_anchor(c, lvl, st, st.to_world(Vector3(0, 0, -3.0)))
	var mastered: bool = Skills.has_mastery("anchor")
	var perm: float = Skills.buff_left("Moss Heart")
	var taken_m: float = Skills.miss_chance(false)
	var taken_mp: float = Skills.miss_chance(true)
	await c.frames(3)
	var shield_max: int = lvl.shield_max
	var cyc_after: int = w._cycle()
	Skills.put("anchor", "throws", 2)
	var ring3: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	var p3: Projectile = lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -2.5)))[0]
	var third: bool = p3.data.get("undertow", false)
	print("DATA anchor mastery: lifetime %d mastered %s, Moss Heart left %s miss %.2f / %.2f, shield_max %d, cycle %d -> %d, ring before the 3rd %.2f, 3rd anchor pulls %s" % [Skills.lifetime_kills("anchor"), str(mastered), str(perm), taken_m, taken_mp, shield_max, cyc_before, cyc_after, ring3, str(third)])
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Moss Heart (mastered %s, left %s)" % [str(mastered), str(perm)])
	if absf(taken_m - 0.1) > 0.01 or absf(taken_mp - 0.1) > 0.01:
		errs.append("Moss Heart miss chance is %.2f / %.2f (expected 0.1)" % [taken_m, taken_mp])
	if shield_max < 1 or w.slot_shield != 0:
		errs.append("Moss Heart gave shield_max %d without a shield weapon (expected 1+)" % shield_max)
	if cyc_before != 4 or cyc_after != 3 or ring3 < 0.99:
		errs.append("Undertow cycle %d -> %d, ring %.2f (expected 4 -> 3, ring 1.0)" % [cyc_before, cyc_after, ring3])
	if not third:
		errs.append("the 3rd anchor after Mastery did not pull (Undertow)")
	await c.frames(40)
	# ---- direct hit: the quake starts at the hit robot's feet (scout B, 2 m beside it, is hurt; B 99 hp)
	_clear(lvl)
	for r in lvl.robots():
		if is_instance_valid(r) and r.global_position.y < 50.0:
			r.global_position += Vector3(0, 80, 0)
			r.set_physics_process(false)
	var ha: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -3.0)))
	var hb: Robot = st.spawn_robot("scout", st.to_world(Vector3(2.0, 0, -3.0)))
	for r in [ha, hb]:
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
		r.set_physics_process(false)
	await c.frames(10)
	var d_ab: float = ha.global_position.distance_to(hb.global_position)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(ha))
	await c.frames(80)
	var loss_a: float = 99.0 - ha.hp if is_instance_valid(ha) else 99.0
	var loss_b: float = 99.0 - hb.hp if is_instance_valid(hb) else 99.0
	var quake_b: float = w.QUAKE_DAMAGE * clampf(1.0 - d_ab / (w.QUAKE_RADIUS + 0.5), 0.3, 1.0)
	print("DATA anchor direct hit: A lost %.2f (direct), B %.2f m away lost %.2f (quake with falloff %.2f)" % [loss_a, d_ab, loss_b, quake_b])
	if loss_a < 1.0:
		errs.append("the anchor did not hit scout A directly (lost %.2f)" % loss_a)
	if loss_b < quake_b * 0.8:
		errs.append("a direct hit made no shockwave: scout B %.2f m away lost %.2f (expected about %.2f)" % [d_ab, loss_b, quake_b])
	for r in [ha, hb]:
		if is_instance_valid(r):
			r.queue_free()
	_clear(lvl)
	await c.free_level(lvl)
	return errs
