class_name MouseTrail
extends Control
## A glowing green tail that follows the mouse on menu screens, with a few leaf
## motes when the mouse moves fast. Draws on top of every screen and never takes
## input. Hidden while the mouse is captured or hidden (playing).

const LIFE := 0.32           # seconds a point of the tail lives
const MAX_POINTS := 48
const CORE := Color("eaffd6")
const GLOW := Color("5dff8a")
const DEEP := Color("1fbf6a")

var _pts: Array = []          # [position, time]
var _motes: Array = []        # {p, v, t, life, s}
var _last := Vector2(-1, -1)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func _process(_dt: float) -> void:
	var now := TimeCtl.real_now()
	var dt := TimeCtl.real_dt
	var on := Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and is_visible_in_tree()
	if on:
		var mp := get_local_mouse_position()
		if _last.x < 0.0 or mp.distance_to(_last) > 1.5:
			var speed := mp.distance_to(_last) / maxf(dt, 0.001) if _last.x >= 0.0 else 0.0
			_pts.append([mp, now])
			if speed > 900.0 and randf() < 0.6:
				_motes.append({"p": mp, "v": Vector2(randf_range(-60, 60), randf_range(-80, 20)), "t": 0.0,
					"life": randf_range(0.4, 0.8), "s": randf_range(2.0, 4.5)})
			_last = mp
	else:
		_last = Vector2(-1, -1)
	while not _pts.is_empty() and (now - float(_pts[0][1]) > LIFE or _pts.size() > MAX_POINTS):
		_pts.pop_front()
	for m in _motes:
		m.t += dt
		m.p += m.v * dt
		m.v.y += 40.0 * dt
	_motes = _motes.filter(func(m): return m.t < m.life)
	queue_redraw()


func _draw() -> void:
	var now := TimeCtl.real_now()
	var n := _pts.size()
	if n >= 2:
		for pass_i in 3:
			var width: float = [22.0, 9.0, 3.5][pass_i]
			var col: Color = [DEEP, GLOW, CORE][pass_i]
			var alpha: float = [0.22, 0.55, 1.0][pass_i]
			for i in range(1, n):
				var age := (now - float(_pts[i][1])) / LIFE
				var k := clampf(1.0 - age, 0.0, 1.0) * (float(i) / n)
				if k <= 0.01:
					continue
				draw_line(_pts[i - 1][0], _pts[i][0], Color(col, alpha * k), maxf(1.0, width * k), true)
		var head: Vector2 = _pts[n - 1][0]
		if now - float(_pts[n - 1][1]) < LIFE:
			draw_circle(head, 7.0, Color(GLOW, 0.25))
	for m in _motes:
		var a: float = 1.0 - m.t / m.life
		draw_circle(m.p, m.s * a + 0.5, Color(GLOW, 0.7 * a))
