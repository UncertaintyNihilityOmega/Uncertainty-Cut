extends BiomeDef
## Crimson Forest: a dark red forest on charcoal-black soil under a dusky orange sky, lit by
## glowing embers. Basalt platforms with red grass tufts, charred plank bridges with iron
## chains, crimson trees, ember rocks, and an ember shrine or a charred watchtower on every
## station. Far away: a wall of crimson trees and a volcano with a glowing crater.

const CRIMSON := Color("8a1c24")
const CHAR := Color("1e1a1c")
const EMBER := Color("ff7a2a")
const IRON := Color("5a5a62")


func _init() -> void:
	id = "crimson"
	display_name = "Crimson Forest"
	description = "Crimson-leaved trees on black soil, glowing embers drifting up from a distant volcano."
	min_level = 27
	music = "music_foundry"
	enemy_bias = {"brute": 1.5, "bomber": 1.3}
	sky_top = Color("6a4a6a")
	sky_horizon = Color("e8a07a")
	ground_bottom = Color("3a2226")
	sun_color = Color("ffb98a")
	sun_energy = 1.15
	sun_pitch = -24.0
	sun_yaw = -40.0
	ambient_energy = 0.95
	fog_color = Color("9a4a3a")
	fog_density = 0.0032
	top_color = Color("7a2a2a")
	side_color = Color("2e2a2e")
	rim_color = Color("5a4a4a")
	plank_color = Color("3a2a26")
	accent = Color("ff4a3d")


## Basalt columns with a dark red-brown top, red grass tufts and a few glowing cracks.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(size, Mk.vary(side_color, r, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0)), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.04), Vector3(0, -0.15, 0)), root)
	for i in 2:
		gen.add_deco(Mk.box(Vector3(size.x + 0.08, 0.2, size.z + 0.08), side_color.darkened(0.3 + 0.1 * i), Vector3(0, -0.6 - size.y * 0.38 * i, 0)), root)
	gen.add_deco(Mk.cone(minf(size.x, size.z) * 0.42, size.y * 1.7, side_color.darkened(0.35), Vector3(0, -size.y - size.y * 0.85, 0), Vector3(180, 0, 0), 6), root)
	# glowing cracks down the front and back faces
	for i in 3:
		var sz := 1.0 if i % 2 == 0 else -1.0
		var x := r.randf_range(-size.x * 0.4, size.x * 0.4)
		gen.add_deco(Mk.glowing(Mk.box(Vector3(0.1, size.y * r.randf_range(0.4, 0.8), 0.05), EMBER), EMBER, 2.4), root).position = Vector3(x, -0.6 - size.y * 0.35, sz * (size.z * 0.5 + 0.06))
	# thin red grass tufts
	for i in 14:
		var q := Vector3(r.randf_range(-size.x * 0.5 + 0.3, size.x * 0.5 - 0.3), 0.14, r.randf_range(-size.z * 0.5 + 0.3, size.z * 0.5 - 0.3))
		gen.add_deco(Mk.cone(0.05, r.randf_range(0.22, 0.4), Mk.vary(Color("c0332e"), r, 0.08), q, Vector3(r.randf_range(-12, 12), 0, r.randf_range(-12, 12)), 4), root)
	return root


