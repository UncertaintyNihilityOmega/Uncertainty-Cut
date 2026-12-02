extends RefCounted
## A kill with bloom drops a petal; touching it heals a quarter heart; four petals make a heart;
## at most 8 petals; they end after 10 s; children, bolts and plain hits drop none.


func _petals(lvl: Level) -> Array:
	var out: Array = []
	for x in lvl.get_tree().get_nodes_in_group("bloom_petal"):
		if is_instance_valid(x) and not (x as Node).is_queued_for_deletion():
			out.append(x)
	return out


## Kills a scout with a synthesized hit, in the order the engine uses (take_hit, then the infusion).
func _kill(st: Station, e, at: Vector3, kid: Projectile = null) -> Robot:
	var r: Robot = st.spawn_robot("scout", at)
	r.hp = 0.1
	r.active = false
	var h := {"pos": r.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": 1.0, "knockback": 0.0,
		"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": kid, "weapon": "kunai", "killed": false}
	r.take_hit(h)
	e.on_hit(kid, h)
	return r


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "bloom"
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var e = Registry.elements["bloom"]
	lvl.hearts = 1

	# a real kill with a kunai drops a petal; a plain hit (no kill) does not
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	a.hp = 30.0
	a.active = false
	await c.frames(5)
	await _hit(c, lvl, a)
	if _petals(lvl).size() != 0:
		errs.append("a hit that did not kill dropped a petal")
	a.hp = 0.1
	await _hit(c, lvl, a)
	await c.frames(3)
	var drop: int = _petals(lvl).size()
	print("DATA bloom: petals after a real kill %d, petal life %d s, pickup %.1f m, damage_mult %.2f" % [drop, int(e.PETAL_SECONDS), e.PICKUP_RADIUS, e.damage_mult])
	if drop != 1:
		errs.append("a kill dropped %d petals, expected 1" % drop)

	# walking into it heals a quarter heart
	if drop >= 1 and lvl.player != null:
		var pet: Node3D = _petals(lvl)[0]
		lvl.player.global_position = pet.global_position - Vector3.UP * 0.5
		var waited: int = 0   # a real kill starts a hit-stop: wait until the petal has seen the player
		while waited < 150 and _petals(lvl).size() > 0:
			await c.frames(5)
			waited += 5
		var q: int = int(lvl.get_meta("bloom_quarters", 0))
		print("DATA bloom pickup: quarters %d, hearts %d, petals left %d" % [q, lvl.hearts, _petals(lvl).size()])
		if q != 1:
			errs.append("the petal gave %d quarters, expected 1" % q)
		if lvl.hearts != 1:
			errs.append("one petal changed the hearts to %d" % lvl.hearts)
		if _petals(lvl).size() != 0:
			errs.append("the petal is still there after being touched")
	_park(lvl)

	# three more petals make a whole heart
	for i in 3:
		var pos: Vector3 = st.to_world(Vector3(float(i) * 0.8 - 0.8, 0, -1.2))
		_kill(st, e, pos)
		await c.frames(3)
		var ps: Array = _petals(lvl)
		if ps.size() >= 1 and lvl.player != null:
			lvl.player.global_position = (ps[0] as Node3D).global_position - Vector3.UP * 0.5
			await c.frames(15)
	print("DATA bloom heart: hearts %d (from 1), quarters %d" % [lvl.hearts, int(lvl.get_meta("bloom_quarters", 0))])
	if lvl.hearts != 2:
		errs.append("four petals left the hearts at %d, expected 2" % lvl.hearts)
	if int(lvl.get_meta("bloom_quarters", 0)) != 0:
		errs.append("%d quarters left over after four petals" % int(lvl.get_meta("bloom_quarters", 0)))
	_park(lvl)

	# full hearts: petals wait; ten kills leave at most 8 petals; they end after 10 s
	lvl.hearts = lvl.max_hearts
	if lvl.player != null:
		lvl.player.global_position = st.to_world(Vector3(0, 0, 3.0))
	for i in 10:
		_kill(st, e, st.to_world(Vector3(float(i) * 0.5 - 2.0, 0, -2.0)))
	await c.frames(3)
	var many: int = _petals(lvl).size()
	print("DATA bloom cap: %d petals after 10 kills" % many)
	if many > e.MAX_PETALS:
		errs.append("%d petals alive after 10 kills (max %d)" % [many, e.MAX_PETALS])
	await c.frames(int(e.PETAL_SECONDS * 60.0) + 60)
	if _petals(lvl).size() != 0:
		errs.append("%d petals still there %d s after they dropped" % [_petals(lvl).size(), int(e.PETAL_SECONDS)])

	# a child piece and an enemy bolt drop no petal
	var kid: Projectile = Projectile.new()
	kid.data["child"] = true
	_kill(st, e, st.to_world(Vector3(0, 0, -0.5)), kid)
	var bolt: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.0, 0, -0.5)))
	bolt.is_projectile = true
	bolt.hp = 0.1
	bolt.active = false
	var hb := {"pos": bolt.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": 1.0, "knockback": 0.0,
		"weakspot": false, "armor": 1.0, "part": null, "robot": bolt, "projectile": null, "weapon": "kunai", "killed": true}
	e.on_hit(null, hb)
	if _petals(lvl).size() != 0:
		errs.append("a child piece or an enemy bolt dropped a petal")
	kid.free()
	_park(lvl)

	Save.data.infusion = "bloom"
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA bloom pairing: seedbomb/leafrang hurt a scout in %d of 2" % odd)
	if odd < 2:
		errs.append("bloom with seedbomb/leafrang hurt scouts in only %d of 2 tries" % odd)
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
