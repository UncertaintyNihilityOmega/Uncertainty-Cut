extends BiomeDef
## Urban City: a dead concrete city at golden hour, no plants anywhere. Grey asphalt ground
## with long dashed roads running to the horizon between building lots; on the lots broken
## office towers (concrete frame, floor slabs, dark glass, snapped tops with rebar), collapsed
## blocks (lower floors standing, upper floors slumped over a rubble heap), 3 giant broken
## robots used as buildings (windows in the chest, a door at the foot) and two overpass
## ruins. Wrecked cars lie along the roads. Platforms are concrete slabs with a road strip,
## curbs, barriers, bent lamps, wrecked cars and a small ruin in a back corner. Parts carry
## meta "urban" = road / car / tower / block / giant / deck / giantpart / robot / slab.

const ASPHALT := Color("4b4e51")
const GROUND := Color("7b7d7d")
const PAD := Color("999b97")
const CONCRETES := [Color("a4a6a2"), Color("93958f"), Color("b3b2aa"), Color("8a8c88")]
const CONCRETE_DARK := Color("7d807c")
const STEEL := Color("6f7f86")
const WINDOW := Color("2f404b")
const RUST := Color("9a6a48")
const RUST_DARK := Color("6e4a36")
const LIT := Color("ffe2a0")
const LINE_WHITE := Color("e4e4de")
const LINE_YELLOW := Color("e0b83c")
const CAR_COLS := [Color("8a5a40"), Color("6e7478"), Color("9a4b3c"), Color("b4a58a"), Color("4f5a63"), Color("a37c3c")]
const G := 96.0      # road grid pitch
const RW := 10.0     # road width


func _init() -> void:
	id = "urban"
	display_name = "Urban City"
	description = "A dead concrete city at golden hour: long roads, wrecked cars, broken towers and giant robots standing as buildings."
	min_level = 24
	music = "music_city"
	enemy_bias = {"shieldbot": 1.4, "spitter": 1.2}
	sky_top = Color("6f9fc0")
	sky_horizon = Color("f2d6a8")
	ground_bottom = Color("6a6c6c")
	sun_color = Color("ffd9a0")
	sun_energy = 1.3
	sun_pitch = -24.0
	sun_yaw = -50.0
	ambient_energy = 0.95
	fog_color = Color("ecd8b4")
	fog_density = 0.0052
	top_color = Color("959792")
	side_color = Color("a4a6a2")
	rim_color = Color("c9c6bb")
	plank_color = Color("6a6460")
	accent = Color("7fe3ff")


# ---------------------------------------------------------------- small helpers

## Brightness jitter that keeps the hue (a per-channel Mk.vary tints greys green).
func _grey(col: Color, r: RandomNumberGenerator, amount: float) -> Color:
	var d := r.randf_range(-amount, amount)
	return Color(clampf(col.r + d, 0.0, 1.0), clampf(col.g + d, 0.0, 1.0), clampf(col.b + d, 0.0, 1.0), col.a)


func _conc(r: RandomNumberGenerator) -> Color:
	return CONCRETES[r.randi() % CONCRETES.size()]


## A box child (deco, no collision).
func _b(parent: Node3D, size: Vector3, col: Color, pos: Vector3, rot := Vector3.ZERO, rough := 0.85, metal := 0.1) -> MeshInstance3D:
	var m := Mk.box(size, col, pos, rot, 0.0, rough, metal)
	parent.add_child(m)
	return m


func _cy(parent: Node3D, radius: float, height: float, col: Color, pos: Vector3, rot := Vector3.ZERO, sides := 6) -> MeshInstance3D:
	var m := Mk.cyl(radius, height, col, pos, rot, -1.0, sides, 0.0, 0.8, 0.3)
	parent.add_child(m)
	return m


func _put(parent: Node3D, n: Node3D, pos: Vector3) -> void:
	n.position = pos
	parent.add_child(n)


## One MultiMeshInstance3D with many copies of a box (lane dashes, crosswalk bars): 1 node.
func _dashes(gen: LevelGen, parent: Node3D, size: Vector3, col: Color, xf: Array[Transform3D]) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mk.box_mesh(size)
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Mk.mat(col, 0.0, 0.85, 0.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("urban", "road")
	gen.add_deco(mmi, parent)


# ---------------------------------------------------------------- platforms and bridges

## A concrete slab: grey body with rows of dark window recesses round the sides (a few
## missing), a cracked top with lighter and darker patches, rebar stubs and a broken
## chunk hanging underneath.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(size, _grey(side_color, r, 0.02), Vector3(0, -size.y * 0.5 - 0.15, 0), Vector3.ZERO, 0.0, 0.9), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), _grey(top_color, r, 0.02), Vector3(0, -0.15, 0), Vector3.ZERO, 0.0, 0.9), root)
	# window recesses on the four faces, about one in four broken out
	var rows := 1
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	for face in 4:
		var along := size.x if face < 2 else size.z
		var n := maxi(2, int(along / 3.0))
		for k in n:
			for row in rows:
				if r.randf() < 0.25:
					continue
				var u := lerpf(-along * 0.5 + 1.1, along * 0.5 - 1.1, (k + 0.5) / n)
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
				gen.add_deco(Mk.box(Vector3(1.2, 0.66, 0.08), WINDOW, p, Vector3(0, rot, 0), 0.0, 0.2, 0.2), root)
	# patches of newer and older concrete and two cracks across the top
	for i in 3:
		var q := Vector3(r.randf_range(-hx + 1.6, hx - 1.6), 0.015, r.randf_range(-hz + 1.6, hz - 1.6))
		gen.add_deco(Mk.box(Vector3(r.randf_range(1.2, 2.4), 0.03, r.randf_range(1.0, 2.0)), _conc(r), q, Vector3(0, r.randf_range(-12, 12), 0), 0.0, 0.9), root)
	for i in 2:
		var q := Vector3(r.randf_range(-hx + 1.8, hx - 1.8), 0.02, r.randf_range(-hz + 1.8, hz - 1.8))
		gen.add_deco(Mk.box(Vector3(0.07, 0.03, r.randf_range(2.0, 3.5)), Color("3f4244"), q, Vector3(0, r.randf_range(0, 180), 0), 0.0, 0.9), root)
	# rusty rebar stubs at a corner and a broken chunk hanging off the underside
	for k in 3:
		gen.add_deco(Mk.cyl(0.03, r.randf_range(0.6, 1.0), RUST_DARK, Vector3(hx - 0.3 - k * 0.12, 0.35, hz - 0.3 + k * 0.05), Vector3(r.randf_range(4, 14), 0, r.randf_range(-14, 4)), -1.0, 5), root)
	gen.add_deco(Mk.box(Vector3(size.x * 0.8, size.y * 0.9, size.z * 0.8), CONCRETE_DARK, Vector3(0, -size.y - 0.15 - size.y * 0.45, 0), Vector3.ZERO, 0.0, 0.9), root)
	gen.add_deco(Mk.box(Vector3(1.4, 0.5, 1.1), CONCRETE_DARK.lightened(0.1), Vector3(hx * 0.5, -size.y - 0.1, hz * 0.45), Vector3(12, 20, 25), 0.0, 0.9), root)
	return root


## A fallen highway section: asphalt deck with a dashed centre line, steel under-girders
## either side and cross braces (no plants). The rails and cables come from the base class.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var length := Vector3(b - a).length()
	for side: float in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(0.14, 0.34, length), STEEL.darkened(0.2), Vector3(side * (width * 0.5 - 0.05), -0.32, 0), Vector3.ZERO, 0.0, 0.5, 0.4), root)
	var spans := maxi(1, int(round(length / 2.6)))
	for i in spans + 1:
		var z := -length * 0.5 + length * float(i) / spans
		gen.add_deco(Mk.box(Vector3(width, 0.1, 0.12), STEEL.darkened(0.3), Vector3(0, -0.2, z), Vector3.ZERO, 0.0, 0.5, 0.4), root)
	var xf: Array[Transform3D] = []
	var z := -length * 0.5 + 0.9
	while z < length * 0.5 - 0.6:
		xf.append(Transform3D(Basis.IDENTITY, Vector3(0, 0.075, z)))
		z += 2.4
	_dashes(gen, root, Vector3(0.14, 0.03, 1.2), LINE_YELLOW, xf)
	return root


