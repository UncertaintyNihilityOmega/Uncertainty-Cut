extends BiomeDef
## Mossy Foundry: the inside of an old robot foundry, half reclaimed by moss and light wells.
## Platforms are steel decks with hazard-striped edges, moss patches and a smelter glow under
## the lip; bridges are conveyor belts (cleats, side rails, roller caps). Far scenery: dormant
## giant robot frames, slow gantry cranes, huge turning gears, a molten pit far below, iron
## columns with glowing windows, skylight god rays and vines growing down from the girders.
## Darker than the other biomes but readable (ambient 0.85, warm fog, bright hazard yellow).

const STEEL := Color("6d757d")
const STEEL_DARK := Color("3d434a")
const STEEL_DEEP := Color("2a2f35")
const RUST := Color("8a5a3e")
const HAZARD := Color("f2c230")
const HAZARD_DARK := Color("24262a")
const MOSS := Color("5f9a48")
const MOSS_DARK := Color("3f7a3a")
const MOLTEN := Color("ff7a24")
const EMBER := Color("ffb454")
const BELT := Color("2c2f34")
const CHAIN := Color("7a838c")


func _init() -> void:
	id = "foundry"
	display_name = "Mossy Foundry"
	description = "An old robot foundry reclaimed by moss: steel decks, conveyor bridges, sleeping giants and shafts of light."
	min_level = 36
	music = "music_foundry"
	enemy_bias = {"brute": 1.5, "thresher": 1.5}
	sky_top = Color("3a3038")
	sky_horizon = Color("c8774a")
	ground_bottom = Color("2a1c18")
	sun_color = Color("ffc890")
	sun_energy = 1.25
	sun_pitch = -55.0
	sun_yaw = 25.0
	ambient_energy = 0.85
	fog_color = Color("7a4a35")
	fog_density = 0.0065
	top_color = STEEL
	side_color = STEEL_DARK
	rim_color = CHAIN
	plank_color = Color("4a4e55")
	accent = MOLTEN


## A stronger glow so the smelter light, lamps and god rays bloom in the dim hall.
func make_environment() -> Environment:
	var env := super.make_environment()
	env.glow_intensity = 0.9
	env.adjustment_saturation = 1.06
	return env


## Steel deck: dark girder body, lighter top plate, a hazard-striped edge on both long sides,
## moss patches and ferns near the edges, a smelter glow strip under the lip and truss feet.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(Vector3(size.x, size.y, size.z), Mk.vary(side_color, r, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0), Vector3.ZERO, 0.0, 0.6, 0.35), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.03), Vector3(0, -0.15, 0), Vector3.ZERO, 0.0, 0.55, 0.3), root)
	# hazard stripes: a dark strip with yellow slanted bars along both long edges
	var n := maxi(4, int(size.x / 1.1))
	for sz in [-1.0, 1.0]:
		var zz: float = sz * (size.z * 0.5 - 0.1)
		gen.add_deco(Mk.box(Vector3(size.x, 0.025, 0.3), HAZARD_DARK, Vector3(0, 0.012, zz)), root)
		for i in n:
			var x := lerpf(-size.x * 0.5 + 0.35, size.x * 0.5 - 0.35, (i + 0.5) / n)
			var bar := Mk.box(Vector3(0.3, 0.03, 0.2), HAZARD, Vector3(x, 0.025, zz), Vector3(0, 40, 0))
			bar.set_meta("foundry", "stripe")
			gen.add_deco(bar, root)
	# a darker rivet band and a smelter-glow strip along the front lip
	gen.add_deco(Mk.box(Vector3(size.x + 0.25, 0.12, size.z + 0.25), STEEL_DEEP, Vector3(0, -size.y * 0.55 - 0.15, 0)), root)
	var glow_strip := Mk.glowing(Mk.box(Vector3(size.x * 0.9, 0.05, 0.05), MOLTEN, Vector3(0, -0.36, size.z * 0.5 + 0.12)), MOLTEN, 1.6)
	glow_strip.set_meta("foundry", "edge_glow")
	gen.add_deco(glow_strip, root)
	# moss patches and ferns pushing through near the edges
	for i in 3:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(r.randf_range(-size.x * 0.5 + 0.6, size.x * 0.5 - 0.6), 0.03, side * (size.z * 0.5 - r.randf_range(0.6, 1.1)))
		var patch := Mk.sphere(r.randf_range(0.3, 0.55), Mk.vary(MOSS, r, 0.05), p, 6)
		patch.scale = Vector3(1.0, 0.14, 0.8)
		patch.set_meta("foundry", "moss")
		gen.add_deco(patch, root)
		if i % 2 == 0:
			gen.add_deco(Mk.cone(0.06, 0.3, MOSS_DARK, p + Vector3(0.1, 0.15, 0), Vector3(0, 0, -14), 4), root)
			gen.add_deco(Mk.cone(0.06, 0.26, MOSS, p + Vector3(-0.1, 0.13, 0.05), Vector3(0, 0, 16), 4), root)
	# truss feet hanging under the deck
	var feet := maxi(2, int(size.x / 3.0))
	for i in feet:
		var x := lerpf(-size.x * 0.5 + 0.8, size.x * 0.5 - 0.8, (i + 0.5) / feet)
		gen.add_deco(Mk.box(Vector3(0.22, size.y * 1.5, 0.22), STEEL_DEEP, Vector3(x, -size.y - size.y * 0.55, 0), Vector3(0, 0, 0), 0.0, 0.6, 0.4), root)
	gen.add_deco(Mk.cone(minf(size.x, size.z) * 0.35, size.y * 1.4, STEEL_DEEP, Vector3(0, -size.y - size.y * 0.7, 0), Vector3(180, 0, 0), 4), root)
	return root


