extends RefCounted
## The leafrang flies out, turns, and comes back to the player; a scout on the
## way out is hit; nothing is left flying after the lifetime.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["leafrang", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -0.3)))
	a.active = false
	await c.frames(3)
	var hp0: float = a.hp
	var hand: Vector3 = lvl.thrower.hand.global_position
	var aim: Vector3 = Projectile.chest(a)
	var thrown: Array = lvl.thrower.throw_toward(aim)
	var p: Projectile = thrown[0]
	var out_max := 0.0
	var min_eye := INF
	var last_eye := INF
	var frames_alive := 0
	var rem_after := false
	for i in 270:
		await c.frames(1)
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			frames_alive += 1
			var eye: Vector3 = lvl.player_eye()
			out_max = maxf(out_max, p.global_position.distance_to(p.origin))
			if p.age > 0.3:
				last_eye = p.global_position.distance_to(eye)
				min_eye = minf(min_eye, last_eye)
		elif frames_alive > 0 and not rem_after:
			rem_after = true
			break
	var dealt: float = hp0 - (a.hp if is_instance_valid(a) and not a.dead else 0.0)
	print("DATA leafrang: target %.1f m away, out_max=%.1f m, closest to eye=%.2f m, freed_after=%.2f s, dealt=%.2f" % [hand.distance_to(aim), out_max, min_eye, frames_alive / 60.0, dealt])
	if out_max < 8.0:
		errs.append("the leafrang only flew %.1f m out (expected 10+)" % out_max)
	if min_eye > 2.0:
		errs.append("the leafrang never came back near the player (closest %.1f m)" % min_eye)
	if not rem_after:
		errs.append("the leafrang is still flying after 4.5 s")
	if dealt < 1.0:
		errs.append("the scout on the outward path took %.2f damage (expected about the leafrang damage)" % dealt)
	await c.frames(10)
	if is_instance_valid(p) and not p.is_queued_for_deletion():
		errs.append("the leafrang projectile still exists after the check")
	for deg in [-20.0, 0.0, 25.0]:
		lvl.thrower._next_ok = 0.0
		var e := await _mirror(c, lvl, deg)
		if e != "":
			errs.append(e)
	errs.append_array(await _dance(c, lvl))
	errs.append_array(await _layers(c, lvl))
	await c.free_level(lvl)
	return errs


## Removes every leafrang still in the air.
func _clear_air(c, lvl: Level) -> void:
	for p in lvl.get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(p):
			p.queue_free()
	await c.frames(3)


## Angles (degrees, left of facing positive) of the flat directions of the shots.
func _angles(lvl: Level, shots: Array) -> Array:
	var fwd: Vector3 = lvl.thrower.facing()
	var out: Array = []
	for p in shots:
		var v := Vector3(p.vel.x, 0.0, p.vel.z).normalized()
		out.append(rad_to_deg(fwd.signed_angle_to(v, Vector3.UP)))
	out.sort()
	return out


