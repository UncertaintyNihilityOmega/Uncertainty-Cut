class_name Skills
## Weapon skills and player buffs (v0.6, PLAN-v05-v07.md). All static: content calls
## Skills.count / add / put for its counters and Skills.add_buff for buffs.
##
## Counting rule (user decision): counters belong to the RUN in Open World (a new run
## starts from zero) and to the SAVE in Islands mode (they never reset).
## Counter keys used by the engine for every weapon: "throws" (each throw or swing) and
## "kills" (robots it scrapped). "_any"/"kills" counts kills with any weapon.
## "_player"/"bonus_max" is the number of bonus hearts earned (max 20 from the scythe).
##
## Buffs are not tied to a weapon: they stay when you switch. A buff has a name, seconds
## left (INF = permanent), multipliers and a colour. Multiplier keys the engine reads:
##   attack_speed (throw/swing rate), damage, move_speed, damage_taken
##   aura_damage + aura_radius + aura_every: hurts every robot within aura_radius m of
##   the player by aura_damage every aura_every s.
## Permanent buffs last the run in Open World and for good in Islands (saved).

const MIN_COOLDOWN := 0.03     # attack speed cap: at most one throw per 0.03 s
const MAX_SHOTS := 60          # at most this many projectiles in the air
const BONUS_CAP := 20


# ---------------------------------------------------------------- counters

static func store() -> Dictionary:
	var lvl: Level = Game.level
	if lvl != null and is_instance_valid(lvl) and lvl is OpenWorld:
		return lvl.run_skills
	if typeof(Save.data.get("skills", null)) != TYPE_DICTIONARY:
		Save.data["skills"] = {}
	return Save.data["skills"]


static func count(wid: String, key: String) -> int:
	var s := store()
	if not s.has(wid):
		return 0
	return int(s[wid].get(key, 0))


static func add(wid: String, key: String, n := 1) -> int:
	var s := store()
	if not s.has(wid):
		s[wid] = {}
	s[wid][key] = int(s[wid].get(key, 0)) + n
	return s[wid][key]


static func put(wid: String, key: String, v: int) -> void:
	var s := store()
	if not s.has(wid):
		s[wid] = {}
	s[wid][key] = v


## True every n-th time a counter reaches a multiple of n (after add()).
static func every(value: int, n: int) -> bool:
	return n > 0 and value > 0 and value % n == 0


## The weapons in the 3 loadout slots (no duplicates, no empty slots).
static func slotted() -> Array[WeaponDef]:
	var out: Array[WeaponDef] = []
	for i in 3:
		var id := Save.loadout_id(i)
		if id != "" and Registry.weapons.has(id) and not out.has(Registry.weapons[id]):
			out.append(Registry.weapons[id])
	return out


static func held() -> WeaponDef:
	var lvl: Level = Game.level
	if lvl != null and is_instance_valid(lvl) and lvl.thrower != null:
		return lvl.thrower.weapon()
	return null


## Called by Level when a robot is scrapped; weapon_id = the item that dealt the last
## hit (its bees, splashes and child pieces count as that item).
static func on_kill(r: Robot, weapon_id: String) -> void:
	if weapon_id != "":
		add(weapon_id, "kills")
	add("_any", "kills")
	for w in slotted():
		w.on_any_kill(r, weapon_id)


# ---------------------------------------------------------------- bonus hearts

## +1 bonus heart (gold, taken before normal hearts), up to cap. Kept like a counter:
## for the run in Open World, for good in Islands (refilled at each level start).
static func grant_bonus_heart(cap := BONUS_CAP) -> bool:
	if count("_player", "bonus_max") >= cap:
		return false
	add("_player", "bonus_max")
	var lvl: Level = Game.level
	if lvl != null and is_instance_valid(lvl):
		lvl.bonus_hearts += 1
		if lvl.player:
			Fx.popup(lvl.player.global_position + Vector3.UP * 2.2, "+♥", Color("f2b33d"), 48)
	return true


