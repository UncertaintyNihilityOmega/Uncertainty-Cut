extends EncounterDef
## Sap Barrels (special). Glowing amber sap barrels stand among the robots, and every robot
## stands right beside one. A barrel is a Breakable: when a throw (or another blast) breaks it,
## it bursts into a sap explosion that hurts and shoves every robot nearby, and breaks any
## barrel within reach, so a lucky throw sets off a chain. The player is never hurt by it.

const BLAST_RADIUS := 2.6
const BLAST_DAMAGE := 3.0
const BLAST_KNOCKBACK := 9.0
const SAP := Color("ffb02e")
const SAP_DEEP := Color("d9791c")
const IRON := Color("4a3f36")
const WOOD := Color("9a6c3e")
const BARREL_SIZE := Vector3(0.62, 0.9, 0.62)
const SIDE_GAP := 0.95        # robot stands this far to the side of its barrel


func _init() -> void:
	id = "barrels"
	display_name = "Sap Barrels"
	description = "Glowing sap barrels stand beside the robots. Break one and it bursts, hurting and shoving every robot nearby and setting off the barrels next to it."
	min_level = 9
	weight = 1.0
	every = 0
	banner = ""


func setup(st: Station, gen: LevelGen) -> void:
	var r := gen.rng
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var count := 3 + r.randi() % 3                     # 3 to 5 barrels
	var width := minf(st.size.x * 0.75, 7.0)
	var barrels: Array = []
	var spots: Array = []                               # station-local floor position of each barrel
	for k in count:
		var x := -width * 0.5 + (k + 0.5) * width / count + r.randf_range(-0.2, 0.2)
		x = clampf(x, -hx + 1.6, hx - 1.6)
		var z := -hz * 0.2 - (0.0 if k % 2 == 0 else 0.9) - r.randf_range(0.0, 0.4)
		z = clampf(z, -hz + 1.8, -0.4)
		var spot := Vector3(x, 0.0, z)
		spots.append(spot)
		barrels.append(_barrel(st, gen, spot))
	st.data["barrels"] = {"barrels": barrels, "spots": spots, "blasts": 0}
	# robots stand beside the barrels, never behind them (low barrels, clear line of fire)
	var picks := gen.pick_enemies(st.budget * budget_mult)
	for i in picks.size():
		var b := i % count
		var round_n := i / count
		var spot: Vector3 = spots[b]
		var side := -1.0 if spot.x > 0.0 else 1.0
		if round_n % 2 == 1:
			side = -side
		var x := clampf(spot.x + side * SIDE_GAP, -hx + 1.3, hx - 1.3)
		var z := clampf(spot.z - 0.15 - round_n * 0.9, -hz + 1.5, 0.0)
		st.spawn_robot(picks[i], st.to_world(Vector3(x, 0.0, z)))
	# loose spilled sap and a couple of spare planks on the deck (flat, deco only)
	for i in 3:
		var p := Vector3(r.randf_range(-hx + 1.4, hx - 1.4), 0.0, r.randf_range(-hz + 1.6, -0.8))
		gen.add_deco(Mk.cyl(r.randf_range(0.25, 0.4), 0.02, SAP_DEEP, p + Vector3.UP * 0.012, Vector3.ZERO, -1.0, 10, 0.5, 0.2), st)
		gen.add_deco(Mk.box(Vector3(0.9, 0.05, 0.16), Mk.vary(WOOD, r, 0.05), p + Vector3(0.5, 0.025, 0.3), Vector3(0, r.randf_range(0, 180), 0), 0.0, 0.8), st)


## One sap barrel: an amber Breakable with iron hoops, a glowing sap lid and a pallet under it.
func _barrel(st: Station, gen: LevelGen, spot: Vector3) -> Breakable:
	var b := Breakable.make(BARREL_SIZE, SAP, 6)
	b.sound = "wood_break"
	b.position = spot + Vector3.UP * BARREL_SIZE.y * 0.5
	# visual extras ride on the breakable and vanish with it
	for hy in [-0.28, 0.28]:
		b.add_child(Mk.box(Vector3(BARREL_SIZE.x + 0.05, 0.07, BARREL_SIZE.z + 0.05), IRON, Vector3(0, hy, 0), Vector3.ZERO, 0.0, 0.5, 0.6))
	b.add_child(Mk.box(Vector3(BARREL_SIZE.x - 0.1, 0.04, BARREL_SIZE.z - 0.1), SAP, Vector3(0, BARREL_SIZE.y * 0.5 + 0.01, 0), Vector3.ZERO, 1.6, 0.2))
	b.add_child(Mk.box(Vector3(0.2, 0.2, 0.02), Color("fff0b0"), Vector3(0, 0.0, BARREL_SIZE.z * 0.5 + 0.02), Vector3.ZERO, 1.2, 0.3))
	b.broken.connect(_on_barrel_broken.bind(st))
	st.add_child(b)
	gen.add_deco(Mk.box(Vector3(0.8, 0.07, 0.8), WOOD, spot + Vector3.UP * 0.0, Vector3.ZERO, 0.0, 0.85), st)
	return b


## A barrel broke: sap blast at its position. Fx.explode also breaks barrels in reach (chain).
func _on_barrel_broken(at: Vector3, st: Station) -> void:
	if Game.level == null or not is_instance_valid(st):
		return
	if st.data.has("barrels"):
		st.data["barrels"]["blasts"] += 1
	Fx.explode(at, BLAST_RADIUS, BLAST_DAMAGE, BLAST_KNOCKBACK, SAP)
	Fx.popup(at + Vector3.UP * 0.8, "SAP!", SAP, 56)
