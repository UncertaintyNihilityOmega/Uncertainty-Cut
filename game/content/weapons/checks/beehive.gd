extends RefCounted
## One hive thrown at the floor bursts into at least four bees, and the bees
## together take at least 2 hp off scouts standing apart from the burst.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["beehive", "", ""]
	Save.data.infusion = ""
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
		var n: int = 0
		for q in lvl.get_tree().get_nodes_in_group("projectiles"):
			if q.data.get("is_bee", false):
				n += 1
		peak = maxi(peak, n)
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
	await c.free_level(lvl)
	return errs
