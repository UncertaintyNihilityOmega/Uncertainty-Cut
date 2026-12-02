extends BiomeDef
## Urban City: a ruined glass city at golden hour. Cracked concrete rooftops with window
## grids and garden patches, steel-girder bridges hung with vines, broken robots lying in
## the streets, a glass tower stub or a robot scrapyard on every station. Far away: rings
## of tall teal glass towers (some snapped off, overgrown, a few windows lit) and a fallen
## giant robot half buried in the plain. Plants are taking it all back.

const CONCRETE := Color("a9aaa3")
const CONCRETE_DARK := Color("7d807c")
const STEEL := Color("6f7f86")
const WINDOW := Color("2b3a42")
const RUST := Color("9a6a48")
const RUST_DARK := Color("6e4a36")
const MOSS := Color("5f8f4e")
const VINE := Color("4f8a3e")
const GLASS := Color(0.55, 0.86, 0.92, 0.35)
const LIT := Color("ffe2a0")
const TOWER_TEAL := Color("4f8790")


func _init() -> void:
	id = "urban"
	display_name = "Urban City"
	description = "A ruined glass city at golden hour: concrete rooftops, broken robots and plants taking it back."
	min_level = 24
	music = "music_city"
	enemy_bias = {"shieldbot": 1.4, "spitter": 1.2}
	sky_top = Color("6f9fc0")
	sky_horizon = Color("f2d6a8")
	ground_bottom = Color("5a5a52")
	sun_color = Color("ffd9a0")
	sun_energy = 1.3
	sun_pitch = -24.0
	sun_yaw = -50.0
	ambient_energy = 0.95
	fog_color = Color("ecd8b4")
	fog_density = 0.0052
	top_color = Color("6a8a5a")
	side_color = CONCRETE
	rim_color = Color("c9c6bb")
	plank_color = STEEL
	accent = Color("7fe3ff")


## A concrete rooftop: grey body with a grid of dark windows round the sides (a few
## missing), a cracked slab on top with garden patches and a rusty rebar.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(size, Mk.vary(side_color, r, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0)), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(CONCRETE_DARK, r, 0.03), Vector3(0, -0.15, 0)), root)
	# window grid on the four faces: dark boxes, about one in five broken out (missing)
	var rows := clampi(int((size.y - 0.4) / 1.2), 1, 2)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	for face in 4:
		var along := size.x if face < 2 else size.z
		var n := maxi(2, int(along / 1.7))
		for k in n:
			for row in rows:
				if r.randf() < 0.2:
					continue
				var u := lerpf(-along * 0.5 + 0.9, along * 0.5 - 0.9, (k + 0.5) / n)
				var y := -0.15 - 0.75 - row * 1.25
				var p: Vector3
				var rot := 0.0
				if face == 0:
					p = Vector3(u, y, hz + 0.02)
				elif face == 1:
					p = Vector3(u, y, -hz - 0.02)
				elif face == 2:
					p = Vector3(hx + 0.02, y, u)
					rot = 90.0
				else:
					p = Vector3(-hx - 0.02, y, u)
					rot = 90.0
				gen.add_deco(Mk.box(Vector3(0.7, 0.62, 0.08), WINDOW, p, Vector3(0, rot, 0), 0.0, 0.2, 0.2), root)
	# garden patches on the cracked roof slab, hugging the edges
	for i in 4:
		var side := -1.0 if (i % 2) == 0 else 1.0
		var q := Vector3(side * (hx - r.randf_range(0.5, 1.1)), 0.025, r.randf_range(-hz + 1.0, hz - 1.0))
		gen.add_deco(Mk.box(Vector3(r.randf_range(0.8, 1.4), 0.05, r.randf_range(0.7, 1.3)), Mk.vary(top_color, r, 0.05), q, Vector3(0, r.randf_range(-20, 20), 0)), root)
	# a rusty rebar sticking out of a corner, and a darker core hanging underneath
	gen.add_deco(Mk.cyl(0.03, 0.9, RUST_DARK, Vector3(hx - 0.3, 0.4, hz - 0.3), Vector3(8, 0, -10), -1.0, 5), root)
	gen.add_deco(Mk.box(Vector3(size.x * 0.8, size.y * 0.9, size.z * 0.8), CONCRETE_DARK, Vector3(0, -size.y - 0.15 - size.y * 0.45, 0)), root)
	return root