# ---------------------------------------------------------------- station scenery

func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	var side := -1.0 if r.randf() < 0.5 else 1.0
	_deck_road(gen, st, hx, hz)
	# curbs on the back and side edges
	gen.add_deco(Mk.box(Vector3(st.size.x, 0.14, 0.3), CONCRETE_DARK, Vector3(0, 0.07, -hz + 0.15), Vector3.ZERO, 0.0, 0.9), st)
	for sx in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(0.3, 0.14, st.size.z), CONCRETE_DARK, Vector3(sx * (hx - 0.15), 0.07, 0), Vector3.ZERO, 0.0, 0.9), st)
	# back corner: a small ruin, the three building kinds in turn
	var sp := Vector3(side * (hx - 1.8), 0, -hz + 1.8)
	match (st.index + gen.n) % 3:
		0:
			var o := _office(gen, st, sp, 7.0, 7.0, 16.0, r.randf_range(-12.0, 12.0), 2)
			o.scale = Vector3.ONE * 0.45
		1:
			var bl := _block(gen, st, sp, 14.0, 12.0, r.randf_range(-12.0, 12.0))
			bl.scale = Vector3.ONE * 0.34
		_:
			_giant_head(gen, st, sp + Vector3(-side * 0.3, 0, 0.2), r.randf_range(0.0, 360.0))
	_lamp(gen, st, Vector3(-side * (hx - 0.6), 0, -hz + 0.7), -side)
	# wrecked cars along the sides (low, outside the spawn lane), a third across the back edge
	_car(gen, st, Vector3(side * (hx - 0.95), 0, r.randf_range(0.9, hz - 2.0)), r.randf_range(-6.0, 6.0), 0.72, 0, true)
	var m2 := 0 if r.randf() < 0.5 else (1 if r.randf() < 0.6 else 2)
	_car(gen, st, Vector3(-side * (hx - 0.95), 0, hz - 1.9), 180.0 + r.randf_range(-6.0, 6.0), 0.72, m2, true)
	if r.randf() < 0.5:
		_car(gen, st, Vector3(-side * 1.6, 0, -hz + 0.95), 90.0 + r.randf_range(-8.0, 8.0), 0.72, 0, true)
	# a broken robot lying along the opposite side edge
	_broken_robot(gen, st, Vector3(-side * (hx - 1.0), 0, -1.7 + r.randf_range(-0.3, 0.3)), 90.0 + r.randf_range(-25.0, 25.0), r.randi() % 2 == 0)
	# jersey barriers at the front corners
	for sx in [-1.0, 1.0]:
		_barrier(gen, st, Vector3(sx * (hx - 1.4), 0, hz - 0.5), r.randf_range(-8.0, 8.0))
	# rubble: small broken concrete along the back edge and sides
	for i in 6:
		var p := Vector3(lerpf(-hx + 1.5, hx - 1.5, r.randf()), 0, -hz + r.randf_range(0.5, 0.9))
		if i >= 4:
			p = Vector3((hx - 0.4) * (-1.0 if i == 4 else 1.0), 0, r.randf_range(-hz + 2.5, hz - 2.0))
		var s := Vector3(r.randf_range(0.25, 0.6), r.randf_range(0.12, 0.3), r.randf_range(0.25, 0.5))
		gen.add_deco(Mk.box(s, _grey(CONCRETE_DARK, r, 0.06), p + Vector3.UP * s.y * 0.4, Vector3(r.randf_range(-12, 12), r.randf_range(0, 180), r.randf_range(-12, 12)), 0.0, 0.9), st)


## A road strip across the deck in front of the robots: asphalt, dashed yellow centre line,
## white edge lines. Flat (4 cm), so nothing hides behind it.
func _deck_road(gen: LevelGen, st: Station, hx: float, hz: float) -> void:
	var z0 := hz * 0.38
	var strip := Mk.box(Vector3(st.size.x - 0.4, 0.04, 2.6), ASPHALT, Vector3(0, 0.02, z0), Vector3.ZERO, 0.0, 0.92, 0.0)
	strip.set_meta("urban", "road")
	gen.add_deco(strip, st)
	var n := maxi(3, int((st.size.x - 0.8) / 1.5))
	for i in n:
		var x := lerpf(-hx + 1.0, hx - 1.0, (i + 0.5) / n)
		gen.add_deco(Mk.box(Vector3(0.7, 0.02, 0.14), LINE_YELLOW, Vector3(x, 0.05, z0), Vector3.ZERO, 0.0, 0.85), st)
	for sz in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(st.size.x - 0.8, 0.02, 0.1), LINE_WHITE, Vector3(0, 0.05, z0 + sz * 1.1), Vector3.ZERO, 0.0, 0.85), st)


