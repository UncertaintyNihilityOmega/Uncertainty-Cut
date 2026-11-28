extends RefCounted
## An anchor dropped between three scouts: the floor crash must hurt at least two of them.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["anchor", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var bots: Array = []
	for local in [Vector3(-1.0, 0, -2.0), Vector3(1.0, 0, -2.0), Vector3(0, 0, -3.0)]:
		var r: Robot = st.spawn_robot("scout", st.to_world(local))
		r.active = false
		bots.append(r)
	await c.frames(10)
	var w = Registry.weapons["anchor"]
	var spot: Array = [Vector3.INF]
	var aim: Vector3 = st.to_world(Vector3(0, 0, -2.2))
	var ps: Array = lvl.thrower.throw_toward(aim)
	var p: Projectile = ps[0]
	p.tree_exiting.connect(func(): spot[0] = p.global_position)
	for i in 150:
		if not is_instance_valid(p):
			break
		await c.frames(1)
	await c.frames(10)
	var hurt: int = 0
	var loss: float = 0.0
	for r in bots:
		var hp: float = 0.0
		if is_instance_valid(r) and not r.dead:
			hp = r.hp
		loss += 3.0 - hp
		if hp < 3.0 - 0.01:
			hurt += 1
	var quake: float = w.get_script().get_script_constant_map()["QUAKE_DAMAGE"]
	print("DATA anchor: %d of 3 scouts hurt, total loss %.2f, landed at %s, dps single %.2f, quake dmg %.1f" % [hurt, loss, str(spot[0]), w.damage / w.cooldown, quake])
	if hurt < 2:
		errs.append("the anchor crash hurt only %d of 3 scouts (expected 2+, total loss %.2f)" % [hurt, loss])
	await c.free_level(lvl)
	return errs
