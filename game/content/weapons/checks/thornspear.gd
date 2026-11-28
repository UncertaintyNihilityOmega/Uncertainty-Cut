extends RefCounted
## A hit scout must be rooted and stay put for a second; a scout behind it must
## be skewered too.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["thornspear", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	a.active = false
	var hand: Vector3 = lvl.thrower.hand.global_position
	var dir: Vector3 = a.global_position - hand
	dir.y = 0.0
	dir = dir.normalized()
	var b: Robot = st.spawn_robot("scout", a.global_position + dir * 1.3)
	b.active = false
	a.hp = 9.0
	b.hp = 9.0
	await c.frames(5)
	a.active = true
	var hp_a: float = a.hp
	var hp_b: float = b.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and is_instance_valid(a) and a.hp >= hp_a - 0.01:
		await c.frames(1)
		waited += 1
	await c.frames(3)
	var rooted: bool = is_instance_valid(a) and not a.dead and a.has_status("root")
	await c.frames(35)
	var at: Vector3 = a.global_position
	await c.frames(20)
	var moved: float = 0.0
	if is_instance_valid(a) and not a.dead:
		var d: Vector3 = a.global_position - at
		d.y = 0.0
		moved = d.length()
	var da: float = hp_a - (a.hp if is_instance_valid(a) and not a.dead else 0.0)
	var db: float = hp_b - (b.hp if is_instance_valid(b) and not b.dead else 0.0)
	var w = Registry.weapons["thornspear"]
	print("DATA thornspear: dmg first=%.2f second=%.2f, rooted=%s (hit after %d frames), moved %.2f m in 0.33 s, dps %.2f" % [da, db, str(rooted), waited, moved, w.damage / w.cooldown])
	if da <= 0.01:
		errs.append("the javelin did no damage to the first scout")
	elif not rooted:
		errs.append("the hit scout is not rooted")
	if moved > 0.15:
		errs.append("the rooted scout still walked %.2f m" % moved)
	if db <= 0.01:
		errs.append("the scout behind took no damage: the javelin did not pierce")
	# bosses are pinned for less than a normal robot
	var wt = Registry.weapons["thornspear"]
	var boss: Robot = st.spawn_robot("scout", st.to_world(Vector3(2.0, 0, -4.0)))
	boss.active = false
	boss.boss = true
	wt.on_hit(null, {"robot": boss, "pos": boss.global_position})
	var boss_t: float = float(boss.statuses.get("root", {}).get("t", 0.0))
	var norm: Robot = st.spawn_robot("scout", st.to_world(Vector3(-2.0, 0, -4.0)))
	norm.active = false
	wt.on_hit(null, {"robot": norm, "pos": norm.global_position})
	var norm_t: float = float(norm.statuses.get("root", {}).get("t", 0.0))
	print("DATA thornspear: root on boss %.2f s, on normal robot %.2f s" % [boss_t, norm_t])
	if boss_t <= 0.0 or boss_t > wt.BOSS_PIN_SECONDS + 0.01:
		errs.append("a boss was pinned for %.2f s (expected at most %.1f)" % [boss_t, wt.BOSS_PIN_SECONDS])
	if norm_t < wt.PIN_SECONDS - 0.01:
		errs.append("a normal robot was pinned for only %.2f s (expected %.1f)" % [norm_t, wt.PIN_SECONDS])
	await c.free_level(lvl)
	return errs
