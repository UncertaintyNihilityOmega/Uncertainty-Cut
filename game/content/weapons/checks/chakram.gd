extends RefCounted
## Lotus Chakram (v0.6, three layers):
##  trick   - it stops at the aimed spot, spins and hits a scout many times, then goes home.
##  Rhythm  - Lotus Guard: the 8th kill makes exactly 2 orbiters (20 s) that hurt a robot 1.8 m away.
##  Surge   - Lotus Ring: the 24th kill makes 6 more (30 s), the farthest 5.4 m from the player.
##  Mastery - Lotus: the 200th lifetime kill gives the buff (projectile speed 1.2, jump 2.0); ONE
##            flower follows the player (P20: 12 m across, alpha 0.45); a robot scrapped on it explodes
##            (6 m, 1.2x damage; one 4.5 m from the flower centre counts, and so does its blast);
##            circles last 2x.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


func _alive(r) -> bool:
	return is_instance_valid(r) and not r.dead


func _orbiters(lvl: Level, kind := "") -> Array:
	var out: Array = []
	for n in lvl.get_tree().get_nodes_in_group("projectiles"):
		if n is Projectile and n.data.get("orbit", false) and not n.is_queued_for_deletion():
			if kind == "" or n.data.get("kind", "") == kind:
				out.append(n)
	return out


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## One real chakram kill: a 0.2 hp scout where the chakram stops.
func _kill(c, lvl: Level, st: Station, at: Vector3) -> bool:
	var v: Robot = st.spawn_robot("scout", at)
	v.active = false
	v.max_hp = 99.0
	v.hp = 0.2
	await c.frames(3)
	for k in 3:
		if not _alive(v):
			return true      # the bigger lotus blast may scrap it first
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(v))
		for i in 80:
			await c.frames(1)
			if not _alive(v):
				return true
	return not _alive(v)


