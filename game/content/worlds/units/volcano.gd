extends BiomeDef
## Volcano Fields (v0.7, Open World): grey ash and black basalt cut by glowing lava under a smoky
## orange sky. No living plants at all: burned trees, obsidian shards, basalt, lava. The biome lives in
## the Open World (world_entry + world_meshes + world_prop + build_world_landmark + build_world_feature);
## its Islands overrides exist so the checker can build and test every piece today.
## The gigantic volcano (build_world_feature) is hollow: a tunnel, a hall with a lava pool, a dais that
## stays empty for the Lava Scythe building (v0.8) and a vent shaft up to the crater.

const ASH := Color("4a4442")
const BASALT := Color("2a2426")
const DARK := Color("231e21")
const OBSIDIAN := Color("15131c")
const LAVA := Color("ff5a1a")
const EMBER := Color("ff7a2a")
const IRON := Color("2a2628")
const CHAR_LO := Color("1a1716")
const CHAR_HI := Color("2e2826")

const MTN_H := 94.0      # crater rim above the hall floor
const MTN_R := 90.0      # base radius
const HALL_R := 28.0     # hall radius (flat inner face of the wall panels)
const HALL_H := 20.0     # wall height under the ceiling
const TUN_H := 7.0       # tunnel height; the tunnel is 6 m wide


func _init() -> void:
	id = "volcano"
	display_name = "Volcano Fields"
	description = "Grey ash, black basalt and burned trees around rivers of lava, under a smoky orange sky."
	min_level = 24
	islands = false   # Open World only (Organizer run 8: BiomeDef.islands): Islands pickers skip it; the checker forces it
	music = "music_foundry"
	enemy_bias = {"bomber": 1.4, "brute": 1.3}
	sky_top = Color("5a4048")
	sky_horizon = Color("e88a5a")
	ground_bottom = Color("1a1010")
	sun_color = Color("ffb07a")
	sun_energy = 1.2
	sun_pitch = -22.0
	sun_yaw = -40.0
	ambient_energy = 0.95
	fog_color = Color("8a5040")
	fog_density = 0.004
	top_color = Color("4a4442")
	side_color = Color("2a2426")
	rim_color = Color("6a5a54")
	plank_color = Color("3a3230")
	accent = Color("ff7a2a")


# ============================================================ Open World data

## The WorldGen.BIOMES entry (same keys) plus the optional Open World keys.
func world_entry() -> Dictionary:
	return {
		"id": "volcano", "name": "Volcano Fields", "music": "music_foundry", "t": 0.58, "m": -0.12,
		"base": 3.0, "amp": 10.0, "rough": 2.0,
		"top": Color("4a4442"), "top2": Color("5e5650"), "cliff": Color("2a2426"), "sand": Color("1e1a1a"),
		"sky_top": sky_top, "sky_horizon": sky_horizon, "sky_ground": Color("1a1010"), "fog": fog_color, "sun": sun_color,
		"props": {"burnt_tree": 1.2, "obsidian": 0.35, "rock": 0.35, "stump": 0.4, "patch": 0.5},
		"bias": enemy_bias,
		"liquid": "lava", "plant": "amber", "plants_per_square": 2,
		"landmark": "Obsidian Forge", "feature_chance": 0.2, "feature_radius": 95.0, "no_flora": true,
	}


## New prop parts (the shared "trunk", "rock" and "lit" parts are reused): a thin branch stub and an obsidian shard.
func world_meshes() -> Dictionary:
	return {
		"branch": {"mesh": Mk.cyl_mesh(0.07, 1.0, 0.03, 5), "mat": "mat", "fade": 90.0},
		"shard": {"mesh": Mk.prism_mesh(Vector3(0.5, 1.6, 0.22)), "mat": "glossy", "fade": 130.0},
	}


## Runs on a worker thread: pure maths, only put.call(part, Transform3D, Color) and shapes.append([...]).
func world_prop(put: Callable, shapes: Array, kind: String, at: Vector3, yaw: float, s: float, rng: RandomNumberGenerator) -> void:
	match kind:
		"burnt_tree":
			_wp_burnt_tree(put, shapes, at, yaw, s, rng)
		"stump":
			_wp_stump(put, shapes, at, yaw, s, rng)
		"obsidian":
			_wp_obsidian(put, at, yaw, s, rng)
		"patch":
			# a darker patch of ash: a flattened lens that melts into slopes
			var r := rng.randf_range(1.5, 3.5) * s
			var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(r, 0.1, r * rng.randf_range(0.6, 1.0)))
			put.call("rock", Transform3D(basis, at + Vector3.UP * 0.02), Color("2a2626").lerp(Color("3a3432"), rng.randf()))


