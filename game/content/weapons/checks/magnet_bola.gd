extends RefCounted
## Magnet Bola (v0.6, three layers):
##  Rhythm  Polarity - attack 1 blue, 2 red; a blue hit and a red hit on two robots pull them together
##                     and they explode (1.5x damage).
##  Surge   Hollows  - 10 kills: the next attack opens a hollow blue (pulls in), 20 kills: red (pushes
##                     out); 20% damage per second; enemy bolts are not touched; at most 2 hollows.
##  Mastery Magnetic - the buff; one reused hollow on the player (forward blue, backward red); every
##                     100 kills a hollow purple that scraps a 120 hp scout 15 m ahead.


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


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A world point on the slab: fwd m ahead of the player, right m to the side.
func _ahead(lvl: Level, st: Station, fwd: float, right: float) -> Vector3:
	var f: Vector3 = lvl.player_feet()
	var face: Vector3 = lvl.thrower.facing()
	return Vector3(f.x, st.center.y, f.z) + face * fwd + face.cross(Vector3.UP).normalized() * right


func _spawn(st: Station, pos: Vector3, hp := 999.0) -> Robot:
	var r: Robot = st.spawn_robot("scout", pos)
	r.active = false
	r.max_hp = hp
	r.hp = hp
	return r


func _hollows(lvl: Level) -> Array:
	var out: Array = []
	for n in lvl.get_tree().get_nodes_in_group("bola_hollows"):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _free_all(c, lvl: Level) -> void:
	for n in lvl.shots_root.get_children():
		if n is Projectile or str(n.name).begins_with("Bola") or str(n.name).begins_with("Magnet"):
			n.queue_free()
	await c.frames(3)


## Throws `pole`-coloured bolas at a robot (up to 3 tries) until one hits; returns true on a hit.
var _gap := 99.0


func _shoot(c, lvl: Level, r: Robot, pole: String, other: Robot = null) -> bool:
	for k in 3:
		var h0 := Skills.count("magnet_bola", "hits")
		Skills.put("magnet_bola", "throws", 0 if pole == "blue" else 1)
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(r))
		for i in 40:
			await c.frames(1)
			if other != null and _alive(other) and _alive(r):
				_gap = minf(_gap, other.global_position.distance_to(r.global_position))
		if Skills.count("magnet_bola", "hits") > h0:
			return true
	return false


