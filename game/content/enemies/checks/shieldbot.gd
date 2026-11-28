extends RefCounted


func _area(r: Robot, want_weak: bool, min_armor: float, only_part := "") -> Area3D:
	for p in r.parts:
		if only_part != "" and p.name != only_part:
			continue
		for a in p.get_children():
			if a is Area3D and bool(a.get_meta("weakspot", false)) == want_weak and float(a.get_meta("armor", 1.0)) >= min_armor:
				return a
	return null


func _hit(r: Robot, a: Area3D, dmg: float) -> float:
	var h := {"damage": dmg, "weakspot": a.get_meta("weakspot", false), "armor": a.get_meta("armor", 1.0),
		"dir": Vector3.FORWARD, "pos": r.global_position + Vector3.UP, "knockback": 0.0,
		"part": a.get_meta("part"), "robot": r, "projectile": null, "killed": false}
	r.take_hit(h)
	return float(h.get("dealt", 0.0))


func run(c) -> Array:
	var errs: Array = []
	var lvl: Level = c.make_level(7, {"biome": "verdant", "encounter": "wave", "enemy": "shieldbot"})
	var r: Robot = lvl.gen.stations[0].robots[0]
	await c.arrive(lvl)
	await c.frames(30)
	var shield := _area(r, false, 7.5)
	var body := _area(r, false, 1.0, "Torso")
	var weak := _area(r, true, 1.0)
	if shield == null or body == null or weak == null:
		errs.append("shieldbot needs an armor>=8 shield part, a plain Torso part and a weak spot")
		await c.free_level(lvl)
		return errs
	var shield_part: Node3D = shield.get_meta("part")
	# the shield is in front: nearer the player than the torso
	var to_player: Vector3 = lvl.player_feet() - r.global_position
	to_player.y = 0.0
	var front: Vector3 = shield_part.global_position - (body.get_meta("part") as Node3D).global_position
	front.y = 0.0
	var toward := front.dot(to_player.normalized())
	if toward < 0.2:
		errs.append("the shield is not between the player and the torso (%.2f m toward player)" % toward)
	# the weak spot sits above the shield
	var wy: float = (weak.get_meta("part") as Node3D).global_position.y
	if wy < shield_part.global_position.y + 0.5:
		errs.append("the weak spot (y %.2f) is not above the shield centre" % wy)
	# real kunai throw at chest height: the shield soaks it
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var dmg: float = Registry.weapons["kunai"].damage
	var parts_before := r.parts.size()
	for o in lvl.robots():
		o.active = false
	var hp0 := r.hp
	lvl.thrower.throw_toward(c.aim_point(r))
	await c.frames(30)
	var thrown_loss := hp0 - r.hp
	if thrown_loss > 0.5:
		errs.append("a straight kunai throw at the chest cost %.2f hp (shield should soak it)" % thrown_loss)
	# direct hits: 3 shield hits do almost nothing, the 4th knocks it off
	var d_shield := 0.0
	while int(r.get("_shield_hits")) < 3:
		d_shield = _hit(r, shield, dmg)
	var total3 := hp0 - r.hp
	if total3 >= 1.5:
		errs.append("3 kunai hits on the shield dealt %.2f total (want < 1.5)" % total3)
	if not r.get("_shield_on"):
		errs.append("the shield came off after only 3 hits")
	var n_before := r.parts.size()
	_hit(r, shield, dmg)
	if r.get("_shield_on"):
		errs.append("the shield did not come off after 4 hits")
	var n_after := r.parts.size()
	if n_after >= n_before:
		errs.append("shield parts still count as robot parts after the knock-off (%d -> %d)" % [n_before, n_after])
	if lvl.scrap_root.get_child_count() == 0:
		errs.append("the knocked-off shield left no scrap behind")
	if is_instance_valid(shield) and not shield.is_queued_for_deletion():
		errs.append("the shield's hit area survives the knock-off")
	if r.dead:
		errs.append("shieldbot died from shield hits alone (hp %.1f)" % r.hp)
		await c.free_level(lvl)
		return errs
	# afterwards the plain body takes full damage and it is quicker
	var d_body := _hit(r, body, dmg)
	if absf(d_body - dmg) > 0.01:
		errs.append("after the shield is gone a torso hit dealt %.2f (want %.2f)" % [d_body, dmg])
	if r.speed <= 1.3:
		errs.append("shieldbot did not speed up after losing its shield (%.2f)" % r.speed)
	if c.report.has("shieldbot"):
		c.report["shieldbot"]["shield_hit"] = snappedf(d_shield, 0.01)
		c.report["shieldbot"]["shield_3hits"] = snappedf(total3, 0.01)
		c.report["shieldbot"]["torso_hit"] = snappedf(d_body, 0.01)
		c.report["shieldbot"]["throw_loss"] = snappedf(thrown_loss, 0.01)
		c.report["shieldbot"]["parts"] = parts_before
	await c.free_level(lvl)
	return errs
