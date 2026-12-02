extends BiomeDef
## Aurora Fjord: a night-blue arctic fjord under a green aurora. Platforms are ice-capped rock
## (white tops, blue-grey sides), bridges are wooden with rope and snow. Far scenery: sharp
## snow-capped mountains, pine forests on rocky headlands, geothermal greenhouse domes glowing
## warm orange, a frozen sea, drifting aurora curtains and falling snow.

const SNOW := Color("eef5fb")
const ICE := Color("bfe3f2")
const ROCK := Color("5b6e86")
const ROCK_DARK := Color("3f4f66")
const PINE := Color("1f5148")
const PINE_LIGHT := Color("2f6f5a")
const WARM := Color("ff9a3c")
const AURORA_GREEN := Color("5dffa8")
const AURORA_TEAL := Color("4fe6ff")
const AURORA_VIOLET := Color("a77bff")
const TRUNK := Color("5a4030")


func _init() -> void:
	id = "fjord"
	display_name = "Aurora Fjord"
	description = "Ice-capped rock and snowy pines under a green aurora, with warm geothermal domes glowing over a frozen sea."
	min_level = 18
	music = "music_fjord"
	sky_top = Color("0a1a40")
	sky_horizon = Color("2f9aa0")
	ground_bottom = Color("0c1a2c")
	sun_color = Color("b7d6ff")
	sun_energy = 0.6
	sun_pitch = -28.0
	sun_yaw = -40.0
	ambient_energy = 0.85
	fog_color = Color("3d6f93")
	fog_density = 0.0045
	top_color = SNOW
	side_color = Color("5c6f86")
	rim_color = Color("a9c3d6")
	plank_color = Color("8a6a4a")
	accent = Color("ffb15a")


## Moon-blue ambient light instead of sky ambient (the sky is dark), and a little more glow.
func make_environment() -> Environment:
	var env := super.make_environment()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7a9fe0")
	env.ambient_light_energy = ambient_energy
	env.glow_intensity = 0.9
	env.adjustment_saturation = 1.12
	return env


## Ice-capped rock: blue-grey cliff, white snow cap, an ice lip and icicles on the long edges.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(Vector3(size.x, size.y, size.z), Mk.vary(side_color, r, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0)), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.015), Vector3(0, -0.15, 0)), root)
	# an ice lip just under the snow, and two darker rock bands
	gen.add_deco(Mk.box(Vector3(size.x + 0.32, 0.16, size.z + 0.32), ICE, Vector3(0, -0.36, 0), Vector3.ZERO, 0.0, 0.2, 0.0), root)
	for i in 2:
		gen.add_deco(Mk.box(Vector3(size.x + 0.06, 0.12, size.z + 0.06), Mk.vary(ROCK_DARK, r, 0.03), Vector3(0, -0.15 - size.y * (0.38 + 0.3 * i), 0)), root)
	# icicles hanging under the front and back edges
	for sz in [-1.0, 1.0]:
		for i in 4:
			var x := lerpf(-size.x * 0.5 + 0.5, size.x * 0.5 - 0.5, (i + r.randf_range(0.2, 0.8)) / 4.0)
			var l := r.randf_range(0.35, 0.9)
			gen.add_deco(Mk.cone(0.07, l, Color(0.78, 0.92, 1.0, 0.85), Vector3(x, -0.45 - l * 0.5, sz * (size.z * 0.5 + 0.12)), Vector3(180, 0, 0), 5, 0.35), root)
	gen.add_deco(Mk.cone(minf(size.x, size.z) * 0.42, size.y * 1.7, side_color.darkened(0.3), Vector3(0, -size.y - size.y * 0.85, 0), Vector3(180, 0, 0), 6), root)
	return root


