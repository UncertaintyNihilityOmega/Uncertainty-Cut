extends SceneTree
## Makes the game icon and the menu cursor.
## Run: godot --headless --path game -s res://tools/make_icon.gd
## Icon: the SVG in SOURCE (the user's pick, 2026-11-29: Solar hex "Leaf cells"), rasterised by
## Godot at every size (sharper than scaling one big image down). Writes:
##   res://<NAME>.png  256 px, the project / window icon
##   res://<NAME>.ico  256 (PNG) + 128/64/48/32/24/16 (32-bit BMP: some Explorer views ignore
##                     PNG entries at small sizes)
##   res://ui/cursor.png (32, leaf-and-brass pointer)
## Windows caches a shortcut's icon by file path, so a new icon must get a NEW name: bump NAME,
## then point project.godot and engine/make_launcher.ps1 at it and re-make the shortcut.

const SOURCE := "res://tools/icons/hex_02.svg"
const NAME := "icon_v2"
const ICO_SIZES := [256, 128, 64, 48, 32, 24, 16]

const MOSS := Color("1f3427")
const SUN := Color("f2b33d")


func _init() -> void:
	var svg := FileAccess.get_file_as_string(SOURCE)
	if svg == "":
		push_error("missing " + SOURCE)
		quit(1)
		return
	var images: Array[Image] = []
	for s in ICO_SIZES:
		images.append(_raster(svg, s))
	images[0].save_png("res://%s.png" % NAME)
	_write_ico("res://%s.ico" % NAME, images)
	_cursor()
	print("icon %s + cursor written" % NAME)
	quit()


func _raster(svg: String, size: int) -> Image:
	var img := Image.new()
	img.load_svg_from_string(svg, float(size) / 256.0)
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != size:
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return img


## ICO: the 256 entry as PNG, the rest as 32-bit BGRA bitmaps (bottom-up, plus an AND mask).
func _write_ico(path: String, images: Array[Image]) -> void:
	var blobs: Array[PackedByteArray] = []
	for img in images:
		blobs.append(img.save_png_to_buffer() if img.get_width() >= 256 else _bmp(img))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_16(0)
	f.store_16(1)
	f.store_16(images.size())
	var offset := 6 + 16 * images.size()
	for i in images.size():
		var s := images[i].get_width()
		f.store_8(0 if s >= 256 else s)
		f.store_8(0 if s >= 256 else s)
		f.store_8(0)
		f.store_8(0)
		f.store_16(1)
		f.store_16(32)
		f.store_32(blobs[i].size())
		f.store_32(offset)
		offset += blobs[i].size()
	for b in blobs:
		f.store_buffer(b)
	f.close()


func _bmp(img: Image) -> PackedByteArray:
	var s := img.get_width()
	var mask_row := ((s + 31) / 32) * 4
	var out := StreamPeerBuffer.new()
	out.big_endian = false
	out.put_32(40)          # BITMAPINFOHEADER
	out.put_32(s)
	out.put_32(s * 2)       # colour + mask
	out.put_16(1)
	out.put_16(32)
	out.put_32(0)
	out.put_32(s * s * 4 + mask_row * s)
	out.put_32(0)
	out.put_32(0)
	out.put_32(0)
	out.put_32(0)
	for y in range(s - 1, -1, -1):
		for x in s:
			var c := img.get_pixel(x, y)
			out.put_u8(c.b8)
			out.put_u8(c.g8)
			out.put_u8(c.r8)
			out.put_u8(c.a8)
	for y in range(s - 1, -1, -1):
		var row := PackedByteArray()
		row.resize(mask_row)
		for x in s:
			if img.get_pixel(x, y).a8 == 0:
				row[x / 8] |= 0x80 >> (x % 8)
		out.put_data(row)
	return out.data_array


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

static func sd_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)
	return (pa - ba * h).length()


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
