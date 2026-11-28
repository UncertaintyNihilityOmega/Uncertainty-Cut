extends RefCounted
## One throw at one scout among three: the beams must hurt at least two scouts
## (the one hit and one other), and leave no beam nodes behind.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["prism", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(-2.0, 0, -2.5)))
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(2.0, 0, -3.0)))
	for r in [a, b, d]:
		r.active = false
	await c.frames(10)
	var nodes0: int = lvl.get_child_count()
	var hp: Array = [a.hp, b.hp, d.hp]
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and a.hp >= hp[0] - 0.01:
		await c.frames(1)
		waited += 1
	await c.frames(30)
	var loss: Array = []
	var bots: Array = [a, b, d]
	for i in 3:
		var r: Robot = bots[i]
		loss.append(hp[i] - (r.hp if is_instance_valid(r) and not r.dead else 0.0))
	var hurt: int = 0
	for l in loss:
		if l > 0.01:
			hurt += 1
	await c.frames(20)
	var nodes1: int = lvl.get_child_count()
	var w = Registry.weapons["prism"]
	var beam: float = w.get_script().get_script_constant_map()["BEAM_DAMAGE"]
	var targets: int = w.get_script().get_script_constant_map()["BEAM_TARGETS"]
	print("DATA prism: loss hit=%.2f beams=%.2f/%.2f, %d of 3 hurt, dps single %.2f, dps all-land %.2f, level children %d -> %d" % [loss[0], loss[1], loss[2], hurt, w.damage / w.cooldown, (w.damage + beam * targets) / w.cooldown, nodes0, nodes1])
	if loss[0] <= 0.01:
		errs.append("the prism did not hurt the scout it was thrown at")
	if hurt < 2:
		errs.append("the prism hurt only %d scouts (expected 2+: the hit one and a beam target)" % hurt)
	if nodes1 > nodes0 + 2:
		errs.append("beam nodes were left behind (%d -> %d)" % [nodes0, nodes1])
	await c.free_level(lvl)
	return errs