## The default wooden bridge with ropes (plank_color is wood), plus snow lying on the deck.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var r := gen.rng
	var length := (b - a).length()
	var n := maxi(2, int(length / 1.3))
	for i in n:
		var z := -length * 0.5 + (i + 0.5) * length / n + r.randf_range(-0.2, 0.2)
		var sw := r.randf_range(0.5, width - 0.5)
		var px := r.randf_range(-width * 0.5 + sw * 0.5 + 0.05, width * 0.5 - sw * 0.5 - 0.05)
		gen.add_deco(Mk.box(Vector3(sw, 0.04, r.randf_range(0.45, 0.95)), Mk.vary(SNOW, r, 0.01), Vector3(px, 0.07, z)), root)
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a snowy pine, and a pine or a geothermal vent
	_pine(gen, st, Vector3(-hx + 1.0, 0, -hz + 1.0), r.randf_range(0.85, 1.2))
	if r.randf() < 0.5:
		_vent(gen, st, Vector3(hx - 1.1, 0, -hz + 1.1))
	else:
		_pine(gen, st, Vector3(hx - 1.0, 0, -hz + 1.0), r.randf_range(0.8, 1.1))
	# sides: snow drifts, ice crystals (low) and a lantern post
	for side in [-1.0, 1.0]:
		for k in 3:
			var z := lerpf(hz - 1.0, -hz + 2.5, k / 2.0) + r.randf_range(-0.4, 0.4)
			var drift := Mk.sphere(r.randf_range(0.45, 0.75), Mk.vary(SNOW, r, 0.01), Vector3(side * (hx - 0.3), -0.06, z), 8)
			drift.scale = Vector3(1.4, 0.3, 1.0)
			gen.add_deco(drift, st)
		_crystals(gen, st, Vector3(side * (hx - 0.5), 0, r.randf_range(-hz + 3.0, hz - 2.5)))
	_lamp(gen, st, Vector3((-1.0 if r.randf() < 0.5 else 1.0) * (hx - 0.5), 0, hz - 0.7))
	# snow-capped rim stones along the back edge
	for i in 5:
		var x := lerpf(-hx + 2.0, hx - 2.0, i / 4.0)
		var s := Vector3(r.randf_range(0.5, 0.9), r.randf_range(0.2, 0.4), 0.5)
		var rot := Vector3(0, r.randf_range(-20, 20), 0)
		gen.add_deco(Mk.box(s, Mk.vary(rim_color.darkened(0.25), r, 0.04), Vector3(x, 0.1, -hz + 0.3), rot), st)
		gen.add_deco(Mk.box(Vector3(s.x + 0.04, 0.06, s.z + 0.04), SNOW, Vector3(x, 0.1 + s.y * 0.5, -hz + 0.3), rot), st)
	# icicles hanging off the side edges
	for i in 4:
		var side: float = -1.0 if r.randf() < 0.5 else 1.0
		var l := r.randf_range(0.5, 1.2)
		gen.add_deco(Mk.cone(0.06, l, Color(0.78, 0.92, 1.0, 0.85), Vector3(side * (hx + 0.12), -0.5 - l * 0.5, r.randf_range(-hz + 1.0, hz - 1.0)), Vector3(180, 0, 0), 5, 0.35), st)


## A pine: solid trunk, three stacked cones and a snow cone on top. p = station-local foot.
func _pine(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	var r := gen.rng
	gen.add_solid(Mk.cyl(0.15 * s, 1.0 * s, TRUNK, p + Vector3.UP * 0.5 * s, Vector3.ZERO, 0.12 * s, 6), st)
	for i in 3:
		var rad := (1.0 - 0.24 * i) * s * 0.85
		var h := 1.15 * s
		gen.add_deco(Mk.cone(rad, h, Mk.vary(PINE if i % 2 == 0 else PINE_LIGHT, r, 0.04), p + Vector3.UP * ((0.8 + 0.75 * i) * s + h * 0.5), Vector3.ZERO, 8), st)
	gen.add_deco(Mk.cone(0.2 * s, 0.4 * s, SNOW, p + Vector3.UP * (2.45 * s + 0.4 * s), Vector3.ZERO, 8), st)


## A small geothermal vent: a rock mound with a glowing orange dome and two puffs of steam.
func _vent(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_deco(Mk.cyl(0.6, 0.35, ROCK_DARK, p + Vector3.UP * 0.17, Vector3.ZERO, 0.45, 7), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.4, WARM, p + Vector3.UP * 0.3, 10), Color("ff9a3c"), 1.8), st)
	var steam := Spinner.new(Vector3.ZERO, 0.12)
	steam.position = p + Vector3.UP * 0.9
	gen.add_deco(steam, st)
	steam.add_child(Mk.sphere(0.18, Color(1, 1, 1, 0.5), Vector3.ZERO, 6, 0.2))
	steam.add_child(Mk.sphere(0.13, Color(1, 1, 1, 0.4), Vector3(0.05, 0.35, 0), 6, 0.2))


## Three low glowing ice crystals leaning a little (all under 0.6 m, out of the line of fire).
func _crystals(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	for i in 3:
		var l := r.randf_range(0.3, 0.55)
		var q := p + Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.2, 0.2))
		gen.add_deco(Mk.cone(0.1, l, Color("9fe6ff"), q + Vector3.UP * l * 0.5, Vector3(r.randf_range(-15, 15), 0, r.randf_range(-15, 15)), 5, 1.2), st)


