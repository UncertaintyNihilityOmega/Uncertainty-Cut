extends RefCounted
## GOLD skill check: 5 kunai hits in a row charge the ring; the 6th kunai pierces two
## scouts standing in a line and deals double damage to each; a miss resets the streak.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["kunai"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var front: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.5)))
	# the second scout stands 2 m further along the line from the hand through the first
	var hand: Vector3 = lvl.thrower.hand.global_position
	var line := front.global_position - hand
	line.y = 0.0
	var back: Robot = st.spawn_robot("scout", front.global_position + line.normalized() * 2.0)
	for r in [front, back]:
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
	await c.frames(3)
	# five clean hits charge the streak
	for i in 5:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(front))
		await c.frames(30)
	var charged: float = w.skill_progress()
	if charged < 1.0:
		errs.append("5 hits in a row gave skill_progress %.2f (expected 1.0)" % charged)
	# the charged kunai goes through both robots in the line, double damage
	var f0: float = front.hp
	var b0: float = back.hp
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(Projectile.chest(back))
	var pierce: int = shots[0].pierce_left if shots.size() > 0 else 0
	await c.frames(40)
	var df: float = f0 - front.hp
	var db: float = b0 - back.hp
	print("DATA kunai skill: progress after 5 hits %.2f, charged shot pierce %d, dealt front %.2f back %.2f (base %.2f)" % [charged, pierce, df, db, w.damage])
	if db <= 0.0 or df <= 0.0:
		errs.append("the charged kunai did not pierce both robots (front %.2f, back %.2f)" % [df, db])
	elif df < w.damage * 1.9:
		errs.append("the charged kunai dealt %.2f (expected double, %.2f+)" % [df, w.damage * 2.0])
	if w.skill_progress() > 0.0:
		errs.append("the streak was not used up by the charged throw")
	# one clean hit, then a miss into the sky breaks the streak
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(front))
	await c.frames(30)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	await c.frames(int(w.lifetime * 60.0) + 20)
	if w.skill_progress() > 0.0:
		errs.append("a miss did not reset the streak (progress %.2f)" % w.skill_progress())
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
