extends BiomeDef
## Sky Reef: a sunset sky full of floating coral islands. Platforms are coral rock (pink and
## orange tops, purple sides), bridges are kelp ropes with shell planks. Far scenery: giant glowing
## jellyfish balloons, coral spires on drifting islands, manta gliders circling, a sea of clouds
## below instead of water, a low sun disc and scattered bioluminescent spots.

const CORAL_PINK := Color("ff7f9c")
const CORAL_ORANGE := Color("ff9a4d")
const CORAL_RED := Color("e8526a")
const PURPLE := Color("6d4a9c")
const PURPLE_DARK := Color("4a3377")
const SHELL := Color("f6dcc6")
const KELP := Color("3f8f5f")
const KELP_DARK := Color("2c6b50")
const CLOUD_PINK := Color("ffd2d8")
const CLOUD_WHITE := Color("fff1ee")
const JELLY_COLORS: Array[Color] = [Color("ff7bd0"), Color("7be8ff"), Color("b58cff"), Color("ffb36b")]


func _init() -> void:
	id = "reef"
	display_name = "Sky Reef"
	description = "Floating coral islands at sunset, with glowing jellyfish balloons, manta gliders and a sea of clouds below."
	min_level = 30
	music = "music_reef"
	sky_top = Color("3d3a96")
	sky_horizon = Color("ffb089")
	ground_bottom = Color("7a4a7e")
	sun_color = Color("ffb27d")
	sun_energy = 1.2
	sun_pitch = -12.0
	sun_yaw = -35.0
	ambient_energy = 1.0
	fog_color = Color("f4a9a4")
	fog_density = 0.0048
	top_color = CORAL_PINK
	side_color = PURPLE
	rim_color = Color("5f9a6a")
	plank_color = Color("e0b290")
	accent = Color("7be8ff")


## Warmer, more saturated look and a stronger glow so the jellyfish and spots bloom at dusk.
func make_environment() -> Environment:
	var env := super.make_environment()
	env.glow_intensity = 0.95
	env.adjustment_saturation = 1.15
	return env


## Coral rock: purple cliff, pink coral top with an orange lip, coral fingers hanging below.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(Vector3(size.x, size.y, size.z), Mk.vary(side_color, r, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0)), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.03), Vector3(0, -0.15, 0)), root)
	# an orange lip and a darker purple band
	gen.add_deco(Mk.box(Vector3(size.x + 0.3, 0.14, size.z + 0.3), CORAL_ORANGE, Vector3(0, -0.34, 0)), root)
	gen.add_deco(Mk.box(Vector3(size.x + 0.06, 0.14, size.z + 0.06), PURPLE_DARK, Vector3(0, -0.15 - size.y * 0.6, 0)), root)
	# coral fingers hanging under the long edges
	for sz in [-1.0, 1.0]:
		for i in 4:
			var x := lerpf(-size.x * 0.5 + 0.6, size.x * 0.5 - 0.6, (i + r.randf_range(0.2, 0.8)) / 4.0)
			var l := r.randf_range(0.5, 1.3)
			var col := CORAL_PINK if r.randf() < 0.5 else CORAL_ORANGE
			gen.add_deco(Mk.cone(0.11, l, col, Vector3(x, -0.5 - l * 0.5, sz * (size.z * 0.5 + 0.1)), Vector3(180, 0, 0), 5), root)
	gen.add_deco(Mk.cone(minf(size.x, size.z) * 0.42, size.y * 1.7, PURPLE_DARK, Vector3(0, -size.y - size.y * 0.85, 0), Vector3(180, 0, 0), 6), root)
	return root


