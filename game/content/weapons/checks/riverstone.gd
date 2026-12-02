extends RefCounted
## The stone is thrown at the floor short of two scouts: it must skip along the
## floor (hopping knee high) and still hit a scout on its way.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["riverstone", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var bots: Array = []
	for local in [Vector3(0.0, 0, -2.5), Vector3(-0.1, 0, -4.2)]:
		var a: Robot = st.spawn_robot("scout", st.to_world(local))
		a.active = false
		a.hp = 9.0
		bots.append(a)
	await c.frames(10)
	var hp0: float = 18.0
	lvl.thrower.throw_toward(st.to_world(Vector3(0, 0, -3.0)))
	var floor_hits: int = 0
	var last_left: int = 99
	for i in 120:
		await c.frames(1)
		for n in lvl.get_tree().get_nodes_in_group("projectiles"):
			var left: int = n.bounces_left
			if left < last_left:
				floor_hits += 1
				last_left = left
	var loss: float = hp0
	var hurt: int = 0
	for a in bots:
		var hp: float = a.hp if is_instance_valid(a) and not a.dead else 0.0
		loss -= hp
		if hp < 9.0 - 0.01:
			hurt += 1
	var w: WeaponDef = Registry.weapons["riverstone"]
	print("DATA riverstone: floor skips %d, scouts hurt %d, total loss %.2f of dmg %.2f, dps %.2f" % [floor_hits, hurt, loss, w.damage, w.damage / w.cooldown])
	if floor_hits < 1:
		errs.append("the stone never skipped off the floor")
	if hurt < 1 or loss < w.damage - 0.01:
		errs.append("the skipping stone hit none of the scouts along its path (loss %.2f, expected %.2f)" % [loss, w.damage])
	# ---- skill "Ripple": a skip splashes a ring; the 5th stone skips up to 8 times and glows
	_park(lvl)
	Save.data.skills = {}
	var floor_pt: Vector3 = st.to_world(Vector3(0, 0, -3.0))
	# a dry stone first, to learn where the first skip happens (the throw is deterministic)
	await c.frames(70)
	lvl.thrower._next_ok = 0.0
	var first: Array = lvl.thrower.throw_toward(floor_pt)
	var plain: bool = first.size() > 0 and first[0].bounces_left == w.bounces and not first[0].data.get("long_skip", false)
	var skip_at: Vector3 = floor_pt
	var dry: Projectile = first[0]
	for i in 60:
		await c.frames(1)
		if is_instance_valid(dry) and dry.bounces_left < w.bounces:
			skip_at = dry.global_position
			break
	await c.frames(60)
	var side: Robot = st.spawn_robot("scout", skip_at + Vector3(0.9, 0, 0))
	side.active = false
	side.hp = 9.0
	await c.frames(10)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(floor_pt)
	await c.frames(60)
	var ring_loss: float = 9.0 - (side.hp if is_instance_valid(side) and not side.dead else 0.0)
	print("DATA riverstone skill: ring hurt a scout 0.9 m beside the skip for %.2f (ring dmg %.2f, radius %.1f), 1st stone plain=%s" % [ring_loss, w.RIPPLE_DAMAGE, w.RIPPLE_RADIUS, str(plain)])
	if ring_loss < w.RIPPLE_DAMAGE * 0.9:
		errs.append("the skip ring did not hurt a scout 0.9 m beside the skip point (loss %.2f)" % ring_loss)
	if not plain:
		errs.append("the 1st stone is not a plain stone")
	# the real 5th throw: flagged, 8 skips allowed, purple
	Skills.put("riverstone", "throws", 4)
	var before: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	var fifth: Array = lvl.thrower.throw_toward(floor_pt)
	var real_left: int = fifth[0].bounces_left if fifth.size() > 0 else 0
	var glowing: bool = false
	if fifth.size() > 0:
		for mi in fifth[0].visual.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_overlay != null:
				glowing = true
	# its skips, on a flat floor far below the level (no scenery in the way, room for 8 hops)
	var slab := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(600, 1, 600)
	cs.shape = bx
	slab.add_child(cs)
	lvl.add_child(slab)
	slab.global_position = Vector3(300, -300.5, 0)
	await c.frames(3)
	Skills.put("riverstone", "throws", 5)
	var sp: Projectile = lvl.thrower.launch(w, Vector3(0, -299.7, 0), Vector3(w.speed, -3.0, 0))
	w.on_skill_throw(lvl.thrower, [sp], Vector3.ZERO)
	var start_left: int = sp.bounces_left
	var min_left: int = start_left
	for i in 420:
		await c.frames(1)
		if is_instance_valid(sp):
			min_left = mini(min_left, sp.bounces_left)
	var skips: int = start_left - min_left
	print("DATA riverstone skill: progress before 5th %.2f, 5th stone bounces %d (glow %s), floor skips %d on flat ground (normal %d)" % [before, real_left, str(glowing), skips, w.bounces])
	if before < 1.0:
		errs.append("skill_progress before the 5th stone is %.2f (expected 1.0)" % before)
	if real_left != 8 or not glowing:
		errs.append("the real 5th stone has %d skips and glow %s (expected 8, purple)" % [real_left, str(glowing)])
	if skips < 7:
		errs.append("the 5th stone made %d skips of %d on flat ground (expected 7+ of 8)" % [skips, start_left])
	if Registry.weapons["riverstone"].bounces != 4:
		errs.append("the shared def was changed at runtime")
	slab.queue_free()
	errs.append_array(await _layers(c, lvl, floor_pt))
	await c.free_level(lvl)
	return errs


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


