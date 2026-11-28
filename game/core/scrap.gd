class_name Scrap
extends RigidBody3D
## A loose piece of a broken robot. Lives a few seconds, then shrinks away.

var life := 6.0


func _physics_process(dt: float) -> void:
	life -= dt
	if life > 0.0:
		return
	if not freeze:
		freeze = true
	var k := clampf(1.0 + life / 0.6, 0.01, 1.0)
	for c in get_children():
		if c is Node3D and not (c is CollisionShape3D):
			(c as Node3D).scale = Vector3.ONE * k
	if life < -0.6:
		queue_free()