## The default rope bridge (kelp-green ropes, shell-coloured deck), plus scallop shells on the
## planks and a few kelp ribbons hanging under it.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var r := gen.rng
	var length := (b - a).length()
	var n := maxi(2, int(length / 1.5))
	for i in n:
		var z := -length * 0.5 + (i + 0.5) * length / n + r.randf_range(-0.2, 0.2)
		var px := r.randf_range(-width * 0.5 + 0.3, width * 0.5 - 0.3)
		var sh := Mk.sphere(0.22, SHELL if i % 2 == 0 else CORAL_PINK.lightened(0.3), Vector3(px, 0.07, z), 6)
		sh.scale = Vector3(1.0, 0.18, 0.8)
		gen.add_deco(sh, root)
	var ribbons := maxi(2, int(length / 2.5))
	for i in ribbons:
		var z := lerpf(-length * 0.4, length * 0.4, (i + 0.5) / float(ribbons))
		var l := r.randf_range(0.7, 1.4)
		gen.add_deco(Mk.box(Vector3(0.18, l, 0.03), KELP, Vector3(r.randf_range(-0.8, 0.8), -0.2 - l * 0.5, z), Vector3(0, 0, r.randf_range(-10, 10))), root)
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a coral spire and a spire or a sea fan
	_spire(gen, st, Vector3(-hx + 1.0, 0, -hz + 1.0), r.randf_range(0.9, 1.25))
	if r.randf() < 0.5:
		_sea_fan(gen, st, Vector3(hx - 1.2, 0, -hz + 1.1), r.randf_range(0.9, 1.2))
	else:
		_spire(gen, st, Vector3(hx - 1.0, 0, -hz + 1.0), r.randf_range(0.8, 1.1))
	# sides: low anemones (all under 0.5 m, out of the line of fire)
	for side in [-1.0, 1.0]:
		for k in 3:
			var z := lerpf(hz - 1.0, -hz + 2.5, k / 2.0) + r.randf_range(-0.4, 0.4)
			_anemone(gen, st, Vector3(side * (hx - 0.35), 0, z))
	_lamp(gen, st, Vector3((-1.0 if r.randf() < 0.5 else 1.0) * (hx - 0.5), 0, hz - 0.7))
	# coral nubs along the back edge
	for i in 5:
		var x := lerpf(-hx + 2.0, hx - 2.0, i / 4.0)
		var col := CORAL_ORANGE if i % 2 == 0 else CORAL_RED
		gen.add_deco(Mk.cone(r.randf_range(0.15, 0.25), r.randf_range(0.3, 0.5), col, Vector3(x, 0.2, -hz + 0.3), Vector3(r.randf_range(-12, 12), 0, r.randf_range(-12, 12)), 6), st)
	# kelp ribbons hanging off the side edges
	for i in 5:
		var side: float = -1.0 if r.randf() < 0.5 else 1.0
		var l := r.randf_range(0.9, 2.2)
		gen.add_deco(Mk.box(Vector3(0.16, l, 0.03), KELP if i % 2 == 0 else KELP_DARK, Vector3(side * (hx + 0.1), -0.4 - l * 0.5, r.randf_range(-hz + 1.0, hz - 1.0)), Vector3(0, 90, r.randf_range(-8, 8))), st)


## A coral spire: solid stem with a few branching tips. p = station-local foot.
func _spire(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	var r := gen.rng
	gen.add_solid(Mk.cyl(0.2 * s, 1.8 * s, CORAL_ORANGE, p + Vector3.UP * 0.9 * s, Vector3.ZERO, 0.12 * s, 7), st)
	gen.add_deco(Mk.cone(0.14 * s, 0.9 * s, CORAL_PINK, p + Vector3.UP * 2.2 * s, Vector3.ZERO, 7), st)
	for i in 3:
		var a := i * TAU / 3.0 + r.randf_range(-0.3, 0.3)
		var q := p + Vector3(cos(a) * 0.22 * s, 1.35 * s, sin(a) * 0.22 * s)
		gen.add_deco(Mk.cone(0.08 * s, 0.7 * s, CORAL_RED if i == 0 else CORAL_PINK, q + Vector3.UP * 0.3 * s, Vector3(sin(a) * 25.0, 0, -cos(a) * 25.0), 6), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.07 * s, Color("fff2a8"), p + Vector3.UP * 2.7 * s, 6), Color("fff2a8"), 2.5), st)