## The default bridge with charred planks, plus a sagging iron chain between the posts.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if along.length() < 0.01:
		return root
	var right := along.normalized().cross(Vector3.UP)
	var spans := maxi(1, int(round(Vector3(b - a).length() / 2.6)))
	for side: float in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		for i in spans + 1:
			var base := a.lerp(b, float(i) / spans) + right * side * (width * 0.5 + 0.06)
			if i == 0:
				base -= along.normalized() * 0.35
			elif i == spans:
				base += along.normalized() * 0.35
			var top := base + Vector3.UP * 0.8
			gen.add_deco(Mk.cyl(0.07, 0.1, IRON, base + Vector3.UP * 0.97, Vector3.ZERO, -1.0, 6, 0.0, 0.5, 0.6), root)
			if i > 0:
				var mid := (prev + top) * 0.5 - Vector3.UP * 0.22
				_rod(gen, root, prev, mid, 0.045, IRON)
				_rod(gen, root, mid, top, 0.045, IRON)
				gen.add_deco(Mk.torus(0.03, 0.07, IRON.lightened(0.1), mid + Vector3.UP * 0.04, Vector3(90, 0, 0)), root)
			prev = top
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a crimson tree and a structure frame the robots
	var tree_side := -1.0 if r.randf() < 0.5 else 1.0
	_tree(gen, st, Vector3(tree_side * (hx - 1.0), 0, -hz + 1.0), r.randf_range(0.95, 1.25), true)
	if r.randf() < 0.5:
		_shrine(gen, st, Vector3(-tree_side * (hx - 1.4), 0, -hz + 1.4))
	else:
		_watchtower(gen, st, Vector3(-tree_side * (hx - 1.5), 0, -hz + 1.5))
	# sides: ember rocks, red grass, an ember lamp
	for side in [-1.0, 1.0]:
		for k in 2:
			var z := lerpf(hz - 1.3, -hz + 3.0, k) + r.randf_range(-0.5, 0.5)
			_ember_rock(gen, st, Vector3(side * (hx - 0.45), 0, z), r.randf_range(0.5, 0.8))
		for k in 3:
			_grass(gen, st, Vector3(side * (hx - 0.4), 0, lerpf(hz - 0.8, -hz + 2.0, k / 2.0) + r.randf_range(-0.4, 0.4)))
	_tree(gen, st, Vector3(tree_side * (hx - 0.5), 0, r.randf_range(-0.5, 1.0)), r.randf_range(0.7, 0.9), true)
	_lamp(gen, st, Vector3(-tree_side * (hx - 0.5), 0, hz - 0.7))
	# charcoal blocks along the back edge
	for i in 4:
		var x := lerpf(-hx + 2.5, hx - 2.5, i / 3.0)
		gen.add_deco(Mk.box(Vector3(r.randf_range(0.4, 0.8), r.randf_range(0.2, 0.4), 0.45), Mk.vary(rim_color, r), Vector3(x, 0.1, -hz + 0.3), Vector3(0, r.randf_range(-20, 20), 0)), st)
	# charred roots hanging off the sides
	for i in 4:
		var a := r.randf() * TAU
		gen.add_deco(Mk.cyl(0.04, r.randf_range(1.0, 2.6), Color("2a1e1e"), Vector3(cos(a) * hx, -1.0, sin(a) * hz), Vector3.ZERO, -1.0, 5), st)


## A crimson tree: black trunk, 3-4 deep red crowns (metadata "crown").
func _tree(gen: LevelGen, parent: Node3D, p: Vector3, s: float, solid: bool) -> void:
	var r := gen.rng
	var trunk := Mk.cyl(0.17 * s, 2.5 * s, Color("1a1416"), p + Vector3.UP * 1.25 * s, Vector3.ZERO, 0.1 * s, 7)
	if solid:
		gen.add_solid(trunk, parent)
	else:
		gen.add_deco(trunk, parent)
	for i in 3 + (r.randi() % 2):
		var off := Vector3(r.randf_range(-0.7, 0.7), r.randf_range(0.0, 0.9), r.randf_range(-0.7, 0.7)) * s
		var crown := Mk.sphere(r.randf_range(0.6, 0.95) * s, Mk.vary(CRIMSON, r, 0.08), p + Vector3.UP * 2.7 * s + off, 8)
		crown.set_meta("crown", true)
		gen.add_deco(crown, parent)
	# a few glowing leaves
	for i in 2:
		gen.add_deco(Mk.sphere(0.08 * s, Color("ff5a3a"), p + Vector3(r.randf_range(-0.9, 0.9), 2.5 * s, r.randf_range(-0.9, 0.9)) * s, 6, 0.8), parent)


## Dark rock with an orange glow overlay.
func _ember_rock(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	var rock := Mk.sphere(s * 0.5, Mk.vary(Color("2a2426"), gen.rng, 0.05), p + Vector3.UP * s * 0.18, 7)
	rock.scale = Vector3(1.2, 0.6, 1.0)
	rock.material_overlay = Mk.mat(Color(1.0, 0.42, 0.1, 0.3), 1.6)
	rock.set_meta("ember", true)
	gen.add_deco(rock, st)


func _grass(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	for i in 4:
		gen.add_deco(Mk.cone(0.045, r.randf_range(0.3, 0.55), Mk.vary(Color("c0332e"), r, 0.08), p + Vector3(r.randf_range(-0.2, 0.2), 0.2, r.randf_range(-0.2, 0.2)), Vector3(r.randf_range(-15, 15), 0, r.randf_range(-15, 15)), 4), st)


## Ember shrine: a stone plinth, a dark bowl and a glowing flame.
func _shrine(gen: LevelGen, st: Station, p: Vector3) -> void:
	var stone := Color("3a3436")
	gen.add_deco(Mk.box(Vector3(1.5, 0.35, 1.5), stone, p + Vector3.UP * 0.17), st)
	gen.add_deco(Mk.box(Vector3(1.1, 0.5, 1.1), stone.lightened(0.05), p + Vector3.UP * 0.6), st)
	gen.add_deco(Mk.cyl(0.25, 0.3, IRON.darkened(0.3), p + Vector3.UP * 1.0, Vector3.ZERO, 0.5, 10, 0.0, 0.5, 0.6), st)
	var fire := Mk.glowing(Mk.cone(0.3, 0.7, EMBER, p + Vector3.UP * 1.45, Vector3.ZERO, 7), Color("ff8a2a"), 3.2)
	fire.set_meta("shrine_fire", true)
	gen.add_deco(fire, st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.3, Color("ffb04a"), p + Vector3.UP * 1.15, 8), Color("ffb04a"), 2.6), st)
	for sx in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(0.12, 1.6, 0.12), Color("1a1416"), p + Vector3(sx * 0.7, 1.15, 0.6)), st)


