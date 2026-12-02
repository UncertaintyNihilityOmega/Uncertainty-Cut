extends RefCounted
## A kunai hit leaves a spore cloud: a second scout 1 m away loses hp over 2 s, clouds do not stack
## on one robot, at most 4 live, they end after 4 s, children and enemy bolts leave none.


func _cloud_count(lvl: Level) -> int:
	var n: int = 0
	for x in lvl.get_tree().get_nodes_in_group("spore_cloud"):
		if is_instance_valid(x) and not (x as Node).is_queued_for_deletion():
			n += 1
	return n


func _hit_dict(r: Robot, kid: Projectile = null) -> Dictionary:
	return {"pos": r.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": 1.0, "knockback": 0.0,
		"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": kid, "weapon": "kunai", "dealt": 1.0, "killed": false}


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "spore"
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var e = Registry.elements["spore"]

	# a real hit: the neighbour 1 m away is poisoned by the cloud
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.0, 0, -0.4)))
	for r in [a, b]:
		r.hp = 30.0
		r.active = false
	await c.frames(5)
	await _hit(c, lvl, a)
	var clouds: int = _cloud_count(lvl)
	var hp_b0: float = b.hp
	await c.frames(120)
	var loss_b: float = hp_b0 - b.hp
	print("DATA spore: neighbour lost %.2f hp in 2 s (tick %.1f per %.1f s), clouds after one hit %d, damage_mult %.2f" % [loss_b, e.TICK_DAMAGE, e.TICK_EVERY, clouds, e.damage_mult])
	if clouds != 1:
		errs.append("one hit left %d clouds, expected 1" % clouds)
	if loss_b < e.TICK_DAMAGE * 2.0 - 0.01:
		errs.append("the scout 1 m from the hit lost only %.2f hp in 2 s (expected >= %.2f)" % [loss_b, e.TICK_DAMAGE * 2.0])
	if loss_b > e.TICK_DAMAGE * 5.0:
		errs.append("the neighbour lost %.2f hp in 2 s, more than one tick per %.1f s" % [loss_b, e.TICK_DAMAGE])

	# the cloud ends after 4 s
	await c.frames(int((e.CLOUD_SECONDS - 2.0) * 60.0) + 40)
	if _cloud_count(lvl) != 0:
		errs.append("the cloud is still there %d s after the hit" % int(e.CLOUD_SECONDS))
	_park(lvl)

	# two clouds on the same spot do not double the damage
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.5)))
	d.hp = 30.0
	d.active = false
	await c.frames(3)
	e.on_hit(null, _hit_dict(d))
	e.on_hit(null, _hit_dict(d))
	var hp_d0: float = d.hp
	await c.frames(120)
	var loss_d: float = hp_d0 - d.hp
	print("DATA spore stacking: two clouds on one scout cost %.2f hp in 2 s" % loss_d)
	if loss_d > e.TICK_DAMAGE * 4.5:
		errs.append("two overlapping clouds dealt %.2f in 2 s (no stacking: <= %.2f)" % [loss_d, e.TICK_DAMAGE * 4.5])
	if loss_d < 0.01:
		errs.append("two clouds did no damage")

	# ten quick hits leave at most 4 clouds
	for i in 10:
		e.on_hit(null, _hit_dict(d))
	var many: int = _cloud_count(lvl)
	print("DATA spore cap: %d clouds after 10 hits" % many)
	if many > e.MAX_CLOUDS:
		errs.append("%d clouds alive after 10 hits (max %d)" % [many, e.MAX_CLOUDS])
	_park(lvl)
	await c.frames(int(e.CLOUD_SECONDS * 60.0) + 60)

	# a child piece and an enemy bolt leave no cloud
	var f: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.5)))
	var g: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.0, 0, -0.5)))
	for r in [f, g]:
		r.hp = 30.0
		r.active = false
	g.is_projectile = true
	await c.frames(3)
	var kid: Projectile = Projectile.new()
	kid.data["child"] = true
	e.on_hit(kid, _hit_dict(f, kid))
	e.on_hit(null, _hit_dict(g))
	if _cloud_count(lvl) != 0:
		errs.append("a child piece or an enemy bolt left a cloud")
	kid.free()
	_park(lvl)

	Save.data.infusion = "spore"
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA spore pairing: seedbomb/leafrang hurt a scout in %d of 2" % odd)
	if odd < 2:
		errs.append("spore with seedbomb/leafrang hurt scouts in only %d of 2 tries" % odd)
	Save.data.infusion = ""
	await c.free_level(lvl)
	return errs


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


## Throws one kunai at the robot and waits until it has taken the hit.
func _hit(c, lvl: Level, a: Robot) -> void:
	var hp0: float = a.hp
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and is_instance_valid(a) and not a.dead and a.hp >= hp0 - 0.01:
		await c.frames(1)
		waited += 1


## Pairing test: the infusion on the odd throwables (bomb, boomerang), once at a scout and once at
## the floor. Script errors show up as ENGINE errors; returns how many hurt.
func _odd_weapons(c, lvl: Level, st: Station) -> int:
	_park(lvl)
	await c.frames(2)
	var hurt: int = 0
	for w in ["seedbomb", "leafrang"]:
		Save.data.loadout = [w, "", ""]
		var r: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
		var r2: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.4, 0, -0.8)))
		for x in [r, r2]:
			x.hp = 30.0
			x.active = false
		await c.frames(5)
		var hp0: float = r.hp + r2.hp
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(r))
		await c.frames(150)
		lvl.thrower.throw_toward(st.to_world(Vector3(-1.5, 0, -1.0)))
		await c.frames(150)
		var hp1: float = 0.0
		for x in [r, r2]:
			if is_instance_valid(x) and not x.dead:
				hp1 += x.hp
				x.set_physics_process(false)
				x.global_position += Vector3(0, 80, 0)
		if hp1 < hp0 - 0.01:
			hurt += 1
	Save.data.loadout = ["kunai", "", ""]
	return hurt