## A sea fan: a flat round fan on a short stem with an orange rim.
func _sea_fan(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	gen.add_solid(Mk.cyl(0.08 * s, 0.9 * s, PURPLE, p + Vector3.UP * 0.45 * s, Vector3.ZERO, -1.0, 6), st)
	gen.add_deco(Mk.cyl(0.8 * s, 0.05, CORAL_RED, p + Vector3.UP * 1.45 * s, Vector3(90, 0, 0), -1.0, 12), st)
	gen.add_deco(Mk.torus(0.7 * s, 0.82 * s, CORAL_ORANGE, p + Vector3.UP * 1.45 * s, Vector3(90, 0, 0)), st)


## A low anemone: a stubby cone with a ring of short glowing tips.
func _anemone(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	gen.add_deco(Mk.cone(0.2, 0.2, PURPLE_DARK, p + Vector3.UP * 0.1, Vector3(180, 0, 0), 7), st)
	var cols := [CORAL_PINK, Color("ffd34d"), Color("b58cff")]
	var col: Color = cols[r.randi() % cols.size()]
	for i in 5:
		var a := i * TAU / 5.0
		gen.add_deco(Mk.cone(0.03, 0.3, col, p + Vector3(cos(a) * 0.12, 0.3, sin(a) * 0.12), Vector3(sin(a) * 20.0, 0, -cos(a) * 20.0), 4, 0.5), st)


## A lamp: a stalk with a small glowing jelly bell.
func _lamp(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.05, 1.8, Color("5a4a7a"), p + Vector3.UP * 0.9, Vector3.ZERO, -1.0, 6), st)
	var bell := Mk.glowing(Mk.sphere(0.2, Color("ff9ae0"), p + Vector3.UP * 1.9), Color("ff9ae0"), 2.5)
	bell.scale = Vector3(1.0, 0.75, 1.0)
	gen.add_deco(bell, st)
	gen.add_deco(Mk.cone(0.2, 0.1, Color("5a4a7a"), p + Vector3.UP * 1.72, Vector3(180, 0, 0), 8), st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	# everything that floats at island height stays outside this (REVIEW P5-P9: fixed 30-95 m
	# distances put jellies, coral islands and manta orbits among the stations of big levels)
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	# the sea of clouds: a warm floor plane and big flattened white-pink puffs on it
	var floor_pl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	floor_pl.mesh = pm
	floor_pl.material_override = Mk.mat(Color("f7b3b8"), 0.0, 1.0, 0.0)
	floor_pl.position = Vector3(c.x, sea_y - 1.0, c.z)
	floor_pl.name = "CloudFloor"
	gen.add_deco(floor_pl)
	for i in 30:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * 230.0
		var rad := r.randf_range(22.0, 42.0)
		var puff := Mk.sphere(rad, CLOUD_WHITE if i % 3 != 0 else CLOUD_PINK, Vector3(c.x + cos(a) * d, sea_y + r.randf_range(-1.0, 3.0), c.z + sin(a) * d), 10, 0.25)
		puff.scale = Vector3(1.0, 0.2, 1.0)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.set_meta("reef", "cloud")
		gen.add_deco(puff)
	# a low, big sun disc on the horizon
	var sdir := Basis.from_euler(Vector3(deg_to_rad(sun_pitch), deg_to_rad(sun_yaw), 0.0)) * Vector3(0, 0, -1)
	var sun := Mk.glowing(Mk.sphere(34.0, Color("ffcf9a"), c - sdir * 380.0, 12), Color("ffcf9a"), 1.6)
	sun.set_meta("reef", "sun")
	gen.add_deco(sun)
	# giant jellyfish balloons: glowing domes with trailing tentacles, bobbing
	for i in 9:
		var a := i * TAU / 9.0 + r.randf_range(-0.25, 0.25)
		var d := maxf(r.randf_range(38.0, 95.0), reach + r.randf_range(10.0, 45.0))
		var jelly := Spinner.new(Vector3.ZERO, r.randf_range(0.8, 2.0))
		jelly.bob_speed = r.randf_range(0.35, 0.7)
		jelly.position = Vector3(c.x + cos(a) * d, r.randf_range(-4.0, 24.0), c.z + sin(a) * d)
		gen.add_deco(jelly)
		_jellyfish(jelly, JELLY_COLORS[i % JELLY_COLORS.size()], r.randf_range(3.5, 6.5))
	# floating coral islands with spires
	for i in 8:
		var a := r.randf() * TAU
		var d := maxf(r.randf_range(35.0, 80.0), reach + r.randf_range(8.0, 40.0))
		var isl := Spinner.new(Vector3.ZERO, r.randf_range(0.3, 0.8))
		isl.position = Vector3(c.x + cos(a) * d, r.randf_range(-8.0, 12.0), c.z + sin(a) * d)
		gen.add_deco(isl)
		var s := r.randf_range(2.0, 4.5)
		isl.add_child(Mk.cyl(s, 0.7, CORAL_PINK, Vector3.ZERO, Vector3.ZERO, s * 0.92, 8))
		isl.add_child(Mk.cone(s * 0.9, s * 1.8, PURPLE, Vector3(0, -s * 0.9 - 0.35, 0), Vector3(180, 0, 0), 7))
		for k in 3:
			var ka := r.randf() * TAU
			var h := r.randf_range(1.5, 3.2) * s * 0.55
			var col := CORAL_ORANGE if k % 2 == 0 else CORAL_RED
			var sp := Mk.cone(0.14 * s, h, col, Vector3(cos(ka) * s * 0.5, 0.35 + h * 0.5, sin(ka) * s * 0.5), Vector3.ZERO, 6)
			sp.set_meta("reef", "spire")
			isl.add_child(sp)
	# manta gliders circling slowly
	for i in 5:
		var a := r.randf() * TAU
		var d := maxf(r.randf_range(30.0, 80.0), reach + 34.0)   # orbit radius <= 26 m
		var orbit := Spinner.new(Vector3(0, r.randf_range(0.08, 0.16) * (1.0 if i % 2 == 0 else -1.0), 0))
		orbit.position = Vector3(c.x + cos(a) * d, r.randf_range(-6.0, 20.0), c.z + sin(a) * d)
		gen.add_deco(orbit)
		_manta(orbit, r.randf_range(14.0, 26.0), i % 2 == 0, r.randf_range(0.9, 1.4))
	# bioluminescent spots drifting in the cloud sea and on the far backdrop
	var spot_cols: Array[Color] = [Color("7be8ff"), Color("ff9ae0"), Color("b8ffcf")]
	for i in 36:
		var a := r.randf() * TAU
		var d := maxf(r.randf_range(45.0, 170.0), reach + r.randf_range(2.0, 60.0))
		var rad := 0.5 if i % 3 == 0 else (0.8 if i % 3 == 1 else 1.2)
		var col := spot_cols[i % spot_cols.size()]
		var sp := Mk.glowing(Mk.sphere(rad, col, Vector3(c.x + cos(a) * d, r.randf_range(sea_y + 1.0, 18.0), c.z + sin(a) * d), 6), col, 2.2)
		sp.set_meta("reef", "spot")
		gen.add_deco(sp)


## One jellyfish balloon under a bobbing holder: a flattened glowing dome, a pale rim and
## eight tentacles of two lengths trailing below.
func _jellyfish(holder: Node3D, col: Color, rad: float) -> void:
	var dome := Mk.glowing(Mk.sphere(rad, col, Vector3.ZERO, 10), col, 1.5)
	dome.scale = Vector3(1.0, 0.62, 1.0)
	dome.set_meta("reef", "jelly")
	holder.add_child(dome)
	holder.add_child(Mk.torus(rad * 0.92, rad * 1.02, col.lightened(0.45), Vector3(0, -rad * 0.2, 0)))
	for k in 8:
		var a := k * TAU / 8.0
		var l := rad * (2.6 if k % 2 == 0 else 1.7)
		holder.add_child(Mk.box(Vector3(0.18, l, 0.18), col.darkened(0.15), Vector3(cos(a) * rad * 0.6, -rad * 0.2 - l * 0.5, sin(a) * rad * 0.6), Vector3(sin(a) * 6.0, 0, -cos(a) * 6.0), 0.7))


## A manta glider circling a point: it sits `radius` away from the spinner and faces along the
## orbit. Flat body, two swept wings, a long tail and two head fins.
func _manta(orbit: Node3D, radius: float, topside_blue: bool, s: float) -> void:
	var m := Node3D.new()
	m.position = Vector3(radius, 0, 0)
	orbit.add_child(m)
	var back := Color("3a4a8f") if topside_blue else Color("7a3f8f")
	m.add_child(Mk.box(Vector3(1.6, 0.35, 3.0) * s, back, Vector3.ZERO))
	for side in [-1.0, 1.0]:
		m.add_child(Mk.box(Vector3(3.6, 0.1, 2.0) * s, back.lightened(0.12), Vector3(side * 2.4 * s, 0.1 * s, 0.3 * s), Vector3(0, side * -18.0, side * 10.0)))
		m.add_child(Mk.box(Vector3(0.3, 0.2, 0.9) * s, back.darkened(0.2), Vector3(side * 0.5 * s, 0, -1.8 * s)))
	m.add_child(Mk.box(Vector3(0.1, 0.1, 3.4) * s, back.darkened(0.15), Vector3(0, 0, 3.0 * s)))
	m.add_child(Mk.glowing(Mk.sphere(0.14 * s, Color("ffe6a8"), Vector3(0, 0.2 * s, -1.2 * s), 6), Color("ffe6a8"), 2.0))
