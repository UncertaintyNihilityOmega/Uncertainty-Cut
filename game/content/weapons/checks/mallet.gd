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
	Save.data.skills = {}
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
	errs.append_array(await _overwind(c, lvl, moved if not fell else 99.0))
	await c.free_level(lvl)
	return errs


## Skill: the 4th mallet pushes a scout at least 2x as far and its quake ring hurts a second scout.
func _overwind(c, lvl: Level, normal_moved: float) -> Array:
	var errs: Array = []
	Save.data.skills = {}
	_park(lvl)
	var w: WeaponDef = Registry.weapons["mallet"]
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.0)))
	a.active = false
	a.max_hp = 99.0
	a.hp = 99.0
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.9, 0, -1.0)))
	b.active = false
	b.max_hp = 99.0
	b.hp = 99.0
	await c.frames(10)
	var before: Vector3 = a.global_position
	var hp_b: float = b.hp
	Skills.put("mallet", "throws", 3)
	var prog: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(Projectile.chest(a))
	var big: bool = shots.size() > 0 and shots[0].data.get("big", false)
	await c.frames(100)
	var d: Vector3 = a.global_position - before
	d.y = 0.0
	var moved: float = d.length() if is_instance_valid(a) and not a.dead else 99.0
	var ring: float = hp_b - (b.hp if is_instance_valid(b) and not b.dead else 0.0)
	print("DATA mallet skill: ring %.2f, big=%s, normal pushed %.1f m, 4th pushed %.1f m (x%.2f), quake hurt the 2nd scout %.2f" % [prog, str(big), normal_moved, moved, moved / maxf(normal_moved, 0.01), ring])
	if not big:
		errs.append("the 4th mallet is not marked big")
	if moved < normal_moved * 1.9:
		errs.append("the 4th mallet pushed %.1f m, a normal one %.1f m (expected 2x)" % [moved, normal_moved])
	if ring < 0.2:
		errs.append("the quake ring did not hurt the second scout (%.2f)" % ring)
	if prog < 0.99:
		errs.append("the ring is %.2f before the 4th throw (expected 1.0)" % prog)
	Save.data.skills = {}
	return errs
