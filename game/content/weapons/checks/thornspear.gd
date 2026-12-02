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
	var feeder: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -8.0)))
	feeder.active = false
	feeder.max_hp = 999.0
	feeder.hp = 999.0
	await c.frames(5)
	Skills.put("thornspear", "hits", 3)
	var fed: bool = await _throw_hit(c, lvl, feeder)
	var charged: float = wt.skill_progress()
	feeder.set_physics_process(false)
	feeder.global_position += Vector3(0, 80, 0)
	if not fed or charged < 1.0:
		errs.append("the 4th hit (landed %s) gave skill_progress %.2f (expected 1.0)" % [str(fed), charged])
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


## Throws javelins (up to 3) at a robot until one lands a hit.
func _throw_hit(c, lvl: Level, r: Robot) -> bool:
	var before := Skills.count("thornspear", "hits")
	for k in 3:
		if not is_instance_valid(r):
			return false
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(r))
		for i in 40:
			await c.frames(1)
			if Skills.count("thornspear", "hits") > before:
				await c.frames(2)
				return true
	return false


## Counters, Rhythm (4th hit, 3rd with Briar), Surge "Thorn Rain" and Mastery "Briar".
func _layers(c, lvl: Level) -> Array:
	var errs: Array = []
	_clear(lvl)
	_park(lvl)
	var w: WeaponDef = Registry.weapons["thornspear"]
	var a: Robot = await _target(c, lvl, 999.0, Vector3(0, 0, -3.0))
	# a miss is an attack and no hit
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	if Skills.count("thornspear", "throws") != 1 or Skills.count("thornspear", "hits") != 0:
		errs.append("a miss gave throws %d hits %d (expected 1 and 0)" % [Skills.count("thornspear", "throws"), Skills.count("thornspear", "hits")])
	await c.frames(40)
	# Rhythm: the 3rd hit does not charge, the 4th does
	Skills.put("thornspear", "hits", 2)
	var h3: bool = await _throw_hit(c, lvl, a)
	var ch3: int = Skills.count("thornspear", "charged")
	var h4: bool = await _throw_hit(c, lvl, a)
	var ch4: int = Skills.count("thornspear", "charged")
	if not h3 or not h4 or ch3 != 0 or ch4 != 1:
		errs.append("Bramble Line: charged after the 3rd hit %d, after the 4th %d (expected 0 and 1; landed %s %s)" % [ch3, ch4, str(h3), str(h4)])
	Skills.put("thornspear", "charged", 0)
	# Surge: 14 kills + one kill charges Thorn Rain; the next javelin drops 6 thorns that root and hurt a scout 2 m away
	Skills.put("thornspear", "kills", 14)
	Skills.on_kill(a, "thornspear")
	var ring: float = w.skill_progress()
	var rain: int = Skills.count("thornspear", "rain")
	if rain != 1 or ring < 0.99:
		errs.append("15 kills gave rain %d ring %.2f (expected 1 and 1.0)" % [rain, ring])
	a.global_position += Vector3(0, 80, 0)
	a.set_physics_process(false)
	a = await _target(c, lvl, 999.0, Vector3(0, 0, -3.0))
	var b: Robot = await _target(c, lvl, 999.0, Vector3(2.0, 0, -3.0))
	var hp_b: float = b.hp
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(a))
	var ids := {}
	var rooted := false
	for i in 60:
		await c.frames(1)
		for n in lvl.shots_root.get_children():
			if n is Projectile and n.data.get("rain_thorn", false):
				ids[n.get_instance_id()] = true
		if is_instance_valid(b) and b.has_status("root"):
			rooted = true
	var hurt: float = hp_b - (b.hp if is_instance_valid(b) else 0.0)
	print("DATA thornspear layers: rain thorns %d, scout 2 m away rooted %s hurt %.2f, rain left %d" % [ids.size(), str(rooted), hurt, Skills.count("thornspear", "rain")])
	if ids.size() != w.RAIN_THORNS:
		errs.append("Thorn Rain made %d thorns (expected %d)" % [ids.size(), w.RAIN_THORNS])
	if not rooted:
		errs.append("the scout 2 m from the landing point was not rooted by a thorn")
	if hurt < 0.9:
		errs.append("the thorns hurt the scout 2 m away for %.2f (expected 1.0+)" % hurt)
	if Skills.count("thornspear", "rain") != 0:
		errs.append("the rain charge was not used up")
	# per-robot break: a second thorn right after a root does not refresh it; bosses are rooted for half as long
	var boss: Robot = await _target(c, lvl, 999.0, Vector3(-2.0, 0, -3.0))
	boss.boss = true
	w._thorn_root(boss)
	var t_boss: float = float(boss.statuses.get("root", {}).get("t", 0.0))
	var free_until: float = float(boss.get_meta("rain_free_until", -1.0))
	if t_boss <= 0.0 or t_boss > w.RAIN_BOSS_ROOT + 0.01 or free_until < boss.age + w.RAIN_BOSS_ROOT + 0.99:
		errs.append("boss thorn root %.2f s, free until %.2f (age %.2f)" % [t_boss, free_until, boss.age])
	# Mastery: 199 lifetime kills + one kill
	_park(lvl)
	Skills.remove_buff("Briar")
	Save.data.skills = {}
	Save.data["kills_total"] = {"thornspear": w.mastery_kills - 1}
	var v: Robot = await _target(c, lvl, 1.0, Vector3(0, 0, -3.0))
	await _throw_hit(c, lvl, v)
	await c.frames(10)
	var mastered := Skills.has_mastery("thornspear")
	var perm := Skills.buff_left("Briar")
	var crit := Skills.sum("crit_chance")
	if not mastered or perm != INF or absf(crit - 0.1) > 0.001:
		errs.append("Mastery: mastered %s, Briar left %s, crit %.2f (expected permanent, 0.1)" % [str(mastered), str(perm), crit])
	# with Briar the 3rd hit charges
	Save.data.skills = {}
	var m: Robot = await _target(c, lvl, 999.0, Vector3(0, 0, -3.0))
	Skills.put("thornspear", "hits", 2)
	var hm: bool = await _throw_hit(c, lvl, m)
	var chm: int = Skills.count("thornspear", "charged")
	print("DATA thornspear mastery: mastered %s, crit %.2f, 3rd hit charged %d (landed %s)" % [str(mastered), crit, chm, str(hm)])
	if chm != 1:
		errs.append("with Briar the 3rd hit did not charge Bramble Line (charged %d, landed %s)" % [chm, str(hm)])
	errs.append_array(await _briar(c, lvl, w))
	await c.frames(10)
	_clear(lvl)
	return errs


