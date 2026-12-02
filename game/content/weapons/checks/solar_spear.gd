extends RefCounted
## Solar Spear check (v0.6, 3 layers + the dash on click):
##  trick    - a click DASHES the player (>= 2.5 m, no swing: a scout beside the line is untouched, 1 attack),
##             walking into a scout pricks it (x1), standing does nothing; a dash through a scout hurts it and
##             the dash-every-cooldown dps stays inside the melee range of BRIEF (0.8-1.6x the kunai).
##  Rhythm   - hits 24 + one hit, then a click dash = a sunfire trail node (<= 6 segments) that hurts a scout on it;
##             its life follows the splash_duration key.
##  Surge    - kills 39 + one kill (a dash through a scout) = Solar Wind (move speed 1.3); contact reach doubles.
##  Mastery  - 199 lifetime kills + one kill = Corona; +1 shield, a click dash >= 5 m (2x), and without the spear
##             held mastery_tick x30 = ONE ghost that hurts a scout; its kill counts for the weapon in hand.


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


## A scout `dist` m ahead of the player along the facing, on the floor.
func _scout(lvl: Level, st: Station, dist: float, hp: float, side := 0.0) -> Robot:
	var fwd: Vector3 = lvl.thrower.facing()
	var pos: Vector3 = lvl.player_feet() + fwd * dist + fwd.cross(Vector3.UP) * side
	var r: Robot = st.spawn_robot("scout", pos)
	r.active = false
	r.max_hp = hp
	r.hp = hp
	return r


func _walk(lvl: Level, factor: float) -> void:
	var fwd: Vector3 = lvl.thrower.facing()
	lvl.player.velocity = fwd * PlayerBody.WALK * factor


## Puts the player back where it started, standing, not dashing.
func _home(lvl: Level, pos: Vector3) -> void:
	lvl.player.global_position = pos
	lvl.player.velocity = Vector3.ZERO
	lvl.player.set("_dash_t", 0.0)
	lvl.set_meta("spear_dashing", false)


## One click with the spear toward the floor 8 m ahead, then `frames` physics frames with on_held each frame.
## Returns the largest distance the player got from where it stood.
func _click(c, lvl: Level, w: WeaponDef, frames: int) -> float:
	var th: Thrower = lvl.thrower
	var start: Vector3 = lvl.player.global_position
	th._next_ok = 0.0
	th.throw_toward(lvl.player_feet() + th.facing() * 8.0)
	var far := 0.0
	for i in frames:
		await c.frames(1)
		w.on_held(th, 0.0167)
		far = maxf(far, lvl.player.global_position.distance_to(start))
	return far