## Charred watchtower: 4 thin black posts, a small platform and a pyramid roof, 6.8 m tall.
func _watchtower(gen: LevelGen, st: Station, p: Vector3) -> void:
	var black := Color("1a1416")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			gen.add_deco(Mk.cyl(0.07, 6.0, black, p + Vector3(sx * 0.9, 3.0, sz * 0.9), Vector3.ZERO, 0.06, 6), st)
	gen.add_deco(Mk.box(Vector3(2.1, 0.12, 2.1), Color("3a2a26"), p + Vector3.UP * 3.9), st)
	for sx in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(0.05, 0.05, 2.1), black, p + Vector3(sx * 0.95, 4.5, 0)), st)
		gen.add_deco(Mk.box(Vector3(2.1, 0.05, 0.05), black, p + Vector3(0, 4.5, sx * 0.95)), st)
	gen.add_deco(Mk.cone(1.7, 0.9, Color("2a2426"), p + Vector3.UP * 6.45, Vector3(0, 45, 0), 4), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.18, EMBER, p + Vector3.UP * 4.5, 8), Color("ff8a2a"), 3.0), st)
	# a leaning ladder
	gen.add_deco(Mk.box(Vector3(0.5, 4.0, 0.06), Color("3a2a26"), p + Vector3(0, 1.95, 1.2), Vector3(-8, 0, 0)), st)


func _lamp(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.05, 1.7, Color("1a1416"), p + Vector3.UP * 0.85, Vector3.ZERO, -1.0, 6), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.14, accent, p + Vector3.UP * 1.8), Color("ff7a4a"), 3.2), st)
	gen.add_deco(Mk.cone(0.2, 0.15, IRON, p + Vector3.UP * 1.95, Vector3.ZERO, 6), st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	# charcoal-black soil
	var soil := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	soil.mesh = pm
	soil.material_override = Mk.mat(CHAR, 0.0, 0.95, 0.0)
	soil.position = Vector3(c.x, sea_y, c.z)
	gen.add_deco(soil)
	# a wall of crimson trees: an inner ring and a taller outer ring
	for i in 22:
		var a := i * TAU / 22.0 + r.randf_range(-0.08, 0.08)
		var d := reach + r.randf_range(14.0, 50.0)
		_big_tree(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), r.randf_range(2.2, 3.2), 3)
	for i in 14:
		var a := i * TAU / 14.0 + r.randf_range(-0.1, 0.1)
		var d := reach + r.randf_range(70.0, 120.0)
		_big_tree(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), r.randf_range(4.0, 5.5), 2)
	_volcano(gen, c, sea_y, reach)
	# dark ash clouds lit red from below
	for i in 7:
		var a := r.randf() * TAU
		var d := r.randf_range(60.0, 160.0)
		var cl := Mk.sphere(r.randf_range(10.0, 18.0), Color(0.3, 0.16, 0.2, 0.75), Vector3(c.x + cos(a) * d, r.randf_range(30.0, 52.0), c.z + sin(a) * d), 10, 0.15)
		cl.scale = Vector3(2.6, 0.2, 1.0)
		cl.rotation.y = r.randf() * TAU
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gen.add_deco(cl)
	# glowing embers drifting up: one emitter, 56 particles
	var p := CPUParticles3D.new()
	p.amount = 56
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(bs.x * 0.5 + 16.0, 0.5, bs.z * 0.5 + 16.0)
	var pq := BoxMesh.new()
	pq.size = Vector3(0.09, 0.09, 0.09)
	p.mesh = pq
	p.material_override = Mk.glow(Color("ff8a3a"), 3.2)
	p.direction = Vector3(0.2, 1, 0.1)
	p.spread = 30.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0.25, 0.9, 0.1)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(c.x, c.y - 8.0, c.z)
	p.name = "Embers"
	gen.add_deco(p)