## A y-axis-along-dir basis (pure maths).
static func _aim_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var ref := Vector3.RIGHT if absf(y.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x := ref.cross(y).normalized()
	var z := x.cross(y)
	return Basis(x, y, z)


## A bare branch stub on a trunk of height h at fraction frac, leaning out by tilt radians.
func _wp_branch(put: Callable, at: Vector3, b: Basis, h: float, kx: float, frac: float, az: float, tilt: float, length: float, col: Color, rng: RandomNumberGenerator) -> void:
	var radial := b * Vector3(cos(az), 0.0, sin(az))
	var dir := (radial * sin(tilt) + (b * Vector3.UP) * cos(tilt)).normalized()
	var base := at + b * Vector3(0.0, h * frac, 0.0) + radial * (0.22 - 0.06 * frac) * kx * 0.8
	var kb := rng.randf_range(0.8, 1.3)
	put.call("branch", Transform3D(_aim_y(dir) * Basis.from_scale(Vector3(kb, length, kb)), base + dir * length * 0.5), col)


## 1-3 small glowing ember spots on the trunk surface (the shared "lit" box part, glow 1.8).
func _wp_embers(put: Callable, at: Vector3, b: Basis, h: float, kx: float, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(1, 3):
		var frac := rng.randf_range(0.15, 0.8)
		var az := rng.randf() * TAU
		var rad := (0.22 - 0.06 * frac) * kx
		var radial := b * Vector3(cos(az), 0.0, sin(az))
		var pos := at + b * Vector3(0.0, h * frac, 0.0) + radial * (rad + 0.005)
		var xf := Transform3D(b * Basis(Vector3.UP, PI * 0.5 - az) * Basis.from_scale(Vector3(0.16, 0.2, 0.07)), pos)
		put.call("lit", xf, EMBER)


## Burned tree: charred trunk 0.25-0.45 m thick and 3-7 m tall, 2-3 bare branch stubs, no crown. One in
## three has ember spots, one in four is snapped half-way, one in eight lies fallen.
func _wp_burnt_tree(put: Callable, shapes: Array, at: Vector3, yaw: float, s: float, rng: RandomNumberGenerator) -> void:
	var roll := rng.randf()
	var h := rng.randf_range(3.0, 7.0) * clampf(s, 0.8, 1.25)
	var thick := rng.randf_range(0.25, 0.45)
	var kx := thick / 0.44   # the shared trunk part is 0.44 m across at its foot
	var col := CHAR_LO.lerp(CHAR_HI, rng.randf())
	var rot := Basis(Vector3.UP, yaw)
	if roll < 0.12:
		_wp_fallen(put, shapes, at, rot, h * 0.8, thick, col, rng)
		return
	var snapped := roll < 0.37
	if snapped:
		h *= rng.randf_range(0.45, 0.65)
	var b := rot * Basis.from_euler(Vector3(rng.randf_range(-0.07, 0.07), 0.0, rng.randf_range(-0.07, 0.07)))
	var xf := Transform3D(b * Basis.from_scale(Vector3(kx, h / 3.0, kx)), at + b * Vector3(0.0, h * 0.5 - 0.1, 0.0))
	put.call("trunk", xf, col)
	shapes.append(["trunk", xf])
	var top := 0.82 if snapped else 0.92
	for i in rng.randi_range(2, 3):
		_wp_branch(put, at, b, h, kx, rng.randf_range(0.4, top), rng.randf() * TAU, rng.randf_range(0.7, 1.1), rng.randf_range(0.7, 1.6), col, rng)
	if snapped:
		# the jagged broken top
		_wp_branch(put, at, b, h, kx, 0.97, rng.randf() * TAU, 0.3, rng.randf_range(0.4, 0.8), col, rng)
	if rng.randf() < 0.34:
		_wp_embers(put, at, b, h, kx, rng)


## A fallen trunk lying along the ground with two stubs pointing up.
func _wp_fallen(put: Callable, shapes: Array, at: Vector3, rot: Basis, length: float, thick: float, col: Color, rng: RandomNumberGenerator) -> void:
	var kx := thick / 0.44
	var lay := rot * Basis(Vector3(0, 0, 1), PI * 0.5)    # the trunk's y axis now runs along world -x (rotated by yaw)
	var axis := rot * Vector3(-1.0, 0.0, 0.0)
	put.call("trunk", Transform3D(lay * Basis.from_scale(Vector3(kx, length / 3.0, kx)), at + Vector3.UP * thick * 0.45), col)
	# trunk collision shapes are upright cylinders: a lying log gets a box instead (box size = scale x 1.4)
	shapes.append(["rock", Transform3D(rot * Basis.from_scale(Vector3(length, thick, thick) / 1.4), at + Vector3.UP * thick * 0.5)])
	for i in 2:
		var t := rng.randf_range(-0.35, 0.35) * length
		var side := rot * Vector3(0.0, 0.0, 1.0 if i == 0 else -1.0)
		var tilt := rng.randf_range(0.3, 0.7)
		var dir := (Vector3.UP * cos(tilt) + side * sin(tilt)).normalized()
		var kb := rng.randf_range(0.8, 1.3)
		var bl := rng.randf_range(0.6, 1.2)
		var base := at + axis * t + Vector3.UP * thick * 0.7
		put.call("branch", Transform3D(_aim_y(dir) * Basis.from_scale(Vector3(kb, bl, kb)), base + dir * bl * 0.5), col)


## A tree stump: 0.5-1.4 m of charred trunk with a splinter.
func _wp_stump(put: Callable, shapes: Array, at: Vector3, yaw: float, s: float, rng: RandomNumberGenerator) -> void:
	var hs := rng.randf_range(0.5, 1.4) * clampf(s, 0.8, 1.2)
	var thick := rng.randf_range(0.4, 0.7)
	var kx := thick / 0.44
	var col := CHAR_LO.lerp(CHAR_HI, rng.randf())
	var rot := Basis(Vector3.UP, yaw)
	var xf := Transform3D(rot * Basis.from_scale(Vector3(kx, hs / 3.0, kx)), at + Vector3.UP * (hs * 0.5 - 0.1))
	put.call("trunk", xf, col)
	shapes.append(["trunk", xf])
	_wp_branch(put, at, rot, hs, kx, 0.95, rng.randf() * TAU, 0.25, rng.randf_range(0.3, 0.7), col, rng)
	if rng.randf() < 0.4:
		_wp_embers(put, at, rot, hs, kx, rng)


## Obsidian: a cluster of 2-4 thin tilted glossy shards.
func _wp_obsidian(put: Callable, at: Vector3, _yaw: float, s: float, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(2, 4):
		var sc := rng.randf_range(0.6, 1.5) * s
		var off := Vector3(rng.randf_range(-0.9, 0.9), 0.0, rng.randf_range(-0.9, 0.9))
		var tilt := Basis.from_euler(Vector3(rng.randf_range(-0.45, 0.45), rng.randf() * TAU, rng.randf_range(-0.45, 0.45)))
		var col := OBSIDIAN.lerp(Color("26222e"), rng.randf())
		put.call("shard", Transform3D(tilt * Basis.from_scale(Vector3(sc, sc, sc)), at + off + Vector3.UP * 0.6 * sc), col)


# ============================================================ Open World landmark: the Obsidian Forge

## A squat basalt forge hall with an open front (+Z), a lava channel under a grate, an anvil, a hearth, a
## smoking chimney and obsidian pillars. Fits the 11 x 13 m plinth (top y = 0.15); the Pod stays free at 0,0.
func build_world_landmark(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator, lm: Dictionary) -> void:
	var stone := Color("2a2426")
	var ash := Color("3a3436")
	var tag := String(lm.get("id", "forge"))
	# a basalt apron over the plinth top and its beige edge
	_lm_solid(root, body, Mk.box(Vector3(11.4, 0.4, 13.4), ash, Vector3(0, 0.0, -1.5)))
	# the hall: back wall, two side walls, a sloped roof (open front)
	_lm_solid(root, body, Mk.box(Vector3(9.4, 5.0, 0.9), stone, Vector3(0, 2.7, -7.3)))
	for sx: float in [-1.0, 1.0]:
		_lm_solid(root, body, Mk.box(Vector3(0.9, 5.0, 6.4), Mk.vary(stone, rng, 0.02), Vector3(sx * 4.2, 2.7, -4.3)))
	_lm_solid(root, body, Mk.box(Vector3(9.8, 0.5, 7.2), DARK, Vector3(0, 5.45, -4.0), Vector3(-5, 0, 0)))
	for i in 3:
		root.add_child(Mk.box(Vector3(8.6, 0.22, 0.3), IRON, Vector3(0, 5.0, -6.0 + i * 2.2)))
	# obsidian pillars: two frame the hall front, two flank the way in (glowing tips)
	var pil: Array[Vector3] = [Vector3(-4.3, 0.0, -0.7), Vector3(4.3, 0.0, -0.7), Vector3(-5.0, 0.0, 2.8), Vector3(5.0, 0.0, 2.8)]
	for i in 4:
		var ph := 5.2 if i < 2 else 3.4
		_lm_solid(root, body, Mk.box(Vector3(0.9, ph, 0.9), OBSIDIAN, pil[i] + Vector3(0, 0.2 + ph * 0.5, 0), Vector3(0, 45, 0), 0.0, 0.15, 0.4))
		_lm_deco(root, Mk.glowing(Mk.box(Vector3(0.5, 0.14, 0.5), LAVA, pil[i] + Vector3(0, 0.27 + ph, 0), Vector3(0, 45, 0)), LAVA, 1.6))
	# chimney with its furnace mouth and a puff of smoke
	_lm_solid(root, body, Mk.box(Vector3(1.6, 9.5, 1.6), Color("322c2e"), Vector3(-2.6, 4.95, -6.2)))
	_lm_deco(root, Mk.box(Vector3(2.0, 0.3, 2.0), DARK, Vector3(-2.6, 9.85, -6.2)))
	_lm_deco(root, Mk.glowing(Mk.box(Vector3(0.9, 0.7, 0.06), LAVA, Vector3(-2.6, 1.0, -5.38)), LAVA, 1.7))
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = 10
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.mesh = Mk.sphere_mesh(0.5, 8)
	smoke.material_override = Mk.mat(Color(0.28, 0.24, 0.25, 0.55), 0.0, 1.0, 0.0)
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 1.8
	smoke.gravity = Vector3(0.3, 0.0, 0.1)
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.0
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = Vector3(-2.6, 10.2, -6.2)
	root.add_child(smoke)
	# the hearth with glowing coals, the anvil on a stone block
	_lm_solid(root, body, Mk.box(Vector3(2.4, 1.0, 1.5), Color("3a3436"), Vector3(2.4, 0.7, -6.2)))
	_lm_deco(root, Mk.glowing(Mk.box(Vector3(1.8, 0.05, 1.0), EMBER, Vector3(2.4, 1.22, -6.2)), EMBER, 1.5))
	_lm_solid(root, body, Mk.box(Vector3(1.1, 0.8, 0.9), Color("3a3436"), Vector3(0.4, 0.6, -5.4)))
	_lm_solid(root, body, Mk.box(Vector3(1.5, 0.35, 0.6), IRON, Vector3(0.4, 1.17, -5.4), Vector3.ZERO, 0.0, 0.35, 0.7))
	_lm_deco(root, Mk.box(Vector3(0.7, 0.2, 0.4), IRON, Vector3(1.3, 1.2, -5.4), Vector3(0, 0, -8), 0.0, 0.35, 0.7))
	# the lava channel across the hall floor, under a grate (scenery: you walk over it)
	_lm_deco(root, Mk.box(Vector3(7.6, 0.08, 1.5), DARK, Vector3(0, 0.24, -3.4)))
	_lm_deco(root, Mk.glowing(Mk.box(Vector3(7.4, 0.06, 0.9), LAVA, Vector3(0, 0.27, -3.4)), LAVA, 1.7))
	for i in 10:
		_lm_deco(root, Mk.box(Vector3(0.1, 0.08, 1.2), IRON, Vector3(-3.4 + i * 0.755, 0.33, -3.4), Vector3.ZERO, 0.0, 0.4, 0.6))
	# thin lava seams on the back wall
	for i in 3:
		_lm_deco(root, Mk.glowing(Mk.box(Vector3(0.18, rng.randf_range(1.8, 2.8), 0.05), EMBER, Vector3(-3.0 + i * 3.0 + rng.randf_range(-0.4, 0.4), 2.4, -6.83)), EMBER, 1.5))
	# obsidian spikes at the plinth corners
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sz := 4.2 if i < 2 else -7.4
		_lm_deco(root, Mk.prism(Vector3(0.6, rng.randf_range(1.2, 2.0), 0.3), OBSIDIAN, Vector3(sx * 5.0, 0.9, sz), Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 360), rng.randf_range(-12, 12)), 0.0, 0.15, 0.4))
	root.set_meta("volcano", "forge_" + tag)


func _lm_solid(root: Node3D, body: StaticBody3D, mi: MeshInstance3D) -> void:
	root.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = mi.mesh.get_aabb().size * mi.scale.abs()
	cs.shape = bs
	cs.transform = mi.transform
	body.add_child(cs)


func _lm_deco(root: Node3D, mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


# ============================================================ Open World feature: the gigantic volcano

## f = {pos (hall floor centre), foot (drop to the lowest ground under the base), yaw (tunnel mouth along +Z), id}.
## Origin = hall floor centre. Returns a Node3D with its own StaticBody3D (box shapes only).
func build_world_feature(f: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var foot: float = maxf(0.0, float(f.get("foot", 0.0)))
	var pos: Vector3 = f.get("pos", Vector3.ZERO)
	var root := Node3D.new()
	root.name = "Volcano"
	root.position = pos
	root.rotation.y = float(f.get("yaw", 0.0))
	var r0 := MTN_R + foot * 0.5
	var rim := rng.randf_range(22.0, 26.0)
	root.set_meta("volcano", "mountain")
	root.set_meta("height", MTN_H + foot)
	root.set_meta("rad", r0)
	var body := StaticBody3D.new()
	body.name = "VolcanoBody"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# the outer surface as a profile of (radius, y) points: ground, tier 1 top, tier 2 top, rim
	var hs := MTN_H + foot
	var run := r0 - rim
	var pts: Array[Vector2] = [
		Vector2(r0, -foot),
		Vector2(r0 - run * 0.38, -foot + hs / 3.0),
		Vector2(r0 - run * 0.71, -foot + hs * 2.0 / 3.0),
		Vector2(rim, MTN_H)]
	_mountain(root, body, rng, pts, foot)
	_streams(root, rng, pts)
	_crater(root, rim)
	var z_end := _tunnel(root, body, rng, pts, foot)
	root.set_meta("tunnel_end", z_end)
	_hall(root, body, rng)
	_ceiling_and_shaft(root, rng)
	_pool(root, body)
	_dais(root, body)
	return root


## Radius of the outer surface at height y.
func _r_at(pts: Array[Vector2], y: float) -> float:
	for i in 3:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if y <= b.y:
			return lerpf(a.x, b.x, clampf((y - a.y) / (b.y - a.y), 0.0, 1.0))
	return pts[3].x


## Centre transform of a slab lying on the surface line a -> b (each (radius, y)) at azimuth ang (0 = +Z).
## Local x = tangent (shifted by xoff), y = up the slope, z = surface normal. The box's outer face lies
## `lift` above the surface line, so lift = 0 buries the slab's thickness under the surface.
func _slab_xf(ang: float, a: Vector2, b: Vector2, thick: float, xoff: float, lift: float) -> Transform3D:
	var d := Vector3(sin(ang), 0.0, cos(ang))
	var t := Vector3.UP.cross(d)
	var pa := d * a.x + Vector3.UP * a.y
	var pb := d * b.x + Vector3.UP * b.y
	var u := (pb - pa).normalized()
	var n := t.cross(u)
	return Transform3D(Basis(t, u, n), (pa + pb) * 0.5 + t * xoff + n * (lift - thick * 0.5))


## A box part: scenery, or scenery + one box collision shape on the feature's body.
func _part(root: Node3D, body: StaticBody3D, size: Vector3, col: Color, xf: Transform3D, solid: bool, tag: String) -> MeshInstance3D:
	var mi := Mk.box(size, col)
	mi.transform = xf
	mi.set_meta("volcano", tag)
	root.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.transform = xf
		body.add_child(cs)
	else:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A glowing box (emission only, no collision, no shadow).
func _glow(root: Node3D, size: Vector3, col: Color, energy: float, xf: Transform3D, tag: String) -> MeshInstance3D:
	var mi := Mk.glowing(Mk.box(size, col), col, energy)
	mi.transform = xf
	mi.set_meta("volcano", tag)
	root.add_child(mi)
	return mi


## A flattened ring (torus squashed in y): collars, curbs and the glowing crater.
func _ring(inner: float, outer: float, col: Color, pos: Vector3, sy: float, energy: float) -> MeshInstance3D:
	var mat: Material = Mk.glow(col, energy) if energy > 0.0 else Mk.mat(col, 0.0, 0.85, 0.0)
	var mi := Mk.node(Mk.torus_mesh(inner, outer, 32), mat, pos)
	mi.scale = Vector3(1.0, sy, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The mountain: 3 tiers of thick tilted basalt slabs (tier 1 solid, the tiers above scenery).
func _mountain(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator, pts: Array[Vector2], foot: float) -> void:
	# tier 1 starts 4 m under the lowest ground so the mountain never floats
	var low := Vector2(pts[0].x + 4.0 * (pts[0].x - pts[1].x) / (pts[1].y - pts[0].y), -foot - 4.0)
	var counts: Array[int] = [20, 18, 16]
	var thick: Array[float] = [6.0, 6.0, 5.0]
	var shades: Array = [
		[Color("2a2426"), Color("332c2f"), Color("231e21")],
		[Color("3a3234"), Color("443c3e"), Color("302a2c")],
		[Color("4a4442"), Color("5e5650"), Color("524a46")]]
	for tier in 3:
		var a: Vector2 = low if tier == 0 else pts[tier]
		var b: Vector2 = pts[tier + 1]
		var n := counts[tier]
		var step := TAU / n
		var width := 2.0 * a.x * sin(step * 0.5) * 1.1
		var length := a.distance_to(b) + 2.0
		for k in n:
			var col: Color = shades[tier][rng.randi() % 3]
			if tier == 0 and k == 0:
				# the tunnel sector: a slab each side of the portal, a head slab over it and a lintel above
				var wl := width * 0.5 - 4.0 + 0.5
				for sgn: float in [-1.0, 1.0]:
					_part(root, body, Vector3(wl, length, thick[0]), col, _slab_xf(0.0, a, b, thick[0], sgn * (4.0 + wl * 0.5), 0.0), true, "slab")
				var ha := Vector2(_r_at(pts, 8.8), 8.8)
				var hb := Vector2(_r_at(pts, 14.5), 14.5)
				_part(root, body, Vector3(10.4, ha.distance_to(hb) + 1.0, 2.5), col, _slab_xf(0.0, ha, hb, 2.5, 0.0, 0.0), true, "slab")
				var la := Vector2(_r_at(pts, 14.0), 14.0)
				_part(root, body, Vector3(width, la.distance_to(b) + 2.0, thick[0]), col, _slab_xf(0.0, la, b, thick[0], 0.0, 0.0), true, "slab")
				continue
			var ang := k * step
			if tier == 1:
				ang += step * 0.5
			if tier > 0:
				ang += rng.randf_range(-0.01, 0.01)
			_part(root, body, Vector3(width, length, thick[tier]), col, _slab_xf(ang, a, b, thick[tier], 0.0, 0.0), tier == 0, "slab")


## 4 lava streams lying flat on the slabs from the crater rim down to the ground (>= 4 m wide, glow 1.8).
func _streams(root: Node3D, rng: RandomNumberGenerator, pts: Array[Vector2]) -> void:
	var widths: Array[float] = [6.0, 5.0, 4.2]
	for j in 4:
		var ang := 0.6 + j * TAU / 4.0 + rng.randf_range(-0.15, 0.15)
		for tier in 3:
			var a: Vector2 = pts[tier]
			var b: Vector2 = pts[tier + 1]
			ang += rng.randf_range(-0.02, 0.02)
			var length := a.distance_to(b) + 1.0
			_glow(root, Vector3(widths[tier], length, 0.4), LAVA, 1.8, _slab_xf(ang, a, b, 0.4, 0.0, 0.35), "lava")


## The glowing rim, the lava lake in the crater (a ring: the vent shaft opens in its hole) and the smoke plume.
func _crater(root: Node3D, rim: float) -> void:
	var lip := _ring(rim * 0.7, rim + 3.0, LAVA, Vector3(0, MTN_H + 1.0, 0), 0.14, 1.9)
	lip.name = "Crater"
	lip.set_meta("volcano", "lava")
	root.add_child(lip)
	var lake := _ring(4.5, 19.0, LAVA, Vector3(0, MTN_H - 4.0, 0), 0.12, 1.6)
	lake.name = "CraterLake"
	lake.set_meta("volcano", "lava")
	root.add_child(lake)
	var p := CPUParticles3D.new()
	p.name = "Plume"
	p.amount = 40
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 6.0
	p.mesh = Mk.sphere_mesh(1.0, 8)
	p.material_override = Mk.mat(Color(0.2, 0.16, 0.17, 0.5), 0.0, 1.0, 0.0)
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0.5, 0.0, 0.2)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0, MTN_H + 3.0, 0)
	root.add_child(p)


## The tunnel from the +Z foot of the mountain to the hall door: basalt walls, ceiling and floor, a lava
## gutter along each side, iron beams and glowing cracks, a ramp (or apron) at the mouth. Returns the z where it ends.
func _tunnel(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator, pts: Array[Vector2], foot: float) -> float:
	var z0 := HALL_R + 1.0
	var z_end := _r_at(pts, 0.0) + 1.0
	var z_ce := _r_at(pts, TUN_H) + 1.5     # the roof stops where the slope reaches it: the last metres are open to the sky
	var tl := z_end - z0
	var zc := (z0 + z_end) * 0.5
	for sgn: float in [-1.0, 1.0]:
		_part(root, body, Vector3(1.5, 8.5, tl), Mk.vary(DARK.lightened(0.05), rng, 0.01), Transform3D(Basis.IDENTITY, Vector3(sgn * 3.75, 3.75, zc)), true, "tunnel")
	_part(root, body, Vector3(9.0, 1.0, tl), Color("2c2729"), Transform3D(Basis.IDENTITY, Vector3(0, -0.5, zc)), true, "tunnel")
	_part(root, body, Vector3(9.0, 2.2, z_ce - z0), DARK, Transform3D(Basis.IDENTITY, Vector3(0, 8.1, (z0 + z_ce) * 0.5)), true, "tunnel")
	# the two lava gutters along the floor
	var gl := tl - 3.0
	var gz := z0 + 2.0 + gl * 0.5
	for sgn: float in [-1.0, 1.0]:
		_part(root, body, Vector3(0.9, 0.12, gl), Color("1c1819"), Transform3D(Basis.IDENTITY, Vector3(sgn * 2.5, 0.06, gz)), false, "tunnel")
		_glow(root, Vector3(0.5, 0.05, gl), LAVA, 1.6, Transform3D(Basis.IDENTITY, Vector3(sgn * 2.5, 0.1, gz)), "lava")
	# iron beams under the roof and glowing cracks in the walls
	for i in 6:
		_part(root, body, Vector3(6.2, 0.45, 0.7), IRON, Transform3D(Basis.IDENTITY, Vector3(0, 6.78, 38.0 + i * 8.0)), false, "tunnel")
	for i in 8:
		var sgn := -1.0 if i % 2 == 0 else 1.0
		var ch := rng.randf_range(1.2, 2.6)
		_glow(root, Vector3(0.06, ch, 0.35), EMBER, 1.5, Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), Vector3(sgn * 2.97, rng.randf_range(1.5, 4.2), 36.0 + i * 6.0 + rng.randf_range(-1.0, 1.0))), "lava")
	# the mouth: a ramp down to the lowest ground, or a flat apron when the ground is level
	if foot > 0.3:
		var rl := maxf(10.0, foot * 3.2)
		var ang := atan2(foot, rl)
		var b := Basis(Vector3.RIGHT, ang)
		var mid := Vector3(0, -foot * 0.5, z_end + rl * 0.5)
		_part(root, body, Vector3(6.6, 1.0, sqrt(rl * rl + foot * foot) + 0.2), Color("2c2729"), Transform3D(b, mid - (b * Vector3.UP) * 0.5), true, "tunnel")
	else:
		_part(root, body, Vector3(6.6, 1.0, 5.0), Color("2c2729"), Transform3D(Basis.IDENTITY, Vector3(0, -0.5, z_end + 2.0)), true, "tunnel")
	return z_end


