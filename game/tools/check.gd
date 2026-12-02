extends Node
## Headless checker. Run through engine/check.mjs (or the area kit):
##   godot --headless --fixed-fps 60 --audio-driver Dummy --path game res://tools/check.tscn -- [--area a] [--unit id] [--quick]
## Prints "FAIL <id>: <why>" for errors, "NOTE <id>: <what>" for review items,
## then "RESULT errors=N notes=M". Exit code 1 when any error.
## Every unit gets the generic tests of its kind, plus content/<area>/checks/<id>.gd
## if that file exists (a script with `func run(c) -> Array` of error strings;
## it may await; c is this checker, see the helper functions below).

const AREAS := {"weapons": ["weapon", "element"], "enemies": ["enemy"], "worlds": ["biome", "encounter"]}
const GOLD := {"weapons": "kunai", "enemies": "scout", "worlds": "verdant"}

var errors := 0
var notes := 0
var area := ""
var unit := ""
var quick := false
var report := {}   # id -> measured numbers, printed as DATA lines


func _ready() -> void:
	Save.disabled = true
	Save.data = Save.defaults()
	Save.data.best = 9999
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--area" and i + 1 < a.size():
			area = a[i + 1]
		elif a[i] == "--unit" and i + 1 < a.size():
			unit = a[i + 1]
		elif a[i] == "--quick":
			quick = true
	await get_tree().process_frame
	# tests run on default settings, whatever the player chose (e.g. Creative Mode flying)
	Settings.disabled = true
	Settings.values = Settings.DEFAULTS.duplicate()
	await _run()
	for id in report:
		print("DATA %s %s" % [id, JSON.stringify(report[id])])
	print("RESULT errors=%d notes=%d" % [errors, notes])
	get_tree().quit(1 if errors > 0 else 0)


func fail(id: String, why: String) -> void:
	errors += 1
	print("FAIL %s: %s" % [id, why])


func note(id: String, what: String) -> void:
	notes += 1
	print("NOTE %s: %s" % [id, what])


func ok(id: String, what := "") -> void:
	print("PASS %s %s" % [id, what])


func _wants(kind_area: String, id: String) -> bool:
	if area != "" and area != kind_area:
		return false
	return unit == "" or unit == id


func _run() -> void:
	for e in Registry.errors:
		fail("registry", e)
	for ar in GOLD:
		var gid: String = GOLD[ar]
		if not Registry.sources.has(gid):
			fail("registry", "gold unit '%s' of area %s is missing" % [gid, ar])
	_check_sfx_names()
	for w in Registry.weapon_list():
		if _wants("weapons", w.id):
			_fresh_save()
			await check_weapon(w)
	for e in Registry.element_list():
		if _wants("weapons", e.id):
			_fresh_save()
			await check_element(e)
	for id in Registry.enemies:
		if _wants("enemies", id):
			_fresh_save()
			await check_enemy(id)
	for b in Registry.biome_list():
		if _wants("worlds", b.id):
			_fresh_save()
			await check_biome(b)
	for e in Registry.encounter_list():
		if _wants("worlds", e.id):
			_fresh_save()
			await check_encounter(e)
	# engine checks by name: --unit walking | bridges | cuts | open_world | progression | level<n>
	match unit:
		"walking":
			_fresh_save()
			await check_walking()
		"bridges":
			_fresh_save()
			await check_bridges()
		"skills":
			_fresh_save()
			await check_skills()
		"cuts":
			_fresh_save()
			await check_cuts()
		"open_world":
			_fresh_save()
			await check_open_world()
		"progression":
			_fresh_save()
			await check_progression()
		"plants":
			_fresh_save()
			await check_plants()
		"memory":
			_fresh_save()
			await check_memory()
		"allies":
			_fresh_save()
			await check_allies()
		"homing":
			_fresh_save()
			await check_homing()
	if unit.begins_with("level") and unit.substr(5).is_valid_int():
		_fresh_save()
		await smoke_level(int(unit.substr(5)))
	if unit == "" and area == "" and not quick:
		_fresh_save()
		await check_progression()
		for n in [1, 6, 12]:
			_fresh_save()
			await smoke_level(n)
		_fresh_save()
		await check_walking()
		_fresh_save()
		await check_bridges()
		_fresh_save()
		await check_skills()
		_fresh_save()
		await check_cuts()
		_fresh_save()
		await check_open_world()
		_fresh_save()
		await check_plants()
		_fresh_save()
		await check_memory()
		_fresh_save()
		await check_allies()
		_fresh_save()
		await check_homing()


