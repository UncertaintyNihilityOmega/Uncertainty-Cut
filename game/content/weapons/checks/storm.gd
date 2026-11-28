extends RefCounted
## Hit one scout among three close ones: at least one other scout must lose hp
## without being touched by the kunai, and be shocked.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "storm"
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(-1.6, 0, -1.8)))
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.6, 0, -2.2)))
	for r in [a, b, d]:
		r.active = false
	await c.frames(10)
	var hp: Array = [a.hp, b.hp, d.hp]
	var nodes0: int = lvl.get_child_count()
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and a.hp >= hp[0] - 0.01:
		await c.frames(1)
		waited += 1
	await c.frames(2)
	var shocked: bool = (is_instance_valid(b) and b.has_status("shock")) or (is_instance_valid(d) and d.has_status("shock"))
	await c.frames(30)
	var loss_a: float = hp[0] - (a.hp if is_instance_valid(a) and not a.dead else 0.0)
	var loss_b: float = hp[1] - (b.hp if is_instance_valid(b) and not b.dead else 0.0)
	var loss_d: float = hp[2] - (d.hp if is_instance_valid(d) and not d.dead else 0.0)
	await c.frames(20)
	var nodes1: int = lvl.get_child_count()
	var e = Registry.elements["storm"]
	print("DATA storm: loss hit=%.2f chained=%.2f/%.2f shocked=%s, level children %d -> %d, damage_mult %.2f" % [loss_a, loss_b, loss_d, str(shocked), nodes0, nodes1, e.damage_mult])
	if loss_a <= 0.01:
		errs.append("the kunai did not hurt the scout it was thrown at")
	if loss_b <= 0.01 and loss_d <= 0.01:
		errs.append("the lightning hurt no other scout (chained %.2f / %.2f)" % [loss_b, loss_d])
	if not shocked:
		errs.append("no chained scout was shocked right after the hit")
	if nodes1 > nodes0 + 2:
		errs.append("bolt nodes were left behind (%d -> %d)" % [nodes0, nodes1])
	await c.free_level(lvl)
	return errs
