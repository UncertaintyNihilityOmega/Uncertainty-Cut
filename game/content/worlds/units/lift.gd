extends EncounterDef
## Cargo Lift (special). The robots ride a cargo deck (AnimatableBody3D, 4 x 3 m, low rails) that
## slides left and right across the station (period 5 s, up to +-3 m, less on a narrow platform).
## The deck starts at the left end, so it is already moving when the fight starts. Robots stand
## on it and are carried with it; they hold their place for HOLD seconds (or until hit), then come down. A robot
## knocked off the deck lands on the platform and fights from there at once.

const DECK_W := 4.0
const DECK_D := 3.0
const DECK_T := 0.2
const DECK_TOP := 0.32          # deck surface above the platform
const PERIOD := 5.0
const MAX_AMP := 3.0
const HOLD := 4.0               # robots stay on the lift this long (or until hit)
const MAX_ON_LIFT := 6
const STEEL := Color("7e8a8f")
const STEEL_DARK := Color("4b5559")
const HAZARD := Color("f2b632")
const LAMP := Color("ff7a3a")


func _init() -> void:
	id = "lift"
	display_name = "Cargo Lift"
	description = "The robots ride a cargo deck that slides from side to side. Knock them off and they fight from the floor."
	min_level = 12
	weight = 1.0
	banner = ""


func setup(st: Station, gen: LevelGen) -> void:
	var r := gen.rng
	var hx := st.size.x * 0.5
	var hz := st.size.z * 0.5
	var amp := clampf(hx - DECK_W * 0.5 - 0.3, 1.0, MAX_AMP)
	var z := -clampf(hz * 0.4, 1.7, 2.3)
	var deck := _build_deck(st, z)
	deck.position = Vector3(-amp, 0.0, z)
	# robots take places on the deck (two rows); spares stand beside the lift track
	var picks := gen.pick_enemies(st.budget * budget_mult)
	var on_lift := mini(picks.size(), MAX_ON_LIFT)
	var held: Array = []
	var slots: Array = [Vector2(-1.2, 0.0), Vector2(0.0, 0.0), Vector2(1.2, 0.0), Vector2(-0.6, -0.9), Vector2(0.6, -0.9), Vector2(1.5, -0.9)]
	var spare := 0
	for i in picks.size():
		if i < on_lift:
			var s: Vector2 = slots[i]
			var local := Vector3(-amp + s.x, DECK_TOP, z + s.y)
			var robot := st.spawn_robot(picks[i], st.to_world(local))
			if robot != null:
				held.append({"r": robot})
		else:
			var x := clampf((-1.0 if spare % 2 == 0 else 1.0) * (hx - 1.5), -hx + 1.4, hx - 1.4)
			st.spawn_robot(picks[i], st.to_world(Vector3(x, 0.0, -hz * 0.1 - (spare / 2) * 1.2)))
			spare += 1
	st.data["lift"] = {"deck": deck, "t": 0.0, "amp": amp, "z": z, "x": -amp, "held": held}
	# track: two low steel beams under the sweep, warning lamps at both ends (deco)
	for sz in [-1.0, 1.0]:
		gen.add_deco(Mk.box(Vector3(amp * 2.0 + DECK_W + 0.4, 0.04, 0.12), STEEL_DARK, Vector3(0, 0.02, z + sz * (DECK_D * 0.5 + 0.18)), Vector3.ZERO, 0.0, 0.5, 0.6), st)
	for sx in [-1.0, 1.0]:
		var ex := clampf(sx * (amp + DECK_W * 0.5 + 0.3), -hx + 0.4, hx - 0.4)
		gen.add_deco(Mk.box(Vector3(0.14, 0.7, 0.14), STEEL_DARK, Vector3(ex, 0.35, z - DECK_D * 0.5), Vector3.ZERO, 0.0, 0.5, 0.6), st)
		gen.add_deco(Mk.sphere(0.12, LAMP, Vector3(ex, 0.78, z - DECK_D * 0.5), 6, 2.0), st)
	# a crate in each back corner, low (deco only)
	for sx in [-1.0, 1.0]:
		var p := Vector3(sx * (hx - 0.9), 0.0, -hz + 0.8)
		gen.add_deco(Mk.box(Vector3(0.8, 0.7, 0.8), Mk.vary(Color("b8854f"), r, 0.05), p + Vector3.UP * 0.35, Vector3(0, r.randf_range(-12, 12), 0)), st)


