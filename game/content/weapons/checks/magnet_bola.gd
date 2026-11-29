extends RefCounted
## A bola hits one scout: it is rooted, a root break is recorded, and the two other
## scouts end up closer to it.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["magnet_bola", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(-3.0, 0, -2.5)))
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(3.0, 0, -3.0)))
	for r in [a, b, d]:
		r.active = false
	await c.frames(10)
	var db0: float = b.global_position.distance_to(a.global_position)
	var dd0: float = d.global_position.distance_to(a.global_position)
	var hp0: float = a.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and a.hp >= hp0 - 0.01:
		await c.frames(1)
		waited += 1
	var rooted: bool = is_instance_valid(a) and a.has_status("root")
	await c.frames(40)
	var db1: float = b.global_position.distance_to(a.global_position) if is_instance_valid(b) and is_instance_valid(a) else 99.0
	var dd1: float = d.global_position.distance_to(a.global_position) if is_instance_valid(d) and is_instance_valid(a) else 99.0
	var w = Registry.weapons["magnet_bola"]
	var ready: float = float(a.get_meta("bola_root_ready", -1.0)) if is_instance_valid(a) else -1.0
	print("DATA magnet_bola: rooted=%s, dist b %.2f -> %.2f, d %.2f -> %.2f, dps single %.2f, root break until age %.2f" % [str(rooted), db0, db1, dd0, dd1, w.damage / w.cooldown, ready])
	if not rooted:
		errs.append("the robot hit by the bola was not rooted")
	if db1 > db0 - 0.8 and dd1 > dd0 - 0.8:
		errs.append("the other scouts were not gathered (b %.2f -> %.2f, d %.2f -> %.2f)" % [db0, db1, dd0, dd1])
	if ready < 0.0:
		errs.append("no root break was recorded on the hit robot")
	# ---- skill: 3 scouts scrapped with the kunai charge the bola in slot 2
	Save.data.loadout = ["kunai", "magnet_bola", ""]
	Save.data.skills = {}
	for r in [a, b, d]:
		if is_instance_valid(r):
			r.global_position += Vector3(0, 80, 0)
			r.set_physics_process(false)
	var slab := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(80, 1, 80)
	cs.shape = bs
	slab.add_child(cs)
	lvl.add_child(slab)
	slab.global_position = st.to_world(Vector3(0, -0.5, -10))
	var prog0: float = w.skill_progress()
	lvl.thrower.select_slot(0)
	for x in [-2.0, 0.0, 2.0]:
		var k: Robot = st.spawn_robot("scout", st.to_world(Vector3(x, 0, -3.0)))
		k.active = false
		k.hp = 0.3
		await c.frames(3)
		# up to 3 kunai per scout: one can glance off armour or the scrap of the last scout
		for tries in 3:
			if not is_instance_valid(k) or k.dead:
				break
			lvl.thrower._next_ok = 0.0
			lvl.thrower.throw_toward(Projectile.chest(k))
			for i in 40:
				await c.frames(1)
				if not is_instance_valid(k) or k.dead:
					break
	await c.frames(5)
	var prog3: float = w.skill_progress()
	var hit: Robot = st.spawn_robot("scout", st.to_world(Vector3(-3.0, 0, -3.0)))
	var far: Robot = st.spawn_robot("scout", st.to_world(Vector3(9.0, 0, -3.0)))
	for r in [hit, far]:
		r.active = false
		r.hp = 99.0
		r.max_hp = 99.0
	await c.frames(10)
	var gap0: float = far.global_position.distance_to(hit.global_position)
	lvl.thrower.select_slot(1)
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(Projectile.chest(hit))
	var over: bool = shots.size() > 0 and shots[0].data.get("over", false)
	var prog_after: float = w.skill_progress()
	var h0: float = 99.0
	var waited2: int = 0
	while waited2 < 120 and is_instance_valid(hit) and hit.hp >= h0 - 0.01:
		await c.frames(1)
		waited2 += 1
	var dealt: float = h0 - hit.hp if is_instance_valid(hit) else 99.0
	await c.frames(40)
	var gap1: float = far.global_position.distance_to(hit.global_position) if is_instance_valid(far) and is_instance_valid(hit) else 99.0
	print("DATA magnet_bola skill: progress before %.2f, after 3 kunai kills %.2f, overcharged shot %s (progress after throw %.2f), damage dealt %.2f (normal %.2f), scout 12 m away %.2f -> %.2f m" % [prog0, prog3, str(over), prog_after, dealt, w.damage, gap0, gap1])
	if prog3 < 0.99:
		errs.append("3 kills with the kunai gave bola progress %.2f (expected 1.0)" % prog3)
	if not over:
		errs.append("the bola thrown at full charge was not overcharged")
	if prog_after > 0.01:
		errs.append("the charge was not used up (progress %.2f)" % prog_after)
	if dealt < w.damage * 2.9:
		errs.append("the overcharged bola dealt %.2f (expected %.2f, 3x)" % [dealt, w.damage * 3.0])
	if gap0 - gap1 < 3.0:
		errs.append("the scout 12 m away came only %.2f m closer (expected 3+)" % (gap0 - gap1))
	Save.data.skills = {}
	Save.data.loadout = ["magnet_bola", "", ""]
	await c.free_level(lvl)
	return errs
