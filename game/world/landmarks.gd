class_name Landmarks
extends RefCounted
## Open World landmarks: one big structure per biome, a few hundred metres apart, so
## the world has places worth walking to. Each holds a glowing seed pod (picked up by
## walking into it: one heart back and seeds) and robots guard it (OpenWorld spawns
## them when you come near). Positions come from WorldGen.landmark_in_cell (seeded).

const NAMES := {
	"greenhouse": "Greenhouse Ruin",
	"treehouse": "Mistwood Tree-house",
	"spire": "Solar Spire",
	"frozen": "Frozen Turbine",
	"scrapheap": "Scrap Tower",
	"pavilion": "Blossom Tea Pavilion",
	"shrine": "Ember Shrine",
	"glass_ruin": "Glass Tower Ruin",
}
const BY_BIOME := {"verdant": "greenhouse", "canopy": "treehouse", "dunes": "spire", "fjord": "frozen", "foundry": "scrapheap",
	"cherry": "pavilion", "crimson": "shrine", "urban": "glass_ruin"}
const POD_HEIGHT := 1.2


## The structure for a landmark dictionary (kind, yaw, id), origin at its ground point.
static func build(lm: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Landmark_" + String(lm.id)
	root.rotation.y = float(lm.yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(lm.id))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# a stone plinth: its top is the floor (the highest ground under the footprint, see WorldGen), it reaches
	# down past the lowest ground ("foot" m lower), so the structure never floats and is never cut into the hill
	var plinth_h := float(lm.get("foot", 0.0)) + 3.0
	_solid(root, body, Mk.box(Vector3(11.0, plinth_h, 13.0), Color("a39a86"), Vector3(0, 0.15 - plinth_h * 0.5, -1.5)))
	match String(lm.kind):
		"greenhouse":
			_greenhouse(root, body, rng)
		"treehouse":
			_treehouse(root, body, rng)
		"spire":
			_spire(root, body, rng)
		"frozen":
			_frozen(root, body, rng)
		"pavilion":
			_pavilion(root, body, rng)
		"shrine":
			_shrine(root, body, rng)
		"glass_ruin":
			_glass_ruin(root, body, rng)
		_:
			_scrapheap(root, body, rng)
	# the old floating seed pod is a green Glowcap now (user, v0.7): break it for a heart (or 1 min
	# of invincibility at full health); the +10 seeds come on the first visit instead
	var pod := BuffPlant.make_plant("green", "lm_" + String(lm.id))
	pod.name = "Pod"
	pod.position = Vector3(0, 0.15, 0)
	root.add_child(pod)
	return root


static func _solid(root: Node3D, body: StaticBody3D, mi: MeshInstance3D) -> void:
	root.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = mi.mesh.get_aabb().size * mi.scale.abs()
	cs.shape = bs
	cs.transform = mi.transform
	body.add_child(cs)


static func _deco(root: Node3D, mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _greenhouse(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var brass := Color("c99a3a")
	var glass := Color(0.75, 0.95, 0.9, 0.35)
	for x in [-3.5, 3.5]:
		for z in [-3.5, 3.5]:
			_solid(root, body, Mk.box(Vector3(0.25, 4.2, 0.25), brass, Vector3(x, 2.1, z), Vector3.ZERO, 0.0, 0.4, 0.8))
	# ridge and roof arches
	_deco(root, Mk.box(Vector3(0.2, 0.2, 7.4), brass, Vector3(0, 5.6, 0), Vector3.ZERO, 0.0, 0.4, 0.8))
	for z in [-3.5, 0.0, 3.5]:
		for s: float in [-1.0, 1.0]:
			_deco(root, Mk.box(Vector3(4.2, 0.15, 0.15), brass, Vector3(s * 1.75, 4.9, z), Vector3(0, 0, s * -22.0), 0.0, 0.4, 0.8))
	# a few panes still standing, the rest broken
	for i in 7:
		var side := rng.randi() % 4
		var along := rng.randf_range(-2.6, 2.6)
		var pos := Vector3(along, 2.0, 3.5) if side == 0 else (Vector3(along, 2.0, -3.5) if side == 1 else (Vector3(3.5, 2.0, along) if side == 2 else Vector3(-3.5, 2.0, along)))
		var rot := Vector3(0, 0 if side < 2 else 90, rng.randf_range(-6, 6))
		var pane := Mk.box(Vector3(1.6, rng.randf_range(1.6, 3.6), 0.05), glass, pos, rot, 0.0, 0.05, 0.3)
		_deco(root, pane)
	# overgrown planters
	for i in 4:
		var p := Vector3(rng.randf_range(-2.6, 2.6), 0.35, rng.randf_range(-2.6, 2.6))
		if p.length() < 1.4:
			p = p.normalized() * 1.8 + Vector3(0, 0.35, 0)
		_solid(root, body, Mk.box(Vector3(1.4, 0.7, 0.8), Color("8a6a4a"), p, Vector3(0, rng.randf_range(0, 90), 0)))
		_deco(root, Mk.sphere(0.6, Color("5fae4f"), p + Vector3.UP * 0.7, 8))


static func _treehouse(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var bark := Color("6b5440")
	_solid(root, body, Mk.cyl(1.3, 16.0, bark, Vector3(-3.0, 8.0, -3.0), Vector3.ZERO, 1.0, 10))
	_deco(root, Mk.sphere(6.0, Color("3f7a44"), Vector3(-3.0, 17.5, -3.0), 10))
	# deck with rails and a hut
	_solid(root, body, Mk.box(Vector3(6.5, 0.3, 6.5), Color("b98a57"), Vector3(-2.0, 7.5, -2.0)))
	_solid(root, body, Mk.box(Vector3(3.0, 2.6, 3.0), Color("c9a06a"), Vector3(-3.2, 9.0, -3.2)))
	_deco(root, Mk.prism(Vector3(3.6, 1.4, 3.6), Color("8a5a3a"), Vector3(-3.2, 11.0, -3.2)))
	# a ramp of planks from the ground up to the deck
	for i in 10:
		var t := i / 9.0
		_solid(root, body, Mk.box(Vector3(1.3, 0.2, 1.3), Color("b98a57"), Vector3(2.6 - t * 0.2, 0.3 + t * 7.0, 3.6 - t * 4.4), Vector3(-18, 0, 0)))
	# mushrooms at the roots
	for i in 5:
		var a := rng.randf() * TAU
		var p := Vector3(-3.0 + cos(a) * 2.0, 0.0, -3.0 + sin(a) * 2.0)
		_deco(root, Mk.cyl(0.12, 0.6, Color("efe6cf"), p + Vector3.UP * 0.3, Vector3.ZERO, -1.0, 6))
		_deco(root, Mk.sphere(0.35, [Color("d9553f"), Color("6fd3c0")][i % 2], p + Vector3.UP * 0.7, 8))


static func _spire(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var stone := Color("e3c98a")
	_solid(root, body, Mk.cyl(1.6, 3.0, stone, Vector3(0, 1.5, -3.0), Vector3.ZERO, 1.2, 8))
	_solid(root, body, Mk.cyl(1.0, 14.0, stone.lightened(0.1), Vector3(0, 10.0, -3.0), Vector3.ZERO, 0.4, 8))
	_deco(root, Mk.glowing(Mk.sphere(0.8, Color("ffd34d"), Vector3(0, 17.6, -3.0), 12), Color("ffd34d"), 4.0))
	# rings of solar panels around the spire
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a) * 4.0, 1.2, -3.0 + sin(a) * 4.0)
		_deco(root, Mk.cyl(0.06, 1.2, Color("6f7f76"), p + Vector3.DOWN * 0.6, Vector3.ZERO, -1.0, 6))
		_deco(root, Mk.box(Vector3(1.6, 0.05, 1.0), Color("2d5d8a"), p, Vector3(-30, rad_to_deg(-a) + 90, 0), 0.2, 0.2, 0.6))


static func _frozen(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var white := Color("eef0ea")
	var ice := Color(0.75, 0.9, 1.0, 0.7)
	_solid(root, body, Mk.cyl(0.6, 22.0, white, Vector3(0, 11.0, -2.5), Vector3.ZERO, 0.35, 10))
	_solid(root, body, Mk.box(Vector3(1.4, 1.4, 3.0), white, Vector3(0, 22.4, -2.5)))
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var blade := Mk.box(Vector3(0.6, 8.0, 0.15), white, Vector3(0, 22.4, -0.9), Vector3(0, 0, rad_to_deg(a)))
		blade.position += Vector3(-sin(a) * 4.0, cos(a) * 4.0, 0)
		_deco(root, blade)
	# icicles and ice blocks at the foot
	for i in 9:
		var p := Vector3(rng.randf_range(-3.5, 3.5), 0.0, rng.randf_range(-3.5, 3.5))
		if p.length() < 1.5:
			continue
		var h := rng.randf_range(0.8, 2.4)
		_solid(root, body, Mk.box(Vector3(h * 0.6, h, h * 0.6), ice, p + Vector3.UP * h * 0.5, Vector3(0, rng.randf_range(0, 90), rng.randf_range(-10, 10)), 0.3, 0.1, 0.2))


static func _pavilion(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var red := Color("b24a3a")
	var pink := Color("ff9fcf")
	for x in [-2.6, 2.6]:
		for z in [-5.6, -0.6]:
			_solid(root, body, Mk.cyl(0.18, 3.2, red, Vector3(x, 1.6, z), Vector3.ZERO, -1.0, 8))
	_solid(root, body, Mk.box(Vector3(6.4, 0.25, 6.0), Color("c9a06a"), Vector3(0, 0.25, -3.1)))
	_deco(root, Mk.box(Vector3(7.2, 0.18, 6.8), Color("3a3a3a"), Vector3(0, 3.35, -3.1)))
	_deco(root, Mk.prism(Vector3(6.0, 1.2, 5.6), Color("4a4a4a"), Vector3(0, 4.0, -3.1)))
	for x in [-2.6, 2.6]:
		_deco(root, Mk.glowing(Mk.sphere(0.25, Color("ffcf7a"), Vector3(x, 2.9, -0.4), 8), Color("ffcf7a"), 2.5))
	# blossom trees around
	for i in 4:
		var a := TAU * i / 4.0 + 0.6
		var p := Vector3(cos(a) * 5.5, 0.0, -3.0 + sin(a) * 5.5)
		_solid(root, body, Mk.cyl(0.25, 3.0, Color("6b4a3a"), p + Vector3.UP * 1.5, Vector3.ZERO, 0.18, 7))
		for j in 3:
			_deco(root, Mk.sphere(1.1, pink.lerp(Color.WHITE, rng.randf() * 0.3), p + Vector3(rng.randf_range(-0.8, 0.8), 3.4 + j * 0.4, rng.randf_range(-0.8, 0.8)), 8))


static func _shrine(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var basalt := Color("3a3030")
	_solid(root, body, Mk.box(Vector3(4.0, 1.2, 4.0), basalt, Vector3(0, 0.6, -3.0)))
	_solid(root, body, Mk.cyl(0.9, 2.2, basalt.lightened(0.1), Vector3(0, 2.3, -3.0), Vector3.ZERO, 0.6, 8))
	_deco(root, Mk.glowing(Mk.cyl(1.3, 0.5, Color("ff6a2a"), Vector3(0, 3.6, -3.0), Vector3.ZERO, 0.9, 10), Color("ff6a2a"), 3.0))
	_deco(root, Mk.glowing(Mk.sphere(0.6, Color("ffb03a"), Vector3(0, 4.1, -3.0), 10), Color("ffb03a"), 4.0))
	# charred watch posts and crimson trees
	for s in [-1.0, 1.0]:
		for k in 4:
			_solid(root, body, Mk.box(Vector3(0.22, 6.5, 0.22), Color("2a2222"), Vector3(s * 4.5 + (0.0 if k < 2 else 1.4) - 0.7, 3.25, 1.0 + (k % 2) * 1.4), Vector3.ZERO))
		_deco(root, Mk.box(Vector3(2.0, 0.2, 2.0), Color("2a2222"), Vector3(s * 4.5, 6.5, 1.7)))
	for i in 5:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * 7.0, 0.0, -3.0 + sin(a) * 7.0)
		_solid(root, body, Mk.cyl(0.3, 4.0, Color("1f1a1a"), p + Vector3.UP * 2.0, Vector3.ZERO, 0.2, 7))
		_deco(root, Mk.sphere(1.6, Color("8a1f24").lerp(Color("c0302a"), rng.randf()), p + Vector3.UP * 4.6, 8))


static func _glass_ruin(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var conc := Color("8a8883")
	var glass := Color(0.1, 0.14, 0.18)
	var h := rng.randf_range(18.0, 26.0)
	# concrete office tower: corner pillars, a dark window band per floor, a broken crown
	_solid(root, body, Mk.box(Vector3(5.0, h, 5.0), conc, Vector3(0, h * 0.5 + 0.15, -4.0), Vector3.ZERO, 0.0, 0.9, 0.0))
	for y in range(0, int(h) - 3, 3):
		if rng.randf() < 0.9:
			_deco(root, Mk.box(Vector3(5.12, 1.7, 5.12), glass.lerp(Color(0.3, 0.4, 0.46), rng.randf() * 0.5), Vector3(0, y + 1.9, -4.0), Vector3.ZERO, 0.0, 0.2, 0.5))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_deco(root, Mk.box(Vector3(0.8, h + 0.3, 0.8), conc.lightened(0.08), Vector3(sx * 2.45, h * 0.5 + 0.15, -4.0 + sz * 2.45), Vector3.ZERO, 0.0, 0.9, 0.0))
	for i in 3:
		var sh := rng.randf_range(1.5, 3.5)
		_deco(root, Mk.box(Vector3(rng.randf_range(1.5, 2.5), sh, rng.randf_range(1.5, 2.5)), conc.darkened(0.25), Vector3(rng.randf_range(-1.2, 1.2), h + sh * 0.5, -4.0 + rng.randf_range(-1.2, 1.2)), Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 90), rng.randf_range(-12, 12)), 0.0, 0.9, 0.0))
	# a snapped top lying on the ground, and a heap of rubble (no plants in the city)
	_solid(root, body, Mk.box(Vector3(4.0, 9.0, 4.0), conc.darkened(0.1), Vector3(5.5, 2.4, 1.0), Vector3(12, 30, 72), 0.0, 0.9, 0.0))
	for i in 8:
		var rs := rng.randf_range(0.5, 1.3)
		_deco(root, Mk.box(Vector3(rs, rs * 0.6, rs), conc.darkened(rng.randf_range(0.1, 0.4)), Vector3(rng.randf_range(-3.5, 3.5), rs * 0.3 + 0.15, rng.randf_range(-1.5, 3.5)), Vector3(rng.randf_range(-30, 30), rng.randf_range(0, 90), rng.randf_range(-30, 30)), 0.0, 0.9, 0.0))
	# broken robots lying in the street
	for i in 3:
		var p := Vector3(rng.randf_range(-5.0, 5.0), 0.0, rng.randf_range(1.0, 4.0))
		_solid(root, body, Mk.box(Vector3(1.2, 0.9, 2.0), Color("8a7a6a"), p + Vector3.UP * 0.45, Vector3(0, rng.randf_range(0, 180), 80)))
		_deco(root, Mk.sphere(0.35, Color("d9d4c5"), p + Vector3(0.9, 0.4, 0.0), 8))


## Small structures (v0.7, PLAN 4.3): one may stand in a chunk, so the world never feels empty.
const SMALL := ["ruin_wall", "solar_shed", "watchtower", "campfire", "old_robot"]
## Half sizes (x, z) of each small structure's footprint, for its flat footing.
const SMALL_HALF := {"ruin_wall": Vector2(3.4, 1.2), "solar_shed": Vector2(1.8, 1.5), "watchtower": Vector2(1.6, 1.6),
	"campfire": Vector2(1.5, 2.2), "old_robot": Vector2(1.8, 1.5)}


static func build_small(kind: String, rng: RandomNumberGenerator, foot := 0.0, half := Vector2(2.0, 2.0), urban := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Small_" + kind
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# flat footing: the structure stands on the highest ground, a plinth fills the gap down to the lowest
	if foot > 0.08:
		var ph := foot + 0.8
		_solid(root, body, Mk.box(Vector3(half.x * 2.0 + 0.6, ph, half.y * 2.0 + 0.6), Color("a39a86"), Vector3(0, -0.02 - ph * 0.5, 0)))
	var bush := Color("6a6a66") if urban else Color("5fae4f")
	match kind:
		"ruin_wall":
			for i in 3:
				_solid(root, body, Mk.box(Vector3(2.0, rng.randf_range(1.0, 2.8), 0.5), Color("a39a86"), Vector3(i * 2.1 - 2.1, 0.7, 0), Vector3(0, 0, rng.randf_range(-4, 4))))
			_deco(root, Mk.sphere(0.7, bush, Vector3(0.4, 1.8, 0.2), 8))
		"solar_shed":
			_solid(root, body, Mk.box(Vector3(2.4, 2.0, 2.0), Color("c9a06a"), Vector3(0, 1.0, 0)))
			_deco(root, Mk.box(Vector3(2.8, 0.06, 2.4), Color("2d5d8a"), Vector3(0, 2.25, 0), Vector3(-15, 0, 0), 0.2, 0.2, 0.6))
		"watchtower":
			for x in [-0.8, 0.8]:
				for z in [-0.8, 0.8]:
					_solid(root, body, Mk.box(Vector3(0.18, 5.0, 0.18), Color("7a5a3c"), Vector3(x, 2.5, z)))
			_solid(root, body, Mk.box(Vector3(2.2, 0.15, 2.2), Color("b98a57"), Vector3(0, 4.6, 0)))
			_deco(root, Mk.prism(Vector3(2.4, 0.8, 2.4), Color("8a5a3a"), Vector3(0, 5.8, 0)))
		"campfire":
			for i in 6:
				var a := TAU * i / 6.0
				_deco(root, Mk.sphere(0.22, Color("8a8a80"), Vector3(cos(a) * 0.7, 0.1, sin(a) * 0.7), 6))
			_deco(root, Mk.glowing(Mk.cone(0.35, 0.7, Color("ff9a3a"), Vector3(0, 0.4, 0)), Color("ff9a3a"), 3.0))
			for i in 2:
				_solid(root, body, Mk.box(Vector3(1.6, 0.35, 0.4), Color("6b5440"), Vector3(0, 0.2, 1.6 if i == 0 else -1.6)))
		_:
			_solid(root, body, Mk.box(Vector3(1.3, 1.0, 2.2), Color("8a7a6a"), Vector3(0, 0.5, 0), Vector3(0, 0, 75)))
			_deco(root, Mk.box(Vector3(0.9, 0.8, 0.8), Color("d9d4c5"), Vector3(1.2, 0.4, 0.4), Vector3(0, 20, 0)))
			_deco(root, Mk.sphere(0.6, bush, Vector3(-0.3, 1.1, -0.6), 8))
	return root


static func _scrapheap(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var y := 0.0
	for level in 6:
		var w := 4.6 - level * 0.6
		var h := rng.randf_range(1.0, 1.6)
		var c := Color("8a5a3a").lerp(Color("6f7f76"), rng.randf())
		_solid(root, body, Mk.box(Vector3(w, h, w), c, Vector3(rng.randf_range(-0.4, 0.4), y + h * 0.5, -3.0 + rng.randf_range(-0.4, 0.4)), Vector3(0, rng.randf_range(-25, 25), rng.randf_range(-4, 4)), 0.0, 0.6, 0.5))
		y += h
	# a broken giant robot head on top, eye still glowing
	_deco(root, Mk.box(Vector3(1.8, 1.4, 1.6), Color("d9d4c5"), Vector3(0, y + 0.7, -3.0), Vector3(0, 30, 12)))
	_deco(root, Mk.glowing(Mk.sphere(0.25, Color("ff8a3d"), Vector3(0.5, y + 0.9, -2.2), 10), Color("ff8a3d"), 4.0))
	for i in 6:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * 3.6, 0.0, -1.0 + sin(a) * 3.6)
		_solid(root, body, Mk.box(Vector3(rng.randf_range(0.5, 1.2), rng.randf_range(0.3, 0.8), rng.randf_range(0.5, 1.2)), Color("7a6a58"), p + Vector3.UP * 0.25, Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 90), rng.randf_range(-20, 20))))
