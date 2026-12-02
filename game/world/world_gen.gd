class_name WorldGen
extends RefCounted
## Open World terrain from a seed. Pure functions of (seed, x, z): the same seed
## always gives the same hills, biomes and props. build_chunk() only reads noise,
## so it runs on worker threads; make_chunk_node() turns its data into nodes on
## the main thread.
##
## Height = blend of each biome's own hills (base + amp * hills + rough * detail),
## weighted by how close the spot's temperature / moisture is to the biome's.
## A slow "continent" noise sinks some areas below the sea.

const CHUNK := 32.0
const CELLS := 16              # quads per chunk side
const CELL := CHUNK / CELLS    # 2 m
const SEA := 0.0
const LM_CELL := 128.0          # at most one landmark per 128 m square (v0.7: was 256 m / 70%)
const LM_CHANCE := 0.75
const PLANT_CELL := 256.0       # guaranteed special plants: one per 256 m square of its biome
## Metres past which each prop part is hidden.
const FADE := {"flower": 45.0, "stem": 70.0, "cap": 70.0, "rock": 110.0, "post": 70.0, "panel": 110.0,
	"cactus": 120.0, "trunk": 150.0, "crown": 170.0, "cone": 170.0, "pole": 400.0, "blade": 400.0, "bld": 500.0, "win": 400.0, "lit": 400.0, "wheel": 110.0}

## Biomes of the open world. t, m = temperature / moisture centre (noise units).
const BIOMES := [
	{"id": "verdant", "name": "Verdant Meadows", "music": "music_verdant", "t": 0.0, "m": 0.0,
		"base": 7.0, "amp": 9.0, "rough": 1.5,
		"top": Color("74b65a"), "top2": Color("9fcf6a"), "cliff": Color("8a6a4a"), "sand": Color("d9c98f"),
		"sky_top": Color("4f9fd6"), "sky_horizon": Color("cfe9e4"), "sky_ground": Color("2c4a3a"), "fog": Color("bfe0da"), "sun": Color("fff1d0"),
		"props": {"tree": 1.0, "rock": 0.35, "panel": 0.12, "turbine": 0.04, "flower": 1.4},
		"bias": {}},
	{"id": "canopy", "name": "Mistwood", "music": "music_canopy", "t": -0.05, "m": 0.42,
		"base": 10.0, "amp": 12.0, "rough": 2.0,
		"top": Color("4e8a4a"), "top2": Color("6aa35a"), "cliff": Color("6b5440"), "sand": Color("b9b08a"),
		"sky_top": Color("6f9fb0"), "sky_horizon": Color("d6e6dc"), "sky_ground": Color("27412f"), "fog": Color("c9ddd2"), "sun": Color("ffe6c2"),
		"props": {"tall": 1.4, "tree": 0.6, "rock": 0.25, "mushroom": 0.8},
		"bias": {"spitter": 1.6, "drone": 1.3}},
	{"id": "dunes", "name": "Sunglass Dunes", "music": "music_dunes", "t": 0.42, "m": -0.36,
		"base": 4.0, "amp": 6.0, "rough": 0.6,
		"top": Color("e3c98a"), "top2": Color("efd9a2"), "cliff": Color("c79a63"), "sand": Color("f0dca6"),
		"sky_top": Color("5aa7e0"), "sky_horizon": Color("f3e6c4"), "sky_ground": Color("8a6f4a"), "fog": Color("f1e2bd"), "sun": Color("fff0c8"),
		"props": {"cactus": 0.7, "panel": 0.45, "rock": 0.35},
		"bias": {"mite": 1.6, "bomber": 1.4}},
	{"id": "fjord", "name": "Frostglass Fjord", "music": "music_fjord", "t": -0.45, "m": 0.02,
		"base": 9.0, "amp": 16.0, "rough": 2.5,
		"top": Color("e9f1f2"), "top2": Color("cfe0e4"), "cliff": Color("7d8a93"), "sand": Color("b9c3c4"),
		"sky_top": Color("7fb2d9"), "sky_horizon": Color("e6f0f4"), "sky_ground": Color("5d6d78"), "fog": Color("dde9ee"), "sun": Color("f2f6ff"),
		"props": {"pine": 1.3, "rock": 0.6},
		"bias": {"stilt": 1.5, "shieldbot": 1.3}},
	{"id": "foundry", "name": "Rust Foundry Flats", "music": "music_foundry", "t": 0.32, "m": 0.32,
		"base": 5.0, "amp": 5.0, "rough": 1.0,
		"top": Color("9a8a5a"), "top2": Color("b0794a"), "cliff": Color("6e5a48"), "sand": Color("a8946a"),
		"sky_top": Color("8aa6b5"), "sky_horizon": Color("e3d3b8"), "sky_ground": Color("4a3f35"), "fog": Color("d8c8ae"), "sun": Color("ffe0b0"),
		"props": {"scrap": 1.0, "panel": 0.3, "turbine": 0.08, "tree": 0.2},
		"bias": {"brute": 1.6, "shieldbot": 1.5, "bomber": 1.2}},
	{"id": "cherry", "name": "Cherry Forest", "music": "music_canopy", "t": -0.28, "m": 0.25,
		"base": 8.0, "amp": 8.0, "rough": 1.2,
		"top": Color("8cbf6a"), "top2": Color("e8b4c8"), "cliff": Color("7a5a4a"), "sand": Color("e6d2b0"),
		"sky_top": Color("8fb8e8"), "sky_horizon": Color("f6e0ea"), "sky_ground": Color("4a3a3a"), "fog": Color("f6d6e4"), "sun": Color("fff0f4"),
		"props": {"blossom": 1.5, "rock": 0.25, "flower": 1.2},
		"bias": {"drone": 1.3, "spitter": 1.2}},
	{"id": "crimson", "name": "Crimson Forest", "music": "music_foundry", "t": 0.5, "m": 0.05,
		"base": 7.0, "amp": 10.0, "rough": 1.8,
		"top": Color("7a2a2a"), "top2": Color("5a2020"), "cliff": Color("3a3030"), "sand": Color("6a4a3a"),
		"sky_top": Color("6a4a6a"), "sky_horizon": Color("e8a07a"), "sky_ground": Color("2a1a1a"), "fog": Color("b0604a"), "sun": Color("ffcfa0"),
		"props": {"ember_tree": 1.4, "rock": 0.4},
		"bias": {"brute": 1.5, "bomber": 1.3}},
	{"id": "urban", "name": "Urban City", "music": "music_city", "t": -0.2, "m": -0.4,
		"base": 5.0, "amp": 3.0, "rough": 0.5,
		"top": Color("74787a"), "top2": Color("8e908e"), "cliff": Color("66686a"), "sand": Color("9a9890"),
		"sky_top": Color("6f9fc0"), "sky_horizon": Color("f2d6a8"), "sky_ground": Color("3a3a3a"), "fog": Color("d8d0c0"), "sun": Color("ffe6c0"),
		"props": {"rubble": 0.5},
		"bias": {"shieldbot": 1.4, "spitter": 1.2}},
	# Ocean (v0.5): never blended into the land (t/m far away, weight ~0); biome_at() returns it where the
	# "continent" noise has sunk the ground under the sea, so open water is named Ocean, not a land biome.
	{"id": "ocean", "name": "Open Ocean", "music": "music_reef", "t": 99.0, "m": 99.0,
		"base": -14.0, "amp": 2.0, "rough": 0.5,
		"top": Color("5f8f8a"), "top2": Color("6f9f96"), "cliff": Color("4f6f6a"), "sand": Color("cfc39a"),
		"sky_top": Color("3f8fd0"), "sky_horizon": Color("d2ecef"), "sky_ground": Color("1f4a5a"), "fog": Color("c4e2e6"), "sun": Color("fff4dc"),
		"props": {},
		"bias": {"drone": 3.0}},
]
const OCEAN := 8    # index of the ocean in BIOMES (keep it last)
const URBAN := 7    # index of the Urban City in BIOMES
const ROAD_SPACING := 64.0      # roads: one every 64 m in x and in z, 8 m wide, on the 4 m grid
const ROAD_HALF := 4.0
const BUILD_CHANCE := 0.55      # chance that a 16 m lot of the city holds a building

var seed_value := 0
var _hills := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _continent := FastNoiseLite.new()
var _temp := FastNoiseLite.new()
var _moist := FastNoiseLite.new()
var road_x0 := 0.0              # where the road grid starts (seeded)
var road_z0 := 0.0
var _lm_cache := {}
var _lm_mutex := Mutex.new()


