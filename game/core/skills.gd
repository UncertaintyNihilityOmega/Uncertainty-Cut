class_name Skills
## Weapon skills and player buffs (v0.6, docs/PLAN.md Part 1). All static: content calls
## Skills.count / add / put for its counters and Skills.add_buff for buffs.
##
## Counting rule (user decision): counters belong to the RUN in Open World (a new run
## starts from zero) and to the SAVE in Islands mode (they never reset).
## Counter keys used by the engine for every weapon: "throws" (each throw or swing) and
## "kills" (robots it scrapped). "_any"/"kills" counts kills with any weapon.
## "_player"/"bonus_max" is the number of bonus hearts earned (max 20 from the scythe).
##
## Buffs are not tied to a weapon: they stay when you switch. A buff has a name, seconds
## left (INF = permanent), multipliers and a colour. Buffs ADD on the base (user rule 2026-12-02):
## mult(key) = 1 + (m1 - 1) + (m2 - 1) + ..., so +25% and x2 make x2.25, not x2.5.
## Multiplier keys (mult) the engine reads:
##   attack_speed (throw/swing rate), damage, move_speed, projectile_speed, jump (height x),
##   knockback, weapon_size (melee reach; thrown: sweep radius + mesh), projectile_damage (thrown hits only),
##   area_size (Fx.explode radius; area units read it too),
##   area_damage (Fx.explode damage; splash units read it), poison_damage (poison status ticks),
##   splash_duration (units read it), homing (> 1: projectiles chase robots),
##   damage_taken (old style: 0 = invincible; 0.85 = 15% miss chance of both kinds).
## Sum keys (sum, added as plain numbers): crit_chance, miss_physical, miss_projectile (0.1 = 10%),
##   bounces (extra ricochets for weapons that already bounce), shield_bonus (shield hearts with
##   no weapon needed), combo_minus.
##   aura_damage + aura_radius + aura_every: hurts every robot within aura_radius m of
##   the player by aura_damage every aura_every s.
## Permanent buffs last the run in Open World and for good in Islands (saved).

const MIN_COOLDOWN := 0.03     # attack speed cap: at most one throw per 0.03 s
const MAX_SHOTS := 60          # at most this many projectiles in the air
const BONUS_CAP := 20
const CHALLENGE_KEYS := ["damage", "attack_speed", "move_speed", "jump"]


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
## The Echo Glowcap buff ("combo_minus": 2) makes every combo need 2 fewer (never below 1).
## Milestones of 50 or more (Mastery events) ignore the Glowcap: a changing modulo fires twice.
static func every(value: int, n: int) -> bool:
	if n <= 0 or value <= 0:
		return false
	var k := n if n >= 50 else maxi(1, n - int(sum("combo_minus")))
	return value % k == 0


## Sum of one buff key over all active buffs (0 when none sets it).
static func sum(key: String) -> float:
	var s := 0.0
	for b in all_buffs():
		s += float(b.mults.get(key, 0.0))
	return s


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
		_count_mastery(weapon_id)
	add("_any", "kills")
	for w in slotted():
		w.on_any_kill(r, weapon_id)
	for wid in _live("mastered"):
		var mw: WeaponDef = Registry.weapons.get(wid)
		if mw:
			mw.on_mastery_kill(r, weapon_id)


# ---------------------------------------------------------------- mastery (v0.6, user 2026-11-29)
## Kills toward a weapon's Mastery are kept for good (every mode, every run), unlike the Rhythm/Surge
## counters above. When a weapon reaches its mastery_kills, its on_mastery() runs once and usually
## adds a Mastery buff (add_mastery_buff), which stays in every run and mode. Settings > Gameplay
## "Reset weapon kill counts" clears only these.

static func _sd(key: String) -> Dictionary:
	if typeof(Save.data.get(key, null)) != TYPE_DICTIONARY:
		Save.data[key] = {}
	return Save.data[key]


## Settings > Gameplay "Weapon Mastery" off (user 2026-11-30): mastered weapons and their buffs stay
## saved but do nothing; kills still count toward Mastery.
static func mastery_on() -> bool:
	return bool(Settings.v("mastery_on"))


static func _live(key: String) -> Dictionary:
	if not mastery_on():
		return {}
	var off := _sd("mastery_off")
	if off.is_empty() or not (key in ["mastered", "mastery_buffs"]):
		return _sd(key)
	# Satchel purple star off (user 2026-12-02): that weapon's Mastery and its buff do nothing
	var out := _sd(key).duplicate()
	for wid in off:
		if key == "mastered":
			out.erase(wid)
		else:
			var w: WeaponDef = Registry.weapons.get(wid)
			if w:
				out.erase(w.mastery_name)
	return out


static func mastery_switched_off(wid: String) -> bool:
	return _sd("mastery_off").has(wid)


## The purple star on a mastered weapon in the Satchel: turns that one Mastery off or on.
static func toggle_mastery(wid: String) -> void:
	var off := _sd("mastery_off")
	if off.has(wid):
		off.erase(wid)
	else:
		off[wid] = true
	Save.save()


static func is_mastered(wid: String) -> bool:
	return _sd("mastered").has(wid)


static func lifetime_kills(wid: String) -> int:
	return int(_sd("kills_total").get(wid, 0))


