extends BiomeDef
## Heliostat Dunes: golden desert at noon, reclaimed by solar engineers. Sandstone
## mesas with sand tops, brass walkways, fields of mirrors around a far solar tower
## whose receiver glows, wind-catcher towers, giant cacti and a hover-barge caravan.

const MIRROR := Color("c4dcec")
const BRASS := Color("b8903c")
const TERRACOTTA := Color("c8553d")
const TEAL := Color("2a8f8f")


func _init() -> void:
	id = "dunes"
	display_name = "Heliostat Dunes"
	description = "Golden sandstone mesas under a noon sun, with fields of mirrors turning toward a far solar tower."
	min_level = 12
	music = "music_dunes"
	sky_top = Color("8cc4e8")
	sky_horizon = Color("f6dcae")
	ground_bottom = Color("b88a55")
	sun_color = Color("fff0cc")
	sun_energy = 1.55
	sun_pitch = -58.0
	sun_yaw = -20.0
	ambient_energy = 1.0
	fog_color = Color("f1d8aa")
	fog_density = 0.0032
	top_color = Color("e3c27b")
	side_color = Color("c4824f")
	rim_color = Color("e8d8b0")
	plank_color = BRASS
	accent = Color("ffcf5a")


## A sandstone mesa: layered rock sides, a sand top, a tapering underside.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	var body := Mk.box(Vector3(size.x, size.y, size.z), Mk.vary(side_color, r, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0))
	gen.add_solid(body, root)
	var top := Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.03), Vector3(0, -0.15, 0))
	gen.add_solid(top, root)
	# strata: thin bands a little proud of the cliff, light and dark sandstone
	for i in 3:
		var band_col := side_color.lightened(0.18) if i % 2 == 0 else side_color.darkened(0.2)
		var y := -0.15 - size.y * (0.22 + 0.27 * i)
		gen.add_deco(Mk.box(Vector3(size.x + 0.08, 0.14, size.z + 0.08), Mk.vary(band_col, r, 0.03), Vector3(0, y, 0)), root)
	var under := Mk.cone(minf(size.x, size.z) * 0.42, size.y * 1.7, side_color.darkened(0.25), Vector3(0, -size.y - size.y * 0.85, 0), Vector3(180, 0, 0), 6)
	gen.add_deco(under, root)
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a cactus and (mirror | wind-catcher) frame the robots
	_cactus(gen, st, Vector3(-hx + 1.0, 0, -hz + 1.0), r.randf_range(0.9, 1.3), -1.0 if r.randf() < 0.5 else 1.0)
	var rc := Vector3(hx - 1.2, 0, -hz + 1.1)
	if r.randf() < 0.5:
		_mirror_post(gen, st, rc)
	else:
		_windcatcher(gen, st, rc)
	# sides: low sand drifts, a rock, a brass lamp (all out of the line of fire)
	for side in [-1.0, 1.0]:
		for k in 2:
			var z := lerpf(hz - 1.2, -hz + 2.8, k / 1.0) + r.randf_range(-0.5, 0.5)
			var drift := Mk.sphere(r.randf_range(0.55, 0.85), Mk.vary(top_color.lightened(0.06), r, 0.03), Vector3(side * (hx - 0.3), -0.08, z), 8)
			drift.scale = Vector3(1.5, 0.28, 1.0)
			gen.add_deco(drift, st)
		gen.add_deco(Mk.box(Vector3(r.randf_range(0.3, 0.5), r.randf_range(0.2, 0.35), r.randf_range(0.3, 0.5)), Mk.vary(side_color.lightened(0.1), r, 0.05), Vector3(side * (hx - 0.4), 0.1, r.randf_range(-hz + 3.0, hz - 2.0)), Vector3(0, r.randf_range(-30, 30), 0)), st)
	_lamp(gen, st, Vector3((-1.0 if r.randf() < 0.5 else 1.0) * (hx - 0.5), 0, hz - 0.7))
	# sandstone blocks along the back edge
	for i in 5:
		var x := lerpf(-hx + 2.0, hx - 2.0, i / 4.0)
		gen.add_deco(Mk.box(Vector3(r.randf_range(0.5, 0.9), r.randf_range(0.2, 0.4), 0.5), Mk.vary(rim_color, r), Vector3(x, 0.1, -hz + 0.3), Vector3(0, r.randf_range(-20, 20), 0)), st)
	# pennants hanging off the sides, in desert-festival colours
	for i in 5:
		var side: float = -1.0 if r.randf() < 0.5 else 1.0
		var col := TERRACOTTA if r.randf() < 0.5 else TEAL
		gen.add_deco(Mk.box(Vector3(0.04, r.randf_range(0.7, 1.4), 0.32), col, Vector3(side * (hx + 0.05), -0.9, r.randf_range(-hz + 1.0, hz - 1.0))), st)


