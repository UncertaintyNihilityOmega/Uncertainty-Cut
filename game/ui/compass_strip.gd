class_name CompassStrip
extends Control
## The compass (v0.5, user 2026-11-29): a semi-transparent half-disc at the top of the
## HUD. You stand at the middle of its flat edge and look up the disc: straight up is
## where you face, the curved edge shows the headings (N, NE, E…), and every robot
## within RANGE is a pip at its real bearing and distance (bigger and redder when
## close, gold for bosses). Robots behind you show as arrows at the two ends of the flat
## edge, so you know which way to turn. In Islands mode the next island to clear is a
## green leaf; in Open World, landmarks that still hold a seed pod are leaves.

const R := 112.0              # radius of the half-disc
const MARGIN := 12.0
const VIEW := PI              # bearing range shown (90° each side)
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
	offset_left = -(R + MARGIN)
	offset_right = R + MARGIN
	offset_top = 8.0
	offset_bottom = 8.0 + R + MARGIN * 2.0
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


## Screen point inside the half-disc for a bearing (+ = right) and a 0..1 distance.
func _at(b: float, k: float) -> Vector2:
	var c := _centre()
	return c + Vector2(sin(b), -cos(b)) * R * k


func _centre() -> Vector2:
	return Vector2(R + MARGIN, R + MARGIN)


func _draw() -> void:
	var lvl: Level = Game.level
	if Game.state != "playing" or lvl == null or not is_instance_valid(lvl) or lvl.preview or lvl.player == null:
		return
	var p := lvl.player
	var facing := -p.global_basis.z
	var feet := p.global_position
	var c := _centre()
	# the half-disc: fill, a faint middle ring, the rim and the flat edge
	var arc := PackedVector2Array()
	for i in 49:
		arc.append(c + Vector2(cos(PI + PI * i / 48.0), sin(PI + PI * i / 48.0)) * R)
	draw_colored_polygon(arc, Color(UiKit.PAPER, 0.34))
	draw_arc(c, R * 0.5, PI, TAU, 32, Color(UiKit.MOSS, 0.18), 1.5)
	draw_arc(c, R, PI, TAU, 48, Color(UiKit.MOSS, 0.55), 2.5)
	draw_line(c - Vector2(R, 0), c + Vector2(R, 0), Color(UiKit.MOSS, 0.4), 2.0)
	# headings round the rim: north is -Z
	var yaw := atan2(-facing.x, -facing.z)   # 0 = facing north, + = turned left (west)
	for i in 16:
		var a := i * TAU / 16.0                 # clockwise from north
		var rel := wrapf(a + yaw, -PI, PI)
		if absf(rel) > VIEW * 0.5:
			continue
		if i % 2 == 0:
			var t: String = HEADINGS[i / 2]
			var fs := 17 if t.length() == 1 else 13
			var col := UiKit.CLAY if t == "N" else UiKit.MOSS
			var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := _at(rel, 0.86)
			draw_string_outline(_font, at + Vector2(-w * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(UiKit.PAPER, 0.7))
			draw_string(_font, at + Vector2(-w * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		else:
			draw_line(_at(rel, 0.95), _at(rel, 1.0), Color(UiKit.MOSS, 0.5), 2.0)
	# you: a small sun arrow at the middle of the flat edge, pointing up
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(7, 0), c + Vector2(-7, 0)]), UiKit.SUN)
	# next island (Islands mode)
	if not (lvl is OpenWorld) and lvl.current >= 0 and lvl.traveling:
		var st := lvl.current_station()
		if st:
			_mark(bearing(feet, facing, st.center), _dist_k(feet, st.center), Color("43c96a"), 7.0, "leaf")
	# landmarks with a pod still in them (Open World)
	if lvl is OpenWorld:
		for lm in (lvl as OpenWorld).landmark_marks():
			_mark(bearing(feet, facing, lm.pos), _dist_k(feet, lm.pos), Color("8fe07a"), 6.0, "leaf")
	# robots
	for r in lvl.robots():
		var d := Vector2(r.global_position.x - feet.x, r.global_position.z - feet.z).length()
		if d > RANGE:
			continue
		var k := 1.0 - d / RANGE
		var col := Color("f2b33d") if r.boss else Color("ffcf9a").lerp(Color("e8402f"), k)
		_mark(bearing(feet, facing, r.global_position), _dist_k(feet, r.global_position), col, 3.0 + 3.5 * k, "pip")


## 0..1 distance on the disc: square root, so near things get more room.
func _dist_k(feet: Vector3, to: Vector3) -> float:
	var d := Vector2(to.x - feet.x, to.z - feet.z).length()
	return clampf(sqrt(clampf(d / RANGE, 0.0, 1.0)), 0.12, 0.97)


func _mark(b: float, k: float, col: Color, r: float, kind: String) -> void:
	if absf(b) > VIEW * 0.5:
		# behind you: an arrow at that end of the flat edge, pointing the way to turn
		var s := signf(b)
		var at := _centre() + Vector2(s * (R + 2.0), -6.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(s * 9.0, 0), at + Vector2(-s * 4.0, -7.0), at + Vector2(-s * 4.0, 7.0)]), Color(col, 0.9))
		return
	var at := _at(b, k)
	if kind == "leaf":
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r - 2), at + Vector2(r, 0), at + Vector2(0, r + 2), at + Vector2(-r, 0)]), col)
		return
	draw_circle(at, r + 1.5, Color(UiKit.MOSS, 0.6))
	draw_circle(at, r, col)
