extends BiomeDef
## Mistwood Canopy: a rainforest canopy at dawn. Platforms are giant tree-branch decks
## (plank tops, bark sides, glowing shelf mushrooms), bridges are rope-and-plank with leafy
## railings, and far below lies a misty jungle floor. Around the level stand giant trunks with
## treehouse pods (round solar windows), a cable-car line between trunks, a far waterfall,
## giant leaves with hanging lianas and drifting fireflies.

const BARK := Color("5b4530")
const BARK_DARK := Color("3f2f1e")
const MOSS := Color("6f9a52")
const LEAF := Color("3f8f4c")
const LEAF_LIGHT := Color("6fb35a")
const VINE := Color("3d7a3a")
const GLOW_TEAL := Color("62f0d2")
const GLOW_PINK := Color("ff9ad8")
const GLOW_WARM := Color("ffe2a0")
const FIREFLY := Color("e8ff8a")
const SOLAR := Color("234a73")
const POD_WOOD := Color("a67a4d")
const ROPE := Color("c9b48a")
const TRUNKS := 10               # giant trunks around the level (the check wants >= 6)


func _init() -> void:
	id = "canopy"
	display_name = "Mistwood Canopy"
	description = "Tree-branch decks and rope bridges high in a misty rainforest at dawn."
	min_level = 6
	music = "music_canopy"
	sky_top = Color("5fb9b3")
	sky_horizon = Color("ffd3b0")
	ground_bottom = Color("27503f")
	sun_color = Color("ffc890")
	sun_energy = 1.1
	sun_pitch = -22.0
	sun_yaw = -55.0
	ambient_energy = 0.85
	fog_color = Color("cfe9cf")
	fog_density = 0.012
	top_color = Color("b0824f")
	side_color = BARK
	rim_color = MOSS
	plank_color = Color("a07548")
	accent = GLOW_TEAL


# ---------------------------------------------------------------- platforms and bridges

func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	# collision: a thick bark block with a plank slab on top (same shapes as the default)
	gen.add_solid(Mk.box(size, Mk.vary(side_color, r, 0.04), Vector3(0, -size.y * 0.5 - 0.15, 0)), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.03), Vector3(0, -0.15, 0)), root)
	# plank seams across the deck
	var seams := int(size.z / 1.0)
	var seam_col := top_color.darkened(0.35)
	for i in seams + 1:
		var z := -size.z * 0.5 + i * size.z / float(seams)
		gen.add_deco(Mk.box(Vector3(size.x + 0.1, 0.012, 0.04), seam_col, Vector3(0, 0.005, z)), root)
	# a rolled bark log along each long edge makes the deck read as a branch
	for side: float in [-1.0, 1.0]:
		gen.add_deco(Mk.cyl(0.2, size.z + 0.3, Mk.vary(BARK_DARK, r, 0.03), Vector3(side * (size.x * 0.5 + 0.1), -0.08, 0), Vector3(90, 0, 0), 0.17, 8), root)
	# hanging underside: a stub root and two thick side branches
	gen.add_deco(Mk.cone(minf(size.x, size.z) * 0.4, size.y * 1.8, BARK_DARK, Vector3(0, -size.y - size.y * 0.9, 0), Vector3(180, 0, 0), 7), root)
	for side: float in [-1.0, 1.0]:
		gen.add_deco(Mk.cyl(0.5, 6.0, BARK, Vector3(side * size.x * 0.32, -size.y - 1.4, r.randf_range(-1.5, 1.5)), Vector3(0, 0, side * 24.0), 0.22, 7), root)
	# glowing shelf mushrooms on the bark sides
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var z := r.randf_range(-size.z * 0.4, size.z * 0.4)
			var y := -r.randf_range(0.7, 2.4)
			var col := GLOW_TEAL if r.randf() < 0.6 else GLOW_PINK
			var cap := Mk.glowing(Mk.sphere(r.randf_range(0.16, 0.28), col, Vector3(side * (size.x * 0.5 + 0.16), y, z), 8), col, 1.8)
			cap.scale = Vector3(1.5, 0.5, 1.5)
			gen.add_deco(cap, root)
			gen.add_deco(Mk.cyl(0.04, 0.2, BARK_DARK, Vector3(side * (size.x * 0.5 + 0.05), y - 0.06, z), Vector3(0, 0, side * 70.0), -1.0, 5), root)
	# moss tufts on the front corners
	for side: float in [-1.0, 1.0]:
		var tuft := Mk.sphere(0.45, Mk.vary(MOSS, r, 0.05), Vector3(side * (size.x * 0.5 - 0.3), 0.0, size.z * 0.5 - 0.3), 7)
		tuft.scale = Vector3(1.3, 0.25, 1.0)
		gen.add_deco(tuft, root)
	return root