func _lamp(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.05, 1.8, Color("3f4a58"), p + Vector3.UP * 0.9, Vector3.ZERO, -1.0, 6), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.15, accent, p + Vector3.UP * 1.9), Color("ffc27a"), 3.0), st)
	gen.add_deco(Mk.cone(0.22, 0.16, SNOW, p + Vector3.UP * 2.07, Vector3.ZERO, 8), st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	# the frozen sea: a pale, glossy plane with ice floes
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	sea.mesh = pm
	sea.material_override = Mk.mat(Color("b9d6e8"), 0.0, 0.12, 0.1)
	sea.position = Vector3(c.x, sea_y, c.z)
	sea.name = "FrozenSea"
	gen.add_deco(sea)
	for i in 14:
		var a := r.randf() * TAU
		var d := r.randf_range(40.0, 160.0)
		var fl := Mk.cyl(r.randf_range(4.0, 12.0), 0.5, Color("dcedf7"), Vector3(c.x + cos(a) * d, sea_y + 0.2, c.z + sin(a) * d), Vector3.ZERO, -1.0, 9, 0.0, 0.2, 0.0)
		fl.rotation.y = r.randf() * TAU
		gen.add_deco(fl)
	# a ring of sharp mountains with snow caps
	for i in 16:
		var a := i * TAU / 16.0 + r.randf_range(-0.12, 0.12)
		var d := r.randf_range(130.0, 190.0)
		var h := r.randf_range(60.0, 130.0)
		var rb := r.randf_range(28.0, 55.0)
		d = maxf(d, reach + 95.0 + rb)   # outside the headlands (up to reach + 90) and the domes
		var base := Vector3(c.x + cos(a) * d, sea_y - 2.0, c.z + sin(a) * d)
		var m := Mk.cone(rb, h, Mk.vary(ROCK_DARK, r, 0.05), base + Vector3.UP * h * 0.5, Vector3.ZERO, 5)
		m.set_meta("fjord", "mountain")
		gen.add_deco(m)
		gen.add_deco(Mk.cone(rb * 0.4, h * 0.38, SNOW, base + Vector3.UP * (h - h * 0.19), Vector3.ZERO, 5))
	# rocky headlands with pine forests, outside the level
	var heads: Array = []   # [foot position, footprint radius]
	for i in 6:
		var a := r.randf() * TAU
		var d := reach + r.randf_range(12.0, 60.0)
		var hp := Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d)
		var hr := r.randf_range(14.0, 20.0)
		_headland(gen, hp, hr)
		heads.append([hp, hr * 1.5])
	# geothermal greenhouse domes on the flat frozen sea, glowing warm orange; never on a
	# headland slope (PLAN 1.7: buildings stand on a flat footing). 10 tries, else skipped.
	for i in 4:
		var rad := r.randf_range(6.0, 10.0)
		var dp := Vector3.INF
		for t in 10:
			var a := r.randf() * TAU
			var d := reach + r.randf_range(8.0, 50.0)
			var q := Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d)
			var clear := true
			for hd in heads:
				if q.distance_to(hd[0]) < float(hd[1]) + rad * 1.25 + 2.0:
					clear = false
			if clear:
				dp = q
				break
		if dp != Vector3.INF:
			_dome(gen, dp, rad)
	_aurora(gen, c)
	_snow(gen, c, bs)
	# a pale moon, low in the sky
	var ma := r.randf() * TAU
	gen.add_deco(Mk.glowing(Mk.sphere(9.0, Color("dff0ff"), Vector3(c.x + cos(ma) * 230.0, 105.0, c.z + sin(ma) * 230.0), 16), Color("dff0ff"), 2.5))


## A rocky headland (truncated cone with a snow top) with a stand of big pines on it.
func _headland(gen: LevelGen, base: Vector3, rad: float) -> void:
	var r := gen.rng
	var h := r.randf_range(22.0, 30.0)
	gen.add_deco(Mk.cyl(rad * 1.5, h, Mk.vary(ROCK, r, 0.04), base + Vector3.UP * h * 0.5, Vector3.ZERO, rad, 8))
	var top := base + Vector3.UP * h
	gen.add_deco(Mk.cyl(rad + 0.3, 0.8, SNOW, top + Vector3.UP * 0.4, Vector3.ZERO, -1.0, 8))
	for i in 5:
		var a := r.randf() * TAU
		var d := r.randf_range(0.0, rad * 0.8)
		var ph := r.randf_range(8.0, 13.0)
		var pp := top + Vector3(cos(a) * d, 0.8, sin(a) * d)
		gen.add_deco(Mk.cyl(0.4, ph * 0.3, TRUNK, pp + Vector3.UP * ph * 0.15, Vector3.ZERO, -1.0, 5))
		for k in 3:
			var pr := ph * (0.3 - 0.07 * k)
			gen.add_deco(Mk.cone(pr, ph * 0.38, Mk.vary(PINE if k % 2 == 0 else PINE_LIGHT, r, 0.04), pp + Vector3.UP * (ph * (0.26 + 0.24 * k) + ph * 0.19), Vector3.ZERO, 7))
		gen.add_deco(Mk.cone(ph * 0.06, ph * 0.14, SNOW, pp + Vector3.UP * ph * 0.99, Vector3.ZERO, 7))


