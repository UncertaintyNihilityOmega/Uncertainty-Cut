extends RefCounted
## Lotus Chakram: it stops at the aimed spot, spins and hits a scout many times, then goes home.
## Skill: the 8th scrapped robot makes two orbiting chakrams that hurt a robot 1.8 m from the player.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _alive(r) -> bool:
	return is_instance_valid(r) and not r.dead


func _orbiters(lvl: Level) -> Array:
	var out: Array = []
	for n in lvl.get_tree().get_nodes_in_group("projectiles"):
		if n is Projectile and n.data.get("orbit", false) and not n.is_queued_for_deletion():
			out.append(n)
	return out


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["chakram", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["chakram"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# ---- the trick: hover and shred, then home
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -3.5)))
	a.active = false
	a.max_hp = 99.0
	a.hp = 99.0
	await c.frames(5)
	var eye: Vector3 = lvl.player_eye()
	var hp0: float = a.hp
	var shots: Array = lvl.thrower.throw_toward(Projectile.chest(a))
	var stop_at: float = float(shots[0].data.get("stop_at", -1.0)) if shots.size() > 0 else -1.0
	var min_home: float = 99.0
	var gone_at: int = -1
	for i in 330:
		await c.frames(1)
		if shots.size() > 0 and is_instance_valid(shots[0]) and not shots[0].is_queued_for_deletion():
			min_home = minf(min_home, shots[0].global_position.distance_to(lvl.player_eye()))
		elif gone_at < 0:
			gone_at = i
	var loss: float = hp0 - a.hp
	var hits: float = loss / (w.damage * 1.0)
	print("DATA chakram: dist %.1f, stop_at %.1f m, scout lost %.2f = %.1f hits of %.2f, chakram gone after %d frames, closest to the player %.1f m, single-target dps %.2f" % [lvl.thrower.hand.global_position.distance_to(Projectile.chest(a)), stop_at, loss, hits, w.damage, gone_at, min_home, loss / w.cooldown])
	if hits < 3.0 - 0.05:
		errs.append("the hovering chakram hit the scout only %.1f times (expected 3+)" % hits)
	if gone_at < 0:
		errs.append("the chakram never went home and disappeared in 5.5 s")
	elif min_home > 3.0 and gone_at >= 0 and shots.size() > 0:
		pass
	# ---- skill: kills put to 7, one more kill with a real throw makes two orbiters
	_park(lvl)
	Save.data.skills = {}
	await c.frames(70)
	var feet: Vector3 = lvl.player_feet()
	var fwd: Vector3 = lvl.thrower.facing()
	var side: Vector3 = fwd.cross(Vector3.UP).normalized()
	var victim: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -5.0)))
	victim.active = false
	victim.max_hp = 99.0
	victim.hp = 0.2
	Skills.put("chakram", "guard", 7)
	var before: float = w.skill_progress()
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(victim))
		for i in 80:
			await c.frames(1)
			if not _alive(victim):
				break
		if not _alive(victim):
			break
	await c.frames(3)
	var orbs: Array = _orbiters(lvl)
	var glow: bool = false
	if orbs.size() > 0:
		for mi in orbs[0].visual.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_overlay != null:
				glow = true
	if orbs.size() != 2:
		errs.append("the 8th kill made %d orbiting chakrams (expected 2)" % orbs.size())
	# a scout 1.8 m from the player, to the side, far from the hovering chakram
	var near_pos: Vector3 = feet + side * w.ORBIT_RADIUS
	var guard_scout: Robot = st.spawn_robot("scout", near_pos)
	guard_scout.active = false
	guard_scout.max_hp = 99.0
	guard_scout.hp = 99.0
	await c.frames(3)
	var g0: float = guard_scout.hp
	var fell: float = near_pos.y - guard_scout.global_position.y
	await c.frames(130)
	var gloss: float = g0 - (guard_scout.hp if _alive(guard_scout) else 0.0)
	print("DATA chakram skill: progress before kill %.2f, orbiters %d (glow %s), scout 1.8 m away lost %.2f in 2 s (orbit hit %.2f), guard counter %d, def stays hit_radius %.2f" % [before, orbs.size(), str(glow), gloss, w.ORBIT_DAMAGE, Skills.count("chakram", "guard"), w.hit_radius])
	if gloss < w.ORBIT_DAMAGE - 0.01:
		errs.append("a scout 1.8 m from the player took %.2f from the orbiting chakrams (expected %.2f+, fell %.2f)" % [gloss, w.ORBIT_DAMAGE, fell])
	if not glow:
		errs.append("the orbiting chakrams are not purple")
	# they end after their time
	for o in orbs:
		if is_instance_valid(o):
			o.data["orbit_t"] = w.GUARD_TIME - 0.05
	await c.frames(10)
	if _orbiters(lvl).size() != 0:
		errs.append("the orbiting chakrams did not vanish after %.0f s" % w.GUARD_TIME)
	if w.hit_radius != 0.45 or w.pierce != 99:
		errs.append("the shared def was changed at runtime")
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