## A seed box text to a seed: digits are used as they are, any other text is hashed.
static func seed_from_text(text: String) -> int:
	var t := text.strip_edges()
	if t.is_valid_int():
		return int(t)
	return hash(t)


func _init(s: int) -> void:
	seed_value = s
	_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_hills.seed = s
	_hills.frequency = 0.0045
	_hills.fractal_octaves = 4
	_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_detail.seed = s + 101
	_detail.frequency = 0.03
	_detail.fractal_octaves = 2
	_continent.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_continent.seed = s + 202
	_continent.frequency = 0.0011
	_continent.fractal_octaves = 2
	_temp.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_temp.seed = s + 303
	_temp.frequency = 0.0019
	_temp.fractal_octaves = 2
	_moist.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_moist.seed = s + 404
	_moist.frequency = 0.0019
	_moist.fractal_octaves = 2
	var rr := RandomNumberGenerator.new()
	rr.seed = s + 5151
	road_x0 = float(rr.randi() % 16) * 4.0
	road_z0 = float(rr.randi() % 16) * 4.0


## Biome weights at a spot (sum 1).
func weights_at(x: float, z: float) -> PackedFloat32Array:
	var t := _temp.get_noise_2d(x, z)
	var m := _moist.get_noise_2d(x, z)
	var w := PackedFloat32Array()
	w.resize(BIOMES.size())
	var sum := 0.0
	for i in BIOMES.size():
		var b: Dictionary = BIOMES[i]
		var dt: float = t - float(b.t)
		var dm: float = m - float(b.m)
		var v := exp(-(dt * dt + dm * dm) / 0.03)
		w[i] = v
		sum += v
	if sum < 0.000001:
		w[0] = 1.0
		return w
	for i in w.size():
		w[i] /= sum
	return w


func biome_at(x: float, z: float) -> int:
	if is_ocean(x, z):
		return OCEAN
	var w := weights_at(x, z)
	var best := 0
	for i in w.size():
		if w[i] > w[best]:
			best = i
	return best


## Open sea: where the continent noise sinks the land (not a small lake between hills).
func is_ocean(x: float, z: float) -> bool:
	return _continent.get_noise_2d(x, z) < -0.3 and height_at(x, z) < SEA - 1.0


func height_at(x: float, z: float) -> float:
	return _height(x, z, weights_at(x, z))


func _height(x: float, z: float, w: PackedFloat32Array) -> float:
	var hn := _hills.get_noise_2d(x, z)
	var dn := _detail.get_noise_2d(x, z)
	var h := 0.0
	for i in w.size():
		if w[i] < 0.001:
			continue
		var b: Dictionary = BIOMES[i]
		h += w[i] * (float(b.base) + float(b.amp) * hn + float(b.rough) * dn)
	var c := _continent.get_noise_2d(x, z)
	if c < -0.22:
		h = lerpf(h, -14.0, smoothstep(-0.22, -0.5, c))
	return h


## The nearest dry, gentle spot to `near` (spiral search), as a point on the ground.
func find_land(near: Vector2) -> Vector3:
	for ring in 60:
		var steps := maxi(1, ring * 6)
		for s in steps:
			var a := TAU * s / steps
			var p := near + Vector2(cos(a), sin(a)) * ring * 12.0
			var h := height_at(p.x, p.y)
			if h > SEA + 2.0 and absf(height_at(p.x + 2.0, p.y) - h) < 1.2 and absf(height_at(p.x, p.y + 2.0) - h) < 1.2:
				return Vector3(p.x, h, p.y)
	return Vector3(near.x, maxf(height_at(near.x, near.y), SEA + 1.0), near.y)


## The landmark of a 256 m square, or {} (seeded: same seed, same landmarks).
## Keys: id, kind, pos (world, on the ground), yaw, name.
func landmark_in_cell(cx: int, cz: int) -> Dictionary:
	var key := Vector2i(cx, cz)
	_lm_mutex.lock()
	if _lm_cache.has(key):
		var hit: Dictionary = _lm_cache[key]
		_lm_mutex.unlock()
		return hit
	_lm_mutex.unlock()
	var lm := _landmark_calc(cx, cz)
	_lm_mutex.lock()
	_lm_cache[key] = lm
	_lm_mutex.unlock()
	return lm


## Footing of a building: Vector2(highest, lowest) ground height over a rectangle of half sizes (hx, hz),
## centred `off` (local) from (x, z) and turned by yaw (9 sample spots).
func _footing(x: float, z: float, yaw: float, hx: float, hz: float, off := Vector3.ZERO) -> Vector2:
	var rot := Basis(Vector3.UP, yaw)
	var hi := -INF
	var lo := INF
	for dx in [-1.0, 0.0, 1.0]:
		for dz in [-1.0, 0.0, 1.0]:
			var p := rot * (off + Vector3(dx * hx, 0.0, dz * hz))
			var h := height_at(x + p.x, z + p.z)
			hi = maxf(hi, h)
			lo = minf(lo, h)
	return Vector2(hi, lo)


## A landmark stands on a flat footing: its floor is the highest ground under it and the stone plinth
## reaches down to the lowest ("foot" = that drop), so it never floats and is never cut into the hill.
## Too steep a spot (more than 4 m of height across the footprint) is skipped; up to 6 spots are tried.
func _landmark_calc(cx: int, cz: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(cx, cz, seed_value + 7777))
	if rng.randf() > LM_CHANCE:
		return {}
	for t in 6:
		var x := (cx + rng.randf_range(0.25, 0.75)) * LM_CELL
		var z := (cz + rng.randf_range(0.25, 0.75)) * LM_CELL
		var yaw := rng.randf() * TAU
		var h := height_at(x, z)
		if h < SEA + 1.5:
			continue
		var f := _footing(x, z, yaw, 5.5, 6.5, Vector3(0, 0, -1.5))
		if f.x - f.y > 4.0 or f.y < SEA + 0.8:
			continue
		var kind: String = Landmarks.BY_BIOME.get(String(BIOMES[biome_at(x, z)].id), "greenhouse")
		return {"id": "%d_%d" % [cx, cz], "kind": kind, "pos": Vector3(x, f.x, z), "yaw": yaw, "name": Landmarks.NAMES[kind], "foot": f.x - f.y}
	return {}


## Landmarks within radius of a point.
func landmarks_near(p: Vector3, radius: float) -> Array:
	var out := []
	var c0 := floori((p.x - radius) / LM_CELL)
	var c1 := floori((p.x + radius) / LM_CELL)
	var r0 := floori((p.z - radius) / LM_CELL)
	var r1 := floori((p.z + radius) / LM_CELL)
	for cz in range(r0, r1 + 1):
		for cx in range(c0, c1 + 1):
			var lm := landmark_in_cell(cx, cz)
			if not lm.is_empty() and Vector2(lm.pos.x - p.x, lm.pos.z - p.z).length() <= radius:
				out.append(lm)
	return out


# ---------------------------------------------------------------- buff plants (v0.7, PLAN 4.1)

## Special plant of a biome: at least one grows in every 256 m square whose centre is that biome.
const PLANT_OF := {"fjord": "blue", "crimson": "red", "urban": "shadow_rose", "cherry": "cherry"}
const PLANT_CHANCE := 0.10      # chance of a common plant in a 32 m chunk


## The guaranteed plant of a 256 m square, or {} ({kind, pos, id}; seeded).
func guaranteed_plant(cx: int, cz: int) -> Dictionary:
	var c := Vector2((cx + 0.5) * PLANT_CELL, (cz + 0.5) * PLANT_CELL)
	if is_ocean(c.x, c.y):
		return {}
	var kind: String = PLANT_OF.get(String(BIOMES[biome_at(c.x, c.y)].id), "")
	if kind == "":
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(cx, cz, seed_value + 4242))
	for t in 10:
		var x := (cx + rng.randf_range(0.15, 0.85)) * PLANT_CELL
		var z := (cz + rng.randf_range(0.15, 0.85)) * PLANT_CELL
		var h := height_at(x, z)
		if h > SEA + 1.0 and absf(height_at(x + 1.5, z) - h) < 1.0:
			return {"kind": kind, "pos": Vector3(x, h, z), "id": "g_%d_%d" % [cx, cz]}
	return {}


