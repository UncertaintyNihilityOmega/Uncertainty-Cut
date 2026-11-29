class_name AimLine
extends Control
## Weapon direction line (v0.5, Settings > Gameplay, off by default): a thin dotted
## line from the hand along the path the current weapon will take (WeaponDef.aim_path:
## straight, lobbed, or the item's own shape), ending in a small ring where it lands.

const COLOR := Color(0.96, 0.93, 0.84, 0.75)
const DOT := 9.0       # px of line per dash
const GAP := 7.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not bool(Settings.v("aim_line")) or Game.state != "playing" or get_tree().paused:
		return
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.preview or lvl.finished or lvl.thrower == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var path := lvl.thrower.aim_path()
	if path.size() < 2:
		return
	var pts := PackedVector2Array()
	for p in path:
		if cam.is_position_behind(p):
			continue
		pts.append(cam.unproject_position(p))
	_dashed(pts)
	# landing ring, flat on the ground plane
	var end := path[path.size() - 1]
	var ring := PackedVector2Array()
	for i in 21:
		var a := TAU * i / 20.0
		var q := end + Vector3(cos(a), 0.0, sin(a)) * 0.45
		if cam.is_position_behind(q):
			return
		ring.append(cam.unproject_position(q))
	draw_polyline(ring, Color(0.12, 0.2, 0.15, 0.5), 4.0, true)
	draw_polyline(ring, COLOR, 2.0, true)


func _dashed(pts: PackedVector2Array) -> void:
	var on := true
	var left := DOT
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var step := minf(left, seg - pos)
			if on:
				draw_line(a.lerp(b, pos / seg), a.lerp(b, (pos + step) / seg), COLOR, 2.0, true)
			pos += step
			left -= step
			if left <= 0.0:
				on = not on
				left = DOT if on else GAP