## A conveyor belt: the default rails (dark posts, chain-grey ropes) over a rubber belt with
## cleats, steel side rails and roller caps on both sides.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var length := (b - a).length()
	gen.add_deco(Mk.box(Vector3(width - 0.1, 0.03, length), BELT, Vector3(0, 0.075, 0), Vector3.ZERO, 0.0, 0.9), root)
	for side in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(0.14, 0.2, length + 0.1), STEEL, Vector3(side * (width * 0.5 + 0.02), 0.0, 0), Vector3.ZERO, 0.0, 0.5, 0.4), root)
	var caps := maxi(3, int(length / 1.1))
	for i in caps:
		var z := -length * 0.5 + (i + 0.5) * length / caps
		for side in [-1.0, 1.0]:
			gen.add_deco(Mk.cyl(0.07, 0.1, STEEL_DEEP, Vector3(side * (width * 0.5 + 0.1), 0.04, z), Vector3(0, 0, 90), -1.0, 8, 0.0, 0.5, 0.5), root)
	var cleats := maxi(2, int(length / 1.2))
	for i in cleats:
		var z := lerpf(-length * 0.45, length * 0.45, (i + 0.5) / float(cleats))
		gen.add_deco(Mk.box(Vector3(width - 0.3, 0.035, 0.1), RUST, Vector3(0, 0.1, z)), root)
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: a smelter pot and a crane post (they frame the robots)
	var pot_side := -1.0 if r.randf() < 0.5 else 1.0
	_smelter(gen, st, Vector3(pot_side * (hx - 1.1), 0, -hz + 1.1), r.randf_range(0.9, 1.2))
	if r.randf() < 0.6:
		_crane(gen, st, Vector3(-pot_side * (hx - 1.0), 0, -hz + 1.0), r.randf_range(0.9, 1.15))
	else:
		_smelter(gen, st, Vector3(-pot_side * (hx - 1.1), 0, -hz + 1.1), r.randf_range(0.75, 0.95))
	# sides: grate beds with plants growing through (all under 0.5 m) and a cage lamp
	for side in [-1.0, 1.0]:
		for k in 3:
			var z := lerpf(hz - 1.0, -hz + 2.5, k / 2.0) + r.randf_range(-0.4, 0.4)
			_grate_plant(gen, st, Vector3(side * (hx - 0.4), 0, z))
	_lamp(gen, st, Vector3((-1.0 if r.randf() < 0.5 else 1.0) * (hx - 0.5), 0, hz - 0.7))
	# low steel crates and pipe stubs along the back edge
	for i in 5:
		var x := lerpf(-hx + 2.0, hx - 2.0, i / 4.0)
		if i % 2 == 0:
			var crate := Mk.box(Vector3(r.randf_range(0.5, 0.8), r.randf_range(0.25, 0.4), 0.45), Mk.vary(STEEL_DARK, r, 0.04), Vector3(x, 0.15, -hz + 0.3), Vector3(0, r.randf_range(-15, 15), 0), 0.0, 0.6, 0.3)
			gen.add_deco(crate, st)
			gen.add_deco(Mk.box(Vector3(0.12, 0.03, 0.3), HAZARD, Vector3(x, 0.32, -hz + 0.3)), st)
		else:
			gen.add_deco(Mk.cyl(0.11, 0.7, RUST, Vector3(x, 0.12, -hz + 0.3), Vector3(0, 0, 90), -1.0, 8, 0.0, 0.7, 0.3), st)
			gen.add_deco(Mk.torus(0.08, 0.15, STEEL, Vector3(x + 0.3, 0.12, -hz + 0.3), Vector3(0, 90, 0), 0.0, 0.5, 0.4), st)
	# chains hanging off the side edges
	for i in 4:
		var a := r.randf() * TAU
		var p := Vector3(cos(a) * hx, -0.3, sin(a) * hz)
		gen.add_deco(Mk.cyl(0.035, r.randf_range(1.2, 2.8), CHAIN, p + Vector3.DOWN * 1.0, Vector3.ZERO, -1.0, 5, 0.0, 0.5, 0.5), st)