## Plants in a chunk: [{kind, pos (world), id}]. Same seed, same plants.
func plants_in_chunk(k: Vector2i) -> Array:
	var out: Array = []
	var ox := k.x * CHUNK
	var oz := k.y * CHUNK
	var g := guaranteed_plant(floori((ox + 1.0) / PLANT_CELL), floori((oz + 1.0) / PLANT_CELL))
	if not g.is_empty():
		var gp: Vector3 = g.pos
		if gp.x >= ox and gp.x < ox + CHUNK and gp.z >= oz and gp.z < oz + CHUNK:
			out.append(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(k.x, k.y, seed_value + 555))
	if rng.randf() < PLANT_CHANCE:
		var x := ox + rng.randf_range(3.0, CHUNK - 3.0)
		var z := oz + rng.randf_range(3.0, CHUNK - 3.0)
		var h := height_at(x, z)
		if h > SEA + 1.0 and absf(height_at(x + 1.5, z) - h) < 1.0:
			var roll := rng.randf()
			var kind := "green" if roll < 0.62 else ("purple" if roll < 0.76 else ("white" if roll < 0.9 else ""))
			if kind == "":
				kind = String(PLANT_OF.get(String(BIOMES[biome_at(x, z)].id), "green"))
			out.append({"kind": kind, "pos": Vector3(x, h, z), "id": "c_%d_%d" % [k.x, k.y]})
	return out


## A small structure in a chunk (30% of land chunks), or {} ({kind, pos, yaw, seed}). Seeded.
const SMALL_CHANCE := 0.3


func small_in_chunk(k: Vector2i, lm: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(k.x, k.y, seed_value + 3131))
	if rng.randf() > SMALL_CHANCE:
		return {}
	var x := (k.x + rng.randf_range(0.2, 0.8)) * CHUNK
	var z := (k.y + rng.randf_range(0.2, 0.8)) * CHUNK
	if not lm.is_empty() and Vector2(x - lm.pos.x, z - lm.pos.z).length() < 16.0:
		return {}
	var h := height_at(x, z)
	if h < SEA + 1.0 or absf(height_at(x + 3.0, z) - h) > 1.5 or absf(height_at(x, z + 3.0) - h) > 1.5:
		return {}
	var kind: String = Landmarks.SMALL[rng.randi() % Landmarks.SMALL.size()]
	var yaw := rng.randf() * TAU
	var sd := rng.randi()
	# flat footing: the floor is the highest ground under it, a plinth fills the gap below
	var half: Vector2 = Landmarks.SMALL_HALF.get(kind, Vector2(2.0, 2.0))
	var f := _footing(x, z, yaw, half.x, half.y)
	if f.x - f.y > 2.0 or f.y < SEA + 0.6:
		return {}
	return {"kind": kind, "pos": Vector3(x, f.x - 0.1, z), "yaw": yaw, "seed": sd, "foot": f.x - f.y, "half": half,
		"urban": biome_at(x, z) == URBAN}


# ---------------------------------------------------------------- chunk data (any thread)

## Everything a chunk needs, as plain arrays (no nodes). lod 0 = full detail (2 m cells, collision
## heights); lod 1 = far chunk (4 m cells, no collision, a skirt hides cracks next to full chunks).
func build_chunk(k: Vector2i, lod := 0) -> Dictionary:
	var ox := k.x * CHUNK
	var oz := k.y * CHUNK
	var cells := CELLS >> lod
	var cell := CHUNK / cells
	var n := cells + 3                  # one extra sample on every side, for normals
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var cols := PackedColorArray()
	cols.resize((cells + 1) * (cells + 1))
	var uw := PackedFloat32Array()      # weight of the city at every vertex (roads only lie in the city)
	uw.resize((cells + 1) * (cells + 1))
	for gz in n:
		for gx in n:
			var x := ox + (gx - 1) * cell
			var z := oz + (gz - 1) * cell
			var w := weights_at(x, z)
			hs[gz * n + gx] = _height(x, z, w)
			if gx >= 1 and gx <= cells + 1 and gz >= 1 and gz <= cells + 1:
				cols[(gz - 1) * (cells + 1) + (gx - 1)] = _ground_color(x, z, w)
				uw[(gz - 1) * (cells + 1) + (gx - 1)] = w[URBAN]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var vcols := PackedColorArray()
	var heights := PackedFloat32Array()  # collision, (CELLS+1)^2, halved for the x2 shape scale
	if lod == 0:
		heights.resize((cells + 1) * (cells + 1))
	for gz in cells + 1:
		for gx in cells + 1:
			var i := (gz + 1) * n + (gx + 1)
			var h := hs[i]
			var nx := hs[i - 1] - hs[i + 1]
			var nz := hs[i - n] - hs[i + n]
			var nrm := Vector3(nx, 2.0 * cell, nz).normalized()
			verts.append(Vector3(gx * cell, h, gz * cell))
			norms.append(nrm)
			var c := cols[gz * (cells + 1) + gx]
			# steep ground shows rock
			if nrm.y < 0.8:
				c = c.lerp(_cliff_color(ox + gx * cell, oz + gz * cell), clampf((0.8 - nrm.y) * 4.0, 0.0, 1.0))
			vcols.append(c)
			if lod == 0:
				heights[gz * (cells + 1) + gx] = h * 0.5
	var idx := PackedInt32Array()
	for gz in cells:
		for gx in cells:
			var a := gz * (cells + 1) + gx
			var b := a + 1
			var c2 := a + cells + 1
			var d := c2 + 1
			idx.append_array([a, b, c2, b, d, c2])
	var road := _road(k, hs, norms, n, cells, cell, uw)
	if lod > 0:
		_add_skirt(verts, norms, vcols, idx, cells)
	var lm := landmark_in_cell(floori(ox / LM_CELL), floori(oz / LM_CELL))
	if not lm.is_empty():
		var lp: Vector3 = lm.pos
		if lp.x < ox or lp.x >= ox + CHUNK or lp.z < oz or lp.z >= oz + CHUNK:
			lm = {}
	var sm := small_in_chunk(k, lm)
	return {"k": k, "lod": lod, "verts": verts, "norms": norms, "cols": vcols, "idx": idx, "heights": heights, "road": road,
		"props": _props(k, lm, lod, sm), "landmark": lm, "plants": plants_in_chunk(k) if lod == 0 else [], "small": sm}


## A 3 m wall hanging down from every edge of a far chunk, so the gaps where its coarse edge meets a
## full-detail neighbour are filled with ground colour instead of showing the sky.
func _add_skirt(verts: PackedVector3Array, norms: PackedVector3Array, vcols: PackedColorArray, idx: PackedInt32Array, cells: int) -> void:
	var edge: Array[int] = []
	for gx in cells + 1:
		edge.append(gx)                                  # z = 0
	for gz in range(1, cells + 1):
		edge.append(gz * (cells + 1) + cells)            # x = max
	for gx in range(cells - 1, -1, -1):
		edge.append(cells * (cells + 1) + gx)            # z = max
	for gz in range(cells - 1, 0, -1):
		edge.append(gz * (cells + 1))                    # x = 0
	edge.append(0)
	var base := verts.size()
	for i in edge:
		verts.append(verts[i] + Vector3.DOWN * 3.0)
		norms.append(norms[i])
		vcols.append(vcols[i].darkened(0.15))
	for j in edge.size() - 1:
		var a := edge[j]
		var b := edge[j + 1]
		var a2 := base + j
		var b2 := base + j + 1
		# both windings: the skirt is seen from inside and outside
		idx.append_array([a, b, a2, b, b2, a2, a, a2, b, b, a2, b2])


func _ground_color(x: float, z: float, w: PackedFloat32Array) -> Color:
	var c := Color(0, 0, 0)
	var dn := _detail.get_noise_2d(x * 1.7, z * 1.7) * 0.5 + 0.5
	for i in w.size():
		if w[i] < 0.001:
			continue
		var b: Dictionary = BIOMES[i]
		var bc: Color = (b.top as Color).lerp(b.top2, dn)
		c += bc * w[i]
	var uwt := w[URBAN]
	if uwt > 0.3:   # the city's ground is grey asphalt and concrete, never green
		var ub: Dictionary = BIOMES[URBAN]
		c = c.lerp((ub.top as Color).lerp(ub.top2, dn), clampf((uwt - 0.3) / 0.3, 0.0, 1.0))
	var h := _height(x, z, w)
	if h < SEA + 1.3:
		var sand := Color(0, 0, 0)
		for i in w.size():
			sand += (BIOMES[i].sand as Color) * w[i]
		c = c.lerp(sand, clampf((SEA + 1.3 - h) / 1.0, 0.0, 1.0))
	if h < SEA - 0.5:
		c = c.darkened(clampf((SEA - 0.5 - h) * 0.05, 0.0, 0.4))
	c.a = 1.0
	return c


