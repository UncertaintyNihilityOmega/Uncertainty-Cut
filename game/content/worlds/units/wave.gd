extends EncounterDef
## GOLD UNIT (encounters). The basic station: robots stand on the platform and
## walk toward you once you arrive. Uses the default setup() and is_cleared().


func _init() -> void:
	id = "wave"
	display_name = "Patrol"
	min_level = 1
	weight = 3.0
	every = 0
	banner = ""
