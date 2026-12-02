extends RefCounted
## 1: a pod thrown at bare floor bursts on the aimed point (within 0.8 m).
## 2: three scouts huddled together: one pod thrown between them must hurt them all.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


## Throws one pod at `aim` and returns where it was when it went off.
func _burst_spot(c, lvl: Level, aim: Vector3) -> Vector3:
	var spot: Array = [Vector3.INF]
	var ps: Array = lvl.thrower.throw_toward(aim)
	var p: Projectile = ps[0]
	p.tree_exiting.connect(func(): spot[0] = p.global_position)
	for i in 120:
		if not is_instance_valid(p):
			break
		await c.frames(1)
	return spot[0]


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["seedbomb", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	await c.frames(10)
	# 1: aim accuracy on bare floor, near and far
	var worst: float = 0.0
	for z in [3.0, -2.0]:
		var aim: Vector3 = st.to_world(Vector3(0, 0, z))
		var at: Vector3 = await _burst_spot(c, lvl, aim)
		var off: float = Vector2(at.x - aim.x, at.z - aim.z).length() if at != Vector3.INF else 99.0
		worst = maxf(worst, off)
		await c.frames(5)
	# 2: the huddle
	var bots: Array = []
	for local in [Vector3(-0.6, 0, -1.7), Vector3(0.6, 0, -1.7), Vector3(0, 0, -2.2)]:
		var r: Robot = st.spawn_robot("scout", st.to_world(local))
		r.active = false
		bots.append(r)
	await c.frames(10)
	var before: float = 0.0
	for r in bots:
		before += r.hp
	await _burst_spot(c, lvl, st.to_world(Vector3(0, 0, -2.0)))
	await c.frames(10)
	var after: float = 0.0
	var hurt: int = 0
	for r in bots:
		var hp: float = 0.0
		if is_instance_valid(r) and not r.dead:
			hp = r.hp
		after += hp
		if hp < 3.0 - 0.01:
			hurt += 1
	var w = Registry.weapons["seedbomb"]
	var blast: float = w.get_script().get_script_constant_map()["BLAST_DAMAGE"]
	print("DATA seedbomb: burst off the aimed floor point by %.2f m (worst), huddle hp %.2f -> %.2f (drop %.2f), %d of 3 hurt, dps single (direct + blast) %.2f" % [worst, before, after, before - after, hurt, (w.damage + blast) / w.cooldown])
	if worst > 0.8:
		errs.append("the pod burst %.2f m away from the aimed floor point (expected under 0.8 m)" % worst)
	if before - after < 3.0:
		errs.append("the seed bomb took only %.2f hp off three huddled scouts (expected 3+)" % (before - after))
	if hurt < 2:
		errs.append("only %d scouts were hurt by the blast (expected 2+)" % hurt)
	errs.append_array(await _skills(c, lvl, st))
	errs.append_array(await _layers(c, lvl, st))
	await c.free_level(lvl)
	return errs


func _splashes(lvl: Level) -> Array:
	return lvl.get_tree().get_nodes_in_group("seed_splash")


## Splash: a scout standing in the pollen takes at least 2 more ticks over 3 s.
## Brood: the 5th bomb makes 3 bursts (3 splashes).
func _skills(c, lvl: Level, st: Station) -> Array:
	var errs: Array = []
	Save.data.skills = {}
	_park(lvl)
	for s in _splashes(lvl):
		s.queue_free()
	await c.frames(3)
	var w = Registry.weapons["seedbomb"]
	var tick: float = w.get_script().get_script_constant_map()["BLAST_DAMAGE"] * w.get_script().get_script_constant_map()["SPLASH_FRAC"]
	var r: Robot = st.spawn_robot("scout", st.to_world(Vector3(0.5, 0, -2.0)))
	r.active = false
	r.max_hp = 99.0
	r.hp = 99.0
	await c.frames(5)
	lvl.thrower._next_ok = 0.0
	await _burst_spot(c, lvl, st.to_world(Vector3(0, 0, -2.0)))
	await c.frames(8)
	var hp_a: float = r.hp
	var seen: int = _splashes(lvl).size()
	await c.frames(200)
	var drop: float = hp_a - r.hp
	var ticks: float = drop / tick
	# the 5th throw
	for s in _splashes(lvl):
		s.queue_free()
	await c.frames(3)
	Skills.put("seedbomb", "throws", 4)
	var prog: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -6.0)))
	await c.frames(150)
	var bursts: int = _splashes(lvl).size()
	print("DATA seedbomb skill: splash disc(s) %d, scout lost %.2f more hp over 3 s (%.1f ticks of %.2f), ring %.2f, 5th throw made %d bursts" % [seen, drop, ticks, tick, prog, bursts])
	if seen < 1:
		errs.append("a burst left no pollen splash")
	if ticks < 1.9:
		errs.append("the scout in the splash took only %.1f ticks of splash damage over 3 s (expected 2+)" % ticks)
	if bursts != 3:
		errs.append("the 5th seed bomb made %d bursts (expected 3)" % bursts)
	if prog < 0.99:
		errs.append("the ring is %.2f before the 5th throw (expected 1.0)" % prog)
	for s in _splashes(lvl):
		s.queue_free()
	Save.data.skills = {}
	return errs


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


