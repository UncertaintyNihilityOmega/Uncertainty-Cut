extends Node
## Finds every content unit by scanning res://content/<area>/units/*.gd and
## sorts them by base class. Adding a unit = adding a file; nothing is listed
## by hand. Ids must be unique across all areas.

var weapons := {}      # id -> WeaponDef
var elements := {}     # id -> ElementDef
var biomes := {}       # id -> BiomeDef
var encounters := {}   # id -> EncounterDef
var enemies := {}      # id -> {id, name, threat, min_level, boss, script, description}
var sources := {}      # id -> file path
var errors: Array[String] = []

const ROOT := "res://content"


func _ready() -> void:
	scan()


func scan() -> void:
	weapons.clear()
	elements.clear()
	biomes.clear()
	encounters.clear()
	enemies.clear()
	sources.clear()
	errors.clear()
	for area in DirAccess.get_directories_at(ROOT):
		var dir := ROOT + "/" + area + "/units"
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for f in DirAccess.get_files_at(dir):
			var file := f.trim_suffix(".remap")
			if file.ends_with(".gd"):
				_register(dir + "/" + file)
	_boss_unlocks()


## Islands unlock rule (user 2026-12-02): one new weapon per boss, every 10 levels. The weapons keep the
## order of their own unlock_level; the k-th one (k = 0: the Reed Kunai) is in the satchel after level 10k.
## Infusions keep their level until achievements unlock them (docs/PLAN.md Part 1 section 2).
func _boss_unlocks() -> void:
	var l: Array = weapons.values()
	l.sort_custom(func(a, b): return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.id < b.id))
	for i in l.size():
		l[i].unlock_level = 1 if i == 0 else 10 * i + 1


func _register(path: String) -> void:
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		errors.append("%s: script failed to load" % path)
		return
	var inst = script.new()
	var id := ""
	if inst is WeaponDef:
		id = inst.id
		_put(weapons, id, inst, path)
	elif inst is ElementDef:
		id = inst.id
		_put(elements, id, inst, path)
	elif inst is BiomeDef:
		id = inst.id
		_put(biomes, id, inst, path)
	elif inst is EncounterDef:
		id = inst.id
		_put(encounters, id, inst, path)
	elif inst is Robot:
		id = inst.id
		var info := {
			"id": id, "name": inst.display_name, "threat": inst.threat,
			"min_level": inst.min_level, "boss": inst.boss, "script": script,
			"description": inst.description,
		}
		inst.free()
		_put(enemies, id, info, path)
	else:
		errors.append("%s: does not extend WeaponDef, ElementDef, BiomeDef, EncounterDef or Robot" % path)
		if inst is Node:
			inst.free()


func _put(dict: Dictionary, id: String, value: Variant, path: String) -> void:
	if id == "":
		errors.append("%s: empty id" % path)
		return
	if sources.has(id):
		errors.append("%s: id '%s' already used by %s" % [path, id, sources[id]])
		return
	sources[id] = path
	dict[id] = value


func make_enemy(id: String) -> Robot:
	if not enemies.has(id):
		return null
	return enemies[id].script.new()


func weapon_list() -> Array:
	var l := weapons.values()
	l.sort_custom(func(a, b): return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.id < b.id))
	return l


func element_list() -> Array:
	var l := elements.values()
	l.sort_custom(func(a, b): return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.id < b.id))
	return l


func biome_list() -> Array:
	var l := biomes.values()
	l.sort_custom(func(a, b): return a.min_level < b.min_level or (a.min_level == b.min_level and a.id < b.id))
	return l


func encounter_list() -> Array:
	var l := encounters.values()
	l.sort_custom(func(a, b): return a.id < b.id)
	return l


func all_item_ids() -> Array:
	return weapons.keys() + elements.keys()


func unlock_level_of(id: String) -> int:
	if weapons.has(id):
		return weapons[id].unlock_level
	if elements.has(id):
		return elements[id].unlock_level
	return 999999


func item_name(id: String) -> String:
	if weapons.has(id):
		return weapons[id].display_name
	if elements.has(id):
		return elements[id].display_name
	return id
