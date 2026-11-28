class_name Crosshair
extends Control
## Mouse-following aim mark (the OS cursor is hidden while playing).
## Style from Settings "crosshair": 0 leaf ring, 1 dot, 2 cross. Pulses on throw.

var _pulse := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	_pulse = maxf(0.0, _pulse - TimeCtl.real_dt * 5.0)
	if Input.is_action_just_pressed("throw"):
		_pulse = 1.0
	queue_redraw()


func _draw() -> void:
	if Game.state != "playing":
		return
	var p := get_local_mouse_position()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		p = size * 0.5
	var col := UiKit.CREAM
	var dark := Color(UiKit.MOSS, 0.8)
	var r := 13.0 + _pulse * 6.0
	match int(Settings.v("crosshair")):
		1:
			draw_circle(p, 5.0, dark)
			draw_circle(p, 3.2, col)
		2:
			for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				draw_line(p + d * 6.0, p + d * (r + 2.0), dark, 5.0)
				draw_line(p + d * 6.0, p + d * (r + 2.0), col, 2.5)
		_:
			draw_arc(p, r, 0.0, TAU, 40, dark, 5.0, true)
			draw_arc(p, r, 0.0, TAU, 40, col, 2.5, true)
			for i in 4:
				var a := i * TAU / 4.0 + PI / 4.0
				var d := Vector2(cos(a), sin(a))
				draw_line(p + d * (r - 4.0), p + d * (r + 5.0), UiKit.SUN, 3.0)
			draw_circle(p, 2.5, UiKit.SUN)
	if TimeCtl.enabled:
		draw_arc(p, r + 9.0, -PI / 2.0, -PI / 2.0 + TAU * TimeCtl.slowness, 32, Color(UiKit.TEAL, 0.9), 3.0, true)
