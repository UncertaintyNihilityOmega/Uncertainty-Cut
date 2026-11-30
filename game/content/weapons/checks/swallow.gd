extends RefCounted
## Paper Swallow check (v0.6, 3 layers):
##  trick    - a swallow thrown 3 m wide of a scout still hits it (it homes).
##  Rhythm   - the 6th attack is a Flock: 5 swallows, hits on >= 3 different scouts of 4.
##  Surge    - kills 19 + one kill = Migration (+20% projectile speed); the next throw makes 2 swallows with different targets.
##  Mastery  - 199 lifetime kills + one kill = Skylark; the 4th throw is a Flock.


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


func _throw(c, lvl: Level, at: Vector3, wait := 30) -> Array:
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(at)
	await c.frames(wait)
	return shots


## Projectiles of the swallow spawned this very frame (age 0, not stuck).
func _fresh(lvl: Level) -> Array:
	var out: Array = []
	for n in lvl.shots_root.get_children():
		if n is Projectile and n.def != null and n.def.id == "swallow" and n.age < 0.02 and not n.stuck:
			out.append(n)
	return out


func _spawn(st: Station, x: float, hp: float) -> Robot:
	var r: Robot = st.spawn_robot("scout", st.to_world(Vector3(x, 0, -0.5)))
	r.active = false
	r.max_hp = hp
	r.hp = hp
	return r


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["swallow", "", ""]
	Save.data.infusion = ""
	var w: WeaponDef = Registry.weapons["swallow"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_clear(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var mid: Robot = _spawn(st, 0.0, 999.0)
	await c.frames(3)
	var hand: Vector3 = lvl.thrower.hand.global_position
	var line: Vector3 = mid.global_position - hand
	line.y = 0.0
	var side: Vector3 = line.normalized().cross(Vector3.UP)
	var wide: Vector3 = Projectile.chest(mid) + side * 3.0

	# trick: 3 m wide, still hits (up to 3 tries)
	var wide_dmg := 0.0
	for i in 3:
		var hb: float = mid.hp
		await _throw(c, lvl, wide, 50)
		wide_dmg = hb - mid.hp
		if wide_dmg > 0.0:
			break
	if wide_dmg <= 0.0:
		errs.append("a swallow thrown 3 m wide of a scout never hit it (homing broken)")

	# Rhythm: Flock on the 6th attack, four scouts side by side
	_park(lvl)
	var scouts: Array = []
	for x in [-3.6, -1.2, 1.2, 3.6]:
		scouts.append(_spawn(st, x, 999.0))
	await c.frames(3)
	var hp0: Array = []
	for s in scouts:
		hp0.append(s.hp)
	Skills.put("swallow", "throws", 5)
	var flock_shots: Array = []
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(scouts[1]))
	flock_shots = _fresh(lvl)
	await c.frames(70)
	var hit_scouts := 0
	for i in scouts.size():
		if scouts[i].hp < hp0[i] - 0.01:
			hit_scouts += 1
	if flock_shots.size() != 5:
		errs.append("the 6th attack made %d swallows (expected 5)" % flock_shots.size())
	if hit_scouts < 3:
		errs.append("the Flock hit %d of 4 scouts (expected at least 3)" % hit_scouts)
	var one_before := Skills.count("swallow", "throws")

	# a normal throw (7th attack) is one swallow
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(scouts[2]))
	var normal_n := _fresh(lvl).size()
	await c.frames(40)
	if normal_n != 1:
		errs.append("the 7th attack made %d swallows (expected 1)" % normal_n)

	# Surge: 19 kills + one kill = Migration
	_park(lvl)
	Skills.put("swallow", "kills", w.MIGRATION_EVERY - 1)
	var victim: Robot = _spawn(st, 0.0, 0.5)
	await c.frames(3)
	for i in 3:
		await _throw(c, lvl, Projectile.chest(victim), 40)
		if not is_instance_valid(victim) or victim.dead:
			break
	var migration := Skills.has_buff("Migration")
	var pspeed := Skills.mult("projectile_speed")
	var left := Skills.buff_left("Migration")
	if not migration:
		errs.append("the 20th kill did not start Migration (kills %d)" % Skills.count("swallow", "kills"))
	elif absf(pspeed - 1.2) > 0.01 or left > 20.0 or left < 15.0:
		errs.append("Migration wrong: projectile speed %.2f (expected 1.2), %.1f s left (expected 20)" % [pspeed, left])
	_park(lvl)
	var a: Robot = _spawn(st, -2.0, 999.0)
	var b: Robot = _spawn(st, 2.0, 999.0)
	await c.frames(3)
	Skills.put("swallow", "throws", 0)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(a))
	var mig_shots := _fresh(lvl)
	var tgt_a = null
	var tgt_b = null
	if mig_shots.size() == 2:
		tgt_a = mig_shots[0].data.get("target", null)
		tgt_b = mig_shots[1].data.get("target", null)
	await c.frames(40)
	if mig_shots.size() != 2:
		errs.append("with Migration a throw made %d swallows (expected 2)" % mig_shots.size())
	elif tgt_a == null or tgt_b == null or tgt_a == tgt_b:
		errs.append("the two Migration swallows did not lock onto different robots")
	var ring := w.skill_progress()
	if ring != 1.0:
		errs.append("the ring is %.2f while Migration is up (expected 1.0)" % ring)

	# Mastery: 199 lifetime kills + one kill = Skylark; the 4th throw is a Flock
	Skills.remove_buff("Migration")
	Save.data["kills_total"] = {"swallow": w.mastery_kills - 1}
	_park(lvl)
	var v2: Robot = _spawn(st, 0.0, 0.5)
	await c.frames(3)
	for i in 3:
		await _throw(c, lvl, Projectile.chest(v2), 40)
		if not is_instance_valid(v2) or v2.dead:
			break
	var mastered := Skills.has_mastery("swallow")
	var perm := Skills.buff_left("Skylark")
	var sky := Skills.mult("projectile_speed")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Skylark (mastered %s, left %s)" % [mastered, perm])
	elif absf(sky - 1.1) > 0.01:
		errs.append("Skylark projectile speed %.2f (expected 1.1)" % sky)
	_park(lvl)
	var t1: Robot = _spawn(st, 0.0, 999.0)
	await c.frames(3)
	Skills.put("swallow", "throws", 3)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(t1))
	var sky_n := _fresh(lvl).size()
	await c.frames(30)
	if sky_n != 5:
		errs.append("with Skylark the 4th attack made %d swallows (expected 5)" % sky_n)

	print("DATA swallow skill: wide throw dealt %.2f, flock %d swallows hit %d of 4 scouts, normal throw %d, Migration %s speed %.2f left %.1f s (2 swallows %d), Skylark %s speed %.2f, 4th throw %d swallows" % [wide_dmg, flock_shots.size(), hit_scouts, normal_n, migration, pspeed, left, mig_shots.size(), mastered, sky, sky_n])
	_clear(lvl)
	await c.free_level(lvl)
	return errs
