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
	errs.append_array(await _layers(c, lvl))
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


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


func _target(c, lvl: Level, hp: float) -> Robot:
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.0)))
	a.active = false
	a.max_hp = hp
	a.hp = hp
	await c.frames(3)
	return a


## Throws one mallet into the sky and says whether it is wound up.
func _wound(lvl: Level) -> bool:
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	return shots.size() > 0 and shots[0].data.get("big", false)


## Surge "Mainspring" (25th hit: the next 3 mallets are all wound up) and Mastery "Tick-Tock" (+10% damage, Overwind every 3rd).
func _layers(c, lvl: Level) -> Array:
	var errs: Array = []
	_clear(lvl)
	_park(lvl)
	var w: WeaponDef = Registry.weapons["mallet"]
	var a: Robot = await _target(c, lvl, 999.0)
	Skills.put("mallet", "hits", 24)
	Skills.put("mallet", "throws", 0)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(60)
	var spring := Skills.has_buff("Mainspring")
	var left := Skills.buff_left("Mainspring")
	if not spring:
		errs.append("the 25th hit did not start Mainspring (hits %d)" % Skills.count("mallet", "hits"))
	elif left > 20.0 or left < 15.0:
		errs.append("Mainspring lasts %.1f s (expected 20)" % left)
	var wound := 0
	var ring: float = w.skill_progress()
	Skills.put("mallet", "throws", 0)
	for i in 3:
		if _wound(lvl):
			wound += 1
		await c.frames(5)
	if wound != 3:
		errs.append("with Mainspring only %d of 3 mallets were wound up" % wound)
	if ring < 0.99:
		errs.append("the ring is %.2f during Mainspring (expected 1.0)" % ring)
	# without Mainspring the 1st throw is plain again
	Skills.remove_buff("Mainspring")
	Skills.put("mallet", "throws", 0)
	var plain := not _wound(lvl)
	if not plain:
		errs.append("a mallet is wound up with no Mainspring on the 1st attack")
	# Mastery: 199 lifetime kills + one kill
	_park(lvl)
	Save.data.skills = {}
	Save.data["kills_total"] = {"mallet": w.mastery_kills - 1}
	var v: Robot = await _target(c, lvl, 1.0)
	for i in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(v))
		await c.frames(60)
		if not is_instance_valid(v) or v.dead:
			break
	var mastered := Skills.has_mastery("mallet")
	var perm := Skills.buff_left("Tick-Tock")
	Skills.remove_buff("Mainspring")
	var dmg := Skills.mult("damage")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Tick-Tock (mastered %s, left %s)" % [mastered, perm])
	if absf(dmg - 1.1) > 0.01:
		errs.append("Tick-Tock damage x%.2f (expected 1.1)" % dmg)
	var kb := Skills.mult("knockback")
	var miss := Skills.miss_chance(true)
	print("DATA mallet Tick-Tock: knockback x%.2f, projectile miss %.2f, physical miss %.2f" % [kb, miss, Skills.miss_chance(false)])
	if absf(kb - 1.1) > 0.01:
		errs.append("Tick-Tock knockback x%.2f (expected 1.1)" % kb)
	if miss < 0.1 - 0.001 or miss > 0.1 + 0.001:
		errs.append("Tick-Tock projectile miss chance %.2f (expected 0.10)" % miss)
	if Skills.miss_chance(false) > 0.001:
		errs.append("Tick-Tock gave a physical miss chance (%.2f)" % Skills.miss_chance(false))
	Skills.put("mallet", "throws", 2)
	var third := _wound(lvl)
	Skills.put("mallet", "throws", 3)
	var fourth := _wound(lvl)
	print("DATA mallet layers: Mainspring %s (%.1f s), %d of 3 mallets wound up, ring %.2f, lifetime %d mastered %s damage x%.2f, 3rd attack wound %s, 4th wound %s" % [spring, left, wound, ring, Skills.lifetime_kills("mallet"), mastered, dmg, third, fourth])
	if not third:
		errs.append("with Tick-Tock the 3rd mallet is not wound up")
	if fourth:
		errs.append("with Tick-Tock the 4th mallet is wound up (expected every 3rd)")
	await c.frames(10)
	_clear(lvl)
	return errs