## Concrete jersey barrier: wide foot, narrow top, a yellow warning stripe. 0.7 m high.
func _barrier(gen: LevelGen, st: Station, p: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation_degrees.y = yaw
	gen.add_deco(root, st)
	_b(root, Vector3(1.6, 0.28, 0.6), CONCRETE_DARK, Vector3(0, 0.14, 0), Vector3.ZERO, 0.9, 0.0)
	_b(root, Vector3(1.6, 0.42, 0.32), CONCRETES[1], Vector3(0, 0.49, 0), Vector3.ZERO, 0.9, 0.0)
	_b(root, Vector3(1.0, 0.1, 0.34), LINE_YELLOW, Vector3(0.1, 0.5, 0), Vector3.ZERO, 0.8, 0.0)


## A street lamp bent over: dark pole, tilted arm, a dead bulb or a glowing one. Deco only.
func _lamp(gen: LevelGen, parent: Node3D, p: Vector3, lean: float) -> void:
	var r := gen.rng
	var pole := Color("4a5256")
	gen.add_deco(Mk.cyl(0.07, 2.4, pole, p + Vector3.UP * 1.2, Vector3(0, 0, lean * 8.0), 0.05, 6, 0.0, 0.5, 0.5), parent)
	gen.add_deco(Mk.cyl(0.05, 1.2, pole, p + Vector3(lean * 0.55, 2.55, 0), Vector3(0, 0, lean * -62.0), -1.0, 6, 0.0, 0.5, 0.5), parent)
	if r.randf() < 0.6:
		gen.add_deco(Mk.glowing(Mk.sphere(0.14, accent, p + Vector3(lean * 1.05, 2.3, 0), 8), Color("ffe2a0"), 3.0), parent)
	else:
		gen.add_deco(Mk.sphere(0.14, Color("3a4246"), p + Vector3(lean * 1.05, 2.3, 0), 8), parent)


## A broken robot lying on its side: rusty torso, a head, three limbs, one dead eye and one
## flickering, torn cables at the shoulder. Deco only, low, tagged "broken_robot".
func _broken_robot(gen: LevelGen, st: Station, p: Vector3, yaw: float, big: bool) -> void:
	var r := gen.rng
	var s := 1.25 if big else 0.85
	var root := Node3D.new()
	root.position = p
	root.rotation_degrees.y = yaw
	root.set_meta("broken_robot", true)
	root.set_meta("urban", "robot")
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
	# torn cables from the open chest (dark grey and copper)
	root.add_child(Mk.cyl(0.02 * s, 0.5 * s, Color("2a2d30"), Vector3(0.05 * s, 0.66 * s, 0.1), Vector3(35, 0, 20), -1.0, 4))
	root.add_child(Mk.cyl(0.02 * s, 0.4 * s, Color("b8774a"), Vector3(0.2 * s, 0.64 * s, -0.05), Vector3(-30, 0, -25), -1.0, 4))


## A wrecked car, nose along local -Z (about 4.2 x 1.8 x 1.6 m before `scale`): body, a dark
## cabin (windows broken out), roof, four wheels (one missing now and then). mode 0 on its
## wheels, 1 on its side, 2 on its roof. detail false = body, cabin and roof only (far cars).
## Tagged meta "urban" = "car".
func _car(gen: LevelGen, parent: Node3D, p: Vector3, yaw: float, scale: float, mode: int, detail: bool) -> Node3D:
	var r := gen.rng
	var root := Node3D.new()
	var lift := 0.0
	var roll := 0.0
	if mode == 1:
		roll = 90.0
		lift = 0.9 * scale
	elif mode == 2:
		roll = 180.0
		lift = 1.55 * scale
	root.position = p + Vector3.UP * lift
	root.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3(0, 0, 1), deg_to_rad(roll)) * Basis.from_scale(Vector3.ONE * scale)
	root.set_meta("urban", "car")
	gen.add_deco(root, parent)
	var col: Color = CAR_COLS[r.randi() % CAR_COLS.size()]
	_b(root, Vector3(1.8, 0.65, 4.2), col, Vector3(0, 0.62, 0), Vector3(0, 0, r.randf_range(-3.0, 3.0)), 0.7, 0.35)
	_b(root, Vector3(1.6, 0.6, 2.2), WINDOW, Vector3(0, 1.25, 0.25), Vector3.ZERO, 0.25, 0.3)
	_b(root, Vector3(1.7, 0.1, 2.3), col.darkened(0.1), Vector3(0, 1.58, 0.25), Vector3(r.randf_range(-4.0, 4.0), 0, 0), 0.7, 0.35)
	if detail:
		var gone := r.randi() % 5
		for k in 4:
			if k == gone and r.randf() < 0.5:
				continue
			var sx := -1.0 if (k % 2) == 0 else 1.0
			var sz := -1.0 if k < 2 else 1.0
			root.add_child(Mk.cyl(0.36, 0.28, Color("1e2022"), Vector3(sx * 0.86, 0.36, sz * 1.35), Vector3(0, 0, 90), -1.0, 8, 0.0, 0.9, 0.0))
	return root


## Backdrop version of the road cars: 3 parts only.
func _far_car(gen: LevelGen, parent: Node3D, p: Vector3, yaw: float, mode: int) -> void:
	_car(gen, parent, p, yaw, 1.0, mode, false)