func _cliff_color(x: float, z: float) -> Color:
	return BIOMES[biome_at(x, z)].cliff


## Prop transforms and colours for a chunk, from a chunk-seeded RNG.
func _props(k: Vector2i, lm: Dictionary = {}, lod := 0, sm: Dictionary = {}) -> Dictionary:
	var far := lod > 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(k.x, k.y, seed_value))
	var out := {}
	var shapes := []                   # [kind, Transform3D] for collision
	var tries := 26
	for t in tries:
		var lx := rng.randf() * CHUNK
		var lz := rng.randf() * CHUNK
		var x := k.x * CHUNK + lx
		var z := k.y * CHUNK + lz
		if not lm.is_empty() and Vector2(x - lm.pos.x, z - lm.pos.z).length() < 9.0:
			continue   # keep the landmark's ground clear
		var w := weights_at(x, z)
		var h := _height(x, z, w)
		if h < SEA + 0.8:
			continue
		var slope := absf(_height(x + 1.5, z, w) - h) + absf(_height(x, z + 1.5, w) - h)
		if slope > 1.6:
			continue
		# the biome at this spot by its weight, then a prop by the biome's densities
		var bi := 0
		var r := rng.randf()
		for i in w.size():
			r -= w[i]
			if r <= 0.0:
				bi = i
				break
		if w[URBAN] > 0.45:
			bi = URBAN      # no trees or flowers of the next biome inside the city
		var props: Dictionary = BIOMES[bi].props
		var total := 0.0
		for p in props:
			total += float(props[p])
		var pick := rng.randf() * maxf(total, 2.2)   # leaves some tries empty
		var kind := ""
		for p in props:
			pick -= float(props[p])
			if pick <= 0.0:
				kind = p
				break
		if kind == "":
			continue
		var at := Vector3(lx, h, lz)
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.8, 1.3)
		_add_prop(out if not (far and kind == "rubble") else {}, shapes, kind, at, yaw, s, rng, BIOMES[bi])
	_urban(k, out, shapes, far, lm, sm)
	_cars(k, out, shapes, far)
	out["_shapes"] = shapes
	return out


# ---------------------------------------------------------------- the ruined city: roads, buildings, cars

## Road lines (x or z) of the grid that touch [lo, hi].
func _lines(lo: float, hi: float, off: float) -> Array:
	var out := []
	var i := ceili((lo - ROAD_HALF - off) / ROAD_SPACING)
	while i * ROAD_SPACING + off <= hi + ROAD_HALF:
		out.append(i * ROAD_SPACING + off)
		i += 1
	return out


## Ground height on the chunk's own triangles (the same split as the ground mesh), local x, z.
func _lat_h(hs: PackedFloat32Array, n: int, cells: int, cell: float, lx: float, lz: float) -> float:
	var fx := lx / cell
	var fz := lz / cell
	var gx := clampi(floori(fx), -1, cells)
	var gz := clampi(floori(fz), -1, cells)
	var u := clampf(fx - gx, 0.0, 1.0)
	var v := clampf(fz - gz, 0.0, 1.0)
	var i := (gz + 1) * n + gx + 1
	if u + v <= 1.0:
		return hs[i] + u * (hs[i + 1] - hs[i]) + v * (hs[i + n] - hs[i])
	return hs[i + n + 1] + (1.0 - u) * (hs[i + n] - hs[i + n + 1]) + (1.0 - v) * (hs[i + 1] - hs[i + n + 1])


## A flat quad lying on the ground (heights from the chunk's height samples) for lane marks.
func _rect(m: Dictionary, hs: PackedFloat32Array, n: int, cells: int, cell: float, x0: float, z0: float, x1: float, z1: float, col: Color) -> void:
	var base: int = m.verts.size()
	for q in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		m.verts.append(Vector3(q.x, _lat_h(hs, n, cells, cell, q.x, q.y) + 0.18, q.y))
		m.norms.append(Vector3.UP)
		m.cols.append(col)
	m.idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])


func _cell_on(mask: PackedByteArray, cells: int, gx: int, gz: int) -> bool:
	return gx >= 0 and gx < cells and gz >= 0 and gz < cells and mask[gz * cells + gx] == 1


func _near_line(v: float, lines: Array) -> bool:
	for l: float in lines:
		if absf(v - l) < ROAD_HALF + 2.0:
			return true
	return false


## Long roads: dark asphalt strips (8 m wide, every 64 m in x and z) laid on the height map of the
## chunk's own vertices, with dashed lane marks; only where the ground is city and dry.
func _road(k: Vector2i, hs: PackedFloat32Array, nrm: PackedVector3Array, n: int, cells: int, cell: float, uw: PackedFloat32Array) -> Dictionary:
	var ox := k.x * CHUNK
	var oz := k.y * CHUNK
	var xs := _lines(ox, ox + CHUNK, road_x0)
	var zs := _lines(oz, oz + CHUNK, road_z0)
	if xs.is_empty() and zs.is_empty():
		return {}
	var m := {"verts": PackedVector3Array(), "norms": PackedVector3Array(), "cols": PackedColorArray(), "idx": PackedInt32Array()}
	var mask := PackedByteArray()
	mask.resize(cells * cells)
	var rowv := cells + 1
	for gz in cells:
		for gx in cells:
			var x0 := ox + gx * cell
			var z0 := oz + gz * cell
			var on := false
			for xr: float in xs:
				if x0 >= xr - ROAD_HALF - 0.01 and x0 + cell <= xr + ROAD_HALF + 0.01:
					on = true
					break
			if not on:
				for zr: float in zs:
					if z0 >= zr - ROAD_HALF - 0.01 and z0 + cell <= zr + ROAD_HALF + 0.01:
						on = true
						break
			if not on:
				continue
			var a := gz * rowv + gx
			var b := a + 1
			var c := a + rowv
			var d := c + 1
			if uw[a] < 0.5 or uw[b] < 0.5 or uw[c] < 0.5 or uw[d] < 0.5:
				continue
			var ia := (gz + 1) * n + gx + 1
			if minf(minf(hs[ia], hs[ia + 1]), minf(hs[ia + n], hs[ia + n + 1])) < SEA + 0.6:
				continue
			mask[gz * cells + gx] = 1
			var col := Color(0.14, 0.14, 0.15).lerp(Color(0.2, 0.2, 0.21), _detail.get_noise_2d(x0 * 0.9, z0 * 0.9) * 0.5 + 0.5)
			var base: int = m.verts.size()
			for q in [[gx, gz, a, ia], [gx + 1, gz, b, ia + 1], [gx, gz + 1, c, ia + n], [gx + 1, gz + 1, d, ia + n + 1]]:
				m.verts.append(Vector3(q[0] * cell, hs[q[3]] + 0.1, q[1] * cell))
				m.norms.append(nrm[q[2]])
				m.cols.append(col)
			m.idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
	if m.idx.is_empty():
		return {}
	var mark := Color(0.72, 0.66, 0.36)
	for xr: float in xs:
		if xr < ox or xr >= ox + CHUNK:
			continue
		var lx := xr - ox
		var gc := floori(lx / cell)
		for j in 4:
			var za := j * 8.0 + 2.0
			if _near_line(oz + za + 1.8, zs):
				continue
			var gr := floori((za + 1.8) / cell)
			if _cell_on(mask, cells, gc - 1, gr) or _cell_on(mask, cells, gc, gr):
				_rect(m, hs, n, cells, cell, lx - 0.15, za, lx + 0.15, za + 3.6, mark)
	for zr: float in zs:
		if zr < oz or zr >= oz + CHUNK:
			continue
		var lz := zr - oz
		var gr2 := floori(lz / cell)
		for j in 4:
			var xa := j * 8.0 + 2.0
			if _near_line(ox + xa + 1.8, xs):
				continue
			var gc2 := floori((xa + 1.8) / cell)
			if _cell_on(mask, cells, gc2, gr2 - 1) or _cell_on(mask, cells, gc2, gr2):
				_rect(m, hs, n, cells, cell, xa, lz - 0.15, xa + 3.6, lz + 0.15, mark)
	return m


