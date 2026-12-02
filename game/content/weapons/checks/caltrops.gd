extends RefCounted
## Thistle Caltrops: a landing scatters 6 spikes; a scout walking through them is hurt and
## slowed, a flyer is not; spikes vanish after 10 s. Skill: with 20 trips the next scatter is
## 12 golden spikes and stepping on one also bursts.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _alive(r) -> bool:
	return is_instance_valid(r) and not r.dead


func _fields(lvl: Level) -> Array:
	var out: Array = []
	for n in lvl.get_tree().get_nodes_in_group("caltrop_field"):
		if not n.is_queued_for_deletion():
			out.append(n)
	return out


func _spike_count(lvl: Level) -> int:
	var n := 0
	for f in _fields(lvl):
		n += f.spikes.size()
	return n


func _clear(lvl) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


## Ends every field now (their own clock run forward) and lets the frees happen.
func _expire(c, lvl: Level) -> void:
	for f in _fields(lvl):
		f._process(13.0)
	await c.frames(3)


## Throws at the slab until a scatter lands (up to 3 times); throws is put back before each try.
func _scatter(c, lvl: Level, st: Station, throws_before: int) -> int:
	for k in 3:
		Skills.put("caltrops", "throws", throws_before)
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -1.0)))
		await c.frames(60)
		var n := _spike_count(lvl)
		if n > 0:
			return n
	return 0


