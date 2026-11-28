class_name Breakable
extends StaticBody3D
## A pane or object that shatters when a projectile or explosion touches it
## (greenhouse glass, crates, seed pods). Projectiles fly on through it.
## Make one: Breakable.make(size, color) then add it under a station.

signal broken(at: Vector3)

var color := Color(0.75, 0.95, 0.95, 0.35)
var size := Vector3(2, 2, 0.06)
var pieces := 7
var sound := "shatter_glass"
var is_broken := false


static func make(sz: Vector3, col := Color(0.75, 0.95, 0.95, 0.35), piece_count := 7) -> Breakable:
	var b := Breakable.new()
	b.size = sz
	b.color = col
	b.pieces = piece_count
	return b


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	set_meta("breakable", self)
	add_to_group("breakables")
	var mi := Mk.box(size, color, Vector3.ZERO, Vector3.ZERO, 0.2 if color.a < 1.0 else 0.0, 0.05, 0.1)
	add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)


func shatter(at: Vector3, push: Vector3) -> void:
	if is_broken:
		return
	is_broken = true
	broken.emit(at)
	Audio.play(sound, at)
	var holder: Node = Game.level.scrap_root if Game.level else get_parent()
	for i in pieces:
		var rb := Scrap.new()
		rb.life = 3.0
		rb.collision_layer = 4
		rb.collision_mask = 1
		var s := Vector3(size.x / 3.0 * randf_range(0.5, 1.0), size.y / 3.0 * randf_range(0.5, 1.0), maxf(size.z, 0.05))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		rb.add_child(cs)
		rb.add_child(Mk.box(s, color, Vector3.ZERO, Vector3.ZERO, 0.3 if color.a < 1.0 else 0.0, 0.05))
		holder.add_child(rb)
		var local := Vector3(randf_range(-0.4, 0.4) * size.x, randf_range(-0.4, 0.4) * size.y, 0)
		rb.global_transform = Transform3D(global_basis.orthonormalized(), global_transform * local)
		rb.apply_central_impulse((push.normalized() * 2.0 + Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1))) * 0.6)
		rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	Fx.sparks(at, Color(0.85, 1, 1), 10, 4.0)
	queue_free()
