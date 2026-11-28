extends BiomeDef
## GOLD UNIT (biomes). Verdant Terraces: floating garden terraces over a bright
## lagoon, with solar arrays, wind turbines, fruit trees and a waterfall cliff.
## The reference for how much scenery a biome builds and where it puts it.


func _init() -> void:
	id = "verdant"
	display_name = "Verdant Terraces"
	description = "Floating garden terraces, solar arrays and turbines over a warm lagoon."
	min_level = 1
	music = "music_verdant"
	sky_top = Color("3f8fd0")
	sky_horizon = Color("d8efe6")
	ground_bottom = Color("2f5a46")
	sun_color = Color("fff0cc")
	sun_energy = 1.3
	sun_pitch = -40.0
	sun_yaw = -30.0
	fog_color = Color("c9e7dc")
	fog_density = 0.0055
	top_color = Color("79b85c")
	side_color = Color("8d6b4b")
	rim_color = Color("c9c0a8")
	plank_color = Color("c08f5a")
	accent = Color("f2b33d")


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a fruit tree and a solar array (they frame the robots)
	_tree(gen, st, Vector3(-hx + 1.0, 0, -hz + 1.0), r.randf_range(0.9, 1.25))
	if r.randf() < 0.5:
		_solar_array(gen, st, Vector3(hx - 1.4, 0, -hz + 1.2))
	else:
		_tree(gen, st, Vector3(hx - 1.0, 0, -hz + 1.0), r.randf_range(0.8, 1.1))
	# sides: flower beds and a lamp
	for side in [-1.0, 1.0]:
		for k in 3:
			var z := lerpf(hz - 1.0, -hz + 2.5, k / 2.0)
			_flowers(gen, st, Vector3(side * (hx - 0.35), 0, z + r.randf_range(-0.5, 0.5)))
	_lamp(gen, st, Vector3((-1.0 if r.randf() < 0.5 else 1.0) * (hx - 0.5), 0, hz - 0.7))
	# stone rim stones along the back edge
	for i in 5:
		var x := lerpf(-hx + 2.0, hx - 2.0, i / 4.0)
		gen.add_deco(Mk.box(Vector3(r.randf_range(0.5, 0.9), r.randf_range(0.2, 0.4), 0.5), Mk.vary(rim_color, r), Vector3(x, 0.1, -hz + 0.3), Vector3(0, r.randf_range(-20, 20), 0)), st)
	# vines hanging off the sides
	for i in 6:
		var a := r.randf() * TAU
		var p := Vector3(cos(a) * hx, -0.3, sin(a) * hz)
		gen.add_deco(Mk.cyl(0.04, r.randf_range(1.2, 3.0), Color("4f8a3e"), p + Vector3.DOWN * 1.0, Vector3.ZERO, -1.0, 5), st)


func _tree(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	var r := gen.rng
	var trunk := Mk.cyl(0.18 * s, 2.4 * s, Color("7a5a3c"), p + Vector3.UP * 1.2 * s, Vector3.ZERO, 0.12 * s, 8)
	gen.add_solid(trunk, st)
	var leaf := Mk.vary(Color("4e9a48"), r, 0.07)
	for i in 5:
		var off := Vector3(r.randf_range(-0.7, 0.7), r.randf_range(0.0, 0.8), r.randf_range(-0.7, 0.7)) * s
		gen.add_deco(Mk.sphere(r.randf_range(0.6, 0.95) * s, leaf, p + Vector3.UP * 2.6 * s + off, 8), st)
	# sun-fruit
	for i in 4:
		var off := Vector3(r.randf_range(-0.9, 0.9), r.randf_range(-0.2, 0.6), r.randf_range(-0.9, 0.9)) * s
		gen.add_deco(Mk.sphere(0.1 * s, Color("ffb13b"), p + Vector3.UP * 2.5 * s + off, 6, 0.6), st)


func _solar_array(gen: LevelGen, st: Station, p: Vector3) -> void:
	var frame := Color("d8d2c0")
	for i in 2:
		var q := p + Vector3((i - 0.5) * 1.3, 0, 0)
		gen.add_solid(Mk.box(Vector3(0.08, 1.1, 0.08), frame, q + Vector3(0, 0.55, 0)), st)
		var panel := Mk.box(Vector3(1.2, 0.05, 0.9), Color("2a5d8f"), q + Vector3(0, 1.15, 0), Vector3(28, 0, 0), 0.15, 0.15, 0.7)
		gen.add_solid(panel, st)
		gen.add_deco(Mk.box(Vector3(1.22, 0.02, 0.04), frame, q + Vector3(0, 1.18, 0), Vector3(28, 0, 0)), st)


func _flowers(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	var cols := [Color("ff8ab0"), Color("ffd34d"), Color("f4f1e6"), Color("b48cff")]
	for i in 4:
		var q := p + Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3))
		gen.add_deco(Mk.cyl(0.012, 0.3, Color("3f7a35"), q + Vector3.UP * 0.15, Vector3.ZERO, -1.0, 4), st)
		gen.add_deco(Mk.sphere(0.06, cols[r.randi() % cols.size()], q + Vector3.UP * 0.32, 6, 0.3), st)
	gen.add_deco(Mk.sphere(0.25, Color("5a9e4a"), p + Vector3.UP * 0.05, 6), st)


