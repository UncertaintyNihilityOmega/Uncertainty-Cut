class_name Mk
extends RefCounted
## Mesh and material helpers. All game art is built from primitives with these,
## so every unit (weapon, robot, biome) stays a single script with no asset files.
## Meshes and materials are cached by their parameters: never modify a returned
## material; use MeshInstance3D.material_overlay for per-instance effects.

static var _mats := {}
static var _meshes := {}
static var _new := 0    # cache entries added since the last prune


## Drops cached meshes/materials nothing uses any more. Sizes and colours are often random
## (Mk.vary, randf sizes), so without this every level and Open World chunk kept adding GPU
## resources until the game was restarted (run 6: lag + broken graphics after many levels).
static func prune() -> int:
	_new = 0
	var dropped := 0
	for cache: Dictionary in [_mats, _meshes]:
		for k in cache.keys():
			var r: RefCounted = cache[k]
			# 1 reference from the dictionary + 1 from the local variable: nobody else holds it
			if r.get_reference_count() <= 2:
				cache.erase(k)
				dropped += 1
			r = null
	return dropped


static func cached_count() -> int:
	return _mats.size() + _meshes.size()


static func _added() -> void:
	_new += 1
	if _new >= 4000:
		prune()


static func mat(color: Color, emission := 0.0, rough := 0.75, metal := 0.0) -> StandardMaterial3D:
	var key := "m|%s|%.2f|%.2f|%.2f" % [color.to_html(), emission, rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if color.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	_added()
	return m


## Unshaded, always-bright material (glows with the environment's glow on).
static func glow(color: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "g|%s|%.2f" % [color.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	if color.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mats[key] = m
	_added()
	return m


static func node(mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	return mi


static func box_mesh(size: Vector3) -> BoxMesh:
	var key := "b|%s" % size
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_meshes[key] = m
		_added()
	return _meshes[key]


static func cyl_mesh(radius: float, height: float, top_radius := -1.0, sides := 12) -> CylinderMesh:
	var tr := radius if top_radius < 0.0 else top_radius
	var key := "c|%.3f|%.3f|%.3f|%d" % [radius, height, tr, sides]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.bottom_radius = radius
		m.top_radius = tr
		m.height = height
		m.radial_segments = sides
		m.rings = 1
		_meshes[key] = m
		_added()
	return _meshes[key]


static func sphere_mesh(radius: float, segments := 12) -> SphereMesh:
	var key := "s|%.3f|%d" % [radius, segments]
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = segments
		m.rings = maxi(4, segments / 2)
		_meshes[key] = m
		_added()
	return _meshes[key]


static func prism_mesh(size: Vector3) -> PrismMesh:
	var key := "p|%s" % size
	if not _meshes.has(key):
		var m := PrismMesh.new()
		m.size = size
		_meshes[key] = m
		_added()
	return _meshes[key]


static func torus_mesh(inner: float, outer: float, sides := 16) -> TorusMesh:
	var key := "t|%.3f|%.3f|%d" % [inner, outer, sides]
	if not _meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = sides
		m.ring_segments = 8
		_meshes[key] = m
		_added()
	return _meshes[key]


static func box(size: Vector3, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, emission := 0.0, rough := 0.75, metal := 0.0) -> MeshInstance3D:
	return node(box_mesh(size), mat(color, emission, rough, metal), pos, rot)


static func cyl(radius: float, height: float, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, top_radius := -1.0, sides := 12, emission := 0.0, rough := 0.75, metal := 0.0) -> MeshInstance3D:
	return node(cyl_mesh(radius, height, top_radius, sides), mat(color, emission, rough, metal), pos, rot)


static func cone(radius: float, height: float, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, sides := 10, emission := 0.0) -> MeshInstance3D:
	return node(cyl_mesh(radius, height, 0.0, sides), mat(color, emission), pos, rot)


static func sphere(radius: float, color: Color, pos := Vector3.ZERO, segments := 12, emission := 0.0, rough := 0.75, metal := 0.0) -> MeshInstance3D:
	return node(sphere_mesh(radius, segments), mat(color, emission, rough, metal), pos)


static func prism(size: Vector3, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, emission := 0.0, rough := 0.5, metal := 0.0) -> MeshInstance3D:
	return node(prism_mesh(size), mat(color, emission, rough, metal), pos, rot)


static func torus(inner: float, outer: float, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, emission := 0.0, rough := 0.5, metal := 0.0) -> MeshInstance3D:
	return node(torus_mesh(inner, outer), mat(color, emission, rough, metal), pos, rot)


## A glowing (unshaded) copy of any helper result: Mk.glowing(Mk.sphere(...), color)
static func glowing(mi: MeshInstance3D, color: Color, energy := 2.0) -> MeshInstance3D:
	mi.material_override = glow(color, energy)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Local-space AABB size of a mesh instance including its own scale.
static func size_of(mi: MeshInstance3D) -> Vector3:
	if mi.mesh == null:
		return Vector3.ONE * 0.2
	return mi.mesh.get_aabb().size * mi.scale.abs()


## Deterministic colour jitter for natural variety.
static func vary(c: Color, rng: RandomNumberGenerator, amount := 0.06) -> Color:
	return Color(
		clampf(c.r + rng.randf_range(-amount, amount), 0.0, 1.0),
		clampf(c.g + rng.randf_range(-amount, amount), 0.0, 1.0),
		clampf(c.b + rng.randf_range(-amount, amount), 0.0, 1.0),
		c.a)
