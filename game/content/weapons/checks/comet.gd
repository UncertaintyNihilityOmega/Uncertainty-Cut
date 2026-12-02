extends RefCounted
## Comet Seed check (v0.6, 3 layers):
##  trick    - a red ring marks the aim point, the comet lands ~0.6 s later and its blast hurts 3 scouts within 3 m.
##  Rhythm   - hits 7 + one blast = Meteor Shower charged; the next throw makes 5 comets.
##  Surge    - kills 24 + one kill = Starfall (attack speed 1.3); the next comet lands within 0.45 s.
##  Mastery  - 199 lifetime kills + one kill = Shooting Star (damage 1.1); a charged throw makes 7 comets.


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


func _spawn(st: Station, x: float, hp: float) -> Robot:
	var r: Robot = st.spawn_robot("scout", st.to_world(Vector3(x, 0, -0.5)))
	r.active = false
	r.max_hp = hp
	r.hp = hp
	return r


func _rings(lvl: Level) -> int:
	var n := 0
	for ch in lvl.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is TorusMesh:
			n += 1
	return n


## Throws one comet at `at`; returns the frames until `watch` loses hp (-1 = never, up to `limit`).
func _throw_and_time(c, lvl: Level, at: Vector3, watch: Robot, limit := 90) -> int:
	var hp0: float = watch.hp
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(at)
	for f in limit:
		await c.frames(1)
		if not is_instance_valid(watch) or watch.dead or watch.hp < hp0 - 0.01:
			return f + 1
	return -1


