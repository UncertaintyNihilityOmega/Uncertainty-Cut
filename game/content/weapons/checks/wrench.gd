extends RefCounted
## Rust Wrench: one hit on a shieldbot's shield takes the shield off (a second bot keeps
## its own), a brute loses its chest plate, and the charged wrench strips two shieldbots.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _alive(r) -> bool:
	return is_instance_valid(r) and not r.dead


func _shield(r) -> bool:
	return _alive(r) and bool(r.get("_shield_on"))


func _bot(st: Station, kind: String, local: Vector3) -> Robot:
	var r: Robot = st.spawn_robot(kind, st.to_world(local))
	r.active = false
	r.max_hp = 99.0
	r.hp = 99.0
	return r


func _clear(lvl) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


## One 1-hp scout dropped at `local` and killed by up to 3 wrench throws.
func _kill(c, lvl: Level, st: Station, local: Vector3) -> void:
	var v: Robot = _bot(st, "scout", local)
	v.max_hp = 1.0
	v.hp = 1.0
	await c.frames(6)
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(v.global_position + Vector3.UP * [1.0, 0.8, 1.2][k])
		await c.frames(45)
		if not _alive(v):
			break


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["wrench", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["wrench"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# ---- the trick: one wrench hit drops the shield of the bot it hits, not the one beside it
	var a: Robot = _bot(st, "shieldbot", Vector3(-0.4, 0, -3.5))
	var b: Robot = _bot(st, "shieldbot", Vector3(3.2, 0, -3.5))
	await c.frames(10)
	var heights := [1.0, 0.8, 1.2]
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(a.global_position + Vector3.UP * heights[k])
		await c.frames(50)
		if not _shield(a):
			break
	var a_off: bool = _alive(a) and not _shield(a)
	var b_on: bool = _shield(b)
	var plates: int = Skills.count("wrench", "plates")
	print("DATA wrench: shield off %s after the hit, neighbour shield still on %s, plates counted %d, single-target dps %.2f" % [str(a_off), str(b_on), plates, w.damage / w.cooldown])
	if not a_off:
		errs.append("a wrench hit did not knock the shieldbot's shield off")
	if not b_on:
		errs.append("the shield of a shieldbot that was not hit came off (a plain wrench must not strip an area)")
	if plates < 1:
		errs.append("a torn-off shield was not counted as a plate (counter %d)" % plates)
	# ---- ordinary armour plate: a brute loses its chest plate
	_park(lvl)
	var brute: Robot = _bot(st, "brute", Vector3(0, 0, -3.5))
	await c.frames(10)
	var parts0: int = brute.parts.size()
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(brute.global_position + Vector3.UP * 1.32)
		await c.frames(50)
		if brute.parts.size() < parts0:
			break
	print("DATA wrench brute: parts %d -> %d (a plate came off), plates counted %d" % [parts0, brute.parts.size(), Skills.count("wrench", "plates")])
	if brute.parts.size() >= parts0:
		errs.append("the wrench did not tear the brute's armour plate off (parts %d -> %d)" % [parts0, brute.parts.size()])
	# ---- skill: 5 plates charge the next wrench; it strips two shieldbots at once
	_park(lvl)
	Save.data.skills = {}
	var s1: Robot = _bot(st, "shieldbot", Vector3(-0.4, 0, -3.5))
	var s2: Robot = _bot(st, "shieldbot", Vector3(2.0, 0, -3.5))
	await c.frames(10)
	Skills.put("wrench", "plates", w.PLATE_EVERY)
	var charged: float = w.skill_progress()
	var glow := false
	var strip_shot := false
	for k in 3:
		lvl.thrower._next_ok = 0.0
		var shots: Array = lvl.thrower.throw_toward(s1.global_position + Vector3.UP * [1.0, 0.8, 1.2][k])
		if k == 0 and shots.size() > 0:
			strip_shot = shots[0].data.get("strip", false)
			for mi in shots[0].visual.find_children("*", "MeshInstance3D", true, false):
				if (mi as MeshInstance3D).material_overlay != null:
					glow = true
		await c.frames(50)
		if not _shield(s1):
			break
		Skills.put("wrench", "plates", w.PLATE_EVERY)    # a miss: charge again, never rely on one throw
	var both: bool = _alive(s1) and _alive(s2) and not _shield(s1) and not _shield(s2)
	print("DATA wrench skill: progress %.2f, strip shot %s (glow %s), both shields off %s, plates after %d" % [charged, str(strip_shot), str(glow), str(both), Skills.count("wrench", "plates")])
	if charged < 1.0:
		errs.append("skill_progress with 5 plates is %.2f (expected 1.0)" % charged)
	if not strip_shot or not glow:
		errs.append("the charged wrench is not flagged / purple")
	if not both:
		errs.append("the charged wrench did not strip both shieldbots (s1 shield %s, s2 shield %s)" % [str(_shield(s1)), str(_shield(s2))])
	if w.hit_radius != 0.2 or w.gravity != 6.0:
		errs.append("the shared def was changed at runtime")
	# ---- the strip radius follows area_size: a shieldbot 1.15 radii away keeps its shield, with x1.5 it loses it
	_park(lvl)
	var probe := Projectile.new()
	var far_bot: Robot = _bot(st, "shieldbot", Vector3(0, 0, -3.5))
	await c.frames(10)
	var sc: float = maxf(1.0, far_bot.scale_factor)
	var mid: Vector3 = far_bot.global_position + Vector3.UP * 0.8 * far_bot.scale_factor
	var spot: Vector3 = mid + Vector3(w.STRIP_RADIUS * sc * 1.15, 0.0, 0.0)
	w._strip_area(probe, spot)
	var kept_plain := _shield(far_bot)
	probe.free()
	var probe2 := Projectile.new()
	Skills.add_buff("TestArea", 30.0, {"area_size": 1.5}, Color.WHITE)
	w._strip_area(probe2, spot)
	Skills.remove_buff("TestArea")
	probe2.free()
	var kept_wide := _shield(far_bot)
	print("DATA wrench area: shieldbot %.1f m from the landing keeps its shield %s (plain radius %.1f), with area_size x1.5 keeps it %s" % [w.STRIP_RADIUS * sc * 1.15, str(kept_plain), w.STRIP_RADIUS * sc, str(kept_wide)])
	if not kept_plain:
		errs.append("the plain strip reached a shieldbot beyond STRIP_RADIUS (%.1f m)" % (w.STRIP_RADIUS * sc * 1.15))
	if kept_wide:
		errs.append("with area_size x1.5 the strip did not reach a shieldbot at %.1f m (radius ignores area_size)" % (w.STRIP_RADIUS * sc * 1.15))
	# ---- Surge Overhaul: 19 kills + one wrench kill -> 20 s of damage x1.2 and attack speed x1.2
	_park(lvl)
	_clear(lvl)
	Skills.put("wrench", "kills", w.OVERHAUL_EVERY - 1)
	await _kill(c, lvl, st, Vector3(0, 0, -3.5))
	var kills1: int = Skills.count("wrench", "kills")
	var oh := Skills.has_buff("Overhaul")
	var dmg := Skills.mult("damage")
	var atk := Skills.mult("attack_speed")
	var left := Skills.buff_left("Overhaul")
	var ring: float = w.skill_progress()
	if not oh:
		errs.append("the 20th wrench kill did not start Overhaul (kills %d)" % kills1)
	elif absf(dmg - 1.2) > 0.01 or absf(atk - 1.2) > 0.01 or left > 20.0 or left < 15.0:
		errs.append("Overhaul wrong: damage %.2f attack %.2f for %.1f s (expected 1.2 / 1.2 / 20)" % [dmg, atk, left])
	if ring >= 1.0:
		errs.append("the ring is full right after the Surge (%.2f): it must show kills %% 20 / 20" % ring)
	# ---- a ring with 5 plates is full, with 4 plates it shows the Surge (kills 19 -> 0.95)
	Skills.put("wrench", "plates", w.PLATE_EVERY - 1)
	var ring4: float = w.skill_progress()
	Skills.put("wrench", "plates", w.PLATE_EVERY)
	var ring5: float = w.skill_progress()
	if ring4 >= 1.0 or ring5 < 1.0:
		errs.append("ring with 4 plates %.2f, with 5 plates %.2f (expected < 1 and 1)" % [ring4, ring5])
	# ---- Mastery Mechanic: 199 lifetime kills + one kill -> permanent +10% damage, Strip Down every 3
	_park(lvl)
	_clear(lvl)
	Save.data["kills_total"] = {"wrench": w.mastery_kills - 1}
	await _kill(c, lvl, st, Vector3(0, 0, -3.5))
	var mastered := Skills.has_mastery("wrench")
	var perm := Skills.buff_left("Mechanic")
	var mdmg := Skills.mult("damage")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Mechanic (mastered %s, left %s)" % [str(mastered), str(perm)])
	elif absf(mdmg - 1.1) > 0.01:
		errs.append("Mechanic damage x%.2f (expected 1.10)" % mdmg)
	Skills.put("wrench", "plates", 2)
	var ring2: float = w.skill_progress()
	_park(lvl)
	var sb: Robot = _bot(st, "shieldbot", Vector3(0, 0, -3.5))
	await c.frames(10)
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(sb.global_position + Vector3.UP * [1.0, 0.8, 1.2][k])
		await c.frames(50)
		if not _shield(sb):
			break
		Skills.put("wrench", "plates", 2)
	var plates3: int = Skills.count("wrench", "plates")
	var ring3: float = w.skill_progress()
	print("DATA wrench layers: Overhaul %s dmg %.2f atk %.2f left %.1f s, kills %d, ring 4/5 plates %.2f/%.2f, mastered %s dmg %.2f, ring at 2 plates %.2f then %d plates ring %.2f" % [str(oh), dmg, atk, left, kills1, ring4, ring5, str(mastered), mdmg, ring2, plates3, ring3])
	if ring2 >= 1.0:
		errs.append("with Mechanic and 2 plates the ring is full (%.2f)" % ring2)
	if plates3 < 3 or ring3 < 1.0:
		errs.append("with Mechanic one plate on top of 2 did not charge Strip Down (plates %d, ring %.2f)" % [plates3, ring3])
	_clear(lvl)
	await c.free_level(lvl)
	return errs
