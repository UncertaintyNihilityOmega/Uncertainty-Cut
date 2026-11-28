class_name Spinner
extends Node3D
## Scenery helper: rotates (turbine blades, fans) or bobs (floating islands).

var spin := Vector3(0, 0, 1.0)   # rad/s per local axis
var bob := 0.0                   # metres of up/down float
var bob_speed := 0.6
var _t := 0.0
var _base_y := 0.0


func _init(spin_rate := Vector3(0, 0, 1.0), bob_amount := 0.0) -> void:
	spin = spin_rate
	bob = bob_amount


func _ready() -> void:
	_base_y = position.y
	_t = randf() * 10.0


func _process(dt: float) -> void:
	_t += dt
	if spin != Vector3.ZERO:
		if spin.x != 0.0:
			rotate_object_local(Vector3.RIGHT, spin.x * dt)
		if spin.y != 0.0:
			rotate_object_local(Vector3.UP, spin.y * dt)
		if spin.z != 0.0:
			rotate_object_local(Vector3.BACK, spin.z * dt)
	if bob != 0.0:
		position.y = _base_y + sin(_t * bob_speed) * bob