## Skill: 3rd throw = 3 blades 60 deg apart, 6th = 6 all round, 12th = a spinning line that hits a side scout.
func _dance(c, lvl: Level) -> Array:
	var errs: Array = []
	Save.data.skills = {}
	_park(lvl)
	var w: WeaponDef = Registry.weapons["leafrang"]
	await _clear_air(c, lvl)
	# 3rd throw
	Skills.put("leafrang", "throws", 2)
	var prog: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + lvl.thrower.facing() * 10.0)
	var shots3: Array = []
	for p in lvl.get_tree().get_nodes_in_group("projectiles"):
		if p.def == w:
			shots3.append(p)
	var ang3: Array = _angles(lvl, shots3)
	var ok3: bool = ang3.size() == 3
	if ok3:
		for i in 2:
			var d: float = ang3[i + 1] - ang3[i]
			if d < 55.0 or d > 65.0:
				ok3 = false
	if not ok3:
		errs.append("the 3rd leafrang made %d blades at angles %s (expected 3, 55-65 deg apart)" % [shots3.size(), str(ang3)])
	await _clear_air(c, lvl)
	# 6th throw
	Skills.put("leafrang", "throws", 5)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + lvl.thrower.facing() * 10.0)
	var shots6: Array = []
	for p in lvl.get_tree().get_nodes_in_group("projectiles"):
		if p.def == w:
			shots6.append(p)
	var ang6: Array = _angles(lvl, shots6)
	var ok6: bool = ang6.size() == 6
	if ok6:
		for i in 5:
			var d: float = ang6[i + 1] - ang6[i]
			if d < 55.0 or d > 65.0:
				ok6 = false
	if not ok6:
		errs.append("the 6th leafrang made %d blades at angles %s (expected 6, 60 deg apart)" % [shots6.size(), str(ang6)])
	await _clear_air(c, lvl)
	# 12th throw: the spinning line hits a scout standing 2 m to the side of the player
	var fwd: Vector3 = lvl.thrower.facing()
	var right := fwd.cross(Vector3.UP).normalized()
	var spot: Vector3 = lvl.player.global_position + right * 2.0
	var st: Station = lvl.current_station()
	var side: Robot = st.spawn_robot("scout", spot)
	side.active = false
	side.max_hp = 99.0
	side.hp = 99.0
	await c.frames(3)
	var hp0: float = side.hp
	Skills.put("leafrang", "throws", 11)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + fwd * 10.0)
	var blades: Array = []
	for p in lvl.get_tree().get_nodes_in_group("projectiles"):
		if p.def == w:
			blades.append(p)
	var spinning := 0
	for p in blades:
		if p.data.get("spin", false):
			spinning += 1
	var closest := INF
	var farthest := 0.0
	var per_turn: Array = [0.0, 0.0, 0.0]
	var prev_hp: float = side.hp
	var side_far := 0.0
	for i in 80:
		await c.frames(1)
		if is_instance_valid(side) and not side.dead:
			per_turn[clampi(int(i / 60.0 * 3.0 / 1.2 * 1.0), 0, 2)] += prev_hp - side.hp
			prev_hp = side.hp
			side_far = maxf(side_far, Vector2(side.global_position.x - spot.x, side.global_position.z - spot.z).length())
		for p in blades:
			if is_instance_valid(p) and not p.is_queued_for_deletion():
				var d: float = Vector2(p.global_position.x - lvl.player.global_position.x, p.global_position.z - lvl.player.global_position.z).length()
				closest = minf(closest, d)
				farthest = maxf(farthest, d)
	var dealt: float = hp0 - side.hp
	var left := 0
	for p in blades:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			left += 1
	print("DATA leafrang skill: ring before 3rd %.2f, 3 blades at %s, 6 blades at %s, 12th: %d spinning blades, within %.1f..%.1f m of the player, side scout took %.2f, %d blades left after 1.2 s, damage per turn %s, scout pushed %.2f m from its spot" % [prog, str(ang3), str(ang6), spinning, closest, farthest, dealt, left, str(per_turn), side_far])
	if spinning != 6:
		errs.append("the 12th leafrang made %d spinning blades (expected 6)" % spinning)
	if closest > 2.5:
		errs.append("the spinning blades never came within 2.5 m of the player (closest %.1f m)" % closest)
	if dealt < w.damage - 0.01:
		errs.append("the spinning line did not hit the scout standing 2 m to the side (damage %.2f)" % dealt)
	if left > 0:
		errs.append("%d spinning blades are still flying after the spin" % left)
	if prog < 0.99:
		errs.append("the ring is %.2f before the 3rd throw (expected 1.0)" % prog)
	var path: PackedVector3Array = w.aim_path(lvl.thrower.hand.global_position, lvl.player_eye() + fwd * 10.0, w.speed)
	if path.size() < 20 or path[path.size() - 1].distance_to(lvl.player_eye()) > 0.5:
		errs.append("aim_path does not draw the loop home (%d points)" % path.size())
	await _clear_air(c, lvl)
	Save.data.skills = {}
	return errs


## Throws deg degrees right (+) or left (-) of where the camera looks and measures the side
## it comes home from: it must be the mirrored angle.
func _mirror(c, lvl: Level, deg: float) -> String:
	var cam: Camera3D = lvl.cam
	var fwd := -cam.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var dir := fwd.rotated(Vector3.UP, -deg_to_rad(deg))
	var hand: Vector3 = lvl.thrower.hand.global_position
	Skills.put("leafrang", "throws", 0)   # keep the skill's 3rd-throw fan out of the mirror test
	var p: Projectile = lvl.thrower.throw_toward(hand + dir * 12.0 + Vector3.UP * 0.2)[0]
	var came_from := NAN
	for i in 300:
		await c.frames(1)
		if not is_instance_valid(p) or p.is_queued_for_deletion():
			break
		var eye: Vector3 = lvl.player_eye()
		var rel := p.global_position - eye
		rel.y = 0.0
		if p.data.get("back", false) and rel.length() < 4.0 and rel.length() > 1.5:
			came_from = rad_to_deg(fwd.signed_angle_to(rel.normalized(), Vector3.UP))
	await c.frames(5)
	print("DATA leafrang mirror: thrown %+.0f deg right, came home from %+.1f deg right" % [deg, -came_from])
	if is_nan(came_from):
		return "leafrang thrown %+.0f deg never came home" % deg
	# came_from is measured counter-clockwise (to the left); a throw deg right must come home deg left
	if absf(came_from - deg) > 9.0:
		return "leafrang thrown %.0f deg right came home from %.1f deg right (expected %.0f)" % [deg, -came_from, -deg]
	return ""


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


## Does the 12th-attack spinning line and returns how many turns one of its blades makes round the player.
func _turns(c, lvl: Level) -> float:
	await _clear_air(c, lvl)
	var w: WeaponDef = Registry.weapons["leafrang"]
	Skills.put("leafrang", "throws", 11)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + lvl.thrower.facing() * 10.0)
	var blade: Projectile = null
	for p in lvl.get_tree().get_nodes_in_group("projectiles"):
		if p.def == w and p.data.get("spin", false):
			blade = p
			break
	if blade == null:
		return 0.0
	var centre: Vector3 = lvl.player_eye()
	var prev := atan2(blade.global_position.z - centre.z, blade.global_position.x - centre.x)
	var total := 0.0
	for i in 100:
		await c.frames(1)
		if not is_instance_valid(blade) or blade.is_queued_for_deletion():
			break
		var a := atan2(blade.global_position.z - centre.z, blade.global_position.x - centre.x)
		total += absf(wrapf(a - prev, -PI, PI))
		prev = a
	return total / TAU