## Steel girder bridge: grey posts (from plank_color), an under-girder either side, cross
## braces and hanging vines.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var length := Vector3(b - a).length()
	var r := gen.rng
	for side: float in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(0.14, 0.34, length), STEEL.darkened(0.2), Vector3(side * (width * 0.5 - 0.05), -0.32, 0), Vector3.ZERO, 0.0, 0.5, 0.4), root)
	var spans := maxi(1, int(round(length / 2.6)))
	for i in spans + 1:
		var z := -length * 0.5 + length * float(i) / spans
		gen.add_deco(Mk.box(Vector3(width, 0.1, 0.12), STEEL.darkened(0.3), Vector3(0, -0.2, z), Vector3.ZERO, 0.0, 0.5, 0.4), root)
		if r.randf() < 0.55:
			var side := -1.0 if r.randf() < 0.5 else 1.0
			gen.add_deco(Mk.cyl(0.03, r.randf_range(0.8, 1.9), VINE, Vector3(side * (width * 0.5 + 0.05), -0.9, z), Vector3.ZERO, -1.0, 5), root)
			gen.add_deco(Mk.sphere(r.randf_range(0.13, 0.22), Mk.vary(MOSS, r, 0.08), Vector3(side * (width * 0.5 + 0.02), -0.15, z), 6), root)
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a structure (glass stub or scrapyard) and a bent street lamp
	var side := -1.0 if r.randf() < 0.5 else 1.0
	if r.randf() < 0.5:
		_glass_stub(gen, st, Vector3(side * (hx - 1.7), 0, -hz + 1.7))
	else:
		_scrapyard(gen, st, Vector3(side * (hx - 1.6), 0, -hz + 1.6))
	_lamp(gen, st, Vector3(-side * (hx - 0.8), 0, -hz + 0.9), -side)
	# broken robots lying along the sides; one always, a second half the time
	_broken_robot(gen, st, Vector3(-side * (hx - 1.2), 0, r.randf_range(-0.5, hz - 2.5)), r.randf_range(-30.0, 30.0), r.randi() % 2 == 0)
	if r.randf() < 0.5:
		_broken_robot(gen, st, Vector3(side * (hx - 1.1), 0, r.randf_range(0.5, hz - 2.0)), r.randf_range(150.0, 210.0), r.randi() % 2 == 0)
	# planters near the front corners, overgrown
	for sx in [-1.0, 1.0]:
		_planter(gen, st, Vector3(sx * (hx - 0.6), 0, hz - 0.7))
	# rubble: small broken concrete along the back edge and sides
	for i in 6:
		var p := Vector3(lerpf(-hx + 1.5, hx - 1.5, r.randf()), 0, -hz + r.randf_range(0.25, 0.7))
		if i >= 4:
			p = Vector3((hx - 0.4) * (-1.0 if i == 4 else 1.0), 0, r.randf_range(-hz + 2.5, hz - 2.0))
		var s := Vector3(r.randf_range(0.25, 0.6), r.randf_range(0.12, 0.3), r.randf_range(0.25, 0.5))
		gen.add_deco(Mk.box(s, Mk.vary(CONCRETE_DARK, r, 0.06), p + Vector3.UP * s.y * 0.4, Vector3(r.randf_range(-12, 12), r.randf_range(0, 180), r.randf_range(-12, 12))), st)
	# weeds pushing through the cracks
	for i in 5:
		var q := Vector3(r.randf_range(-hx + 0.6, hx - 0.6), 0, r.randf_range(-hz + 0.8, hz - 0.8))
		gen.add_deco(Mk.sphere(r.randf_range(0.1, 0.18), Mk.vary(MOSS, r, 0.08), q + Vector3.UP * 0.05, 6), st)
	# vines hanging off the roof edge
	for i in 5:
		var a := r.randf() * TAU
		var p2 := Vector3(cos(a) * hx, -0.3, sin(a) * hz)
		gen.add_deco(Mk.cyl(0.04, r.randf_range(1.2, 3.2), VINE, p2 + Vector3.DOWN * 1.1, Vector3.ZERO, -1.0, 5), st)


