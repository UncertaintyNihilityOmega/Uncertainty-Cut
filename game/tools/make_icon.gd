extends SceneTree
## Draws the game icon and the menu cursor.
## Run: godot --headless --path game -s res://tools/make_icon.gd
## Icon: a glossy rounded badge with a sun-ray background, a robot face cut clean in
## two along a bright slash, and open scissors cutting across on top.
## Writes res://icon.png (256), res://icon.ico (256/64/48/32/16, PNG inside) and
## res://ui/cursor.png (32, leaf-and-brass pointer).

const HI := 768        # drawn at 3x, then scaled down for smooth edges
const OUT := 256

const MOSS := Color("1f3427")
const CREAM := Color("f4ecd6")
const LEAF := Color("4f9f5c")
const SUN := Color("f2b33d")

var cut_d := Vector2(1.0, -0.72).normalized()   # slash direction (image y points down)
var cut_n := Vector2(0.72, 1.0).normalized()    # normal: + side = lower right
var head_c := Vector2(0.47, 0.57)


func _init() -> void:
	var img := Image.create(HI, HI, false, Image.FORMAT_RGBA8)
	for y in HI:
		for x in HI:
			var p := Vector2(x + 0.5, y + 0.5) / HI
			img.set_pixel(x, y, shade(p))
	var big := img.duplicate() as Image
	big.resize(OUT, OUT, Image.INTERPOLATE_LANCZOS)
	big.save_png("res://icon.png")
	var sizes := [256, 64, 48, 32, 16]
	var pngs: Array[PackedByteArray] = []
	for s in sizes:
		var im := img.duplicate() as Image
		im.resize(s, s, Image.INTERPOLATE_LANCZOS)
		pngs.append(im.save_png_to_buffer())
	_write_ico("res://icon.ico", sizes, pngs)
	_cursor()
	print("icon + cursor written")
	quit()


# ------------------------------------------------------------------ icon

func shade(p: Vector2) -> Color:
	var col := Color(0, 0, 0, 0)
	# badge: rounded square with a cream rim
	var badge := sd_round_box(p - Vector2(0.5, 0.5), Vector2(0.47, 0.47), 0.17)
	if badge > 0.0:
		return col
	var r := p.distance_to(Vector2(0.5, 0.48))
	col = Color("5cbf6c").lerp(Color("17402b"), smoothstep(0.05, 0.72, r))
	# sun rays from the centre
	var ang := atan2(p.y - 0.48, p.x - 0.5)
	if fposmod(ang * 16.0 / TAU, 1.0) < 0.5:
		col = col.lerp(Color("bdf08a"), 0.10 * (1.0 - smoothstep(0.1, 0.7, r)))
	# glossy top
	if p.y < 0.42:
		col = col.lerp(Color.WHITE, 0.10 * (1.0 - p.y / 0.42))
	col = over(col, slash(p))
	col = over(col, head(p))
	col = over(col, slash_core(p))
	col = over(col, scissors(p))
	# rim
	if badge > -0.022:
		col = CREAM
	if badge > -0.008:
		col = MOSS
	return col


## The robot face: two halves pushed apart along the cut normal.
func head(p: Vector2) -> Color:
	for side: float in [1.0, -1.0]:
		var off := cut_n * 0.034 * side + cut_d * 0.01 * side
		var q := p - off
		var rel := q - head_c
		if rel.dot(cut_n) * side < 0.0:
			continue
		var c := face(q, rel)
		if c.a > 0.0:
			# the cut face: a hot band along the straight edge
			var edge := absf(rel.dot(cut_n))
			if edge < 0.014 and c != MOSS:
				c = Color("fff3c4").lerp(Color("ff9d3b"), edge / 0.014)
			return c
	return Color(0, 0, 0, 0)