func _free_orbiters(c, lvl: Level) -> void:
	for o in _orbiters(lvl):
		o.queue_free()
	await c.frames(3)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["chakram", "", ""]
	Save.data.infusion = ""
	var w: WeaponDef = Registry.weapons["chakram"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_clear(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()

	# ---- the trick: hover and shred, then home
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -3.5)))
	a.active = false
	a.max_hp = 99.0
	a.hp = 99.0
	await c.frames(5)
	var hp0: float = a.hp
	var shots: Array = lvl.thrower.throw_toward(Projectile.chest(a))
	var gone_at := -1
	var min_home := 99.0
	for i in 330:
		await c.frames(1)
		if shots.size() > 0 and is_instance_valid(shots[0]) and not shots[0].is_queued_for_deletion():
			min_home = minf(min_home, shots[0].global_position.distance_to(lvl.player_eye()))
		elif gone_at < 0:
			gone_at = i
	var loss: float = hp0 - a.hp
	var hits: float = loss / w.damage
	print("DATA chakram: scout lost %.2f = %.1f hits of %.2f, chakram gone after %d frames, closest to the player %.1f m, single-target dps %.2f" % [loss, hits, w.damage, gone_at, min_home, loss / w.cooldown])
	if hits < 2.95:
		errs.append("the hovering chakram hit the scout only %.1f times (expected 3+)" % hits)
	if gone_at < 0:
		errs.append("the chakram never went home and disappeared in 5.5 s")
	if w.hit_radius != 0.45 or w.pierce != 99:
		errs.append("the shared def was changed at runtime")
	a.queue_free()
	await c.frames(2)
	_clear(lvl)

	# ---- Rhythm: Lotus Guard (kills 7 -> 8)
	await c.frames(60)
	var feet: Vector3 = lvl.player_feet()
	var side: Vector3 = lvl.thrower.facing().cross(Vector3.UP).normalized()
	Skills.put("chakram", "kills", 7)
	var killed: bool = await _kill(c, lvl, st, st.to_world(Vector3(0, 0, -4.5)))
	await c.frames(3)
	var guards := _orbiters(lvl, "guard")
	var gdist := 0.0
	var glen := 0.0
	for o in guards:
		gdist = maxf(gdist, absf(_flat(o.global_position, lvl.player_feet()) - w.ORBIT_RADIUS))
		glen = float(o.data["orbit_len"]) - float(o.data["orbit_t"])
	if not killed:
		errs.append("the guard test could not scrap its scout")
	if guards.size() != 2 or _orbiters(lvl, "ring").size() != 0:
		errs.append("the 8th kill made %d guard and %d ring orbiters (expected 2 and 0)" % [guards.size(), _orbiters(lvl, "ring").size()])
	if guards.size() > 0 and (glen < 19.0 or glen > 20.01):
		errs.append("a Lotus Guard lasts %.1f s (expected 20)" % glen)
	if guards.size() > 0 and gdist > 0.3:
		errs.append("guard chakrams are %.2f m off the 1.8 m circle" % gdist)
	# a scout 1.8 m from the player takes the orbit's hits
	var near_pos: Vector3 = feet + side * w.ORBIT_RADIUS
	var gs: Robot = st.spawn_robot("scout", near_pos)
	gs.active = false
	gs.max_hp = 99.0
	gs.hp = 99.0
	await c.frames(3)
	var g0: float = gs.hp
	await c.frames(130)
	var gloss: float = g0 - (gs.hp if _alive(gs) else 0.0)
	if gloss < w.ORBIT_DAMAGE - 0.01:
		errs.append("a scout 1.8 m from the player took %.2f from the orbiting chakrams (expected %.2f+)" % [gloss, w.ORBIT_DAMAGE])
	if is_instance_valid(gs):
		gs.queue_free()

	# ---- Surge: Lotus Ring (kills 23 -> 24: ring + the guard is renewed)
	Skills.put("chakram", "kills", 23)
	await _kill(c, lvl, st, st.to_world(Vector3(0, 0, -4.5)))
	await c.frames(3)
	var ring := _orbiters(lvl, "ring")
	var all := _orbiters(lvl)
	var far := 0.0
	var near_min := 99.0
	var radii := {}
	for o in ring:
		var d := _flat(o.global_position, lvl.player_feet())
		far = maxf(far, d)
		near_min = minf(near_min, d)
		radii[snappedf(o.data["rad"], 0.1)] = true
	var rlen := 0.0
	if ring.size() > 0:
		rlen = float(ring[0].data["orbit_len"]) - float(ring[0].data["orbit_t"])
	var red_glow := false
	if ring.size() > 0:
		for mi in ring[0].visual.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_overlay != null:
				red_glow = true
	if ring.size() != 6:
		errs.append("the 24th kill made %d ring chakrams (expected 6)" % ring.size())
	if all.size() != 8:
		errs.append("%d orbiters after the 24th kill (expected 2 guard + 6 ring = 8)" % all.size())
	if ring.size() == 6 and (absf(far - 5.4) > 0.4 or absf(near_min - 1.8) > 0.4 or radii.size() != 3):
		errs.append("ring radii wrong: nearest %.2f farthest %.2f, %d distinct (expected 1.8 / 3.6 / 5.4)" % [near_min, far, radii.size()])
	if ring.size() > 0 and (rlen < 29.0 or rlen > 30.01):
		errs.append("a Lotus Ring lasts %.1f s (expected 30)" % rlen)
	if not red_glow:
		errs.append("the ring chakrams are not glowing")
	if absf(w.skill_progress()) > 0.01:
		errs.append("ring progress %.2f right after the 24th kill (expected 0)" % w.skill_progress())

	# ---- Mastery: Lotus (lifetime kills 199 -> 200)
	await _free_orbiters(c, lvl)
	_clear(lvl)
	Save.data["kills_total"] = {"chakram": w.mastery_kills - 1}
	await _kill(c, lvl, st, st.to_world(Vector3(0, 0, -4.5)))
	var mastered := Skills.has_mastery("chakram")
	var spd := Skills.mult("projectile_speed")
	var jmp := Skills.mult("jump")
	var left := Skills.buff_left("Lotus")
	if not mastered or left != INF:
		errs.append("Mastery did not give a permanent Lotus buff (mastered %s, left %s)" % [mastered, left])
	if absf(spd - 1.2) > 0.01 or absf(jmp - 2.0) > 0.01:
		errs.append("Lotus mults wrong: projectile speed %.2f jump %.2f (expected 1.2 / 2.0)" % [spd, jmp])
	# the flower: one node, however often it ticks, flat under the player
	for i in 30:
		w.mastery_tick(lvl, 0.016)
	var flowers := 0
	var flower: Node3D = null
	for n in lvl.shots_root.get_children():
		if str(n.name).begins_with("LotusFlower"):
			flowers += 1
			flower = n
	var parts := 0
	var fy := 99.0
	if flower != null:
		parts = flower.get_child_count()
		fy = flower.global_position.y - lvl.player_feet().y
	if flowers != 1:
		errs.append("%d lotus flowers exist after 30 ticks (expected 1)" % flowers)
	if flower != null and (parts > 10 or fy < 0.0 or fy > 0.2):
		errs.append("flower has %d parts (max 10) and sits %.2f m above the feet (expected ~0.05)" % [parts, fy])

	# a robot scrapped on the flower explodes; one outside it does not
	await _free_orbiters(c, lvl)
	var vx: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -3.5)))
	var wx: Robot = st.spawn_robot("scout", st.to_world(Vector3(2, 0, -3.5)))
	var vo: Robot = st.spawn_robot("scout", st.to_world(Vector3(-6, 0, -3.5)))
	var wo: Robot = st.spawn_robot("scout", st.to_world(Vector3(-8, 0, -3.5)))
	for r in [vx, wx, vo, wo]:
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
	await c.frames(3)
	var vxp := vx.global_position
	var gap := vxp.distance_to(wx.global_position)
	var w0 := wx.hp
	var wo0 := wo.hp
	w.mastery_tick(lvl, 0.016)
	flower = lvl.shots_root.get_node_or_null("LotusFlower")
	if flower != null:
		flower.global_position = vxp
	vx.take_hit({"pos": vx.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.UP, "damage": 999.0,
		"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": vx, "projectile": null, "killed": false, "sharp": false, "weapon": "kunai"})
	await c.frames(2)
	var boom := w0 - wx.hp
	if flower != null:
		flower.global_position = vxp + Vector3(0, 0, -30)   # nowhere near the second pair
	vo.take_hit({"pos": vo.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.UP, "damage": 999.0,
		"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": vo, "projectile": null, "killed": false, "sharp": false, "weapon": "kunai"})
	await c.frames(2)
	var nothing := wo0 - wo.hp
	if absf(boom - w.damage * w.LOTUS_BOOM_DAMAGE) > 0.05:
		errs.append("a scout %.1f m from a robot scrapped on the flower lost %.2f (expected %.2f)" % [gap, boom, w.damage * w.LOTUS_BOOM_DAMAGE])
	if nothing > 0.001:
		errs.append("a robot scrapped OFF the flower still exploded (%.2f damage)" % nothing)

	# P20: the flower is 2x (6 m radius), see-through (alpha 0.45); a kill 4.5 m from its centre explodes and the
	# blast reaches a scout 4.5 m from the victim (both are outside the old 3 m)
	w.mastery_tick(lvl, 0.016)
	flower = lvl.shots_root.get_node_or_null("LotusFlower")
	var f_scale: float = flower.scale.x if flower != null else 0.0
	var f_alpha: float = 0.0
	if flower != null:
		for ch in flower.get_children():
			if ch is MeshInstance3D and ch.material_override != null:
				f_alpha = maxf(f_alpha, (ch.material_override as StandardMaterial3D).albedo_color.a)
	var big_v: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -3.5)))
	var big_w: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -8.0)))
	for r in [big_v, big_w]:
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
		r.set_physics_process(false)
	await c.frames(3)
	var big_gap: float = big_v.global_position.distance_to(big_w.global_position)
	var big_hp0: float = big_w.hp
	var centre: Vector3 = big_v.global_position + Vector3(4.5, 0.0, 0.0)
	flower = lvl.shots_root.get_node_or_null("LotusFlower")
	if flower != null:
		flower.global_position = centre
	big_v.take_hit({"pos": big_v.global_position + Vector3.UP, "dir": Vector3.FORWARD, "normal": Vector3.UP, "damage": 999.0,
		"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": big_v, "projectile": null, "killed": false, "sharp": false, "weapon": "kunai"})
	await c.frames(2)
	var big_boom: float = big_hp0 - big_w.hp
	print("DATA chakram lotus: flower scale %.2f (radius %.1f m), alpha %.2f, a kill 4.5 m from the centre blasts a scout %.1f m away for %.2f (expected %.2f)" % [f_scale, w.LOTUS_RADIUS, f_alpha, big_gap, big_boom, w.damage * w.LOTUS_BOOM_DAMAGE])
	if absf(f_scale - w.LOTUS_RADIUS / w.LOTUS_BASE_RADIUS) > 0.01:
		errs.append("the flower scale is %.2f (expected %.2f: 2x the old size)" % [f_scale, w.LOTUS_RADIUS / w.LOTUS_BASE_RADIUS])
	if f_alpha < 0.3 or f_alpha > 0.6:
		errs.append("the flower alpha is %.2f (expected about 0.45)" % f_alpha)
	if absf(big_boom - w.damage * w.LOTUS_BOOM_DAMAGE) > 0.05:
		errs.append("a robot scrapped 4.5 m from the flower centre made a blast that hurt a scout %.1f m away for %.2f (expected %.2f)" % [big_gap, big_boom, w.damage * w.LOTUS_BOOM_DAMAGE])
	for r in [big_v, big_w]:
		if is_instance_valid(r):
			r.queue_free()

	# circles last twice as long with the Mastery
	Skills.put("chakram", "kills", 7)
	await _kill(c, lvl, st, st.to_world(Vector3(0, 0, -4.5)))
	await c.frames(3)
	var mg := _orbiters(lvl, "guard")
	var mlen := 0.0
	if mg.size() > 0:
		mlen = float(mg[0].data["orbit_len"])
	if mg.size() != 2 or absf(mlen - w.GUARD_TIME * 2.0) > 0.1:
		errs.append("mastered Guard: %d orbiters lasting %.1f s (expected 2 for %.0f s)" % [mg.size(), mlen, w.GUARD_TIME * 2.0])

	print("DATA chakram skill: guard orbiters %d (%.1f s left, %.2f m off circle, scout 1.8 m away lost %.2f), ring %d (%.1f s, nearest %.2f farthest %.2f, %d radii), total %d; Lotus mastered %s speed %.2f jump %.2f, flowers %d (%d parts, y %.2f), boom on a scout %.1f m away %.2f (expected %.2f), off-flower %.2f, mastered Guard %.0f s" % [guards.size(), glen, gdist, gloss, ring.size(), rlen, near_min, far, radii.size(), all.size(), str(mastered), spd, jmp, flowers, parts, fy, gap, boom, w.damage * w.LOTUS_BOOM_DAMAGE, nothing, mlen])
	await _free_orbiters(c, lvl)
	_clear(lvl)
	await c.free_level(lvl)
	return errs