func _lamp(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.05, 1.8, Color("4a5b52"), p + Vector3.UP * 0.9, Vector3.ZERO, -1.0, 6), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.14, accent, p + Vector3.UP * 1.9), Color("ffe2a0"), 3.0), st)
	gen.add_deco(Mk.cone(0.2, 0.15, Color("4a5b52"), p + Vector3.UP * 2.05, Vector3.ZERO, 8), st)


func build_backdrop(gen: LevelGen) -> void:
	super.build_backdrop(gen)
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	# ring of green hills far away
	for i in 14:
		var a := i * TAU / 14.0 + r.randf_range(-0.15, 0.15)
		var d := r.randf_range(110.0, 170.0)
		var h := r.randf_range(25.0, 60.0)
		var p := Vector3(c.x + cos(a) * d, sea_y + h * 0.5 - 2.0, c.z + sin(a) * d)
		gen.add_deco(Mk.cone(r.randf_range(30.0, 55.0), h, Mk.vary(Color("5f9a5a"), r, 0.06), p, Vector3.ZERO, 7))
	# floating islands with trees, bobbing
	for i in 8:
		var a := r.randf() * TAU
		var d := r.randf_range(30.0, 70.0)
		var isl := Spinner.new(Vector3.ZERO, r.randf_range(0.3, 0.8))
		isl.position = Vector3(c.x + cos(a) * d, r.randf_range(-6.0, 14.0), c.z + sin(a) * d)
		gen.add_deco(isl)
		var s := r.randf_range(1.5, 4.0)
		isl.add_child(Mk.cyl(s, 0.6, Color("79b85c"), Vector3.ZERO, Vector3.ZERO, s * 0.9, 8))
		isl.add_child(Mk.cone(s * 0.9, s * 1.8, Color("8d6b4b"), Vector3(0, -s * 0.9 - 0.3, 0), Vector3(180, 0, 0), 7))
		if r.randf() < 0.7:
			isl.add_child(Mk.cyl(0.15 * s, 1.2 * s, Color("7a5a3c"), Vector3(0, 0.6 * s, 0)))
			isl.add_child(Mk.sphere(0.7 * s, Color("4e9a48"), Vector3(0, 1.4 * s, 0), 8))
	# wind turbines on the far side
	for i in 4:
		var a := r.randf() * TAU
		var d := r.randf_range(60.0, 95.0)
		var base := Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d)
		_turbine(gen, base, r.randf_range(26.0, 36.0))
	# a waterfall cliff
	var ca := r.randf() * TAU
	var cp := Vector3(c.x + cos(ca) * 75.0, sea_y, c.z + sin(ca) * 75.0)
	gen.add_deco(Mk.box(Vector3(30, 50, 16), Color("8a8170"), cp + Vector3(0, 25, 0), Vector3(0, rad_to_deg(-ca), 0)))
	gen.add_deco(Mk.box(Vector3(31, 2, 17), Color("6faa55"), cp + Vector3(0, 50, 0), Vector3(0, rad_to_deg(-ca), 0)))
	var fall := Mk.glowing(Mk.box(Vector3(4, 50, 0.5), Color("e9fbff")), Color(0.85, 0.97, 1.0, 0.75), 1.2)
	fall.position = cp + Vector3(-cos(ca) * 8.3, 25, -sin(ca) * 8.3)
	fall.rotation.y = -ca + PI * 0.5
	gen.add_deco(fall)
	# clouds
	for i in 10:
		var a := r.randf() * TAU
		var d := r.randf_range(50.0, 140.0)
		var cl := Spinner.new(Vector3(0, 0.01, 0), 0.0)
		cl.position = Vector3(c.x + cos(a) * d, r.randf_range(25.0, 45.0), c.z + sin(a) * d)
		gen.add_deco(cl)
		for k in 4:
			var puff := Mk.sphere(r.randf_range(3.0, 6.0), Color(1, 1, 1, 0.92), Vector3(k * 4.0 - 6.0, r.randf_range(-1, 1), r.randf_range(-2, 2)), 10, 0.25)
			puff.scale = Vector3(1, 0.55, 1)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.add_child(puff)


func _turbine(gen: LevelGen, base: Vector3, h: float) -> void:
	gen.add_deco(Mk.cyl(0.6, h, Color("eeeae0"), base + Vector3.UP * h * 0.5, Vector3.ZERO, 0.35, 10))
	var hub := Spinner.new(Vector3(0, 0, 0.9))
	hub.position = base + Vector3.UP * h
	gen.add_deco(hub)
	hub.add_child(Mk.sphere(0.9, Color("eeeae0"), Vector3.ZERO, 10))
	for k in 3:
		var arm := Node3D.new()
		arm.rotation.z = k * TAU / 3.0
		hub.add_child(arm)
		arm.add_child(Mk.box(Vector3(0.9, h * 0.42, 0.15), Color("f6f3ea"), Vector3(0, h * 0.22, 0.4)))
