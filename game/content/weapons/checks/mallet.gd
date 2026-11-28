extends RefCounted
## A mallet hit must shove a scout at least 2 m back (or knock it off the edge).


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["mallet", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.0)))
	a.active = false
	await c.frames(10)
	var before: Vector3 = a.global_position
	var hp0: float = a.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(100)
	var fell: bool = a.dead
	var moved: float = 0.0
	if is_instance_valid(a):
		var d: Vector3 = a.global_position - before
		d.y = 0.0
		moved = d.length()
	print("DATA mallet: pushed %.1f m (dead=%s), hp %.2f -> %.2f, knockback %.1f" % [moved, str(fell), hp0, a.hp, Registry.weapons["mallet"].knockback])
	if a.hp >= hp0 - 0.01 and not fell:
		errs.append("the mallet did no damage to the scout")
	elif moved < 2.0 and not fell:
		errs.append("the mallet moved the scout only %.1f m (expected 2+ or a ring-out)" % moved)
	await c.free_level(lvl)
	return errs