## First unused spike position of any field.
func _free_spike(lvl: Level) -> Vector3:
	for f in _fields(lvl):
		for s in f.spikes:
			if not s["used"]:
				return s["pos"]
	return Vector3.ZERO


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["caltrops", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["caltrops"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# ---- the trick: the pouch lands, 6 spikes scatter, a walking scout steps on one
	var scout: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -4.4)))
	scout.active = false
	scout.max_hp = 99.0
	scout.hp = 99.0
	await c.frames(10)
	var spot: Vector3 = st.to_world(Vector3(0, 0, -2.0))
	var shots: Array = lvl.thrower.throw_toward(spot)
	var plain: bool = shots.size() > 0 and not shots[0].data.get("golden", false)
	await c.frames(50)
	var spikes: int = _spike_count(lvl)
	scout.active = true
	var hp0: float = scout.hp
	var hurt := 0.0
	var slowed := false
	var factor := 1.0
	for i in 400:
		await c.frames(1)
		if not _alive(scout):
			break
		if scout.hp < hp0 - 0.001 and hurt == 0.0:
			hurt = hp0 - scout.hp
			slowed = scout.has_status("slow")
			factor = scout.speed_mult()
			break
	print("DATA caltrops: plain pouch %s, spikes %d, scout hurt %.2f by a step (spike %.2f), slowed %s (speed x%.2f), single-target dps %.2f" % [str(plain), spikes, hurt, w.TRIP_DAMAGE, str(slowed), factor, w.damage / w.cooldown])
	if spikes != w.SPIKES:
		errs.append("the plain scatter made %d spikes (expected %d)" % [spikes, w.SPIKES])
	if hurt < w.TRIP_DAMAGE - 0.01:
		errs.append("a scout walking through the spikes took %.2f (expected %.2f)" % [hurt, w.TRIP_DAMAGE])
	if not slowed or absf(factor - w.SLOW_FACTOR) > 0.01:
		errs.append("the scout was not slowed 40%% by the spike (slowed %s, speed x%.2f)" % [str(slowed), factor])
	# ---- a flyer over a spike is untouched
	scout.active = false
	var fields: Array = _fields(lvl)
	var live: Dictionary = {}
	for f in fields:
		for s in f.spikes:
			if not s["used"]:
				live = s
				break
		if not live.is_empty():
			break
	if live.is_empty():
		errs.append("no unused spike left to test a flyer over")
	else:
		var drone: Robot = st.spawn_robot("drone", live["pos"])
		drone.active = false
		drone.max_hp = 99.0
		drone.hp = 99.0
		await c.frames(40)
		if _alive(drone) and (drone.hp < 99.0 or drone.has_status("slow")):
			errs.append("a flying robot over a spike was hurt or slowed (hp %.2f)" % drone.hp)
		if not drone.flying:
			errs.append("the drone is not a flyer, the flyer test proved nothing")
	# ---- spikes vanish after 10 s (the field's own clock, run forward)
	for f in _fields(lvl):
		f._process(w.FIELD_LIFE + 1.0)
	await c.frames(2)
	if _fields(lvl).size() != 0:
		errs.append("the spikes did not vanish after %.0f s" % w.FIELD_LIFE)
	# ---- skill: 20 trips put in, the next scatter is 12 golden spikes and stepping on one bursts
	_park(lvl)
	Save.data.skills = {}
	await c.frames(70)
	Skills.put("caltrops", "trips", w.GOLD_EVERY)
	var charged: float = w.skill_progress()
	var gold_spikes := 0
	var glow := false
	for k in 3:
		lvl.thrower._next_ok = 0.0
		var gs: Array = lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -1.0)))
		if k == 0 and gs.size() > 0:
			for mi in gs[0].visual.find_children("*", "MeshInstance3D", true, false):
				if (mi as MeshInstance3D).material_overlay != null:
					glow = true
		await c.frames(60)
		gold_spikes = _spike_count(lvl)
		if gold_spikes > 0:
			break
		Skills.put("caltrops", "trips", w.GOLD_EVERY)
	var after_throw: int = Skills.count("caltrops", "trips")
	# a scout dropped on one golden spike takes the step plus the burst
	var victim: Robot = null
	var spike_pos := Vector3.ZERO
	for f in _fields(lvl):
		if f.spikes.size() > 0:
			spike_pos = f.spikes[0]["pos"]
	if spike_pos != Vector3.ZERO:
		victim = st.spawn_robot("scout", spike_pos)
		victim.active = false
		victim.max_hp = 99.0
		victim.hp = 99.0
		var v0: float = victim.hp
		await c.frames(8)
		var taken: float = v0 - (victim.hp if _alive(victim) else 0.0)
		print("DATA caltrops skill: progress %.2f, golden spikes %d (glow %s), trips left after the throw %d, a step on one golden spike cost %.2f (spike %.2f + burst %.2f)" % [charged, gold_spikes, str(glow), after_throw, taken, w.TRIP_DAMAGE, w.GOLD_BURST_DAMAGE])
		if taken < w.TRIP_DAMAGE + w.GOLD_BURST_DAMAGE - 0.01:
			errs.append("a golden spike did not burst: the scout took %.2f (expected %.2f)" % [taken, w.TRIP_DAMAGE + w.GOLD_BURST_DAMAGE])
	if charged < 1.0:
		errs.append("skill_progress with 20 trips is %.2f (expected 1.0)" % charged)
	if gold_spikes != w.GOLD_SPIKES:
		errs.append("the golden scatter made %d spikes (expected %d)" % [gold_spikes, w.GOLD_SPIKES])
	if not glow:
		errs.append("the golden pouch is not glowing gold")
	if w.gravity != 12.0 or w.hit_radius != 0.0:
		errs.append("the shared def was changed at runtime")
	# ---- Rhythm Burr: the 4th attack scatters 9 spikes, the 3rd and 5th stay at 6
	await _expire(c, lvl)
	_park(lvl)
	_clear(lvl)
	var plain3: int = await _scatter(c, lvl, st, 2)          # 3rd attack
	var ring_next: float = w.skill_progress()                # throws 3 -> the next is the 4th
	await _expire(c, lvl)
	var burr_n: int = await _scatter(c, lvl, st, 3)          # 4th attack
	var alive_burr: int = _spike_count(lvl)
	await _expire(c, lvl)
	var after5: int = await _scatter(c, lvl, st, 4)          # 5th attack: plain again
	print("DATA caltrops burr: 3rd attack %d spikes (ring after %.2f), 4th attack %d spikes, 5th attack %d" % [plain3, ring_next, burr_n, after5])
	if plain3 != w.SPIKES or after5 != w.SPIKES:
		errs.append("a non-4th attack scattered %d / %d spikes (expected %d)" % [plain3, after5, w.SPIKES])
	if burr_n != w.BURR_SPIKES:
		errs.append("the 4th attack scattered %d spikes (expected %d)" % [burr_n, w.BURR_SPIKES])
	if ring_next < 1.0:
		errs.append("the ring before the 4th attack is %.2f (expected 1.0)" % ring_next)
	if alive_burr > w.GOLD_SPIKES:
		errs.append("%d spikes alive after one Burr scatter (max %d)" % [alive_burr, w.GOLD_SPIKES])
	# ---- Mastery Thistledown: a real kill by a spike at 199 lifetime kills -> permanent move speed x1.1
	await _expire(c, lvl)
	_park(lvl)
	_clear(lvl)
	Save.data["kills_total"] = {"caltrops": w.mastery_kills - 1}
	await _scatter(c, lvl, st, 0)
	var vic: Robot = st.spawn_robot("scout", _free_spike(lvl))
	vic.active = false
	vic.max_hp = 1.0
	vic.hp = 1.0
	await c.frames(15)
	var mastered := Skills.has_mastery("caltrops")
	var perm := Skills.buff_left("Thistledown")
	var spd := Skills.mult("move_speed")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Thistledown (mastered %s, left %s, kills %d)" % [str(mastered), str(perm), Skills.lifetime_kills("caltrops")])
	elif absf(spd - 1.1) > 0.01:
		errs.append("Thistledown move speed x%.2f (expected 1.10)" % spd)
	# the added keys: jump +25%, spike time +20%; a field laid now lives 1.2x longer
	var jump := Skills.mult("jump")
	var sdur := Skills.mult("splash_duration")
	await _expire(c, lvl)
	_park(lvl)
	await _scatter(c, lvl, st, 0)
	var life_m := 0.0
	for f in _fields(lvl):
		life_m = f.life
	if absf(jump - 1.25) > 0.01 or absf(sdur - 1.2) > 0.01:
		errs.append("Thistledown keys wrong: jump x%.2f (expected 1.25), splash_duration x%.2f (expected 1.20)" % [jump, sdur])
	if absf(life_m - w.FIELD_LIFE * 1.2) > 0.05:
		errs.append("a field laid after Thistledown lives %.1f s (expected %.1f)" % [life_m, w.FIELD_LIFE * 1.2])
	print("DATA caltrops addition: jump x%.2f, spike time x%.2f, field life %.1f s (plain %.1f)" % [jump, sdur, life_m, w.FIELD_LIFE])
	# 11 trips plus one more trip charge the golden scatter (12 with the Mastery)
	await _expire(c, lvl)
	_park(lvl)
	Skills.put("caltrops", "trips", w.GOLD_EVERY_MASTERED - 1)
	var ring11: float = w.skill_progress()
	await _scatter(c, lvl, st, 0)
	var vic2: Robot = st.spawn_robot("scout", _free_spike(lvl))
	vic2.active = false
	vic2.max_hp = 99.0
	vic2.hp = 99.0
	await c.frames(15)
	var trips12: int = Skills.count("caltrops", "trips")
	var ring12: float = w.skill_progress()
	await _expire(c, lvl)
	var gold_n: int = await _scatter(c, lvl, st, 0)
	print("DATA caltrops mastery: mastered %s move x%.2f, ring at 11 trips %.2f, trips %d ring %.2f, golden scatter %d spikes, trips left %d" % [str(mastered), spd, ring11, trips12, ring12, gold_n, Skills.count("caltrops", "trips")])
	if ring11 >= 1.0:
		errs.append("with Thistledown and 11 trips the ring is full (%.2f)" % ring11)
	if trips12 < w.GOLD_EVERY_MASTERED or ring12 < 1.0:
		errs.append("11 trips plus one did not charge Golden Thistle (trips %d, ring %.2f)" % [trips12, ring12])
	if gold_n != w.GOLD_SPIKES:
		errs.append("the charged scatter made %d spikes (expected %d)" % [gold_n, w.GOLD_SPIKES])
	# ---- no leaks: every field frees itself
	await _expire(c, lvl)
	if _fields(lvl).size() != 0 or _spike_count(lvl) != 0:
		errs.append("spikes are left after every field ended (%d)" % _spike_count(lvl))
	_clear(lvl)
	await c.free_level(lvl)
	return errs
