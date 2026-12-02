extends EncounterDef
## Greenhouse (special). The robots wait inside a glass greenhouse among planters. Thin
## brass posts stand only at the corners and the ridge ends (out of the line of fire);
## every wall and roof pane is a Breakable, so the first throws shatter the front glass.

const BRASS := Color("c8a24a")
const GLASS := Color(0.74, 0.95, 0.9, 0.28)
const ROOF_GLASS := Color(0.8, 0.97, 0.92, 0.3)
const SOIL := Color("5a3f2b")
const POT := Color("b5603c")
const LEAF := Color("4f9a45")
const PANE_W := 1.6
const WALL_H := 2.0
const RIDGE_H := 1.2         # roof rise above the eaves
const POST := 0.08
const FRONT_Z := 0.8         # robots never stand in front of this (spawn z <= 0)


func _init() -> void:
	id = "greenhouse"
	display_name = "Greenhouse"
	description = "The robots wait inside a glass greenhouse among planters. Every pane shatters, so the first throws break the front glass."
	min_level = 4
	weight = 1.0
	banner = ""


func setup(st: Station, gen: LevelGen) -> void:
	st.data["indoor"] = true          # flyers keep their spawn height under the glass (Station.spawn_robot)
	super.setup(st, gen)             # robots first, on the normal spawn points
	var r := gen.rng
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	# wide enough that the side walls stand 0.3 m outside the widest spawn point (hx - 1.6)
	var across := maxi(4, ceili((hx - 1.3) * 2.0 / PANE_W))
	var gx := across * PANE_W * 0.5
	var zf := FRONT_Z
	var zb := -(hz - 0.7)              # spawn points reach hz - 1.5 deep
	var depth := zf - zb
	var zm := (zf + zb) * 0.5
	var side_n := 3
	var side_w := depth / float(side_n)
	st.data["greenhouse"] = {"panes": 0}
	var panes := 0
	# walls: front (player side), back, left, right
	for k in across:
		var x := -gx + (k + 0.5) * PANE_W
		panes += _pane(st, Vector3(PANE_W - 0.02, WALL_H, 0.06), GLASS, Vector3(x, WALL_H * 0.5, zf), Vector3.ZERO)
		panes += _pane(st, Vector3(PANE_W - 0.02, WALL_H, 0.06), GLASS, Vector3(x, WALL_H * 0.5, zb), Vector3.ZERO)
	for k in side_n:
		var z := zf - (k + 0.5) * side_w
		for s in [-1.0, 1.0]:
			panes += _pane(st, Vector3(0.06, WALL_H, side_w - 0.02), GLASS, Vector3(s * gx, WALL_H * 0.5, z), Vector3.ZERO)
	# pitched roof, ridge along x: two slopes of two panes each
	var half := depth * 0.5
	var slope := atan2(RIDGE_H, half)
	var slope_len := sqrt(half * half + RIDGE_H * RIDGE_H)
	var row_len := slope_len * 0.5
	for k in across:
		var x := -gx + (k + 0.5) * PANE_W
		for row in 2:
			var t := (row + 0.5) * 0.5
			var front_c := Vector3(x, WALL_H + RIDGE_H * t, zf + (zm - zf) * t)
			var back_c := Vector3(x, WALL_H + RIDGE_H * (1.0 - t), zm + (zb - zm) * t)
			panes += _pane(st, Vector3(PANE_W - 0.02, 0.05, row_len - 0.02), ROOF_GLASS, front_c, Vector3(rad_to_deg(slope), 0, 0))
			panes += _pane(st, Vector3(PANE_W - 0.02, 0.05, row_len - 0.02), ROOF_GLASS, back_c, Vector3(-rad_to_deg(slope), 0, 0))
	st.data["greenhouse"]["panes"] = panes
	# brass frame: posts at the four corners and under both ridge ends only
	for sx in [-1.0, 1.0]:
		for z in [zf, zb]:
			gen.add_solid(Mk.box(Vector3(POST, WALL_H, POST), BRASS, Vector3(sx * gx, WALL_H * 0.5, z), Vector3.ZERO, 0.0, 0.35, 0.6), st)
		gen.add_solid(Mk.box(Vector3(POST, RIDGE_H, POST), BRASS, Vector3(sx * gx, WALL_H + RIDGE_H * 0.5, zm), Vector3.ZERO, 0.0, 0.35, 0.6), st)
		# glass gable end above the side wall
		gen.add_deco(Mk.prism(Vector3(depth, RIDGE_H, 0.04), ROOF_GLASS, Vector3(sx * gx, WALL_H + RIDGE_H * 0.5, zm), Vector3(0, 90, 0), 0.2, 0.05, 0.1), st)
	# rails and sill (no collision): eaves, ridge, base
	for z in [zf, zb]:
		gen.add_deco(Mk.box(Vector3(gx * 2.0 + POST, 0.06, 0.06), BRASS, Vector3(0, WALL_H, z), Vector3.ZERO, 0.0, 0.35, 0.6), st)
		gen.add_deco(Mk.box(Vector3(gx * 2.0 + POST, 0.14, 0.1), BRASS, Vector3(0, 0.07, z), Vector3.ZERO, 0.0, 0.35, 0.6), st)
	for sx in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(0.06, 0.06, depth), BRASS, Vector3(sx * gx, WALL_H, zm), Vector3.ZERO, 0.0, 0.35, 0.6), st)
		gen.add_deco(Mk.box(Vector3(0.1, 0.14, depth), BRASS, Vector3(sx * gx, 0.07, zm), Vector3.ZERO, 0.0, 0.35, 0.6), st)
	gen.add_deco(Mk.box(Vector3(gx * 2.0 + POST, 0.07, 0.07), BRASS, Vector3(0, WALL_H + RIDGE_H, zm), Vector3.ZERO, 0.0, 0.35, 0.6), st)
	# planters along the side walls and the back wall (deco, knee high)
	for s in [-1.0, 1.0]:
		for k in side_n:
			_planter(gen, st, Vector3(s * (gx - 0.32), 0, zf - (k + 0.5) * side_w), Vector3(0.45, 0.35, side_w - 0.5), false)
	for k in across:
		_planter(gen, st, Vector3(-gx + (k + 0.5) * PANE_W, 0, zb + 0.35), Vector3(PANE_W - 0.5, 0.35, 0.45), true)
	# a few loose pots between the robots' rows, kept small and low
	for i in 4:
		var p := Vector3(r.randf_range(-gx + 1.0, gx - 1.0), 0, r.randf_range(zb + 1.0, zf - 0.3))
		gen.add_deco(Mk.cyl(0.14, 0.26, POT, p + Vector3.UP * 0.13, Vector3.ZERO, 0.1, 8), st)
		gen.add_deco(Mk.sphere(0.2, Mk.vary(LEAF, r, 0.08), p + Vector3.UP * 0.4, 6), st)