## The hall: a 12-sided ring of wall panels (the +Z one is the door: two jambs and a lintel), glowing
## cracks, corner buttresses, the floor and ember motes over the pool.
func _hall(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var step := TAU / 12.0
	var shades: Array[Color] = [Color("2a2426"), Color("332c2f"), Color("231e21")]
	var w := 2.0 * HALL_R * tan(step * 0.5) * 1.05
	var floor_mesh := Mk.cyl(HALL_R + 1.0, 1.0, Color("2c2729"), Vector3(0, -0.5, 0), Vector3.ZERO, -1.0, 16)
	floor_mesh.set_meta("volcano", "hall")
	root.add_child(floor_mesh)
	var fcs := CollisionShape3D.new()
	var fsh := BoxShape3D.new()
	fsh.size = Vector3(2.0 * HALL_R + 2.0, 1.0, 2.0 * HALL_R + 2.0)
	fcs.shape = fsh
	fcs.position = Vector3(0, -0.5, 0)
	body.add_child(fcs)
	for k in 12:
		var phi := k * step
		var d := Vector3(sin(phi), 0.0, cos(phi))
		var basis := Basis(Vector3.UP, phi)
		var col: Color = shades[rng.randi() % 3]
		if k == 0:
			var jw := w * 0.5 - 3.0 + 0.2
			for sgn: float in [-1.0, 1.0]:
				_part(root, body, Vector3(jw, 22.0, 3.0), col, Transform3D(basis, d * (HALL_R + 1.5) + basis * Vector3(sgn * (3.0 + jw * 0.5), 10.0, 0.0)), true, "hall")
			_part(root, body, Vector3(w, 14.0, 3.0), col, Transform3D(basis, d * (HALL_R + 1.5) + Vector3(0, 14.0, 0)), true, "hall")
		else:
			_part(root, body, Vector3(w, 22.0, 3.0), col, Transform3D(basis, d * (HALL_R + 1.5) + Vector3(0, 10.0, 0)), true, "hall")
			var ch := rng.randf_range(6.0, 12.0)
			_glow(root, Vector3(0.28, ch, 0.06), LAVA, 1.6, Transform3D(basis * Basis(Vector3.BACK, rng.randf_range(-0.15, 0.15)), d * (HALL_R - 0.02) + basis * Vector3(rng.randf_range(-3.5, 3.5), rng.randf_range(5.0, 10.0), 0.0)), "lava")
		# a buttress where this panel meets the next one
		var ph := phi + step * 0.5
		var dv := Vector3(sin(ph), 0.0, cos(ph))
		_part(root, body, Vector3(1.4, 20.0, 1.4), Color("3a3234"), Transform3D(Basis(Vector3.UP, ph), dv * (HALL_R + 0.3) + Vector3(0, 10.0, 0)), false, "hall")
	var motes := CPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = 24
	motes.lifetime = 5.0
	motes.preprocess = 5.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 4.5
	motes.mesh = Mk.box_mesh(Vector3(0.09, 0.09, 0.09))
	motes.material_override = Mk.glow(Color("ff8a3a"), 1.8)
	motes.direction = Vector3.UP
	motes.spread = 20.0
	motes.initial_velocity_min = 0.4
	motes.initial_velocity_max = 1.2
	motes.gravity = Vector3(0, 0.2, 0)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.position = Vector3(0, 0.8, 0)
	root.add_child(motes)


## The sloped ceiling (12 slabs and a stone collar around the 8 m opening) and the vent shaft up to the crater.
func _ceiling_and_shaft(root: Node3D, rng: RandomNumberGenerator) -> void:
	var step := TAU / 12.0
	var a := Vector2(HALL_R + 0.5, HALL_H)
	var b := Vector2(8.0, HALL_H + 6.5)
	var shades: Array[Color] = [Color("2a2426"), Color("332c2f"), Color("231e21")]
	var cw := 2.0 * 31.0 * sin(step * 0.5) * 1.04
	for k in 12:
		_part(root, null, Vector3(cw, a.distance_to(b) + 1.5, 2.5), shades[rng.randi() % 3], _slab_xf(k * step, a, b, 2.5, 0.0, 2.5), false, "hall")
	var collar := _ring(4.0, 12.0, Color("2e282a"), Vector3(0, HALL_H + 6.3, 0), 0.5, 0.0)
	collar.set_meta("volcano", "hall")
	root.add_child(collar)
	var rim_glow := _ring(4.0, 4.6, LAVA, Vector3(0, HALL_H + 5.6, 0), 0.3, 1.6)
	rim_glow.set_meta("volcano", "lava")
	root.add_child(rim_glow)
	# the shaft: 8 tall dark panels around an opening of radius 4.4 (sky and light come down through it)
	var y0 := HALL_H + 6.5
	var y1 := MTN_H - 3.5
	for j in 8:
		var ph := j * TAU / 8.0 + TAU / 16.0
		var dv := Vector3(sin(ph), 0.0, cos(ph))
		_part(root, null, Vector3(3.8, y1 - y0, 1.2), Color("24201f"), Transform3D(Basis(Vector3.UP, ph), dv * 5.0 + Vector3(0, (y0 + y1) * 0.5, 0)), false, "hall")


## The lava pool under the shaft: glowing disc, a 0.6 m basalt curb, and an Area3D in group "lava".
func _pool(root: Node3D, body: StaticBody3D) -> void:
	var disc := Mk.glowing(Mk.cyl(5.5, 0.1, LAVA, Vector3(0, 0.3, 0), Vector3.ZERO, -1.0, 24), LAVA, 1.7)
	disc.name = "LavaDisc"
	disc.set_meta("volcano", "pool")
	root.add_child(disc)
	var curb := _ring(5.4, 6.6, Color("241f22"), Vector3(0, 0.1, 0), 0.9, 0.0)
	curb.set_meta("volcano", "pool")
	curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(curb)
	var area := Area3D.new()
	area.name = "LavaPool"
	area.collision_layer = 0
	area.collision_mask = 16      # the player body's layer (player_body.gd LAYER)
	area.add_to_group("lava")
	area.set_meta("volcano", "pool")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(9.0, 1.4, 9.0)
	cs.shape = sh
	cs.position = Vector3(0, 0.5, 0)
	area.add_child(cs)
	root.add_child(area)


## The Lava Scythe spot: a 12 x 12 m dais of 3 steps opposite the tunnel, a ring of 6 obsidian pillars around
## it and a faint lava ring inlay. The marker on its top stays free: nothing solid within 6 m above the top.
func _dais(root: Node3D, body: StaticBody3D) -> void:
	var dz := -17.5
	var sizes: Array[float] = [16.0, 14.0, 12.0]
	var cols: Array[Color] = [Color("231e21"), Color("2e282a"), Color("3a3436")]
	for i in 3:
		_part(root, body, Vector3(sizes[i], 0.5, sizes[i]), cols[i], Transform3D(Basis.IDENTITY, Vector3(0, 0.5 * (i + 1) - 0.25, dz)), true, "dais")
	var inlay := _ring(5.0, 5.3, LAVA, Vector3(0, 1.52, dz), 0.25, 0.9)
	inlay.set_meta("volcano", "dais")
	root.add_child(inlay)
	for j in 6:
		var ang := j * TAU / 6.0
		var pp := Vector3(cos(ang) * 10.5, 0.0, dz + sin(ang) * 10.5)
		var mi := _part(root, body, Vector3(0.9, 7.5, 0.9), OBSIDIAN, Transform3D(Basis(Vector3.UP, ang + 0.5), pp + Vector3(0, 3.75, 0)), true, "pillar")
		mi.material_override = Mk.mat(OBSIDIAN, 0.0, 0.15, 0.4)
		_glow(root, Vector3(0.5, 0.14, 0.5), LAVA, 1.5, Transform3D(Basis(Vector3.UP, ang + 0.5), pp + Vector3(0, 7.57, 0)), "pillar_tip")
	var m := Marker3D.new()
	m.name = "LavaScytheSpot"
	m.position = Vector3(0, 1.5, dz)
	m.set_meta("lava_scythe_spot", true)
	root.add_child(m)


# ============================================================ Islands (checker today; not in the rotation)

## Basalt columns with a dark ash top, darker ash patches and a few glowing cracks down the faces.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var r := gen.rng
	gen.add_solid(Mk.box(size, Mk.vary(side_color, r, 0.02), Vector3(0, -size.y * 0.5 - 0.15, 0)), root)
	gen.add_solid(Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, r, 0.03), Vector3(0, -0.15, 0)), root)
	for i in 2:
		gen.add_deco(Mk.box(Vector3(size.x + 0.08, 0.2, size.z + 0.08), side_color.darkened(0.3 + 0.1 * i), Vector3(0, -0.6 - size.y * 0.38 * i, 0)), root)
	gen.add_deco(Mk.cone(minf(size.x, size.z) * 0.42, size.y * 1.7, side_color.darkened(0.35), Vector3(0, -size.y - size.y * 0.85, 0), Vector3(180, 0, 0), 6), root)
	for i in 4:
		var q := Vector3(r.randf_range(-size.x * 0.4, size.x * 0.4), 0.02, r.randf_range(-size.z * 0.4, size.z * 0.4))
		gen.add_deco(Mk.cyl(r.randf_range(0.7, 1.6), 0.03, Mk.vary(Color("2e2a2a"), r, 0.02), q, Vector3.ZERO, -1.0, 9), root)
	for i in 3:
		var sz := 1.0 if i % 2 == 0 else -1.0
		var x := r.randf_range(-size.x * 0.4, size.x * 0.4)
		gen.add_deco(Mk.glowing(Mk.box(Vector3(0.1, size.y * r.randf_range(0.4, 0.8), 0.05), EMBER), EMBER, 1.8), root).position = Vector3(x, -0.6 - size.y * 0.35, sz * (size.z * 0.5 + 0.06))
	for i in 2:
		var sx := 1.0 if i == 0 else -1.0
		gen.add_deco(Mk.glowing(Mk.box(Vector3(0.05, size.y * r.randf_range(0.4, 0.7), 0.1), EMBER), EMBER, 1.8), root).position = Vector3(sx * (size.x * 0.5 + 0.06), -0.6 - size.y * 0.3, r.randf_range(-size.z * 0.3, size.z * 0.3))
	return root