## A giant robot's head and one hand lying on the deck (1.5 m high): a visor with one
## flickering eye, a cracked jaw, torn cables. Tagged "giantpart" (the backdrop giants are "giant").
func _giant_head(gen: LevelGen, st: Station, p: Vector3, yaw: float) -> void:
	var r := gen.rng
	var root := Node3D.new()
	root.position = p
	root.rotation_degrees.y = yaw
	root.set_meta("urban", "giantpart")
	gen.add_deco(root, st)
	var shell := _grey(Color("8f8a7e"), r, 0.04)
	_b(root, Vector3(3.2, 1.9, 2.8), shell, Vector3(0, 0.95, 0), Vector3(0, 0, 8), 0.7, 0.4)
	_b(root, Vector3(2.6, 0.7, 0.2), WINDOW, Vector3(0, 1.15, -1.45), Vector3(0, 0, 8), 0.25, 0.3)
	_b(root, Vector3(2.4, 0.7, 2.4), RUST_DARK, Vector3(0.1, 0.35, 0.2), Vector3(0, 0, 8), 0.8, 0.3)
	_put(root, Mk.glowing(Mk.sphere(0.32, Color("ff6a3a"), Vector3.ZERO, 8), Color("ff6a3a"), 1.4), Vector3(-0.7, 1.1, -1.5))
	root.add_child(Mk.sphere(0.32, Color("22262a"), Vector3(0.7, 1.05, -1.5), 8))
	_cy(root, 0.05, 1.3, Color("b8774a"), Vector3(1.0, 1.6, 0.4), Vector3(30, 0, 40), 4)
	_cy(root, 0.05, 1.0, Color("2a2d30"), Vector3(1.3, 1.5, 0.6), Vector3(-20, 0, -50), 4)
	# the hand beside it, fingers curled
	_b(root, Vector3(1.5, 0.9, 1.5), shell.darkened(0.08), Vector3(2.7, 0.45, 0.8), Vector3(0, 20, 0), 0.7, 0.4)
	for k in 3:
		_b(root, Vector3(0.28, 0.28, 0.9), RUST_DARK, Vector3(2.4 + k * 0.35, 0.3, 1.8), Vector3(0, 20, 0), 0.8, 0.3)


# ---------------------------------------------------------------- buildings

## Broken office tower: a dark glass core set back inside a concrete frame (four corner
## columns of different heights, a floor slab every ~3.2 m), a jagged snapped-off top with
## a tilted slab, a hanging chunk, rebar sticking up, and a few lit windows.
## detail 2 = full, 1 = slabs every 6.4 m, 0 = every 9.6 m and no extras (far skyline).
## pos is the footing centre (flat ground); tagged "tower".
func _office(gen: LevelGen, parent: Node3D, pos: Vector3, w: float, d: float, h: float, yaw: float, detail: int) -> Node3D:
	var r := gen.rng
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw
	root.set_meta("urban", "tower")
	root.set_meta("height", h)
	root.set_meta("rad", 0.5 * Vector2(w, d).length())
	gen.add_deco(root, parent)
	var conc := _conc(r)
	var hw := w * 0.5
	var hd := d * 0.5
	_b(root, Vector3(w - 1.4, h * 0.97, d - 1.4), WINDOW, Vector3(0, h * 0.485, 0), Vector3.ZERO, 0.2, 0.3)
	var tops: Array[Vector3] = []
	for k in 4:
		var sx := -1.0 if (k % 2) == 0 else 1.0
		var sz := -1.0 if k < 2 else 1.0
		var ch := h if k == 0 else h * r.randf_range(0.8, 0.97)
		var cp := Vector3(sx * (hw - 0.45), ch * 0.5, sz * (hd - 0.45))
		_b(root, Vector3(0.9, ch, 0.9), conc, cp, Vector3.ZERO, 0.9, 0.0)
		tops.append(Vector3(cp.x, ch, cp.z))
	var step := 3.2 * (1.0 if detail >= 2 else (2.0 if detail == 1 else 3.0))
	var top_y := h * r.randf_range(0.82, 0.93)
	var cnt := int(top_y / step)
	var cap := 14 if detail >= 2 else (10 if detail == 1 else 6)
	if cnt > cap:
		step = top_y / float(cap)
		cnt = cap
	for k in range(1, cnt + 1):
		if k < cnt and r.randf() < 0.08:
			continue   # a slab fell out
		_b(root, Vector3(w, 0.45, d), conc, Vector3(0, k * step, 0), Vector3.ZERO, 0.9, 0.0)
	# snapped top: a tilted slab and a hanging chunk
	var sg := -1.0 if r.randf() < 0.5 else 1.0
	_b(root, Vector3(w * 0.7, 0.5, d * 0.6), conc.darkened(0.08), Vector3(sg * w * 0.1, top_y + 0.9, 0), Vector3(0, 0, sg * r.randf_range(8.0, 16.0)), 0.9, 0.0)
	_b(root, Vector3(w * 0.35, 2.4, d * 0.4), conc.darkened(0.14), Vector3(-sg * (hw - 1.4), top_y - 1.0, 0), Vector3(r.randf_range(-20, 20), 0, r.randf_range(-30, 30)), 0.9, 0.0)
	if detail >= 1:
		var nb := 5 if detail >= 2 else 3
		for k in nb:
			var t: Vector3 = tops[k % 4]
			var len := r.randf_range(3.0, 5.0)
			_cy(root, 0.07, len, RUST, t + Vector3.UP * len * 0.45, Vector3(r.randf_range(-25, 25), 0, r.randf_range(-25, 25)), 5)
	var lit := 3 if detail >= 2 else (1 if detail == 1 else 0)
	for k in lit:
		var fy := (1.0 + float(r.randi() % maxi(1, cnt - 2)) + 0.5) * step
		var fz := -1.0 if r.randf() < 0.5 else 1.0
		var pane := Mk.glowing(Mk.box(Vector3(r.randf_range(3.0, maxf(3.5, w * 0.5)), step * 0.5, 0.1), LIT), LIT, 1.5)
		pane.position = Vector3(r.randf_range(-hw * 0.35, hw * 0.35), fy, fz * (hd - 0.64))
		root.add_child(pane)
	return root


