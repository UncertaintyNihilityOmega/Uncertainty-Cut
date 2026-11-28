extends SceneTree
## Draws the game icon (256x256) into res://icon.png.
## Run: godot --headless --path game -s res://tools/make_icon.gd
## A leaf-green badge with a rising sun and a reed kunai cutting across it.

const S := 256


func _init() -> void:
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(S / 2.0, S / 2.0)
	for y in S:
		for x in S:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			var r := 122.0
			if d > r + 1.0:
				continue
			var a := clampf(r + 1.0 - d, 0.0, 1.0)
			# sky gradient teal (top) -> leaf green (bottom)
			var t := p.y / S
			var col := Color("4fb3c9").lerp(Color("4f9f5c"), smoothstep(0.35, 0.8, t))
			# sun
			var sun_c := Vector2(160, 104)
			var sd := p.distance_to(sun_c)
			if sd < 44.0:
				col = col.lerp(Color("ffd34d"), clampf(44.0 - sd, 0.0, 1.0))
			elif sd < 60.0:
				col = col.lerp(Color("ffe9a0"), 0.35 * (1.0 - (sd - 44.0) / 16.0))
			# rolling hills
			var hill := 178.0 + sin(p.x * 0.035) * 10.0
			if p.y > hill:
				col = Color("3d8a4a").lerp(Color("2f6e3c"), clampf((p.y - hill) / 60.0, 0.0, 1.0))
			# cream rim
			if d > r - 9.0:
				col = Color("f4ecd6")
			if d > r - 3.0:
				col = Color("1f3427")
			img.set_pixel(x, y, Color(col, a))
	_kunai(img)
	img.save_png("res://icon.png")
	print("icon written")
	quit()


func _kunai(img: Image) -> void:
	# blade from lower-left handle to upper-right tip, along direction u
	var a := Vector2(58, 198)
	var b := Vector2(206, 50)
	var u := (b - a).normalized()
	var n := Vector2(-u.y, u.x)
	var length := a.distance_to(b)
	for y in S:
		for x in S:
			var p := Vector2(x + 0.5, y + 0.5)
			var rel := p - a
			var along := rel.dot(u)
			var side := rel.dot(n)
			if along < 0.0 or along > length:
				continue
			var k := along / length
			var col := Color(0, 0, 0, 0)
			if k < 0.3:
				# wrapped handle
				if absf(side) < 7.0:
					col = Color("5b7a4a") if int(along / 6.0) % 2 == 0 else Color("4a6a3c")
				if absf(side) < 9.0 and (absf(k - 0.02) < 0.02 or absf(k - 0.29) < 0.02):
					col = Color("f2b33d")
			else:
				# leaf blade, widest at k=0.45, to a point at k=1
				var w := 20.0 * (1.0 - smoothstep(0.45, 1.0, k)) + 2.0
				w *= smoothstep(0.28, 0.4, k) * 0.6 + 0.4
				if absf(side) < w:
					col = Color("e8f4ea") if side > 0.0 else Color("b9d6c0")
					if absf(side) < 1.6:
						col = Color("7fae8a")
				elif absf(side) < w + 2.5:
					col = Color("1f3427")
			if col.a > 0.0:
				img.set_pixel(x, y, col)
	# a bright cut slash behind the tip
	for i in 60:
		var p := b + Vector2(-8, -6) + Vector2(i * 0.9, i * 0.25) - Vector2(30, 6)
		for o in 3:
			var q := Vector2i(int(p.x), int(p.y) + o)
			if q.x >= 0 and q.x < S and q.y >= 0 and q.y < S and img.get_pixelv(q).a > 0.5:
				img.set_pixelv(q, img.get_pixelv(q).lerp(Color.WHITE, 0.7 * (1.0 - i / 60.0)))