## Ground height at (x, z) if the spot is dry city ground, else NAN.
func _urban_spot(x: float, z: float) -> float:
	var w := weights_at(x, z)
	if w[URBAN] < 0.55:
		return NAN
	var h := _height(x, z, w)
	return h if h > SEA + 0.8 else NAN


## One box of a building (unit box scaled to size), centred c in the building's frame.
func _bpart(out: Dictionary, part: String, rot: Basis, at: Vector3, c: Vector3, size: Vector3, col: Color, tilt := Basis.IDENTITY) -> Transform3D:
	var xf := Transform3D(rot * tilt * Basis.from_scale(size), at + rot * c)
	_put(out, part, xf, col)
	return xf


## A concrete plinth from `drop` m (+1.5) below the floor up to 0.15 m above it: no gap shows on a slope.
func _plinth(out: Dictionary, shapes: Array, at: Vector3, rot: Basis, drop: float, sx: float, sz: float, off: Vector3) -> void:
	var hgt := drop + 1.65
	var xf := _bpart(out, "bld", rot, at, Vector3(off.x, 0.15 - hgt * 0.5, off.z), Vector3(sx, hgt, sz), Color(0.4, 0.4, 0.39))
	shapes.append(["box", xf])


func _glass(rng: RandomNumberGenerator) -> Color:
	return Color(0.1, 0.14, 0.18).lerp(Color(0.3, 0.4, 0.46), rng.randf() * 0.5)


## Office tower: concrete body with corner pillars, a dark window band on every floor (some blown out),
## and a broken crown of tilted stumps, rebar and a slab hanging off the edge.
func _office(out: Dictionary, shapes: Array, at: Vector3, rot: Basis, rng: RandomNumberGenerator, w: float, d: float, drop: float) -> void:
	var floors := rng.randi_range(6, 14)
	var fh := 3.4
	var hgt := floors * fh
	var conc := Color(0.5, 0.5, 0.48).lerp(Color(0.64, 0.61, 0.56), rng.randf())
	_plinth(out, shapes, at, rot, drop, w + 0.8, d + 0.8, Vector3.ZERO)
	shapes.append(["box", _bpart(out, "bld", rot, at, Vector3(0, 0.15 + hgt * 0.5, 0), Vector3(w, hgt, d), conc)])
	for i in floors:
		var gc := _glass(rng)
		var skip := (i >= floors - 2 and rng.randf() < 0.5) or rng.randf() < 0.1
		if not skip:
			_bpart(out, "win", rot, at, Vector3(0, 0.15 + fh * (i + 0.55), 0), Vector3(w + 0.12, 1.8, d + 0.12), gc)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_bpart(out, "bld", rot, at, Vector3(sx * (w * 0.5 - 0.05), 0.15 + hgt * 0.5, sz * (d * 0.5 - 0.05)), Vector3(0.9, hgt + 0.3, 0.9), conc.lightened(0.08))
	var top := 0.15 + hgt
	for j in rng.randi_range(2, 4):
		var sh := rng.randf_range(1.5, 4.5)
		var tl := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2)))
		_bpart(out, "bld", rot, at, Vector3(rng.randf_range(-w * 0.22, w * 0.22), top + sh * 0.5 - 0.2, rng.randf_range(-d * 0.22, d * 0.22)), Vector3(w * rng.randf_range(0.25, 0.5), sh, d * rng.randf_range(0.25, 0.5)), conc.darkened(0.25), tl)
	for j in 3:
		var tl2 := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5)))
		_bpart(out, "bld", rot, at, Vector3(rng.randf_range(-w * 0.4, w * 0.4), top + 1.6, rng.randf_range(-d * 0.4, d * 0.4)), Vector3(0.1, rng.randf_range(2.0, 3.4), 0.1), Color(0.35, 0.2, 0.14), tl2)
	_bpart(out, "bld", rot, at, Vector3(w * 0.5 + 0.7, top - 1.2, 0), Vector3(w * 0.45, 0.35, d * 0.7), conc.darkened(0.1), Basis(Vector3(0, 0, 1), 0.7))


## Collapsed block: a low building whose roof has fallen as a big slab leaning on its front wall, with a
## heap of rubble at the foot, jagged wall stumps and rebar. The plinth reaches under the slab's foot.
func _block(out: Dictionary, shapes: Array, at: Vector3, rot: Basis, rng: RandomNumberGenerator, w: float, d: float, drop: float) -> void:
	var floors := rng.randi_range(2, 4)
	var hgt := floors * 3.4
	var conc := Color(0.56, 0.5, 0.44).lerp(Color(0.5, 0.5, 0.5), rng.randf())
	_plinth(out, shapes, at, rot, drop, w + 0.8, d + 6.8, Vector3(0, 0, 3.0))
	shapes.append(["box", _bpart(out, "bld", rot, at, Vector3(0, 0.15 + hgt * 0.5, 0), Vector3(w, hgt, d), conc)])
	for i in floors:
		var gc := _glass(rng)
		if rng.randf() < 0.8:
			_bpart(out, "win", rot, at, Vector3(0, 0.15 + 3.4 * (i + 0.55), 0), Vector3(w + 0.12, 1.6, d + 0.12), gc)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_bpart(out, "bld", rot, at, Vector3(sx * (w * 0.5 - 0.05), 0.15 + hgt * 0.5, sz * (d * 0.5 - 0.05)), Vector3(0.9, hgt + 0.3, 0.9), conc.lightened(0.06))
	var run := 5.5
	var top_h := hgt - 1.0
	var slab_len := sqrt(top_h * top_h + run * run)
	var slab := _bpart(out, "bld", rot, at, Vector3(rng.randf_range(-0.6, 0.6), 0.45 + top_h * 0.5, d * 0.5 + run * 0.5), Vector3(w * 0.85, 0.6, slab_len), conc.darkened(0.2), Basis(Vector3.RIGHT, atan2(top_h, run)))
	shapes.append(["box", slab])
	for j in 3:
		var sh := rng.randf_range(1.0, 2.5)
		_bpart(out, "bld", rot, at, Vector3(rng.randf_range(-w * 0.4, w * 0.4), 0.15 + hgt + sh * 0.5 - 0.2, -d * 0.5 + 0.3), Vector3(w * rng.randf_range(0.2, 0.4), sh, 0.6), conc.darkened(0.2), Basis(Vector3(0, 0, 1), rng.randf_range(-0.15, 0.15)))
	for j in 9:
		var rs := Vector3(rng.randf_range(0.4, 1.6), rng.randf_range(0.3, 1.0), rng.randf_range(0.4, 1.6))
		var rb := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.0, TAU), rng.randf_range(-0.5, 0.5)))
		_bpart(out, "bld", rot, at, Vector3(rng.randf_range(-w * 0.5, w * 0.5), 0.15 + rs.y * 0.3, d * 0.5 + run + rng.randf_range(-1.4, 0.4)), rs, conc.darkened(rng.randf_range(0.05, 0.4)), rb)
	for j in 4:
		var tl := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5)))
		_bpart(out, "bld", rot, at, Vector3(rng.randf_range(-w * 0.4, w * 0.4), 0.15 + hgt + 1.2, rng.randf_range(-d * 0.4, 0.0)), Vector3(0.1, rng.randf_range(1.8, 3.0), 0.1), Color(0.35, 0.2, 0.14), tl)