## The default bridge with charred planks and black iron straps across the deck.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := super.build_bridge(gen, a, b, width)
	var length := a.distance_to(b)
	var n := maxi(1, int(length / 2.2))
	for i in n:
		var z := -length * 0.5 + (i + 0.5) * length / n
		gen.add_deco(Mk.box(Vector3(width + 0.22, 0.05, 0.14), IRON, Vector3(0, 0.07, z), Vector3.ZERO, 0.0, 0.4, 0.6), root)
	return root


func decorate_station(gen: LevelGen, st: Station) -> void:
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var r := gen.rng
	# back corners: two burned trees frame the robots (a side tree on most stations)
	_burnt_tree(gen, st, Vector3(-hx + 1.0, 0, -hz + 1.0), r.randf_range(0.9, 1.2))
	_burnt_tree(gen, st, Vector3(hx - 1.0, 0, -hz + 1.2), r.randf_range(0.85, 1.15))
	var side := -1.0 if r.randf() < 0.5 else 1.0
	if r.randf() < 0.6:
		_burnt_tree(gen, st, Vector3(side * (hx - 0.5), 0, r.randf_range(-0.5, 1.0)), r.randf_range(0.7, 0.9))
	# a stump or a fallen log on the other side
	if r.randf() < 0.5:
		var stump := Mk.cyl(0.3, 0.7, Mk.vary(CHAR_HI, r, 0.02), Vector3(-side * (hx - 0.6), 0.3, hz * 0.3), Vector3.ZERO, 0.24, 7)
		stump.set_meta("volcano", "stump")
		gen.add_deco(stump, st)
	else:
		var log_mi := Mk.cyl(0.17, 2.6, Mk.vary(CHAR_LO, r, 0.02), Vector3(-side * (hx - 0.9), 0.18, -hz * 0.2), Vector3(0, r.randf_range(60, 120), 90), 0.14, 7)
		log_mi.set_meta("volcano", "log")
		gen.add_deco(log_mi, st)
	# obsidian shards and a basalt boulder along the sides
	for i in r.randi_range(2, 4):
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sc := r.randf_range(0.7, 1.3)
		var shard := Mk.prism(Vector3(0.45, 1.4, 0.2) * sc, Mk.vary(OBSIDIAN, r, 0.02), Vector3(sx * (hx - 0.4), 0.6 * sc, r.randf_range(-hz + 2.5, hz - 1.5)), Vector3(r.randf_range(-20, 20), r.randf_range(0, 180), r.randf_range(-20, 20)), 0.0, 0.15, 0.4)
		shard.set_meta("volcano", "obsidian")
		gen.add_deco(shard, st)
	var rock := Mk.sphere(0.45, Mk.vary(Color("2a2426"), r, 0.03), Vector3(-side * (hx - 0.5), 0.15, r.randf_range(-0.5, 1.5)), 7)
	rock.scale = Vector3(1.3, 0.6, 1.0)
	rock.set_meta("volcano", "rock")
	gen.add_deco(rock, st)
	# at most two steaming vents in a level, on every second station
	var vents: int = int(gen.get_meta("volcano_vents", 0))
	if st.index % 2 == 1 and vents < 2:
		gen.set_meta("volcano_vents", vents + 1)
		_vent(gen, st, Vector3(side * (hx - 1.0), 0, -hz * 0.35))


