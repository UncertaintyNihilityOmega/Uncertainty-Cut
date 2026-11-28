extends RefCounted
## Lift promise: the robots stand on the moving deck, the deck is a layer 1 AnimatableBody3D,
## and a robot on it is carried at least 1 m sideways within 3 s.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(12, {"biome": "verdant", "encounter": "lift", "enemy": "scout"})
	var st: Station = lvl.gen.stations[0]
	var d: Dictionary = st.data["lift"]
	var deck: AnimatableBody3D = d["deck"]
	if deck.collision_layer != 1 or not deck.sync_to_physics:
		errs.append("deck must be layer 1 with sync_to_physics")
	await c.arrive(lvl)
	var robot: Robot = null
	for r in st.robots:
		if st.to_local(r.global_position).y > 0.2:
			robot = r
			break
	if robot == null:
		errs.append("no robot stands on the lift")
	else:
		var p0 := robot.global_position
		var far := 0.0
		for i in 18:
			await c.frames(10)
			if is_instance_valid(robot):
				far = maxf(far, robot.global_position.distance_to(p0))
		var y1 := st.to_local(robot.global_position).y if is_instance_valid(robot) else 1.0
		if far < 1.0:
			errs.append("robot on the lift moved only %.2f m in 3 s" % far)
		if y1 < 0.2:
			errs.append("robot fell off the lift by itself (y %.2f)" % y1)
		c.report["lift_check"] = {"robots": st.robots.size(), "moved_3s": snappedf(far, 0.01), "amp": snappedf(d["amp"], 0.01)}
	await c.free_level(lvl)
	return errs