## A broken robot lying on its side: rusty torso, a head, three limbs, one dead eye and
## one flickering. Deco only, low (under 0.8 m), tagged "broken_robot".
func _broken_robot(gen: LevelGen, st: Station, p: Vector3, yaw: float, big: bool) -> void:
	var r := gen.rng
	var s := 1.25 if big else 0.85
	var root := Node3D.new()
	root.position = p
	root.rotation_degrees.y = yaw
	root.set_meta("broken_robot", true)
	gen.add_deco(root, st)
	var body := Mk.vary(RUST, r, 0.05)
	root.add_child(Mk.box(Vector3(0.8, 0.5, 0.6) * s, body, Vector3(0, 0.28 * s, 0), Vector3(0, 0, 14), 0.0, 0.6, 0.4))
	root.add_child(Mk.box(Vector3(0.84, 0.1, 0.4) * s, RUST_DARK, Vector3(0.0, 0.5 * s, 0.05), Vector3(0, 0, 14), 0.0, 0.6, 0.4))
	root.add_child(Mk.sphere(0.26 * s, Mk.vary(body, r, 0.04), Vector3(-0.62 * s, 0.22 * s, 0.05), 8, 0.0, 0.6, 0.4))
	root.add_child(Mk.box(Vector3(0.1, 0.07, 0.04) * s, Color("1c2024"), Vector3(-0.8 * s, 0.26 * s, 0.24 * s)))
	_put(root, Mk.glowing(Mk.box(Vector3(0.1, 0.07, 0.04) * s, Color("ff6a3a")), Color("ff6a3a"), 1.4), Vector3(-0.8 * s, 0.26 * s, -0.12 * s))
	root.add_child(Mk.cyl(0.09 * s, 0.9 * s, RUST_DARK, Vector3(0.1 * s, 0.1 * s, 0.55 * s), Vector3(0, 0, 90), -1.0, 6, 0.0, 0.6, 0.4))
	root.add_child(Mk.cyl(0.08 * s, 0.7 * s, RUST_DARK, Vector3(0.45 * s, 0.1 * s, -0.5 * s), Vector3(0, 25, 80), -1.0, 6, 0.0, 0.6, 0.4))
	root.add_child(Mk.cyl(0.11 * s, 0.75 * s, body, Vector3(0.7 * s, 0.14 * s, 0.2 * s), Vector3(0, -20, 90), -1.0, 6, 0.0, 0.6, 0.4))
	# a green clump already growing in the chest
	root.add_child(Mk.sphere(0.2 * s, Mk.vary(MOSS, r, 0.08), Vector3(0.05 * s, 0.58 * s, 0.1), 6))


## Glass tower stub: a 5-7 m glass box on a steel frame, snapped off at the top, with
## one lit window strip and plants on the broken edge. Near piece: real alpha glass.
func _glass_stub(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	var h := r.randf_range(5.0, 7.0)
	var w := 1.9
	var root := Node3D.new()
	root.position = p
	root.rotation_degrees.y = r.randf_range(-15.0, 15.0)
	root.set_meta("tower_stub", true)
	gen.add_deco(root, st)
	var glass := Mk.mat(GLASS, 0.0, 0.1, 0.3)
	var m1 := Mk.box(Vector3(w, h * 0.68, w), Color.WHITE, Vector3(0, h * 0.34, 0))
	m1.material_override = glass
	m1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m1)
	var m2 := Mk.box(Vector3(w * 0.5, h * 0.3, w), Color.WHITE, Vector3(-w * 0.25, h * 0.68 + h * 0.15, 0))
	m2.material_override = glass
	m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m2)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var ph := h * 0.98 if (sx < 0.0 or sz < 0.0) else h * 0.66
			root.add_child(Mk.box(Vector3(0.12, ph, 0.12), STEEL, Vector3(sx * w * 0.5, ph * 0.5, sz * w * 0.5), Vector3.ZERO, 0.0, 0.4, 0.5))
	for k in 3:
		root.add_child(Mk.box(Vector3(w + 0.1, 0.1, w + 0.1), STEEL.darkened(0.15), Vector3(0, 0.05 + k * h * 0.3, 0), Vector3.ZERO, 0.0, 0.4, 0.5))
	_put(root, Mk.glowing(Mk.box(Vector3(w * 0.8, 0.14, 0.04), LIT), LIT, 2.4), Vector3(0, h * 0.45, w * 0.5 + 0.02))
	root.add_child(Mk.sphere(0.34, Mk.vary(MOSS, r, 0.06), Vector3(-w * 0.5, h * 0.66, w * 0.3), 7))
	root.add_child(Mk.sphere(0.26, Mk.vary(MOSS, r, 0.06), Vector3(w * 0.5, h * 0.6, -w * 0.2), 7))
	root.add_child(Mk.cyl(0.04, h * 0.5, VINE, Vector3(w * 0.5 + 0.06, h * 0.38, w * 0.1), Vector3.ZERO, -1.0, 5))