## A burned tree: a charred trunk (solid), 2-3 bare branch stubs, sometimes a snapped top and ember spots. No crown.
func _burnt_tree(gen: LevelGen, st: Station, p: Vector3, s: float) -> void:
	var r := gen.rng
	var h := r.randf_range(3.2, 5.2) * s
	var snapped := r.randf() < 0.3
	if snapped:
		h *= 0.6
	var rad := r.randf_range(0.13, 0.2) * s
	var col := Mk.vary(CHAR_LO.lerp(CHAR_HI, 0.5), r, 0.03)
	var trunk := Mk.cyl(rad, h, col, p + Vector3.UP * h * 0.5, Vector3.ZERO, rad * 0.7, 7)
	trunk.set_meta("volcano", "burnt_tree")
	gen.add_solid(trunk, st)
	for i in r.randi_range(2, 3):
		var y := h * r.randf_range(0.45, 0.85)
		var az := r.randf() * TAU
		var bl := r.randf_range(0.6, 1.3) * s
		var base := p + Vector3(0, y, 0)
		_rod(gen, st, base, base + Vector3(cos(az) * bl * 0.8, bl * 0.6, sin(az) * bl * 0.8), 0.04 * s, col)
	if snapped:
		_rod(gen, st, p + Vector3(0, h * 0.97, 0), p + Vector3(0.15, h + 0.4, 0.1), 0.05 * s, col)
	if r.randf() < 0.34:
		for i in r.randi_range(1, 3):
			var az := r.randf() * TAU
			var ey := h * r.randf_range(0.15, 0.8)
			var e := Mk.glowing(Mk.box(Vector3(0.1, 0.14, 0.05), EMBER, p + Vector3(cos(az) * rad * 0.95, ey, sin(az) * rad * 0.95), Vector3(0, rad_to_deg(PI * 0.5 - az), 0)), EMBER, 1.6)
			gen.add_deco(e, st)