## Counts the distinct comets that fly during `frames` physics frames after a throw.
func _count_comets(c, lvl: Level, at: Vector3, frames := 150) -> int:
	var seen := {}
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(at)
	for f in frames:
		for n in lvl.shots_root.get_children():
			if n is Projectile and n.def != null and n.def.id == "comet":
				seen[n.get_instance_id()] = true
		await c.frames(1)
	return seen.size()


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["comet", "", ""]
	Save.data.infusion = ""
	var w: WeaponDef = Registry.weapons["comet"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_clear(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()

	# trick: ring while it falls, landing time, blast on three scouts
	var mid: Robot = _spawn(st, 0.0, 999.0)
	var left: Robot = _spawn(st, -1.5, 999.0)
	var right: Robot = _spawn(st, 1.5, 999.0)
	await c.frames(3)
	var hps: Array = [left.hp, mid.hp, right.hp]
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(mid))
	await c.frames(10)
	var ring_up := _rings(lvl)
	var land := 10
	for f in 80:
		await c.frames(1)
		land += 1
		if mid.hp < hps[1] - 0.01:
			break
	await c.frames(5)
	var hurt := 0
	for i in 3:
		if [left, mid, right][i].hp < hps[i] - 0.01:
			hurt += 1
	var ring_gone := _rings(lvl)
	var t_land := land / 60.0
	if ring_up < 1:
		errs.append("no red ring on the floor while the comet fell")
	if ring_gone != 0:
		errs.append("the red ring stayed after the blast (%d meshes)" % ring_gone)
	if hurt < 3:
		errs.append("the blast hurt %d of 3 scouts (expected 3)" % hurt)
	if t_land < 0.45 or t_land > 0.85:
		errs.append("the comet landed %.2f s after the throw (expected ~%.1f s)" % [t_land, w.FALL_DELAY])
	if Skills.count("comet", "hits") < 3:
		errs.append("the blast added %d hits (expected 3: one direct, two blast)" % Skills.count("comet", "hits"))

	# Rhythm: hits 7 + one blast on a scout = 8+ hits = charged; next throw = 5 comets
	_park(lvl)
	var cm: Robot = _spawn(st, 0.0, 999.0)
	await c.frames(3)
	Skills.put("comet", "hits", 7)
	Skills.put("comet", "charged", 0)
	await _throw_and_time(c, lvl, Projectile.chest(cm), cm)
	var charged := Skills.count("comet", "charged")
	if charged != 1:
		errs.append("hits 7 + one blast did not charge Meteor Shower (charged %d, hits %d)" % [charged, Skills.count("comet", "hits")])
	var ring_v := w.skill_progress()
	if ring_v != 1.0:
		errs.append("the ring is %.2f while Meteor Shower is charged (expected 1.0)" % ring_v)
	await c.frames(10)
	var shower := await _count_comets(c, lvl, Projectile.chest(cm))
	if shower != 5:
		errs.append("the charged throw made %d comets (expected 5)" % shower)
	await c.frames(30)

	# Surge: kills 24 + one kill = Starfall; next comet lands within 0.45 s
	Skills.put("comet", "charged", 0)
	Skills.put("comet", "hits", 0)
	Skills.put("comet", "kills", w.STARFALL_EVERY - 1)
	_park(lvl)
	var victim: Robot = _spawn(st, 0.0, 0.5)
	await c.frames(3)
	await _throw_and_time(c, lvl, Projectile.chest(victim), victim)
	var starfall := Skills.has_buff("Starfall")
	var atk := Skills.mult("attack_speed")
	var sleft := Skills.buff_left("Starfall")
	if not starfall:
		errs.append("the 25th kill did not start Starfall (kills %d)" % Skills.count("comet", "kills"))
	elif absf(atk - 1.3) > 0.01 or sleft > 20.0 or sleft < 15.0:
		errs.append("Starfall wrong: attack speed %.2f (expected 1.3), %.1f s left (expected 20)" % [atk, sleft])
	await c.frames(20)
	_park(lvl)
	var tgt: Robot = _spawn(st, 0.0, 999.0)
	await c.frames(3)
	var fast := await _throw_and_time(c, lvl, Projectile.chest(tgt), tgt)
	var t_fast := fast / 60.0
	if fast < 0 or t_fast > 0.45:
		errs.append("with Starfall the comet landed after %.2f s (expected <= 0.45)" % t_fast)
	await c.frames(30)

	# Mastery: 199 lifetime kills + one kill = Shooting Star; charged throw = 7 comets
	Skills.remove_buff("Starfall")
	Save.data["kills_total"] = {"comet": w.mastery_kills - 1}
	_park(lvl)
	var v2: Robot = _spawn(st, 0.0, 0.5)
	await c.frames(3)
	await _throw_and_time(c, lvl, Projectile.chest(v2), v2)
	var mastered := Skills.has_mastery("comet")
	var perm := Skills.buff_left("Shooting Star")
	var dmg := Skills.mult("damage")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Shooting Star (mastered %s, left %s)" % [mastered, perm])
	elif absf(dmg - 1.1) > 0.01:
		errs.append("Shooting Star damage %.2f (expected 1.1)" % dmg)
	await c.frames(20)
	_park(lvl)
	var t2: Robot = _spawn(st, 0.0, 999.0)
	await c.frames(3)
	Skills.put("comet", "charged", 1)
	var star := await _count_comets(c, lvl, Projectile.chest(t2), 170)
	if star != 7:
		errs.append("with Shooting Star the charged throw made %d comets (expected 7)" % star)
	var area_k := Skills.mult("area_size")
	if absf(area_k - 1.1) > 0.01:
		errs.append("Shooting Star area_size x%.2f (expected 1.10)" % area_k)

	# review item: a shower (child) comet blast that crosses hits 8 leaves `charged` at 0
	await c.frames(60)
	_park(lvl)
	var kid: Robot = _spawn(st, 0.0, 999.0)
	await c.frames(3)
	Skills.put("comet", "hits", 7)
	Skills.put("comet", "charged", 0)
	var cp: Projectile = lvl.thrower.launch(w, lvl.thrower.hand.global_position, Vector3.UP * 5.0)
	cp.data["child"] = true
	w._arm(cp, kid.global_position, w.FALL_DELAY)
	await c.frames(70)
	var kid_hits := Skills.count("comet", "hits")
	var kid_charged := Skills.count("comet", "charged")
	if kid_hits < 8:
		errs.append("the child comet blast did not count as a hit (hits %d, expected 8+)" % kid_hits)
	if kid_charged != 0:
		errs.append("a shower comet blast at hits 7 charged Meteor Shower again (charged %d, expected 0)" % kid_charged)

	# Mastery strike: another weapon in hand, 30 s later a comet falls on the nearest scout
	Save.data.loadout = ["kunai", "", ""]
	await c.frames(3)
	_park(lvl)
	var near: Robot = _spawn(st, 0.0, 999.0)
	await c.frames(3)
	lvl.set_meta("comet_t", 0.0)
	var bar0: Array = w.event_bars()
	w.mastery_tick(lvl, 15.0)
	var bar_half: float = float(w.event_bars()[0]["value"]) if not w.event_bars().is_empty() else -1.0
	var hp_n: float = near.hp
	w.mastery_tick(lvl, 15.0)
	var bar_after: float = float(w.event_bars()[0]["value"]) if not w.event_bars().is_empty() else -1.0
	await c.frames(80)
	var strike_dmg: float = hp_n - near.hp
	if bar0.size() != 1 or absf(bar_half - 0.5) > 0.02 or bar_after > 0.05:
		errs.append("the Comet bar is wrong: %d bars, %.2f after 15 s (expected 0.5), %.2f after the strike (expected 0)" % [bar0.size(), bar_half, bar_after])
	if strike_dmg <= 0.0:
		errs.append("30 s after the Mastery with a kunai in hand no comet hit the nearest scout (hp lost %.2f)" % strike_dmg)

	print("DATA comet skill: landed %.2f s, ring %d, hurt %d of 3, charged %d, shower %d comets, Starfall %s atk %.2f fast landing %.2f s, Shooting Star %s dmg %.2f area x%.2f, charged %d comets; child blast hits %d charged %d; strike every %.0f s hit the nearest scout for %.2f" % [t_land, ring_up, hurt, charged, shower, starfall, atk, t_fast, mastered, dmg, area_k, star, kid_hits, kid_charged, w.STRIKE_EVERY, strike_dmg])
	_clear(lvl)
	await c.free_level(lvl)
	return errs
