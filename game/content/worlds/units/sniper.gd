extends EncounterDef
## Long Shot (special). 3 or 4 tall stone pillars (2-4 m, 1.2 m wide) stand in a row at the back of
## the station and connect to nothing. The robots (at least half of them) stand on top: far shots,
## long falls. They hold their post for HOLD seconds (or until hit, or off the pillar), then walk
## toward you and drop off the pillar to the platform, which is fine and funny.

const STONE := Color("8b9698")
const STONE_DARK := Color("6d787b")
const MOSS := Color("5f8f4a")
const VINE := Color("4f8a3e")
const W := 1.2                   # pillar width
const HOLD := 2.5                # robots guard the pillar tops this long
const CAP := 0.2                 # thickness of the top slab


func _init() -> void:
	id = "sniper"
	display_name = "Long Shot"
	description = "The robots stand on tall stone pillars at the back of the platform. Shoot them from afar, or wait for them to drop down."
	min_level = 19
	weight = 1.0
	banner = ""


func setup(st: Station, gen: LevelGen) -> void:
	var r := gen.rng
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var picks := gen.pick_enemies(st.budget * budget_mult)
	var n := picks.size()
	var count := 4 if (n >= 7 or (n >= 4 and r.randf() < 0.5)) else 3
	var span := minf(hx - 2.0, 2.4)
	var heights: Array = []
	var xs: Array = []
	var zs: Array = []
	for i in count:
		heights.append(r.randf_range(2.0, 4.0))
		xs.append(lerpf(-span, span, i / float(count - 1)))
		zs.append(-hz + 1.5 + r.randf_range(-0.2, 0.3))
	# spread the heights: never all alike
	if absf(heights[0] - heights[count - 1]) < 0.4:
		heights[0] = 2.2
		heights[count - 1] = 3.8
	var pillars: Array = []
	for i in count:
		pillars.append(_pillar(gen, st, Vector3(xs[i], 0.0, zs[i]), heights[i]))
	# at least half the robots (60 %, at most 2 per pillar) go on top, round robin
	var on_top := mini(n, mini(2 * count, maxi(count, ceili(n * 0.6))))
	var per: Array = []
	per.resize(count)
	per.fill(0)
	for i in on_top:
		per[i % count] += 1
	var seen: Array = []
	seen.resize(count)
	seen.fill(0)
	var held: Array = []
	var floor_i := 0
	for i in n:
		if i < on_top:
			var k := i % count
			var ox := 0.0 if per[k] == 1 else (-0.27 if seen[k] == 0 else 0.27)
			seen[k] += 1
			var robot := st.spawn_robot(picks[i], st.to_world(Vector3(xs[k] + ox, heights[k], zs[k])))
			if robot != null:
				held.append({"r": robot, "y": robot.global_position.y})
		else:
			var fx := lerpf(-span - 0.6, span + 0.6, (floor_i % 4 + 0.5) / 4.0)
			st.spawn_robot(picks[i], st.to_world(Vector3(fx, 0.0, -hz * 0.3 - (floor_i / 4) * 1.0 + r.randf_range(-0.2, 0.2))))
			floor_i += 1
	st.data["sniper"] = {"pillars": pillars, "heights": heights, "t": 0.0, "held": held, "on_top": on_top, "count": count}


func tick(st: Station, dt: float) -> void:
	if not st.data.has("sniper"):
		return
	var d: Dictionary = st.data["sniper"]
	d["t"] += dt
	# robots hold the pillar top until HOLD runs out, they are hit, or they leave the top
	var still: Array = []
	for e in d["held"]:
		var robot = e["r"]
		if not is_instance_valid(robot) or robot.dead:
			continue
		if d["t"] >= HOLD or robot.hp < robot.max_hp or robot.global_position.y < float(e["y"]) - 0.5:
			robot.active = true
			continue
		robot.active = false
		still.append(e)
	d["held"] = still


## One pillar: a stone shaft and a wider cap slab (both solid, top exactly at h), moss at the
## foot, strata bands, vines and a glowing slit on the player's side. p = station-local foot.
func _pillar(gen: LevelGen, st: Station, p: Vector3, h: float) -> StaticBody3D:
	var r := gen.rng
	var shaft := gen.add_solid(Mk.box(Vector3(W, h - CAP, W), Mk.vary(STONE, r, 0.03), p + Vector3(0, (h - CAP) * 0.5, 0)), st)
	gen.add_solid(Mk.box(Vector3(W + 0.16, CAP, W + 0.16), Mk.vary(STONE.lightened(0.1), r, 0.03), p + Vector3(0, h - CAP * 0.5, 0)), st)
	gen.add_deco(Mk.box(Vector3(W + 0.05, 0.4, W + 0.05), Mk.vary(MOSS, r, 0.05), p + Vector3(0, 0.2, 0)), st)
	for i in 2:
		gen.add_deco(Mk.box(Vector3(W + 0.04, 0.09, W + 0.04), STONE_DARK, p + Vector3(0, h * (0.35 + 0.28 * i), 0)), st)
	gen.add_deco(Mk.glowing(Mk.box(Vector3(0.22, 0.7, 0.04), Color("ffb45a"), p + Vector3(0, h * 0.5, W * 0.5 + 0.02)), Color("ffd08a"), 2.2), st)
	for i in 3:
		var vx := (i - 1.0) * 0.42
		var vl := r.randf_range(0.7, 1.5)
		gen.add_deco(Mk.cyl(0.03, vl, VINE, p + Vector3(vx, h - CAP - vl * 0.5, W * 0.5 + 0.1), Vector3.ZERO, -1.0, 4), st)
	for sd in [-1.0, 1.0]:
		gen.add_deco(Mk.sphere(0.13, Mk.vary(MOSS, r, 0.06), p + Vector3(sd * (W * 0.5 + 0.02), h - 0.02, W * 0.5 - 0.05), 6), st)
	return shaft