## Collapsed block: three or four storeys still standing (dark glass core, corner columns,
## slabs), the floors above slumped and tilted over each other, a leaning slab, and a rubble
## heap at the foot. Tagged "block".
func _block(gen: LevelGen, parent: Node3D, pos: Vector3, w: float, d: float, yaw: float) -> Node3D:
	var r := gen.rng
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw
	root.set_meta("urban", "block")
	root.set_meta("rad", 0.5 * Vector2(w, d).length() + 0.3 * w)
	gen.add_deco(root, parent)
	var conc := _conc(r)
	var hw := w * 0.5
	var hd := d * 0.5
	var n_low := 3 + (r.randi() % 2)
	var low_h := n_low * 3.2
	var sg := -1.0 if r.randf() < 0.5 else 1.0
	root.set_meta("height", low_h + 9.0)
	_b(root, Vector3(w - 1.2, low_h, d - 1.2), WINDOW, Vector3(0, low_h * 0.5, 0), Vector3.ZERO, 0.2, 0.3)
	for k in 4:
		var sx := -1.0 if (k % 2) == 0 else 1.0
		var sz := -1.0 if k < 2 else 1.0
		_b(root, Vector3(0.9, low_h, 0.9), conc, Vector3(sx * (hw - 0.45), low_h * 0.5, sz * (hd - 0.45)), Vector3.ZERO, 0.9, 0.0)
	for k in range(1, n_low + 1):
		_b(root, Vector3(w, 0.45, d), conc, Vector3(0, k * 3.2, 0), Vector3.ZERO, 0.9, 0.0)
	# upper floors, slumped: each a tilted pivot with a concrete body and dark window bands
	var p1 := Node3D.new()
	p1.position = Vector3(sg * w * 0.04, low_h + 1.6, 0)
	p1.rotation_degrees = Vector3(0, 0, sg * r.randf_range(7.0, 13.0))
	root.add_child(p1)
	_b(p1, Vector3(w * 0.95, 3.0, d * 0.9), conc, Vector3.ZERO, Vector3.ZERO, 0.9, 0.0)
	_b(p1, Vector3(w * 0.8, 1.1, d * 0.9 + 0.2), WINDOW, Vector3(0, 0.1, 0), Vector3.ZERO, 0.2, 0.3)
	var p2 := Node3D.new()
	p2.position = Vector3(sg * w * 0.18, low_h + 5.0, 0)
	p2.rotation_degrees = Vector3(r.randf_range(-5.0, 5.0), 0, -sg * r.randf_range(10.0, 18.0))
	root.add_child(p2)
	_b(p2, Vector3(w * 0.8, 2.8, d * 0.75), conc.darkened(0.06), Vector3.ZERO, Vector3.ZERO, 0.9, 0.0)
	_b(p2, Vector3(w * 0.65, 1.0, d * 0.75 + 0.2), WINDOW, Vector3(0, 0, 0), Vector3.ZERO, 0.2, 0.3)
	# a slab that fell and leans on the wall, rebar from the broken floors
	_b(root, Vector3(w * 0.5, 0.5, d * 0.7), conc.darkened(0.1), Vector3(-sg * (hw + 1.6), low_h * 0.45, 0), Vector3(0, 0, -sg * 62.0), 0.9, 0.0)
	for k in 3:
		_cy(root, 0.07, r.randf_range(2.5, 4.0), RUST, Vector3(sg * (w * 0.2 - k * 1.2), low_h + 5.6 + r.randf_range(-0.5, 1.0), r.randf_range(-hd * 0.5, hd * 0.5)), Vector3(r.randf_range(-30, 30), 0, r.randf_range(-30, 30)), 5)
	var pane := Mk.glowing(Mk.box(Vector3(4.0, 1.6, 0.1), LIT), LIT, 1.5)
	pane.position = Vector3(-sg * w * 0.1, 3.2 * (1 + r.randi() % n_low) - 1.6, hd - 0.58)
	root.add_child(pane)
	# rubble heap on the slumped side
	root.add_child(Mk.cone(w * 0.42, 3.4, conc.darkened(0.12), Vector3(sg * (hw + 1.8), 1.7, hd * 0.2), Vector3.ZERO, 7))
	for k in 5:
		var sz := r.randf_range(0.8, 2.6)
		_b(root, Vector3(sz, sz * r.randf_range(0.4, 0.8), sz * r.randf_range(0.6, 1.1)), _conc(r).darkened(0.1), Vector3(sg * (hw + r.randf_range(-1.0, 5.0)), sz * 0.3, r.randf_range(-hd, hd)), Vector3(r.randf_range(-20, 20), r.randf_range(0, 180), r.randf_range(-20, 20)), 0.9, 0.0)
	return root


