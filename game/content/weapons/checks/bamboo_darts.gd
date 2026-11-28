extends RefCounted
## One throw must make three darts that fly in slightly different directions.


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["bamboo_darts", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	var before: int = lvl.shots_root.get_child_count()
	var ps: Array = lvl.thrower.throw_toward(lvl.thrower.hand.global_position + Vector3(0, 0, -20))
	var after: int = lvl.shots_root.get_child_count()
	var widest: float = 0.0
	for i in ps.size():
		for k in ps.size():
			widest = maxf(widest, rad_to_deg(ps[i].vel.angle_to(ps[k].vel)))
	var w = Registry.weapons["bamboo_darts"]
	print("DATA bamboo_darts: projectiles %d (shots_root %d -> %d), widest fan %.1f deg, dps single %.2f, dps all three %.2f" % [ps.size(), before, after, widest, w.damage / w.cooldown, w.damage * w.count / w.cooldown])
	if after - before != 3 or ps.size() != 3:
		errs.append("one throw made %d projectiles (expected 3)" % (after - before))
	if widest < 10.0 or widest > 18.0:
		errs.append("the fan is %.1f degrees wide (expected about 14)" % widest)
	await c.free_level(lvl)
	return errs