func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := Node3D.new()
	gen.root.add_child(root)
	var r := gen.rng
	var length := (b - a).length()
	root.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5)
	gen.add_solid(Mk.box(Vector3(width, 0.18, length), plank_color.darkened(0.3), Vector3(0, -0.09, 0)), root)
	# loose planks tied to the deck, each a little crooked
	var planks := int(length / 0.5)
	for i in planks:
		var z := -length * 0.5 + (i + 0.5) * length / planks
		gen.add_deco(Mk.box(Vector3(width + 0.1, 0.06, 0.4), Mk.vary(plank_color, r, 0.05), Vector3(0, 0.02, z), Vector3(0, r.randf_range(-3.0, 3.0), 0)), root)
	# two ropes and a row of posts per side, leaves tucked on the top rope
	var posts := int(length / 2.2) + 1
	for side: float in [-1.0, 1.0]:
		var x := side * width * 0.5
		gen.add_deco(Mk.cyl(0.03, length, ROPE, Vector3(x, 0.85, 0), Vector3(90, 0, 0), -1.0, 5), root)
		gen.add_deco(Mk.cyl(0.025, length, ROPE.darkened(0.15), Vector3(x, 0.38, 0), Vector3(90, 0, 0), -1.0, 5), root)
		for i in posts:
			var z := -length * 0.5 + (i + 0.5) * length / posts
			gen.add_deco(Mk.cyl(0.05, 0.95, BARK, Vector3(x, 0.45, z), Vector3.ZERO, 0.04, 5), root)
		var clumps := int(length / 0.9)
		for i in clumps:
			var z := -length * 0.5 + (i + 0.5) * length / clumps + r.randf_range(-0.2, 0.2)
			var leaf := Mk.sphere(r.randf_range(0.13, 0.22), Mk.vary(LEAF, r, 0.07), Vector3(x + r.randf_range(-0.05, 0.05), 0.86 + r.randf_range(-0.04, 0.08), z), 6)
			leaf.scale = Vector3(1.0, 0.7, 1.5)
			gen.add_deco(leaf, root)
	return root


# ---------------------------------------------------------------- station scenery

func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners frame the robots: a treehouse pod on one side, a fern fan on the other
	var pod_side := -1.0 if r.randf() < 0.5 else 1.0
	_pod_house(gen, st, Vector3(pod_side * (hx - 1.0), 0, -hz + 1.0))
	_leaf_fan(gen, st, Vector3(-pod_side * (hx - 1.0), 0, -hz + 1.0))
	# glowing mushrooms along both sides
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var z := lerpf(hz - 1.5, -hz + 2.6, k / 2.0) + r.randf_range(-0.5, 0.5)
			_mushrooms(gen, st, Vector3(side * (hx - 0.4), 0, z))
	# a firefly lantern at the front corner
	_lantern(gen, st, Vector3((-1.0 if r.randf() < 0.5 else 1.0) * (hx - 0.5), 0, hz - 0.7))
	# mossy logs along the back edge
	for i in 3:
		var x := lerpf(-hx + 3.0, hx - 3.0, i / 2.0) + r.randf_range(-0.4, 0.4)
		gen.add_deco(Mk.cyl(0.17, r.randf_range(1.2, 2.2), Mk.vary(BARK, r, 0.04), Vector3(x, 0.17, -hz + 0.3), Vector3(0, r.randf_range(-12, 12), 90), 0.15, 8), st)
	# lianas hanging off the front and side edges
	for i in 8:
		var len := r.randf_range(1.5, 3.5)
		var p := Vector3.ZERO
		if i < 4:
			p = Vector3(lerpf(-hx + 0.8, hx - 0.8, i / 3.0) + r.randf_range(-0.4, 0.4), -0.1 - len * 0.5, hz + 0.12)
		else:
			p = Vector3((hx + 0.12) * (-1.0 if i % 2 == 0 else 1.0), -0.1 - len * 0.5, r.randf_range(-hz + 1.0, hz - 1.0))
		gen.add_deco(Mk.cyl(0.035, len, VINE, p, Vector3.ZERO, -1.0, 4), st)
		gen.add_deco(Mk.sphere(0.12, Mk.vary(LEAF_LIGHT, r, 0.06), p + Vector3.DOWN * len * 0.5, 6), st)
	# fireflies drifting over the sides
	for i in 3:
		var f := Spinner.new(Vector3.ZERO, r.randf_range(0.2, 0.5))
		f.position = Vector3((-1.0 if i % 2 == 0 else 1.0) * (hx - r.randf_range(0.3, 1.2)), r.randf_range(1.0, 2.8), r.randf_range(-hz + 1.5, hz - 1.5))
		gen.add_deco(f, st)
		f.add_child(Mk.glowing(Mk.sphere(r.randf_range(0.05, 0.08), FIREFLY, Vector3.ZERO, 6), FIREFLY, 3.0))


