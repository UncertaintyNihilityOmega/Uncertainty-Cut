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
	"cactus": 120.0, "trunk": 150.0, "crown": 170.0, "cone": 170.0, "pole": 400.0, "blade": 400.0, "tower": 500.0}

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
		"top": Color("6a8a5a"), "top2": Color("8a8a80"), "cliff": Color("7a7a72"), "sand": Color("a8a090"),
		"sky_top": Color("6f9fc0"), "sky_horizon": Color("f2d6a8"), "sky_ground": Color("3a3a3a"), "fog": Color("d8d0c0"), "sun": Color("ffe6c0"),
		"props": {"tower": 0.35, "wreck": 0.6, "tree": 0.3, "rock": 0.3},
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

var seed_value := 0
var _hills := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _continent := FastNoiseLite.new()
var _temp := FastNoiseLite.new()
var _moist := FastNoiseLite.new()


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
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(cx, cz, seed_value + 7777))
	if rng.randf() > LM_CHANCE:
		return {}
	var x := (cx + rng.randf_range(0.25, 0.75)) * LM_CELL
	var z := (cz + rng.randf_range(0.25, 0.75)) * LM_CELL
	var h := height_at(x, z)
	if h < SEA + 1.5:
		return {}
	var kind: String = Landmarks.BY_BIOME.get(String(BIOMES[biome_at(x, z)].id), "greenhouse")
	return {"id": "%d_%d" % [cx, cz], "kind": kind, "pos": Vector3(x, h, z), "yaw": rng.randf() * TAU, "name": Landmarks.NAMES[kind]}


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
	return {"kind": kind, "pos": Vector3(x, h - 0.1, z), "yaw": rng.randf() * TAU, "seed": rng.randi()}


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
	for gz in n:
		for gx in n:
			var x := ox + (gx - 1) * cell
			var z := oz + (gz - 1) * cell
			var w := weights_at(x, z)
			hs[gz * n + gx] = _height(x, z, w)
			if gx >= 1 and gx <= cells + 1 and gz >= 1 and gz <= cells + 1:
				cols[(gz - 1) * (cells + 1) + (gx - 1)] = _ground_color(x, z, w)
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
	if lod > 0:
		_add_skirt(verts, norms, vcols, idx, cells)
	var lm := landmark_in_cell(floori(ox / LM_CELL), floori(oz / LM_CELL))
	if not lm.is_empty():
		var lp: Vector3 = lm.pos
		if lp.x < ox or lp.x >= ox + CHUNK or lp.z < oz or lp.z >= oz + CHUNK:
			lm = {}
	return {"k": k, "lod": lod, "verts": verts, "norms": norms, "cols": vcols, "idx": idx, "heights": heights,
		"props": _props(k, lm), "landmark": lm, "plants": plants_in_chunk(k) if lod == 0 else [], "small": small_in_chunk(k, lm)}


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
func _props(k: Vector2i, lm: Dictionary = {}) -> Dictionary:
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
		_add_prop(out, shapes, kind, at, yaw, s, rng, BIOMES[bi])
	out["_shapes"] = shapes
	return out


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
		"tower":
			var th := rng.randf_range(14.0, 40.0)
			var tw := rng.randf_range(4.0, 7.0)
			var txf := Transform3D(rot.scaled(Vector3(tw, th, tw)), at + Vector3.UP * th * 0.5)
			_put(out, "tower", txf, Color(0.55, 0.85, 0.9).lerp(Color(0.7, 0.75, 0.8), rng.randf() * 0.5))
			shapes.append(["box", txf])
		"wreck":
			var ws := Vector3(rng.randf_range(1.0, 1.6), rng.randf_range(0.8, 1.2), rng.randf_range(1.6, 2.4)) * s
			var wxf := Transform3D(Basis.from_euler(Vector3(0.0, yaw, rng.randf_range(1.0, 1.5))).scaled(ws), at + Vector3.UP * ws.y * 0.4)
			_put(out, "rock", wxf, Color("8a7a6a").lerp(Color("d9d4c5"), rng.randf() * 0.4))
			shapes.append(["rock", wxf])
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
		"tower": Mk.box_mesh(Vector3.ONE),
	}
	return {"mat": m, "glossy": glossy, "ground": ground, "meshes": meshes}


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
	var far := int(data.get("lod", 0)) > 0
	if not far:
		_add_collision(root, data)
	var sm: Dictionary = data.get("small", {})
	if not sm.is_empty():
		var srng := RandomNumberGenerator.new()
		srng.seed = int(sm.seed)
		var sn := Landmarks.build_small(String(sm.kind), srng)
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
		mmi.material_override = shared.glossy if part in ["panel", "tower"] else shared.mat
		if far or part in ["flower", "blade", "cap", "stem", "post"]:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# small things fade out with distance; big landmarks stay
		mmi.visibility_range_end = float(FADE.get(part, 150.0))
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(mmi)
	return root


## Parts a far chunk does not build at all (they are hidden by distance anyway).
const FAR_SKIP := ["flower", "stem", "cap", "post", "panel", "rock"]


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
