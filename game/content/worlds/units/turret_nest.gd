extends EncounterDef
## Turret Nest (special, 1.3 x budget). A half ring of sandbag and planter barricades (0.7 m,
## solid) stands in the middle of the station. Behind it two sprinkler turrets sit on low crates
## (0.6 m) and lob seed bolts over the wall; the rest of the budget is walkers, standing in front
## of the ring. The walls stay below the perch's line of sight to the turrets, so the player can
## always see and hit the nozzles. The two turrets are paid from the budget first.

const BAG := Color("c9b48a")
const BAG_DARK := Color("9c875f")
const WOOD := Color("8a5f3a")
const WOOD_DARK := Color("5e4028")
const SOIL := Color("4a3626")
const LEAF := Color("4f9a45")
const WALL_H := 0.7              # barricade height (m); the checker wants <= 0.8
const WALL_LEN := 0.95
const WALL_DEPTH := 0.45
const CRATE_H := 0.6             # the crate each turret sits on
const SEGMENTS := 7
const ARC_DEG := 150.0           # the ring covers this much, centred on the player's side
const TURRETS := 2


func _init() -> void:
	id = "turret_nest"
	display_name = "Turret Nest"
	description = "Two sprinkler turrets sit behind a ring of sandbags and planters. Shoot the nozzles over the wall while walkers rush you."
	min_level = 16
	weight = 1.0
	banner = ""
	budget_mult = 1.3


func setup(st: Station, gen: LevelGen) -> void:
	var r := gen.rng
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var ring_r := clampf(hx * 0.42, 1.7, 2.0)
	var zc := -hz * 0.6                     # centre of the ring (station-local z)
	var turret_id := "spitter" if Registry.enemies.has("spitter") else "scout"
	var cost := _threat(turret_id) * TURRETS
	# walkers: whatever the budget has left after the turrets (never more turrets in the pool)
	var picks: Array = []
	for pid in gen.pick_enemies(maxf(st.budget * budget_mult - cost, 0.0)):
		if pid != "spitter":
			picks.append(pid)
	if picks.is_empty():
		picks.append("scout" if Registry.enemies.has("scout") else turret_id)
	# the barricade: a half ring open toward the turrets, convex toward the player
	var walls: Array = []
	for k in SEGMENTS:
		var a := deg_to_rad(lerpf(-ARC_DEG * 0.5, ARC_DEG * 0.5, k / float(SEGMENTS - 1)))
		var p := Vector3(sin(a) * ring_r, 0.0, zc + cos(a) * ring_r)
		walls.append(_segment(gen, st, p, rad_to_deg(a), k % 2 == 1))
	# lantern posts at both ends of the ring (deco only: no collision, nothing in the way)
	for sd in [-1.0, 1.0]:
		var lp := Vector3(sd * (ring_r * sin(deg_to_rad(ARC_DEG * 0.5)) + 0.6), 0.0, zc + ring_r * cos(deg_to_rad(ARC_DEG * 0.5)) + 0.1)
		gen.add_deco(Mk.cyl(0.04, 1.1, WOOD_DARK, lp + Vector3.UP * 0.55, Vector3.ZERO, -1.0, 6), st)
		gen.add_deco(Mk.glowing(Mk.sphere(0.11, Color("ffb45a"), lp + Vector3.UP * 1.15, 8), Color("ffd08a"), 3.0), st)
	# turrets on crates, inside the ring
	var turrets: Array = []
	var tz := zc - 0.55
	for i in TURRETS:
		var tx := (-1.0 if i == 0 else 1.0) * r.randf_range(0.7, 1.0)
		_crate(gen, st, Vector3(tx, 0.0, tz), r)
		var t := st.spawn_robot(turret_id, st.to_world(Vector3(tx, CRATE_H, tz)))
		if t != null:
			turrets.append(t)
	# spare sandbags behind the turrets (low, deco only)
	for i in 3:
		var bx := (i - 1.0) * 0.9 + r.randf_range(-0.15, 0.15)
		gen.add_deco(Mk.box(Vector3(0.6, 0.22, 0.34), Mk.vary(BAG, r, 0.04), Vector3(bx, 0.11, tz - 1.0), Vector3(0, r.randf_range(-12, 12), 0)), st)
	# walkers in front of the ring, in one or two rows
	var front := clampf(zc + ring_r + 0.75, -hz + 2.0, 0.4)
	var cols := mini(picks.size(), 5)
	var span := hx - 1.6
	var threat := cost
	for i in picks.size():
		var row := i / cols
		var col := i % cols
		var x := lerpf(-span, span, (col + 0.5) / cols) + r.randf_range(-0.3, 0.3)
		var z := front + row * 0.6 + r.randf_range(0.0, 0.2)
		st.spawn_robot(picks[i], st.to_world(Vector3(clampf(x, -span, span), 0.0, z)))
		threat += _threat(picks[i])
	st.data["nest"] = {"walls": walls, "turrets": turrets, "walkers": picks.size(), "threat": threat, "ring_z": zc, "ring_r": ring_r}