func _trails(lvl: Level) -> Array:
	var out: Array = []
	for ch in lvl.get_children():
		if str(ch.name).begins_with("SunTrail") and not ch.is_queued_for_deletion():
			out.append(ch)
	return out


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["solar_spear", "", ""]
	Save.data.infusion = ""
	var w: WeaponDef = Registry.weapons["solar_spear"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	lvl.player.autopilot = false      # the player body runs its own physics: a click dash really moves it
	_clear(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var th: Thrower = lvl.thrower
	await c.frames(3)
	var home: Vector3 = lvl.player.global_position

	# trick: a click dashes (no swing). A scout beside the line is not touched, one attack is counted.
	var side_s: Robot = _scout(lvl, st, 1.0, 999.0, 2.0)
	await c.frames(3)
	var t0 := Skills.count(w.id, "throws")
	var dash_far: float = await _click(c, lvl, w, 14)
	var dashed_attacks := Skills.count(w.id, "throws") - t0
	var side_hurt: bool = side_s.hp < 999.0
	var swing_hits := Skills.count(w.id, "hits")
	if dash_far < 2.5:
		errs.append("a click moved the player only %.1f m (expected >= 2.5)" % dash_far)
	if dashed_attacks != 1:
		errs.append("a click added %d attacks (expected 1)" % dashed_attacks)
	if side_hurt or swing_hits != 0:
		errs.append("a click swung: the scout beside the line lost hp (%s), hits %d" % [str(side_hurt), swing_hits])
	_home(lvl, home)

	# contact pricks: walking into a scout (no click)
	_park(lvl)
	var s2: Robot = _scout(lvl, st, 1.8, 999.0)
	await c.frames(3)
	Skills.put(w.id, "hits", 0)
	lvl.set_meta("spear_scan", 0.0)
	lvl.player.velocity = Vector3.ZERO
	w.on_held(th, 0.1)
	var stood_hits := Skills.count(w.id, "hits")
	_walk(lvl, 1.0)
	var hp_a: float = s2.hp
	w.on_held(th, 0.1)
	var run_dmg: float = hp_a - s2.hp
	var hits_a := Skills.count(w.id, "hits")
	_walk(lvl, 1.0)
	w.on_held(th, 0.1)
	var hits_b := Skills.count(w.id, "hits")
	await c.frames(30)
	_walk(lvl, 1.0)
	w.on_held(th, 0.1)
	var hits_c := Skills.count(w.id, "hits")
	var walk_expect: float = w.damage * 1.0 * w.CONTACT_SHARE
	if stood_hits != 0:
		errs.append("standing still next to a scout added %d hits (contact needs movement)" % stood_hits)
	if run_dmg <= 0.0 or hits_a != 1:
		errs.append("running into a scout dealt %.2f and added %d hits (expected damage and 1 hit)" % [run_dmg, hits_a])
	elif absf(run_dmg - walk_expect) > 0.1:
		errs.append("a walking prick dealt %.2f (expected %.2f = damage x1 x 35%%)" % [run_dmg, walk_expect])
	if hits_b != 1:
		errs.append("a second contact hit landed at once (hits %d, expected 1 until 0.35 s pass)" % hits_b)
	if hits_c != 2:
		errs.append("after 0.5 s the contact hit did not repeat (hits %d, expected 2)" % hits_c)

	# dash through a scout every cooldown: the dps on one robot (BRIEF: 0.8-1.6x the kunai 1.5 / 0.26)
	var cycles := 4
	var dash_dmg := 0.0
	var first_prick := 0.0
	for k in cycles:
		_home(lvl, home)
		_park(lvl)
		var ds: Robot = _scout(lvl, st, 1.8, 999.0)
		await c.frames(3)
		lvl.set_meta("spear_scan", 0.0)
		await _click(c, lvl, w, 27)
		var got: float = 999.0 - ds.hp
		dash_dmg += got
		if k == 0:
			first_prick = got
	var dash_dps: float = dash_dmg / (cycles * w.cooldown)
	var kunai_dps: float = Registry.weapons["kunai"].damage / Registry.weapons["kunai"].cooldown
	_home(lvl, home)
	if first_prick <= 0.0:
		errs.append("a dash through a scout did not hurt it")
	if dash_dps < kunai_dps * 0.8 or dash_dps > kunai_dps * 1.6:
		errs.append("dash-every-cooldown dps %.2f is outside 0.8-1.6x the kunai (%.2f)" % [dash_dps, kunai_dps])

	# Rhythm: hits 24 + one contact hit -> Flare; the next click dash lays a trail that hurts a scout on it
	_park(lvl)
	var s3: Robot = _scout(lvl, st, 1.8, 999.0)
	await c.frames(3)
	Skills.put(w.id, "hits", 24)
	lvl.set_meta("spear_scan", 0.0)
	_walk(lvl, 1.0)
	w.on_held(th, 0.1)
	var flare := Skills.count(w.id, "flare")
	if flare != 1:
		errs.append("the 25th hit did not charge Flare (flare %d, hits %d)" % [flare, Skills.count(w.id, "hits")])
	var ring := w.skill_progress()
	if ring != 1.0:
		errs.append("the ring is %.2f while Flare is charged (expected 1.0)" % ring)
	_home(lvl, home)
	_park(lvl)
	await c.frames(3)
	await _click(c, lvl, w, 14)
	var trails := _trails(lvl)
	var segs := 0
	var life1 := 0.0
	var trail: Node = null
	if trails.size() > 0:
		trail = trails[0]
		segs = trail.segs.size()
		life1 = trail.life
	else:
		errs.append("a click dash with Flare charged left no sunfire trail")
	if segs > 6 or (trail != null and segs < 1):
		errs.append("the sunfire trail has %d segments (expected 1-6)" % segs)
	if Skills.count(w.id, "flare") != 0:
		errs.append("Flare was not spent by the dash")
	var trail_dmg := 0.0
	if trail != null and segs > 2:
		lvl.player.velocity = Vector3.ZERO
		var on_fire: Robot = st.spawn_robot("scout", trail.segs[2]["pos"])
		on_fire.active = false
		on_fire.max_hp = 999.0
		on_fire.hp = 999.0
		await c.frames(72)
		trail_dmg = 999.0 - on_fire.hp
		if trail_dmg <= 0.0:
			errs.append("a scout standing on the sunfire trail took no damage in 1.2 s")
	# the trail life follows splash_duration
	for t in _trails(lvl):
		t.queue_free()
	await c.frames(2)
	_home(lvl, home)
	Skills.put(w.id, "flare", 1)
	Skills.add_buff("TestDuration", 30.0, {"splash_duration": 1.5}, Color.WHITE)
	await _click(c, lvl, w, 14)
	var trails2 := _trails(lvl)
	var life2 := 0.0
	if trails2.size() > 0:
		life2 = trails2[0].life
	Skills.remove_buff("TestDuration")
	if absf(life2 - w.TRAIL_LIFE * 1.5) > 0.01:
		errs.append("the trail lives %.1f s with splash_duration x1.5 (expected %.1f)" % [life2, w.TRAIL_LIFE * 1.5])
	for t in _trails(lvl):
		t.queue_free()
	await c.frames(2)

	# Surge: kills 39 + one kill (a dash through a weak scout) -> Solar Wind; contact reach doubles
	_home(lvl, home)
	_park(lvl)
	Skills.put(w.id, "kills", 39)
	var victim: Robot = _scout(lvl, st, 1.8, 0.3)
	await c.frames(3)
	lvl.set_meta("spear_scan", 0.0)
	await _click(c, lvl, w, 8)
	var wind := Skills.has_buff("Solar Wind")
	var mov := Skills.mult("move_speed")
	var wleft := Skills.buff_left("Solar Wind")
	if not wind:
		errs.append("the 40th kill did not start Solar Wind (kills %d)" % Skills.count(w.id, "kills"))
	elif absf(mov - 1.3) > 0.01 or wleft > 20.0 or wleft < 15.0:
		errs.append("Solar Wind wrong: move speed %.2f (expected 1.3), %.1f s left (expected 20)" % [mov, wleft])
	_home(lvl, home)
	_park(lvl)
	var far1: Robot = _scout(lvl, st, 5.0, 999.0)
	await c.frames(3)
	lvl.set_meta("spear_scan", 0.0)
	_walk(lvl, 1.0)
	w.on_held(th, 0.1)
	var far_after: bool = far1.hp < 999.0
	if not far_after:
		errs.append("with Solar Wind a scout at 5 m was not pricked by a walking player (reach should double)")
	Skills.remove_buff("Solar Wind")
	_home(lvl, home)
	_park(lvl)
	var far0: Robot = _scout(lvl, st, 5.0, 999.0)
	await c.frames(3)
	lvl.set_meta("spear_scan", 0.0)
	_walk(lvl, 1.0)
	w.on_held(th, 0.1)
	if far0.hp < 999.0:
		errs.append("without Solar Wind a scout at 5 m was pricked (reach should be 3 m)")

	# Mastery: 199 lifetime kills + one kill -> Corona: +1 shield, 2x dash, the ghost works without the spear
	_home(lvl, home)
	_park(lvl)
	Save.data["kills_total"] = {"solar_spear": w.mastery_kills - 1}
	var v2: Robot = _scout(lvl, st, 1.8, 0.3)
	await c.frames(3)
	lvl.set_meta("spear_scan", 0.0)
	await _click(c, lvl, w, 8)
	var mastered := Skills.has_mastery(w.id)
	var perm := Skills.buff_left("Corona")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Corona (mastered %s, left %s)" % [mastered, perm])
	Skills.tick(lvl, 0.016)
	var shield_max := lvl.shield_max
	if shield_max < 1:
		errs.append("mastered, lvl.shield_max is %d (expected >= 1)" % shield_max)
	_home(lvl, home)
	_park(lvl)
	await c.frames(3)
	var far_m: float = await _click(c, lvl, w, 14)
	if far_m < 5.0:
		errs.append("a mastered click dash moved the player only %.1f m (expected >= 5)" % far_m)
	if far_m < dash_far * 1.6:
		errs.append("the mastered dash (%.1f m) is not about 2x the plain one (%.1f m)" % [far_m, dash_far])
	_home(lvl, home)
	Save.data.loadout = ["kunai", "", ""]
	await c.frames(3)
	_park(lvl)
	var s5: Robot = _scout(lvl, st, 1.6, 999.0)
	await c.frames(3)
	var hp5: float = s5.hp
	for i in 30:
		_walk(lvl, 1.0)
		w.mastery_tick(lvl, 0.0167)
	var ghosts := 0
	var ghost_visible := false
	for ch in lvl.get_children():
		if str(ch.name).begins_with("SpearGhost"):
			ghosts += 1
			ghost_visible = (ch as Node3D).visible
	var ghost_dmg: float = hp5 - s5.hp
	if ghosts != 1 or not ghost_visible:
		errs.append("mastery_tick x30 left %d ghost nodes (visible %s), expected 1 visible" % [ghosts, ghost_visible])
	if ghost_dmg <= 0.0:
		errs.append("the ghost spear did not hurt a scout in front of the moving player")
	# a ghost kill counts for the weapon in hand (the kunai), not for the spear
	_park(lvl)
	var s6: Robot = _scout(lvl, st, 1.6, 0.3)
	await c.frames(3)
	var spear_kills0 := Skills.count(w.id, "kills")
	var kunai_kills0 := Skills.count("kunai", "kills")
	for i in 30:
		_walk(lvl, 1.0)
		w.mastery_tick(lvl, 0.0167)
		if not is_instance_valid(s6) or s6.dead:
			break
	await c.frames(3)
	var spear_kills := Skills.count(w.id, "kills") - spear_kills0
	var kunai_kills := Skills.count("kunai", "kills") - kunai_kills0
	if kunai_kills != 1 or spear_kills != 0:
		errs.append("a ghost kill with the kunai in hand counted kunai %d / spear %d (expected 1 / 0)" % [kunai_kills, spear_kills])

	print("DATA solar_spear skill: click dash %.1f m (%d attack, side scout hurt %s), walking prick %.2f hits %d/%d/%d, dash prick %.2f, dash-every-%.2fs dps %.2f (%.2fx kunai %.2f), flare %d trail %d segments life %.1f/%.1f dmg %.2f, Solar Wind %s move %.2f left %.1f far hit %s, Corona %s shield %d mastered dash %.1f m ghosts %d dmg %.2f ghost kills kunai %d spear %d" % [dash_far, dashed_attacks, str(side_hurt), run_dmg, hits_a, hits_b, hits_c, first_prick, w.cooldown, dash_dps, dash_dps / kunai_dps, kunai_dps, flare, segs, life1, life2, trail_dmg, wind, mov, wleft, far_after, mastered, shield_max, far_m, ghosts, ghost_dmg, kunai_kills, spear_kills])
	_clear(lvl)
	await c.free_level(lvl)
	return errs
