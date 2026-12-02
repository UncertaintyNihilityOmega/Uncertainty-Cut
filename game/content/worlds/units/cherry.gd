extends BiomeDef
## Cherry Forest: a soft pink blossom forest. Mossy earth platforms strewn with fallen petals,
## red-lacquered bridges with round lanterns, cherry trees, stone lanterns, and a tea pavilion
## or a petal arch on every station. Far away: hills of giant blossom trees, a pagoda, a great
## red gate and petals drifting down.

const BLOSSOM := Color("ffb7d5")
const PETAL := Color("ffc4dc")
const LACQUER := Color("b24a3a")
const TRUNK := Color("5a3a2e")


func _init() -> void:
	id = "cherry"
	display_name = "Cherry Forest"
	description = "A soft blossom forest: petals on mossy earth, red lacquer bridges and lantern light."
	min_level = 21
	music = "music_canopy"
	enemy_bias = {"drone": 1.3, "spitter": 1.2}
	sky_top = Color("8fb8e8")
	sky_horizon = Color("f6e0ea")
	ground_bottom = Color("d8a8bc")
	sun_color = Color("fff0e0")
	sun_energy = 1.25
	sun_pitch = -38.0
	sun_yaw = -35.0
	ambient_energy = 1.05
	fog_color = Color("f6d6e4")
	fog_density = 0.0045
	top_color = Color("8cbf6a")
	side_color = Color("7a5238")
	rim_color = Color("d8cfc4")
	plank_color = LACQUER
	accent = Color("ff9fcf")


## Mossy earth with a wooden side, wood trim bands and fallen petals on top.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(size, Mk.vary(side_color, r, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0)), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.04), Vector3(0, -0.15, 0)), root)
	# dark wooden trim bands round the side
	for i in 2:
		var y := -0.5 - size.y * 0.4 * i
		gen.add_deco(Mk.box(Vector3(size.x + 0.1, 0.16, size.z + 0.1), side_color.darkened(0.25), Vector3(0, y, 0)), root)
	gen.add_deco(Mk.cone(minf(size.x, size.z) * 0.44, size.y * 1.6, side_color.darkened(0.3), Vector3(0, -size.y - size.y * 0.8, 0), Vector3(180, 0, 0), 7), root)
	# fallen petals: tiny flat pink boxes on the moss
	for i in 12:
		var q := Vector3(r.randf_range(-size.x * 0.5 + 0.3, size.x * 0.5 - 0.3), 0.012, r.randf_range(-size.z * 0.5 + 0.3, size.z * 0.5 - 0.3))
		gen.add_deco(Mk.box(Vector3(0.16, 0.012, 0.11), Mk.vary(PETAL, r, 0.05), q, Vector3(0, r.randf_range(0.0, 180.0), 0)), root)
	return root