## Surge "Tailwind" (30th hit: x1.2 move speed and projectile speed, the next leafrang leaves faster)
## and Mastery "Evergreen" (+10% move speed for good; the 12th-attack line spins 5 times).
func _layers(c, lvl: Level) -> Array:
	var errs: Array = []
	_clear(lvl)
	_park(lvl)
	await _clear_air(c, lvl)
	var w: WeaponDef = Registry.weapons["leafrang"]
	var a: Robot = await _target(c, lvl, 999.0)
	var aim: Vector3 = Projectile.chest(a)
	# baseline launch speed and a miss (attack, no hit)
	var t0 := Skills.count("leafrang", "throws")
	lvl.thrower._next_ok = 0.0
	var base: float = lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))[0].vel.length()
	if Skills.count("leafrang", "throws") != t0 + 1:
		errs.append("a throw did not add 1 attack")
	await _clear_air(c, lvl)
	if Skills.count("leafrang", "hits") != 0:
		errs.append("a miss counted as a hit (hits %d)" % Skills.count("leafrang", "hits"))
	# Surge: 29 hits + one hit
	Skills.put("leafrang", "hits", 29)
	Skills.put("leafrang", "throws", 0)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(aim)
	for i in 40:
		await c.frames(1)
		if Skills.has_buff("Tailwind"):
			break
	var tail := Skills.has_buff("Tailwind")
	var mv := Skills.mult("move_speed")
	var ps := Skills.mult("projectile_speed")
	var left := Skills.buff_left("Tailwind")
	if not tail:
		errs.append("the 30th hit did not start Tailwind (hits %d)" % Skills.count("leafrang", "hits"))
	elif absf(mv - 1.2) > 0.01 or absf(ps - 1.2) > 0.01 or left > 20.0 or left < 15.0:
		errs.append("Tailwind mults wrong: move %.2f projectile %.2f for %.1f s (expected 1.2 / 1.2 / 20)" % [mv, ps, left])
	await _clear_air(c, lvl)
	Skills.put("leafrang", "throws", 0)
	lvl.thrower._next_ok = 0.0
	var fast: float = lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))[0].vel.length()
	await _clear_air(c, lvl)
	if fast < base * 1.18:
		errs.append("with Tailwind a leafrang leaves the hand at %.1f m/s, normal %.1f (expected 1.18x+)" % [fast, base])
	Skills.remove_buff("Tailwind")
	# the 12th line without mastery turns 3 times
	var turns3: float = await _turns(c, lvl)
	if turns3 < 2.6 or turns3 > 3.4:
		errs.append("the 12th-attack line turned %.2f times (expected 3)" % turns3)
	# Mastery: 199 + one kill
	await _clear_air(c, lvl)
	Save.data.skills = {}
	Save.data["kills_total"] = {"leafrang": w.mastery_kills - 1}
	var v: Robot = await _target(c, lvl, 1.0)
	for i in 3:
		lvl.thrower._next_ok = 0.0
		Skills.put("leafrang", "throws", 0)
		lvl.thrower.throw_toward(Projectile.chest(v))
		await c.frames(50)
		if not is_instance_valid(v) or v.dead:
			break
	var mastered := Skills.has_mastery("leafrang")
	var perm := Skills.buff_left("Evergreen")
	Skills.remove_buff("Tailwind")
	var mv2 := Skills.mult("move_speed")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Evergreen (mastered %s, left %s)" % [mastered, perm])
	if absf(mv2 - 1.1) > 0.01:
		errs.append("Evergreen move speed x%.2f (expected 1.1)" % mv2)
	var wsize := Skills.mult("weapon_size")
	if wsize < 1.1 - 0.001:
		errs.append("Evergreen weapon size x%.2f (expected 1.1)" % wsize)
	lvl.thrower._next_ok = 0.0
	var big: Array = lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	var psize: float = big[0].size_mult if big.size() > 0 else 0.0
	print("DATA leafrang Evergreen: weapon size x%.2f, thrown leafrang size x%.2f" % [wsize, psize])
	if psize < 1.09:
		errs.append("the mastered leafrang is not bigger (size x%.2f, expected 1.1)" % psize)
	var turns5: float = await _turns(c, lvl)
	print("DATA leafrang layers: Tailwind %s (move %.2f proj %.2f, %.1f s), launch speed %.1f -> %.1f (x%.2f), 12th line turns %.2f -> %.2f after mastery, Evergreen move x%.2f" % [tail, mv, ps, left, base, fast, fast / base, turns3, turns5, mv2])
	if turns5 < 4.5 or turns5 > 5.4:
		errs.append("the mastered 12th-attack line turned %.2f times (expected 5)" % turns5)
	await _clear_air(c, lvl)
	_clear(lvl)
	return errs
