class_name MenuBackdrop
extends Control
## Main-menu background (PLAN 1.3 step 2, user's choice): pre-rendered biome pictures
## (tools/menu_pics.gd) that pan slowly and cross-fade every HOLD seconds. Costs almost nothing on
## the GPU, unlike the live world it replaces. The pictures of the last mode played come first.

const DIR := "res://ui/menu_bg"
const HOLD := 12.0
const FADE := 2.0
const ZOOM := 1.12

var _pics: Array[Texture2D] = []
var _a: TextureRect
var _b: TextureRect
var _i := 0
var _t := 0.0


## Picture names in DIR (works in exported builds too: lists the .import files).
static func picture_names() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		var n := f.trim_suffix(".import").trim_suffix(".remap")
		if n.ends_with(".jpg") and not out.has(n):
			out.append(n)
	out.sort()
	return out


static func available() -> bool:
	return not picture_names().is_empty()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_a = _layer()
	_b = _layer()
	_b.modulate.a = 0.0


func _layer() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


## Shows the pictures, the last mode's ones first ("open" or "islands").
func start(mode: String) -> void:
	_pics.clear()
	var first: Array[Texture2D] = []
	var rest: Array[Texture2D] = []
	var prefix := "open_" if mode == "open" else "islands_"
	for n in picture_names():
		var tex := load("%s/%s" % [DIR, n]) as Texture2D
		if tex == null:
			continue
		(first if n.begins_with(prefix) else rest).append(tex)
	first.shuffle()
	rest.shuffle()
	_pics.append_array(first)
	_pics.append_array(rest)
	_i = 0
	_t = 0.0
	if _pics.is_empty():
		return
	_a.texture = _pics[0]
	_a.modulate.a = 1.0
	_b.texture = _pics[1 % _pics.size()]
	_b.modulate.a = 0.0
	visible = true


## One still picture, no pan (the frozen game behind the pause menu).
func freeze(tex: Texture2D) -> void:
	_pics.clear()
	_a.texture = tex
	_a.modulate.a = 1.0
	_a.position = Vector2.ZERO
	_a.size = size
	_a.stretch_mode = TextureRect.STRETCH_SCALE
	_b.texture = null
	visible = true


func stop() -> void:
	_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	visible = false
	_pics.clear()
	_a.texture = null
	_b.texture = null


func _process(dt: float) -> void:
	if not visible or _pics.is_empty():
		return
	_t += dt
	var vs := size
	# slow pan: each picture slides from one side to the other over HOLD + FADE
	_pan(_a, _t / (HOLD + FADE), vs, _i % 2 == 0)
	if _t > HOLD:
		var k := clampf((_t - HOLD) / FADE, 0.0, 1.0)
		_b.modulate.a = k
		_pan(_b, (_t - HOLD) / (HOLD + FADE), vs, _i % 2 == 1)
		if k >= 1.0:
			# swap: b becomes the shown picture
			var tmp := _a
			_a = _b
			_b = tmp
			move_child(_b, 0)
			_i += 1
			_t = FADE
			_b.modulate.a = 0.0
			_b.texture = _pics[(_i + 1) % _pics.size()]


func _pan(t: TextureRect, k: float, vs: Vector2, left_to_right: bool) -> void:
	t.size = vs * ZOOM
	var room := vs.x * (ZOOM - 1.0)
	var e := clampf(k, 0.0, 1.0)
	t.position = Vector2(-room * (e if left_to_right else 1.0 - e), -vs.y * (ZOOM - 1.0) * 0.5)