func _cactus(gen: LevelGen, st: Station, p: Vector3, s: float, side: float) -> void:
	var g := Mk.vary(Color("5f9a50"), gen.rng, 0.05)
	gen.add_solid(Mk.cyl(0.2 * s, 2.2 * s, g, p + Vector3.UP * 1.1 * s, Vector3.ZERO, 0.17 * s, 8), st)
	gen.add_deco(Mk.sphere(0.17 * s, g, p + Vector3.UP * 2.2 * s, 8), st)
	# one high arm and one low arm, each a bend: sideways then up
	for k in 2:
		var sd := side if k == 0 else -side
		var y := (1.2 if k == 0 else 0.8) * s
		var h := (0.8 if k == 0 else 0.5) * s
		gen.add_deco(Mk.cyl(0.1 * s, 0.6 * s, g, p + Vector3(sd * 0.3 * s, y, 0), Vector3(0, 0, 90), -1.0, 6), st)
		gen.add_deco(Mk.cyl(0.1 * s, h, g, p + Vector3(sd * 0.6 * s, y + h * 0.5, 0), Vector3.ZERO, -1.0, 6), st)
		gen.add_deco(Mk.sphere(0.1 * s, g, p + Vector3(sd * 0.6 * s, y + h, 0), 6), st)
	gen.add_deco(Mk.sphere(0.07 * s, Color("ff7aa8"), p + Vector3(0, 2.38 * s, 0), 6, 0.5), st)


## A small mirror on a post, turned toward the player.
func _mirror_post(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.07, 1.1, Color("5a4a3a"), p + Vector3.UP * 0.55, Vector3.ZERO, -1.0, 6), st)
	var panel := Mk.box(Vector3(1.3, 0.05, 1.0), MIRROR, p + Vector3(0, 1.25, 0), Vector3(32, 0, 0), 0.0, 0.05, 0.9)
	gen.add_solid(panel, st)
	gen.add_deco(Mk.box(Vector3(1.36, 0.03, 0.06), BRASS, p + Vector3(0, 1.27, 0.5), Vector3(32, 0, 0)), st)


## A little wind-catcher tower: shaft, slotted head and a pyramid roof.
func _windcatcher(gen: LevelGen, st: Station, p: Vector3) -> void:
	var sand := Color("d9b982")
	gen.add_solid(Mk.box(Vector3(0.9, 2.6, 0.9), sand, p + Vector3.UP * 1.3), st)
	gen.add_deco(Mk.box(Vector3(1.1, 0.8, 1.1), Color("c79a5c"), p + Vector3.UP * 2.95), st)
	for k in 4:
		var a := k * PI * 0.5
		gen.add_deco(Mk.box(Vector3(0.28, 0.5, 0.08), Color("3b2c22"), p + Vector3(sin(a) * 0.56, 2.95, cos(a) * 0.56), Vector3(0, rad_to_deg(a), 0)), st)
	gen.add_deco(Mk.cone(0.8, 0.5, BRASS, p + Vector3.UP * 3.6, Vector3(0, 45, 0), 4), st)