## A smelter pot: dark iron cauldron on short legs with a glowing molten top. p = station-local foot.
func _smelter(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	var pot := Mk.cyl(0.62 * s, 0.85 * s, STEEL_DEEP, p + Vector3.UP * 0.62 * s, Vector3.ZERO, 0.5 * s, 10, 0.0, 0.6, 0.35)
	gen.add_solid(pot, st)
	gen.add_deco(Mk.torus(0.52 * s, 0.68 * s, RUST, p + Vector3.UP * 1.05 * s, Vector3.ZERO, 0.0, 0.6, 0.3), st)
	var top := Mk.glowing(Mk.cyl(0.54 * s, 0.04, MOLTEN, p + Vector3.UP * 1.0 * s, Vector3.ZERO, -1.0, 10), MOLTEN, 2.2)
	top.set_meta("foundry", "smelter")
	gen.add_deco(top, st)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		gen.add_deco(Mk.box(Vector3(0.12, 0.3, 0.12) * s, STEEL_DARK, p + Vector3(cos(a) * 0.4 * s, 0.15 * s, sin(a) * 0.4 * s)), st)
	# a spout lip and a chimney bracket
	gen.add_deco(Mk.box(Vector3(0.3, 0.1, 0.3) * s, STEEL_DARK, p + Vector3(0.0, 1.0 * s, 0.6 * s), Vector3(20, 0, 0)), st)


## A crane post: a solid steel pillar with a boom, a hanging chain and a hook.
func _crane(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	gen.add_solid(Mk.box(Vector3(0.28, 2.8 * s, 0.28), STEEL_DARK, p + Vector3.UP * 1.4 * s, Vector3.ZERO, 0.0, 0.6, 0.35), st)
	gen.add_deco(Mk.box(Vector3(0.5, 0.12, 0.5), HAZARD, p + Vector3.UP * 0.35, Vector3.ZERO), st)
	gen.add_deco(Mk.box(Vector3(1.7 * s, 0.14, 0.14), STEEL, p + Vector3(0.55 * s, 2.8 * s, 0), Vector3.ZERO, 0.0, 0.5, 0.4), st)
	gen.add_deco(Mk.box(Vector3(0.1, 0.1, 0.9 * s), STEEL_DARK, p + Vector3(0.0, 2.55 * s, 0.0), Vector3(0, 0, 40)), st)
	var cx := 1.25 * s
	gen.add_deco(Mk.cyl(0.03, 1.3 * s, CHAIN, p + Vector3(cx, 2.15 * s, 0), Vector3.ZERO, -1.0, 5, 0.0, 0.5, 0.5), st)
	gen.add_deco(Mk.torus(0.07, 0.16, RUST, p + Vector3(cx, 1.42 * s, 0), Vector3(90, 0, 0), 0.0, 0.6, 0.3), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.07, Color("ff5030"), p + Vector3(0, 2.95 * s, 0.16), 6), Color("ff5030"), 2.5), st)