## Treehouse pod on a stilt, with round solar windows and a little solar disc on the roof.
func _pod_house(gen: LevelGen, st: Station, p: Vector3) -> void:
	var flat := Vector3(-p.x, 0, -p.z).normalized()       # toward the platform centre
	gen.add_solid(Mk.cyl(0.22, 2.4, BARK, p + Vector3.UP * 1.2, Vector3.ZERO, 0.16, 8), st)
	var pod := Mk.sphere(1.15, POD_WOOD, p + Vector3.UP * 3.2, 10)
	pod.scale = Vector3(1.0, 0.85, 1.0)
	gen.add_deco(pod, st)
	gen.add_deco(Mk.cone(1.5, 0.9, MOSS, p + Vector3.UP * 4.2, Vector3.ZERO, 8), st)
	for ang in [-35.0, 35.0]:
		var dir := flat.rotated(Vector3.UP, deg_to_rad(ang))
		var win := Mk.glowing(Mk.sphere(0.42, GLOW_WARM, p + Vector3.UP * 3.2 + dir * 1.02), GLOW_WARM, 2.4)
		win.basis = Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(1, 1, 0.3))
		gen.add_deco(win, st)
	gen.add_deco(Mk.cyl(0.5, 0.05, SOLAR, p + Vector3.UP * 4.75, Vector3(15, 0, 0), -1.0, 12, 0.0, 0.2, 0.6), st)
	gen.add_deco(Mk.cyl(0.02, 2.2, ROPE, p + flat * 0.3 + Vector3.UP * 1.9), st)


## Three big leaves fanning out of a short fern stem.
func _leaf_fan(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	var flat := Vector3(-p.x, 0, -p.z).normalized()
	gen.add_deco(Mk.cyl(0.08, 1.0, VINE, p + Vector3.UP * 0.5, Vector3.ZERO, 0.05, 5), st)
	for k in 3:
		var dir := flat.rotated(Vector3.UP, deg_to_rad((k - 1) * 55.0))
		var leaf := Mk.sphere(1.0, Mk.vary(LEAF, r, 0.06), p + Vector3.UP * 1.0 + dir * 0.9, 8)
		leaf.basis = Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(-25.0)) * Basis.from_scale(Vector3(0.55, 0.07, 1.1))
		gen.add_deco(leaf, st)


## A small cluster of two glowing mushrooms.
func _mushrooms(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	for i in 2:
		var q := p + Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.25, 0.25))
		var h := r.randf_range(0.18, 0.45)
		var col := GLOW_TEAL if r.randf() < 0.6 else GLOW_PINK
		gen.add_deco(Mk.cyl(0.04, h, Color("e9e0cc"), q + Vector3.UP * h * 0.5, Vector3.ZERO, 0.03, 5), st)
		var cap := Mk.glowing(Mk.sphere(r.randf_range(0.13, 0.22), col, q + Vector3.UP * h, 7), col, 1.8)
		cap.scale = Vector3(1.0, 0.55, 1.0)
		gen.add_deco(cap, st)


func _lantern(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.05, 1.8, BARK, p + Vector3.UP * 0.9, Vector3.ZERO, -1.0, 6), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.16, GLOW_WARM, p + Vector3.UP * 1.85), GLOW_WARM, 3.0), st)
	gen.add_deco(Mk.cone(0.22, 0.16, BARK_DARK, p + Vector3.UP * 2.05, Vector3.ZERO, 7), st)


# ---------------------------------------------------------------- the far scenery

