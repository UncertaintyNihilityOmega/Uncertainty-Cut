class_name BiomeDef
extends RefCounted
## A world style: sky, light, platforms, bridges and scenery. One unit file in
## content/worlds/units/ = one subclass. The default methods already build a
## playable level; a biome overrides the look (colours) and the decoration.
## Rule: never put decoration between a station's perch and its spawn area.

var id := ""
var display_name := ""
var description := ""
var min_level := 1            # first level where the biome can appear
var islands := true            # false = Open World only (volcano): Islands pickers skip it; forced_biome still builds it
var music := "music_verdant"  # name of a file in res://sfx/ (without .wav)
var enemy_bias := {}          # optional {enemy_id: weight multiplier}

# Sky and light
var sky_top := Color("4f9fd6")
var sky_horizon := Color("cfe9e4")
var ground_bottom := Color("2c4a3a")
var sun_color := Color("fff1d0")
var sun_energy := 1.25
var sun_pitch := -38.0
var sun_yaw := -35.0
var ambient_energy := 0.9
var fog_color := Color("bfe0da")
var fog_density := 0.006

# Ground palette
var top_color := Color("74b65a")    # grass
var side_color := Color("8a6a4a")   # earth
var rim_color := Color("b9b2a0")    # stone
var plank_color := Color("b98a57")  # bridges
var accent := Color("f2b33d")       # sun-gold details


func make_environment() -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = sky_top
	sm.sky_horizon_color = sky_horizon
	sm.ground_horizon_color = sky_horizon
	sm.ground_bottom_color = ground_bottom
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.fog_aerial_perspective = 0.4
	env.fog_sky_affect = 0.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	return env


func make_sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.rotation_degrees = Vector3(sun_pitch, sun_yaw, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	return sun


## A walkable platform. center = middle of the top surface. size.y = thickness.
func build_platform(gen: LevelGen, center: Vector3, size: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	gen.root.add_child(root)
	var body := Mk.box(Vector3(size.x, size.y, size.z), Mk.vary(side_color, gen.rng, 0.03), Vector3(0, -size.y * 0.5 - 0.15, 0))
	gen.add_solid(body, root)
	var top := Mk.box(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Mk.vary(top_color, gen.rng, 0.04), Vector3.ZERO + Vector3(0, -0.15, 0))
	gen.add_solid(top, root)
	# a rough hanging underside
	var under := Mk.cone(minf(size.x, size.z) * 0.45, size.y * 1.6, side_color.darkened(0.25), Vector3(0, -size.y - size.y * 0.8, 0), Vector3(180, 0, 0), 7)
	gen.add_deco(under, root)
	return root


## A bridge from a to b (top surfaces). Robots walk on it, so it has collision.
func build_bridge(gen: LevelGen, a: Vector3, b: Vector3, width := 2.4) -> Node3D:
	var root := Node3D.new()
	gen.root.add_child(root)
	var mid := (a + b) * 0.5
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := Vector3(b - a).length()
	root.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), mid)
	var deck := Mk.box(Vector3(width, 0.18, length), plank_color.darkened(0.15), Vector3(0, -0.09, 0))
	gen.add_solid(deck, root)
	var planks := int(length / 0.55)
	for i in planks:
		var z := -length * 0.5 + (i + 0.5) * length / planks
		gen.add_deco(Mk.box(Vector3(width + 0.15, 0.06, 0.42), Mk.vary(plank_color, gen.rng, 0.05), Vector3(0, 0.02, z)), root)
	if flat.length() > 0.01:
		_bridge_rails(gen, a, b, width)
	return root


