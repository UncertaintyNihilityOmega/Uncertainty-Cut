extends RefCounted
## A hit scout must be rooted and stay put for a second; a scout behind it must
## be skewered too.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["thornspear", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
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
	a.hp = 9.0
	b.hp = 9.0
	await c.frames(5)
	a.active = true
	var hp_a: float = a.hp
	var hp_b: float = b.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and is_instance_valid(a) and a.hp >= hp_a - 0.01:
		await c.frames(1)
		waited += 1
	await c.frames(3)
	var rooted: bool = is_instance_valid(a) and not a.dead and a.has_status("root")
	await c.frames(35)
	var at: Vector3 = a.global_position
	await c.frames(20)
	var moved: float = 0.0
	if is_instance_valid(a) and not a.dead:
		var d: Vector3 = a.global_position - at
		d.y = 0.0
		moved = d.length()
	var da: float = hp_a - (a.hp if is_instance_valid(a) and not a.dead else 0.0)
	var db: float = hp_b - (b.hp if is_instance_valid(b) and not b.dead else 0.0)
	var w = Registry.weapons["thornspear"]
	print("DATA thornspear: dmg first=%.2f second=%.2f, rooted=%s (hit after %d frames), moved %.2f m in 0.33 s, dps %.2f" % [da, db, str(rooted), waited, moved, w.damage / w.cooldown])
	if da <= 0.01:
		errs.append("the javelin did no damage to the first scout")
	elif not rooted:
		errs.append("the hit scout is not rooted")
	if moved > 0.15:
		errs.append("the rooted scout still walked %.2f m" % moved)
	if db <= 0.01:
		errs.append("the scout behind took no damage: the javelin did not pierce")
	# bosses are pinned for less than a normal robot
	var wt = Registry.weapons["thornspear"]
	var boss: Robot = st.spawn_robot("scout", st.to_world(Vector3(2.0, 0, -4.0)))
	boss.active = false
	boss.boss = true
	wt.on_hit(null, {"robot": boss, "pos": boss.global_position})
	var boss_t: float = float(boss.statuses.get("root", {}).get("t", 0.0))
	var norm: Robot = st.spawn_robot("scout", st.to_world(Vector3(-2.0, 0, -4.0)))
	norm.active = false
	wt.on_hit(null, {"robot": norm, "pos": norm.global_position})
	var norm_t: float = float(norm.statuses.get("root", {}).get("t", 0.0))
	print("DATA thornspear: root on boss %.2f s, on normal robot %.2f s" % [boss_t, norm_t])
	if boss_t <= 0.0 or boss_t > wt.BOSS_PIN_SECONDS + 0.01:
		errs.append("a boss was pinned for %.2f s (expected at most %.1f)" % [boss_t, wt.BOSS_PIN_SECONDS])
	if norm_t < wt.PIN_SECONDS - 0.01:
		errs.append("a normal robot was pinned for only %.2f s (expected %.1f)" % [norm_t, wt.PIN_SECONDS])
	# ---- skill "Bramble Line": the 3rd scrapped robot charges the next javelin, which lays a thorn line
	_park(lvl)
	Save.data.skills = {}
	wt.skill_progress()
	Skills.put("thornspear", "kills", 2)
	var dummy: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.0, 0, -3.0)))
	dummy.active = false
	Skills.on_kill(dummy, "thornspear")
	var charged: float = wt.skill_progress()
	if charged < 1.0:
		errs.append("3 scrapped robots gave skill_progress %.2f (expected 1.0)" % charged)
	var crosser: Robot = st.spawn_robot("scout", st.to_world(Vector3(2.0, 0, -3.0)))
	var control: Robot = st.spawn_robot("scout", st.to_world(Vector3(-2.0, 0, -3.0)))
	for r in [crosser, control]:
		r.active = false
		r.hp = 9.0
	await c.frames(70)
	lvl.thrower._next_ok = 0.0
	var js: Array = lvl.thrower.throw_toward(st.to_world(Vector3(0, 1.0, -12.0)))
	var flagged: bool = js.size() > 0 and js[0].data.get("thorn_line", false)
	await c.frames(40)
	var line: Node = null
	for n in lvl.shots_root.get_children():
		if n.has_method("add_thorn"):
			line = n
	var spots: Array = []
	if line != null:
		spots = line.spots
	var span: float = 0.0
	if spots.size() > 1:
		span = Vector2(spots[0].x - spots[-1].x, spots[0].z - spots[-1].z).length()
	var gap: float = 0.0
	if spots.size() > 1:
		gap = Vector2(spots[0].x - spots[1].x, spots[0].z - spots[1].z).length()
	print("DATA thornspear skill: charged progress %.2f, thorns %d, first gap %.2f m, line span %.1f m, progress after throw %.2f" % [charged, spots.size(), gap, span, wt.skill_progress()])
	if not flagged:
		errs.append("the charged javelin was not marked as a thorn-line shot")
	if spots.size() < 10:
		errs.append("the thorn line has only %d thorns (expected about 17)" % spots.size())
	elif span > 14.0 or gap < 0.5 or gap > 1.1:
		errs.append("thorn line shape is off (span %.1f m, gap %.2f m; expected <= 14 m, 0.8 m)" % [span, gap])
	if wt.skill_progress() >= 1.0:
		errs.append("the charge was not used up by the javelin")
	# a robot that steps onto a thorn is rooted and hurt, one off the line is not
	if spots.size() >= 10:
		crosser.global_position = spots[8]
		await c.frames(6)
		var rooted_now: bool = is_instance_valid(crosser) and crosser.has_status("root")
		var hurt: float = 9.0 - (crosser.hp if is_instance_valid(crosser) else 0.0)
		print("DATA thornspear skill: robot on the line rooted=%s hurt %.2f, robot off the line rooted=%s" % [str(rooted_now), hurt, str(control.has_status("root"))])
		if not rooted_now:
			errs.append("a robot walking into the thorn line was not rooted")
		if hurt < 0.4 or hurt > 0.7:
			errs.append("the thorn line hurt a robot for %.2f (expected 0.5)" % hurt)
		if control.has_status("root"):
			errs.append("a robot far from the thorn line was rooted")
	await c.frames(260)
	if is_instance_valid(line):
		errs.append("the thorn line is still there after 4 s")
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
