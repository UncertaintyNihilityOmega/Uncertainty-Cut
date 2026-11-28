extends RefCounted
## A bola hits one scout: it is rooted, a root break is recorded, and the two other
## scouts end up closer to it.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["magnet_bola", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(-3.0, 0, -2.5)))
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(3.0, 0, -3.0)))
	for r in [a, b, d]:
		r.active = false
	await c.frames(10)
	var db0: float = b.global_position.distance_to(a.global_position)
	var dd0: float = d.global_position.distance_to(a.global_position)
	var hp0: float = a.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and a.hp >= hp0 - 0.01:
		await c.frames(1)
		waited += 1
	var rooted: bool = is_instance_valid(a) and a.has_status("root")
	await c.frames(40)
	var db1: float = b.global_position.distance_to(a.global_position) if is_instance_valid(b) and is_instance_valid(a) else 99.0
	var dd1: float = d.global_position.distance_to(a.global_position) if is_instance_valid(d) and is_instance_valid(a) else 99.0
	var w = Registry.weapons["magnet_bola"]
	var ready: float = float(a.get_meta("bola_root_ready", -1.0)) if is_instance_valid(a) else -1.0
	print("DATA magnet_bola: rooted=%s, dist b %.2f -> %.2f, d %.2f -> %.2f, dps single %.2f, root break until age %.2f" % [str(rooted), db0, db1, dd0, dd1, w.damage / w.cooldown, ready])
	if not rooted:
		errs.append("the robot hit by the bola was not rooted")
	if db1 > db0 - 0.8 and dd1 > dd0 - 0.8:
		errs.append("the other scouts were not gathered (b %.2f -> %.2f, d %.2f -> %.2f)" % [db0, db1, dd0, dd1])
	if ready < 0.0:
		errs.append("no root break was recorded on the hit robot")
	await c.free_level(lvl)
	return errs
