extends RefCounted
## Three scouts huddled together: one pod thrown between them must hurt them all.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["seedbomb", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var bots: Array = []
	for local in [Vector3(-0.6, 0, -1.7), Vector3(0.6, 0, -1.7), Vector3(0, 0, -2.2)]:
		var r: Robot = st.spawn_robot("scout", st.to_world(local))
		r.active = false
		bots.append(r)
	await c.frames(10)
	var before: float = 0.0
	for r in bots:
		before += r.hp
	# the pod bursts on touching the floor, about 2 m before the aimed point
	var aim: Vector3 = st.to_world(Vector3(0, 0, -3.8))
	lvl.thrower.throw_toward(aim)
	var last := Vector3.ZERO
	for i in 90:
		await c.frames(1)
		for n in lvl.get_tree().get_nodes_in_group("projectiles"):
			last = n.global_position
	print("DATA seedbomb last pod pos %s, scouts %s" % [str(last), str(bots.map(func(r): return r.global_position))])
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
	print("DATA seedbomb: total hp %.2f -> %.2f (drop %.2f), %d of 3 hurt, dps single %.2f, hps %s" % [before, after, before - after, hurt, w.damage / w.cooldown, str(bots.map(func(r): return snappedf(r.hp, 0.01) if is_instance_valid(r) else 0.0))])
	if before - after < 3.0:
		errs.append("the seed bomb took only %.2f hp off three huddled scouts (expected 3+)" % (before - after))
	if hurt < 2:
		errs.append("only %d scouts were hurt by the blast (expected 2+)" % hurt)
	await c.free_level(lvl)
	return errs