## A low grate bed with plants pushing through the bars. Everything stays under 0.5 m.
func _grate_plant(gen: LevelGen, st: Station, p: Vector3) -> void:
	var r := gen.rng
	gen.add_deco(Mk.box(Vector3(0.7, 0.05, 0.5), STEEL_DARK, p + Vector3.UP * 0.03, Vector3(0, r.randf_range(-12, 12), 0), 0.0, 0.6, 0.4), st)
	for i in 2:
		gen.add_deco(Mk.box(Vector3(0.04, 0.04, 0.5), STEEL, p + Vector3(-0.1 + i * 0.2, 0.06, 0)), st)
	for i in 3:
		var q := p + Vector3(r.randf_range(-0.25, 0.25), 0.05, r.randf_range(-0.2, 0.2))
		var h := r.randf_range(0.18, 0.4)
		gen.add_deco(Mk.cone(0.05, h, MOSS if i % 2 == 0 else MOSS_DARK, q + Vector3.UP * h * 0.5, Vector3(r.randf_range(-18, 18), 0, r.randf_range(-18, 18)), 4), st)
	var patch := Mk.sphere(0.22, Mk.vary(MOSS, r, 0.05), p + Vector3.UP * 0.07, 6)
	patch.scale = Vector3(1.0, 0.3, 0.9)
	patch.set_meta("foundry", "moss")
	gen.add_deco(patch, st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.05, Color("ffe08a"), p + Vector3(r.randf_range(-0.2, 0.2), 0.34, r.randf_range(-0.15, 0.15)), 6), Color("ffe08a"), 1.8), st)