## A giant crimson tree: black trunk and a few big crowns.
func _big_tree(gen: LevelGen, base: Vector3, s: float, crowns: int) -> void:
	var r := gen.rng
	gen.add_deco(Mk.cyl(0.8 * s, 8.0 * s, Color("1a1416"), base + Vector3.UP * 4.0 * s, Vector3.ZERO, 0.45 * s, 7))
	for i in crowns:
		var off := Vector3(r.randf_range(-1.8, 1.8), r.randf_range(0.0, 2.2), r.randf_range(-1.8, 1.8)) * s
		var b := Mk.sphere(r.randf_range(2.6, 3.8) * s, Mk.vary(CRIMSON, r, 0.08), base + Vector3.UP * 8.5 * s + off, 8)
		b.set_meta("big_crown", true)
		gen.add_deco(b)


## A far volcano: a tall dark cone with a glowing crater, lava streaks and a smoke plume.
func _volcano(gen: LevelGen, c: Vector3, sea_y: float, reach: float) -> void:
	var r := gen.rng
	var a := r.randf() * TAU
	var h := 78.0
	var rb := 100.0
	var rt := 15.0
	var base := Vector3(c.x + cos(a) * (reach + 150.0), sea_y, c.z + sin(a) * (reach + 150.0))
	var sides := 24
	var cone := Mk.cyl(rb, h, Color("2a2224"), base + Vector3.UP * h * 0.5, Vector3.ZERO, rt, sides, 0.0, 0.95, 0.0)
	cone.name = "Volcano"
	gen.add_deco(cone)
	var crater := Mk.glowing(Mk.cyl(rt + 0.5, 2.0, EMBER, base + Vector3.UP * (h + 0.2), Vector3.ZERO, -1.0, sides), Color("ff7a2a"), 3.4)
	crater.name = "Crater"
	gen.add_deco(crater)
	# Lava flows on the side facing the level (REVIEW P5-P9: the old 0.6 m wide fins read as thin
	# lines across the view). Each flow is 4 flat segments lying on the slope (box x = slope normal,
	# y = down the slope, z = across), widening from 3 m at the crater to ~8 m at the foot, with a
	# small wander, then a flat tongue and a pool on the black soil at the foot.
	var ap := cos(PI / sides)   # facet centres sit at radius * ap
	var tilt := atan2((rb - rt) * ap, h)
	var nrm := Vector3(h, (rb - rt) * ap, 0).normalized()
	var slope_len := Vector2((rb - rt) * ap, h).length()
	var lava := Color("ff5a1a")
	for k in 4:
		var yaw := -(a + PI) + (k - 1.5) * 0.4 + r.randf_range(-0.08, 0.08)
		var t0 := 0.0
		for s in 4:
			var t1 := (s + 1) / 4.0
			yaw += r.randf_range(-0.05, 0.05)
			var tc := (t0 + t1) * 0.5
			var w := lerpf(3.0, 8.0, tc) * r.randf_range(0.8, 1.15)
			var seg := Mk.glowing(Mk.box(Vector3(1.2, slope_len * (t1 - t0) + 1.5, w), lava), lava, 1.7)
			var turn := Basis(Vector3.UP, yaw)
			seg.transform = Transform3D(turn * Basis(Vector3.BACK, tilt), base + turn * (Vector3((rt + (rb - rt) * tc) * ap, h * (1.0 - tc), 0) + nrm * 0.3))
			seg.set_meta("lava", true)
			gen.add_deco(seg)
			t0 = t1
		# the flow spreads out on the ground at the foot
		var turn := Basis(Vector3.UP, yaw)
		var tongue_len := r.randf_range(14.0, 26.0)
		var tongue := Mk.glowing(Mk.box(Vector3(tongue_len, 0.4, r.randf_range(7.0, 10.0)), lava), lava, 1.5)
		tongue.transform = Transform3D(turn, base + turn * Vector3(rb * ap + tongue_len * 0.5 - 2.0, 0.15, 0))
		tongue.set_meta("lava", true)
		gen.add_deco(tongue)
		var pool := Mk.glowing(Mk.cyl(r.randf_range(6.0, 9.0), 0.4, lava, Vector3.ZERO, Vector3.ZERO, -1.0, 12), lava.darkened(0.1), 1.4)
		pool.transform = Transform3D(turn * Basis.from_scale(Vector3(1.0, 1.0, 0.6)), base + turn * Vector3(rb * ap + tongue_len, 0.15, 0))
		pool.set_meta("lava", true)
		gen.add_deco(pool)
	for k in 3:
		var puff := Mk.sphere(r.randf_range(9.0, 14.0), Color(0.22, 0.14, 0.17, 0.8), base + Vector3(r.randf_range(-6, 6), h + 12.0 + k * 10.0, r.randf_range(-6, 6)), 10, 0.1)
		puff.scale = Vector3(1.0, 0.7, 1.0)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gen.add_deco(puff)
