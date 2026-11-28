extends RefCounted
## One throw must damage both of two scouts standing in a line (pierce 1).


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["sunstar", "", ""]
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
	await c.frames(3)
	var hp_a: float = a.hp
	var hp_b: float = b.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(45)
	var da: float = hp_a - (a.hp if not a.dead else 0.0)
	var db: float = hp_b - (b.hp if not b.dead else 0.0)
	print("DATA sunstar: damage first=%.2f second=%.2f (def %.2f)" % [da, db, Registry.weapons["sunstar"].damage])
	if da <= 0.01:
		errs.append("the first scout took no damage")
	if db <= 0.01:
		errs.append("the second scout in line took no damage: the star did not pierce (first %.2f, second %.2f)" % [da, db])
	await c.free_level(lvl)
	return errs