## A geothermal greenhouse dome: rock base, glowing orange glass, steel ribs, a steaming chimney.
func _dome(gen: LevelGen, base: Vector3, rad: float) -> void:
	gen.add_deco(Mk.cyl(rad * 1.25, 3.0, ROCK_DARK, base + Vector3.UP * 1.5, Vector3.ZERO, rad * 1.02, 9))
	var glass := Mk.glowing(Mk.sphere(rad, WARM, base + Vector3.UP * 3.0, 14), Color(1.0, 0.62, 0.25, 0.85), 1.5)
	glass.set_meta("fjord", "dome")
	gen.add_deco(glass)
	for k in 3:
		gen.add_deco(Mk.torus(rad - 0.15, rad + 0.15, Color("4a4038"), base + Vector3.UP * 3.0, Vector3(90, k * 60.0, 0), 0.0, 0.6, 0.4))
	var chim := base + Vector3(rad * 1.1, 0, rad * 0.4)
	gen.add_deco(Mk.cyl(0.6, 6.0, Color("6b6258"), chim + Vector3.UP * 3.0, Vector3.ZERO, 0.45, 8))
	var steam := Spinner.new(Vector3.ZERO, 0.8)
	steam.position = chim + Vector3.UP * 7.2
	gen.add_deco(steam)
	steam.add_child(Mk.sphere(1.3, Color(1, 1, 1, 0.45), Vector3.ZERO, 8, 0.2))
	steam.add_child(Mk.sphere(1.0, Color(1, 1, 1, 0.35), Vector3(0.6, 1.6, 0), 8, 0.2))


## Aurora curtains: long wavy ribbons of thin glowing boxes high in the sky, drifting slowly
## around the level (each ribbon is one Spinner; the boxes are translucent, alpha 0.35).
func _aurora(gen: LevelGen, c: Vector3) -> void:
	var r := gen.rng
	var cols := [AURORA_GREEN, AURORA_TEAL, AURORA_GREEN, AURORA_VIOLET]
	for k in 4:
		var col: Color = cols[k]
		var rib := Spinner.new(Vector3(0, r.randf_range(0.004, 0.009) * (1.0 if k % 2 == 0 else -1.0), 0))
		rib.position = Vector3(c.x, 0.0, c.z)
		gen.add_deco(rib)
		var a0 := r.randf() * TAU
		var span := r.randf_range(1.2, 1.8)
		var dist := r.randf_range(95.0, 140.0)
		var y := r.randf_range(42.0, 60.0)
		var segs := 12
		for j in segs:
			var t := j / float(segs - 1)
			var a := a0 + t * span
			var wave := sin(t * TAU * 1.5 + k)
			var dd := dist + wave * 8.0
			var h := 12.0 + 24.0 * sin(t * PI) * r.randf_range(0.8, 1.1)
			var chord := dd * span / segs * 1.2
			var seg := Mk.glowing(Mk.box(Vector3(chord, h, 0.4), col), Color(col.r, col.g, col.b, 0.35), 1.5)
			seg.set_meta("fjord", "aurora")
			seg.position = Vector3(cos(a) * dd, y + wave * 5.0 + h * 0.5, sin(a) * dd)
			seg.rotation.y = -a - PI * 0.5
			rib.add_child(seg)


## Falling snow: one box emitter over the whole level, quads that always face the camera.
func _snow(gen: LevelGen, c: Vector3, bs: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "Snowfall"
	p.amount = 280
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(minf(bs.x * 0.5 + 14.0, 40.0), 0.5, minf(bs.z * 0.5 + 14.0, 40.0))
	p.direction = Vector3(0.15, -1.0, 0.05)
	p.spread = 12.0
	p.gravity = Vector3(0, -0.4, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.local_coords = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.9)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	q.material = mat
	p.mesh = q
	p.position = Vector3(c.x, c.y + 12.0, c.z)
	gen.add_deco(p)
