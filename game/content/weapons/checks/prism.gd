extends RefCounted
## The prism is a sword: one swing scraps a scout 1.5 m in front, its beams hurt a scout outside the
## arc, it gives a shield heart that takes a hit, and (Rainbow Edge) with a full charge the next swing
## reaches a scout at 3.4 m for double damage and the robots it scraps charge the next one.
## v0.6: the swing is 120 degrees at 2.4 m (a scout 55 degrees off is cut, one at 70 is not); Glint: the
## 10th hit brings back a broken shield heart; Mastery "Spectrum": +15% miss chance, +1 shield heart without the sword, and Rainbow Edge after 4 kills.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _spawn(lvl: Level, st: Station, feet: Vector3, fwd: Vector3, fwd_m: float, right_m: float, hp: float) -> Robot:
	var right: Vector3 = fwd.cross(Vector3.UP)
	var r: Robot = st.spawn_robot("scout", feet + fwd * fwd_m + right * right_m)
	r.active = false
	r.max_hp = maxf(r.max_hp, hp)
	r.hp = hp
	return r


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


func _at_angle(st: Station, feet: Vector3, fwd: Vector3, deg: float, dist: float) -> Robot:
	var r: Robot = st.spawn_robot("scout", feet + fwd.rotated(Vector3.UP, deg_to_rad(deg)) * dist)
	r.active = false
	r.max_hp = 99.0
	r.hp = 99.0
	return r