## The default bridge, red lacquer deck and rails, with a round paper lantern on every post.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if along.length() < 0.01:
		return root
	var right := along.normalized().cross(Vector3.UP)
	var spans := maxi(1, int(round(Vector3(b - a).length() / 2.6)))
	for side: float in [-1.0, 1.0]:
		for i in spans + 1:
			var base := a.lerp(b, float(i) / spans) + right * side * (width * 0.5 + 0.06)
			if i == 0:
				base -= along.normalized() * 0.35
			elif i == spans:
				base += along.normalized() * 0.35
			gen.add_deco(Mk.glowing(Mk.sphere(0.17, Color("ff7a5a"), base + Vector3.UP * 1.2, 8), Color("ff8a5a"), 2.6), root)
			gen.add_deco(Mk.cyl(0.09, 0.05, TRUNK, base + Vector3.UP * 1.04, Vector3.ZERO, -1.0, 6), root)
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a cherry tree and a structure frame the robots
	var tree_side := -1.0 if r.randf() < 0.5 else 1.0
	_tree(gen, st, Vector3(tree_side * (hx - 1.0), 0, -hz + 1.0), r.randf_range(0.95, 1.25), true)
	var corner := Vector3(-tree_side * (hx - 1.9), 0, -hz + 1.9)
	if r.randf() < 0.5:
		_pavilion(gen, st, corner)
	else:
		_arch(gen, st, Vector3(-tree_side * (hx - 0.6), 0, -hz * 0.35))
		_tree(gen, st, Vector3(-tree_side * (hx - 1.0), 0, -hz + 1.0), r.randf_range(0.8, 1.05), true)
	# a small tree halfway down one side, a stone lantern near the front
	_tree(gen, st, Vector3(tree_side * (hx - 0.5), 0, r.randf_range(-0.5, 1.0)), r.randf_range(0.7, 0.9), true)
	_stone_lantern(gen, st, Vector3(-tree_side * (hx - 0.6), 0, hz - 0.8))
	# petal drifts along the sides
	for side in [-1.0, 1.0]:
		for k in 2:
			var c := Vector3(side * (hx - 0.5), 0, lerpf(hz - 1.5, -hz + 3.0, k) + r.randf_range(-0.6, 0.6))
			for j in 6:
				var q := c + Vector3(r.randf_range(-0.45, 0.45), 0.02 + j * 0.008, r.randf_range(-0.45, 0.45))
				gen.add_deco(Mk.box(Vector3(0.17, 0.012, 0.12), Mk.vary(PETAL, r, 0.06), q, Vector3(0, r.randf_range(0.0, 180.0), 0)), st)
	# pale stones along the back edge
	for i in 4:
		var x := lerpf(-hx + 2.5, hx - 2.5, i / 3.0)
		gen.add_deco(Mk.box(Vector3(r.randf_range(0.4, 0.7), r.randf_range(0.15, 0.3), 0.4), Mk.vary(rim_color, r), Vector3(x, 0.08, -hz + 0.3), Vector3(0, r.randf_range(-20, 20), 0)), st)
	# hanging moss ropes off the sides
	for i in 4:
		var a := r.randf() * TAU
		var p := Vector3(cos(a) * hx, -0.3, sin(a) * hz)
		gen.add_deco(Mk.cyl(0.035, r.randf_range(1.0, 2.4), Color("5f9a4a"), p + Vector3.DOWN * 0.9, Vector3.ZERO, -1.0, 5), st)


## A cherry tree: dark trunk and 4-5 clusters of blossom (named "Blossom").
func _tree(gen: LevelGen, parent: Node3D, p: Vector3, s: float, solid: bool) -> void:
	var r := gen.rng
	var trunk := Mk.cyl(0.18 * s, 2.3 * s, TRUNK, p + Vector3.UP * 1.15 * s, Vector3.ZERO, 0.12 * s, 8)
	if solid:
		gen.add_solid(trunk, parent)
	else:
		gen.add_deco(trunk, parent)
	var n := 4 + (r.randi() % 2)
	for i in n:
		var off := Vector3(r.randf_range(-0.8, 0.8), r.randf_range(0.0, 0.8), r.randf_range(-0.8, 0.8)) * s
		var b := Mk.sphere(r.randf_range(0.6, 0.95) * s, Mk.vary(BLOSSOM, r, 0.05), p + Vector3.UP * 2.6 * s + off, 8)
		b.set_meta("blossom", true)
		gen.add_deco(b, parent)
	# a branch poking out under the crown
	gen.add_deco(Mk.cyl(0.06 * s, 0.9 * s, TRUNK, p + Vector3(0.3 * s, 1.8 * s, 0), Vector3(0, 0, -50), -1.0, 5), parent)


## Tea pavilion: stone base, 4 red posts, a gable roof of 2 thin boxes, open sides.
func _pavilion(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_deco(Mk.box(Vector3(2.4, 0.14, 2.4), Color("b9b2a8"), p + Vector3.UP * 0.07), st)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			gen.add_deco(Mk.cyl(0.07, 2.3, LACQUER, p + Vector3(sx * 1.0, 1.25, sz * 1.0), Vector3.ZERO, -1.0, 6), st)
	var tile := Color("6b3f3f")
	gen.add_deco(Mk.box(Vector3(1.95, 0.1, 3.0), tile, p + Vector3(-0.85, 2.72, 0), Vector3(0, 0, 24)), st)
	gen.add_deco(Mk.box(Vector3(1.95, 0.1, 3.0), tile, p + Vector3(0.85, 2.72, 0), Vector3(0, 0, -24)), st)
	gen.add_deco(Mk.box(Vector3(0.2, 0.14, 3.1), LACQUER, p + Vector3(0, 3.12, 0)), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.15, Color("ff7a5a"), p + Vector3(0, 2.0, 0), 8), Color("ff8a5a"), 2.4), st)
	gen.add_deco(Mk.box(Vector3(1.2, 0.08, 0.5), TRUNK, p + Vector3(0, 0.45, -0.6)), st)