func face(q: Vector2, rel: Vector2) -> Color:
	# antenna with a leaf
	var ant := sd_segment(q, head_c + Vector2(0, -0.2), head_c + Vector2(0, -0.29))
	var leaf := sd_leaf(q - (head_c + Vector2(0.045, -0.31)), 0.055, 0.6)
	var hd := sd_round_box(rel, Vector2(0.25, 0.2), 0.08)
	var ear_l := sd_round_box(rel - Vector2(-0.27, 0.0), Vector2(0.03, 0.07), 0.02)
	var ear_r := sd_round_box(rel - Vector2(0.27, 0.0), Vector2(0.03, 0.07), 0.02)
	var shape := minf(minf(hd, minf(ear_l, ear_r)), minf(ant - 0.012, leaf))
	if shape > 0.0:
		return Color(0, 0, 0, 0)
	if shape > -0.013:
		return MOSS
	if leaf < 0.0:
		return Color("7fd16a").lerp(Color("3f8f46"), clampf((q.y - (head_c.y - 0.33)) * 12.0, 0.0, 1.0))
	if ant - 0.012 < 0.0 and hd > 0.0:
		return Color("c99a3a")
	if hd > 0.0:
		return SUN.darkened(0.1)
	var col := Color("efe2b8").lerp(Color("c9b27a"), clampf((rel.y + 0.2) / 0.4, 0.0, 1.0))
	if rel.y < -0.12 and absf(rel.x) < 0.2:
		col = col.lerp(Color.WHITE, 0.25)
	# eyes
	for ex: float in [-0.11, 0.11]:
		var d := rel.distance_to(Vector2(ex, -0.03))
		if d < 0.07:
			if d > 0.058:
				return MOSS
			var glow := Color("b6fbff").lerp(Color("22c3e6"), d / 0.058)
			if rel.distance_to(Vector2(ex - 0.018, -0.05)) < 0.016:
				glow = Color.WHITE
			return glow
	# mouth grille
	var m := rel - Vector2(0.0, 0.1)
	if absf(m.x) < 0.11 and absf(m.y) < 0.035:
		if absf(m.x) > 0.1 or absf(m.y) > 0.026:
			return MOSS
		return MOSS.lightened(0.15) if fposmod((m.x + 0.11) / 0.037, 1.0) < 0.35 else Color("2a4a36")
	# cheek bolts
	for bx: float in [-0.2, 0.2]:
		if rel.distance_to(Vector2(bx, 0.1)) < 0.017:
			return SUN
	return col


## Wide soft glow of the slash across the whole badge.
func slash(p: Vector2) -> Color:
	var rel := p - head_c
	var dist := absf(rel.dot(cut_n))
	var along := rel.dot(cut_d)
	if dist > 0.06 or absf(along) > 0.48:
		return Color(0, 0, 0, 0)
	var fade := 1.0 - smoothstep(0.25, 0.48, absf(along))
	return Color(Color("fff6c8"), 0.55 * (1.0 - dist / 0.06) * fade)


## Thin bright core of the slash, drawn over the head halves (in the gap).
func slash_core(p: Vector2) -> Color:
	var rel := p - head_c
	var dist := absf(rel.dot(cut_n))
	var along := rel.dot(cut_d)
	var w := 0.009 * (1.0 - smoothstep(0.1, 0.46, absf(along)))
	if dist > w or absf(along) > 0.46:
		return Color(0, 0, 0, 0)
	return Color(Color.WHITE, 0.95)


## Open scissors in the upper right, blades reaching down-left along the cut.
func scissors(p: Vector2) -> Color:
	var pivot := head_c + cut_d * 0.33 + Vector2(-0.01, 0.0)
	var back := -cut_d  # blades point down-left along the slash, handles up-right
	var out := Color(0, 0, 0, 0)
	for k: float in [1.0, -1.0]:
		var bd: Vector2 = back.rotated(0.22 * k)
		var tip: Vector2 = pivot + bd * 0.3
		var blade := sd_blade(p, pivot - bd * 0.03, tip, 0.03)
		var hd: Vector2 = (-back).rotated(0.5 * k)
		var ring_c: Vector2 = pivot + hd * 0.12
		var ring := absf(p.distance_to(ring_c) - 0.05) - 0.018
		var arm := sd_segment(p, pivot, ring_c - hd * 0.05) - 0.016
		var handle := minf(ring, arm)
		if handle < 0.0:
			out = MOSS if handle > -0.009 else Color("4fbf63").lerp(Color("2f7f40"), clampf((p - ring_c).dot(hd) * 8.0 + 0.5, 0.0, 1.0))
		if blade < 0.0:
			if blade > -0.008:
				out = MOSS
			else:
				var s := (p - pivot).dot(bd.orthogonal()) * k
				out = Color("f4f7f8").lerp(Color("9fb0b8"), clampf(0.5 + s * 22.0, 0.0, 1.0))
	var screw := p.distance_to(pivot)
	if screw < 0.03:
		out = MOSS if screw > 0.021 else SUN.lightened(0.2 * (1.0 - screw / 0.021))
	return out