func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var floor_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0    # everything stands outside this
	# the misty jungle floor, and a pale mist layer above it
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1100, 1100)
	ground.mesh = pm
	ground.material_override = Mk.mat(Color("2d5a3f"), 0.0, 0.95, 0.0)
	ground.position = Vector3(c.x, floor_y, c.z)
	gen.add_deco(ground)
	var mist := MeshInstance3D.new()
	mist.mesh = pm
	mist.material_override = Mk.mat(Color(0.86, 0.95, 0.86, 0.42), 0.0, 1.0, 0.0)
	mist.position = Vector3(c.x, floor_y + 9.0, c.z)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gen.add_deco(mist)
	# giant trunks in a ring
	var bases: Array[Vector3] = []
	var radii: Array[float] = []
	for i in TRUNKS:
		var a := (i + r.randf_range(-0.25, 0.25)) * TAU / TRUNKS
		var rad := r.randf_range(8.0, 14.0)
		var d := reach + rad + r.randf_range(10.0, 40.0)
		var base := Vector3(c.x + cos(a) * d, floor_y, c.z + sin(a) * d)
		bases.append(base)
		radii.append(rad)
		_giant_trunk(gen, base, rad, r.randf_range(110.0, 150.0), i)
	# treehouse pods hugging four trunks
	for k in 4:
		var i := (k * 3 + r.randi() % 2) % TRUNKS
		_far_pod(gen, bases[i], radii[i], c, r.randf_range(-6.0, 12.0))
	# two cable-car lines between neighbouring trunks
	for k in 2:
		var i := k * 5 + r.randi() % 4
		_cable_car(gen, bases[i], radii[i], bases[(i + 1) % TRUNKS], radii[(i + 1) % TRUNKS], r.randf_range(8.0, 20.0))
	# a far waterfall between two trunks
	_waterfall(gen, c, reach + 80.0, (r.randi() % TRUNKS + 0.5) * TAU / TRUNKS, floor_y)
	# giant leaves with lianas hanging from them
	for i in 14:
		var a := r.randf() * TAU
		var d := reach + r.randf_range(8.0, 45.0)
		var big := r.randf_range(4.0, 9.0)
		var p := Vector3(c.x + cos(a) * d, r.randf_range(0.0, 22.0), c.z + sin(a) * d)
		var leaf := Mk.sphere(1.0, Mk.vary(LEAF if r.randf() < 0.6 else LEAF_LIGHT, r, 0.06), p, 8)
		leaf.basis = Basis.from_euler(Vector3(deg_to_rad(r.randf_range(-20, 20)), r.randf() * TAU, deg_to_rad(r.randf_range(-15, 15)))) * Basis.from_scale(Vector3(big, big * 0.1, big * 0.6))
		gen.add_deco(leaf)
		if r.randf() < 0.7:
			for k in 2:
				var len := r.randf_range(8.0, 20.0)
				gen.add_deco(Mk.cyl(r.randf_range(0.12, 0.25), len, VINE, p + Vector3(r.randf_range(-big, big) * 0.5, -len * 0.5, r.randf_range(-big, big) * 0.3), Vector3.ZERO, -1.0, 5))
	# fireflies drifting beside the platforms
	for i in 26:
		var st: Station = gen.stations[r.randi() % gen.stations.size()]
		var a := r.randf() * TAU
		var dd := r.randf_range(6.5, 18.0)
		var f := Spinner.new(Vector3.ZERO, r.randf_range(0.2, 0.6))
		f.position = st.center + Vector3(cos(a) * dd, r.randf_range(-2.5, 5.0), sin(a) * dd)
		gen.add_deco(f)
		f.add_child(Mk.glowing(Mk.sphere(r.randf_range(0.06, 0.1), FIREFLY, Vector3.ZERO, 6), FIREFLY, 3.0))


func _giant_trunk(gen: LevelGen, base: Vector3, rad: float, h: float, index: int) -> void:
	var r := gen.rng
	var trunk := Mk.cyl(rad, h, Mk.vary(BARK, r, 0.04), base + Vector3.UP * h * 0.5, Vector3.ZERO, rad * 0.8, 10)
	trunk.name = "GiantTrunk%d" % index
	gen.add_deco(trunk)
	# flared roots
	for k in 3:
		var a := (k + r.randf_range(0.0, 0.6)) * TAU / 3.0
		gen.add_deco(Mk.cone(rad * 0.5, rad * 1.8, BARK_DARK, base + Vector3(cos(a) * rad * 0.95, rad * 0.8, sin(a) * rad * 0.95), Vector3.ZERO, 6))
	# moss bands
	for t in [0.25, 0.5]:
		gen.add_deco(Mk.cyl(rad * (1.0 - 0.2 * t) + 0.4, 10.0, MOSS.darkened(0.15), base + Vector3.UP * h * t, Vector3.ZERO, -1.0, 10))
	# a leafy shelf where the branches start
	var shelf := Mk.sphere(rad * 1.4, Mk.vary(LEAF, r, 0.05), Vector3(base.x, r.randf_range(12.0, 30.0), base.z), 8)
	shelf.scale = Vector3(1.0, 0.35, 1.0)
	gen.add_deco(shelf)