func _swing(lvl: Level, c) -> void:
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + lvl.thrower.facing() * 5.0)
	await c.frames(6)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["prism", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var w = Registry.weapons["prism"]
	var feet: Vector3 = lvl.player_feet()
	var fwd: Vector3 = lvl.thrower.facing()
	# flat ground under everything we place
	var slab := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	cs.shape = bs
	slab.add_child(cs)
	lvl.add_child(slab)
	slab.global_position = feet + Vector3(0, -0.5, 0)
	# -- the sword: swing kills a scout 1.5 m in front, the beams hurt one outside the arc
	var a: Robot = _spawn(lvl, st, feet, fwd, 1.5, 0.0, 3.0)
	var b: Robot = _spawn(lvl, st, feet, fwd, 1.5, 5.0, 99.0)
	await c.frames(10)
	var nodes0: int = _meshes(lvl)
	var b0: float = b.hp
	await _swing(lvl, c)
	var a_dead: bool = not is_instance_valid(a) or a.dead or a.hp <= 0.0
	var b_loss: float = b0 - b.hp
	var beam: float = w.BEAM_DAMAGE
	await c.frames(20)
	var nodes1: int = _meshes(lvl)
	var shield_max: int = lvl.shield_max
	var hearts0: int = lvl.hearts
	lvl.god = false
	lvl._hurt_cd = 0.0
	lvl.hurt_player(1, null)
	lvl.god = true
	var shield_after: int = lvl.shield
	var hearts_after: int = lvl.hearts
	print("DATA prism: melee %s, swing kills scout at 1.5 m %s, beam loss on the scout outside the arc %.2f (beam %.1f), shield max %d (slot_shield %d, regen %.0f s), hearts %d -> %d after a hit with the shield up (shield now %d), dps melee %.2f, beam extra per cut robot %.1f, level children %d -> %d" % [str(w.melee), str(a_dead), b_loss, beam, shield_max, w.slot_shield, w.shield_regen, hearts0, hearts_after, shield_after, w.damage / w.cooldown, beam * w.BEAM_TARGETS, nodes0, nodes1])
	if not w.melee:
		errs.append("the prism is not a melee item")
	if not a_dead:
		errs.append("a swing did not scrap the scout 1.5 m in front (hp %.2f)" % a.hp)
	if absf(b_loss - beam) > 0.05:
		errs.append("the beam did %.2f to the scout outside the arc (expected %.2f)" % [b_loss, beam])
	if w.slot_shield != 1 or shield_max != 1:
		errs.append("the prism does not give 1 shield heart (slot_shield %d, level shield_max %d)" % [w.slot_shield, shield_max])
	if hearts_after != hearts0 or shield_after != 0:
		errs.append("the shield heart did not take the hit (hearts %d -> %d, shield %d)" % [hearts0, hearts_after, shield_after])
	if nodes1 > nodes0:
		errs.append("beam nodes were left behind (%d -> %d)" % [nodes0, nodes1])

	# -- Rainbow Edge
	var far: Robot = _spawn(lvl, st, feet, fwd, 3.4, 0.0, 5.0)
	await c.frames(10)
	Skills.put("prism", "charge", 0)
	await _swing(lvl, c)
	var plain_loss: float = 5.0 - far.hp
	Skills.put("prism", "charge", 5)
	var prog5: float = w.skill_progress()
	Skills.put("prism", "charge", 6)
	var prog6: float = w.skill_progress()
	var shape: Dictionary = {"reach": w.reach * w.RAINBOW_SCALE, "arc_deg": w.arc_deg * w.RAINBOW_SCALE}
	await _swing(lvl, c)
	var far_dead: bool = not is_instance_valid(far) or far.dead or far.hp <= 0.0
	var charge_after: int = Skills.count("prism", "charge")
	print("DATA prism skill: progress at 5 kills %.2f, at 6 %.2f; plain swing at 3.4 m dealt %.2f; rainbow swing reach %.2f arc %.0f, scout (hp 5) scrapped %s, charge after %d" % [prog5, prog6, plain_loss, shape.reach, shape.arc_deg, str(far_dead), charge_after])
	if prog5 > 0.9 or prog6 < 0.99:
		errs.append("skill_progress is %.2f at 5 kills and %.2f at 6 (expected under 1 and 1.0)" % [prog5, prog6])
	if plain_loss > 0.01:
		errs.append("a plain swing reached the scout at 3.4 m (loss %.2f)" % plain_loss)
	if not far_dead:
		errs.append("the rainbow swing did not scrap the hp 5 scout at 3.4 m (double damage is %.1f)" % (w.damage * 2.0))
	if charge_after < 1:
		errs.append("the robot the rainbow swing scrapped did not count toward the next charge (charge %d)" % charge_after)
	# double damage on a robot that survives
	Skills.put("prism", "charge", 6)
	var tough: Robot = _spawn(lvl, st, feet, fwd, 3.4, 0.0, 99.0)
	await c.frames(10)
	await _swing(lvl, c)
	var rb_loss: float = 99.0 - tough.hp
	print("DATA prism rainbow damage on a robot at 3.4 m: %.2f (plain %.2f)" % [rb_loss, w.damage])
	if rb_loss < w.damage * 1.95:
		errs.append("the rainbow swing dealt %.2f (expected %.2f)" % [rb_loss, w.damage * 2.0])
	# -- the v0.6 swipe: 120 degrees, 2.4 m. A scout 55 degrees off is cut; one at 70 only gets a beam.
	for r in lvl.robots():
		if is_instance_valid(r) and r.global_position.y < 50.0:
			r.queue_free()
	await c.frames(3)
	_clear(lvl)
	var in_arc: Robot = _at_angle(st, feet, fwd, 55.0, 2.3)
	var out_arc: Robot = _at_angle(st, feet, fwd, 70.0, 2.3)
	await c.frames(10)
	await _swing(lvl, c)
	var in_loss: float = 99.0 - in_arc.hp
	var out_loss: float = 99.0 - out_arc.hp
	print("DATA prism swipe: reach %.1f arc %.0f; scout at 55 deg lost %.2f (swing %.1f), scout at 70 deg lost %.2f (a beam is %.1f)" % [w.reach, w.arc_deg, in_loss, w.damage, out_loss, w.BEAM_DAMAGE])
	if absf(w.reach - 2.4) > 0.01 or absf(w.arc_deg - 120.0) > 0.01:
		errs.append("the sword is reach %.2f arc %.0f (expected 2.4 / 120)" % [w.reach, w.arc_deg])
	if in_loss < w.damage - 0.05:
		errs.append("the scout 55 degrees off was not cut (lost %.2f)" % in_loss)
	if out_loss > w.BEAM_DAMAGE + 0.05:
		errs.append("the scout 70 degrees off was cut by the swing (lost %.2f, a beam is %.1f)" % [out_loss, w.BEAM_DAMAGE])
	for r in [in_arc, out_arc]:
		if is_instance_valid(r):
			r.queue_free()

	# -- Rhythm Glint: the 10th hit brings a broken shield heart back at once
	await c.frames(3)
	_clear(lvl)
	lvl.shield = 0
	Skills.put("prism", "hits", 8)
	var g_a: Robot = _at_angle(st, feet, fwd, 0.0, 1.5)
	await c.frames(10)
	await _swing(lvl, c)
	var shield9: int = lvl.shield
	var hits9: int = Skills.count("prism", "hits")
	Skills.put("prism", "hits", 9)
	await c.frames(40)
	lvl._hurt_cd = 0.0
	lvl.shield = 0
	g_a.vel = Vector3.ZERO
	g_a.global_position = feet + fwd * 1.5
	await c.frames(3)
	var shield_t0: float = lvl.shield_t
	await _swing(lvl, c)
	var shield10: int = lvl.shield
	var hits10: int = Skills.count("prism", "hits")
	var t10: float = lvl.shield_t
	print("DATA prism glint: hits %d -> shield %d; hits %d -> shield %d (timer %.1f -> %.1f, regen %.0f s)" % [hits9, shield9, hits10, shield10, shield_t0, t10, w.shield_regen])
	if hits9 != 9 or hits10 != 10:
		errs.append("the swings counted %d and %d hits (expected 9 and 10)" % [hits9, hits10])
	if shield9 != 0:
		errs.append("the 9th hit restored the shield (%d)" % shield9)
	if shield10 != 1:
		errs.append("the 10th hit did not bring the shield back (shield %d)" % shield10)
	if is_instance_valid(g_a):
		g_a.queue_free()

	# -- Mastery: the 200th kill gives Spectrum, and Rainbow Edge needs 4 kills
	await c.frames(3)
	_clear(lvl)
	var need_before: int = w._needed()
	Save.data["kills_total"] = {"prism": w.mastery_kills - 1}
	var victim: Robot = _at_angle(st, feet, fwd, 0.0, 1.5)
	victim.max_hp = 1.0
	victim.hp = 1.0
	await c.frames(10)
	await _swing(lvl, c)
	var mastered: bool = Skills.has_mastery("prism")
	var perm: float = Skills.buff_left("Spectrum")
	var taken: float = Skills.miss_chance(false)
	var taken_p: float = Skills.miss_chance(true)
	var need_after: int = w._needed()
	await c.frames(3)
	var shield_slotted: int = lvl.shield_max
	Save.data.loadout = ["kunai", "", ""]
	await c.frames(3)
	var shield_free: int = lvl.shield_max
	Save.data.loadout = ["prism", "", ""]
	await c.frames(3)
	Skills.put("prism", "charge", 3)
	var ring3: float = w.skill_progress()
	var v2: Robot = _at_angle(st, feet, fwd, 0.0, 1.5)
	v2.max_hp = 1.0
	v2.hp = 1.0
	await c.frames(10)
	await _swing(lvl, c)
	var charge4: int = Skills.count("prism", "charge")
	var ring4: float = w.skill_progress()
	print("DATA prism mastery: lifetime %d mastered %s, Spectrum left %s miss %.2f / %.2f, shield_max %d with the sword slotted and %d with a kunai instead, kills needed %d -> %d, ring at 3 kills %.2f, charge after the 4th kill %d (ring %.2f)" % [Skills.lifetime_kills("prism"), str(mastered), str(perm), taken, taken_p, shield_slotted, shield_free, need_before, need_after, ring3, charge4, ring4])
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Spectrum (mastered %s, left %s)" % [str(mastered), str(perm)])
	if absf(taken - 0.15) > 0.01 or absf(taken_p - 0.15) > 0.01:
		errs.append("Spectrum miss chance is %.2f / %.2f (expected 0.15)" % [taken, taken_p])
	if shield_free < 1 or shield_slotted < shield_free + 1:
		errs.append("Spectrum shield: shield_max %d with a kunai in the slots (expected 1+), %d with the sword slotted (expected one more)" % [shield_free, shield_slotted])
	if need_before != 6 or need_after != 4:
		errs.append("Rainbow Edge needs %d kills before and %d after Mastery (expected 6 and 4)" % [need_before, need_after])
	if charge4 < 4 or ring4 < 0.99:
		errs.append("the 4th kill after Mastery left charge %d, ring %.2f (expected 4, 1.0)" % [charge4, ring4])
	_clear(lvl)
	await c.free_level(lvl)
	return errs


## Mesh nodes hanging straight under the level: the beams are the only ones the prism adds.
func _meshes(lvl: Level) -> int:
	var n := 0
	for ch in lvl.get_children():
		if ch is MeshInstance3D:
			n += 1
	return n