## Briar additions: the 6 m stun aura (once per 20 s per robot, bosses 1 s), the plant buff every 100 kills, area keys.
func _briar(c, lvl: Level, w: WeaponDef) -> Array:
	var errs: Array = []
	_park(lvl)
	Skills.remove_buff("Briar")
	var a: Robot = await _target(c, lvl, 999.0, Vector3(0, 0, -3.0))
	var boss: Robot = await _target(c, lvl, 999.0, Vector3(3.0, 0, -3.0))
	boss.boss = true
	var pp: Vector3 = lvl.player.global_position
	var far := Vector3(pp.x, a.global_position.y, pp.z - 10.0)
	var near := Vector3(pp.x, a.global_position.y, pp.z - 4.0)
	a.global_position = far
	boss.global_position = far + Vector3(2.0, 0, 0)
	# the engine's own mastery_tick (real time) may already have stunned them while _target waited
	# frames next to the player (flaky in the full area run): start both clean
	for r in [a, boss]:
		r.statuses.erase("root")
		r.set_meta("briar_in", false)
		r.set_meta("briar_next", -1.0)
	lvl.set_meta("briar_scan", 0.0)
	w.mastery_tick(lvl, 0.2)
	var far_stun: bool = a.has_status("root")
	a.global_position = near
	boss.global_position = near + Vector3(1.0, 0, 0)
	w.mastery_tick(lvl, 0.2)
	var t1: float = float(a.statuses.get("root", {}).get("t", 0.0))
	var tb: float = float(boss.statuses.get("root", {}).get("t", 0.0))
	# out and in again inside 20 s: not stunned a second time
	a.statuses.erase("root")
	a.global_position = far
	w.mastery_tick(lvl, 0.2)
	a.global_position = near
	w.mastery_tick(lvl, 0.2)
	var again: bool = a.has_status("root")
	# after 20 s it works again
	a.set_meta("briar_next", a.age - 1.0)
	a.global_position = far
	w.mastery_tick(lvl, 0.2)
	a.global_position = near
	w.mastery_tick(lvl, 0.2)
	var later: bool = a.has_status("root")
	print("DATA thornspear briar: stun far %s, near %.2f s, boss %.2f s, again within 20 s %s, after 20 s %s" % [str(far_stun), t1, tb, str(again), str(later)])
	if far_stun or absf(t1 - w.BRIAR_STUN) > 0.2 or tb <= 0.0 or tb > w.BRIAR_BOSS_STUN + 0.01:
		errs.append("Briar aura: far stun %s, near %.2f s (expected %.1f), boss %.2f s (expected <= %.1f)" % [str(far_stun), t1, w.BRIAR_STUN, tb, w.BRIAR_BOSS_STUN])
	if again:
		errs.append("Briar stunned the same scout twice inside 20 s")
	if not later:
		errs.append("Briar did not stun the scout again after 20 s")
	# 100 kills (any weapon) give one random buff plant effect
	Skills.put("thornspear", "briar_kills", 99)
	lvl.run_buffs.clear()
	lvl.hearts = lvl.max_hearts
	var before_bar: float = float(w.event_bars()[0].value)
	w.on_mastery_kill(a, "kunai")
	var bars: Array = w.event_bars()
	var got: bool = not lvl.run_buffs.is_empty() or Skills.count("thornspear", "briar_kills") == 100
	print("DATA thornspear briar: bar before %.2f after %.2f text %s, buffs %d" % [before_bar, float(bars[0].value), str(bars[0].text), lvl.run_buffs.size()])
	if lvl.run_buffs.is_empty() or not got:
		errs.append("the 100th kill gave no buff-plant effect (buffs %d)" % lvl.run_buffs.size())
	if before_bar < 0.98 or float(bars[0].value) > 0.01:
		errs.append("event bar: %.2f before the 100th kill, %.2f after (expected 0.99 and 0.00)" % [before_bar, float(bars[0].value)])
	lvl.run_buffs.clear()
	return errs