## Giant broken robot as a building: two legs and feet, pelvis and torso with a grid of chest windows (some
## still lit), a drooping head with a visor and one glowing eye, one arm hanging, the other torn off and
## lying on the plinth.
func _robot(out: Dictionary, shapes: Array, at: Vector3, rot: Basis, rng: RandomNumberGenerator, drop: float) -> void:
	var steel := Color(0.42, 0.46, 0.5).lerp(Color(0.5, 0.38, 0.3), rng.randf() * 0.5)
	var dark := steel.darkened(0.25)
	_plinth(out, shapes, at, rot, drop, 12.4, 7.6, Vector3.ZERO)
	var y0 := 0.15
	for sx in [-1.9, 1.9]:
		shapes.append(["box", _bpart(out, "bld", rot, at, Vector3(sx, y0 + 3.5, 0), Vector3(2.4, 7.0, 3.0), steel)])
		_bpart(out, "bld", rot, at, Vector3(sx, y0 + 0.4, 0.5), Vector3(3.0, 0.8, 4.4), dark)
		_bpart(out, "bld", rot, at, Vector3(sx, y0 + 4.2, 1.52), Vector3(1.6, 0.5, 0.1), Color(0.5, 0.3, 0.2))
	shapes.append(["box", _bpart(out, "bld", rot, at, Vector3(0, y0 + 7.9, 0), Vector3(6.6, 1.8, 4.0), dark)])
	var tc := y0 + 8.8 + 4.5
	shapes.append(["box", _bpart(out, "bld", rot, at, Vector3(0, tc, 0), Vector3(7.4, 9.0, 4.8), steel)])
	for r in 3:
		for ci in 3:
			var wp := Vector3((ci - 1) * 2.2, y0 + 11.6 + r * 1.9, 2.42)
			_bpart(out, "win", rot, at, wp, Vector3(1.5, 1.1, 0.2), Color(0.08, 0.1, 0.12))
			if rng.randf() < 0.65:
				_bpart(out, "lit", rot, at, wp + Vector3(0, 0, 0.04), Vector3(1.1, 0.7, 0.2), Color(1.0, 0.72, 0.34).lerp(Color(1.0, 0.5, 0.2), rng.randf()))
	_bpart(out, "bld", rot, at, Vector3(3.2, tc + 3.4, 2.4), Vector3(1.8, 2.2, 0.3), dark, Basis(Vector3(0, 0, 1), 0.3))
	for sx in [-4.7, 4.7]:
		_bpart(out, "bld", rot, at, Vector3(sx, y0 + 17.0, 0), Vector3(2.2, 2.2, 3.0), dark)
	_bpart(out, "bld", rot, at, Vector3(0, y0 + 18.3, 0), Vector3(1.4, 0.8, 1.4), dark)
	var head_y := y0 + 19.6
	_bpart(out, "bld", rot, at, Vector3(-0.4, head_y, 0), Vector3(3.2, 2.6, 3.2), steel.lightened(0.1), Basis(Vector3(0, 0, 1), 0.22))
	_bpart(out, "win", rot, at, Vector3(-0.4, head_y - 0.05, 1.62), Vector3(2.6, 0.7, 0.2), Color(0.06, 0.08, 0.1), Basis(Vector3(0, 0, 1), 0.22))
	_bpart(out, "lit", rot, at, Vector3(0.2, head_y + 0.05, 1.68), Vector3(0.5, 0.4, 0.2), Color(1.0, 0.55, 0.2), Basis(Vector3(0, 0, 1), 0.22))
	_bpart(out, "bld", rot, at, Vector3(-1.4, head_y + 2.3, -0.6), Vector3(0.15, 3.0, 0.15), Color(0.3, 0.3, 0.32), Basis(Vector3(0, 0, 1), 0.5))
	# right arm hangs from the shoulder
	_bpart(out, "bld", rot, at, Vector3(4.9, y0 + 13.4, 0), Vector3(1.8, 6.0, 2.0), steel, Basis(Vector3(0, 0, 1), 0.1))
	_bpart(out, "bld", rot, at, Vector3(5.7, y0 + 8.0, 0.2), Vector3(1.6, 5.5, 1.8), dark, Basis(Vector3(0, 0, 1), 0.3))
	_bpart(out, "bld", rot, at, Vector3(6.3, y0 + 4.9, 0.3), Vector3(1.8, 1.4, 2.0), steel, Basis(Vector3(0, 0, 1), 0.3))
	# left arm torn off: a stub with rebar, the forearm lying on the plinth
	_bpart(out, "bld", rot, at, Vector3(-4.9, y0 + 15.0, 0), Vector3(1.8, 2.8, 2.0), steel)
	_bpart(out, "bld", rot, at, Vector3(-4.8, y0 + 16.8, 0.2), Vector3(0.1, 2.2, 0.1), Color(0.35, 0.2, 0.14), Basis(Vector3(0, 0, 1), 0.4))
	shapes.append(["box", _bpart(out, "bld", rot, at, Vector3(-4.6, y0 + 0.8, 0.8), Vector3(1.6, 1.6, 5.6), dark, Basis(Vector3.UP, 0.35))])
	_bpart(out, "bld", rot, at, Vector3(-3.6, y0 + 0.7, 3.4), Vector3(1.8, 1.4, 1.8), steel, Basis(Vector3.UP, 0.6))


## Buildings of the city: 16 m lots between the roads, about half of them built on. Each stands on a flat
## footing (floor at the highest ground under it, concrete plinth down to the lowest) and is skipped where
## the ground is steeper than 3.5 m across the footprint, on a road, or next to a landmark / small structure.
func _urban(k: Vector2i, out: Dictionary, shapes: Array, _far: bool, lm: Dictionary, sm: Dictionary) -> void:
	var ox := k.x * CHUNK
	var oz := k.y * CHUNK
	if weights_at(ox + 16.0, oz + 16.0)[URBAN] < 0.15:
		return
	for iz in 2:
		for ix in 2:
			var gx := k.x * 2 + ix
			var gz := k.y * 2 + iz
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector3i(gx, gz, seed_value + 9001))
			var roll := rng.randf()
			var kind_roll := rng.randf()
			var wx := (gx + 0.5) * 16.0 + rng.randf_range(-2.0, 2.0)
			var wz := (gz + 0.5) * 16.0 + rng.randf_range(-2.0, 2.0)
			var yawi := rng.randi() % 4
			var bw := rng.randf_range(6.0, 10.0)
			var bd := rng.randf_range(6.0, 10.0)
			if roll > BUILD_CHANCE:
				continue
			if not lm.is_empty() and Vector2(wx - lm.pos.x, wz - lm.pos.z).length() < 16.0:
				continue
			if not sm.is_empty() and Vector2(wx - sm.pos.x, wz - sm.pos.z).length() < 10.0:
				continue
			var kind := 0 if kind_roll < 0.45 else (1 if kind_roll < 0.75 else 2)
			var hx := bw * 0.5 + 0.4
			var hz := bd * 0.5 + 0.4
			var off := Vector3.ZERO
			if kind == 1:
				bw = minf(bw + 1.0, 10.5)
				hx = bw * 0.5 + 0.4
				hz = (bd + 6.8) * 0.5
				off = Vector3(0, 0, 3.0)
			elif kind == 2:
				hx = 6.2
				hz = 3.8
			var ext := maxf(hx, hz) + absf(off.z)
			var dx := absf(fposmod(wx - road_x0 + ROAD_SPACING * 0.5, ROAD_SPACING) - ROAD_SPACING * 0.5)
			var dz := absf(fposmod(wz - road_z0 + ROAD_SPACING * 0.5, ROAD_SPACING) - ROAD_SPACING * 0.5)
			if dx < ROAD_HALF + ext + 1.0 or dz < ROAD_HALF + ext + 1.0:
				continue
			if is_nan(_urban_spot(wx, wz)):
				continue
			var yaw := yawi * PI * 0.5
			var f := _footing(wx, wz, yaw, hx, hz, off)
			if f.x - f.y > 3.5 or f.y < SEA + 0.8:
				continue
			var at := Vector3(wx - ox, f.x, wz - oz)
			var rot := Basis(Vector3.UP, yaw)
			match kind:
				0:
					_office(out, shapes, at, rot, rng, bw, bd, f.x - f.y)
				1:
					_block(out, shapes, at, rot, rng, bw, bd, f.x - f.y)
				_:
					_robot(out, shapes, at, rot, rng, f.x - f.y)


## A car part: a box (or wheel) in the car's frame; `extra` tilts / flips the whole car around its middle.
func _cpart(out: Dictionary, part: String, at: Vector3, base: Basis, extra: Basis, c: Vector3, size: Vector3, col: Color, spin := Basis.IDENTITY) -> Transform3D:
	var piv := Vector3(0.0, 0.95, 0.0)
	var xf := Transform3D(base * extra * spin * Basis.from_scale(size), at + base * (extra * (c - piv) + piv))
	_put(out, part, xf, col)
	return xf