## A giant broken robot used as a building (68 m tall before scale s): standing on two big
## feet, a door and steps at the left foot, a chest with lit and dark windows, hatches (one
## hanging open) and a torn hole with girders, one arm hanging, the other torn off and lying
## beside it, a tilted head with one flickering eye. kneel = down on one knee, arm on the ground.
## p = footing centre in the city grid; it faces the middle of the level. Tagged "giant".
func _giant(gen: LevelGen, city: Node3D, p: Vector2, s: float, kneel: bool) -> void:
	var r := gen.rng
	var g := Node3D.new()
	g.position = Vector3(p.x, 0.3, p.y)
	g.rotation_degrees.y = rad_to_deg(atan2(p.x, p.y))
	g.scale = Vector3.ONE * s
	g.set_meta("urban", "giant")
	g.set_meta("height", (54.0 if kneel else 68.0) * s)
	g.set_meta("rad", 34.0 * s)
	gen.add_deco(g, city)
	var shells := [Color("8f8a7e"), Color("73838a"), Color("a08466")]
	var shell: Color = shells[r.randi() % shells.size()]
	var dark := Color("4d5256")
	var dy := -13.0 if kneel else 0.0
	var up := Node3D.new()
	up.position = Vector3(0, dy, 0)
	g.add_child(up)
	# legs and feet
	if not kneel:
		for sx in [-1.0, 1.0]:
			_b(g, Vector3(7, 3, 12), dark, Vector3(sx * 7, 1.5, -1))
			_b(g, Vector3(5.2, 17, 6.5), shell, Vector3(sx * 7, 11.5, 0), Vector3.ZERO, 0.7, 0.4)
			g.add_child(Mk.sphere(3.4, dark, Vector3(sx * 7, 21, 0), 8, 0.0, 0.8, 0.3))
			_b(g, Vector3(5.6, 10, 6.8), shell, Vector3(sx * 7, 27.5, 0), Vector3.ZERO, 0.7, 0.4)
		_b(g, Vector3(4.2, 6.2, 0.5), RUST_DARK, Vector3(-7, 6.4, -3.4))
		_b(g, Vector3(3.2, 5.2, 0.3), Color("14171a"), Vector3(-7, 6.1, -3.7))
		_b(g, Vector3(3.6, 0.6, 1.6), CONCRETES[1], Vector3(-7, 3.3, -4.4))
	else:
		_b(g, Vector3(5.6, 6.0, 14), shell, Vector3(-7, 19, -7), Vector3.ZERO, 0.7, 0.4)
		_b(g, Vector3(5.2, 16, 6), shell, Vector3(-7, 11, -14), Vector3.ZERO, 0.7, 0.4)
		_b(g, Vector3(7, 3, 12), dark, Vector3(-7, 1.5, -17))
		_b(g, Vector3(4.2, 6.2, 0.5), RUST_DARK, Vector3(-7, 8.0, -17.2))
		_b(g, Vector3(3.2, 5.2, 0.3), Color("14171a"), Vector3(-7, 7.8, -17.5))
		_b(g, Vector3(5.6, 6.8, 13), shell, Vector3(7, 20, 5), Vector3(12, 0, 0), 0.7, 0.4)
		_b(g, Vector3(5.2, 5.2, 16), shell, Vector3(7, 2.8, 17), Vector3.ZERO, 0.7, 0.4)
	# pelvis, torso with window grid, bands, hatches, torn hole
	_b(up, Vector3(22, 6, 12), dark, Vector3(0, 34, 0))
	_b(up, Vector3(24, 20, 14), shell, Vector3(0, 47, 0), Vector3.ZERO, 0.7, 0.4)
	_b(up, Vector3(24.6, 1.2, 14.6), dark, Vector3(0, 38.5, 0))
	_b(up, Vector3(24.6, 1.2, 14.6), dark, Vector3(0, 56, 0))
	for ix in 3:
		for iy in 2:
			var wp := Vector3(-8.0 + ix * 4.0, 53.0 - iy * 4.0, -7.1)
			if r.randf() < 0.5:
				var lit := Mk.glowing(Mk.box(Vector3(2.4, 1.9, 0.3), LIT), LIT, 1.6)
				lit.position = wp
				up.add_child(lit)
			else:
				_b(up, Vector3(2.4, 1.9, 0.3), WINDOW, wp, Vector3.ZERO, 0.2, 0.3)
	_b(up, Vector3(7, 8, 0.8), Color("14171a"), Vector3(7.5, 49, -7.0))
	for k in 3:
		_cy(up, 0.45, 7.0, RUST, Vector3(5.5 + k * 2.0, 49.0 + (k - 1) * 2.4, -9.5), Vector3(70 + k * 6, 0, r.randf_range(-20, 20)), 5)
	_b(up, Vector3(4, 3.4, 0.5), RUST_DARK, Vector3(-8, 42, -7.2))
	_b(up, Vector3(4, 3.4, 0.5), Color("14171a"), Vector3(0, 42, -7.1))
	_b(up, Vector3(4, 3.4, 0.4), RUST_DARK, Vector3(0, 40.2, -8.3), Vector3(-62, 0, 0))
	_b(up, Vector3(4, 3.4, 0.5), RUST_DARK, Vector3(8, 42, -7.2))
	# shoulders and arms
	for sx in [-1.0, 1.0]:
		_b(up, Vector3(9, 9, 10), shell, Vector3(sx * 16.5, 53, 0), Vector3.ZERO, 0.7, 0.4)
	if not kneel:
		_b(up, Vector3(6, 18, 6), shell, Vector3(18.5, 39, 0), Vector3.ZERO, 0.7, 0.4)
		_b(up, Vector3(5.6, 15, 5.6), shell, Vector3(19.5, 22.5, -1.5), Vector3(6, 0, 0), 0.7, 0.4)
		_b(up, Vector3(7, 6, 7), dark, Vector3(19.8, 12.5, -2.2))
	else:
		_b(up, Vector3(6, 30, 6), shell, Vector3(18.5, 33.5, 0), Vector3.ZERO, 0.7, 0.4)
		_b(up, Vector3(5.6, 5.6, 16), shell, Vector3(19.5, 16, -9), Vector3.ZERO, 0.7, 0.4)
		_b(up, Vector3(7, 6, 7), dark, Vector3(19.5, 16.5, -19))
	_b(up, Vector3(6, 12, 6), shell, Vector3(-18.5, 44.5, 0), Vector3(0, 0, 10), 0.7, 0.4)
	for k in 4:
		_cy(up, 0.4, 7.0, RUST if k % 2 == 0 else Color("2a2d30"), Vector3(-19.0 + k * 0.9, 37.5, r.randf_range(-1.5, 1.5)), Vector3(r.randf_range(-25, 25), 0, r.randf_range(-25, 25)), 5)
	_b(g, Vector3(5.6, 5.6, 16), shell, Vector3(-27, 2.8, -4), Vector3(0, 25, 0), 0.7, 0.4)
	_b(g, Vector3(7, 6, 7), dark, Vector3(-30, 3, -12), Vector3(0, 25, 0))
	# neck and tilted head: visor, one flickering eye, a dead eye, jaw, bent antenna
	_b(up, Vector3(5, 4, 5), dark, Vector3(0, 58.5, 0))
	var head := Node3D.new()
	head.position = Vector3(0, 63.5, 0)
	head.rotation_degrees = Vector3(0, 0, 12)
	up.add_child(head)
	_b(head, Vector3(12, 9, 10), shell, Vector3.ZERO, Vector3.ZERO, 0.7, 0.4)
	_b(head, Vector3(9.6, 3.0, 0.5), WINDOW, Vector3(0, 0.8, -5.1), Vector3.ZERO, 0.2, 0.3)
	_put(head, Mk.glowing(Mk.sphere(1.4, Color("ff6a3a"), Vector3.ZERO, 8), Color("ff6a3a"), 1.5), Vector3(-2.4, 0.8, -5.4))
	head.add_child(Mk.sphere(1.4, Color("22262a"), Vector3(2.4, 0.8, -5.4), 8))
	_b(head, Vector3(8, 2.2, 9), dark, Vector3(0, -5.2, 0))
	_cy(head, 0.35, 6.0, dark, Vector3(-3.5, 7.2, 0), Vector3(0, 0, 25), 5)