## Projectile Control for every weapon (playtest A6, engine homing): shots thrown 30 deg off a robot hit it.
func check_homing() -> void:
	var id := "homing"
	Save.data.loadout = ["sunstar", "", ""]
	Save.data.infusion = ""
	var lvl: Level = make_level(4, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await arrive(lvl)
	lvl.god = true
	var foes := lvl.robots()
	if foes.is_empty():
		fail(id, "no robot on level 4")
		await free_level(lvl)
		return
	for o in foes:
		o.active = false
	var r: Robot = foes[0]
	for o in foes:
		if o != r:
			o.die(Vector3.ZERO, "fall", o.global_position)   # one target only: the shots must home on r
	await frames(2)
	r.max_hp = 999.0
	r.hp = 999.0
	var eye := lvl.player_eye()
	var fwd := (Projectile.chest(r) - eye)
	fwd.y = 0.0
	var dist := clampf(fwd.length(), 6.0, 12.0)
	Skills.add_buff("Test Control", 60.0, {"homing": 2.0})
	var hits := 0
	for k in 6:
		var before := r.hp
		var off := deg_to_rad(30.0 if k % 2 == 0 else -30.0)
		var aim := eye + fwd.normalized().rotated(Vector3.UP, off) * dist
		lvl.thrower.throw_toward(aim)
		await frames(70)
		if r.hp < before:
			hits += 1
	Skills.remove_buff("Test Control")
	if hits < 5:
		fail(id, "with Projectile Control only %d of 6 sun stars thrown 30 deg off a scout hit it" % hits)
	report[id] = {"hits_of_6": hits}
	await free_level(lvl)
	ok(id)


## v0.8 ally engine (PLAN rule 6): allies stay out of level.robots(), the player cannot hurt them, they fight
## robots (different targets), robots fight back the ally that hit them, far or fallen allies come back,
## at most 12 (Mastery allies free), Hacked Bots leave their station, Islands keep them for the next level.
func check_allies() -> void:
	var id := "allies"
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = make_level(4, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await arrive(lvl)
	lvl.god = true
	var foes := lvl.robots()
	if foes.size() < 2:
		fail(id, "level 4 wave has %d robots (need 2)" % foes.size())
		await free_level(lvl)
		return
	for r in foes:
		r.active = false
	var feet := lvl.player_feet()
	var a := lvl.add_ally(Registry.make_enemy("scout"), feet + Vector3(1.5, 0.3, 0.0))
	await frames(2)
	if lvl.robots().has(a) or not lvl.allies().has(a):
		fail(id, "a new ally is in level.robots() or missing from level.allies()")
	# the player can never hurt an ally: a direct hit and a kunai thrown at its chest do nothing
	var hp0 := a.hp
	a.take_hit({"damage": 5.0, "dir": Vector3.FORWARD})
	lvl.thrower.throw_toward(aim_point(a))
	await frames(30)
	if a.hp < hp0 or a.dead:
		fail(id, "the player hurt an ally (hp %.2f -> %.2f)" % [hp0, a.hp])
	# it fights a robot near the player, and that robot fights it back
	var e: Robot = foes[0]
	e.global_position = a.global_position + Vector3(0.0, 0.0, -2.5)
	e.vel = Vector3.ZERO
	e.active = true
	var e_hp := e.hp
	var how := [""]
	e.died.connect(func(_r: Robot, hw: String) -> void: how[0] = hw)
	var t := 0
	while is_instance_valid(e) and not e.dead and e.hp >= e_hp and t < 900:
		await get_tree().physics_frame
		t += 1
	if is_instance_valid(e) and not e.dead:
		if e.hp >= e_hp:
			fail(id, "an ally did not hurt a robot 2.5 m away in 15 s")
		elif e.foe() != a:
			fail(id, "a robot hit by an ally does not fight that ally back")
	elif how[0] != "kill":
		fail(id, "the test robot died by '%s' before the ally hurt it" % how[0])
	# far away or fallen: back beside the player
	a.global_position = feet + Vector3(90.0, 0.0, 0.0)
	await frames(10)
	var far := a.global_position.distance_to(lvl.player_feet())
	a.global_position = Vector3(feet.x, lvl.kill_y - 2.0, feet.z)
	await frames(10)
	var fell := a.global_position.distance_to(lvl.player_feet())
	if far > 6.0 or fell > 6.0 or a.dead:
		fail(id, "a far ally / a fallen ally did not come back (%.1f m / %.1f m)" % [far, fell])
	# ally buffs: +100% physical miss = every robot hit misses; they run out
	lvl.add_ally_buff("test", 0.5, {"miss_physical": 1.0, "move_speed": 0.2})
	var hp1 := a.hp
	a.take_hit({"damage": 1.0, "from_robot": foes[1], "dir": Vector3.FORWARD})
	if a.hp < hp1 or absf(lvl.ally_bonus("move_speed") - 0.2) > 0.001:
		fail(id, "ally buff: a robot hit landed through +100%% miss, or move_speed bonus %.2f" % lvl.ally_bonus("move_speed"))
	var w := 0
	while lvl.ally_bonus("miss_physical") != 0.0 and w < 600:
		await get_tree().process_frame
		w += 1
	if lvl.ally_bonus("miss_physical") != 0.0:
		fail(id, "an ally buff did not run out")
	# a Hacked Bot leaves its station; an ally's death is no kill
	var h: Robot = foes[1]
	var st := h.station
	lvl.make_ally(h)
	if not h.ally or lvl.robots().has(h) or (st != null and st.robots.has(h)):
		fail(id, "make_ally left the robot in level.robots() or in its station")
	var kills: int = int(lvl.stats.kills)
	h.take_hit({"damage": 999.0, "from_robot": a, "dir": Vector3.FORWARD})
	await frames(2)
	if lvl.stats.kills != kills:
		fail(id, "an ally's death counted as a kill")
	# at most 12 (Mastery allies do not count)
	var m := lvl.add_ally(Registry.make_enemy("scout"), feet + Vector3(-2.0, 0.3, 0.0), "immortal", true)
	for k in 14:
		lvl.add_ally(Registry.make_enemy("scout"), feet + Vector3(-2.0, 0.3, 1.0 + k * 0.3))
	await frames(2)
	var n := 0
	for x in lvl.allies():
		if not x.ally_mastery:
			n += 1
	if n > Level.MAX_ALLIES or not is_instance_valid(m) or m.dead:
		fail(id, "%d counted allies after 15 (max %d), or the Mastery ally was replaced" % [n, Level.MAX_ALLIES])
	# Islands keep them (not the Mastery ally)
	lvl._carry_allies_out()
	var carried := Game.carry_allies.size()
	Game.carry_allies = []
	if carried != n:
		fail(id, "%d allies carried to the next level (expected %d)" % [carried, n])
	report[id] = {"ally_hit_frames": t, "allies": n}
	await free_level(lvl)
	ok(id)


## Run 6 (user bugs 2026-11-30): Mastery kills survive a save + load; levels one after another do
## not keep their meshes/materials (Mk cache) alive; far robots update less often.
func check_memory() -> void:
	var tmp := "user://check_save_tmp.cfg"
	Save.data["kills_total"] = {"kunai": 37}
	Save.data["mastered"] = {"kunai": true}
	Save.save_to(tmp)
	var back := Save.load_from(tmp)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	if int((back.get("kills_total", {}) as Dictionary).get("kunai", 0)) != 37 or not (back.get("mastered", {}) as Dictionary).has("kunai"):
		fail("memory", "Mastery kill counts are not loaded back from the save: %s" % back.get("kills_total"))
	else:
		ok("memory", "Mastery kills saved and loaded")
	var counts: Array[int] = []
	var grown: Array[int] = []
	for n in [24, 25, 26, 27, 28, 29]:
		var lvl := make_level(n)
		await frames(3)
		await free_level(lvl)
		grown.append(Mk.cached_count())
		Mk.prune()
		counts.append(Mk.cached_count())
	print("DATA memory: Mk cache before prune %s, after %s" % [grown, counts])
	if counts[-1] > counts[1] + counts[1] / 3 + 50:
		fail("memory", "mesh/material cache keeps growing level after level: %s" % [counts])
	else:
		ok("memory", "cache stays flat over 6 levels")
	# entity LOD: a robot 80 m away updates every 4th physics frame, one near the player every frame
	var lvl2 := make_level(4)
	await frames(2)
	var near: Robot = Registry.make_enemy("scout")
	var far: Robot = Registry.make_enemy("scout")
	lvl2.add_robot(near)
	lvl2.add_robot(far)
	near.global_position = lvl2.player_feet() + Vector3(3, 0, 0)
	far.global_position = lvl2.player_feet() + Vector3(80, 0, 0)
	if near._lod_every() != 1 or far._lod_every() != 4:
		fail("memory", "robot LOD: near %d far %d (want 1 and 4)" % [near._lod_every(), far._lod_every()])
	else:
		ok("memory", "robot LOD tiers")
	# kills that are not a direct hit count for a weapon: a fall with no hit at all -> the item in hand;
	# a burn given by an item -> that item
	var held := lvl2.thrower.weapon().id
	var k0 := Skills.lifetime_kills(held)
	near.die(Vector3.ZERO, "fall", near.global_position)
	var k1 := Skills.lifetime_kills(held)
	far.add_status("burn", 3.0, {"weapon": "anchor", "dps": 50.0})
	var a0 := Skills.lifetime_kills("anchor")
	await frames(40)
	var a1 := Skills.lifetime_kills("anchor")
	if k1 != k0 + 1 or a1 != a0 + 1:
		fail("memory", "non-direct kills: fall gave %s %d (want +1), burn gave anchor %d (want +1)" % [held, k1 - k0, a1 - a0])
	else:
		ok("memory", "falls and status kills count toward weapon Mastery")
	await free_level(lvl2)


## Buff plants (v0.7): placed on 1-2 islands, broken by a throw, buff arrives; Echo Glowcap makes
## combos 2 shorter; Shadow Rose slows a robot near the player.
func check_plants() -> void:
	var id := "plants"
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl: Level = make_level(4, {"biome": "verdant", "encounter": "wave", "enemy": "scout", "plants": true})
	await arrive(lvl)
	var plants: Array = lvl.gen.plants
	if plants.is_empty() or plants.size() > 2:
		fail(id, "%d plants on the level (expected 1-2)" % plants.size())
	else:
		var p: BuffPlant = plants[0]
		# a throw at the plant breaks it and the orb reaches the player
		lvl.player.global_position = p.global_position + Vector3(0, 0.2, 3.0)
		lvl.player.velocity = Vector3.ZERO
		await frames(3)
		lvl.thrower.throw_toward(p.global_position + Vector3.UP * 0.5)
		var t := 0
		while p.is_grown() and t < 60:
			await get_tree().physics_frame
			t += 1
		if p.is_grown():
			fail(id, "a kunai thrown at the %s plant did not break it" % p.kind)
		await frames(60)
		var want := {"green": "", "purple": "Echo Glowcap", "white": "Swift Glowcap"}
		var bname: String = want.get(p.kind, "")
		if bname != "" and not Skills.has_buff(bname):
			fail(id, "breaking the %s plant gave no %s buff" % [p.kind, bname])
	# Echo Glowcap: every 5 -> every 3
	Skills.add_buff("Echo Glowcap", 60.0, {"combo_minus": 2.0})
	if not Skills.every(3, 5) or Skills.every(5, 5):
		fail(id, "with the Echo Glowcap every(n, 5) should fire at 3, not 5")
	Skills.remove_buff("Echo Glowcap")
	if not Skills.every(5, 5):
		fail(id, "without the Echo Glowcap every(5, 5) is false")
	# Shadow Rose: a robot 3 m away is slowed
	BuffPlant.apply("shadow_rose")
	var r: Robot = null
	for rb in lvl.robots():
		r = rb
		break
	if r:
		# the aura ticks on real seconds (4x a second): poll, the headless sim runs faster than real time
		var tries := 0
		while r.speed_mult() > 0.6 and tries < 600:
			r.global_position = lvl.player.global_position + Vector3(2.5, 0.0, 0.0)
			await get_tree().process_frame
			tries += 1
		if r.speed_mult() > 0.6:
			fail(id, "the Shadow Rose did not slow a robot 2.5 m away (speed x%.2f)" % r.speed_mult())
	Skills.remove_buff("Shadow Rose")
	report[id] = {"plants_on_level4": plants.size()}
	await free_level(lvl)
	ok(id)


## Each test starts from a fresh save (a test that equips a sword or picks slot 2
## must not change what the next test throws).
func _fresh_save() -> void:
	Save.data = Save.defaults()
	Save.data.best = 9999


# ---------------------------------------------------------------- helpers

func make_level(n: int, overrides := {}) -> Level:
	Game.test_overrides = overrides
	var lvl := Level.new(n)
	lvl.god = true
	Game.level = lvl
	add_child(lvl)
	Game.test_overrides = {}
	return lvl


func free_level(lvl: Level) -> void:
	if is_instance_valid(lvl):
		lvl.queue_free()
	Game.level = null
	TimeCtl.reset()
	await frames(2)


func frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func arrive(lvl: Level, limit := 6.0) -> void:
	var t := 0.0
	while lvl.traveling and t < limit:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func robots_hp(lvl: Level) -> float:
	var s := 0.0
	for r in lvl.robots():
		s += r.hp
	return s


func nearest_target(lvl: Level) -> Robot:
	var best: Robot = null
	var bd := INF
	var feet := lvl.player_feet()
	var st := lvl.current_station()
	for r in lvl.robots():
		var d := r.global_position.distance_to(feet)
		if st and r.station == st:
			d -= 100.0
		if d < bd:
			bd = d
			best = r
	return best


func aim_point(r: Robot) -> Vector3:
	return r.global_position + Vector3.UP * (1.1 * r.scale_factor + r.hover_height * 0.0)


## One attack at a robot: a throw at its aim point, or for a melee item (sword,
## scythe) a step to 1.3 m in front of it, facing it, and a swing.
func attack(lvl: Level, r: Robot) -> void:
	if lvl.thrower.weapon().melee and lvl.player:
		var to := r.global_position - lvl.player.global_position
		to.y = 0.0
		var dir := to.normalized() if to.length() > 0.1 else Vector3.FORWARD
		var stand := r.global_position - dir * 1.3
		lvl.player.global_position = Vector3(stand.x, r.global_position.y + 0.05, stand.z)
		lvl.player.velocity = Vector3.ZERO
		lvl.player.look_at_point(aim_point(r))
		await get_tree().physics_frame
	lvl.thrower.throw_toward(aim_point(r))


## Auto-player: throws at the nearest robot every `gap` seconds until the level
## ends or `limit` seconds pass. Returns true when the level was won.
func autoplay(lvl: Level, limit := 90.0, gap := 0.3) -> bool:
	var t := 0.0
	var next := 0.0
	while t < limit and not lvl.finished:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if lvl.traveling or t < next:
			continue
		var r := nearest_target(lvl)
		if r:
			await attack(lvl, r)
			next = t + gap
	await frames(100)
	return lvl.result == "won"


func count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += count_nodes(ch)
	return c


func mesh_count(n: Node) -> int:
	var c := 1 if n is MeshInstance3D else 0
	for ch in n.get_children():
		c += mesh_count(ch)
	return c


func node_size(n: Node3D) -> Vector3:
	var aabb := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var rel := n.global_transform.affine_inverse() * m.global_transform if n.is_inside_tree() else m.transform
		var box := rel * m.mesh.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	return aabb.size


func run_unit_check(kind_area: String, id: String) -> void:
	var path := "res://content/%s/checks/%s.gd" % [kind_area, id]
	if not ResourceLoader.exists(path):
		note(id, "no unit check script (content/%s/checks/%s.gd)" % [kind_area, id])
		return
	var s := load(path) as GDScript
	if s == null:
		fail(id, "unit check script does not load")
		return
	var obj = s.new()
	var errs = await obj.run(self)
	for e in errs:
		fail(id, "check: %s" % e)


func _check_sfx_names() -> void:
	# every sound a unit names must exist
	for w in Registry.weapons.values():
		for snd in [w.sound_throw, w.sound_hit]:
			if snd != "" and not Audio.has_sound(snd):
				fail(w.id, "sound '%s' not in res://sfx" % snd)
	for b in Registry.biomes.values():
		if not Audio.has_sound(b.music):
			fail(b.id, "music '%s' not in res://sfx" % b.music)


# ---------------------------------------------------------------- weapons

func check_weapon(w: WeaponDef) -> void:
	var id := w.id
	if w.display_name == "" or w.description.length() < 20:
		fail(id, "needs display_name and a description of 20+ characters")
	if w.unlock_level < 1 or w.speed <= 0.0 or w.damage <= 0.0 or w.cooldown < 0.08 or w.count < 1:
		fail(id, "bad stats (unlock_level>=1, speed>0, damage>0, cooldown>=0.08, count>=1)")
	var m := w.build_mesh()
	var size := node_size(m)
	if mesh_count(m) == 0:
		fail(id, "build_mesh() has no MeshInstance3D")
	elif size.length() > 2.2 or size.length() < 0.15:
		fail(id, "mesh size %s is outside 0.15..2.2 m" % size)
	m.free()
	Save.data.loadout = [id, "", ""]
	Save.data.infusion = ""
	var lvl := make_level(3, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await arrive(lvl)
	var before := robots_hp(lvl)
	var throws := 0
	var t0 := Time.get_ticks_msec()
	for i in 12:
		var r := nearest_target(lvl)
		if r == null:
			break
		await attack(lvl, r)
		throws += 1
		await frames(24)
		if robots_hp(lvl) < before - 0.01 or lvl.stats.kills > 0:
			break
	await frames(60)
	var dealt := before - robots_hp(lvl)
	if dealt <= 0.01 and lvl.stats.kills == 0:
		fail(id, "12 %s straight at a Scout did no damage (aim, speed or hit code)" % ("swings" if w.melee else "throws"))
	else:
		report[id] = {"throws_to_first_damage": throws, "ms": Time.get_ticks_msec() - t0}
	var won := await autoplay(lvl, 60.0, maxf(0.25, w.cooldown))
	if not won:
		fail(id, "auto-player could not clear level 3 with only this weapon in 60 s")
	else:
		report[id] = report.get(id, {})
		report[id]["clear_s"] = snappedf(lvl.stats.time, 0.1)
		report[id]["throws"] = lvl.stats.throws
	await free_level(lvl)
	await run_unit_check("weapons", id)
	ok(id)


func check_element(e: ElementDef) -> void:
	var id := e.id
	if e.display_name == "" or e.description.length() < 20:
		fail(id, "needs display_name and a description of 20+ characters")
	if Registry.weapons.has(id):
		fail(id, "id clashes with a weapon")
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = id
	var lvl := make_level(3, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await arrive(lvl)
	var won := await autoplay(lvl, 60.0, 0.3)
	if not won:
		fail(id, "kunai + this infusion could not clear level 3 in 60 s")
	else:
		report[id] = {"clear_s": snappedf(lvl.stats.time, 0.1), "throws": lvl.stats.throws}
	Save.data.infusion = ""
	await free_level(lvl)
	await run_unit_check("weapons", id)
	ok(id)


# ---------------------------------------------------------------- enemies

func check_enemy(id: String) -> void:
	var info: Dictionary = Registry.enemies[id]
	var r := Registry.make_enemy(id)
	if r.display_name == "" or r.description.length() < 15:
		fail(id, "needs display_name and a description")
	if r.max_hp <= 0.0 or r.threat <= 0.0 or r.min_level < 1:
		fail(id, "bad stats (max_hp>0, threat>0, min_level>=1)")
	r.free()
	var n := maxi(int(info.min_level), 2)
	var lvl := make_level(n, {"biome": "verdant", "encounter": "wave", "enemy": id})
	if lvl.gen.stations[0].robots.is_empty():
		var st := lvl.gen.stations[0]
		st.spawn_robot(id, st.spawn_point(0, 1, lvl.gen.rng))
	var first: Robot = lvl.gen.stations[0].robots[0]
	if first.parts.size() < 3:
		fail(id, "only %d part() meshes; robots need 3+ to break apart" % first.parts.size())
	var weak := false
	for p in first.parts:
		for c in p.get_children():
			if c is Area3D and c.get_meta("weakspot", false):
				weak = true
	if not weak and not info.boss:
		note(id, "no weak spot (part(..., true))")
	var h := node_size(first.body_root)
	if h.y < 0.3 or h.y > 6.0 * maxf(1.0, first.scale_factor):
		fail(id, "body height %.2f m looks wrong" % h.y)
	await arrive(lvl)
	var p0 := first.global_position
	var feet := lvl.player_feet()
	await frames(150)
	if is_instance_valid(first) and not first.dead:
		var moved := p0.distance_to(feet) - first.global_position.distance_to(feet)
		report[id] = {"approach_m_in_2.5s": snappedf(moved, 0.01), "hp": first.max_hp}
	var won := await autoplay(lvl, 90.0, 0.3)
	if not won:
		fail(id, "auto-player with the Kunai could not clear a level of these robots in 90 s")
	else:
		report[id] = report.get(id, {})
		report[id]["clear_s"] = snappedf(lvl.stats.time, 0.1)
		report[id]["throws"] = lvl.stats.throws
		if lvl.scrap_root.get_child_count() == 0 and lvl.stats.falls < lvl.stats.kills:
			fail(id, "died without leaving scrap")
	await free_level(lvl)
	await run_unit_check("enemies", id)
	ok(id)


# ---------------------------------------------------------------- worlds

func check_biome(b: BiomeDef) -> void:
	var id := b.id
	if b.display_name == "" or b.description.length() < 15:
		fail(id, "needs display_name and a description")
	for n in [maxi(1, b.min_level), b.min_level + 7, 31]:
		var t0 := Time.get_ticks_msec()
		var lvl := make_level(n, {"biome": id, "encounter": "wave"})
		var ms := Time.get_ticks_msec() - t0
		var nodes := count_nodes(lvl)
		report["%s@%d" % [id, n]] = {"build_ms": ms, "nodes": nodes, "stations": lvl.gen.stations.size()}
		if nodes > 6000:
			fail(id, "level %d has %d nodes (budget 6000)" % [n, nodes])
		elif nodes > 3500:
			note(id, "level %d has %d nodes (watch performance)" % [n, nodes])
		await frames(3)
		_check_view(id, lvl)
		_check_floor(id, lvl)
		await free_level(lvl)
	await run_unit_check("worlds", id)
	ok(id)


## Scenery must not block the view from a perch to its station's robots.
func _check_view(id: String, lvl: Level) -> void:
	var space := lvl.get_world_3d().direct_space_state
	for st in lvl.gen.stations:
		var eye := st.perch + Vector3.UP * LevelGen.EYE
		var blocked := 0
		for r in st.robots:
			var target := r.global_position + Vector3.UP * 1.2
			var q := PhysicsRayQueryParameters3D.create(eye, target, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and eye.distance_to(hit.position) < eye.distance_to(target) - 0.6:
				blocked += 1
		if blocked > 0:
			fail(id, "station %d: %d of %d robots hidden behind solid scenery from the perch" % [st.index, blocked, st.robots.size()])


## Every robot must stand on a floor and every perch must have one.
func _check_floor(id: String, lvl: Level) -> void:
	var space := lvl.get_world_3d().direct_space_state
	for st in lvl.gen.stations:
		# flyers spawn 1.5 m over the island (Station.spawn_robot): they need floor within 3 m below
		var spots: Array = [[st.perch, 0.6]]
		for r in st.robots:
			spots.append([r.global_position, 3.0 if r.flying else 0.6])
		for sp in spots:
			var p: Vector3 = sp[0]
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * float(sp[1]), 1)
			if space.intersect_ray(q).is_empty():
				fail(id, "station %d: no floor under %s" % [st.index, p])


func check_encounter(e: EncounterDef) -> void:
	var id := e.id
	var n := maxi(e.min_level, e.every if e.every > 0 else 1)
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = ""
	var lvl := make_level(n, {"biome": "verdant", "encounter": id})
	await arrive(lvl)
	var won := await autoplay(lvl, 120.0, 0.25)
	if not won:
		fail(id, "auto-player could not clear level %d made of this encounter in 120 s" % n)
	else:
		report[id] = {"level": n, "clear_s": snappedf(lvl.stats.time, 0.1), "throws": lvl.stats.throws, "kills": lvl.stats.kills}
	await free_level(lvl)
	await run_unit_check("worlds", id)
	ok(id)


# ---------------------------------------------------------------- whole game

func check_progression() -> void:
	# every level 1..60 must build; unlocks must be spread out
	var seen_levels := {}
	for id in Registry.all_item_ids():
		var l := Registry.unlock_level_of(id)
		seen_levels[l] = seen_levels.get(l, 0) + 1
	for l in seen_levels:
		if seen_levels[l] > 2:
			note("progression", "%d items unlock on level %d (spread them out)" % [seen_levels[l], l])
	for n in range(1, 61, 7):
		var lvl := make_level(n)
		if lvl.gen.stations.is_empty():
			fail("progression", "level %d has no stations" % n)
		for st in lvl.gen.stations:
			if st.robots.is_empty() and st.encounter.id == "wave":
				fail("progression", "level %d station %d has no robots" % [n, st.index])
		await free_level(lvl)
	ok("progression")


func smoke_level(n: int) -> void:
	Save.data.loadout = ["kunai", "", ""]
	var lvl := make_level(n)
	var won := await autoplay(lvl, 150.0, 0.22)
	report["level%d" % n] = {"won": won, "time": snappedf(lvl.stats.time, 0.1), "throws": lvl.stats.throws, "kills": lvl.stats.kills, "biome": lvl.gen.biome.id}
	if not won:
		fail("level%d" % n, "auto-player could not finish level %d in 150 s" % n)
		# say who is left and what blocks the shot, so the cause is in the log
		var space := lvl.get_world_3d().direct_space_state
		for r in lvl.robots():
			var st: Station = r.station
			var eye := lvl.player_eye()
			var q := PhysicsRayQueryParameters3D.create(eye, aim_point(r), 1 | 8)
			var hit := space.intersect_ray(q)
			var what := "clear"
			if not hit.is_empty():
				var col: Object = hit.collider
				what = "%s at %s" % [str(col.get_parent().name if col is Node and col.get_parent() else col), str(hit.position.snapped(Vector3.ONE * 0.1))]
			note("level%d" % n, "left: %s station %d local %s active %s state %s hp %.1f, shot from the eye: %s" % [r.id, st.index if st else -1, str(st.to_local(r.global_position).snapped(Vector3.ONE * 0.1)) if st else "-", r.active, r.state, r.hp, what])
	await free_level(lvl)
	ok("level%d" % n)


## On foot (v0.2): stations wake when the player walks up, a fall costs a heart and
## puts the player back, robots never walk into the void by themselves.
func check_walking() -> void:
	var id := "walking"
	Save.data.loadout = ["kunai", "", ""]
	var lvl := make_level(4, {"walk": true, "biome": "verdant", "encounter": "wave", "enemy": "scout"})
	if lvl.autopilot or lvl.player == null:
		fail(id, "the walk override did not turn the autopilot off")
		await free_level(lvl)
		return
	await frames(70)
	var st0 := lvl.gen.stations[0]
	if not st0.active:
		fail(id, "station 0 did not wake with the player standing on its perch")
	# clear station 0 by throwing from where the player stands
	var t := 0.0
	while not lvl.cleared[0] and t < 40.0:
		var r := nearest_target(lvl)
		if r:
			lvl.thrower.throw_toward(aim_point(r))
		await frames(15)
		t += 0.25
	if not lvl.cleared[0]:
		fail(id, "could not clear station 0 on foot in 40 s")
	var st1 := lvl.gen.stations[1]
	if st1.active:
		fail(id, "station 1 woke before the player walked to it")
	# walk to station 1: hold forward, keep looking at its perch
	Input.action_press("move_forward")
	var walked := 0.0
	var from := lvl.player.global_position
	while not st1.active and walked < 15.0:
		lvl.player.look_at_point(st1.perch + Vector3.UP * LevelGen.EYE)
		lvl.player.head.rotation.x = 0.0
		await frames(6)
		walked += 0.1
	Input.action_release("move_forward")
	report[id] = {"walk_s": snappedf(walked, 0.1), "walked_m": snappedf(from.distance_to(lvl.player.global_position), 0.1)}
	if not st1.active:
		fail(id, "station 1 did not wake after walking toward it for 15 s (walked %.1f m)" % from.distance_to(lvl.player.global_position))
	# dash: tap E, it should cover several metres in a fifth of a second
	var before := lvl.player.global_position
	Input.action_press("dash")
	await frames(2)
	Input.action_release("dash")
	await frames(14)
	var dash_m := Vector2(lvl.player.global_position.x - before.x, lvl.player.global_position.z - before.z).length()
	report[id]["dash_m"] = snappedf(dash_m, 0.01)
	if dash_m < 2.5:
		var ahead := lvl.player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(before + Vector3.UP * 0.5, before + Vector3.UP * 0.5 + (-lvl.player.global_basis.z) * 4.0, 0xFFFFFFFF, [lvl.player.get_rid()]))
		var what := "nothing"
		if not ahead.is_empty():
			var col: Object = ahead.collider
			what = "%s (%s) at %.1f m" % [col, col.get_parent().name if col is Node and col.get_parent() else "-", (ahead.position - before - Vector3.UP * 0.5).length()]
		fail(id, "a dash moved the player only %.2f m (expected 2.5+); on floor %s, vel %s, 4 m ahead: %s" % [dash_m, lvl.player.is_on_floor(), str(lvl.player.velocity.snapped(Vector3.ONE * 0.1)), what])
	await frames(60)
	# fall: one heart, back on safe ground
	lvl.god = false
	var hearts := lvl.hearts
	lvl.player.global_position = Vector3(lvl.player.global_position.x, lvl.kill_y - 2.0, lvl.player.global_position.z)
	await frames(3)
	if lvl.hearts != hearts - 1:
		fail(id, "falling off cost %d hearts (expected 1)" % (hearts - lvl.hearts))
	if lvl.player.global_position.y < lvl.kill_y + 5.0:
		fail(id, "the player was not put back on safe ground after a fall")
	lvl.god = true
	# edge: a scout between the player (hovering out over the void) and the edge must stop
	Settings.values["fly"] = true
	var st := lvl.gen.stations[1]
	for r in lvl.robots():
		r.active = false
	var side := st.to_world(Vector3(st.size.x * 0.5 - 1.0, 0.0, -1.0))
	var scout := st.spawn_robot("scout", side, true)
	lvl.player.global_position = st.to_world(Vector3(st.size.x * 0.5 + 6.0, 1.0, -1.0))
	lvl.player.velocity = Vector3.ZERO
	await frames(360)
	Settings.values["fly"] = false
	if not is_instance_valid(scout) or scout.dead:
		fail(id, "a scout walking toward a player hovering past the edge fell off (it must stop at the edge)")
	else:
		var local := st.to_local(scout.global_position)
		report[id]["edge_gap_m"] = snappedf(st.size.x * 0.5 - local.x, 0.01)
		if local.x > st.size.x * 0.5 + 0.2:
			fail(id, "the scout stepped past the edge (local x %.2f, half width %.2f)" % [local.x, st.size.x * 0.5])
	await free_level(lvl)
	ok(id)


## Skills engine (v0.6): counters per mode, kills counted for the item that threw,
## attack-speed cap, shield / bonus hearts / damage reduction, melee swing, buffs.
func check_skills() -> void:
	var id := "skills"
	Save.data.skills = {}
	Save.data.perm_buffs = {}
	Save.data.loadout = ["kunai", "", ""]
	var lvl := make_level(4, {"walk": true, "biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await frames(10)
	for r in lvl.robots():
		r.queue_free()
	await frames(2)
	var st := lvl.gen.stations[0]
	# a kunai kill counts for the kunai, in the save (Islands)
	var scout := st.spawn_robot("scout", lvl.player.global_position + lvl.thrower.facing() * 6.0, false)
	scout.hp = 0.5
	await frames(2)
	lvl.thrower.throw_toward(aim_point(scout))
	await frames(40)
	if Skills.count("kunai", "kills") != 1 or Skills.count("kunai", "throws") < 1:
		fail(id, "kunai kill not counted (kills %d, throws %d)" % [Skills.count("kunai", "kills"), Skills.count("kunai", "throws")])
	if int(Save.data.skills.get("kunai", {}).get("kills", 0)) != 1:
		fail(id, "Islands counters are not kept in the save")
	# attack speed 20x is capped at one throw per MIN_COOLDOWN
	Skills.add_buff("Test Rush", 5.0, {"attack_speed": 20.0, "damage": 1.5}, Color.RED)
	if absf(Skills.mult("attack_speed") - 20.0) > 0.01 or not Skills.has_buff("Test Rush"):
		fail(id, "buff multiplier not active")
	var t0 := TimeCtl.real_now()
	lvl.thrower._next_ok = 0.0
	lvl.thrower.throw_toward(lvl.player.global_position + lvl.thrower.facing() * 10.0)
	var cd := lvl.thrower._next_ok - t0
	if cd < Skills.MIN_COOLDOWN - 0.005:
		fail(id, "cooldown %.3f s under the cap %.2f s" % [cd, Skills.MIN_COOLDOWN])
	Skills.remove_buff("Test Rush")
	# shield, bonus hearts, damage reduction
	lvl.god = false
	lvl.shield = 1
	lvl.shield_max = 1
	var h0 := lvl.hearts
	lvl.hurt_player(1, null)
	if lvl.hearts != h0 or lvl.shield != 0:
		fail(id, "the shield heart did not take the hit (hearts %d→%d, shield %d)" % [h0, lvl.hearts, lvl.shield])
	Skills.grant_bonus_heart()
	lvl._hurt_cd = 0.0
	lvl.hurt_player(1, null)
	if lvl.hearts != h0 or lvl.bonus_hearts != 0:
		fail(id, "the bonus heart did not go first (hearts %d, bonus %d)" % [lvl.hearts, lvl.bonus_hearts])
	# miss chance (user rule 2026-12-02): an old "damage_taken 0.7" buff = 30% miss of both kinds;
	# miss_projectile adds only to bolts; capped at 90%
	Skills.add_buff("Test Aegis", 60.0, {"damage_taken": 0.7, "miss_projectile": 0.5}, Color.CYAN)
	if absf(Skills.miss_chance(false) - 0.3) > 0.01 or absf(Skills.miss_chance(true) - 0.8) > 0.01:
		fail(id, "miss chance physical %.2f / projectile %.2f (expected 0.30 / 0.80)" % [Skills.miss_chance(false), Skills.miss_chance(true)])
	Skills.add_buff("Test Wall", 60.0, {"miss_physical": 2.0}, Color.CYAN)
	if absf(Skills.miss_chance(false) - 0.9) > 0.01:
		fail(id, "miss chance is not capped at 90%% (%.2f)" % Skills.miss_chance(false))
	Skills.remove_buff("Test Wall")
	Skills.remove_buff("Test Aegis")
	lvl.god = true
	# melee: a test sword in slot 1 scraps a scout in front, and counts for the sword
	var sword := WeaponDef.new()
	sword.id = "test_sword"
	sword.display_name = "Test Sword"
	sword.melee = true
	sword.damage = 50.0
	sword.reach = 2.4
	Registry.weapons["test_sword"] = sword
	Save.data.loadout = ["test_sword", "", ""]
	lvl.thrower.slot = 0
	var front := lvl.player.global_position + lvl.thrower.facing() * 1.6
	var target := st.spawn_robot("scout", front, false)
	var behind := st.spawn_robot("scout", lvl.player.global_position - lvl.thrower.facing() * 1.6, false)
	await frames(2)
	var hits: Array = lvl.thrower.swing()
	await frames(4)
	if hits.size() != 1 or (is_instance_valid(target) and not target.dead):
		fail(id, "the sword swing hit %d robots (expected only the one in front)" % hits.size())
	if Skills.count("test_sword", "kills") != 1:
		fail(id, "the sword kill was not counted")
	if is_instance_valid(behind) and behind.dead:
		fail(id, "the swing hit a robot behind the player")
	# an infusion works with a swing (solar sets a burn)
	if Registry.elements.has("solar"):
		Save.data.infusion = "solar"
		sword.damage = 0.5
		var tough := st.spawn_robot("scout", lvl.player.global_position + lvl.thrower.facing() * 1.6, false)
		tough.max_hp = 50.0
		tough.hp = 50.0
		await frames(2)
		lvl.thrower.swing()
		await frames(2)
		if not tough.has_status("burn"):
			fail(id, "a swing with the solar infusion did not set a burn")
		Save.data.infusion = ""
	Registry.weapons.erase("test_sword")
	Save.data.loadout = ["kunai", "", ""]
	await free_level(lvl)
	# Open World: counters belong to the run, not the save
	var ow := OpenWorld.new("skills")
	ow.god = true
	Game.level = ow
	add_child(ow)
	await frames(5)
	Skills.add("kunai", "kills", 5)
	if Skills.count("kunai", "kills") != 5 or int(Save.data.skills.get("kunai", {}).get("kills", 0)) != 1:
		fail(id, "Open World counters leaked into the save (run %d, save %d)" % [Skills.count("kunai", "kills"), int(Save.data.skills.get("kunai", {}).get("kills", 0))])
	await free_level(ow)
	Save.data.skills = {}
	ok(id)


## Bridges (v0.5): scouts dropped at random corners of island 1 walk to the player on
## island 2 over the bridge; none may fall (they used to cut across the corner into the void).
func check_bridges() -> void:
	var id := "bridges"
	var lvl := make_level(4, {"walk": true, "biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await frames(10)
	var st0 := lvl.gen.stations[0]
	var st1 := lvl.gen.stations[1]
	for r in lvl.robots():
		r.queue_free()
	await frames(2)
	lvl.player.global_position = st1.to_world(Vector3(0.0, 0.3, -st1.size.z * 0.25))
	lvl.player.velocity = Vector3.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var reached := 0
	var fell := 0
	var stuck := []
	for batch in 5:
		var scouts: Array[Robot] = []
		for i in 10:
			var sx := -1.0 if rng.randf() < 0.5 else 1.0
			var sz := -1.0 if rng.randf() < 0.5 else 1.0
			var local := Vector3(sx * (st0.size.x * 0.5 - rng.randf_range(0.6, 1.4)), 0.0, sz * (st0.size.z * 0.5 - rng.randf_range(0.6, 1.4)))
			var r := st0.spawn_robot("scout", st0.to_world(local), true)
			r.damage = 0
			scouts.append(r)
		var t := 0.0
		while t < 30.0:
			await frames(30)
			t += 0.5
			var all_in := true
			for r in scouts:
				if is_instance_valid(r) and not r.dead and not _on_station(st1, r.global_position):
					all_in = false
			if all_in:
				break
		for r in scouts:
			if not is_instance_valid(r) or r.dead or r.global_position.y < lvl.kill_y + 1.0:
				fell += 1
			elif _on_station(st1, r.global_position):
				reached += 1
			else:
				stuck.append(str(st0.to_local(r.global_position).snapped(Vector3.ONE * 0.1)))
			if is_instance_valid(r):
				r.queue_free()
		await frames(2)
	report[id] = {"reached": reached, "fell": fell, "stuck": stuck.size()}
	if fell > 0:
		fail(id, "%d of 50 scouts fell walking from island corners to the next island" % fell)
	if reached < 45:
		fail(id, "only %d of 50 scouts reached the next island in 30 s (stuck at island-1 local %s)" % [reached, ", ".join(stuck.slice(0, 5))])
	await free_level(lvl)
	ok(id)


func _on_station(st: Station, p: Vector3) -> bool:
	var l := st.to_local(p)
	return absf(l.x) < st.size.x * 0.5 + 0.2 and absf(l.z) < st.size.z * 0.5 + 0.2 and absf(p.y - st.center.y) < 1.5


## Clean cuts (v0.3): a sharp kill slices the parts (more scrap pieces than parts, cut
## faces), a blunt kill bursts them (one piece per part), and poison finishes a robot
## the way the last item that hit it would.
func check_cuts() -> void:
	var id := "cuts"
	var lvl := make_level(3, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await arrive(lvl)
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)
	var st := lvl.current_station()
	var data := {}
	for k in [["kunai", true, "kill"], ["mallet", false, "kill"], ["kunai", true, "poison"], ["mallet", false, "poison"]]:
		Fx.clear()
		for c in lvl.scrap_root.get_children():
			c.free()
		var r := st.spawn_robot("scout", st.to_world(Vector3(0, 0, -1.0)))
		r.active = false
		await frames(2)
		var parts := r.parts.size()
		var w: WeaponDef = Registry.weapons[k[0]]
		var h := {"pos": Projectile.chest(r), "dir": Vector3.FORWARD, "normal": Vector3.BACK, "damage": 0.5 if k[2] == "poison" else 99.0,
			"knockback": 1.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": null, "killed": false, "sharp": w.is_sharp()}
		var t0 := Time.get_ticks_usec()
		r.take_hit(h)
		if k[2] == "poison":
			r.hp = 0.2
			r.add_status("poison", 3.0, {"dps": 1.0})
			r.active = true
			await frames(40)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await frames(2)
		var pieces := lvl.scrap_root.get_child_count()
		var key := "%s_%s" % [k[0], k[2]]
		data[key] = {"parts": parts, "pieces": pieces}
		if k[2] == "kill":
			data[key]["ms"] = snappedf(ms, 0.1)
		if is_instance_valid(r) and not r.dead:
			fail(id, "%s: the scout did not die" % key)
		elif k[1] and pieces <= parts:
			fail(id, "%s: sharp kill left %d pieces for %d parts (expected some parts cut in two)" % [key, pieces, parts])
		elif not k[1] and pieces != parts:
			fail(id, "%s: blunt kill left %d pieces for %d parts (expected one per part)" % [key, pieces, parts])
	report[id] = data
	await free_level(lvl)
	ok(id)


## Open World (v0.4): same seed = same world, chunks stream in and out with the
## render distance, several biomes exist, robots spawn in the ring around the player.
func check_open_world() -> void:
	var id := "open_world"
	var a := WorldGen.new(WorldGen.seed_from_text("uncertainty"))
	var b := WorldGen.new(WorldGen.seed_from_text("uncertainty"))
	var c := WorldGen.new(WorldGen.seed_from_text("cut"))
	var same := true
	var differ := false
	for i in 40:
		var x := i * 137.0 - 2000.0
		var z := i * -91.0 + 700.0
		if absf(a.height_at(x, z) - b.height_at(x, z)) > 0.0001:
			same = false
		if absf(a.height_at(x, z) - c.height_at(x, z)) > 0.5:
			differ = true
	if not same:
		fail(id, "the same seed gave different heights")
	if not differ:
		fail(id, "two different seeds gave the same heights")
	var d1 := a.build_chunk(Vector2i(3, -2))
	var d2 := b.build_chunk(Vector2i(3, -2))
	if d1.verts != d2.verts or d1.cols != d2.cols or str(d1.props.keys()) != str(d2.props.keys()):
		fail(id, "the same seed built a different chunk")
	var t0 := Time.get_ticks_usec()
	for k in 6:
		a.build_chunk(Vector2i(k, 7))
	var chunk_ms := (Time.get_ticks_usec() - t0) / 6000.0
	var seen := {}
	var land := 0
	for gz in 30:
		for gx in 30:
			var x := (gx - 15) * 160.0
			var z := (gz - 15) * 160.0
			seen[a.biome_at(x, z)] = true
			if a.height_at(x, z) > WorldGen.SEA:
				land += 1
	if seen.size() < 4:
		fail(id, "only %d biomes in a 4.8 km square (expected 4+)" % seen.size())
	var lms := a.landmarks_near(Vector3.ZERO, 1200.0)
	var lms2 := b.landmarks_near(Vector3.ZERO, 1200.0)
	if lms.size() < 6:
		fail(id, "only %d landmarks within 1.2 km (expected 6+)" % lms.size())
	if str(lms) != str(lms2):
		fail(id, "the same seed placed different landmarks")
	var kinds := {}
	for lm in lms:
		kinds[lm.kind] = true
	# daily seed: today's date; a longer run is a new best, a shorter one is not
	var today := Save.today()
	var saved_daily = Save.data.get("daily", {})
	Save.data.daily = {}
	var dd1 := Save.record_open({"seed": today, "time": 100.0, "kills": 5, "distance": 300.0})
	var dd2 := Save.record_open({"seed": today, "time": 80.0, "kills": 9, "distance": 500.0})
	var dd3 := Save.record_open({"seed": today, "time": 140.0, "kills": 2, "distance": 100.0})
	var dd4 := Save.record_open({"seed": "12345", "time": 999.0, "kills": 99, "distance": 1.0})
	if not (dd1 and not dd2 and dd3 and not dd4) or float(Save.daily_best(today).get("time", 0.0)) != 140.0:
		fail(id, "daily best bookkeeping is wrong (%s %s %s %s, best %s)" % [dd1, dd2, dd3, dd4, Save.daily_best(today)])
	if not today.is_valid_int() and WorldGen.seed_from_text(today) != WorldGen.seed_from_text(Save.today()):
		fail(id, "the daily seed is not stable within a day")
	Save.data.daily = saved_daily
	# a live world
	Settings.values["render_distance"] = 4
	var ow := OpenWorld.new("uncertainty")
	ow.god = true
	Game.level = ow
	add_child(ow)
	var want := 9 * 9
	var t := 0.0
	while ow.chunks.size() < want and t < 20.0:
		await frames(6)
		t += 0.1
	var load_s := t
	if ow.chunks.size() < want:
		fail(id, "only %d of %d chunks loaded in 20 s" % [ow.chunks.size(), want])
	var on_ground := ow.player.is_on_floor() or absf(ow.player.global_position.y - ow.wg.height_at(ow.player.global_position.x, ow.player.global_position.z)) < 1.0
	if not on_ground:
		fail(id, "the player is not standing on the ground at the spawn point")
	t = 0.0
	while ow.robots().is_empty() and t < 15.0:
		await frames(30)
		t += 0.5
	var spawned := ow.robots().size()
	if spawned == 0:
		fail(id, "no robot spawned in 15 s")
	else:
		for dist in ow.spawn_dists:
			if dist < OpenWorld.SPAWN_MIN - 0.5 or dist > OpenWorld.SPAWN_MAX + 0.5:
				fail(id, "a robot spawned %.1f m from the player (expected %d-%d)" % [dist, OpenWorld.SPAWN_MIN, OpenWorld.SPAWN_MAX])
	# drones over hills (v0.5): never inside the ground, and they climb toward a player in the air
	var drone_low := 0
	var drone_high := 0.0
	if Registry.enemies.has("drone"):
		for r in ow.robots():
			r.counts_as_kill = false
			r.queue_free()
		await frames(2)
		var pp := ow.player.global_position
		var drones: Array = []
		for i in 12:
			var ang := TAU * i / 12.0
			var at := pp + Vector3(cos(ang), 0.0, sin(ang)) * (12.0 + 2.0 * (i % 4))
			at.y = ow.wg.height_at(at.x, at.z)
			var dr := Registry.make_enemy("drone")
			dr.position = at
			ow.add_robot(dr)
			dr.activate()
			drones.append(dr)
		var lift := pp.y + 9.0
		for f in 60 * 6:
			if f > 60 * 2:
				# the player hangs 9 m up for the last 4 s
				ow.player.global_position = Vector3(pp.x, lift, pp.z)
				ow.player.velocity = Vector3.ZERO
			await get_tree().physics_frame
			for dr in drones:
				if not is_instance_valid(dr) or dr.dead:
					continue
				var g := maxf(ow.wg.height_at(dr.global_position.x, dr.global_position.z), WorldGen.SEA)
				if dr.global_position.y < g - 0.05:
					drone_low += 1
		for dr in drones:
			if is_instance_valid(dr) and not dr.dead:
				drone_high = maxf(drone_high, dr.global_position.y - pp.y)
				dr.counts_as_kill = false
				dr.queue_free()
		if drone_low > 0:
			fail(id, "drones were inside the ground %d times (drone-frames) over Open World hills" % drone_low)
		if drone_high < 4.0:
			fail(id, "no drone climbed toward a player 9 m up (highest %.1f m above the ground start)" % drone_high)
		ow.player.global_position = pp + Vector3.UP * 0.5
		await frames(10)
	# visit the nearest landmark: +10 seeds; break its green Glowcap: a heart back (v0.7 buff plants)
	var near: Array = ow.wg.landmarks_near(ow.player.global_position, 700.0)
	var pod_ok := false
	if not near.is_empty():
		var lm: Dictionary = near[0]
		ow.hearts = 3
		var seeds0 := int(Save.data.seeds)
		var spot := Vector3(lm.pos) + Vector3(2.5, 0.8, 0)
		ow.player.global_position = spot
		ow.player.velocity = Vector3.ZERO
		var tt := 0.0
		var plant: BuffPlant = null
		while (plant == null or not ow.pods_taken.has(lm.id)) and tt < 8.0:
			ow.player.global_position = spot
			await frames(6)
			tt += 0.1
			var node := ow.chunks.get(OpenWorld.chunk_of(lm.pos)) as Node3D
			if node and plant == null:
				plant = node.find_child("Pod", true, false) as BuffPlant
		if plant == null:
			fail(id, "the %s landmark has no green Glowcap" % lm.kind)
		else:
			plant.shatter(plant.global_position + Vector3.UP * 0.5, Vector3.FORWARD)
			for i in 60:
				ow.player.global_position = spot
				await get_tree().physics_frame
			pod_ok = ow.pods_taken.has(lm.id) and ow.hearts == 4 and int(Save.data.seeds) == seeds0 + 10 and not plant.is_grown()
			if not pod_ok:
				fail(id, "landmark visit / Glowcap: seeds +%d (want 10), hearts %d (want 4), plant broken %s" % [int(Save.data.seeds) - seeds0, ow.hearts, not plant.is_grown()])
			# at full health the green Glowcap gives 1 min of invincibility instead
			ow.hearts = ow.max_hearts
			BuffPlant.apply("green")
			if not Skills.has_buff("Invincible"):
				fail(id, "a green Glowcap at full health gave no invincibility")
			Skills.remove_buff("Invincible")
	# plants are seeded: the same chunk always has the same plants
	var pa := ow.wg.plants_in_chunk(Vector2i(5, -3))
	var pb := WorldGen.new(WorldGen.seed_from_text("uncertainty")).plants_in_chunk(Vector2i(5, -3))
	if str(pa) != str(pb):
		fail(id, "plants differ for the same seed: %s vs %s" % [pa, pb])
	var plant_n := 0
	for kx in range(-12, 12):
		for kz in range(-12, 12):
			plant_n += ow.wg.plants_in_chunk(Vector2i(kx, kz)).size()
	ow.set_render_distance(2)
	await frames(10)
	# chunks are dropped one ring past the render distance (no flicker at the border)
	if ow.chunks.size() > 7 * 7:
		fail(id, "render distance 2 kept %d chunks (expected at most 49)" % ow.chunks.size())
	report[id] = {"chunk_ms": snappedf(chunk_ms, 0.1), "biomes_in_4.8km": seen.size(), "land_share": snappedf(land / 900.0, 0.01),
		"load_81_chunks_frames": int(load_s * 60.0), "robots_after_spawn": spawned, "drone_max_climb_m": snappedf(drone_high, 0.1), "chunks_at_rd2": ow.chunks.size(), "landmarks_1.2km": lms.size(), "landmark_kinds": kinds.size(), "pod": pod_ok, "plants_in_576_chunks": plant_n}
	Settings.values["render_distance"] = Settings.DEFAULTS["render_distance"]
	ow.queue_free()
	Game.level = null
	await frames(3)
	ok(id)
