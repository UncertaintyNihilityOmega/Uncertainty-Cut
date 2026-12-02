extends RefCounted
## Menu cursor themes (user pick 2026-12-02, docs/PLAN.md v0.6 B9): each theme is a cursor + its mouse tail.
## Settings "cursor_theme": -1 = a random theme every time the game opens (default), 0..5 = always that one.
## Cursors are SVG drawn into a texture at start (tip at 2,2); tails are drawn by ui/mouse_trail.gd.

const SIZE := 40

const THEMES := [
	{"name": "Circuit Leaf", "tail": "leaves", "colors": ["6fd16a", "3f9a45", "a6e06a"],
		"svg": """<path d="M2 2 L40 16 Q32 28 24 40 Z" fill="#1f3d2c" stroke="#43e08a" stroke-width="2.5" stroke-linejoin="round"/>
<path d="M5 5 L24 34 M12 14 h9 v-4 M17 22 h10 M20 28 h-6" stroke="#5dff9e" stroke-width="2" fill="none"/>
<circle cx="21" cy="10" r="2" fill="#5dff9e"/><circle cx="27" cy="22" r="2" fill="#5dff9e"/><circle cx="14" cy="28" r="2" fill="#5dff9e"/>"""},
	{"name": "Cherry Petal", "tail": "petals", "colors": ["ffb3cf", "ff8ab0", "ffd9e7"],
		"svg": """<path d="M2 2 Q34 2 40 22 L34 24 L36 30 Q24 42 10 30 Q2 20 2 2 Z" fill="#ffb3cf" stroke="#c4577f" stroke-width="2.5" stroke-linejoin="round"/>
<path d="M4 4 Q18 20 26 30" stroke="#e57ba1" stroke-width="2" fill="none"/>"""},
	{"name": "Kunai Vine", "tail": "vine", "colors": ["3f9a45", "6fd16a", "2c5a22"],
		"svg": """<path d="M2 2 L26 12 L20 18 L12 26 Z" fill="#d8e3e6" stroke="#4b5a60" stroke-width="2.5" stroke-linejoin="round"/>
<path d="M18 20 L34 36" stroke="#4f8a3a" stroke-width="7" stroke-linecap="round"/>
<path d="M22 24 l4 -2 M26 28 l4 -2 M30 32 l4 -2" stroke="#2c5a22" stroke-width="2"/>
<circle cx="37" cy="39" r="4" fill="none" stroke="#c9922e" stroke-width="2.5"/>"""},
	{"name": "Dewdrop", "tail": "ripples", "colors": ["59d1d0", "9ff0ee", "1d6f77"],
		"svg": """<path d="M2 2 Q30 8 36 26 A12 12 0 0 1 14 34 Q6 22 2 2 Z" fill="#59d1d0" fill-opacity="0.85" stroke="#1d6f77" stroke-width="2.5"/>
<path d="M22 18 q6 4 6 10" stroke="#e8ffff" stroke-width="3" fill="none" stroke-linecap="round"/>"""},
	{"name": "Sun Prism", "tail": "prism", "colors": ["ffd24d", "ffb420", "fff1b0"],
		"svg": """<path d="M2 2 L34 12 L12 34 Z" fill="#ffd24d" stroke="#a8670f" stroke-width="2.5" stroke-linejoin="round"/>
<path d="M30 26 l8 4 M24 32 l4 8 M34 20 l9 0" stroke="#ffb420" stroke-width="3" stroke-linecap="round"/>
<path d="M6 6 L22 12 L12 22 Z" fill="#fff6c8" opacity="0.7"/>"""},
	# new (user): a cyberpunk cursor for the circuit trace: a black-glass blade with neon magenta and cyan edges
	{"name": "Neon Runner", "tail": "circuit", "colors": ["33e1ff", "ff2bd6", "c8f6ff"],
		"svg": """<path d="M2 2 L38 14 L24 20 L30 36 L22 39 L16 23 L6 32 Z" fill="#0d0b1a" stroke="#ff2bd6" stroke-width="2.5" stroke-linejoin="round"/>
<path d="M5 6 L30 15 M8 10 L13 27" stroke="#33e1ff" stroke-width="1.6" fill="none"/>
<rect x="17" y="13" width="7" height="3" fill="#33e1ff"/><rect x="11" y="18" width="3" height="3" fill="#ff2bd6"/>
<path d="M25 33 h6 M27 37 h5" stroke="#33e1ff" stroke-width="1.5"/>"""},
]

static var _current := -1


## The theme for this run of the game: the setting, or one random theme picked once at start.
static func current() -> int:
	var fixed := int(Settings.v("cursor_theme"))
	if fixed >= 0 and fixed < THEMES.size():
		return fixed
	if _current < 0:
		_current = randi() % THEMES.size()
	return _current


static func theme() -> Dictionary:
	return THEMES[current()]


static func names() -> Array:
	var out := ["Random each start"]
	for t in THEMES:
		out.append(t.name)
	return out


static func texture(i: int) -> Texture2D:
	var svg := '<svg viewBox="0 0 48 48" width="%d" height="%d" xmlns="http://www.w3.org/2000/svg">%s</svg>' % [SIZE, SIZE, THEMES[i].svg]
	var img := Image.new()
	if img.load_svg_from_string(svg, 1.0) != OK:
		return null
	return ImageTexture.create_from_image(img)


## Sets the system cursor to the current theme (menus; the mouse is captured while playing).
static func apply() -> void:
	if Game.headless:
		return
	var tex := texture(current())
	if tex == null:
		tex = load("res://ui/cursor.png") as Texture2D
	if tex:
		Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(2, 2))
		Input.set_custom_mouse_cursor(tex, Input.CURSOR_POINTING_HAND, Vector2(2, 2))
