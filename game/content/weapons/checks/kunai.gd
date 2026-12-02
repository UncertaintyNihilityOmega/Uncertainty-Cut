extends RefCounted
## GOLD 3-layer skill check (v0.6):
##  Rhythm  - the 5th hit starts Projectile Control (homing); a kunai thrown 2.5 m wide of a scout
##            then still hits it, while the same throw without the buff misses.
##  counters - a miss is an attack (throws +1) but not a hit (hits +0).
##  Surge   - the 20th hit starts Ninja: attack speed x1.2, move speed x1.2, crit chance +0.2, 20 s.
##  Mastery - with 199 lifetime kills, one more kunai kill gives the permanent Ninja buff.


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


func _throw(c, lvl: Level, at: Vector3, wait := 30) -> void:
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(at)
	await c.frames(wait)


func _crit() -> float:
	var s := 0.0
	for b in Skills.all_buffs():
		s += float(b.mults.get("crit_chance", 0.0))
	return s


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var w: WeaponDef = Registry.weapons["kunai"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_clear(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var target: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.5)))
	target.active = false
	target.max_hp = 999.0
	target.hp = 999.0
	await c.frames(3)
	var hand: Vector3 = lvl.thrower.hand.global_position
	var line := target.global_position - hand
	line.y = 0.0
	var wide: Vector3 = Projectile.chest(target) + line.normalized().cross(Vector3.UP) * 2.5

	# baseline: 2.5 m wide without homing misses; it is an attack, not a hit
	var hp0: float = target.hp
	var t0 := Skills.count("kunai", "throws")
	await _throw(c, lvl, wide, 50)
	var missed_dmg: float = hp0 - target.hp
	if Skills.count("kunai", "throws") != t0 + 1:
		errs.append("a throw did not add 1 to throws (%d -> %d)" % [t0, Skills.count("kunai", "throws")])
	if Skills.count("kunai", "hits") != 0:
		errs.append("a miss counted as a hit (hits %d)" % Skills.count("kunai", "hits"))

	# Rhythm: hits 4 -> 5 starts Projectile Control
	Skills.put("kunai", "hits", 4)
	await _throw(c, lvl, Projectile.chest(target))
	var hits5 := Skills.count("kunai", "hits")
	var control := Skills.has_buff("Projectile Control") and Skills.mult("homing") > 1.0
	if hits5 != 5:
		errs.append("one hit on a scout added %d hits (expected 1)" % (hits5 - 4))
	if not control:
		errs.append("the 5th hit did not start Projectile Control (homing %.2f)" % Skills.mult("homing"))
	if Skills.has_buff("Ninja"):
		errs.append("Ninja started at 5 hits (expected at 20)")
	# homing: the same wide throw now curves into the scout (up to 3 tries)
	var homed := 0.0
	for i in 3:
		var hb: float = target.hp
		await _throw(c, lvl, wide, 50)
		homed = hb - target.hp
		if homed > 0.0:
			break

	# Surge: hits 19 -> 20 starts Ninja
	Skills.put("kunai", "hits", 19)
	await _throw(c, lvl, Projectile.chest(target))
	var ninja := Skills.has_buff("Ninja")
	var atk := Skills.mult("attack_speed")
	var mov := Skills.mult("move_speed")
	var crit := _crit()
	var left := Skills.buff_left("Ninja")
	if not ninja:
		errs.append("the 20th hit did not start Ninja")
	elif absf(atk - 1.2) > 0.01 or absf(mov - 1.2) > 0.01 or absf(crit - 0.2) > 0.01:
		errs.append("Ninja mults wrong: attack %.2f move %.2f crit %.2f (expected 1.2 / 1.2 / 0.2)" % [atk, mov, crit])
	if ninja and (left > 20.0 or left < 15.0):
		errs.append("Ninja lasts %.1f s (expected 20)" % left)

	# Mastery: 199 lifetime kills + one kunai kill = permanent Ninja
	Skills.remove_buff("Ninja")
	Skills.remove_buff("Projectile Control")
	Save.data["kills_total"] = {"kunai": w.mastery_kills - 1}
	var victim: Robot = st.spawn_robot("scout", target.global_position + line.normalized().cross(Vector3.UP) * 1.2)
	victim.active = false
	victim.max_hp = 1.0
	victim.hp = 1.0
	await c.frames(3)
	for i in 3:
		await _throw(c, lvl, Projectile.chest(victim), 40)
		if not is_instance_valid(victim) or victim.dead:
			break
	var life := Skills.lifetime_kills("kunai")
	var mastered := Skills.has_mastery("kunai")
	var perm := Skills.buff_left("Ninja")
	var patk := Skills.mult("attack_speed")
	if life != w.mastery_kills:
		errs.append("lifetime kills %d after the kill (expected %d)" % [life, w.mastery_kills])
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Ninja (mastered %s, left %s)" % [mastered, perm])
	elif absf(patk - 1.2) > 0.01:
		errs.append("permanent Ninja attack speed %.2f (expected 1.2)" % patk)

	print("DATA kunai skill: miss dealt %.2f, hits after one hit %d, control %s, wide homing throw dealt %.2f, Ninja atk %.2f move %.2f crit %.2f left %.1f s, lifetime %d mastered %s perm atk %.2f" % [missed_dmg, hits5, control, homed, atk, mov, crit, left, life, mastered, patk])
	if missed_dmg > 0.0:
		errs.append("the 2.5 m wide throw hit without homing (%.2f): the homing test proves nothing" % missed_dmg)
	if homed <= 0.0:
		errs.append("with Projectile Control a kunai thrown 2.5 m wide did not home into the scout")
	# Projectile Control fix (playtest A6): 10 kunai thrown 30 deg off a Drone all hit it, on a weak spot;
	# a seed bolt (is_projectile) close by is never chased
	_clear(lvl)
	_park(lvl)
	Skills.add_buff("Projectile Control", 60.0, {"homing": 2.0}, Color("7fd8ff"))
	var drone: Robot = st.spawn_robot("drone", st.to_world(Vector3(0, 0, -0.5)))
	drone.active = false
	drone.set_physics_process(false)
	drone.max_hp = 999.0
	drone.hp = 999.0
	var bolt: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.2, 0, 3.0)))
	bolt.is_projectile = true
	bolt.active = false
	bolt.set_physics_process(false)
	bolt.max_hp = 999.0
	bolt.hp = 999.0
	await c.frames(3)
	var hand2: Vector3 = lvl.thrower.hand.global_position
	var to_d: Vector3 = drone.global_position + Vector3.UP * 1.0 - hand2
	var off: Vector3 = hand2 + to_d.rotated(Vector3.UP, deg_to_rad(30.0))
	var landed := 0
	var weak := 0
	for i in 10:
		var hb: float = drone.hp
		await _throw(c, lvl, off, 80)
		var dealt: float = hb - drone.hp
		if dealt > 0.0:
			landed += 1
		if dealt >= w.damage * 1.9:
			weak += 1
	print("DATA kunai homing: %d of 10 kunai 30 deg off a Drone hit it, %d on a weak spot, bolt hp %.2f" % [landed, weak, bolt.hp])
	if landed < 10:
		errs.append("Projectile Control: only %d of 10 kunai thrown 30 deg off a Drone hit it" % landed)
	if weak < 8:
		errs.append("Projectile Control: only %d of 10 homing kunai hit the Drone's weak spot" % weak)
	if bolt.hp < 998.9:
		errs.append("a homing kunai chased an enemy bolt (hp %.2f)" % bolt.hp)
	_clear(lvl)
	await c.free_level(lvl)
	return errs
