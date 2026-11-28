class_name CompassStrip
extends Control
## A strip at the top of the HUD: headings (N, NE, E…) slide by as you turn; every
## robot within RANGE is a pip at its bearing (bigger and redder when close, gold
## for bosses). Robots outside the strip's view show as arrows at its edges, so you
## know which way to turn. In Islands mode the next island to clear is a green leaf.

const WIDTH := 640.0
const HEIGHT := 34.0
const VIEW := PI * 0.75        # bearing range shown across the strip (135°)
const RANGE := 70.0
const HEADINGS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# centred at the top: anchors at the middle, offsets half the width each way
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -WIDTH * 0.5
	offset_right = WIDTH * 0.5
	offset_top = 12.0
	offset_bottom = 12.0 + HEIGHT + 16.0
	_font = UiKit.title_font()


func _process(_dt: float) -> void:
	queue_redraw()


## Signed angle (radians, + = right) from the player's facing to a world point.
static func bearing(from: Vector3, facing: Vector3, to: Vector3) -> float:
	var d := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var f := Vector3(facing.x, 0.0, facing.z)
	if d.length() < 0.01 or f.length() < 0.01:
		return 0.0
	return -f.normalized().signed_angle_to(d.normalized(), Vector3.UP)


func _draw() -> void:
	var lvl: Level = Game.level
	if Game.state != "playing" or lvl == null or not is_instance_valid(lvl) or lvl.preview or lvl.player == null:
		return
	var p := lvl.player
	var facing := -p.global_basis.z
	var feet := p.global_position
	var mid := WIDTH * 0.5
	# band
	draw_rect(Rect2(0, 0, WIDTH, HEIGHT), Color(UiKit.PAPER, 0.78))
	draw_rect(Rect2(0, 0, WIDTH, HEIGHT), Color(UiKit.MOSS, 0.5), false, 2.0)
	# headings: north is -Z
	var yaw := atan2(-facing.x, -facing.z)   # 0 = facing north, + = turned left (west)
	for i in 16:
		var a := i * TAU / 16.0                 # clockwise from north
		var rel := wrapf(a + yaw, -PI, PI)
		if absf(rel) > VIEW * 0.5:
			continue
		var x := mid + rel / (VIEW * 0.5) * mid
		if i % 2 == 0:
			var t: String = HEADINGS[i / 2]
			var fs := 18 if t.length() == 1 else 14
			var col := UiKit.CLAY if t == "N" else UiKit.MOSS
			var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(_font, Vector2(x - w * 0.5, HEIGHT * 0.5 + fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		else:
			draw_line(Vector2(x, 6), Vector2(x, 12), Color(UiKit.MOSS, 0.5), 2.0)
	# centre notch
	draw_colored_polygon(PackedVector2Array([Vector2(mid - 7, HEIGHT), Vector2(mid + 7, HEIGHT), Vector2(mid, HEIGHT - 8)]), UiKit.SUN)
	# next island (Islands mode)
	if not (lvl is OpenWorld) and lvl.current >= 0 and lvl.traveling:
		var st := lvl.current_station()
		if st:
			_mark(bearing(feet, facing, st.center), mid, Color("43c96a"), 7.0, "leaf")
	# landmarks with a pod still in them (Open World)
	if lvl is OpenWorld:
		for lm in (lvl as OpenWorld).landmark_marks():
			_mark(bearing(feet, facing, lm.pos), mid, Color("8fe07a"), 6.0, "leaf")
	# robots
	for r in lvl.robots():
		var d := Vector2(r.global_position.x - feet.x, r.global_position.z - feet.z).length()
		if d > RANGE:
			continue
		var k := 1.0 - d / RANGE
		var col := Color("f2b33d") if r.boss else Color("ffcf9a").lerp(Color("e8402f"), k)
		_mark(bearing(feet, facing, r.global_position), mid, col, 3.5 + 4.5 * k, "pip")


func _mark(b: float, mid: float, col: Color, r: float, kind: String) -> void:
	var edge := absf(b) > VIEW * 0.5
	var x := mid + clampf(b / (VIEW * 0.5), -1.0, 1.0) * (mid - 10.0)
	var y := HEIGHT + 8.0
	if edge:
		# an arrow at the edge: turn this way
		var s := signf(b)
		draw_colored_polygon(PackedVector2Array([Vector2(x + s * 8.0, y), Vector2(x - s * 4.0, y - 7.0), Vector2(x - s * 4.0, y + 7.0)]), Color(col, 0.9))
		return
	if kind == "leaf":
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - r - 2), Vector2(x + r, y), Vector2(x, y + r + 2), Vector2(x - r, y)]), col)
		return
	draw_circle(Vector2(x, y), r + 1.5, Color(UiKit.MOSS, 0.6))
	draw_circle(Vector2(x, y), r, col)
