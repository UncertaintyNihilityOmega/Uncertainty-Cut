extends RefCounted
## One throw at the nearest of three scouts must hurt at least one other scout
## the saw was not aimed at (it ricochets on).


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["gearsaw", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(-2.2, 0, -2.2)))
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(2.4, 0, -3.0)))
	for r in [a, b, d]:
		r.active = false
		r.hp = 9.0
	await c.frames(10)
	var hp: Array = [a.hp, b.hp, d.hp]
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(120)
	var robots: Array = [a, b, d]
	var loss: Array = []
	var hurt: int = 0
	for i in 3:
		var r: Robot = robots[i]
		var l: float = hp[i] - (r.hp if is_instance_valid(r) and not r.dead else 0.0)
		loss.append(l)
		if l > 0.01:
			hurt += 1
	var w = Registry.weapons["gearsaw"]
	print("DATA gearsaw: loss first=%.2f second=%.2f third=%.2f, robots hurt %d/3, dps %.2f" % [loss[0], loss[1], loss[2], hurt, w.damage / w.cooldown])
	if loss[0] <= 0.01:
		errs.append("the saw did not hurt the scout it was thrown at")
	if hurt < 2:
		errs.append("the saw hurt only %d scout(s): it did not ricochet to a second robot" % hurt)
	await c.free_level(lvl)
	return errs
