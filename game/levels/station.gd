class_name Station
extends Node3D
## One stop of a level: a platform where robots wait, and the perch the player
## throws from. The node sits at the platform's top centre, rotated by yaw, so
## local -Z points away from the player (toward the back of the platform).

var index := 0
var center := Vector3.ZERO
var size := Vector3(9, 4, 9)
var yaw := 0.0
var perch := Vector3.ZERO      # player's feet while fighting this station
var budget := 2.0
var is_last := false
var encounter: EncounterDef
var gen: LevelGen
var robots: Array[Robot] = []
var active := false
var data := {}                 # scratch space for encounters


## Spawn position for robot i of total, spread over the back two thirds.
func spawn_point(i: int, total: int, rng: RandomNumberGenerator) -> Vector3:
	var cols := mini(total, 4)
	var row := i / cols
	var col := i % cols
	var w := size.x * 0.7
	var x := -w * 0.5 + (col + 0.5) * w / cols + rng.randf_range(-0.4, 0.4)
	var z := -size.z * 0.05 - row * 1.4 - rng.randf_range(0.0, 0.6)
	# stay 1.3 m inside the edges and clear of the decorated back corners
	x = clampf(x, -size.x * 0.5 + 1.6, size.x * 0.5 - 1.6)
	z = clampf(z, -size.z * 0.5 + 1.5, 0.0)
	return to_world(Vector3(x, 0.0, z))


## Converts a point in station space to world space.
func to_world(local: Vector3) -> Vector3:
	return center + Basis(Vector3.UP, yaw) * local


## Spawns a robot by id at a world position, facing the player.
func spawn_robot(enemy_id: String, world_pos: Vector3, start_active := false) -> Robot:
	var r := Registry.make_enemy(enemy_id)
	if r == null:
		push_error("unknown enemy id: %s" % enemy_id)
		return null
	if r.flying and not data.get("indoor", false):
		# flyers start in the air over the island, above the walkers (user 2026-12-02: drones spawned
		# under the island or beside it when an encounter used edge spawns)
		var local := Basis(Vector3.UP, -yaw) * (world_pos - center)
		local.x = clampf(local.x, -size.x * 0.5 + 1.0, size.x * 0.5 - 1.0)
		local.z = clampf(local.z, -size.z * 0.5 + 1.0, size.z * 0.5 - 1.0)
		local.y = 1.5
		world_pos = to_world(local)
	r.position = world_pos
	r.rotation.y = yaw + PI
	r.station = self
	robots.append(r)
	var lvl := _level()
	if lvl:
		lvl.add_robot(r)
	else:
		gen.root.add_child(r)
	if start_active or active:
		r.activate()
	return r


func activate() -> void:
	active = true
	for r in robots:
		if is_instance_valid(r) and not r.dead:
			r.activate()


func alive_count() -> int:
	var c := 0
	for r in robots:
		if is_instance_valid(r) and not r.dead:
			c += 1
	return c


func look_target() -> Vector3:
	return center + Vector3.UP * 0.9


func _level() -> Level:
	var p := gen.root
	return p as Level
