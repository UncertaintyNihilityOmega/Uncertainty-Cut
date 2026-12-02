extends RefCounted
## One throw must damage both of two scouts standing in a line (pierce 1).


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["sunstar", "", ""]
	Save.data.infusion = ""
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	a.active = false
	var hand: Vector3 = lvl.thrower.hand.global_position
	var dir: Vector3 = a.global_position - hand
	dir.y = 0.0
	dir = dir.normalized()
	var b: Robot = st.spawn_robot("scout", a.global_position + dir * 1.3)
	b.active = false
	await c.frames(3)
	var hp_a: float = a.hp
	var hp_b: float = b.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(45)
	var da: float = hp_a - (a.hp if not a.dead else 0.0)
	var db: float = hp_b - (b.hp if not b.dead else 0.0)
	print("DATA sunstar: damage first=%.2f second=%.2f (def %.2f)" % [da, db, Registry.weapons["sunstar"].damage])
	if da <= 0.01:
		errs.append("the first scout took no damage")
	if db <= 0.01:
		errs.append("the second scout in line took no damage: the star did not pierce (first %.2f, second %.2f)" % [da, db])
	errs.append_array(await _storm(c, lvl))
	errs.append_array(await _layers(c, lvl))
	await c.free_level(lvl)
	return errs


## Skill: the 30th star halves the cooldown for 3 s and pierces 3 scouts in a line.
func _storm(c, lvl: Level) -> Array:
	var errs: Array = []
	Save.data.skills = {}
	var w: WeaponDef = Registry.weapons["sunstar"]
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	var hand: Vector3 = lvl.thrower.hand.global_position
	var dir: Vector3 = a.global_position - hand
	dir.y = 0.0
	dir = dir.normalized()
	var line: Array = [a]
	for k in 2:
		line.append(st.spawn_robot("scout", a.global_position + dir * (1.3 * (k + 1))))
	for r in line:
		r.active = false
		r.max_hp = 99.0
		r.hp = 99.0
	await c.frames(3)
	var hp0: Array = []
	for r in line:
		hp0.append(r.hp)
	Skills.put("sunstar", "throws", 29)
	lvl.thrower._next_ok = 0.0
	var shots: Array = lvl.thrower.throw_toward(Projectile.chest(a))
	var cd_storm: float = lvl.thrower._next_ok - TimeCtl.real_now()
	var pierce: int = shots[0].pierce_left if shots.size() > 0 else 0
	var prog: float = w.skill_progress()
	await c.frames(45)
	var hit := 0
	for i in line.size():
		if line[i].hp < hp0[i] - 0.01:
			hit += 1
	# wait for the storm to end, then one normal throw
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3200:
		await c.frames(5)
	var prog_after: float = w.skill_progress()
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	var cd_normal: float = lvl.thrower._next_ok - TimeCtl.real_now()
	var ratio: float = cd_normal / maxf(cd_storm, 0.001)
	print("DATA sunstar skill: storm star pierce %d, hit %d of 3 scouts, cooldown storm %.3f vs normal %.3f (rate x%.2f), ring %.2f in storm / %.2f after" % [pierce, hit, cd_storm, cd_normal, ratio, prog, prog_after])
	if pierce < 3:
		errs.append("a storm star has pierce_left %d (expected 3)" % pierce)
	if hit < 3:
		errs.append("the storm star damaged only %d of 3 scouts in a line" % hit)
	if ratio < 1.8:
		errs.append("the storm gives only %.2fx throws per second (expected 1.8+)" % ratio)
	if prog < 1.0:
		errs.append("the ring is %.2f during the storm (expected 1.0)" % prog)
	if prog_after >= 0.5:
		errs.append("the ring is %.2f after the storm (expected near 0)" % prog_after)
	Save.data.skills = {}
	return errs


func _clear(lvl: Level) -> void:
	Save.data.skills = {}
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	if lvl != null:
		lvl.run_buffs.clear()


func _target(c, lvl: Level, hp: float) -> Robot:
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.5)))
	a.active = false
	a.max_hp = hp
	a.hp = hp
	await c.frames(3)
	return a


