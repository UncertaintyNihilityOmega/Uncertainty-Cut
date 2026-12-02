extends RefCounted
## Cannon Coconut: a crack slows two scouts and shoves them; the 3rd coconut bounces
## and makes 3 splashes (a plain one only 1).
## Surge "Coconut Milk": the 15th kill gives damage x1.2 for 20 s and the splash then slows x0.4.
## Mastery "Palm Shade": the 200th kill gives +10% miss chance, +10% knockback, +2 bounces for good and Bounce every 2nd coconut
## (a gear saw thrown afterwards has 2 more ricochets).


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


func _kill_with_coconut(c, lvl: Level, st: Station, at: Vector3) -> void:
	var victim: Robot = st.spawn_robot("scout", at)
	victim.active = false
	victim.max_hp = 1.0
	victim.hp = 1.0
	await c.frames(3)
	for i in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(victim))
		await c.frames(70)
		if not is_instance_valid(victim) or victim.dead:
			break


func _alive(r) -> bool:
	return is_instance_valid(r) and not r.dead


## Counts the distinct splash rings that appear while `frames` physics frames pass.
func _count_rings(c, lvl: Level, frames: int) -> int:
	var seen := {}
	for i in frames:
		await c.frames(1)
		for n in lvl.get_tree().get_nodes_in_group("coconut_splash"):
			seen[n.get_instance_id()] = true
	return seen.size()


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["coconut", "", ""]
	Save.data.infusion = ""
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["coconut"]
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	# ---- the trick: one crack slows two scouts that stand 1.5 m either side of the landing
	var spot: Vector3 = st.to_world(Vector3(0, 0, -3.5))
	var bots: Array = []
	for dx in [-1.5, 1.5]:
		var r: Robot = st.spawn_robot("scout", spot + Vector3(dx, 0, 0))
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
		bots.append(r)
	await c.frames(10)
	var slowed := 0
	var peak := 0.0
	var before: Array = [bots[0].global_position, bots[1].global_position]
	for k in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(spot)
		for i in 70:
			await c.frames(1)
			for r in bots:
				if _alive(r) and r.has_status("slow"):
					peak = maxf(peak, Vector2(r.vel.x, r.vel.z).length())
		slowed = 0
		for r in bots:
			if _alive(r) and r.has_status("slow") and absf(float(r.statuses["slow"].get("factor", 1.0)) - w.SLOW_FACTOR) < 0.01:
				slowed += 1
		if slowed == 2:
			break
	var moved := 0.0
	for i in 2:
		moved = maxf(moved, (bots[i].global_position - before[i]).length())
	print("DATA coconut: scouts slowed %d of 2 (factor %.2f for %.0f s), peak shove speed %.1f, moved %.2f m, single-target dps %.2f" % [slowed, w.SLOW_FACTOR, w.SLOW_TIME, peak, moved, w.damage / w.cooldown])
	if slowed < 2:
		errs.append("the crack slowed %d of 2 scouts 1.5 m from the landing" % slowed)
	if moved < 0.2 and peak < 1.0:
		errs.append("the splash did not shove the scouts (moved %.2f m, peak speed %.2f)" % [moved, peak])
	# a 3rd coconut that hits a robot first hops off it and still makes 2 more contacts
	await c.frames(90)
	_park(lvl)
	var tgt: Robot = st.spawn_robot("scout", spot)
	tgt.active = false
	tgt.max_hp = 99.0
	tgt.hp = 99.0
	await c.frames(10)
	Skills.put("coconut", "throws", 2)
	lvl.thrower._next_ok = 0.0
	var hop_hp: float = tgt.hp
	lvl.thrower.throw_toward(Projectile.chest(tgt))
	var hop_rings: int = await _count_rings(c, lvl, 200)
	print("DATA coconut skill on a robot: splashes %d, scout lost %.2f (direct %.2f)" % [hop_rings, hop_hp - (tgt.hp if _alive(tgt) else 0.0), w.damage])
	if hop_rings < 3:
		errs.append("a bouncy coconut that hit a robot made %d splashes (expected 3)" % hop_rings)
	# ---- skill: a plain coconut makes 1 splash, the 3rd makes 3. Flat ground far below the level.
	_park(lvl)
	Save.data.skills = {}
	var slab := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(600, 1, 600)
	cs.shape = bx
	slab.add_child(cs)
	lvl.add_child(slab)
	slab.global_position = Vector3(300, -300.5, 0)
	await c.frames(70)
	var start := Vector3(0, -299.0, 0)
	var rings: Array = []
	var glow := false
	for round in 2:
		Skills.put("coconut", "throws", 1 + round)      # the Skills.add below makes it throw 2 (plain), then 3 (bouncy)
		Skills.add("coconut", "throws")
		var p: Projectile = lvl.thrower.launch(w, start, Vector3(14.0, 7.0, 0.0))
		w.on_skill_throw(lvl.thrower, [p], Vector3.ZERO)
		if round == 1:
			for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
				if (mi as MeshInstance3D).material_overlay != null:
					glow = true
		rings.append(await _count_rings(c, lvl, 240))
	Skills.put("coconut", "throws", 2)
	var prog: float = w.skill_progress()
	print("DATA coconut skill: splashes plain %d, 3rd coconut %d (glow %s), skill progress after 2 throws %.2f" % [rings[0], rings[1], str(glow), prog])
	if rings[0] != 1:
		errs.append("a plain coconut made %d splashes (expected 1)" % rings[0])
	if rings[1] != 3:
		errs.append("the 3rd coconut made %d splashes (expected 3)" % rings[1])
	if not glow:
		errs.append("the 3rd coconut is not purple")
	if prog < 1.0:
		errs.append("skill_progress before the 3rd coconut is %.2f (expected 1.0)" % prog)
	if w.gravity != 12.0 or w.hit_radius != 0.0:
		errs.append("the shared def was changed at runtime")
	slab.queue_free()
	await c.frames(5)

	# ---- Surge: the 15th kill starts Coconut Milk, and the splash slows 60%
	_park(lvl)
	_clear(lvl)
	Skills.put("coconut", "kills", 14)
	var ring14: float = w.skill_progress()
	await _kill_with_coconut(c, lvl, st, st.to_world(Vector3(0, 0, -3.5)))
	var kills_now: int = Skills.count("coconut", "kills")
	var dmg_mult: float = Skills.mult("damage")
	var left_m: float = Skills.buff_left("Coconut Milk")
	await c.frames(40)
	var factor := 1.0
	var milk_dur := 0.0
	var target: Robot = st.spawn_robot("scout", spot)
	target.active = false
	target.max_hp = 99.0
	target.hp = 99.0
	await c.frames(10)
	for k in 3:
		Skills.put("coconut", "throws", 0)      # the next throw is a plain 1st coconut
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(spot)
		for i in 70:
			await c.frames(1)
			if _alive(target) and target.has_status("slow"):
				factor = minf(factor, float(target.statuses["slow"].get("factor", 1.0)))
		if factor < 1.0:
			break
	print("DATA coconut surge: ring at 14 kills %.2f, kills %d, damage x%.2f, buff %.1f s, splash slow factor %.2f (plain %.2f) for %.0f s" % [ring14, kills_now, dmg_mult, left_m, factor, w.SLOW_FACTOR, w.SLOW_TIME])
	if kills_now != 15:
		errs.append("the test kill left %d kills (expected 15)" % kills_now)
	if absf(dmg_mult - 1.2) > 0.01 or left_m > 20.0 or left_m < 15.0:
		errs.append("the 15th kill gave damage x%.2f for %.1f s (expected 1.2 for 20)" % [dmg_mult, left_m])
	if absf(factor - 0.4) > 0.01:
		errs.append("with Coconut Milk the splash slows to x%.2f (expected 0.4)" % factor)
	if is_instance_valid(target):
		target.queue_free()

	# ---- Mastery: the 200th kill gives Palm Shade, and every 2nd coconut bounces
	await c.frames(3)
	_clear(lvl)
	var cyc_before: int = w._cycle()
	Save.data["kills_total"] = {"coconut": w.mastery_kills - 1}
	await _kill_with_coconut(c, lvl, st, st.to_world(Vector3(0, 0, -3.5)))
	var mastered: bool = Skills.has_mastery("coconut")
	var perm: float = Skills.buff_left("Palm Shade")
	var taken: float = Skills.miss_chance(false)
	var taken_p: float = Skills.miss_chance(true)
	var kb_mult: float = Skills.mult("knockback")
	var extra_b: float = Skills.sum("bounces")
	var saw_def: WeaponDef = Registry.weapons["gearsaw"]
	var saw: Projectile = lvl.thrower.launch(saw_def, lvl.player_eye(), lvl.thrower.facing() * 5.0 + Vector3.UP * 12.0)
	var saw_bounces: int = saw.bounces_left if saw != null else -1
	var saw_plain: int = saw_def.bounces
	if saw != null:
		saw.queue_free()
	var cyc_after: int = w._cycle()
	Skills.put("coconut", "throws", 0)
	lvl.thrower._next_ok = 0.0
	var second: Array = lvl.thrower.throw_toward(spot)       # throws 0 -> 1: plain
	var first_bouncy: bool = second.size() > 0 and second[0].data.get("bouncy", false)
	var ring1: float = w.skill_progress()
	await c.frames(70)
	lvl.thrower._next_ok = 0.0
	var shots2: Array = lvl.thrower.throw_toward(spot)       # throws 1 -> 2: bounces
	var second_bouncy: bool = shots2.size() > 0 and shots2[0].data.get("bouncy", false)
	print("DATA coconut mastery: lifetime %d mastered %s, Palm Shade left %s miss %.2f / %.2f, knockback x%.2f, bounces +%d (gear saw %d ricochets, plain %d), cycle %d -> %d, ring after a plain coconut %.2f, 1st bounces %s, 2nd bounces %s" % [Skills.lifetime_kills("coconut"), str(mastered), str(perm), taken, taken_p, kb_mult, int(extra_b), saw_bounces, saw_plain, cyc_before, cyc_after, ring1, str(first_bouncy), str(second_bouncy)])
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Palm Shade (mastered %s, left %s)" % [str(mastered), str(perm)])
	if absf(taken - 0.1) > 0.01 or absf(taken_p - 0.1) > 0.01:
		errs.append("Palm Shade miss chance is %.2f / %.2f (expected 0.1)" % [taken, taken_p])
	if absf(kb_mult - 1.1) > 0.01 or int(extra_b) != 2:
		errs.append("Palm Shade knockback x%.2f, bounces +%d (expected x1.1 and +2)" % [kb_mult, int(extra_b)])
	if saw_plain <= 0 or saw_bounces != saw_plain + 2:
		errs.append("a gear saw thrown after Palm Shade has %d ricochets (expected %d)" % [saw_bounces, saw_plain + 2])
	if cyc_before != 3 or cyc_after != 2 or ring1 < 0.99:
		errs.append("Bounce cycle %d -> %d, ring %.2f (expected 3 -> 2, ring 1.0)" % [cyc_before, cyc_after, ring1])
	if first_bouncy or not second_bouncy:
		errs.append("after Mastery the 1st coconut bounces %s and the 2nd %s (expected false / true)" % [str(first_bouncy), str(second_bouncy)])
	await c.frames(100)
	_clear(lvl)
	await c.free_level(lvl)
	return errs