static func has_mastery(wid: String) -> bool:
	return _live("mastered").has(wid)


static func _count_mastery(wid: String) -> void:
	var total := lifetime_kills(wid) + 1
	_sd("kills_total")[wid] = total
	var w: WeaponDef = Registry.weapons.get(wid)
	if w == null or w.mastery_kills <= 0 or _sd("mastered").has(wid) or total < w.mastery_kills:
		return
	_sd("mastered")[wid] = true
	w.on_mastery()
	Save.save()
	if not mastery_on():
		return
	Game.banner("MASTERY: %s" % (w.mastery_name if w.mastery_name != "" else w.display_name).to_upper())
	Audio.play("unlock")


static func add_mastery_buff(buff: String, mults := {}, color := Color.WHITE) -> void:
	_sd("mastery_buffs")[buff] = {"mults": mults, "color": color}


static func reset_kill_counts() -> void:
	Save.data["kills_total"] = {}
	Save.data["mastered"] = {}
	Save.data["mastery_buffs"] = {}
	Save.save()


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
	return _timed().has(buff) or _perm().has(buff) or _live("mastery_buffs").has(buff)


static func buff_left(buff: String) -> float:
	if _perm().has(buff) or _live("mastery_buffs").has(buff):
		return INF
	return float(_timed().get(buff, {}).get("left", 0.0))


static func remove_buff(buff: String) -> void:
	_timed().erase(buff)
	_perm().erase(buff)


## Every active buff: {name, left (INF = permanent), color, mults}.
static func all_buffs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ms := _live("mastery_buffs")
	for b in ms:
		out.append({"name": b, "left": INF, "color": ms[b].color, "mults": ms[b].mults, "mastery": true})
	for b in _perm():
		if ms.has(b):
			continue
		out.append({"name": b, "left": INF, "color": _perm()[b].color, "mults": _perm()[b].mults})
	for b in _timed():
		if not _perm().has(b) and not ms.has(b):
			out.append({"name": b, "left": _timed()[b].left, "color": _timed()[b].color, "mults": _timed()[b].mults})
	return out


## Damage factor of one hit: x2 with chance = sum of the buffs' "crit_chance" (0.2 = 20%), else 1.
## (crit_chance adds up instead of multiplying, so two +20% buffs give 40%.)
static func crit_roll() -> float:
	var c := 0.0
	for b in all_buffs():
		c += float(b.mults.get("crit_chance", 0.0))
	return 2.0 if c > 0.0 and randf() < c else 1.0


## Product of one multiplier over all active buffs (1.0 when none sets it).
static func mult(key: String) -> float:
	var m := 1.0
	for b in all_buffs():
		m += float(b.mults.get(key, 1.0)) - 1.0
	if key in CHALLENGE_KEYS:
		m += float(Settings.v("ch_" + key))   # Stats page challenge debuffs (<= 0)
	return maxf(m, 0.1 if key in CHALLENGE_KEYS else 0.0)


## Every hit costs one heart, so "less damage taken" is a chance to dodge the hit (user rule 2026-12-02).
## Physical = melee, contact, blasts; projectile = robot bolts. Capped at 90%.
static func miss_chance(projectile: bool) -> float:
	var c := sum("miss_projectile" if projectile else "miss_physical") + (1.0 - mult("damage_taken"))
	return clampf(c, 0.0, 0.9)


## Runs once per frame from the Thrower (real seconds): timers, auras, shield regen, mastery ticks.
static func tick(lvl: Level, real_dt: float) -> void:
	for wid in _live("mastered"):
		var mw: WeaponDef = Registry.weapons.get(wid)
		if mw:
			mw.mastery_tick(lvl, real_dt)
	var t := lvl.run_buffs
	for b in t.keys():
		if t[b]["left"] != INF:
			t[b]["left"] -= real_dt
			if t[b]["left"] <= 0.0:
				t.erase(b)
	# slow auras (Shadow Rose): robots within aura_radius are slowed by aura_slow, refreshed 4x a second
	lvl.aura_t["_slow"] = float(lvl.aura_t.get("_slow", 0.0)) + real_dt
	if lvl.aura_t["_slow"] >= 0.25 and lvl.player != null:
		lvl.aura_t["_slow"] = 0.0
		for b in all_buffs():
			var sl := float(b.mults.get("aura_slow", 0.0))
			if sl <= 0.0:
				continue
			for r in lvl.robots_near(lvl.player.global_position, float(b.mults.get("aura_radius", 6.0))):
				r.add_status("slow", 0.4, {"factor": 1.0 - sl})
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
			# aura kills count for the weapon in hand (PLAN Part 1 section 5)
			var hw: WeaponDef = held()
			var wid := hw.id if hw != null else ""
			for r in lvl.robots_near(at, rad):
				r.take_hit({"pos": r.global_position + Vector3.UP, "dir": (r.global_position - at).normalized(),
					"normal": Vector3.UP, "damage": dmg, "knockback": 0.0, "weakspot": false, "armor": 1.0,
					"part": null, "robot": r, "projectile": null, "killed": false, "sharp": false, "weapon": wid})
		lvl.aura_t[key] = timer
	# shield hearts from slotted items (the prism): +1 every shield_regen s while below max
	var want := int(sum("shield_bonus"))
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
