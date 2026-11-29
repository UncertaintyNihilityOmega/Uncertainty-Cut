extends RefCounted
## Cannon Coconut: a crack slows two scouts and shoves them; the 3rd coconut bounces
## and makes 3 splashes (a plain one only 1).


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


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
	Save.data.skills = {}
	await c.free_level(lvl)
	return errs
