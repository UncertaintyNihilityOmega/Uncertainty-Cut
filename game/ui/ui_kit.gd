class_name UiKit
extends RefCounted
## Shared look for every screen: solarpunk palette (cream paper, moss text,
## leaf-green buttons, sun-gold accents), rounded panels, helper builders.

const CREAM := Color("f4ecd6")
const PAPER := Color(0.957, 0.925, 0.84, 0.94)
const MOSS := Color("1f3427")
const LEAF := Color("4f9f5c")
const LEAF_HI := Color("66b872")
const SUN := Color("f2b33d")
const TEAL := Color("2e8c86")
const CLAY := Color("c4683f")
const SHADOW := Color(0.05, 0.1, 0.06, 0.35)

static var _theme: Theme
static var _title_font: Font
static var _body_font: Font


static func fonts() -> void:
	if _body_font:
		return
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Nunito", "Segoe UI", "Verdana", "Arial"])
	body.font_weight = 600
	_body_font = body
	var title := SystemFont.new()
	title.font_names = PackedStringArray(["Nunito Black", "Segoe UI Black", "Arial Black", "Impact"])
	title.font_weight = 900
	_title_font = title


static func title_font() -> Font:
	fonts()
	return _title_font


static func box(bg: Color, radius := 14, border := Color(0, 0, 0, 0), border_w := 0, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.shadow_color = SHADOW
	s.shadow_size = 4 if bg.a > 0.5 else 0
	s.shadow_offset = Vector2(0, 2)
	s.anti_aliasing = true
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	fonts()
	var t := Theme.new()
	t.default_font = _body_font
	t.default_font_size = 20
	t.set_color("font_color", "Label", MOSS)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", CREAM)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.45))
	t.set_stylebox("normal", "Button", box(LEAF, 12, LEAF.darkened(0.25), 2, 16))
	t.set_stylebox("hover", "Button", box(LEAF_HI, 12, SUN, 2, 16))
	t.set_stylebox("pressed", "Button", box(LEAF.darkened(0.2), 12, SUN, 2, 16))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 12, SUN, 3, 16))
	t.set_stylebox("disabled", "Button", box(Color(0.45, 0.5, 0.45, 0.8), 12, Color(0, 0, 0, 0), 0, 16))
	t.set_stylebox("panel", "PanelContainer", box(PAPER, 18, Color(1, 1, 1, 0.6), 2, 22))
	t.set_stylebox("panel", "Panel", box(PAPER, 18))
	t.set_color("font_color", "CheckButton", MOSS)
	t.set_color("font_hover_color", "CheckButton", MOSS)
	t.set_color("font_pressed_color", "CheckButton", MOSS)
	t.set_color("font_hover_pressed_color", "CheckButton", MOSS)
	t.set_color("font_focus_color", "CheckButton", MOSS)
	t.set_stylebox("normal", "CheckButton", box(Color(0, 0, 0, 0), 8, Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("hover", "CheckButton", box(Color(1, 1, 1, 0.35), 8, Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("pressed", "CheckButton", box(Color(0, 0, 0, 0), 8, Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("hover_pressed", "CheckButton", box(Color(1, 1, 1, 0.35), 8, Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("focus", "CheckButton", box(Color(0, 0, 0, 0), 8, SUN, 2, 6))
	t.set_stylebox("slider", "HSlider", box(Color(0.12, 0.2, 0.15, 0.25), 6, Color(0, 0, 0, 0), 0, 0))
	t.set_stylebox("grabber_area", "HSlider", box(LEAF, 6, Color(0, 0, 0, 0), 0, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(LEAF_HI, 6, Color(0, 0, 0, 0), 0, 0))
	t.set_stylebox("normal", "OptionButton", box(TEAL, 10, TEAL.darkened(0.25), 2, 12))
	t.set_stylebox("hover", "OptionButton", box(TEAL.lightened(0.15), 10, SUN, 2, 12))
	t.set_stylebox("pressed", "OptionButton", box(TEAL.darkened(0.15), 10, SUN, 2, 12))
	t.set_stylebox("focus", "OptionButton", box(Color(0, 0, 0, 0), 10, SUN, 2, 12))
	t.set_color("font_color", "OptionButton", CREAM)
	t.set_color("font_hover_color", "OptionButton", Color.WHITE)
	t.set_stylebox("tab_selected", "TabContainer", box(PAPER, 12, SUN, 2, 18))
	t.set_stylebox("tab_unselected", "TabContainer", box(Color(0.25, 0.4, 0.3, 0.75), 12, Color(0, 0, 0, 0), 0, 18))
	t.set_stylebox("tab_hovered", "TabContainer", box(Color(0.35, 0.55, 0.4, 0.85), 12, Color(0, 0, 0, 0), 0, 18))
	t.set_stylebox("panel", "TabContainer", box(Color(0, 0, 0, 0), 12, Color(0, 0, 0, 0), 0, 8))
	t.set_color("font_selected_color", "TabContainer", MOSS)
	t.set_color("font_unselected_color", "TabContainer", CREAM)
	t.set_color("font_hovered_color", "TabContainer", Color.WHITE)
	t.set_stylebox("panel", "PopupMenu", box(PAPER, 10, LEAF, 2, 8))
	t.set_color("font_color", "PopupMenu", MOSS)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_stylebox("hover", "PopupMenu", box(LEAF, 8, Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.1), 6, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber", "VScrollBar", box(LEAF, 6, Color(0, 0, 0, 0), 0, 2))
	_theme = t
	return t


static func label(text: String, size := 20, color := MOSS, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l


## Big outlined title text (menu title, Level Complete).
static func title(text: String, size := 72, color := CREAM) -> Label:
	var l := label(text, size, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", title_font())
	l.add_theme_color_override("font_outline_color", MOSS)
	l.add_theme_constant_override("outline_size", maxi(6, size / 7))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("shadow_offset_y", 5)
	return l


static func button(text: String, on_press: Callable, min_w := 260) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 52)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func():
		Audio.ui("click")
		on_press.call())
	b.mouse_entered.connect(func(): Audio.ui("hover", -8.0))
	return b


static func small_button(text: String, on_press: Callable, color := TEAL) -> Button:
	var b := button(text, on_press, 0)
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_stylebox_override("normal", box(color, 10, color.darkened(0.25), 2, 12))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.15), 10, SUN, 2, 12))
	return b


static func panel(min_size := Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	return p


static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func center(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(child)
	return c


static func dim(alpha := 0.45) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.04, 0.09, 0.06, alpha)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func spacer(h := 10) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


static func stars_text(n: int, total := 3) -> String:
	return "★".repeat(n) + "☆".repeat(maxi(0, total - n))
