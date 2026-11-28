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
		var e := await _mirror(c, lvl, deg)
		if e != "":
			errs.append(e)
	await c.free_level(lvl)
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