func _far_pod(gen: LevelGen, base: Vector3, rad: float, c: Vector3, y: float) -> void:
	var flat := Vector3(c.x - base.x, 0, c.z - base.z).normalized()
	var p := Vector3(base.x, y, base.z) + flat * (rad + 1.8)
	var pod := Mk.sphere(3.2, POD_WOOD, p, 10)
	pod.scale = Vector3(1.0, 0.85, 1.0)
	gen.add_deco(pod)
	gen.add_deco(Mk.cyl(4.2, 0.5, BARK, p + Vector3.DOWN * 2.8, Vector3.ZERO, -1.0, 10))
	gen.add_deco(Mk.cone(3.8, 2.2, MOSS, p + Vector3.UP * 3.0, Vector3.ZERO, 9))
	for ang in [-30.0, 0.0, 30.0]:
		var dir := flat.rotated(Vector3.UP, deg_to_rad(ang))
		var win := Mk.glowing(Mk.sphere(0.9, GLOW_WARM, p + dir * 3.0), GLOW_WARM, 2.2)
		win.basis = Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(1, 1, 0.3))
		gen.add_deco(win)
	gen.add_deco(Mk.cyl(1.6, 0.12, SOLAR, p + Vector3.UP * 4.4 + flat * 0.8, Vector3(20, 0, 0), -1.0, 12, 0.0, 0.2, 0.6))


## A thin cylinder from a to b.
func _between(a: Vector3, b: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var d := b - a
	var dir := d.normalized()
	var mi := Mk.cyl(radius, d.length(), color, (a + b) * 0.5, Vector3.ZERO, -1.0, 6)
	mi.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI * 0.5)
	return mi


func _cable_car(gen: LevelGen, ba: Vector3, ra: float, bb: Vector3, rb: float, y: float) -> void:
	var r := gen.rng
	var flat := Vector3(bb.x - ba.x, 0, bb.z - ba.z).normalized()
	var pa := Vector3(ba.x, y, ba.z) + flat * ra
	var pb := Vector3(bb.x, y - r.randf_range(2.0, 6.0), bb.z) - flat * rb
	gen.add_deco(_between(pa, pb, 0.2, Color("30302c")))
	var cab := Spinner.new(Vector3.ZERO, 0.25)
	var at := pa.lerp(pb, r.randf_range(0.35, 0.65))
	cab.position = at + Vector3.DOWN * 2.4
	cab.rotation.y = atan2(-flat.x, -flat.z)
	gen.add_deco(cab)
	cab.add_child(Mk.cyl(0.08, 1.6, Color("30302c"), Vector3(0, 1.3, 0), Vector3.ZERO, -1.0, 5))
	var body := Mk.sphere(1.1, POD_WOOD, Vector3.ZERO, 10)
	body.scale = Vector3(1.1, 0.85, 1.4)
	cab.add_child(body)
	cab.add_child(Mk.glowing(Mk.box(Vector3(1.9, 0.4, 0.1), GLOW_WARM, Vector3(0, 0.15, 1.5)), GLOW_WARM, 2.0))
	cab.add_child(Mk.box(Vector3(1.8, 0.1, 2.4), SOLAR, Vector3(0, 0.95, 0), Vector3.ZERO, 0.0, 0.2, 0.6))


func _waterfall(gen: LevelGen, c: Vector3, d: float, a: float, floor_y: float) -> void:
	var flat := Vector3(-cos(a), 0, -sin(a))       # from the cliff toward the level
	var p := Vector3(c.x + cos(a) * d, floor_y, c.z + sin(a) * d)
	var yaw := rad_to_deg(atan2(flat.x, flat.z))
	gen.add_deco(Mk.box(Vector3(34, 80, 14), Color("6f7d62"), p + Vector3(0, 40, 0), Vector3(0, yaw, 0)))
	gen.add_deco(Mk.box(Vector3(35, 3, 15), MOSS, p + Vector3(0, 80, 0), Vector3(0, yaw, 0)))
	var fall := Mk.glowing(Mk.box(Vector3(5, 78, 0.5), Color(0.88, 0.98, 1.0, 0.8)), Color(0.88, 0.98, 1.0, 0.8), 1.1)
	fall.position = p + flat * 7.4 + Vector3(0, 40, 0)
	fall.rotation_degrees = Vector3(0, yaw, 0)
	gen.add_deco(fall)
	var puff := Mk.sphere(10.0, Color(1, 1, 1, 0.5), p + flat * 9.0 + Vector3(0, 3, 0), 10, 0.2)
	puff.scale = Vector3(1.3, 0.5, 1.0)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gen.add_deco(puff)
