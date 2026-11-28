extends RefCounted
## Greenhouse promise: glass walls and roof made of Breakables, and the first throws
## shatter at least one pane.

func _panes(c, st: Station) -> int:
	var n := 0
	for b in c.get_tree().get_nodes_in_group("breakables"):
		if is_instance_valid(b) and not b.is_queued_for_deletion() and st.is_ancestor_of(b):
			n += 1
	return n


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(4, {"biome": "verdant", "encounter": "greenhouse"})
	await c.arrive(lvl)
	var st: Station = lvl.current_station()
	var before := _panes(c, st)
	if before < 14:
		errs.append("greenhouse has only %d glass panes" % before)
	if c.nearest_target(lvl) == null:
		errs.append("no robot inside the greenhouse")
	for i in 3:
		var target: Robot = c.nearest_target(lvl)
		if target == null:
			break
		lvl.thrower.throw_toward(c.aim_point(target))
		await c.frames(40)
	var after := _panes(c, st)
	if after >= before:
		errs.append("3 throws at the robots broke no glass (%d panes before, %d after)" % [before, after])
	c.report["greenhouse_check"] = {"panes": before, "after_3_throws": after, "robots": st.robots.size()}
	await c.free_level(lvl)
	return errs