## A cage lamp: iron post, a glowing smelter-orange bulb in a ring cage and a conical shade.
func _lamp(gen: LevelGen, st: Station, p: Vector3) -> void:
	gen.add_solid(Mk.cyl(0.05, 1.8, STEEL_DARK, p + Vector3.UP * 0.9, Vector3.ZERO, -1.0, 6, 0.0, 0.6, 0.35), st)
	gen.add_deco(Mk.glowing(Mk.sphere(0.15, EMBER, p + Vector3.UP * 1.9), Color("ffb060"), 3.0), st)
	gen.add_deco(Mk.torus(0.17, 0.2, STEEL_DARK, p + Vector3.UP * 1.9, Vector3.ZERO, 0.0, 0.5, 0.4), st)
	gen.add_deco(Mk.cone(0.24, 0.15, STEEL_DARK, p + Vector3.UP * 2.1, Vector3.ZERO, 8), st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	# big pieces stand outside this (REVIEW P5-P9: fixed 65-150 m distances put giants and
	# crane booms among the stations of big levels)
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	# the molten pit far below, with dark crust slabs floating on it
	var pit := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	pit.mesh = pm
	pit.material_override = Mk.mat(Color("ff6a1f"), 0.9, 0.9, 0.0)
	pit.position = Vector3(c.x, sea_y - 1.0, c.z)
	pit.name = "SmelterPit"
	gen.add_deco(pit)
	for i in 18:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * 220.0
		var crust := Mk.box(Vector3(r.randf_range(14.0, 34.0), 1.2, r.randf_range(10.0, 26.0)), Mk.vary(Color("2e2220"), r, 0.03), Vector3(c.x + cos(a) * d, sea_y - 0.4, c.z + sin(a) * d), Vector3(0, r.randf() * 180.0, 0))
		crust.set_meta("foundry", "crust")
		gen.add_deco(crust)
	# iron hall columns ringing the level, each with a glowing window slit
	for i in 14:
		var a := i * TAU / 14.0 + r.randf_range(-0.12, 0.12)
		var d := maxf(r.randf_range(185.0, 225.0), reach + r.randf_range(20.0, 50.0))
		var h := r.randf_range(110.0, 150.0)
		var base := Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d)
		gen.add_deco(Mk.cyl(r.randf_range(5.0, 8.0), h, Mk.vary(Color("3a3236"), r, 0.03), base + Vector3.UP * h * 0.5, Vector3.ZERO, -1.0, 8))
		var win := Mk.glowing(Mk.box(Vector3(1.6, r.randf_range(14.0, 26.0), 0.5), MOLTEN, base + Vector3(-cos(a) * 5.6, r.randf_range(20.0, 60.0), -sin(a) * 5.6), Vector3(0, rad_to_deg(-a) + 90.0, 0)), MOLTEN, 1.6)
		win.set_meta("foundry", "window")
		gen.add_deco(win)
	# dormant giant robot frames standing in the dark, moss on their shoulders
	for i in 6:
		var a := i * TAU / 6.0 + r.randf_range(-0.3, 0.3)
		var d := maxf(r.randf_range(85.0, 150.0), reach + r.randf_range(32.0, 70.0))   # ~28 m half width at s 1.35
		_giant(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), a, r.randf_range(0.9, 1.35))
	# huge slow gears on the far wall
	for i in 5:
		var a := r.randf() * TAU
		var d := maxf(r.randf_range(110.0, 150.0), reach + r.randf_range(20.0, 50.0))
		var gear := Spinner.new(Vector3(0, 0, r.randf_range(0.08, 0.2) * (1.0 if i % 2 == 0 else -1.0)))
		gear.position = Vector3(c.x + cos(a) * d, r.randf_range(10.0, 45.0), c.z + sin(a) * d)
		gear.rotation.y = -a + PI * 0.5
		gen.add_deco(gear)
		_gear(gear, r.randf_range(8.0, 14.0))
	# gantry cranes: a pillar, a turning boom, a chain and a hook
	for i in 4:
		var a := r.randf() * TAU
		var d := maxf(r.randf_range(65.0, 110.0), reach + r.randf_range(42.0, 70.0))   # boom <= 37 m
		_gantry(gen, Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d), r.randf_range(34.0, 46.0))
	# ceiling girders high above, and skylight god rays falling between them
	for i in 7:
		var a := r.randf() * PI
		var gl := r.randf_range(160.0, 260.0)
		var gp := Vector3(c.x + r.randf_range(-70.0, 70.0), r.randf_range(75.0, 95.0), c.z + r.randf_range(-70.0, 70.0))
		gen.add_deco(Mk.box(Vector3(gl, 4.0, 4.0), Color("2a2528"), gp, Vector3(0, rad_to_deg(a), 0)))
		gen.add_deco(Mk.box(Vector3(gl, 0.8, 7.0), Color("332c30"), gp + Vector3(0, -1.6, 0), Vector3(0, rad_to_deg(a), 0)))
	for i in 9:
		var a := r.randf() * TAU
		var d := maxf(r.randf_range(25.0, 120.0), reach + r.randf_range(0.0, 40.0))
		var h := r.randf_range(95.0, 125.0)
		var ray := Mk.glowing(Mk.box(Vector3(r.randf_range(3.0, 6.0), h, r.randf_range(3.0, 6.0)), Color(1.0, 0.86, 0.52, 0.15), Vector3(c.x + cos(a) * d, sea_y + h * 0.5 - 10.0, c.z + sin(a) * d), Vector3(r.randf_range(-12, 12), r.randf() * 180.0, r.randf_range(-12, 12))), Color(1.0, 0.86, 0.52, 0.15), 1.0)
		ray.set_meta("foundry", "ray")
		gen.add_deco(ray)
	# vines growing down from the girders (thin, with leaf clumps)
	for i in 14:
		var a := r.randf() * TAU
		var d := r.randf_range(35.0, 130.0)
		var l := r.randf_range(10.0, 30.0)
		var top := Vector3(c.x + cos(a) * d, r.randf_range(68.0, 78.0), c.z + sin(a) * d)
		var vine := Mk.cyl(0.14, l, MOSS_DARK, top + Vector3.DOWN * l * 0.5, Vector3.ZERO, -1.0, 4)
		vine.set_meta("foundry", "vine")
		gen.add_deco(vine)
		for k in 2:
			gen.add_deco(Mk.sphere(r.randf_range(0.7, 1.3), Mk.vary(MOSS, r, 0.05), top + Vector3.DOWN * l * r.randf_range(0.3, 0.95), 6))
	# drifting embers
	for i in 16:
		var a := r.randf() * TAU
		var d := r.randf_range(25.0, 150.0)
		var rad := 0.35 if i % 2 == 0 else 0.6
		var em := Mk.glowing(Mk.sphere(rad, EMBER, Vector3(c.x + cos(a) * d, r.randf_range(sea_y + 2.0, 40.0), c.z + sin(a) * d), 6), EMBER, 2.4)
		em.set_meta("foundry", "ember")
		gen.add_deco(em)