## The moving deck: a thin steel slab with a hazard stripe, low rails on the back and the sides.
func _build_deck(st: Station, z: float) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.sync_to_physics = true
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(DECK_W, DECK_T, DECK_D)
	cs.shape = sh
	cs.position = Vector3(0, DECK_TOP - DECK_T * 0.5, 0)
	body.add_child(cs)
	body.add_child(Mk.box(Vector3(DECK_W, DECK_T, DECK_D), STEEL, Vector3(0, DECK_TOP - DECK_T * 0.5, 0), Vector3.ZERO, 0.0, 0.5, 0.6))
	# hazard stripe along the front edge, rails and posts (no collision: shots pass over)
	body.add_child(Mk.box(Vector3(DECK_W, 0.02, 0.18), HAZARD, Vector3(0, DECK_TOP + 0.005, DECK_D * 0.5 - 0.12), Vector3.ZERO, 0.3, 0.6))
	body.add_child(Mk.box(Vector3(DECK_W, 0.05, 0.06), STEEL_DARK, Vector3(0, DECK_TOP + 0.4, -DECK_D * 0.5 + 0.05), Vector3.ZERO, 0.0, 0.5, 0.6))
	for sx in [-1.0, 1.0]:
		body.add_child(Mk.box(Vector3(0.06, 0.05, DECK_D), STEEL_DARK, Vector3(sx * (DECK_W * 0.5 - 0.04), DECK_TOP + 0.4, 0), Vector3.ZERO, 0.0, 0.5, 0.6))
		for pz in [-1.0, 0.0, 1.0]:
			body.add_child(Mk.box(Vector3(0.06, 0.4, 0.06), STEEL_DARK, Vector3(sx * (DECK_W * 0.5 - 0.04), DECK_TOP + 0.2, pz * (DECK_D * 0.5 - 0.05)), Vector3.ZERO, 0.0, 0.5, 0.6))
	body.add_child(Mk.box(Vector3(0.9, 0.12, 0.5), Color("5f8f4a"), Vector3(0, DECK_TOP - DECK_T - 0.06, 0), Vector3.ZERO, 0.0, 0.7))
	body.position = Vector3(0, 0, z)
	st.add_child(body)
	return body


func tick(st: Station, dt: float) -> void:
	if not st.data.has("lift"):
		return
	var d: Dictionary = st.data["lift"]
	d["t"] += dt
	var deck: AnimatableBody3D = d["deck"]
	if not is_instance_valid(deck):
		return
	# the deck starts at the left end (-amp); cosine motion, one full cycle per PERIOD
	var x: float = -float(d["amp"]) * cos(TAU * float(d["t"]) / PERIOD)
	var dx: float = x - float(d["x"])
	var delta := Basis(Vector3.UP, st.yaw) * Vector3(dx, 0.0, 0.0)
	# carry every robot of this station that stands on the deck (checked before the deck moves)
	for r in st.robots:
		if is_instance_valid(r) and not r.dead and _on_deck(st, d, r):
			r.global_position += delta
	d["x"] = x
	deck.position = Vector3(x, 0.0, float(d["z"]))
	# held robots keep their post until HOLD runs out or they are off the deck
	var still: Array = []
	for e in d["held"]:
		var robot = e["r"]
		if not is_instance_valid(robot) or robot.dead:
			continue
		if d["t"] >= HOLD or robot.hp < robot.max_hp or not _on_deck(st, d, robot):
			robot.active = true
			continue
		robot.active = false
		still.append(e)
	d["held"] = still


## True when the robot stands on the deck (inside its rectangle, near deck height).
func _on_deck(st: Station, d: Dictionary, r: Robot) -> bool:
	var l := st.to_local(r.global_position)
	var in_x := absf(l.x - float(d["x"])) <= DECK_W * 0.5 + 0.1
	var in_z := absf(l.z - float(d["z"])) <= DECK_D * 0.5 + 0.1
	return in_x and in_z and l.y > DECK_TOP - 0.25 and l.y < DECK_TOP + 0.6