func _lamp(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.05, 1.8, Color("5a4a3a"), p + Vector3.UP * 0.9, Vector3.ZERO, -1.0, 6), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.14, accent, p + Vector3.UP * 1.9), Color("ffe2a0"), 3.0), st)
	gen.add_deco(Mk.cone(0.2, 0.15, BRASS, p + Vector3.UP * 2.05, Vector3.ZERO, 8), st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0    # towers and cacti stand outside this
	# the desert floor
	var sand := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	sand.mesh = pm
	sand.material_override = Mk.mat(Color("e2bf80"), 0.0, 0.95, 0.0)
	sand.position = Vector3(c.x, sea_y, c.z)
	gen.add_deco(sand)
	# big dunes, flattened spheres in a far ring
	for i in 16:
		var a := i * TAU / 16.0 + r.randf_range(-0.15, 0.15)
		var d := r.randf_range(100.0, 190.0)
		var rad := r.randf_range(35.0, 70.0)
		var col := Mk.vary(Color("e9c887") if i % 3 != 0 else Color("d8ad66"), r, 0.04)
		var dune := Mk.sphere(rad, col, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), 10)
		dune.scale = Vector3(1.0, r.randf_range(0.18, 0.26), r.randf_range(0.8, 1.4))
		dune.rotation.y = r.randf() * TAU
		gen.add_deco(dune)
	_solar_tower(gen, c, sea_y)
	# wind-catcher towers on the plain
	for i in 6:
		var a := r.randf() * TAU
		var d := reach + r.randf_range(10.0, 60.0)
		_big_windcatcher(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), r.randf_range(14.0, 22.0), a)
	# giant cacti
	for i in 10:
		var a := r.randf() * TAU
		var d := reach + r.randf_range(10.0, 60.0)
		_giant_cactus(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), r.randf_range(6.0, 11.0))
	_caravan(gen, c)
	# thin haze streaks high up
	for i in 6:
		var a := r.randf() * TAU
		var d := r.randf_range(60.0, 150.0)
		var haze := Mk.sphere(r.randf_range(10.0, 18.0), Color(1.0, 0.96, 0.86, 0.7), Vector3(c.x + cos(a) * d, r.randf_range(30.0, 50.0), c.z + sin(a) * d), 10, 0.2)
		haze.scale = Vector3(3.0, 0.14, 1.0)
		haze.rotation.y = r.randf() * TAU
		haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gen.add_deco(haze)


## The central solar tower with its glowing receiver, a field of mirrors fanned out
## toward the level, and light beams running from some mirrors up to the receiver.
func _solar_tower(gen: LevelGen, c: Vector3, sea_y: float) -> void:
	var r := gen.rng
	var ta := r.randf() * TAU
	var h := r.randf_range(68.0, 80.0)
	var base := Vector3(c.x + cos(ta) * 150.0, sea_y, c.z + sin(ta) * 150.0)
	var tower := Mk.cyl(4.6, h, Color("ebe4d0"), base + Vector3.UP * h * 0.5, Vector3.ZERO, 2.6, 12, 0.0, 0.6, 0.1)
	tower.name = "SolarTower"
	gen.add_deco(tower)
	for k in 4:
		var y := h * (0.2 + 0.2 * k)
		gen.add_deco(Mk.cyl(4.6 - (4.6 - 2.6) * (y / h) + 0.35, 1.0, Color("b8903c"), base + Vector3.UP * y, Vector3.ZERO, -1.0, 12))
	var top := base + Vector3.UP * (h + 3.0)
	var receiver := Mk.glowing(Mk.cyl(3.6, 8.0, Color("ffd9a0"), top, Vector3.ZERO, 3.3, 12), Color("ffd9a0"), 4.0)
	receiver.name = "Receiver"
	gen.add_deco(receiver)
	gen.add_deco(Mk.cone(3.8, 3.0, Color("b8903c"), top + Vector3.UP * 5.5, Vector3.ZERO, 12))
	# the mirror field: arcs facing the level
	var toward := ta + PI
	var n_mirrors := 0
	for k in 5:
		var ring := 26.0 + k * 14.0
		var count := 8 + k * 2
		for j in count:
			var a := toward + lerpf(-1.2, 1.2, (j + 0.5) / count) + r.randf_range(-0.03, 0.03)
			var mp := Vector3(base.x + cos(a) * ring, sea_y, base.z + sin(a) * ring)
			var to_tower := Vector3(base.x - mp.x, 0, base.z - mp.z)
			var yaw := rad_to_deg(atan2(-to_tower.x, -to_tower.z))
			gen.add_deco(Mk.cyl(0.3, 2.2, Color("5a4a3a"), mp + Vector3.UP * 1.1, Vector3.ZERO, -1.0, 6))
			var mirror := Mk.box(Vector3(6.0, 0.2, 4.2), MIRROR, mp + Vector3.UP * 2.4, Vector3(-(22.0 + k * 5.0), yaw, 0), 0.0, 0.05, 0.9)
			mirror.name = "Heliostat"
			gen.add_deco(mirror)
			n_mirrors += 1
			if (j + k) % 4 == 0:
				_beam(gen, mp + Vector3.UP * 2.6, top)


