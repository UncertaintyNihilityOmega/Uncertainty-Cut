class_name MouseTrail
extends Control
## The mouse tail on menu screens; its style comes from the cursor theme (ui/cursor_themes.gd, user pick
## 2026-12-02): falling leaves, cherry petals, a growing vine, water ripples, a prism ribbon or a circuit
## trace. Draws on top of every screen and never takes input. Hidden while the mouse is captured (playing).

const CursorThemes := preload("res://ui/cursor_themes.gd")
const LIFE := 0.4            # seconds a point of the path lives
const MAX_POINTS := 48

var _pts: Array = []          # [position, time]
var _bits: Array = []         # particles: {p, v, t, life, s, r, c}
var _last := Vector2(-1, -1)
var _style := "prism"
var _cols: Array[Color] = []
var _ripple_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_theme()
	Settings.changed.connect(func(k):
		if k == "cursor_theme":
			apply_theme())


func apply_theme() -> void:
	var th: Dictionary = CursorThemes.theme()
	_style = String(th.tail)
	_cols.clear()
	for c in th.colors:
		_cols.append(Color(c))
	# light styles add up; solid things (leaves, petals, vine) draw normally
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX if _style in ["leaves", "petals", "vine"] else CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	CursorThemes.apply()


func _process(_dt: float) -> void:
	var now := TimeCtl.real_now()
	var dt := TimeCtl.real_dt
	var on := Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and is_visible_in_tree()
	var moving := false
	if on:
		var mp := get_local_mouse_position()
		if _last.x < 0.0 or mp.distance_to(_last) > 1.5:
			moving = _last.x >= 0.0 and mp.distance_to(_last) > 3.0
			_pts.append([mp, now])
			_last = mp
		_spawn(mp, moving, dt)
	else:
		_last = Vector2(-1, -1)
	while not _pts.is_empty() and (now - float(_pts[0][1]) > LIFE or _pts.size() > MAX_POINTS):
		_pts.pop_front()
	for b in _bits:
		b.t += dt
		b.p += b.v * dt
		b.r += dt * 4.0
		if _style in ["leaves", "petals"]:
			b.v.y += 40.0 * dt
			b.v.x += sin(b.r) * 30.0 * dt
	_bits = _bits.filter(func(b): return b.t < b.life)
	if _bits.size() > 80:
		_bits = _bits.slice(_bits.size() - 80)
	queue_redraw()


func _spawn(at: Vector2, moving: bool, dt: float) -> void:
	match _style:
		"leaves", "petals":
			if moving and randf() < 0.45:
				_bits.append({"p": at, "v": Vector2(randf_range(-40, 40), randf_range(-10, 20)), "t": 0.0,
					"life": randf_range(1.0, 1.6), "s": randf_range(4.0, 7.0), "r": randf() * TAU, "c": _cols[randi() % _cols.size()]})
		"ripples":
			_ripple_t -= dt
			if _ripple_t <= 0.0:
				_ripple_t = 0.12 if moving else 0.6
				_bits.append({"p": at, "v": Vector2.ZERO, "t": 0.0, "life": 1.0, "s": 2.0, "r": 0.0, "c": _cols[0]})


func _draw() -> void:
	var now := TimeCtl.real_now()
	var n := _pts.size()
	match _style:
		"prism":
			_ribbon(now, true)
		"circuit":
			for i in range(1, n, 2):
				var k := _fade(now, i)
				if k <= 0.01:
					continue
				var a: Vector2 = _pts[i - 1][0]
				var b: Vector2 = _pts[i][0]
				var c := Color(_cols[0] if (i / 6) % 2 == 0 else _cols[1], k)
				draw_line(a, Vector2(b.x, a.y), c, 2.5)
				draw_line(Vector2(b.x, a.y), b, c, 2.5)
				if i % 6 == 1:
					draw_circle(b, 3.0, Color(_cols[2], k))
		"vine":
			for i in range(1, n):
				var k := _fade(now, i)
				var a: Vector2 = _pts[i - 1][0] + Vector2(sin(i * 0.6) * 3.0, 0)
				var b: Vector2 = _pts[i][0] + Vector2(sin((i + 1) * 0.6) * 3.0, 0)
				draw_line(a, b, Color(_cols[0], k), 3.0, true)
				if i % 5 == 3:
					var dir := (b - a).normalized().rotated(0.9 if i % 2 else -2.2)
					draw_colored_polygon(_leaf(b + dir * 5.0, dir, 6.0 * k + 1.0, 3.0 * k + 0.5), Color(_cols[1], k))
	for bit in _bits:
		var a: float = clampf(1.0 - bit.t / bit.life, 0.0, 1.0)
		match _style:
			"ripples":
				draw_arc(bit.p, bit.t * 40.0, 0.0, TAU, 32, Color(bit.c, a), 2.0, true)
			"leaves":
				draw_colored_polygon(_leaf(bit.p, Vector2.RIGHT.rotated(bit.r), bit.s, bit.s * 0.45), Color(bit.c, a))
			"petals":
				draw_colored_polygon(_leaf(bit.p, Vector2.RIGHT.rotated(bit.r), bit.s, bit.s * 0.7), Color(bit.c, a))


func _fade(now: float, i: int) -> float:
	var age := (now - float(_pts[i][1])) / LIFE
	return clampf(1.0 - age, 0.0, 1.0) * (float(i) / maxf(1.0, _pts.size()))


## A glowing ribbon (the prism style shifts through the rainbow along its length).
func _ribbon(now: float, rainbow: bool) -> void:
	var n := _pts.size()
	if n < 2:
		return
	for pass_i in 3:
		var width: float = [20.0, 9.0, 3.5][pass_i]
		var alpha: float = [0.22, 0.55, 1.0][pass_i]
		for i in range(1, n):
			var k := _fade(now, i)
			if k <= 0.01:
				continue
			var col: Color = Color.from_hsv(fmod(i * 0.025 + now * 0.35, 1.0), 0.75, 1.0) if rainbow else _cols[pass_i]
			draw_line(_pts[i - 1][0], _pts[i][0], Color(col, alpha * k), maxf(1.0, width * k), true)


## A small pointed oval (leaf or petal) around c, long axis along dir.
func _leaf(c: Vector2, dir: Vector2, length: float, width: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := dir.orthogonal()
	for k in 10:
		var t := TAU * k / 10.0
		out.append(c + dir * cos(t) * length + side * sin(t) * width * (1.0 - 0.35 * cos(t)))
	return out
