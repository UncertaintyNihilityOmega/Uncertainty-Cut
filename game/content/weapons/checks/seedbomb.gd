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
