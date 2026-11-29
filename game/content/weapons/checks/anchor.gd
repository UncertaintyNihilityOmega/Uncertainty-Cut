extends RefCounted
## An anchor dropped between three scouts: the floor crash must hurt at least two of them.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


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
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