## A giant dormant robot: boots, legs, a slab torso with a chest vent, shoulders, hanging arms,
## a boxy head and a dull ember eye. s scales the whole frame (about 50 m tall at 1.0).
func _giant(gen: LevelGen, base: Vector3, a: float, s: float) -> void:
	var r := gen.rng
	var holder := Node3D.new()
	holder.position = base
	holder.rotation.y = -a + PI * 0.5
	gen.add_deco(holder)
	var dark := Color("2c2a2e")
	var mid := Color("3b3a40")
	holder.set_meta("foundry", "frame")
	for side in [-1.0, 1.0]:
		holder.add_child(Mk.box(Vector3(7.0, 3.0, 11.0) * s, dark, Vector3(side * 6.0 * s, 1.5 * s, 0)))
		holder.add_child(Mk.box(Vector3(5.0, 20.0, 5.0) * s, mid, Vector3(side * 6.0 * s, 13.0 * s, 0)))
		holder.add_child(Mk.box(Vector3(5.0, 3.0, 6.0) * s, dark, Vector3(side * 6.0 * s, 24.0 * s, 0)))
	holder.add_child(Mk.box(Vector3(22.0, 5.0, 12.0) * s, dark, Vector3(0, 27.0 * s, 0)))
	holder.add_child(Mk.box(Vector3(24.0, 16.0, 13.0) * s, mid, Vector3(0, 37.0 * s, 0)))
	var vent := Mk.glowing(Mk.box(Vector3(10.0, 2.0, 0.6) * s, Color("a8481c"), Vector3(0, 38.0 * s, -6.8 * s)), Color("a8481c"), 1.0)
	holder.add_child(vent)
	for side in [-1.0, 1.0]:
		holder.add_child(Mk.box(Vector3(9.0, 6.0, 9.0) * s, dark, Vector3(side * 16.0 * s, 43.0 * s, 0)))
		holder.add_child(Mk.box(Vector3(5.0, 22.0, 5.0) * s, mid, Vector3(side * 16.5 * s, 29.0 * s, 0)))
		var moss := Mk.sphere(3.4 * s, Mk.vary(MOSS_DARK, r, 0.04), Vector3(side * 16.0 * s, 46.0 * s, 0), 6)
		moss.scale = Vector3(1.0, 0.45, 1.0)
		holder.add_child(moss)
	holder.add_child(Mk.box(Vector3(10.0, 8.0, 9.0) * s, dark, Vector3(0, 49.0 * s, 0)))
	holder.add_child(Mk.glowing(Mk.box(Vector3(6.0, 1.4, 0.5) * s, Color("5a2a18"), Vector3(0, 50.0 * s, -4.7 * s)), Color("7a3a1c"), 1.4))


## One gear in the holder's local XY plane: a disc, a hub and ring teeth.
func _gear(holder: Node3D, rad: float) -> void:
	holder.add_child(Mk.cyl(rad, 2.0, Color("4a4448"), Vector3.ZERO, Vector3(90, 0, 0), -1.0, 16, 0.0, 0.6, 0.4))
	holder.add_child(Mk.cyl(rad * 0.28, 2.6, Color("6a5a52"), Vector3.ZERO, Vector3(90, 0, 0), -1.0, 10, 0.0, 0.6, 0.4))
	for k in 12:
		var ang := k * TAU / 12.0
		holder.add_child(Mk.box(Vector3(rad * 0.22, rad * 0.26, 2.0), Color("5a5256"), Vector3(cos(ang) * rad, sin(ang) * rad, 0), Vector3(0, 0, rad_to_deg(ang))))


## A gantry crane: a tall pillar, a boom that turns slowly and a swaying-looking chain with a hook.
func _gantry(gen: LevelGen, base: Vector3, h: float) -> void:
	gen.add_deco(Mk.box(Vector3(2.4, h, 2.4), Color("3a3438"), base + Vector3.UP * h * 0.5))
	gen.add_deco(Mk.box(Vector3(3.4, 1.0, 3.4), HAZARD, base + Vector3.UP * 1.5))
	var boom := Spinner.new(Vector3(0, 0.12, 0))
	boom.position = base + Vector3.UP * h
	gen.add_deco(boom)
	boom.set_meta("foundry", "crane")
	var l := h * 0.8
	boom.add_child(Mk.box(Vector3(l, 1.4, 1.4), Color("4a4448"), Vector3(l * 0.4, 0, 0), Vector3.ZERO, 0.0, 0.6, 0.4))
	boom.add_child(Mk.box(Vector3(l * 0.3, 2.0, 2.0), HAZARD_DARK, Vector3(-l * 0.18, 0, 0)))
	boom.add_child(Mk.cyl(0.12, h * 0.4, CHAIN, Vector3(l * 0.75, -h * 0.2, 0), Vector3.ZERO, -1.0, 5, 0.0, 0.5, 0.5))
	boom.add_child(Mk.torus(0.5, 1.1, RUST, Vector3(l * 0.75, -h * 0.4 - 0.8, 0), Vector3(90, 0, 0), 0.0, 0.6, 0.3))
	boom.add_child(Mk.glowing(Mk.sphere(0.5, Color("ff5030"), Vector3(l * 0.8, 0.9, 0), 6), Color("ff5030"), 2.5))