## A thin glowing box between two points.
func _beam(gen: LevelGen, from: Vector3, to: Vector3) -> void:
	var d := to - from
	var l := d.length()
	var beam := Mk.glowing(Mk.box(Vector3(0.3, 0.3, l), Color("ffe9a8")), Color("ffe9a8"), 2.5)
	beam.transform = Transform3D(Basis.looking_at(d / l, Vector3.UP), (from + to) * 0.5)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gen.add_deco(beam)


func _big_windcatcher(gen: LevelGen, base: Vector3, h: float, yaw: float) -> void:
	var sand := Color("d9b982")
	var rot := Vector3(0, rad_to_deg(yaw), 0)
	gen.add_deco(Mk.box(Vector3(5.0, h, 5.0), sand, base + Vector3.UP * h * 0.5, rot))
	gen.add_deco(Mk.box(Vector3(5.8, 3.2, 5.8), Color("c79a5c"), base + Vector3.UP * (h + 1.6), rot))
	for k in 4:
		var a := yaw + k * PI * 0.5
		gen.add_deco(Mk.box(Vector3(1.4, 2.2, 0.2), Color("3b2c22"), base + Vector3(sin(a) * 2.95, h + 1.6, cos(a) * 2.95), Vector3(0, rad_to_deg(a), 0)))
	gen.add_deco(Mk.cone(4.4, 2.8, Color("b8903c"), base + Vector3.UP * (h + 4.6), Vector3(0, rad_to_deg(yaw) + 45.0, 0), 4))


func _giant_cactus(gen: LevelGen, base: Vector3, h: float) -> void:
	var r := gen.rng
	var g := Mk.vary(Color("6a9f56"), r, 0.05)
	var t := h * 0.1
	gen.add_deco(Mk.cyl(t, h, g, base + Vector3.UP * h * 0.5, Vector3.ZERO, t * 0.85, 8))
	gen.add_deco(Mk.sphere(t * 0.85, g, base + Vector3.UP * h, 8))
	for sd in [-1.0, 1.0]:
		var y := h * r.randf_range(0.35, 0.6)
		var up := h * r.randf_range(0.25, 0.4)
		gen.add_deco(Mk.cyl(t * 0.5, h * 0.35, g, base + Vector3(sd * h * 0.17, y, 0), Vector3(0, 0, 90), -1.0, 6))
		gen.add_deco(Mk.cyl(t * 0.5, up, g, base + Vector3(sd * h * 0.34, y + up * 0.5, 0), Vector3.ZERO, -1.0, 6))
		gen.add_deco(Mk.sphere(t * 0.5, g, base + Vector3(sd * h * 0.34, y + up, 0), 6))


## A caravan of hover-barges drifting in a line around the level, each bobbing.
func _caravan(gen: LevelGen, c: Vector3) -> void:
	var r := gen.rng
	var a0 := r.randf() * TAU
	var d := r.randf_range(55.0, 70.0)
	var y0 := c.y + r.randf_range(-3.0, 8.0)
	for i in 5:
		var a := a0 + i * 0.11
		var barge := Spinner.new(Vector3.ZERO, r.randf_range(0.25, 0.5))
		barge.position = Vector3(c.x + cos(a) * d, y0 + r.randf_range(-0.8, 0.8), c.z + sin(a) * d)
		barge.rotation.y = -a - PI * 0.5
		gen.add_deco(barge)
		barge.add_child(Mk.box(Vector3(9.0, 1.2, 3.0), BRASS.darkened(0.1), Vector3.ZERO))
		barge.add_child(Mk.box(Vector3(9.4, 0.2, 3.4), Color("e8d8b0"), Vector3(0, 0.7, 0)))
		barge.add_child(Mk.box(Vector3(2.4, 1.6, 2.2), Color("d9b982"), Vector3(-2.0, 1.6, 0)))
		barge.add_child(Mk.box(Vector3(4.0, 0.08, 2.6), Color("2a5d8f"), Vector3(2.2, 2.4, 0), Vector3(0, 0, 14), 0.1, 0.15, 0.7))
		for sx in [-2.8, 2.8]:
			barge.add_child(Mk.glowing(Mk.box(Vector3(1.6, 0.12, 1.6), Color("7fe8ff"), Vector3(sx, -0.7, 0)), Color("7fe8ff"), 2.5))