## An overpass ruin crossing the road (deck along local X): a deck that still stands on a
## pier, the far half snapped and hanging down onto a stub, rails, rebar and a wreck on it.
func _overpass(gen: LevelGen, city: Node3D, pos: Vector3, yaw: float) -> void:
	var r := gen.rng
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw
	root.set_meta("urban", "deck")
	root.set_meta("height", 10.0)
	root.set_meta("rad", 16.0)
	gen.add_deco(root, city)
	var conc := _conc(r)
	_b(root, Vector3(3.2, 8, 3.2), conc, Vector3(-8.5, 4, 0), Vector3.ZERO, 0.9, 0.0)
	_b(root, Vector3(3.2, 4, 3.2), conc.darkened(0.1), Vector3(8.5, 2, 0), Vector3(0, 0, 6), 0.9, 0.0)
	_b(root, Vector3(16, 1.0, 9), conc, Vector3(-6, 8.5, 0), Vector3.ZERO, 0.9, 0.0)
	var hang := Node3D.new()
	hang.position = Vector3(2, 8.5, 0)
	hang.rotation_degrees = Vector3(0, 0, -28)
	root.add_child(hang)
	_b(hang, Vector3(13, 1.0, 9), conc.darkened(0.06), Vector3(6.5, 0, 0), Vector3.ZERO, 0.9, 0.0)
	for sz in [-1.0, 1.0]:
		_b(root, Vector3(16, 0.8, 0.3), CONCRETES[1], Vector3(-6, 9.4, sz * 4.4), Vector3.ZERO, 0.9, 0.0)
	for k in 4:
		_cy(root, 0.08, r.randf_range(2.0, 3.5), RUST, Vector3(2.0, 8.6 + r.randf_range(0.0, 0.5), -3.6 + k * 2.4), Vector3(r.randf_range(-20, 20), 0, r.randf_range(-70, -40)), 5)
	_car(gen, root, Vector3(-6.0, 9.0, 0.5), 90.0 + r.randf_range(-15.0, 15.0), 1.0, 0, true)


# ---------------------------------------------------------------- backdrop

func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	var rise := maxf(0.0, c.y - sea_y)
	# the street level far below: a grey plane
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	floor_mi.mesh = pm
	floor_mi.material_override = Mk.mat(GROUND, 0.0, 0.92, 0.0)
	floor_mi.position = Vector3(c.x, sea_y, c.z)
	gen.add_deco(floor_mi)
	# the city grid: one rotated holder at the middle of the level; x/z inside it = grid coordinates
	var city := Node3D.new()
	city.name = "City"
	city.position = Vector3(c.x, sea_y, c.z)
	city.rotation_degrees.y = r.randf_range(0.0, 90.0)
	gen.add_deco(city)
	_roads(gen, city)
	_crossings(gen, city)
	for i in 8:
		var sp := Vector3(r.randf_range(-3.5, 3.5) * G, 0.35, r.randf_range(-3.5, 3.5) * G)
		if r.randf() < 0.5:
			sp.z = float(r.randi_range(-3, 3)) * G + r.randf_range(-3.0, 3.0)
		else:
			sp.x = float(r.randi_range(-3, 3)) * G + r.randf_range(-3.0, 3.0)
		gen.add_deco(Mk.box(Vector3(r.randf_range(3.0, 6.0), 0.5, r.randf_range(3.0, 5.0)), _grey(Color("6a6e70"), r, 0.03), sp, Vector3(r.randf_range(-12, 12), r.randf_range(0, 180), r.randf_range(-12, 12)), 0.0, 0.9), city)
		(city.get_child(city.get_child_count() - 1) as Node).set_meta("urban", "slab")
	# lots: every grid cell far enough from the stations may hold a building
	var cells: Array = []
	for i in range(-4, 4):
		for j in range(-4, 4):
			var cc := Vector2((i + 0.5) * G, (j + 0.5) * G)
			if cc.length() >= reach + 40.0:
				cells.append({"p": cc, "d": cc.length(), "used": false})
	cells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["d"] < b["d"])
	var lh := G * 0.5 - RW * 0.5 - 1.0
	# three giant robots among the nearer cells, well apart
	var gs := clampf((rise + 20.0) / 68.0, 0.8, 1.2)
	var chosen: Array[Vector2] = []
	var near_n := mini(cells.size(), 26)
	for t in 60:
		if chosen.size() >= 3 or near_n == 0:
			break
		var cell: Dictionary = cells[r.randi() % near_n]
		if cell["used"] or cell["d"] < reach + 34.0 * gs + 8.0:
			continue
		var cp: Vector2 = cell["p"]
		var ok := true
		for o in chosen:
			if o.distance_to(cp) < 110.0:
				ok = false
		if not ok:
			continue
		cell["used"] = true
		chosen.append(cp)
		_pad(gen, city, cp, lh)
		_giant(gen, city, cp, gs, chosen.size() == 2)
	var forced := 0
	for idx in cells.size():
		var cell: Dictionary = cells[idx]
		if cell["used"]:
			continue
		var cp: Vector2 = cell["p"]
		var jit := Vector2(r.randf_range(-4.0, 4.0), r.randf_range(-4.0, 4.0))
		var yaw := 90.0 * float(r.randi() % 2) + r.randf_range(-5.0, 5.0)
		var roll := r.randf()
		var kind := ""
		if idx < 6:
			kind = "tower" if roll < 0.5 else ("block" if roll < 0.85 else "lot")
		elif idx < 12:
			kind = "tower1" if roll < 0.55 else ("block" if roll < 0.75 else ("lot" if roll < 0.9 else ""))
		elif idx < 28:
			kind = "tower0" if roll < 0.6 else ""
		if forced < 2 and idx < 5:
			kind = "block" if forced == 0 else "tower"
			forced += 1
		if kind == "":
			continue
		if idx < 12:
			_pad(gen, city, cp, lh)
		var fp := Vector3(cp.x + jit.x, 0.3 if idx < 12 else 0.0, cp.y + jit.y)
		match kind:
			"tower":
				_office(gen, city, fp, r.randf_range(12.0, 21.0), r.randf_range(12.0, 21.0), rise + r.randf_range(16.0, 52.0), yaw, 2)
			"tower1":
				_office(gen, city, fp, r.randf_range(14.0, 24.0), r.randf_range(14.0, 24.0), rise + r.randf_range(26.0, 70.0), yaw, 1)
			"tower0":
				_office(gen, city, fp, r.randf_range(16.0, 28.0), r.randf_range(16.0, 28.0), rise + r.randf_range(40.0, 90.0), yaw, 0)
			"block":
				_block(gen, city, fp, r.randf_range(16.0, 24.0), r.randf_range(14.0, 20.0), yaw)
			"lot":
				for k in 4:
					var sz := r.randf_range(1.0, 3.0)
					_b(city, Vector3(sz, sz * 0.5, sz * 0.8), _conc(r).darkened(0.1), fp + Vector3(r.randf_range(-14, 14), 0.3 + sz * 0.2, r.randf_range(-14, 14)), Vector3(r.randf_range(-15, 15), r.randf_range(0, 180), r.randf_range(-15, 15)), 0.9, 0.0)
	# two overpass ruins over the roads, away from crossings and the stations
	var made := 0
	for t in 24:
		if made >= 2:
			break
		var k := r.randi_range(-3, 3)
		var tt := r.randf_range(-3.6, 3.6) * G
		var off := absf(fposmod(tt + G * 0.5, G) - G * 0.5)
		var pos := Vector3(tt, 0.0, k * G)
		if off < 24.0 or Vector2(pos.x, pos.z).length() < reach + 26.0:
			continue
		_overpass(gen, city, pos, 90.0)
		made += 1
	# wrecked cars on the roads: near ones with wheels, far ones as 3 parts
	var ncar := 0
	for t in 140:
		if ncar >= 14:
			break
		var axis := r.randi() % 2
		var k := r.randi_range(-4, 4)
		var tt := r.randf_range(-3.7, 3.7) * G
		var lane := (-1.0 if r.randf() < 0.5 else 1.0) * 2.5
		var pos := Vector3(tt, 0.13, k * G + lane) if axis == 0 else Vector3(k * G + lane, 0.13, tt)
		var d2 := Vector2(pos.x, pos.z).length()
		if d2 > 230.0:
			continue
		var yaw := (90.0 if axis == 0 else 0.0) + (180.0 if lane > 0.0 else 0.0)
		if r.randf() < 0.3:
			yaw += r.randf_range(25.0, 70.0) * (1.0 if r.randf() < 0.5 else -1.0)
		var mode := 0
		var roll := r.randf()
		if roll < 0.12:
			mode = 1
		elif roll < 0.22:
			mode = 2
		if d2 < 90.0:
			_car(gen, city, pos, yaw, 1.0, mode, true)
		else:
			_far_car(gen, city, pos, yaw, mode)
		ncar += 1
	# bent street lamps along the road edges
	for i in 4:
		var k := r.randi_range(-3, 3)
		var tt := r.randf_range(-3.6, 3.6) * G
		var edge := (-1.0 if r.randf() < 0.5 else 1.0) * (RW * 0.5 + 0.8)
		var lp := Vector3(tt, 0.1, k * G + edge)
		if r.randf() < 0.5:
			lp = Vector3(k * G + edge, 0.1, tt)
		_lamp(gen, city, lp, -1.0 if r.randf() < 0.5 else 1.0)
	# warm hazy clouds, out beyond the level
	for i in 6:
		var a := r.randf() * TAU
		var d := reach + r.randf_range(40.0, 140.0)
		var cl := Spinner.new(Vector3(0, 0.01, 0), 0.0)
		cl.position = Vector3(c.x + cos(a) * d, r.randf_range(60.0, 95.0), c.z + sin(a) * d)
		gen.add_deco(cl)
		for k in 3:
			var puff := Mk.sphere(r.randf_range(3.0, 6.0), Color(1.0, 0.93, 0.82, 0.88), Vector3(k * 4.0 - 4.0, r.randf_range(-1, 1), r.randf_range(-2, 2)), 10, 0.2)
			puff.scale = Vector3(1, 0.4, 1)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.add_child(puff)
	# drifting dust in the golden light: one emitter, 40 particles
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


