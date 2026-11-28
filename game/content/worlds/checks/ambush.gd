extends RefCounted
## Ambush promise: the station has no robots until it wakes; within 3 s robots appear, in two
## groups, climbing up from below the platform top; the station only clears after both.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(14, {"biome": "verdant", "encounter": "ambush", "enemy": "scout"})
	var st: Station = lvl.gen.stations[0]
	if st.robots.size() != 0:
		errs.append("station has %d robots before it wakes (want 0)" % st.robots.size())
	if not st.data.has("ambush"):
		errs.append("no ambush plan in st.data")
		await c.free_level(lvl)
		return errs
	var planned := 0
	for g in st.data["ambush"]["groups"]:
		planned += g.size()
	var t_first := -1.0
	var t_second := -1.0
	var lowest := 0.0
	var sides := {}
	var seen := 0
	await c.arrive(lvl)
	for i in 240:
		await c.frames(1)
		var n := st.robots.size()
		if n > 0 and t_first < 0.0:
			t_first = i / 60.0
		if n > seen and t_first >= 0.0 and i / 60.0 > t_first + 0.5 and t_second < 0.0:
			t_second = i / 60.0
		seen = n
		for r in st.robots:
			if is_instance_valid(r) and not r.dead:
				lowest = minf(lowest, r.global_position.y - st.center.y)
				var lx: float = (Basis(Vector3.UP, -st.yaw) * (r.global_position - st.center)).x
				sides[signf(lx)] = true
	if st.robots.size() == 0:
		errs.append("no robots 4 s after the station woke")
	if t_first > 3.0:
		errs.append("first robots came after %.1f s (want within 3 s)" % t_first)
	if t_second < 0.0:
		errs.append("no second group arrived")
	elif t_second - t_first < 1.0:
		errs.append("groups only %.1f s apart (want about 1.5)" % (t_second - t_first))
	if lowest > -0.4:
		errs.append("robots never appeared below the platform top (lowest %.2f m)" % lowest)
	if sides.size() < 2:
		errs.append("robots came from only one side")
	if st.robots.size() != planned:
		errs.append("spawned %d robots, planned %d" % [st.robots.size(), planned])
	var won: bool = await c.autoplay(lvl, 120.0, 0.25)
	if not won:
		errs.append("could not clear the ambush station in 120 s")
	c.report["ambush_check"] = {"planned": planned, "first_s": t_first, "second_s": t_second, "lowest_m": lowest}
	await c.free_level(lvl)
	return errs