## One barricade piece (solid box, WALL_H tall) turned to face outward; odd ones are planters.
func _segment(gen: LevelGen, st: Station, p: Vector3, yaw_deg: float, planter: bool) -> StaticBody3D:
	var r := gen.rng
	var rot := Vector3(0, yaw_deg, 0)
	var col := Mk.vary(WOOD if planter else BAG, r, 0.04)
	var body := gen.add_solid(Mk.box(Vector3(WALL_LEN, WALL_H, WALL_DEPTH), col, p + Vector3.UP * WALL_H * 0.5, rot), st)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	if planter:
		# plank lines, soil top and a little bush with flowers
		gen.add_deco(Mk.box(Vector3(WALL_LEN + 0.03, 0.05, WALL_DEPTH + 0.03), WOOD_DARK, p + Vector3.UP * 0.5, rot), st)
		gen.add_deco(Mk.box(Vector3(WALL_LEN - 0.12, 0.03, WALL_DEPTH - 0.1), SOIL, p + Vector3.UP * (WALL_H + 0.01), rot), st)
		for j in 2:
			var q := p + basis * Vector3((j - 0.5) * 0.4, WALL_H + 0.1, 0.0)
			gen.add_deco(Mk.sphere(0.16, Mk.vary(LEAF, r, 0.06), q, 6), st)
			gen.add_deco(Mk.sphere(0.05, Color("ffd34d") if j == 0 else Color("ff8ab0"), q + Vector3(0, 0.15, 0.05), 5, 0.4), st)
	else:
		# bag seams and a rope tie
		gen.add_deco(Mk.box(Vector3(WALL_LEN + 0.03, 0.03, WALL_DEPTH + 0.03), BAG_DARK, p + Vector3.UP * (WALL_H * 0.5), rot), st)
		for j in 2:
			gen.add_deco(Mk.box(Vector3(0.04, WALL_H + 0.02, WALL_DEPTH + 0.03), BAG_DARK, p + basis * Vector3((j - 0.5) * 0.5, WALL_H * 0.5, 0.0), rot), st)
	return body


## A solid crate (CRATE_H tall) with a dark strap, standing at the station-local floor position p.
func _crate(gen: LevelGen, st: Station, p: Vector3, r: RandomNumberGenerator) -> void:
	gen.add_solid(Mk.box(Vector3(0.9, CRATE_H, 0.9), Mk.vary(WOOD, r, 0.04), p + Vector3.UP * CRATE_H * 0.5), st)
	gen.add_deco(Mk.box(Vector3(0.93, 0.08, 0.93), WOOD_DARK, p + Vector3.UP * CRATE_H * 0.78), st)
	gen.add_deco(Mk.box(Vector3(0.93, 0.08, 0.93), WOOD_DARK, p + Vector3.UP * CRATE_H * 0.22), st)


func _threat(enemy_id: String) -> float:
	if Registry.enemies.has(enemy_id):
		return float(Registry.enemies[enemy_id].threat)
	return 1.0