## Broken cars lying on the roads: body, dark cabin glass, roof and wheels (one may be missing); some
## skewed across the lane, some on their side, some upside down. Far chunks skip them.
func _cars(k: Vector2i, out: Dictionary, shapes: Array, far: bool) -> void:
	var ox := k.x * CHUNK
	var oz := k.y * CHUNK
	if weights_at(ox + 16.0, oz + 16.0)[URBAN] < 0.15:
		return
	var crng := RandomNumberGenerator.new()
	crng.seed = hash(Vector3i(k.x, k.y, seed_value + 9100))
	var sink := {} if far else out
	var paint := [Color("8a3a2a"), Color("4a5f70"), Color("a08a3a"), Color("b8b4a8"), Color("3a4a3f"), Color("6a6a6a")]
	for axis in 2:
		var o0 := ox if axis == 0 else oz
		var lines := _lines(o0, o0 + CHUNK, road_x0 if axis == 0 else road_z0)
		for line: float in lines:
			if line < o0 or line >= o0 + CHUNK:
				continue
			for j in crng.randi() % 4:
				var along := crng.randf_range(1.0, CHUNK - 1.0)
				var lat := crng.randf_range(-2.8, 2.8)
				var flavour := crng.randf()
				var skew := crng.randf_range(-1.0, 1.0)
				var ci := crng.randi() % 6
				var miss := crng.randf()
				var dir := crng.randi() % 2
				var side := crng.randf()
				var x := (line + lat) if axis == 0 else (ox + along)
				var z := (oz + along) if axis == 0 else (line + lat)
				var yaw := (PI * 0.5 if axis == 0 else 0.0) + dir * PI + skew * (1.0 if flavour > 0.7 else 0.06)
				var h0 := _urban_spot(x, z)
				if is_nan(h0):
					continue
				var rot := Basis(Vector3.UP, yaw)
				var vf := rot * Vector3(1.9, 0, 0)
				var vl := rot * Vector3(0, 0, -0.9)
				var hf := height_at(x + vf.x, z + vf.z)
				var hb := height_at(x - vf.x, z - vf.z)
				var hl := height_at(x + vl.x, z + vl.z)
				var hr := height_at(x - vl.x, z - vl.z)
				var base := rot * Basis(Vector3(0, 0, 1), atan2(hf - hb, 3.8)) * Basis(Vector3.RIGHT, atan2(hl - hr, 1.8))
				var extra := Basis.IDENTITY
				var lift := 0.0
				if flavour >= 0.5 and flavour < 0.72:
					var roll := (0.5 + 0.7 * absf(skew)) * (1.0 if side < 0.5 else -1.0)
					extra = Basis(Vector3.RIGHT, roll)
					lift = 0.8 * absf(sin(roll))
				elif flavour >= 0.72 and flavour < 0.88:
					extra = Basis(Vector3.RIGHT, PI)
				var at := Vector3(x - ox, (hf + hb + hl + hr) * 0.25 + 0.1 + lift, z - oz)
				var body := (paint[ci] as Color).lerp(Color(0.42, 0.36, 0.3), 0.3)
				var bxf := _cpart(sink, "bld", at, base, extra, Vector3(0, 0.7, 0), Vector3(4.2, 0.7, 1.8), body)
				_cpart(sink, "bld", at, base, extra, Vector3(-0.25, 1.8, 0), Vector3(2.1, 0.14, 1.65), body.darkened(0.15))
				_cpart(sink, "win", at, base, extra, Vector3(-0.25, 1.43, 0), Vector3(2.2, 0.58, 1.7), Color(0.1, 0.13, 0.16))
				var wi := 0
				for sx in [-1.35, 1.35]:
					for sz in [-0.92, 0.92]:
						wi += 1
						if miss < 0.25 and wi == int(miss * 16.0) % 4 + 1:
							continue
						_cpart(sink, "wheel", at, base, extra, Vector3(sx, 0.35, sz), Vector3.ONE, Color(0.1, 0.1, 0.1), Basis(Vector3.RIGHT, PI * 0.5))
				if not far:
					shapes.append(["box", Transform3D(bxf.basis.scaled(Vector3(1.0, 2.0, 1.0)), bxf.origin)])


func _put(out: Dictionary, part: String, xf: Transform3D, col: Color) -> void:
	if not out.has(part):
		out[part] = {"xf": [], "col": PackedColorArray()}
	out[part].xf.append(xf)
	out[part].col.append(col)


func _add_prop(out: Dictionary, shapes: Array, kind: String, at: Vector3, yaw: float, s: float, rng: RandomNumberGenerator, b: Dictionary) -> void:
	var rot := Basis(Vector3.UP, yaw)
	var wood := Color("7a5a3c").lerp(Color("5e452f"), rng.randf())
	match kind:
		"tree":
			_put(out, "trunk", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 1.5 * s), wood)
			var g := (b.top as Color).darkened(0.15).lerp(Color("4f9f4c"), 0.5).lerp(Color("8fcf5a"), rng.randf() * 0.4)
			_put(out, "crown", Transform3D(rot.scaled(Vector3(s, s * 0.85, s)), at + Vector3.UP * 3.6 * s), g)
			shapes.append(["trunk", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 1.5 * s)])
		"tall":
			var t2 := s * 1.4
			_put(out, "trunk", Transform3D(rot.scaled(Vector3(t2 * 1.6, t2 * 3.0, t2 * 1.6)), at + Vector3.UP * 4.5 * t2), wood.darkened(0.1))
			_put(out, "crown", Transform3D(rot.scaled(Vector3(t2 * 2.4, t2 * 0.8, t2 * 2.4)), at + Vector3.UP * 9.2 * t2), Color("3f7a44").lerp(Color("5c9a4e"), rng.randf()))
			shapes.append(["trunk", Transform3D(rot.scaled(Vector3(t2 * 1.6, t2 * 3.0, t2 * 1.6)), at + Vector3.UP * 4.5 * t2)])
		"pine":
			_put(out, "trunk", Transform3D(rot.scaled(Vector3(s * 0.8, s * 0.8, s * 0.8)), at + Vector3.UP * 1.2 * s), wood)
			var snow: bool = b.id == "fjord"
			_put(out, "cone", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 3.4 * s), Color("2f5a3c").lerp(Color("e9f1f2") if snow else Color("3f6e44"), 0.25 if snow else rng.randf() * 0.3))
			shapes.append(["trunk", Transform3D(rot.scaled(Vector3(s * 0.8, s * 0.8, s * 0.8)), at + Vector3.UP * 1.2 * s)])
		"cactus":
			_put(out, "cactus", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 1.25 * s), Color("4f8a4a").lerp(Color("6fa35a"), rng.randf()))
			shapes.append(["trunk", Transform3D(rot.scaled(Vector3(s, s * 0.85, s)), at + Vector3.UP * 1.25 * s)])
		"rock":
			var rs := Vector3(rng.randf_range(0.8, 2.0), rng.randf_range(0.5, 1.3), rng.randf_range(0.8, 2.0)) * s
			var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), yaw, rng.randf_range(-0.3, 0.3))).scaled(rs), at + Vector3.UP * rs.y * 0.3)
			_put(out, "rock", xf, (b.cliff as Color).lerp(Color("9a9a90"), 0.5).lerp(Color.WHITE, rng.randf() * 0.15))
			shapes.append(["rock", xf])
		"scrap":
			var ss := Vector3(rng.randf_range(0.8, 2.2), rng.randf_range(0.6, 1.6), rng.randf_range(0.8, 2.2)) * s
			var xf2 := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), yaw, rng.randf_range(-0.4, 0.4))).scaled(ss), at + Vector3.UP * ss.y * 0.35)
			_put(out, "rock", xf2, Color("8a5a3a").lerp(Color("6f7f76"), rng.randf()))
			shapes.append(["rock", xf2])
		"panel":
			_put(out, "post", Transform3D(rot, at + Vector3.UP * 0.6), Color("6f7f76"))
			_put(out, "panel", Transform3D(rot * Basis(Vector3.RIGHT, -0.5), at + Vector3.UP * 1.25), Color("2d5d8a"))
		"turbine":
			_put(out, "pole", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 7.0 * s), Color("eef0ea"))
			for i in 3:
				var bb := rot * Basis(Vector3.BACK, TAU * i / 3.0 + yaw)
				_put(out, "blade", Transform3D(bb.scaled(Vector3(s, s, s)), at + Vector3.UP * 14.0 * s + rot * Vector3(0, 0, 0.5) + bb * Vector3(0, 2.6 * s, 0)), Color("f4f4ee"))
			shapes.append(["trunk", Transform3D(rot.scaled(Vector3(s * 0.7, s * 4.6, s * 0.7)), at + Vector3.UP * 7.0 * s)])
		"blossom":
			_put(out, "trunk", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 1.5 * s), Color("6b4a3a"))
			_put(out, "crown", Transform3D(rot.scaled(Vector3(s * 1.1, s * 0.8, s * 1.1)), at + Vector3.UP * 3.5 * s), Color("ff9fcf").lerp(Color("fff0f6"), rng.randf() * 0.4))
			shapes.append(["trunk", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 1.5 * s)])
		"ember_tree":
			_put(out, "trunk", Transform3D(rot.scaled(Vector3(s, s * 1.2, s)), at + Vector3.UP * 1.8 * s), Color("1f1a1a"))
			_put(out, "crown", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 4.2 * s), Color("8a1f24").lerp(Color("c0302a"), rng.randf()))
			shapes.append(["trunk", Transform3D(rot.scaled(Vector3(s, s * 1.2, s)), at + Vector3.UP * 1.8 * s)])
		"rubble":
			for i in rng.randi_range(3, 5):
				var rs := Vector3(rng.randf_range(0.5, 1.8), rng.randf_range(0.3, 1.0), rng.randf_range(0.5, 1.8)) * s
				var ro := Vector3(rng.randf_range(-1.4, 1.4), 0.0, rng.randf_range(-1.4, 1.4))
				var rb := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.0, TAU), rng.randf_range(-0.5, 0.5)))
				_put(out, "bld", Transform3D(rb.scaled(rs), at + ro + Vector3.UP * rs.y * 0.3), Color(0.5, 0.5, 0.48).lerp(Color(0.34, 0.33, 0.32), rng.randf()))
		"flower":
			_put(out, "flower", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 0.2), [Color("ff8ab0"), Color("ffd34d"), Color("c9a0ff"), Color("ffffff")][rng.randi() % 4])
		"mushroom":
			_put(out, "stem", Transform3D(rot.scaled(Vector3(s, s, s)), at + Vector3.UP * 0.5 * s), Color("efe6cf"))
			_put(out, "cap", Transform3D(rot.scaled(Vector3(s, s * 0.6, s)), at + Vector3.UP * 1.0 * s), [Color("d9553f"), Color("6fd3c0"), Color("f2b33d")][rng.randi() % 3])