## A flat concrete lot under a building (84 x 84 m, 30 cm), the footing for everything on it.
func _pad(gen: LevelGen, city: Node3D, cp: Vector2, lh: float) -> void:
	var pad := Mk.box(Vector3(lh * 2.0, 0.3, lh * 2.0), PAD, Vector3(cp.x, 0.15, cp.y), Vector3.ZERO, 0.0, 0.92, 0.0)
	pad.set_meta("urban", "lot")
	gen.add_deco(pad, city)


## The road grid: 9 roads each way at multiples of G, asphalt with a double yellow centre
## line and white lane dashes (MultiMesh, 1 node each), skipped inside the crossings.
func _roads(gen: LevelGen, city: Node3D) -> void:
	var len_r := 8.0 * G + RW
	for axis in 2:
		for k in range(-4, 5):
			var off := k * G
			var size := Vector3(len_r, 0.12, RW) if axis == 0 else Vector3(RW, 0.12, len_r)
			var pos := Vector3(0, 0.06, off) if axis == 0 else Vector3(off, 0.07, 0)
			var road := Mk.box(size, ASPHALT, pos, Vector3.ZERO, 0.0, 0.92, 0.0)
			road.set_meta("urban", "road")
			gen.add_deco(road, city)
			var yel: Array[Transform3D] = []
			var wht: Array[Transform3D] = []
			var basis := Basis(Vector3.UP, PI * 0.5) if axis == 0 else Basis.IDENTITY
			var t := -len_r * 0.5 + 6.0
			while t < len_r * 0.5 - 6.0:
				if absf(fposmod(t + G * 0.5, G) - G * 0.5) > RW * 0.5 + 2.0:
					for sd in [-1.0, 1.0]:
						var l1 := Vector3(t, 0.15, off + sd * 0.3) if axis == 0 else Vector3(off + sd * 0.3, 0.15, t)
						yel.append(Transform3D(basis, l1))
						var l2 := Vector3(t, 0.15, off + sd * 2.6) if axis == 0 else Vector3(off + sd * 2.6, 0.15, t)
						wht.append(Transform3D(basis, l2))
				t += 12.0
			_dashes(gen, city, Vector3(0.3, 0.04, 8.0), LINE_YELLOW, yel)
			_dashes(gen, city, Vector3(0.3, 0.04, 4.0), LINE_WHITE, wht)


## Zebra crossings on the four arms of the 10 crossings nearest the middle (1 node each).
func _crossings(gen: LevelGen, city: Node3D) -> void:
	var spots: Array = []
	for i in range(-4, 5):
		for j in range(-4, 5):
			spots.append(Vector2(i * G, j * G))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	for s in 10:
		var ip: Vector2 = spots[s]
		var xf: Array[Transform3D] = []
		for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var b := Basis(Vector3.UP, PI * 0.5) if absf(dir.x) > 0.5 else Basis.IDENTITY
			var perp := Vector2(-dir.y, dir.x)
			for m in range(-3, 4):
				var q: Vector2 = ip + dir * (RW * 0.5 + 2.6) + perp * (m * 1.35)
				xf.append(Transform3D(b, Vector3(q.x, 0.16, q.y)))
		_dashes(gen, city, Vector3(0.7, 0.04, 3.0), LINE_WHITE, xf)