## Petal arch: two red posts, a long upturned top beam and a lower tie beam.
func _arch(gen: LevelGen, st: Station, p: Vector3) -> void:
	for sz in [-1.0, 1.0]:
		gen.add_deco(Mk.cyl(0.14, 2.9, LACQUER, p + Vector3(0, 1.45, sz * 1.15), Vector3.ZERO, 0.11, 8), st)
	gen.add_deco(Mk.box(Vector3(0.4, 0.16, 3.2), Color("3a2a28"), p + Vector3(0, 3.0, 0)), st)
	gen.add_deco(Mk.box(Vector3(0.3, 0.12, 0.6), Color("3a2a28"), p + Vector3(0, 3.07, 1.7), Vector3(25, 0, 0)), st)
	gen.add_deco(Mk.box(Vector3(0.3, 0.12, 0.6), Color("3a2a28"), p + Vector3(0, 3.07, -1.7), Vector3(-25, 0, 0)), st)
	gen.add_deco(Mk.box(Vector3(0.22, 0.14, 2.5), LACQUER, p + Vector3(0, 2.5, 0)), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.12, Color("ff8a5a"), p + Vector3(0, 2.2, 0), 8), Color("ff8a5a"), 2.4), st)


func _stone_lantern(gen: LevelGen, st: Station, p: Vector3) -> void:
	var stone := Color("a8a49c")
	gen.add_solid(Mk.cyl(0.14, 1.0, stone, p + Vector3.UP * 0.5, Vector3.ZERO, 0.1, 6), st)
	gen.add_deco(Mk.box(Vector3(0.5, 0.1, 0.5), stone, p + Vector3.UP * 1.05), st)
	gen.add_deco(Mk.glowing(Mk.box(Vector3(0.3, 0.3, 0.3), Color("ffe2a0")), Color("ffe2a0"), 3.0), st).position = p + Vector3.UP * 1.25
	gen.add_deco(Mk.cone(0.4, 0.3, stone.darkened(0.2), p + Vector3.UP * 1.55, Vector3(0, 45, 0), 4), st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	# the forest floor, a soft moss green
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	floor_mi.mesh = pm
	floor_mi.material_override = Mk.mat(Color("a2c984"), 0.0, 0.95, 0.0)
	floor_mi.position = Vector3(c.x, sea_y, c.z)
	gen.add_deco(floor_mi)
	# hills of giant blossom trees in a far ring
	var pagoda_hill := r.randi() % 12
	var pa := 0.0
	for i in 12:
		var a := i * TAU / 12.0 + r.randf_range(-0.12, 0.12)
		var d := r.randf_range(110.0, 180.0)
		var rad := r.randf_range(32.0, 52.0)
		d = maxf(d, reach + 80.0 + rad)   # outside the gate (reach + 55, 22 m half width)
		var hill := Mk.sphere(rad, Mk.vary(Color("86b868"), r, 0.05), Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), 10)
		hill.scale = Vector3(1.0, 0.3, 1.0)
		gen.add_deco(hill)
		if i == pagoda_hill:
			# the pagoda on this hill's crown, on a stone plinth sunk 1 m into it (PLAN 1.7: never
			# floating; the crown drops < 0.3 m under the 15 m plinth). No trees on this hill.
			pa = a
			var crown := Vector3(c.x + cos(a) * d, sea_y + rad * 0.3, c.z + sin(a) * d)
			gen.add_deco(Mk.box(Vector3(15.0, 2.0, 15.0), Color("b9b2a8"), crown))
			_pagoda(gen, crown + Vector3.UP * 1.0)
			continue
		for k in 2:
			var off := Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5)) * rad
			var top := sea_y + rad * 0.3 * sqrt(maxf(0.0, 1.0 - off.length_squared() / (rad * rad)))
			_big_tree(gen, Vector3(c.x + cos(a) * d + off.x, top - 0.5, c.z + sin(a) * d + off.y), r.randf_range(3.5, 5.0))
	# nearer blossom trees on the plain
	for i in 14:
		var a := r.randf() * TAU
		var d := reach + r.randf_range(12.0, 70.0)
		_big_tree(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), r.randf_range(2.2, 3.4))
	# a great red gate on the plain, away from the pagoda's hill
	var ga := pa + r.randf_range(1.6, 3.0)
	_gate(gen, Vector3(c.x + cos(ga) * (reach + 55.0), sea_y, c.z + sin(ga) * (reach + 55.0)), -(ga + PI * 0.5))
	# pale pink clouds
	for i in 7:
		var a := r.randf() * TAU
		var d := r.randf_range(50.0, 150.0)
		var cl := Spinner.new(Vector3(0, 0.01, 0), 0.0)
		cl.position = Vector3(c.x + cos(a) * d, r.randf_range(28.0, 48.0), c.z + sin(a) * d)
		gen.add_deco(cl)
		for k in 3:
			var puff := Mk.sphere(r.randf_range(3.0, 6.0), Color(1.0, 0.94, 0.97, 0.9), Vector3(k * 4.0 - 4.0, r.randf_range(-1, 1), r.randf_range(-2, 2)), 10, 0.25)
			puff.scale = Vector3(1, 0.5, 1)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.add_child(puff)
	# drifting petals: one emitter, 56 particles
	var p := CPUParticles3D.new()
	p.amount = 56
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(bs.x * 0.5 + 14.0, 0.5, bs.z * 0.5 + 14.0)
	var pq := BoxMesh.new()
	pq.size = Vector3(0.16, 0.012, 0.11)
	p.mesh = pq
	p.material_override = Mk.mat(PETAL, 0.35, 0.8, 0.0)
	p.direction = Vector3(0.4, -1, 0.2)
	p.spread = 25.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.25, -0.7, 0.1)
	p.particle_flag_rotate_y = true
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(c.x, c.y + 14.0, c.z)
	p.name = "PetalFall"
	gen.add_deco(p)


