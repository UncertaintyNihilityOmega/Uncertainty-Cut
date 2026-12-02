extends RefCounted
## A corroded scout takes >= 1.18x from the next kunai hit; armour hits count three times (a shield
## bot loses its shield in two hits instead of four); corrosion lasts 4 s; children and bolts are skipped.


func _hit_dict(r: Robot, dmg: float, armor: float, part = null) -> Dictionary:
	return {"pos": r.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": dmg, "knockback": 0.0,
		"weakspot": false, "armor": armor, "part": part, "robot": r, "projectile": null, "weapon": "kunai", "killed": false}


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "rust"
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var e = Registry.elements["rust"]

	# two real kunai hits in a row: the second bites >= 1.18x deeper
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.4)))
	a.hp = 30.0
	a.active = false
	await c.frames(5)
	var hp0: float = a.hp
	await _hit(c, lvl, a)
	var loss1: float = hp0 - a.hp
	var left: float = (float(a.get_meta("rust_until")) - a.age) if a.has_meta("rust_until") else 0.0
	var hp1: float = a.hp
	await c.frames(10)
	await _hit(c, lvl, a)
	var loss2: float = hp1 - a.hp
	var ratio: float = loss2 / maxf(loss1, 0.001)
	print("DATA rust: first hit %.2f, second hit on the corroded scout %.2f (x%.2f), rusty for %.1f s, damage_mult %.2f" % [loss1, loss2, ratio, left, e.damage_mult])
	if left < 3.5 or left > 4.05:
		errs.append("the scout is corroded for %.2f s, expected about 4 s" % left)
	if ratio < 1.18:
		errs.append("the corroded scout took only x%.2f (%.2f vs %.2f), expected >= x1.18" % [ratio, loss2, loss1])
	if ratio > 1.3:
		errs.append("the corroded scout took x%.2f, more than the +20%% promised" % ratio)
	_park(lvl)

	# after 4 s the corrosion is gone: no bonus on the next (first) hit
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.6)))
	b.hp = 30.0
	b.active = false
	await c.frames(3)
	b.set_meta("rust_until", b.age - 1.0)
	var hb: Dictionary = _hit_dict(b, 1.0, 1.0)
	b.take_hit(hb)
	e.on_hit(null, hb)
	var lost_b: float = 30.0 - b.hp
	if absf(lost_b - 1.0) > 0.01:
		errs.append("an expired corrosion still added damage (%.2f instead of 1.00)" % lost_b)

	# armour: a hit on armour 8 is felt three times
	var d: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.9)))
	d.hp = 30.0
	d.active = false
	await c.frames(3)
	var hd: Dictionary = _hit_dict(d, 2.0, 8.0)
	d.take_hit(hd)
	e.on_hit(null, hd)
	var lost_d: float = 30.0 - d.hp
	print("DATA rust armour: a 2.0 hit on armour 8 cost %.3f hp (plain %.3f)" % [lost_d, 2.0 / 8.0])
	if absf(lost_d - 3.0 * 2.0 / 8.0) > 0.01:
		errs.append("armour hit cost %.3f hp, expected %.3f (3x)" % [lost_d, 3.0 * 2.0 / 8.0])

	# the shield bot: one rusted hit on the shield counts three, so two hits take it off (4 needed)
	var s: Robot = st.spawn_robot("shieldbot", st.to_world(Vector3(0, 0, -1.4)))
	s.active = false
	await c.frames(3)
	if "_shield_parts" in s and "_shield_hits" in s and s._shield_parts.size() > 0:
		var plate = s._shield_parts[0]
		var hs: Dictionary = _hit_dict(s, 0.5, 8.0, plate)
		s.take_hit(hs)
		e.on_hit(null, hs)
		var counted: int = int(s._shield_hits)
		print("DATA rust shield: one rusted hit counted %d of %d shield hits" % [counted, int(s.SHIELD_HITS)])
		if counted != 3:
			errs.append("one rusted hit counted %d shield hits, expected 3" % counted)
	else:
		errs.append("the shield bot has no _shield_parts/_shield_hits to test (its script changed?)")

	# a child piece and an enemy bolt are not corroded
	var f: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.5)))
	var g: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.0, 0, -0.5)))
	for r in [f, g]:
		r.hp = 30.0
		r.active = false
	g.is_projectile = true
	await c.frames(3)
	var kid: Projectile = Projectile.new()
	kid.data["child"] = true
	var hf: Dictionary = _hit_dict(f, 1.0, 1.0)
	hf["projectile"] = kid
	e.on_hit(kid, hf)
	e.on_hit(null, _hit_dict(g, 1.0, 1.0))
	if f.has_meta("rust_until"):
		errs.append("a child piece corroded a robot")
	if g.has_meta("rust_until"):
		errs.append("an enemy bolt was corroded")
	kid.free()
	_park(lvl)

	Save.data.infusion = "rust"
	var odd: int = await _odd_weapons(c, lvl, st)
	print("DATA rust pairing: seedbomb/leafrang hurt a scout in %d of 2" % odd)
	if odd < 2:
		errs.append("rust with seedbomb/leafrang hurt scouts in only %d of 2 tries" % odd)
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
