class_name RobotMarkers
extends Control
## Z (rebindable "highlight") toggles a box around every robot on screen (blue; bosses red, Elites purple),
## with its distance from the player in metres on top. The box is the robot's
## parts projected to the screen, so it hugs the robot at any distance.

const NEON := Color("33e1ff")
const DEEP := Color("1a7bff")
const ISLAND_RANGE := 35.0   # Islands: only robots this close (user, 2026-11-29); Open World: no limit

static var enabled := false
static var allies_on := false   # X (rebindable "allies"): boxes round allies (v0.8, PLAN rule 6)

var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UiKit.title_font()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("highlight") and Game.state == "playing":
		enabled = not enabled
		Audio.ui("click")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("allies") and Game.state == "playing":
		allies_on = not allies_on
		Audio.ui("click")
		get_viewport().set_input_as_handled()


func _process(_dt: float) -> void:
	if enabled or allies_on or visible:
		queue_redraw()


func _draw() -> void:
	if not (enabled or allies_on) or Game.state != "playing":
		return
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.preview:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := lvl.player_eye()
	var t := TimeCtl.real_now()
	var limit := INF if lvl is OpenWorld else ISLAND_RANGE
	if allies_on:
		for a in lvl.allies():
			_draw_ally(a, cam, eye, t)
	if not enabled:
		return
	for r in lvl.robots():
		if eye.distance_to(r.global_position) > limit:
			continue
		var rect := screen_rect(r, cam)
		if rect.size == Vector2.ZERO:
			continue
		rect = rect.grow(6.0)
		# colours (user 2026-12-02): bosses red, Elites purple, others neon blue
		var neon := NEON
		var deep := DEEP
		if r.boss:
			neon = Color("ff4a4a")
			deep = Color("b01818")
		elif r.elite:
			neon = Color("c07bff")
			deep = Color("7a2cff")
		var pulse := 0.75 + 0.25 * sin(t * 5.0 + r.get_instance_id() % 7)
		# glow, then the line, then corner brackets
		draw_rect(rect.grow(3.0), Color(deep, 0.22 * pulse), false, 6.0)
		draw_rect(rect, Color(neon, 0.95), false, 2.0)
		var c := minf(14.0, minf(rect.size.x, rect.size.y) * 0.35)
		for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			var sx := 1.0 if corner.x == rect.position.x else -1.0
			var sy := 1.0 if corner.y == rect.position.y else -1.0
			draw_line(corner, corner + Vector2(c * sx, 0), Color.WHITE, 3.0)
			draw_line(corner, corner + Vector2(0, c * sy), Color.WHITE, 3.0)
		var d := eye.distance_to(r.global_position + Vector3.UP * 0.8 * r.scale_factor)
		var text := "%d m" % int(round(d))
		var fs := 18
		var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := Vector2(rect.get_center().x - w * 0.5, rect.position.y - 8.0)
		draw_rect(Rect2(at + Vector2(-6, -fs), Vector2(w + 12, fs + 6)), Color(0.02, 0.1, 0.18, 0.7))
		draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, neon)


## Ally box (rule 6): normal green, immortal pink, special entities (eggs, turrets, volcano) gray; distance and
## hp on top.
func _draw_ally(a: Robot, cam: Camera3D, eye: Vector3, t: float) -> void:
	var rect := screen_rect(a, cam)
	if rect.size == Vector2.ZERO:
		return
	rect = rect.grow(6.0)
	var neon := Color("5dff7a")
	if a.ally_kind == "immortal":
		neon = Color("ff7ad9")
	elif a.ally_kind == "special":
		neon = Color("b8c0c8")
	var pulse := 0.75 + 0.25 * sin(t * 4.0 + a.get_instance_id() % 7)
	draw_rect(rect.grow(3.0), Color(neon.darkened(0.4), 0.22 * pulse), false, 6.0)
	draw_rect(rect, Color(neon, 0.95), false, 2.0)
	var d := eye.distance_to(a.global_position + Vector3.UP * 0.8 * a.scale_factor)
	var text := "%d m  %s" % [int(round(d)), ("∞" if a.ally_kind == "immortal" else "%d/%d HP" % [int(ceil(a.hp)), int(ceil(a.max_hp))])]
	var fs := 16
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(rect.get_center().x - w * 0.5, rect.position.y - 8.0)
	draw_rect(Rect2(at + Vector2(-6, -fs), Vector2(w + 12, fs + 6)), Color(0.02, 0.12, 0.06, 0.7))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, neon)


## The robot's parts projected to the screen; zero size when it is behind the camera.
static func screen_rect(r: Robot, cam: Camera3D) -> Rect2:
	var have := false
	var lo := Vector2.ZERO
	var hi := Vector2.ZERO
	for mi in r.parts:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.mesh.get_aabb()
		for k in 8:
			var corner := box.get_endpoint(k)
			if cam.is_position_behind(corner):
				continue
			var sp := cam.unproject_position(corner)
			if not have:
				lo = sp
				hi = sp
				have = true
			else:
				lo = lo.min(sp)
				hi = hi.max(sp)
	if not have:
		return Rect2()
	return Rect2(lo, hi - lo)