## Surge "Flood" (30th hit: 20 s of 2.4 m slowing skip rings) and Mastery "Stepping Stones".
func _layers(c, lvl: Level, floor_pt: Vector3) -> Array:
	var errs: Array = []
	await c.frames(90)   # stones of the earlier tests land first
	_clear(lvl)
	_park(lvl)
	var w: WeaponDef = Registry.weapons["riverstone"]
	var st: Station = lvl.current_station()
	# a dry stone first, to learn where the first skip happens
	lvl.thrower._next_ok = 0.0
	var dry: Projectile = lvl.thrower.throw_toward(floor_pt)[0]
	var skip_at: Vector3 = floor_pt
	for i in 60:
		await c.frames(1)
		if is_instance_valid(dry) and dry.bounces_left < w.bounces:
			skip_at = dry.global_position
			break
	await c.frames(60)
	# counters: a miss adds an attack and no hit
	Save.data.skills = {}
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 60, 0))
	if Skills.count("riverstone", "throws") != 1 or Skills.count("riverstone", "hits") != 0:
		errs.append("a miss gave throws %d hits %d (expected 1 and 0)" % [Skills.count("riverstone", "throws"), Skills.count("riverstone", "hits")])
	# 29 hits + one real hit = Flood
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -3.0)))
	a.active = false
	a.max_hp = 999.0
	a.hp = 999.0
	await c.frames(5)
	Skills.put("riverstone", "hits", 29)
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(a))
		await c.frames(40)
		if Skills.has_buff("Flood"):
			break
	var flood := Skills.has_buff("Flood")
	var left := Skills.buff_left("Flood")
	if not flood or left > 20.0 or left < 15.0:
		errs.append("the 30th hit did not start a 20 s Flood (on %s, left %.1f, hits %d)" % [str(flood), left, Skills.count("riverstone", "hits")])
	a.set_physics_process(false)
	a.global_position += Vector3(0, 80, 0)
	await c.frames(60)
	# a scout 2 m beside the skip point is slowed and hurt by the 2.4 m ring (a plain ring is 1.2 m)
	var beside: Robot = st.spawn_robot("scout", skip_at + Vector3(2.0, 0, 0))
	beside.active = false
	beside.max_hp = 999.0
	beside.hp = 999.0
	await c.frames(10)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(floor_pt)
	var slowed := false
	for i in 60:
		await c.frames(1)
		if is_instance_valid(beside) and beside.has_status("slow"):
			slowed = true
			break
	await c.frames(10)
	var loss: float = 999.0 - (beside.hp if is_instance_valid(beside) else 0.0)
	print("DATA riverstone layers: Flood %s (%.1f s), scout 2 m beside the skip slowed %s, hurt %.2f, ring %.1f m (plain %.1f)" % [str(flood), left, str(slowed), loss, w.FLOOD_RADIUS, w.RIPPLE_RADIUS])
	if not slowed:
		errs.append("Flood: a scout 2 m beside the skip point was not slowed")
	if loss < w.RIPPLE_DAMAGE * 0.9:
		errs.append("Flood: the 2.4 m ring did not hurt a scout 2 m away (%.2f)" % loss)
	if w.FLOOD_RADIUS > 3.5:
		errs.append("the Flood ring is over 3.5 m")
	# Mastery: 199 lifetime kills + one kill
	Skills.remove_buff("Flood")
	_park(lvl)
	Save.data.skills = {}
	Save.data["kills_total"] = {"riverstone": w.mastery_kills - 1}
	var v: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -3.0)))
	v.active = false
	v.max_hp = 1.0
	v.hp = 1.0
	await c.frames(5)
	for k in 3:
		if not is_instance_valid(v) or v.dead:
			break
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(v))
		await c.frames(40)
	var mastered := Skills.has_mastery("riverstone")
	var perm := Skills.buff_left("Stepping Stones")
	var jump := Skills.mult("jump")
	if not mastered or perm != INF or absf(jump - 1.25) > 0.01:
		errs.append("Mastery: mastered %s, Stepping Stones left %s, jump x%.2f (expected permanent, 1.25)" % [str(mastered), str(perm), jump])
	var skips: Array = []
	for n in [2, 3, 4, 5]:   # the throw that makes the attack count n+1
		Skills.put("riverstone", "throws", n)
		lvl.thrower._next_ok = 0.0
		var sp: Array = lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 60, 0))
		skips.append(sp[0].bounces_left if sp.size() > 0 else -1)
	print("DATA riverstone mastery: mastered %s, jump x%.2f, skips allowed on attacks 3/4/5/6 = %s" % [str(mastered), jump, str(skips)])
	if skips != [w.bounces, 8, w.bounces, w.bounces]:
		errs.append("with Stepping Stones skips on attacks 3/4/5/6 were %s (expected [4, 8, 4, 4])" % str(skips))
	# Stepping Stones: +10% weapon size, and the Flood ring grows with the move-speed stat
	var wsize := Skills.mult("weapon_size")
	var r_plain: float = w.ring_radius(true)
	Skills.add_buff("TestSpeed", 30.0, {"move_speed": 1.3}, Color.WHITE)
	var r_fast: float = w.ring_radius(true)
	var r_nofl: float = w.ring_radius(false)
	var at: Vector3 = st.to_world(Vector3(0, 0, -6.0))
	var dummy := Projectile.new()
	var reach_fast := false
	var reach_plain := false
	for speed in [true, false]:
		if not speed:
			Skills.remove_buff("TestSpeed")
		var sc: Robot = st.spawn_robot("scout", Vector3(at.x + r_plain * 1.15, at.y, at.z))   # between 1.0x and 1.3x of the plain ring
		sc.active = false
		sc.max_hp = 99.0
		sc.hp = 99.0
		sc.set_physics_process(false)
		Skills.add_buff("Flood", 20.0, {}, Color.WHITE)
		w._ripple(dummy, at)
		if speed:
			reach_fast = sc.has_status("slow")
		else:
			reach_plain = sc.has_status("slow")
		Skills.remove_buff("Flood")
		sc.global_position += Vector3(0, 80, 0)
	dummy.free()
	Skills.remove_buff("TestSpeed")
	print("DATA riverstone mastery: weapon_size x%.2f, Flood ring %.2f m plain, %.2f m with +30%% move speed (x%.2f), plain ripple %.2f m, scout at 1.15x slowed: fast %s, plain %s" % [wsize, r_plain, r_fast, r_fast / r_plain, r_nofl, str(reach_fast), str(reach_plain)])
	if absf(wsize - 1.1) > 0.001:
		errs.append("weapon_size x%.2f (expected 1.1)" % wsize)
	if absf(r_fast / r_plain - 1.3) > 0.01 or absf(r_nofl - w.RIPPLE_RADIUS) > 0.001:
		errs.append("Flood ring %.2f m, with +30%% move speed %.2f m (expected x1.3), plain ripple %.2f m" % [r_plain, r_fast, r_nofl])
	if not reach_fast or reach_plain:
		errs.append("a scout at 1.15x the Flood ring: slowed with +30%% move speed %s, without %s (expected true, false)" % [str(reach_fast), str(reach_plain)])
	await c.frames(10)
	_clear(lvl)
	return errs
