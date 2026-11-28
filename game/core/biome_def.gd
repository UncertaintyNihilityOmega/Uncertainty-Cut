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
		for side in [-1.0, 1.0]:
			var rope := Mk.cyl(0.035, length, rim_color.darkened(0.3), Vector3(side * width * 0.5, 0.8, 0), Vector3(90, 0, 0), -1.0, 6)
			gen.add_deco(rope, root)
	return root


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
