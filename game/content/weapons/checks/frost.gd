extends RefCounted
## One hit freezes a scout: it stays put for a second. A third hit while the
## ice still holds shatters it for extra damage and thaws it.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


## Throws one kunai at the robot and waits until it has taken the hit.
func _hit(c, lvl: Level, a: Robot) -> void:
	var hp0: float = a.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and is_instance_valid(a) and not a.dead and a.hp >= hp0 - 0.01:
		await c.frames(1)
		waited += 1
	await c.frames(2)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "frost"
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	a.hp = 30.0
	await c.frames(5)
	var hp0: float = a.hp
	await _hit(c, lvl, a)
	var frozen: bool = a.has_status("freeze")
	var loss1: float = hp0 - a.hp
	await c.frames(30)  # let the knockback settle, then watch it hold still
	var at: Vector3 = a.global_position
	await c.frames(40)
	var moved: Vector3 = a.global_position - at
	moved.y = 0.0
	var thawed_early: bool = not a.has_status("freeze")
	# a fresh scout takes three quick hits: the third shatters the ice
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.5, 0, -2.5)))
	b.hp = 30.0
	await c.frames(5)
	var losses: Array = []
	for i in 3:
		var before: float = b.hp
		await _hit(c, lvl, b)
		losses.append(before - b.hp)
	await c.frames(2)
	var thawed: bool = not b.has_status("freeze")
	# a fourth hit right after the shatter must not freeze it again (the thaw window)
	await _hit(c, lvl, b)
	var refrozen: bool = b.has_status("freeze")
	var e = Registry.elements["frost"]
	var shatter: float = e.get_script().get_script_constant_map()["SHATTER_DAMAGE"]
	print("DATA frost: frozen=%s, moved %.2f m in 0.67 s, hit losses %.2f / %.2f / %.2f (third shatters), thawed after shatter=%s, refrozen at once=%s, damage_mult %.2f" % [str(frozen), moved.length(), losses[0], losses[1], losses[2], str(thawed), str(refrozen), e.damage_mult])
	if refrozen:
		errs.append("a hit right after the shatter froze the scout again (no thaw window)")
	if loss1 <= 0.01:
		errs.append("the kunai did no damage to the scout")
	if not frozen:
		errs.append("the hit scout is not frozen")
	if thawed_early:
		errs.append("the freeze ended before 1 s was up")
	if moved.length() > 0.1:
		errs.append("the frozen scout moved %.2f m while frozen" % moved.length())
	if losses[2] < losses[1] + shatter:
		errs.append("the third hit did not shatter the ice (losses %.2f then %.2f)" % [losses[1], losses[2]])
	if not thawed:
		errs.append("the scout is still frozen after the ice shattered")
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA frost pairing: seedbomb/leafrang/beehive/anchor/prism hurt a scout in %d of 5" % odd)
	if odd < 5:
		errs.append("frost with seedbomb/leafrang/beehive/anchor/prism hurt scouts in only %d of 5 tries" % odd)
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