## Surge "Halo" (59 hits + 1 -> aura hurts a scout 2 m away) and Mastery "Sunlit" (+10% attack speed, 3 s storm).
func _layers(c, lvl: Level) -> Array:
	var errs: Array = []
	_clear(lvl)
	_park(lvl)
	var w: WeaponDef = Registry.weapons["sunstar"]
	var a: Robot = await _target(c, lvl, 999.0)
	var h0 := Skills.count("sunstar", "hits")
	# a miss is an attack, not a hit
	var t0 := Skills.count("sunstar", "throws")
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	await c.frames(20)
	if Skills.count("sunstar", "throws") != t0 + 1 or Skills.count("sunstar", "hits") != h0:
		errs.append("a miss must add 1 attack and 0 hits (throws %d -> %d, hits %d -> %d)" % [t0, Skills.count("sunstar", "throws"), h0, Skills.count("sunstar", "hits")])
	Skills.put("sunstar", "hits", 58)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(30)
	var early := Skills.has_buff("Halo")
	Skills.put("sunstar", "hits", 59)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(Projectile.chest(a))
	await c.frames(30)
	var halo := Skills.has_buff("Halo")
	var left := Skills.buff_left("Halo")
	var near_mult := 0.0
	for b in Skills.all_buffs():
		if b.name == "Halo":
			near_mult = float(b.mults.get("aura_damage", 0.0))
	if early:
		errs.append("Halo started before the 60th hit")
	if not halo:
		errs.append("the 60th hit did not start Halo (hits %d)" % Skills.count("sunstar", "hits"))
	elif left > 20.0 or left < 15.0 or absf(near_mult - 0.5) > 0.01:
		errs.append("Halo lasts %.1f s with aura_damage %.2f (expected 20 s / 0.5)" % [left, near_mult])
	# the aura hurts a scout 2 m from the player within 1.2 s
	var right: Vector3 = lvl.thrower.facing().cross(Vector3.UP).normalized()
	var st: Station = lvl.current_station()
	var b: Robot = st.spawn_robot("scout", lvl.player.global_position + right * 2.0)
	b.active = false
	b.max_hp = 99.0
	b.hp = 99.0
	await c.frames(3)
	var hb: float = b.hp
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 1300:   # the aura runs on real time
		await c.frames(5)
	var aura: float = hb - b.hp
	if aura < 0.49:
		errs.append("the Halo aura dealt %.2f to a scout 2 m from the player within 1.3 s (expected 0.5+)" % aura)
	# Mastery: 199 + one kill
	Skills.remove_buff("Halo")
	_park(lvl)
	Save.data["kills_total"] = {"sunstar": w.mastery_kills - 1}
	var v: Robot = await _target(c, lvl, 1.0)
	for i in 3:
		lvl.thrower._next_ok = 0.0
		lvl.thrower.throw_toward(Projectile.chest(v))
		await c.frames(30)
		if not is_instance_valid(v) or v.dead:
			break
	var mastered := Skills.has_mastery("sunstar")
	var atk := Skills.mult("attack_speed")
	var perm := Skills.buff_left("Sunlit")
	if not mastered or perm != INF:
		errs.append("Mastery did not give a permanent Sunlit (mastered %s, left %s)" % [mastered, perm])
	if absf(atk - 1.1) > 0.01:
		errs.append("Sunlit attack speed x%.2f (expected 1.1)" % atk)
	# the next storm lasts 3 s
	Save.data.skills = {}
	Skills.put("sunstar", "throws", 29)
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player_eye() + Vector3(0, 30, -5))
	var storm_s: float = (Skills.count("sunstar", "storm_until") - Time.get_ticks_msec()) / 1000.0
	print("DATA sunstar layers: Halo %s (%.1f s, aura %.2f, scout 2 m away lost %.2f), lifetime %d mastered %s attack x%.2f, storm %.2f s" % [halo, left, near_mult, aura, Skills.lifetime_kills("sunstar"), mastered, atk, storm_s])
	if absf(storm_s - 3.0) > 0.2:
		errs.append("the mastered Star Storm lasts %.2f s (expected 3.0)" % storm_s)
	# Sunlit: the Halo is permanent and 4.5 m wide; no sunstar needed (another weapon in hand)
	Save.data.loadout = ["kunai", "", ""]
	_park(lvl)
	var right2: Vector3 = lvl.thrower.facing().cross(Vector3.UP).normalized()
	var near: Robot = st.spawn_robot("scout", lvl.player.global_position + right2 * 4.0)
	var far: Robot = st.spawn_robot("scout", lvl.player.global_position - right2 * 5.2)
	for r in [near, far]:
		r.active = false
		r.set_physics_process(false)
		r.max_hp = 99.0
		r.hp = 99.0
	await c.frames(3)
	var t2 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 2300:
		await c.frames(5)
	var lost_near: float = 99.0 - near.hp
	var lost_far: float = 99.0 - far.hp
	var ring: Node = lvl.shots_root.get_node_or_null("SunHalo")
	print("DATA sunstar Sunlit halo: scout 4 m away lost %.2f in 2.3 s, scout 5.2 m away lost %.2f, ring node %s, Halo buff %s" % [lost_near, lost_far, ring != null, Skills.has_buff("Halo")])
	if lost_near < 0.9:
		errs.append("mastered Halo: a scout 4 m away lost %.2f hp in 2.3 s (expected 1.0)" % lost_near)
	if lost_far > 0.01:
		errs.append("mastered Halo reached a scout 5.2 m away (lost %.2f; radius is 4.5 m)" % lost_far)
	if ring == null:
		errs.append("mastered Halo built no ring node")
	# a Halo kill counts for the weapon in hand (PLAN Part 1 section 5), not for the Sunstar
	var held_id: String = lvl.thrower.weapon().id
	var k_held0 := Skills.count(held_id, "kills")
	var k_star0 := Skills.count("sunstar", "kills")
	near.hp = 0.2
	var t3 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t3 < 1300 and is_instance_valid(near) and not near.dead:
		await c.frames(5)
	var k_held := Skills.count(held_id, "kills") - k_held0
	var k_star := Skills.count("sunstar", "kills") - k_star0
	print("DATA sunstar Sunlit kill: in hand %s, kills %s +%d, sunstar +%d" % [held_id, held_id, k_held, k_star])
	if held_id == "sunstar" or k_held != 1 or k_star != 0:
		errs.append("a Halo kill with %s in hand counted %d for it and %d for the sunstar (expected 1 / 0)" % [held_id, k_held, k_star])
	Save.data.loadout = ["sunstar", "", ""]
	await c.frames(10)
	_clear(lvl)
	return errs