# ------------------------------------------------------------------ cursor

func _cursor() -> void:
	var px := 32
	var hi := px * 4
	var img := Image.create(hi, hi, false, Image.FORMAT_RGBA8)
	var poly := PackedVector2Array([Vector2(2, 2), Vector2(2, 25), Vector2(8, 19.5), Vector2(12.5, 29),
		Vector2(17, 27), Vector2(12.8, 17.8), Vector2(21, 17.5)])
	for y in hi:
		for x in hi:
			var p := Vector2(x + 0.5, y + 0.5) / 4.0
			var d := sd_poly(p, poly)
			var c := Color(0, 0, 0, 0)
			if d < 0.0:
				if d > -1.6:
					c = MOSS
				elif d > -2.6:
					c = SUN
				else:
					c = Color("8fe07a").lerp(Color("3f9a4c"), clampf((p.x + p.y) / 40.0, 0.0, 1.0))
					# leaf vein from the tip
					if sd_segment(p, Vector2(3.5, 3.5), Vector2(11.5, 19)) < 0.45:
						c = Color("e9ffd2")
			elif d < 1.2:
				c = Color(0, 0, 0, 0.35 * (1.0 - d / 1.2))
			img.set_pixel(x, y, c)
	img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	img.save_png("res://ui/cursor.png")


# ------------------------------------------------------------------ shapes

static func over(dst: Color, src: Color) -> Color:
	if src.a <= 0.0:
		return dst
	var a := src.a + dst.a * (1.0 - src.a)
	if a <= 0.0:
		return Color(0, 0, 0, 0)
	var rgb := (Vector3(src.r, src.g, src.b) * src.a + Vector3(dst.r, dst.g, dst.b) * dst.a * (1.0 - src.a)) / a
	return Color(rgb.x, rgb.y, rgb.z, a)


static func sd_round_box(p: Vector2, half: Vector2, r: float) -> float:
	var q := p.abs() - half + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


static func sd_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)
	return (pa - ba * h).length()


## A blade from a (wide) to b (point).
static func sd_blade(p: Vector2, a: Vector2, b: Vector2, w: float) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)
	return (pa - ba * h).length() - w * (1.0 - h * 0.92)


## A leaf: intersection of two circles, rotated.
static func sd_leaf(p: Vector2, size: float, rot: float) -> float:
	var q := p.rotated(-rot)
	var c1 := (q - Vector2(0, size * 0.7)).length() - size * 1.2
	var c2 := (q + Vector2(0, size * 0.7)).length() - size * 1.2
	return maxf(c1, c2)


static func sd_poly(p: Vector2, v: PackedVector2Array) -> float:
	var d := (p - v[0]).dot(p - v[0])
	var s := 1.0
	var j := v.size() - 1
	for i in v.size():
		var e := v[j] - v[i]
		var w := p - v[i]
		var b := w - e * clampf(w.dot(e) / e.dot(e), 0.0, 1.0)
		d = minf(d, b.dot(b))
		var c1 := p.y >= v[i].y
		var c2 := p.y < v[j].y
		var c3 := e.x * w.y > e.y * w.x
		if (c1 and c2 and c3) or (not c1 and not c2 and not c3):
			s = -s
		j = i
	return s * sqrt(d)


func _write_ico(path: String, sizes: Array, pngs: Array[PackedByteArray]) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_16(0)
	f.store_16(1)
	f.store_16(sizes.size())
	var offset := 6 + 16 * sizes.size()
	for i in sizes.size():
		var s: int = sizes[i]
		f.store_8(0 if s >= 256 else s)
		f.store_8(0 if s >= 256 else s)
		f.store_8(0)
		f.store_8(0)
		f.store_16(1)
		f.store_16(32)
		f.store_32(pngs[i].size())
		f.store_32(offset)
		offset += pngs[i].size()
	for b in pngs:
		f.store_buffer(b)
	f.close()
