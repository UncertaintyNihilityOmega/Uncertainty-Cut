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
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
