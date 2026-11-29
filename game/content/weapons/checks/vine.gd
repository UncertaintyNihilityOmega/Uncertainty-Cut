extends RefCounted
## A kunai thrown with the vine infusion roots and poisons the scout it hits.
## A kunai that lands on the floor grows a snare that roots a scout walking into it.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "vine"
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# 1: a direct hit
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	a.active = false
	a.hp = 30.0
	await c.frames(5)
	var hp0: float = a.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	for i in 60:
		await c.frames(1)
		if a.hp < hp0 - 0.01:
			break
	var rooted: bool = a.has_status("root")
	var poisoned: bool = a.has_status("poison")
	var dps: float = float(a.statuses["poison"].get("dps", 0.0)) if poisoned else 0.0
	await c.frames(70)
	var hp_poisoned: float = a.hp
	var loss_first: float = hp0 - hp_poisoned
	a.global_position += Vector3(0, 80, 0)   # out of the way for the snare test
	# 2: a snare from a floor hit; a fresh scout is walked into it
	var before: int = lvl.get_tree().get_nodes_in_group("vine_snares").size()
	var spot: Vector3 = st.to_world(Vector3(0, 0, -3.0))
	lvl.thrower.throw_toward(spot)
	await c.frames(40)
	var snares: Array = lvl.get_tree().get_nodes_in_group("vine_snares")
	var made: int = snares.size() - before
	var b: Robot = null
	var rooted_b: bool = false
	if made > 0:
		var s: Node3D = snares[snares.size() - 1]
		b = st.spawn_robot("scout", s.global_position + Vector3(0.0, 0.05, -3.5))
		b.hp = 30.0
		b.active = false
		await c.frames(5)
		var t: Tween = lvl.create_tween()
		t.tween_property(b, "global_position", s.global_position + Vector3(0.0, 0.05, 0.3), 0.5)
		for i in 60:
			await c.frames(1)
			if b.has_status("root"):
				rooted_b = true
				break
	var e = Registry.elements["vine"]
	print("DATA vine: hit rooted=%s poisoned=%s (dps %.2f), poison+hit loss %.2f of %.2f dmg, snares made %d, snare rooted walker=%s, damage_mult %.2f" % [str(rooted), str(poisoned), dps, loss_first, Registry.weapons["kunai"].damage * e.damage_mult, made, str(rooted_b), e.damage_mult])
	if not rooted:
		errs.append("the hit scout is not rooted")
	if not poisoned or absf(dps - 0.6) > 0.01:
		errs.append("the hit scout is not poisoned at 0.6 dps (poisoned=%s, dps %.2f)" % [str(poisoned), dps])
	if loss_first < Registry.weapons["kunai"].damage * e.damage_mult + 0.3:
		errs.append("the poison took no extra hp off the scout (total loss %.2f)" % loss_first)
	if made < 1:
		errs.append("a floor hit grew no vine snare")
	elif not rooted_b:
		errs.append("a scout walking into the snare was not rooted")
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA vine pairing: seedbomb/leafrang/beehive/anchor/prism hurt a scout in %d of 5" % odd)
	if odd < 5:
		errs.append("vine with seedbomb/leafrang/beehive/anchor/prism hurt scouts in only %d of 5 tries" % odd)
	await c.free_level(lvl)
	return errs


## Review pairing test: the infusion on the odd throwables (bomb, boomerang, hive, lobbed anchor, prism sword), once at a
## scout and once at the floor. Script errors show up as ENGINE errors; returns how many hurt.
func _odd_weapons(c, lvl: Level, st: Station) -> int:
	_park(lvl)
	await c.frames(2)
	var hurt: int = 0
	for w in ["seedbomb", "leafrang", "beehive", "anchor", "prism"]:
		Save.data.loadout = [w, "", ""]
		var spot: Vector3 = st.to_world(Vector3(0, 0, -0.4))
		if w == "prism":   # the sword reaches only what stands right in front of the player
			spot = lvl.player.global_position + lvl.thrower.facing() * 1.5
		var r: Robot = st.spawn_robot("scout", spot)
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
