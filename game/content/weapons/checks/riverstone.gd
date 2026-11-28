extends RefCounted
## The stone is thrown at the floor short of two scouts: it must skip along the
## floor (hopping knee high) and still hit a scout on its way.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["riverstone", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var bots: Array = []
	for local in [Vector3(0.0, 0, -2.5), Vector3(-0.1, 0, -4.2)]:
		var a: Robot = st.spawn_robot("scout", st.to_world(local))
		a.active = false
		a.hp = 9.0
		bots.append(a)
	await c.frames(10)
	var hp0: float = 18.0
	lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -3.0)))
	var floor_hits: int = 0
	var last_left: int = 99
	for i in 120:
		await c.frames(1)
		for n in lvl.get_tree().get_nodes_in_group("projectiles"):
			var left: int = n.bounces_left
			if left < last_left:
				floor_hits += 1
				last_left = left
	var loss: float = hp0
	var hurt: int = 0
	for a in bots:
		var hp: float = a.hp if is_instance_valid(a) and not a.dead else 0.0
		loss -= hp
		if hp < 9.0 - 0.01:
			hurt += 1
	var w = Registry.weapons["riverstone"]
	print("DATA riverstone: floor skips %d, scouts hurt %d, total loss %.2f of dmg %.2f, dps %.2f" % [floor_hits, hurt, loss, w.damage, w.damage / w.cooldown])
	if floor_hits < 1:
		errs.append("the stone never skipped off the floor")
	if hurt < 1 or loss < w.damage - 0.01:
		errs.append("the skipping stone hit none of the scouts along its path (loss %.2f, expected %.2f)" % [loss, w.damage])
	await c.free_level(lvl)
	return errs
