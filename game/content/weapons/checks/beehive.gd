extends RefCounted
## One hive thrown at the floor bursts into at least four bees, and the bees
## together take at least 2 hp off scouts standing apart from the burst.
## Skill "Queen's Brood": the 6th hive makes 6 bees + a Queen Bee (3x life) and a honey pool
## that slows a scout inside it to 0.55x or less; the 7th hive is a normal one again.
## Surge "Swarm": the 20th kill starts the buff and ONE helper with 4 bees that sting a robot near
## the player (0.5 each, 1 s apart); it is freed when the buff ends.
## Mastery "Beekeeper": the 200th kill gives the bee aura for good and Queen's Brood every 5th hive.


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


func _kill_with_hive(c, lvl: Level, st: Station, at: Vector3) -> void:
	var victim: Robot = st.spawn_robot("scout", at)
	victim.active = false
	victim.max_hp = 1.0
	victim.hp = 1.0
	await c.frames(3)
	for i in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(victim))
		await c.frames(50)
		if not is_instance_valid(victim) or victim.dead:
			break


func _count(lvl: Level) -> Dictionary:
	var bees := 0
	var queens := 0
	var queen: Projectile = null
	for q in lvl.get_tree().get_nodes_in_group("projectiles"):
		if q.data.get("is_bee", false):
			if q.data.get("queen_bee", false):
				queens += 1
				queen = q
			else:
				bees += 1
	return {"bees": bees, "queens": queens, "queen": queen}


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["beehive", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var bots: Array = []
	for local in [Vector3(-2.5, 0, -2.5), Vector3(2.5, 0, -3.0), Vector3(0.0, 0, -4.2)]:
		var r: Robot = st.spawn_robot("scout", st.to_world(local))
		r.active = false
		r.hp = 9.0
		bots.append(r)
	await c.frames(10)
	lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -2.0)))
	var peak: int = 0
	var hp0: float = 27.0
	for i in 180:
		await c.frames(1)
		peak = maxi(peak, _count(lvl).bees)
	var hp_left: float = 0.0
	var hurt: int = 0
	for r in bots:
		var hp: float = r.hp if is_instance_valid(r) and not r.dead else 0.0
		hp_left += hp
		if hp < 9.0 - 0.01:
			hurt += 1
	var loss: float = hp0 - hp_left
	var w = Registry.weapons["beehive"]
	var bee_dmg: float = w.bee_def.damage
	print("DATA beehive: most bees at once %d, scouts hurt %d/3, total loss %.2f (hive %.1f + bees %.1f each), dps single %.2f" % [peak, hurt, loss, w.damage, bee_dmg, (w.damage + 5 * bee_dmg) / w.cooldown])
	if peak < 4:
		errs.append("only %d bees existed at once: the hive did not burst into 4+ bees" % peak)
	if loss < 2.0:
		errs.append("the swarm took only %.2f hp off the scouts in 3 s (expected 2+)" % loss)

	# ---- skill: the 6th hive
	for q in lvl.get_tree().get_nodes_in_group("projectiles"):
		q.queue_free()
	for h in lvl.get_tree().get_nodes_in_group("beehive_honey"):
		h.queue_free()
	for r in bots:
		if is_instance_valid(r):
			r.hp = 99.0
			r.statuses.clear()
	Skills.put("beehive", "throws", 4)
	var prog4: float = w.skill_progress()
	Skills.put("beehive", "throws", 5)
	var prog5: float = w.skill_progress()
	Skills.put("beehive", "throws", 5)
	var inside: Robot = bots[1]       # at (2.5, -3.0)
	var outside: Robot = bots[0]      # at (-2.5, -2.5)
	inside.global_position = st.to_world(Vector3(1.3, 0, -2.2))
	outside.global_position = st.to_world(Vector3(-4.6, 0, -2.0))
	await c.frames(5)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -2.0)))
	var peak_b: int = 0
	var peak_q: int = 0
	var queen: Projectile = null
	for i in 70:
		await c.frames(1)
		var cnt: Dictionary = _count(lvl)
		peak_b = maxi(peak_b, cnt.bees)
		peak_q = maxi(peak_q, cnt.queens)
		if cnt.queen != null:
			queen = cnt.queen
	await c.frames(30)
	var honey: Array = lvl.get_tree().get_nodes_in_group("beehive_honey")
	var mult_in: float = inside.speed_mult() if is_instance_valid(inside) else 1.0
	var mult_out: float = outside.speed_mult() if is_instance_valid(outside) else 1.0
	var life_ratio: float = w.queen_def.lifetime / w.bee_def.lifetime
	var dmg_ratio: float = w.queen_def.damage / w.bee_def.damage
	var in_pool: bool = false
	if honey.size() > 0 and is_instance_valid(inside):
		var d: Vector3 = inside.global_position - honey[0].global_position
		in_pool = Vector2(d.x, d.z).length() <= 3.0
	print("DATA beehive skill: progress at 4 throws %.2f, at 5 %.2f; 6th hive: bees %d, queens %d, queen life x%.1f dmg x%.1f (def %s), honey pools %d, scout in honey speed x%.2f (in pool %s), scout outside x%.2f" % [prog4, prog5, peak_b, peak_q, life_ratio, dmg_ratio, str(queen.def == w.queen_def) if queen != null else "none", honey.size(), mult_in, str(in_pool), mult_out])
	if prog5 < 0.99:
		errs.append("skill_progress after 5 hives is %.2f (expected 1.0)" % prog5)
	if peak_b != 6 or peak_q != 1:
		errs.append("the 6th hive made %d bees and %d queens (expected 6 and 1)" % [peak_b, peak_q])
	if absf(life_ratio - 3.0) > 0.01 or absf(dmg_ratio - 3.0) > 0.01:
		errs.append("the queen is not 3x a bee (life x%.2f, damage x%.2f)" % [life_ratio, dmg_ratio])
	if honey.size() != 1:
		errs.append("%d honey pools after the 6th hive (expected 1)" % honey.size())
	if not in_pool:
		errs.append("the test scout is not inside the honey pool (setup)")
	elif mult_in > 0.55:
		errs.append("a scout in the honey moves at x%.2f (expected 0.55 or less)" % mult_in)
	if mult_out < 0.9:
		errs.append("a scout outside the honey is slowed to x%.2f" % mult_out)
	if w.skill_progress() > 0.01:
		errs.append("progress after the special hive is %.2f (expected 0)" % w.skill_progress())
	# the honey dries up after its 6 s
	await c.frames(int(w.HONEY_SECONDS * 60.0) + 10)
	var honey_left: int = lvl.get_tree().get_nodes_in_group("beehive_honey").size()
	if honey_left > 0:
		errs.append("the honey pool is still there after %.0f s" % w.HONEY_SECONDS)
	# the 7th hive is normal again
	for q in lvl.get_tree().get_nodes_in_group("projectiles"):
		q.queue_free()
	await c.frames(3)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -2.0)))
	var n_b: int = 0
	var n_q: int = 0
	for i in 70:
		await c.frames(1)
		var cnt2: Dictionary = _count(lvl)
		n_b = maxi(n_b, cnt2.bees)
		n_q = maxi(n_q, cnt2.queens)
	if n_b != 5 or n_q != 0:
		errs.append("the 7th hive made %d bees and %d queens (expected a normal 5 and 0)" % [n_b, n_q])
	# ---- Surge: the 20th kill starts Swarm
	for q in lvl.get_tree().get_nodes_in_group("projectiles"):
		q.queue_free()
	_clear(lvl)
	Skills.put("beehive", "kills", 19)
	var prog_s: float = w.skill_progress()
	await _kill_with_hive(c, lvl, st, st.to_world(Vector3(0, 0, -3.0)))
	var kills_now: int = Skills.count("beehive", "kills")
	var swarms: Array = lvl.get_tree().get_nodes_in_group("beehive_swarm")
	var has_swarm: bool = Skills.has_buff("Swarm")
	var swarm_bees: int = swarms[0].bees.size() if swarms.size() > 0 else 0
	var left_s: float = Skills.buff_left("Swarm")
	await c.frames(60)
	var swarms2: Array = lvl.get_tree().get_nodes_in_group("beehive_swarm")
	var kids: int = swarms2[0].get_child_count() if swarms2.size() > 0 else 0
	# a scout 2 m from the player is stung; one 6 m away is not
	var feet: Vector3 = lvl.player_feet()
	var near_r: Robot = st.spawn_robot("scout", feet + Vector3(2.0, 0, 0))
	var far_r: Robot = st.spawn_robot("scout", feet + Vector3(0, 0, -6.0))
	for r in [near_r, far_r]:
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
		r.set_physics_process(false)
	near_r.global_position = feet + Vector3(2.0, 0, 0)
	far_r.global_position = feet + Vector3(0, 0, -6.0)
	await c.frames(132)
	var stung: float = 99.0 - near_r.hp
	var far_loss: float = 99.0 - far_r.hp
	print("DATA beehive swarm: ring at 19 kills %.2f, kills %d, swarm %s, nodes %d, bees %d (children after 60 frames %d), buff %.1f s, scout 2 m away lost %.2f in 2.2 s, scout 6 m away lost %.2f" % [prog_s, kills_now, str(has_swarm), swarms.size(), swarm_bees, kids, left_s, stung, far_loss])
	if kills_now != 20:
		errs.append("the test kill left %d kills (expected 20)" % kills_now)
	if not has_swarm or left_s > 20.0 or left_s < 15.0:
		errs.append("the 20th kill did not start a 20 s Swarm (has %s, left %.1f)" % [str(has_swarm), left_s])
	if swarms.size() != 1 or swarm_bees != 4:
		errs.append("Swarm made %d helpers with %d bees (expected 1 with 4)" % [swarms.size(), swarm_bees])
	if swarms2.size() != 1 or kids != 4:
		errs.append("after 60 frames the Swarm has %d helpers and %d bee nodes (expected 1 and 4)" % [swarms2.size(), kids])
	if stung < 1.0:
		errs.append("a scout 2 m from the player lost only %.2f in 2.2 s (expected 1.0+)" % stung)
	if far_loss > 0.01:
		errs.append("a scout 6 m away was stung for %.2f" % far_loss)
	Skills.remove_buff("Swarm")
	await c.frames(4)
	if lvl.get_tree().get_nodes_in_group("beehive_swarm").size() > 0:
		errs.append("the Swarm helper is still there after the buff ended")
	for r in [near_r, far_r]:
		if is_instance_valid(r):
			r.queue_free()

	# ---- Mastery: the 200th kill gives Beekeeper and a 5th-hive Queen's Brood
	for q in lvl.get_tree().get_nodes_in_group("projectiles"):
		q.queue_free()
	_clear(lvl)
	var cyc_before: int = w._cycle()
	Save.data["kills_total"] = {"beehive": w.mastery_kills - 1}
	await _kill_with_hive(c, lvl, st, st.to_world(Vector3(0, 0, -3.0)))
	var mastered: bool = Skills.has_mastery("beehive")
	var perm: float = Skills.buff_left("Beekeeper")
	var aura := 0.0
	var rad := 0.0
	var every := 0.0
	for b in Skills.all_buffs():
		if b.name == "Beekeeper":
			aura = float(b.mults.get("aura_damage", 0.0))
			rad = float(b.mults.get("aura_radius", 0.0))
			every = float(b.mults.get("aura_every", 0.0))
	var cyc_after: int = w._cycle()
	for q in lvl.get_tree().get_nodes_in_group("projectiles"):
		q.queue_free()
	await c.frames(3)
	Skills.put("beehive", "throws", 4)
	var ring5: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -2.0)))
	var queen5: bool = shots.size() > 0 and shots[0].data.get("queen", false)
	print("DATA beehive mastery: lifetime %d mastered %s, Beekeeper left %s aura %.2f radius %.1f every %.1f, cycle %d -> %d, ring before the 5th hive %.2f, 5th hive is a Queen's Brood %s" % [Skills.lifetime_kills("beehive"), str(mastered), str(perm), aura, rad, every, cyc_before, cyc_after, ring5, str(queen5)])
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Beekeeper (mastered %s, left %s)" % [str(mastered), str(perm)])
	if absf(aura - 0.5) > 0.01 or absf(rad - 4.0) > 0.01 or absf(every - 1.5) > 0.01:
		errs.append("Beekeeper aura wrong: %.2f / %.1f m / %.1f s (expected 0.5 / 4 / 1.5)" % [aura, rad, every])
	if cyc_before != 6 or cyc_after != 5:
		errs.append("Queen's Brood cycle %d before and %d after Mastery (expected 6 and 5)" % [cyc_before, cyc_after])
	if ring5 < 0.99:
		errs.append("the ring before the 5th (mastered) hive is %.2f (expected 1.0)" % ring5)
	if not queen5:
		errs.append("the 5th hive after Mastery was not a Queen's Brood")
	# Beekeeper additions: +10% damage, the Swarm bees circle you for good (kunai in hand, no hive, no Swarm buff)
	var dmg_mult: float = Skills.mult("damage")
	for q in lvl.get_tree().get_nodes_in_group("projectiles"):
		q.queue_free()
	_park(lvl)
	Save.data.loadout = ["beehive", "kunai", ""]
	lvl.thrower.select_slot(1)
	await c.frames(10)
	var held_id: String = lvl.thrower.weapon().id
	var perm_swarm: bool = not Skills.has_buff("Swarm") and lvl.get_tree().get_nodes_in_group("beehive_swarm").size() == 1
	var feet2: Vector3 = lvl.player_feet()
	var sc: Robot = st.spawn_robot("scout", feet2 + Vector3(2.0, 0, 0))
	sc.active = false
	sc.max_hp = 99.0
	sc.hp = 99.0
	sc.set_physics_process(false)
	sc.global_position = feet2 + Vector3(2.0, 0, 0)
	# measure in GAME time: the Mastery kill above starts a hitstop (Engine.time_scale 0.06 for 0.045 s REAL
	# time); under load it ran into this window and the full area check saw 2.0-3.0 instead of ~4.5
	TimeCtl.reset()
	var gt := 0.0
	while gt < 0.2:
		await c.frames(1)
		gt += lvl.get_physics_process_delta_time()
	var first: float = 99.0 - sc.hp
	while gt < 2.2:
		await c.frames(1)
		gt += lvl.get_physics_process_delta_time()
	var total: float = 99.0 - sc.hp
	print("DATA beehive beekeeper: damage x%.2f, in hand %s, permanent swarm %s, scout 2 m away lost %.2f in the first 0.2 s and %.2f in 2.2 s" % [dmg_mult, held_id, str(perm_swarm), first, total])
	if absf(dmg_mult - 1.1) > 0.001:
		errs.append("Beekeeper damage x%.2f (expected 1.1)" % dmg_mult)
	if held_id == "beehive" or not perm_swarm:
		errs.append("the permanent Swarm: in hand %s, one helper without a Swarm buff %s" % [held_id, str(perm_swarm)])
	if first > 1.0:
		errs.append("the bees stung all at once: %.2f in the first 0.2 s (expected <= 1.0)" % first)
	if total < 4.0 or total > 6.0:
		errs.append("the permanent Swarm stung a scout 2 m away for %.2f in 2.2 s (expected about 4.5 + 1-2 Beekeeper aura pulses of 0.5)" % total)
	sc.global_position += Vector3(0, 80, 0)
	# honey reads area_size and splash_duration
	Skills.add_buff("TestHoney", 5.0, {"area_size": 1.5, "splash_duration": 2.0}, Color.WHITE)
	var hn = w.Honey.new()
	lvl.shots_root.add_child(hn)
	await c.frames(2)
	var h_r: float = hn._radius
	var h_life: float = hn._life
	hn.queue_free()
	Skills.remove_buff("TestHoney")
	print("DATA beehive honey: radius %.2f (plain %.1f), life %.1f s (plain %.1f)" % [h_r, w.HONEY_RADIUS, h_life, w.HONEY_SECONDS])
	if absf(h_r - w.HONEY_RADIUS * 1.5) > 0.01 or absf(h_life - w.HONEY_SECONDS * 2.0) > 0.01:
		errs.append("honey radius %.2f / life %.1f with area_size 1.5 and splash_duration 2 (expected %.2f / %.1f)" % [h_r, h_life, w.HONEY_RADIUS * 1.5, w.HONEY_SECONDS * 2.0])
	_clear(lvl)
	await c.frames(4)
	if lvl.get_tree().get_nodes_in_group("beehive_swarm").size() > 0:
		errs.append("the permanent Swarm stays after the Mastery is gone")
	await c.free_level(lvl)
	return errs
