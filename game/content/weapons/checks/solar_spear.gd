extends RefCounted
## Solar Spear check (v0.6, 3 layers):
##  trick    - a standing swing does ~0.25x damage, a walking swing ~1x; the swing lunges the player ~2 m;
##             running into a scout (no swing) hurts it and adds 1 hit, again only after 0.35 s.
##  Rhythm   - hits 24 + one hit, then a dash = a sunfire trail node (<= 6 segments) that hurts a scout on it.
##  Surge    - kills 39 + one kill = Solar Wind (move speed 1.3); a scout at 5 m is then hit by a swing.
##  Mastery  - 199 lifetime kills + one kill = Corona; without the spear held, mastery_tick x30 = ONE ghost
##             that hurts a scout in front of the moving player.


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


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["solar_spear", "", ""]
	Save.data.infusion = ""
	var w: WeaponDef = Registry.weapons["solar_spear"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_clear(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var th: Thrower = lvl.thrower
	await c.frames(3)

	# trick: speed damage
	var s1: Robot = _scout(lvl, st, 2.5, 999.0)
	await c.frames(3)
	lvl.player.velocity = Vector3.ZERO
	var t0 := Skills.count(w.id, "throws")
	var h0: Array = th.swing()
	var stand_f := 0.0
	if h0.size() > 0:
		stand_f = float(h0[0].damage) / w.damage
	var swings_added := Skills.count(w.id, "throws") - t0
	s1.global_position = lvl.player_feet() + th.facing() * 2.5
	_walk(lvl, 1.0)
	var h1: Array = th.swing()
	var walk_f := 0.0
	if h1.size() > 0:
		walk_f = float(h1[0].damage) / w.damage
	if h0.is_empty() or h1.is_empty():
		errs.append("a scout 2.5 m ahead was not hit by a swing (standing %d, walking %d hits)" % [h0.size(), h1.size()])
	elif absf(stand_f - 0.25) > 0.05 or absf(walk_f - 1.0) > 0.15:
		errs.append("speed damage wrong: standing x%.2f (expected 0.25), walking x%.2f (expected 1.0)" % [stand_f, walk_f])
	if swings_added != 1:
		errs.append("a swing added %d attacks (expected 1)" % swings_added)
	# the lunge: on_held pushes the player forward for a moment
	lvl.player.velocity = Vector3.ZERO
	th.swing()
	w.on_held(th, 0.016)
	var lunge_v := Vector2(lvl.player.velocity.x, lvl.player.velocity.z).length()
	if lunge_v < 8.0:
		errs.append("a swing did not lunge the player (speed %.1f m/s)" % lunge_v)
	lvl.set_meta("spear_lunge", 0.0)
	lvl.player.velocity = Vector3.ZERO

	# contact hits: running into a scout (no swing)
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
	if stood_hits != 0:
		errs.append("standing still next to a scout added %d hits (contact needs movement)" % stood_hits)
	if run_dmg <= 0.0 or hits_a != 1:
		errs.append("running into a scout dealt %.2f and added %d hits (expected damage and 1 hit)" % [run_dmg, hits_a])
	if hits_b != 1:
		errs.append("a second contact hit landed at once (hits %d, expected 1 until 0.35 s pass)" % hits_b)
	if hits_c != 2:
		errs.append("after 0.5 s the contact hit did not repeat (hits %d, expected 2)" % hits_c)

	# Rhythm: hits 24 + one hit -> Flare; the next dash lays a trail that hurts a scout on it
	_park(lvl)
	var s3: Robot = _scout(lvl, st, 1.8, 999.0)
	await c.frames(3)
	Skills.put(w.id, "hits", 24)
	_walk(lvl, 1.0)
	th.swing()
	var flare := Skills.count(w.id, "flare")
	if flare != 1:
		errs.append("the 25th hit did not charge Flare (flare %d, hits %d)" % [flare, Skills.count(w.id, "hits")])
	var ring := w.skill_progress()
	if ring != 1.0:
		errs.append("the ring is %.2f while Flare is charged (expected 1.0)" % ring)
	_park(lvl)
	lvl.player.velocity = Vector3.ZERO
	lvl.set_meta("spear_lunge", 0.0)
	var fwd: Vector3 = th.facing()
	var s4: Robot = _scout(lvl, st, 2.0, 999.0)
	await c.frames(3)
	var hp4: float = s4.hp
	lvl.player.set("_dash_dir", fwd)
	lvl.player.set("_dash_t", 0.2)
	lvl.player.velocity = Vector3.ZERO
	w.on_held(th, 0.016)
	lvl.player.set("_dash_t", 0.0)
	var trail := lvl.get_node_or_null("SunTrail")
	var segs := 0
	if trail != null:
		segs = trail.segs.size()
	else:
		errs.append("a dash with Flare charged left no sunfire trail")
	if segs > 6:
		errs.append("the sunfire trail has %d segments (max 6)" % segs)
	if Skills.count(w.id, "flare") != 0:
		errs.append("Flare was not spent by the dash")
	await c.frames(72)
	var trail_dmg: float = hp4 - s4.hp
	if trail != null and trail_dmg <= 0.0:
		errs.append("a scout standing on the sunfire trail took no damage in 1.2 s")

	# Surge: kills 39 + one kill -> Solar Wind; reach doubles
	if trail != null and is_instance_valid(trail):
		trail.queue_free()
	_park(lvl)
	lvl.player.velocity = Vector3.ZERO
	var far0: Robot = _scout(lvl, st, 5.0, 999.0)
	await c.frames(3)
	var base_hits: Array = th.swing()
	var far_before := false
	for h in base_hits:
		if h.robot == far0:
			far_before = true
	if far_before:
		errs.append("a scout at 5 m was hit by a normal swing (reach should be 3 m)")
	_park(lvl)
	Skills.put(w.id, "kills", 39)
	var victim: Robot = _scout(lvl, st, 1.5, 0.3)
	await c.frames(3)
	for i in 3:
		lvl.player.velocity = Vector3.ZERO
		th.swing()
		await c.frames(5)
		if not is_instance_valid(victim) or victim.dead:
			break
	var wind := Skills.has_buff("Solar Wind")
	var mov := Skills.mult("move_speed")
	var wleft := Skills.buff_left("Solar Wind")
	if not wind:
		errs.append("the 40th kill did not start Solar Wind (kills %d)" % Skills.count(w.id, "kills"))
	elif absf(mov - 1.3) > 0.01 or wleft > 20.0 or wleft < 15.0:
		errs.append("Solar Wind wrong: move speed %.2f (expected 1.3), %.1f s left (expected 20)" % [mov, wleft])
	_park(lvl)
	lvl.player.velocity = Vector3.ZERO
	var far1: Robot = _scout(lvl, st, 5.0, 999.0)
	await c.frames(3)
	var wind_hits: Array = th.swing()
	var far_after := false
	for h in wind_hits:
		if h.robot == far1:
			far_after = true
	if not far_after:
		errs.append("with Solar Wind a scout at 5 m was not hit by a swing (reach should double)")

	# Mastery: 199 lifetime kills + one kill -> Corona; the ghost works without the spear
	Skills.remove_buff("Solar Wind")
	Save.data["kills_total"] = {"solar_spear": w.mastery_kills - 1}
	_park(lvl)
	var v2: Robot = _scout(lvl, st, 1.5, 0.3)
	await c.frames(3)
	for i in 3:
		lvl.player.velocity = Vector3.ZERO
		th.swing()
		await c.frames(5)
		if not is_instance_valid(v2) or v2.dead:
			break
	var mastered := Skills.has_mastery(w.id)
	var perm := Skills.buff_left("Corona")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Corona (mastered %s, left %s)" % [mastered, perm])
	Save.data.loadout = ["kunai", "", ""]
	await c.frames(3)
	_park(lvl)
	lvl.player.velocity = Vector3.ZERO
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

	print("DATA solar_spear skill: standing x%.2f walking x%.2f, lunge %.1f m/s, run-into dmg %.2f hits %d/%d/%d, flare %d trail %d segments dmg %.2f, Solar Wind %s move %.2f left %.1f far hit %s, Corona %s ghosts %d dmg %.2f" % [stand_f, walk_f, lunge_v, run_dmg, hits_a, hits_b, hits_c, flare, segs, trail_dmg, wind, mov, wleft, far_after, mastered, ghosts, ghost_dmg])
	_clear(lvl)
	await c.free_level(lvl)
	return errs