## Robot scrapyard: 6-10 loose robot parts piled in the corner.
func _scrapyard(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	var root := Node3D.new()
	root.position = p
	root.set_meta("scrapyard", true)
	gen.add_deco(root, st)
	var n := 6 + (r.randi() % 5)
	for i in n:
		var q := Vector3(r.randf_range(-0.9, 0.9), 0.0, r.randf_range(-0.9, 0.9))
		q.y = maxf(0.0, 0.7 - q.length() * 0.6) * r.randf_range(0.5, 1.0)
		var col := Mk.vary(RUST if i % 2 == 0 else RUST_DARK, r, 0.06)
		var rot := Vector3(r.randf_range(-40, 40), r.randf_range(0, 180), r.randf_range(-40, 40))
		match i % 4:
			0:
				root.add_child(Mk.box(Vector3(r.randf_range(0.4, 0.8), r.randf_range(0.3, 0.5), r.randf_range(0.3, 0.6)), col, q + Vector3.UP * 0.2, rot, 0.0, 0.6, 0.4))
			1:
				root.add_child(Mk.cyl(0.09, r.randf_range(0.6, 1.1), col, q + Vector3.UP * 0.2, rot, -1.0, 6, 0.0, 0.6, 0.4))
			2:
				root.add_child(Mk.sphere(r.randf_range(0.2, 0.3), col, q + Vector3.UP * 0.22, 7, 0.0, 0.6, 0.4))
			3:
				root.add_child(Mk.box(Vector3(0.7, 0.06, 0.5), STEEL, q + Vector3.UP * 0.12, rot, 0.0, 0.5, 0.4))
	# a dim eye lamp glowing in the pile and weeds on top
	_put(root, Mk.glowing(Mk.sphere(0.07, Color("ff6a3a"), Vector3.ZERO, 6), Color("ff6a3a"), 1.6), Vector3(0.1, 0.5, 0.4))
	root.add_child(Mk.sphere(0.3, Mk.vary(MOSS, r, 0.06), Vector3(-0.2, 0.75, -0.1), 7))


## A street lamp bent over: dark pole, tilted arm, a dead bulb or a glowing one.
func _lamp(gen: LevelGen, st: Station, p: Vector3, lean: float) -> void:
	var r := gen.rng
	gen.add_solid(Mk.cyl(0.07, 2.4, Color("4a5256"), p + Vector3.UP * 1.2, Vector3(0, 0, lean * 8.0), 0.05, 6, 0.0, 0.5, 0.5), st)
	gen.add_deco(Mk.cyl(0.05, 1.2, Color("4a5256"), p + Vector3(lean * 0.55, 2.55, 0), Vector3(0, 0, lean * -62.0), -1.0, 6, 0.0, 0.5, 0.5), st)
	if r.randf() < 0.6:
		gen.add_deco(Mk.glowing(Mk.sphere(0.14, accent, p + Vector3(lean * 1.05, 2.3, 0), 8), Color("ffe2a0"), 3.0), st)
	else:
		gen.add_deco(Mk.sphere(0.14, Color("3a4246"), p + Vector3(lean * 1.05, 2.3, 0), 8), st)
	gen.add_deco(Mk.cyl(0.02, 1.4, VINE, p + Vector3(lean * 0.08, 1.3, 0.08), Vector3.ZERO, -1.0, 4), st)


func _planter(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	gen.add_deco(Mk.box(Vector3(0.9, 0.4, 0.5), CONCRETE_DARK, p + Vector3.UP * 0.2), st)
	for i in 3:
		gen.add_deco(Mk.sphere(r.randf_range(0.18, 0.3), Mk.vary(MOSS, r, 0.1), p + Vector3((i - 1) * 0.3, 0.5, r.randf_range(-0.1, 0.1)), 6), st)
	gen.add_deco(Mk.sphere(0.07, Color("ffd34d") if r.randf() < 0.5 else Color("ff8ab0"), p + Vector3(r.randf_range(-0.3, 0.3), 0.72, 0), 6, 0.3), st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	# the street level far below: cracked asphalt
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	floor_mi.mesh = pm
	floor_mi.material_override = Mk.mat(Color("6a6e6a"), 0.0, 0.9, 0.0)
	floor_mi.position = Vector3(c.x, sea_y, c.z)
	gen.add_deco(floor_mi)
	var rise := maxf(0.0, c.y - sea_y)
	# near ring: tall glass towers with floor bands, lit strips, snapped tops and plants
	for i in 16:
		var a := i * TAU / 16.0 + r.randf_range(-0.12, 0.12)
		var w := r.randf_range(10.0, 20.0)
		var d := reach + w + r.randf_range(6.0, 40.0)
		var h := rise + r.randf_range(14.0, 56.0)
		_tower(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), w, r.randf_range(10.0, 20.0), h, true)
	# far ring: taller, simple towers (one box each, plus a lit strip on some)
	for i in 22:
		var a := i * TAU / 22.0 + r.randf_range(-0.1, 0.1)
		var w := r.randf_range(14.0, 28.0)
		var d := maxf(r.randf_range(130.0, 230.0), reach + w + r.randf_range(50.0, 90.0))   # behind the near ring
		var h := rise + r.randf_range(30.0, 80.0)
		_tower(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), w, r.randf_range(14.0, 26.0), h, false)
	# a fallen giant robot, half buried in the plain
	var ga := r.randf() * TAU
	_giant_robot(gen, Vector3(c.x + cos(ga) * (reach + 110.0), sea_y, c.z + sin(ga) * (reach + 110.0)), -rad_to_deg(ga) + 90.0)
	# warm hazy clouds
	for i in 6:
		var a := r.randf() * TAU
		var d := r.randf_range(60.0, 160.0)
		var cl := Spinner.new(Vector3(0, 0.01, 0), 0.0)
		cl.position = Vector3(c.x + cos(a) * d, r.randf_range(60.0, 95.0), c.z + sin(a) * d)
		gen.add_deco(cl)
		for k in 3:
			var puff := Mk.sphere(r.randf_range(3.0, 6.0), Color(1.0, 0.93, 0.82, 0.88), Vector3(k * 4.0 - 4.0, r.randf_range(-1, 1), r.randf_range(-2, 2)), 10, 0.2)
			puff.scale = Vector3(1, 0.5, 1)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.add_child(puff)
	# drifting dust and seeds in the golden light: one emitter, 40 particles
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(bs.x * 0.5 + 12.0, 6.0, bs.z * 0.5 + 12.0)
	var pq := BoxMesh.new()
	pq.size = Vector3(0.07, 0.07, 0.07)
	p.mesh = pq
	p.material_override = Mk.mat(Color("ffe6b0"), 0.6, 0.8, 0.0)
	p.direction = Vector3(0.5, 0.15, 0.2)
	p.spread = 40.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.7
	p.gravity = Vector3(0.0, 0.02, 0.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(c.x, c.y + 6.0, c.z)
	p.name = "Dust"
	gen.add_deco(p)


## A backdrop tower: one teal glass box (named "Tower", opaque to save fill rate). A near
## one also gets floor bands, lit strips, a snapped-off top and green clumps.
func _tower(gen: LevelGen, base: Vector3, w: float, dp: float, h: float, near: bool) -> void:
	var r := gen.rng
	var yaw := r.randf_range(0.0, 90.0)
	var col := Mk.vary(TOWER_TEAL, r, 0.07)
	var t := Mk.box(Vector3(w, h, dp), col, base + Vector3.UP * h * 0.5, Vector3(0, yaw, 0), 0.0, 0.2, 0.45)
	t.set_meta("tower", true)
	gen.add_deco(t)
	var broken := r.randf() < 0.4
	if not near:
		if r.randf() < 0.5:
			var s := Mk.glowing(Mk.box(Vector3(w * 1.02, 0.9, dp * 1.02), LIT), LIT, 1.6)
			s.position = base + Vector3.UP * h * r.randf_range(0.3, 0.8)
			s.rotation_degrees.y = yaw
			gen.add_deco(s)
		return
	# floor bands in darker steel (wrap the whole tower)
	var bands := 3 + (r.randi() % 3)
	for k in bands:
		var y := h * (k + 1.0) / (bands + 1.0)
		gen.add_deco(Mk.box(Vector3(w + 0.4, 0.8, dp + 0.4), STEEL.darkened(0.25), base + Vector3.UP * y, Vector3(0, yaw, 0), 0.0, 0.4, 0.5))
	# a few lit window strips
	for k in 2:
		var s := Mk.glowing(Mk.box(Vector3(w * 1.02, 0.9, dp * 1.02), LIT), LIT, 1.8)
		s.position = base + Vector3.UP * h * r.randf_range(0.25, 0.85)
		s.rotation_degrees.y = yaw
		gen.add_deco(s)
	# green overgrowth: big clumps up the face and on the roof
	var top := base + Vector3.UP * h
	for k in 3:
		var off := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(r.randf_range(-w, w) * 0.45, 0, r.randf_range(-dp, dp) * 0.45)
		var cy := h * (1.0 if k == 0 else r.randf_range(0.45, 0.9))
		gen.add_deco(Mk.sphere(r.randf_range(2.0, 4.0), Mk.vary(MOSS, r, 0.08), base + off + Vector3.UP * cy, 7))
	if broken:
		# the top is snapped off: a tilted jagged slab and a hanging steel beam
		gen.add_deco(Mk.box(Vector3(w * 0.55, 3.0, dp * 0.6), col.darkened(0.15), top + Vector3(w * 0.12, 1.2, 0), Vector3(0, yaw, r.randf_range(10.0, 22.0)), 0.0, 0.3, 0.4))
		gen.add_deco(Mk.cyl(0.4, 9.0, STEEL, top + Vector3(-w * 0.3, 3.0, dp * 0.2), Vector3(0, 0, r.randf_range(-24.0, 24.0)), -1.0, 5, 0.0, 0.5, 0.5))


## A giant robot lying on its back in the plain, half buried: body, head, a raised arm.
func _giant_robot(gen: LevelGen, base: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = base
	g.rotation_degrees.y = yaw
	gen.add_deco(g)
	var body := Color("8a6a50")
	g.add_child(Mk.box(Vector3(34.0, 14.0, 20.0), body, Vector3(0, 3.0, 0), Vector3(0, 0, -8), 0.0, 0.7, 0.4))
	g.add_child(Mk.sphere(8.5, body.lightened(0.05), Vector3(-24.0, 5.0, 2.0), 10, 0.0, 0.7, 0.4))
	_put(g, Mk.glowing(Mk.sphere(1.6, Color("ff6a3a"), Vector3.ZERO, 8), Color("ff6a3a"), 1.4), Vector3(-30.0, 8.0, 5.5))
	g.add_child(Mk.cyl(3.2, 30.0, RUST_DARK, Vector3(14.0, 14.0, -14.0), Vector3(0, 0, -62), -1.0, 8, 0.0, 0.7, 0.4))
	g.add_child(Mk.cyl(3.0, 26.0, RUST_DARK, Vector3(24.0, -1.0, 16.0), Vector3(0, 30, 90), -1.0, 8, 0.0, 0.7, 0.4))
	g.add_child(Mk.sphere(5.0, MOSS, Vector3(4.0, 11.0, 2.0), 7))
	g.add_child(Mk.sphere(3.5, MOSS.lightened(0.1), Vector3(-14.0, 10.5, -4.0), 7))


func _put(parent: Node3D, n: Node3D, pos: Vector3) -> void:
	n.position = pos
	parent.add_child(n)