## A giant backdrop blossom tree: a few big parts.
func _big_tree(gen: LevelGen, base: Vector3, s: float) -> void:
	var r := gen.rng
	gen.add_deco(Mk.cyl(0.9 * s, 7.0 * s, TRUNK, base + Vector3.UP * 3.5 * s, Vector3.ZERO, 0.55 * s, 8))
	for i in 3:
		var off := Vector3(r.randf_range(-2.0, 2.0), r.randf_range(0.0, 2.0), r.randf_range(-2.0, 2.0)) * s
		var b := Mk.sphere(r.randf_range(2.6, 3.8) * s, Mk.vary(Color("ffb0d0") if i != 1 else Color("ffc9de"), r, 0.05), base + Vector3.UP * 8.0 * s + off, 8)
		b.name = "BigBlossom"
		gen.add_deco(b)


## A five-tier pagoda with swept dark roofs.
func _pagoda(gen: LevelGen, base: Vector3) -> void:
	var y := 0.0
	for k in 5:
		var w := 13.0 - k * 1.9
		gen.add_deco(Mk.box(Vector3(w, 3.4, w), Color("f4ead8"), base + Vector3.UP * (y + 1.7)))
		gen.add_deco(Mk.cone(w * 0.95, 2.2, Color("7a3a3a"), base + Vector3.UP * (y + 4.4), Vector3(0, 45, 0), 4))
		y += 4.6
	gen.add_deco(Mk.cyl(0.3, 7.0, Color("b8903c"), base + Vector3.UP * (y + 2.5), Vector3.ZERO, 0.1, 6))


## A great red gate seen from the level: two posts and two beams.
func _gate(gen: LevelGen, base: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = base
	g.rotation.y = yaw
	gen.add_deco(g)
	for sx in [-1.0, 1.0]:
		g.add_child(Mk.cyl(1.4, 24.0, LACQUER, Vector3(sx * 15.0, 12.0, 0), Vector3.ZERO, 1.2, 10))
	g.add_child(Mk.box(Vector3(42.0, 2.4, 2.8), Color("3a2a28"), Vector3(0, 25.0, 0)))
	g.add_child(Mk.box(Vector3(34.0, 1.8, 2.0), LACQUER, Vector3(0, 20.5, 0)))
	g.add_child(Mk.box(Vector3(6.0, 2.4, 2.8), Color("3a2a28"), Vector3(-22.0, 26.0, 0), Vector3(0, 0, 18)))
	g.add_child(Mk.box(Vector3(6.0, 2.4, 2.8), Color("3a2a28"), Vector3(22.0, 26.0, 0), Vector3(0, 0, -18)))
