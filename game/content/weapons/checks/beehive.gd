extends RefCounted
## One hive thrown at the floor bursts into at least four bees, and the bees
## together take at least 2 hp off scouts standing apart from the burst.
## Skill "Queen's Brood": the 6th hive makes 6 bees + a Queen Bee (3x life) and a honey pool
## that slows a scout inside it to 0.55x or less; the 7th hive is a normal one again.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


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
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