## Wooden posts planted into both platforms and along the deck, with ropes running
## post to post (sagging a little between them). Built in world space so the posts
## stand upright on a sloped bridge.
func _bridge_rails(gen: LevelGen, a: Vector3, b: Vector3, width: float) -> void:
	var holder := Node3D.new()
	gen.root.add_child(holder)
	var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var right := along.normalized().cross(Vector3.UP)
	var length := Vector3(b - a).length()
	var spans := maxi(1, int(round(length / 2.6)))
	var wood := plank_color.darkened(0.35)
	var rope := rim_color.darkened(0.3)
	var top_h := 0.95
	for side: float in [-1.0, 1.0]:
		# an invisible rail wall that only the player bumps into (layer 32), so walking a
		# bridge never drops you off the side; robots and throws pass as before
		var wall := StaticBody3D.new()
		wall.collision_layer = 32
		wall.collision_mask = 0
		var ws := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = Vector3(0.12, 1.4, length + 0.4)
		ws.shape = wb
		wall.add_child(ws)
		holder.add_child(wall)
		wall.global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5 + right * side * (width * 0.5 + 0.06) + Vector3.UP * 0.6)
		var tops: Array[Vector3] = []
		for i in spans + 1:
			var t := float(i) / spans
			# the end posts stand 0.35 m onto the platforms, sunk 0.45 m into the ground
			var base := a.lerp(b, t) + right * side * (width * 0.5 + 0.06)
			if i == 0:
				base -= along.normalized() * 0.35
			elif i == spans:
				base += along.normalized() * 0.35
			var post_h := top_h + 0.45
			var post := Mk.cyl(0.065, post_h, Mk.vary(wood, gen.rng, 0.05), base + Vector3.UP * (post_h * 0.5 - 0.45), Vector3.ZERO, -1.0, 6)
			gen.add_deco(post, holder)
			gen.add_deco(Mk.cyl(0.08, 0.05, accent.darkened(0.2), base + Vector3.UP * (top_h + 0.02), Vector3.ZERO, -1.0, 6), holder)
			tops.append(base + Vector3.UP * (top_h - 0.06))
			if i == 0 or i == spans:
				# a short brace from the end post down into the ground, toward the bridge
				var foot := base + along.normalized() * (0.5 if i == 0 else -0.5) - Vector3.UP * 0.05
				_rod(gen, holder, base + Vector3.UP * 0.55, foot, 0.04, wood)
		for i in spans:
			var mid := (tops[i] + tops[i + 1]) * 0.5 - Vector3.UP * 0.12
			_rod(gen, holder, tops[i], mid, 0.03, rope)
			_rod(gen, holder, mid, tops[i + 1], 0.03, rope)
			# a lower rope halfway down the posts
			var lo_a := tops[i] - Vector3.UP * 0.42
			var lo_b := tops[i + 1] - Vector3.UP * 0.42
			_rod(gen, holder, lo_a, (lo_a + lo_b) * 0.5 - Vector3.UP * 0.08, 0.022, rope)
			_rod(gen, holder, (lo_a + lo_b) * 0.5 - Vector3.UP * 0.08, lo_b, 0.022, rope)


## A thin cylinder from p to q (ropes, braces). Scenery only.
func _rod(gen: LevelGen, parent: Node3D, p: Vector3, q: Vector3, radius: float, color: Color) -> void:
	var d := q - p
	var l := d.length()
	if l < 0.01:
		return
	var mi := Mk.cyl(radius, l, color, Vector3.ZERO, Vector3.ZERO, -1.0, 5)
	var up := d / l
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := up.cross(ref).normalized()
	var z := x.cross(up).normalized()
	mi.transform = Transform3D(Basis(x, up, z), (p + q) * 0.5)
	gen.add_deco(mi, parent)


## Scenery for one station. Default: nothing. Use gen.add_deco / gen.add_solid.
## st.center, st.size, st.yaw describe the platform; keep the perch-to-spawn
## view clear (stay in the back corners and along the sides).
func decorate_station(_gen: LevelGen, _st: Station) -> void:
	pass


## Far scenery around the whole level (sky things, hills, water). Default: a sea.
func build_backdrop(gen: LevelGen) -> void:
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	sea.mesh = pm
	sea.material_override = Mk.mat(Color("5aa6b5"), 0.0, 0.15, 0.1)
	sea.position = Vector3(gen.center_of_level().x, gen.kill_y - 6.0, gen.center_of_level().z)
	gen.add_deco(sea)


## ---------------------------------------------------------------- Open World hooks (v0.7, worlds BRIEF "Open World parts")
## The engine's side is being built (worlds REQUESTS "P11/P12 Open World hook"); these defaults keep the
## signatures fixed so biome units can override them now.

## The biome's WorldGen.BIOMES entry ({} = Islands only).
func world_entry() -> Dictionary:
	return {}


## Extra MultiMesh parts: {part: {"mesh": Mesh, "mat": "mat"|"glossy"|"lit", "fade": float}}.
func world_meshes() -> Dictionary:
	return {}


## Builds a prop kind the engine does not know (worker thread: maths only, put.call(part, xf, colour)).
func world_prop(_put: Callable, _shapes: Array, _kind: String, _at: Vector3, _yaw: float, _s: float, _rng: RandomNumberGenerator) -> void:
	pass


## The biome's Open World landmark (plinth and Pod stay engine-side).
func build_world_landmark(_root: Node3D, _body: StaticBody3D, _rng: RandomNumberGenerator, _lm: Dictionary) -> void:
	pass


## A big feature for one 512 m square (the volcano); null = none.
func build_world_feature(_f: Dictionary, _rng: RandomNumberGenerator) -> Node3D:
	return null
