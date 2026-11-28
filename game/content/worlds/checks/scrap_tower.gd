extends RefCounted
## Scrap Tower promise: robots stand on top of physics crates, the crates do not move by
## themselves, and 6 throws at the tower base move at least one crate by 0.5 m or more.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(9, {"biome": "verdant", "encounter": "scrap_tower", "enemy": "scout"})
	var st: Station = lvl.gen.stations[0]
	var d: Dictionary = st.data["tower"]
	var crates: Array = d["crates"]
	if crates.size() < 6:
		errs.append("tower has only %d crates" % crates.size())
	for cr in crates:
		if cr.collision_layer != 1 or absf(cr.mass - 1.5) > 0.01:
			errs.append("crate layer/mass wrong: %d / %.2f" % [cr.collision_layer, cr.mass])
			break
	await c.arrive(lvl)
	var start: Array = []
	for cr in crates:
		start.append(cr.global_position)
	# robots stand on the crates; 1 s after arrival nothing has moved by itself
	await c.frames(60)
	var on_top := 0
	for r in st.robots:
		if r.global_position.y > st.center.y + 2.0:
			on_top += 1
	if on_top < st.robots.size():
		errs.append("only %d of %d robots stand on the tower" % [on_top, st.robots.size()])
	var drift := 0.0
	for i in crates.size():
		drift = maxf(drift, crates[i].global_position.distance_to(start[i]))
	if drift > 0.05:
		errs.append("crates moved %.2f m by themselves" % drift)
	# 6 throws at a bottom crate of the front row
	var target: RigidBody3D = null
	for cr in crates:
		var l: Vector3 = st.to_local(cr.global_position)
		if l.y < 0.8 and (target == null or l.z > st.to_local(target.global_position).z):
			target = cr
	for i in 6:
		if is_instance_valid(target):
			lvl.thrower.throw_toward(target.global_position)
		await c.frames(35)
	var moved := 0.0
	for i in crates.size():
		if is_instance_valid(crates[i]):
			moved = maxf(moved, crates[i].global_position.distance_to(start[i]))
		else:
			moved = 99.0
	if moved < 0.5:
		errs.append("6 throws at the tower base moved no crate 0.5 m (max %.2f m)" % moved)
	c.report["scrap_tower_check"] = {"crates": crates.size(), "robots": st.robots.size(), "on_top": on_top, "drift": snappedf(drift, 0.001), "max_moved": snappedf(moved, 0.01)}
	await c.free_level(lvl)
	return errs