# ---------------------------------------------------------------- buffs

static func _timed() -> Dictionary:
	var lvl: Level = Game.level
	if lvl != null and is_instance_valid(lvl):
		return lvl.run_buffs
	return {}


static func _perm() -> Dictionary:
	if typeof(Save.data.get("perm_buffs", null)) != TYPE_DICTIONARY:
		Save.data["perm_buffs"] = {}
	return Save.data["perm_buffs"]


static func _is_open() -> bool:
	var lvl: Level = Game.level
	return lvl != null and is_instance_valid(lvl) and lvl is OpenWorld


static func add_buff(buff: String, seconds: float, mults := {}, color := Color.WHITE, permanent := false) -> void:
	if permanent and not _is_open():
		_perm()[buff] = {"mults": mults, "color": color}
		return
	var t := _timed()
	var left := INF if permanent else seconds
	if t.has(buff):
		t[buff]["left"] = maxf(float(t[buff]["left"]), left)
		t[buff]["mults"] = mults
	else:
		t[buff] = {"left": left, "mults": mults, "color": color, "_aura_t": 0.0}


static func has_buff(buff: String) -> bool:
	return _timed().has(buff) or _perm().has(buff)


static func buff_left(buff: String) -> float:
	if _perm().has(buff):
		return INF
	return float(_timed().get(buff, {}).get("left", 0.0))


static func remove_buff(buff: String) -> void:
	_timed().erase(buff)
	_perm().erase(buff)


## Every active buff: {name, left (INF = permanent), color, mults}.
static func all_buffs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in _perm():
		out.append({"name": b, "left": INF, "color": _perm()[b].color, "mults": _perm()[b].mults})
	for b in _timed():
		if not _perm().has(b):
			out.append({"name": b, "left": _timed()[b].left, "color": _timed()[b].color, "mults": _timed()[b].mults})
	return out


## Product of one multiplier over all active buffs (1.0 when none sets it).
static func mult(key: String) -> float:
	var m := 1.0
	for b in all_buffs():
		m *= float(b.mults.get(key, 1.0))
	return m


## Runs once per frame from the Thrower (real seconds): timers, auras, shield regen.
static func tick(lvl: Level, real_dt: float) -> void:
	var t := lvl.run_buffs
	for b in t.keys():
		if t[b]["left"] != INF:
			t[b]["left"] -= real_dt
			if t[b]["left"] <= 0.0:
				t.erase(b)
	# auras (timers kept per buff on the level)
	for b in all_buffs():
		var dmg := float(b.mults.get("aura_damage", 0.0))
		if dmg <= 0.0 or lvl.player == null:
			continue
		var key: String = b.name
		var timer := float(lvl.aura_t.get(key, 0.0)) + real_dt
		var every := float(b.mults.get("aura_every", 2.0))
		if timer >= every:
			timer -= every
			var rad := float(b.mults.get("aura_radius", 2.0))
			var at := lvl.player.global_position
			Fx.burst(at + Vector3.UP * 0.4, b.color, rad, 0.3)
			for r in lvl.robots_near(at, rad):
				r.take_hit({"pos": r.global_position + Vector3.UP, "dir": (r.global_position - at).normalized(),
					"normal": Vector3.UP, "damage": dmg, "knockback": 0.0, "weakspot": false, "armor": 1.0,
					"part": null, "robot": r, "projectile": null, "killed": false, "sharp": false, "weapon": "aura"})
		lvl.aura_t[key] = timer
	# shield hearts from slotted items (the prism): +1 every shield_regen s while below max
	var want := 0
	var regen := 60.0
	for w in slotted():
		want += w.slot_shield
		if w.slot_shield > 0:
			regen = w.shield_regen
	lvl.shield_max = want
	if lvl.shield > want:
		lvl.shield = want
	if lvl.shield < want:
		lvl.shield_t -= real_dt
		if lvl.shield_t <= 0.0:
			lvl.shield += 1
			lvl.shield_t = regen
	else:
		lvl.shield_t = regen