## One glass pane the player can shatter.
func _pane(st: Station, size: Vector3, color: Color, pos: Vector3, rot_deg: Vector3) -> int:
	var b := Breakable.make(size, color, 7)
	b.position = pos
	b.rotation_degrees = rot_deg
	st.add_child(b)
	return 1


## Raised bed with a few leafy plants; tall vines grow on the back-wall ones.
func _planter(gen: LevelGen, st: Station, p: Vector3, size: Vector3, tall: bool) -> void:
	var r := gen.rng
	gen.add_deco(Mk.box(size, POT, p + Vector3.UP * size.y * 0.5), st)
	gen.add_deco(Mk.box(Vector3(size.x - 0.06, 0.04, size.z - 0.06), SOIL, p + Vector3.UP * (size.y + 0.01)), st)
	for i in 3:
		var off := Vector3(r.randf_range(-0.5, 0.5) * size.x, 0, r.randf_range(-0.5, 0.5) * size.z)
		gen.add_deco(Mk.sphere(r.randf_range(0.14, 0.22), Mk.vary(LEAF, r, 0.08), p + off + Vector3.UP * (size.y + 0.14), 6), st)
	if tall:
		var h := r.randf_range(1.3, 1.7)
		gen.add_deco(Mk.cyl(0.03, h, Color("3f7a38"), p + Vector3(0, size.y + h * 0.5, -0.1)), st)
		gen.add_deco(Mk.sphere(0.09, Color("d8452f"), p + Vector3(0.12, size.y + h * 0.6, -0.05), 6, 0.3), st)
		gen.add_deco(Mk.sphere(0.09, Color("e8a02a"), p + Vector3(-0.1, size.y + h * 0.35, -0.05), 6, 0.3), st)