## A steaming vent: a short dark cone with a glowing mouth and a small grey puff (10 particles).
func _vent(gen: LevelGen, st: Station, p: Vector3) -> void:
	var cone := Mk.cone(0.5, 0.45, Color("1c1819"), p + Vector3.UP * 0.22, Vector3.ZERO, 8)
	cone.set_meta("volcano", "vent")
	gen.add_deco(cone, st)
	gen.add_deco(Mk.glowing(Mk.cyl(0.26, 0.04, LAVA, p + Vector3.UP * 0.44, Vector3.ZERO, -1.0, 8), LAVA, 1.4), st)
	var puff := CPUParticles3D.new()
	puff.name = "Steam"
	puff.amount = 10
	puff.lifetime = 3.0
	puff.preprocess = 3.0
	puff.mesh = Mk.sphere_mesh(0.25, 6)
	puff.material_override = Mk.mat(Color(0.5, 0.46, 0.46, 0.45), 0.0, 1.0, 0.0)
	puff.direction = Vector3.UP
	puff.spread = 12.0
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 1.4
	puff.gravity = Vector3(0.1, 0.3, 0.0)
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.6
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.position = p + Vector3.UP * 0.5
	gen.add_deco(puff, st)


func build_backdrop(gen: LevelGen) -> void:
	var r := gen.rng
	var c := gen.center_of_level()
	var sea_y := gen.kill_y - 6.0
	var bs := gen.level_bounds().size
	var reach := Vector2(bs.x, bs.z).length() * 0.5 + 14.0
	# the lava sea
	var sea := MeshInstance3D.new()
	sea.name = "Lava"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1100, 1100)
	sea.mesh = pm
	sea.material_override = Mk.mat(LAVA, 1.6, 0.6, 0.0)
	sea.position = Vector3(c.x, sea_y, c.z)
	gen.add_deco(sea)
	# the gigantic volcano at reach + 95 + 20 m, its tunnel mouth turned toward the level (its hall floor stands
	# 0.5 m over the lava so the two surfaces never z-fight; the far mountain has no collision)
	var av := r.randf() * TAU
	var dv := reach + 115.0
	var vpos := Vector3(c.x + cos(av) * dv, sea_y + 0.5, c.z + sin(av) * dv)
	var to_c := Vector3(c.x - vpos.x, 0.0, c.z - vpos.z).normalized()
	var vol := build_world_feature({"pos": vpos, "foot": 0.5, "yaw": atan2(to_c.x, to_c.z), "id": "backdrop"}, r)
	(vol.get_node("VolcanoBody") as StaticBody3D).collision_layer = 0
	gen.add_deco(vol)
	# black basalt islets with burned trees, kept clear of the volcano's side
	for i in 7:
		var a := av + r.randf_range(1.0, TAU - 1.0)
		var rad := r.randf_range(7.0, 16.0)
		var d := reach + rad + 12.0 + r.randf_range(0.0, 90.0)
		var hgt := r.randf_range(5.0, 12.0)
		var base := Vector3(c.x + cos(a) * d, sea_y, c.z + sin(a) * d)
		var islet := Mk.cyl(rad, hgt, Mk.vary(BASALT, r, 0.02), base + Vector3.UP * (hgt * 0.5 - 1.0), Vector3.ZERO, rad * 0.6, 8)
		islet.set_meta("volcano", "islet")
		gen.add_deco(islet)
		for k in r.randi_range(1, 2):
			var tp := base + Vector3(r.randf_range(-0.4, 0.4) * rad, hgt - 1.0, r.randf_range(-0.4, 0.4) * rad)
			_far_tree(gen, tp, r.randf_range(0.9, 1.4))
	# ash clouds lit orange from below
	for i in 7:
		var a := r.randf() * TAU
		var d := reach + 40.0 + r.randf_range(0.0, 100.0)
		var cl := Mk.sphere(r.randf_range(8.0, 14.0), Color(0.28, 0.2, 0.22, 0.7), Vector3(c.x + cos(a) * d, c.y + r.randf_range(35.0, 60.0), c.z + sin(a) * d), 10, 0.15)
		cl.scale = Vector3(2.6, 0.4, 1.0)
		cl.rotation.y = r.randf() * TAU
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gen.add_deco(cl)
	# glowing embers drifting up: one emitter, 56 particles
	var p := CPUParticles3D.new()
	p.name = "Embers"
	p.amount = 56
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(bs.x * 0.5 + 16.0, 0.5, bs.z * 0.5 + 16.0)
	var pq := BoxMesh.new()
	pq.size = Vector3(0.09, 0.09, 0.09)
	p.mesh = pq
	p.material_override = Mk.glow(Color("ff8a3a"), 3.0)
	p.direction = Vector3(0.2, 1, 0.1)
	p.spread = 30.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0.25, 0.9, 0.1)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(c.x, c.y - 8.0, c.z)
	gen.add_deco(p)


## A tall dead tree for the far islets: one charred trunk and three bare branches.
func _far_tree(gen: LevelGen, base: Vector3, s: float) -> void:
	var r := gen.rng
	var h := r.randf_range(6.0, 9.0) * s
	var col := CHAR_LO.lerp(CHAR_HI, r.randf())
	var trunk := Mk.cyl(0.4 * s, h, col, base + Vector3.UP * h * 0.5, Vector3.ZERO, 0.25 * s, 6)
	trunk.set_meta("volcano", "burnt_tree")
	gen.add_deco(trunk)
	for i in 3:
		var y := h * r.randf_range(0.5, 0.9)
		var az := r.randf() * TAU
		var bl := r.randf_range(1.4, 2.6) * s
		var b0 := base + Vector3(0, y, 0)
		_rod(gen, null, b0, b0 + Vector3(cos(az) * bl * 0.8, bl * 0.6, sin(az) * bl * 0.8), 0.12 * s, col)