func _wipe_splashes(c, lvl: Level) -> void:
	for s in _splashes(lvl):
		s.queue_free()
	await c.frames(3)


## Surge "Bloom Season" (15th kill: new pollen lasts 6 s and slows) and Mastery "Gardener" (aura, Brood sheds 4 bombs).
func _layers(c, lvl: Level, st: Station) -> Array:
	var errs: Array = []
	_clear(lvl)
	_park(lvl)
	await _wipe_splashes(c, lvl)
	var w = Registry.weapons["seedbomb"]
	# Surge: 14 kills + one kill
	Skills.put("seedbomb", "kills", 14)
	var v: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -2.0)))
	v.active = false
	v.max_hp = 1.0
	v.hp = 1.0
	await c.frames(5)
	lvl.thrower._next_ok = 0.0
	await _burst_spot(c, lvl, st.to_world(Vector3(0, 0, -2.0)))
	await c.frames(10)
	var bloom := Skills.has_buff("Bloom Season")
	var left := Skills.buff_left("Bloom Season")
	if not bloom:
		errs.append("the 15th kill did not start Bloom Season (kills %d)" % Skills.count("seedbomb", "kills"))
	elif left > 20.0 or left < 15.0:
		errs.append("Bloom Season lasts %.1f s (expected 20)" % left)
	# a new splash lives 6 s and slows a scout standing in it
	_park(lvl)
	await _wipe_splashes(c, lvl)
	var r: Robot = st.spawn_robot("scout", st.to_world(Vector3(0.5, 0, -2.0)))
	r.active = false
	r.max_hp = 99.0
	r.hp = 99.0
	await c.frames(5)
	lvl.thrower._next_ok = 0.0
	await _burst_spot(c, lvl, st.to_world(Vector3(0, 0, -2.0)))
	await c.frames(5)
	var life := 0.0
	for s in _splashes(lvl):
		life = maxf(life, float(s.life))
	var slowed := false
	for i in 20:
		await c.frames(5)
		if is_instance_valid(r) and r.has_status("slow"):
			slowed = true
	await c.frames(160)   # about 4 s in all, past the old 3 s life
	var alive := _splashes(lvl).size()
	if absf(life - 6.0) > 0.3:
		errs.append("a Bloom Season splash lives %.1f s (expected 6)" % life)
	if not slowed:
		errs.append("a scout standing in a Bloom Season splash was not slowed")
	if alive < 1:
		errs.append("the Bloom Season splash was gone after 4 s")
	await _wipe_splashes(c, lvl)
	# Mastery: 199 lifetime kills + one kill
	Skills.remove_buff("Bloom Season")
	_park(lvl)
	Save.data.skills = {}
	Save.data["kills_total"] = {"seedbomb": w.mastery_kills - 1}
	var k: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -2.0)))
	k.active = false
	k.max_hp = 1.0
	k.hp = 1.0
	await c.frames(5)
	lvl.thrower._next_ok = 0.0
	await _burst_spot(c, lvl, st.to_world(Vector3(0, 0, -2.0)))
	await c.frames(10)
	var mastered := Skills.has_mastery("seedbomb")
	var aura := 0.0
	var rad := 0.0
	var every := 0.0
	for b in Skills.all_buffs():
		if b.name == "Gardener":
			aura = float(b.mults.get("aura_damage", 0.0))
			rad = float(b.mults.get("aura_radius", 0.0))
			every = float(b.mults.get("aura_every", 0.0))
			if b.left != INF:
				errs.append("Gardener is not permanent (left %s)" % b.left)
	if not mastered or absf(aura - 0.3) > 0.01 or absf(rad - 2.5) > 0.01 or absf(every - 2.0) > 0.01:
		errs.append("Mastery Gardener wrong (mastered %s, aura %.2f radius %.1f every %.1f; expected 0.3 / 2.5 / 2.0)" % [mastered, aura, rad, every])
	# the 5th bomb sheds 4 small ones: 5 bursts
	_park(lvl)
	await _wipe_splashes(c, lvl)
	Skills.put("seedbomb", "throws", 4)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -3.0)))
	await c.frames(150)
	var bursts := _splashes(lvl).size()
	print("DATA seedbomb layers: Bloom %s (%.1f s), splash life %.1f s, slowed %s, alive after 4 s %d, mastered %s aura %.2f / %.1f m / %.1f s, 5th throw made %d bursts" % [bloom, left, life, slowed, alive, mastered, aura, rad, every, bursts])
	if bursts != 5:
		errs.append("with Gardener the 5th seed bomb made %d bursts (expected 5: the bomb and 4 small ones)" % bursts)
	# Gardener +10% damage to splash areas, and the splash reads the engine keys
	await _wipe_splashes(c, lvl)
	_park(lvl)
	var m: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -2.0)))
	m.active = false
	m.set_physics_process(false)
	m.max_hp = 99.0
	m.hp = 99.0
	await c.frames(3)
	w._splash(m.global_position, 3.0, 1.0)
	var sp_m: Node = _splashes(lvl)[0]
	var tick_m: float = sp_m.tick_damage
	await c.frames(40)
	var lost_m: float = 99.0 - m.hp   # one tick at 0.5 s
	await _wipe_splashes(c, lvl)
	var saved_buffs: Dictionary = Save.data["mastery_buffs"].duplicate(true)
	Save.data["mastery_buffs"] = {}
	w._splash(m.global_position, 3.0, 1.0)
	var tick_plain: float = _splashes(lvl)[0].tick_damage
	await _wipe_splashes(c, lvl)
	Skills.add_buff("TestKeys", 30.0, {"area_size": 1.2, "splash_duration": 1.5})
	w._splash(m.global_position, 3.0, 1.0)
	var sp_k: Node = _splashes(lvl)[0]
	var rad_k: float = sp_k.radius
	var life_k: float = sp_k.life
	Skills.remove_buff("TestKeys")
	Save.data["mastery_buffs"] = saved_buffs
	print("DATA seedbomb Gardener splash: tick %.2f vs %.2f without (x%.2f), scout lost %.2f, with area_size 1.2 / splash_duration 1.5: radius %.2f life %.2f" % [tick_m, tick_plain, tick_m / maxf(tick_plain, 0.001), lost_m, rad_k, life_k])
	if absf(tick_m / maxf(tick_plain, 0.001) - 1.1) > 0.01:
		errs.append("Gardener splash tick x%.2f of the plain tick (expected 1.1)" % (tick_m / maxf(tick_plain, 0.001)))
	if absf(lost_m - 1.1) > 0.15:
		errs.append("a scout in a mastered splash lost %.2f on its first tick (expected 1.1)" % lost_m)
	if absf(rad_k - 3.6) > 0.05 or absf(life_k - 4.5) > 0.05:
		errs.append("splash ignores area_size / splash_duration (radius %.2f life %.2f, expected 3.6 / 4.5)" % [rad_k, life_k])
	await _wipe_splashes(c, lvl)
	_clear(lvl)
	return errs