## A real bola kill (a 0.2 hp scout), so the kill counters move by themselves.
func _kill(c, lvl: Level, st: Station, pos: Vector3) -> bool:
	var v := _spawn(st, pos, 99.0)
	v.hp = 0.2
	await c.frames(3)
	for k in 3:
		if not _alive(v):
			return true      # scrapped (or freed) between throws, e.g. by a hollow
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(v))
		await c.frames(40)
		if not _alive(v):
			return true
	return not _alive(v)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["magnet_bola", "", ""]
	Save.data.infusion = ""
	var w: WeaponDef = Registry.weapons["magnet_bola"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_clear(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# a flat slab so long-range tests do not depend on the platform size
	var slab := StaticBody3D.new()
	slab.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(90, 1, 90)
	cs.shape = bx
	slab.add_child(cs)
	lvl.add_child(slab)
	slab.global_position = st.center + Vector3(0, -0.5, 0)
	await c.frames(3)
	var side: Vector3 = lvl.thrower.facing().cross(Vector3.UP).normalized()

	# ---- Rhythm: the colours alternate
	var poles: Array = []
	var tinted := true
	for k in 3:
		lvl.thrower._next_ok = 0.0
		var sh: Array = lvl.thrower.throw_toward(lvl.player_feet() + lvl.thrower.facing() * 12.0)
		poles.append(str(sh[0].data.get("pole", "")))
		for mi in sh[0].visual.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_overlay == null:
				tinted = false
		await c.frames(5)
	if poles != ["blue", "red", "blue"]:
		errs.append("attacks 1-3 were %s (expected blue, red, blue)" % str(poles))
	if not tinted:
		errs.append("a shot is not tinted in its pole colour")
	await c.frames(60)
	await _free_all(c, lvl)
	_clear(lvl)

	# ---- Rhythm: blue on A, red on B 6 m apart: they fly together and explode
	var feet0: Vector3 = lvl.player_feet()
	var face0: Vector3 = lvl.thrower.facing()
	var base := Vector3(feet0.x, st.center.y, feet0.z) + face0 * 8.0
	var pa: Robot = st.spawn_robot("scout", base - side * 3.0)
	var pb: Robot = st.spawn_robot("scout", base + side * 3.0)
	for r in [pa, pb]:
		r.active = false
		r.max_hp = 999.0
		r.hp = 999.0
	await c.frames(3)
	var gap0 := pa.global_position.distance_to(pb.global_position)
	var okA: bool = await _shoot(c, lvl, pa, "blue")
	var marked := str(pa.get_meta("bola_pole", "")) if okA else ""
	var hpa := pa.hp
	var hpb := pb.hp
	var okB: bool = await _shoot(c, lvl, pb, "red", pa)
	for i in 150:
		await c.frames(1)
		if _alive(pa) and _alive(pb):
			_gap = minf(_gap, pa.global_position.distance_to(pb.global_position))
	var min_gap := _gap
	var la := hpa - (pa.hp if _alive(pa) else 0.0)
	var lb := hpb - (pb.hp if _alive(pb) else 0.0)
	var cleared := not _alive(pa) or str(pa.get_meta("bola_pole", "")) == ""
	var want: float = w.BLAST_BASE * w.PAIR_DAMAGE
	if not okA or not okB:
		errs.append("the bola did not hit the polarity test scouts (blue %s, red %s)" % [okA, okB])
	if marked != "blue":
		errs.append("a blue hit left the mark '%s' (expected blue)" % marked)
	if min_gap > 1.5:
		errs.append("the two marked scouts only came within %.2f m (start %.1f m)" % [min_gap, gap0])
	if la < want - 0.1 or lb < want + w.damage - 0.1:
		errs.append("the pair explosion hurt %.2f and %.2f (expected %.2f, and %.2f with the direct hit)" % [la, lb, want, want + w.damage])
	if not cleared:
		errs.append("the marks were not cleared after the pair exploded")
	for r in [pa, pb]:
		if is_instance_valid(r):
			r.queue_free()
	await _free_all(c, lvl)
	_clear(lvl)

	# ---- Surge: kills 9 + one kill -> the next attack is a hollow blue
	Skills.put("magnet_bola", "kills", 9)
	var k1: bool = await _kill(c, lvl, st, _ahead(lvl, st, 7.0, 0.0))
	var charged := Skills.count("magnet_bola", "hollow")
	var ring := w.skill_progress()
	if not k1 or charged != 1 or absf(ring - 1.0) > 0.01:
		errs.append("the 10th kill left hollow=%d, ring %.2f (expected 1 and 1.0)" % [charged, ring])
	await _free_all(c, lvl)
	var tgt := _spawn(st, _ahead(lvl, st, 8.0, 0.0))
	await c.frames(3)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(tgt))
	var hol: Node3D = null
	for i in 90:
		await c.frames(1)
		if _hollows(lvl).size() > 0:
			hol = _hollows(lvl)[0]
			break
	if hol == null:
		errs.append("the charged attack opened no hollow")
	if Skills.count("magnet_bola", "hollow") != 0:
		errs.append("the hollow charge was not used up")
	var blue_in := 0.0
	var blue_loss := 0.0
	var bolt_moved := 0.0
	var bolt_loss := 0.0
	var bx0 := 0.0
	var radius := 0.0
	if hol != null:
		radius = hol.radius
		var cpos: Vector3 = hol.global_position
		var xr := st.spawn_robot("scout", Vector3(cpos.x, st.center.y, cpos.z) + side * 8.0)
		xr.active = false
		xr.max_hp = 999.0
		xr.hp = 999.0
		var bolt := st.spawn_robot("scout", Vector3(cpos.x, st.center.y, cpos.z) - side * 5.0)
		bolt.active = false
		bolt.is_projectile = true
		bolt.max_hp = 999.0
		bolt.hp = 999.0
		await c.frames(3)
		bx0 = _flat(xr.global_position, cpos)
		var bpos := bolt.global_position
		var xhp := xr.hp
		var bhp := bolt.hp
		# 2 s of GAME time: a kill just before starts a hitstop (time_scale 0.06 for 0.045 s real) that ate
		# frames under load (full area run: 0.44 instead of 0.88)
		TimeCtl.reset()
		var gt := 0.0
		while gt < 2.0:
			await c.frames(1)
			gt += lvl.get_physics_process_delta_time()
		blue_in = bx0 - _flat(xr.global_position, cpos)
		blue_loss = xhp - xr.hp
		bolt_moved = bolt.global_position.distance_to(bpos)
		bolt_loss = bhp - bolt.hp
		xr.queue_free()
		bolt.queue_free()
		if blue_in < 3.0:
			errs.append("a scout %.1f m from the hollow blue moved only %.2f m inward in 2 s (expected 3+)" % [bx0, blue_in])
		if blue_loss < 0.6 or blue_loss > 1.4:
			errs.append("hollow blue hurt a scout %.2f in 2 s (expected about %.2f)" % [blue_loss, w.BLAST_BASE * 0.2 * 2.0])
		if bolt_moved > 0.1 or bolt_loss > 0.0:
			errs.append("an enemy projectile inside the hollow moved %.2f m / lost %.2f (expected untouched)" % [bolt_moved, bolt_loss])
		if absf(radius - 10.0) > 0.01:
			errs.append("hollow radius %.1f (expected 10)" % radius)
	tgt.queue_free()
	await _free_all(c, lvl)
	_clear(lvl)

	# ---- Surge: kills 19 + one kill -> hollow red pushes out
	Skills.put("magnet_bola", "kills", 19)
	await _kill(c, lvl, st, _ahead(lvl, st, 7.0, 0.0))
	var red_charge := Skills.count("magnet_bola", "hollow")
	if red_charge != 2:
		errs.append("the 20th kill left hollow=%d (expected 2 = red)" % red_charge)
	await _free_all(c, lvl)
	var tgt2 := _spawn(st, _ahead(lvl, st, 8.0, 0.0))
	await c.frames(3)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(tgt2))
	hol = null
	for i in 90:
		await c.frames(1)
		if _hollows(lvl).size() > 0:
			hol = _hollows(lvl)[0]
			break
	var red_out := 0.0
	if hol == null:
		errs.append("the red attack opened no hollow")
	else:
		var cp2: Vector3 = hol.global_position
		var yr := st.spawn_robot("scout", Vector3(cp2.x, st.center.y, cp2.z) + side * 4.0)
		yr.active = false
		yr.max_hp = 999.0
		yr.hp = 999.0
		await c.frames(180)
		red_out = _flat(yr.global_position, cp2)
		yr.queue_free()
		if red_out < 9.0 or str(hol.kind) != "red":
			errs.append("a scout 4 m from the hollow %s ended %.1f m out (expected red, 9+ m)" % [hol.kind, red_out])
	# at most two hollows at once
	var lvl_h: Array = []
	for i in 3:
		var nh = w._open_hollow(lvl, "blue", lvl.player_feet() + Vector3(0, 1, 0), 1.0)
		lvl_h.append(nh)
	await c.frames(2)
	var alive_h := _hollows(lvl).size()
	if alive_h != 2:
		errs.append("%d hollows alive after opening 3 (expected 2)" % alive_h)
	tgt2.queue_free()
	await _free_all(c, lvl)
	_clear(lvl)

	# ---- Mastery: lifetime kills 199 + one kill
	Save.data["kills_total"] = {"magnet_bola": w.mastery_kills - 1}
	await _kill(c, lvl, st, _ahead(lvl, st, 7.0, 0.0))
	var mastered := Skills.has_mastery("magnet_bola")
	var left := Skills.buff_left("Magnetic")
	if not mastered or left != INF:
		errs.append("Mastery did not give a permanent Magnetic buff (mastered %s, left %s)" % [mastered, left])
	# the hollow on the player: one node, forward blue, backward red, still hidden
	var face: Vector3 = lvl.thrower.facing()
	lvl.player.velocity = face * 5.0
	w.mastery_tick(lvl, 0.016)
	var mh := lvl.shots_root.get_node_or_null("MagneticHollow")
	var fwd_kind := str(mh.kind) if mh != null and mh.enabled else "none"
	lvl.player.velocity = -face * 5.0
	w.mastery_tick(lvl, 0.016)
	var back_kind := str(mh.kind) if mh != null and mh.enabled else "none"
	lvl.player.velocity = Vector3.ZERO
	for i in 30:
		w.mastery_tick(lvl, 0.016)
	var still: bool = mh != null and not mh.enabled
	var count_mh := 0
	for n in lvl.shots_root.get_children():
		if str(n.name).begins_with("MagneticHollow"):
			count_mh += 1
	if fwd_kind != "blue" or back_kind != "red" or not still or count_mh != 1:
		errs.append("Magnetic hollow: forward %s, backward %s, hidden when still %s, %d nodes (expected blue, red, true, 1)" % [fwd_kind, back_kind, still, count_mh])
	# the hollow on the player hurts: walking forward, a scout 3 m ahead loses hp (and the base bola hit is 0.2)
	for n in lvl.get_tree().get_nodes_in_group("bola_hollows"):
		n.queue_free()      # the Surge hollows of the tests above would add their own ticks
	await c.frames(3)
	var aura_t: Robot = _spawn(st, _ahead(lvl, st, 3.0, 0.0), 99.0)
	await c.frames(3)
	var aura_hp0: float = aura_t.hp
	var aura_fell: float = 0.0
	for i in 70:
		lvl.player.velocity = face * 5.0
		w.mastery_tick(lvl, 0.016)
		await c.frames(1)
	var aura_loss: float = aura_hp0 - aura_t.hp
	var aura_exp: float = w.BLAST_BASE * w.HOLLOW_TICK * 2.0     # a tick of BLAST_BASE x 0.1 per 0.5 s, about 2 ticks
	print("DATA magnet_bola aura: scout 3 m ahead lost %.2f in 70 frames walking (about %.2f expected), base damage %.2f" % [aura_loss, aura_exp, w.damage])
	if aura_loss < aura_exp * 0.5:
		errs.append("the Magnetic hollow did not hurt a scout 3 m inside it (lost %.2f, expected about %.2f)" % [aura_loss, aura_exp])
	if absf(w.damage - 0.2) > 0.001:
		errs.append("the bola base damage is %.2f (expected 0.2)" % w.damage)
	if is_instance_valid(aura_t):
		aura_t.queue_free()
	# area_size grows the hollow on the player (6 m -> 12 m with +100%)
	Skills.add_buff("TestSize", 5.0, {"area_size": 2.0}, Color.WHITE)
	lvl.player.velocity = face * 5.0
	w.mastery_tick(lvl, 0.016)
	var mh_radius: float = float(mh.radius)
	Skills.remove_buff("TestSize")
	lvl.player.velocity = Vector3.ZERO
	w.mastery_tick(lvl, 0.016)      # standing still: the hollow hides
	await c.frames(60)              # the player coasts to a stop first (the hollow would add its own ticks)
	if absf(mh_radius - w.MAGNETIC_RADIUS * 2.0) > 0.01:
		errs.append("the Magnetic hollow radius is %.1f with area_size x2 (expected %.1f)" % [mh_radius, w.MAGNETIC_RADIUS * 2.0])
	# a single bola hit deals 0.2 (x2 only on a weak spot)
	await _free_all(c, lvl)
	var one: Robot = _spawn(st, _ahead(lvl, st, 8.0, 0.0), 99.0)
	await c.frames(3)
	var one0: float = one.hp
	var hits0: int = Skills.count("magnet_bola", "hits")
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(one))
		await c.frames(40)
		if Skills.count("magnet_bola", "hits") > hits0:
			break
	var one_loss: float = one0 - one.hp
	print("DATA magnet_bola single hit: lost %.2f (base %.2f), hollow on the player r=%.1f with area_size x2" % [one_loss, w.damage, mh_radius])
	if Skills.count("magnet_bola", "hits") <= hits0 or one_loss < 0.19 or one_loss > 0.41:
		errs.append("a single bola hit dealt %.2f (expected 0.2, 0.4 on a weak spot)" % one_loss)
	if is_instance_valid(one):
		one.queue_free()
	# hollow purple: 100 kills with any weapon
	await _free_all(c, lvl)
	var feet: Vector3 = lvl.player_feet()
	var ahead := Vector3(feet.x, st.center.y, feet.z) + face * 15.0
	var victim: Robot = st.spawn_robot("scout", ahead)
	victim.active = false
	victim.max_hp = 120.0
	victim.hp = 120.0
	await c.frames(3)
	Skills.put("_any", "kills", 100)
	w.on_mastery_kill(victim, "kunai")
	var purple: Node3D = null
	for n in lvl.get_tree().get_nodes_in_group("bola_purple"):
		purple = n
	var purple_made := purple != null
	var scrapped := false
	for i in 120:
		await c.frames(1)
		if not _alive(victim):
			scrapped = true
			break
	if not purple_made:
		errs.append("100 kills did not make a hollow purple")
	if not scrapped:
		errs.append("the hollow purple did not scrap a 120 hp scout 15 m ahead (hp %.1f)" % (victim.hp if _alive(victim) else 0.0))
	# freed after 200 m
	var gone := false
	for i in 500:
		await c.frames(1)
		if purple == null or not is_instance_valid(purple) or purple.is_queued_for_deletion():
			gone = true
			break
	if purple_made and not gone:
		errs.append("the hollow purple was still flying after 500 frames (200 m at 30 m/s is 400)")
	# 99 kills does not fire one
	Skills.put("_any", "kills", 99)
	var dummy := _spawn(st, _ahead(lvl, st, 4.0, 0.0), 99.0)
	await c.frames(2)
	w.on_mastery_kill(dummy, "kunai")
	if lvl.get_tree().get_nodes_in_group("bola_purple").size() > 0:
		errs.append("a hollow purple fired at 99 kills")

	print("DATA magnet_bola skill: poles %s, pair gap %.1f -> %.2f m, pair hurt %.2f / %.2f (expected %.2f), hollow blue r %.0f: scout %.1f m out moved %.2f in, lost %.2f in 2 s, bolt moved %.2f; red ended %.1f m out; hollows after 3 opens %d; Magnetic %s fwd %s back %s nodes %d; purple %s scrapped %s gone %s" % [str(poles), gap0, min_gap, la, lb, want, radius, bx0, blue_in, blue_loss, bolt_moved, red_out, alive_h, str(mastered), fwd_kind, back_kind, count_mh, str(purple_made), str(scrapped), str(gone)])
	await _free_all(c, lvl)
	_clear(lvl)
	await c.free_level(lvl)
	return errs
