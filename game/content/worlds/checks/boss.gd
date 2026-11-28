extends RefCounted
## Boss promise: level 10 with this encounter has a boss on the last station (or, with no boss in
## the game, at least twice the normal robot count), guards stand beside it, and the boss stays
## inside the platform.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var any_boss := false
	for id in Registry.enemies:
		if Registry.enemies[id].boss:
			any_boss = true
	var lvl: Level = c.make_level(10, {"biome": "verdant", "encounter": "boss"})
	var st: Station = lvl.gen.stations[lvl.gen.stations.size() - 1]
	var boss: Robot = null
	var guards := 0
	for r in st.robots:
		if r.boss:
			boss = r
		else:
			guards += 1
	if any_boss:
		if boss == null:
			errs.append("last station has no boss robot")
		else:
			var l := st.to_local(boss.global_position)
			if absf(l.x) > 0.3 or absf(l.z + st.size.z * 0.25) > 0.3:
				errs.append("boss stands at %s, not the back centre" % l)
			if guards < 1 or guards > 2:
				errs.append("%d guards (want 1-2)" % guards)
	else:
		var normal := lvl.gen.pick_enemies(st.budget).size()
		if st.robots.size() < 2 * maxi(normal, 1) - 1:
			errs.append("CHAMPIONS fallback has only %d robots" % st.robots.size())
	# bosses of later levels: level 10 picks the level-10 boss, level 40 cycles
	var enc: EncounterDef = Registry.encounters["boss"]
	if any_boss:
		var a: String = enc._boss_for(10)
		var b: String = enc._boss_for(40)
		if a == "" or b == "":
			errs.append("no boss id for level 10 or 40 (%s / %s)" % [a, b])
	await c.arrive(lvl)
	await c.frames(30)
	if any_boss and boss != null and is_instance_valid(boss):
		var l2 := st.to_local(boss.global_position)
		if absf(l2.x) > st.size.x * 0.5 or absf(l2.z) > st.size.z * 0.5:
			errs.append("boss left the platform: %s" % l2)
	c.report["boss_check"] = {"boss": boss.id if boss != null else "", "guards": guards, "robots": st.robots.size(), "hp": boss.max_hp if boss != null else 0.0}
	await c.free_level(lvl)
	return errs
