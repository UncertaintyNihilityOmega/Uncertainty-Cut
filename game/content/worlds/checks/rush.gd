extends RefCounted
## Rush promise: more robots arrive than stood there at setup, they drop from above,
## and the level is only clear once every sub-wave has been fought.

func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "rush", "enemy": "scout"})
	var st: Station = lvl.gen.stations[0]
	var at_setup := st.robots.size()
	var planned := 0
	for w in st.data["rush"]["waves"]:
		planned += w["ids"].size()
		if w["ids"].size() < 2 or w["ids"].size() > 4:
			errs.append("sub-wave has %d robots, want 2-4" % w["ids"].size())
	# budget cap: 1.6x the station budget, unless 3 sub-waves of 2 cheapest robots already cost more
	var def: EncounterDef = Registry.encounters["rush"]
	var cheap := 99.0
	for id in Registry.enemies:
		if not Registry.enemies[id].boss and Registry.enemies[id].min_level <= lvl.gen.n:
			cheap = minf(cheap, float(Registry.enemies[id].threat))
	var threat := 0.0
	for r in st.robots:
		threat += float(Registry.enemies[r.id].threat)
	for w in st.data["rush"]["waves"]:
		for id in w["ids"]:
			threat += float(Registry.enemies[id].threat)
	var cap := maxf(st.budget * def.budget_mult, 6.0 * cheap) + cheap
	if threat > cap + 0.01:
		errs.append("rush plans %.1f threat, cap %.1f (budget %.1f x %.1f)" % [threat, cap, st.budget, def.budget_mult])
	await c.arrive(lvl)
	# stand still: the 6 s timer must bring the first sub-wave, from above
	var seen_high := false
	for i in 480:
		await c.frames(1)
		for r in st.robots:
			if is_instance_valid(r) and not r.dead and r.global_position.y > st.center.y + 2.5:
				seen_high = true
	var after_wait := st.robots.size()
	if after_wait <= at_setup:
		errs.append("no sub-wave after 8 s of waiting: %d robots at setup, %d later" % [at_setup, after_wait])
	if not seen_high:
		errs.append("no robot was ever seen falling from above the platform")
	var won: bool = await c.autoplay(lvl, 120.0, 0.25)
	if not won:
		errs.append("could not clear the rush station in 120 s")
	var total := st.robots.size()
	if total != at_setup + planned:
		errs.append("spawned %d robots, expected %d at setup + %d planned" % [total, at_setup, planned])
	c.report["rush_check"] = {"at_setup": at_setup, "planned": planned, "total": total, "threat": threat, "cap": cap}
	await c.free_level(lvl)
	return errs
