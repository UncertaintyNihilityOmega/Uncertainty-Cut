class_name EncounterDef
extends RefCounted
## What happens at one station of a level: which robots appear, and any props or
## hazards. One unit file in content/worlds/units/ = one subclass.

var id := ""
var display_name := ""
var description := ""     # one or two sentences for the Library
var min_level := 1
var weight := 1.0          # chance relative to other eligible encounters
var every := 0             # >0: forced on the last station of every Nth level
var banner := ""           # big text shown when the station starts ("" = none)
var budget_mult := 1.0     # multiplies the station's threat budget
var allow_first := true    # may be used on the first station of a level


## Spawn robots/props for this station. Default: robots from the level's pool
## until the threat budget is spent, on the station's spawn points.
func setup(st: Station, gen: LevelGen) -> void:
	var picks := gen.pick_enemies(st.budget * budget_mult)
	for i in picks.size():
		st.spawn_robot(picks[i], st.spawn_point(i, picks.size(), gen.rng))


## Called every physics tick while this station is the active one.
func tick(_st: Station, _dt: float) -> void:
	pass


## True when the station is cleared. Default: every robot of the station is dead.
func is_cleared(st: Station) -> bool:
	return st.alive_count() == 0