# ---------------------------------------------------------------- nodes (main thread)

## Meshes and materials shared by every chunk (one set per world).
static func shared_props() -> Dictionary:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	var glossy := StandardMaterial3D.new()
	glossy.vertex_color_use_as_albedo = true
	glossy.vertex_color_is_srgb = true
	glossy.roughness = 0.25
	glossy.metallic = 0.5
	var ground := StandardMaterial3D.new()
	ground.vertex_color_use_as_albedo = true
	ground.vertex_color_is_srgb = true
	ground.roughness = 0.95
	var meshes := {
		"trunk": Mk.cyl_mesh(0.22, 3.0, 0.16, 7),
		"crown": Mk.sphere_mesh(1.7, 8),
		"cone": _cone(1.5, 4.2, 8),
		"cactus": Mk.cyl_mesh(0.3, 2.5, 0.26, 8),
		"rock": Mk.sphere_mesh(1.0, 6),
		"post": Mk.cyl_mesh(0.06, 1.2, -1.0, 6),
		"panel": Mk.box_mesh(Vector3(1.6, 0.05, 1.0)),
		"pole": Mk.cyl_mesh(0.18, 14.0, 0.12, 8),
		"blade": Mk.box_mesh(Vector3(0.3, 5.2, 0.06)),
		"flower": Mk.sphere_mesh(0.09, 6),
		"stem": Mk.cyl_mesh(0.12, 1.0, -1.0, 6),
		"cap": Mk.sphere_mesh(0.55, 8),
		"bld": Mk.box_mesh(Vector3.ONE),     # concrete / steel boxes of the ruined city (and cars)
		"win": Mk.box_mesh(Vector3.ONE),     # dark window bands (glossy)
		"lit": Mk.box_mesh(Vector3.ONE),     # still-lit windows (glowing)
		"wheel": Mk.cyl_mesh(0.35, 0.28, -1.0, 8),
	}
	var lit := StandardMaterial3D.new()
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.62, 0.22)
	lit.emission_energy_multiplier = 1.8
	return {"mat": m, "glossy": glossy, "ground": ground, "lit": lit, "meshes": meshes}


static func _cone(r: float, h: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func make_chunk_node(data: Dictionary, shared: Dictionary) -> Node3D:
	var k: Vector2i = data.k
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [k.x, k.y]
	root.position = Vector3(k.x * CHUNK, 0.0, k.y * CHUNK)
	# ground mesh
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = data.verts
	arr[Mesh.ARRAY_NORMAL] = data.norms
	arr[Mesh.ARRAY_COLOR] = data.cols
	arr[Mesh.ARRAY_INDEX] = data.idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = shared.ground
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # hills only receive shadows
	root.add_child(mi)
	var rd: Dictionary = data.get("road", {})
	if not rd.is_empty():
		var rarr := []
		rarr.resize(Mesh.ARRAY_MAX)
		rarr[Mesh.ARRAY_VERTEX] = rd.verts
		rarr[Mesh.ARRAY_NORMAL] = rd.norms
		rarr[Mesh.ARRAY_COLOR] = rd.cols
		rarr[Mesh.ARRAY_INDEX] = rd.idx
		var rm := ArrayMesh.new()
		rm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rarr)
		var rmi := MeshInstance3D.new()
		rmi.mesh = rm
		rmi.material_override = shared.ground
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rmi)
	var far := int(data.get("lod", 0)) > 0
	if not far:
		_add_collision(root, data)
	var sm: Dictionary = data.get("small", {})
	if not sm.is_empty():
		var srng := RandomNumberGenerator.new()
		srng.seed = int(sm.seed)
		var sn := Landmarks.build_small(String(sm.kind), srng, float(sm.get("foot", 0.0)), sm.get("half", Vector2(2.0, 2.0)), bool(sm.get("urban", false)))
		sn.position = Vector3(sm.pos) - root.position
		sn.rotation.y = float(sm.yaw)
		root.add_child(sn)
	for pl in data.get("plants", []):
		var bp := BuffPlant.make_plant(String(pl.kind), String(pl.id))
		bp.position = Vector3(pl.pos) - root.position
		root.add_child(bp)
	var lm: Dictionary = data.get("landmark", {})
	if not lm.is_empty():
		var node := Landmarks.build(lm)
		node.position = Vector3(lm.pos) - root.position
		root.add_child(node)
	# props as one MultiMesh per part; far chunks skip the small parts and cast no shadows
	var props: Dictionary = data.props
	for part in props:
		if part == "_shapes":
			continue
		if far and part in FAR_SKIP:
			continue
		var list: Array = props[part].xf
		var cols: PackedColorArray = props[part].col
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shared.meshes[part]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			mm.set_instance_color(i, cols[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = shared.glossy if part in ["panel", "win"] else (shared.lit if part == "lit" else shared.mat)
		if far or part in ["flower", "blade", "cap", "stem", "post", "win", "lit", "wheel"]:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# small things fade out with distance; big landmarks stay
		mmi.visibility_range_end = float(FADE.get(part, 150.0))
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(mmi)
	return root


## Parts a far chunk does not build at all (they are hidden by distance anyway).
const FAR_SKIP := ["flower", "stem", "cap", "post", "panel", "rock", "wheel"]


## Collision for a full-detail chunk: one height map (x2 uniform scale) + simple shapes for trunks and rocks.
static func _add_collision(root: Node3D, data: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var hm := HeightMapShape3D.new()
	hm.map_width = CELLS + 1
	hm.map_depth = CELLS + 1
	hm.map_data = data.heights
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3(CELL, CELL, CELL)
	cs.position = Vector3(CHUNK * 0.5, 0.0, CHUNK * 0.5)
	body.add_child(cs)
	var props: Dictionary = data.props
	for sh in props.get("_shapes", []):
		var pcs := CollisionShape3D.new()
		var xf: Transform3D = sh[1]
		if sh[0] == "trunk":
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.3 * xf.basis.get_scale().x
			cyl.height = 3.0 * xf.basis.get_scale().y
			pcs.shape = cyl
			pcs.position = xf.origin
		else:
			var bx := BoxShape3D.new()
			bx.size = xf.basis.get_scale() * (1.0 if sh[0] == "box" else 1.4)
			pcs.shape = bx
			pcs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
		body.add_child(pcs)
