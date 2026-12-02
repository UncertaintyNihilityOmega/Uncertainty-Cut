extends Node
const Difficulty := preload("res://core/difficulty.gd")  # no class_name: works before an editor import
## Progress (user://save.cfg): level reached, stars, seeds, loadout, unlocks.
## Items unlock by level: an item is owned when its unlock_level <= best + 1.

const PATH := "user://save.cfg"

var data := {}
var disabled := false        # tests run without touching the real save


func defaults() -> Dictionary:
	return {
		"level": 1,              # next level to play
		"best": 0,               # highest level completed
		"stars": {},             # "n" -> 0..3
		"seeds": 0,              # currency (sun seeds)
		"loadout": ["kunai", "", ""],
		"infusion": "",
		"slot": 0,
		"seen": [],              # item ids already announced as unlocked
		"stats": {"kills": 0, "throws": 0, "hits": 0, "levels": 0},
		"mode": "islands",       # last mode played: islands | open (also picks the menu background)
		"island_biome": "",      # "" = the usual rotation
		"seed_text": "",         # last Open World seed box text
		"seen_robots": [],       # robot types already introduced by the new-robot card
		"daily": {},             # "YYYY-MM-DD" -> best Open World run on that day's seed {time, kills, distance}
		"open_best": {"time": 0.0, "kills": 0, "distance": 0.0},
		"skills": {},             # Islands weapon-skill counters (never reset; Open World counts per run)
		"perm_buffs": {},         # Islands permanent buffs (SolarAegis, SolarPlasma…)
		"kills_total": {},        # Mastery: lifetime kills per weapon (kept for good)
		"mastered": {},           # Mastery: weapon ids that reached their Mastery
		"mastery_buffs": {},      # Mastery: buffs those weapons gave
	}


func _ready() -> void:
	data = load_from(PATH)


func load_from(path: String) -> Dictionary:
	var out := defaults()
	var cf := ConfigFile.new()
	if cf.load(path) == OK and cf.has_section("p"):
		# every saved key is read back, also keys added later than defaults() (run 6: Mastery kill
		# counts were written but dropped on the next start because only default keys were loaded)
		for k in cf.get_section_keys("p"):
			var v = cf.get_value("p", k)
			if out.has(k) and typeof(out[k]) != typeof(v):
				continue
			out[k] = v
	return out


## Quitting the game window saves too (Mastery kills made since the last level end).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


func save() -> void:
	if disabled:
		return
	save_to(PATH)


func save_to(path: String) -> void:
	var cf := ConfigFile.new()
	for k in data:
		cf.set_value("p", k, data[k])
	cf.save(path)


func wipe() -> void:
	data = defaults()
	save()


func loadout_id(i: int) -> String:
	var l: Array = data.loadout
	return String(l[i]) if i < l.size() else ""


func owns(item_unlock_level: int) -> bool:
	return item_unlock_level <= int(data.best) + 1


func owns_id(id: String) -> bool:
	if Registry.weapons.has(id):
		return owns(Registry.weapons[id].unlock_level)
	if Registry.elements.has(id):
		return owns(Registry.elements[id].unlock_level)
	return false


func equip(slot_i: int, id: String) -> void:
	var l: Array = data.loadout.duplicate()
	for i in l.size():
		if l[i] == id:
			l[i] = l[slot_i]  # swap if it was already in another slot
	l[slot_i] = id
	if String(l[0]) == "":
		l[0] = id
	data.loadout = l
	save()


func set_infusion(id: String) -> void:
	data.infusion = id if data.infusion != id else ""
	save()


## Records a finished level; returns ids of items newly unlocked by it.
func record(stats: Dictionary) -> Array[String]:
	var n: int = stats.level
	var before := int(data.best)
	if stats.won:
		var key := str(n)
		data.stars[key] = maxi(int(data.stars.get(key, 0)), int(stats.stars))
		data.best = maxi(before, n)
		data.level = maxi(int(data.level), n + 1)   # "Play LV N" never lowers the highest level
		data.seeds = int(data.seeds) + int(round((int(stats.kills) + int(stats.stars) * 5) * Difficulty.seeds_mult(n)))
		data.stats.levels = int(data.stats.levels) + 1
	var newly: Array[String] = []
	for id in Registry.all_item_ids():
		var lvl := Registry.unlock_level_of(id)
		if lvl > before + 1 and owns(lvl) and not (id in data.seen):
			newly.append(id)
			data.seen.append(id)
	save()
	return newly


## The daily seed: today's local date, e.g. "2026-11-28". Everyone who plays the
## daily on the same day gets the same world.
static func today() -> String:
	return Time.get_date_string_from_system()


## Best run on a day's seed ({} when none): {time, kills, distance}.
func daily_best(date: String) -> Dictionary:
	return (data.get("daily", {}) as Dictionary).get(date, {})


## Records an Open World run (best time, kills, distance; seeds for kills). A run on
## today's daily seed also updates today's best (longest time, then most robots);
## returns true when it is a new daily best.
func record_open(stats: Dictionary) -> bool:
	var new_daily := false
	var date := today()
	if String(stats.get("seed", "")) == date:
		var days: Dictionary = (data.get("daily", {}) as Dictionary).duplicate()
		var cur: Dictionary = days.get(date, {})
		var t := float(stats.get("time", 0.0))
		var k := int(stats.get("kills", 0))
		if cur.is_empty() or t > float(cur.get("time", 0.0)) or (is_equal_approx(t, float(cur.get("time", 0.0))) and k > int(cur.get("kills", 0))):
			days[date] = {"time": t, "kills": k, "distance": float(stats.get("distance", 0.0))}
			new_daily = true
		# keep the last 14 days
		var keys := days.keys()
		keys.sort()
		while keys.size() > 14:
			days.erase(keys.pop_front())
		data.daily = days
	var b: Dictionary = data.get("open_best", {"time": 0.0, "kills": 0, "distance": 0.0}).duplicate()
	b.time = maxf(float(b.get("time", 0.0)), float(stats.get("time", 0.0)))
	b.kills = maxi(int(b.get("kills", 0)), int(stats.get("kills", 0)))
	b.distance = maxf(float(b.get("distance", 0.0)), float(stats.get("distance", 0.0)))
	data.open_best = b
	data.seeds = int(data.seeds) + int(stats.get("kills", 0))
	save()
	return new_daily


func total_stars() -> int:
	var t := 0
	for k in data.stars:
		t += int(data.stars[k])
	return t
