extends EncounterDef
## Scrap Tower (special). The robots stand on top of a stepped stack of physics crates in the
## middle of the platform. Throws push the crates (projectiles push RigidBody3D props), and a
## robot whose crate is knocked away falls to the platform. The crates are frozen exactly
## stacked until 0.5 s after arrival, then go to sleep until something hits them. The robots
## hold their post on the tower for HOLD seconds (or until hit or their crate moves), then come down.

const CRATE := 1.1               # box edge (m)
const CRATE_MASS := 1.5
const FREEZE_TIME := 0.5         # crates stay frozen this long after the station starts
const HOLD := 4.0                # robots guard the tower this long
const MAX_ON_TOWER := 8
const WOOD := Color("b8854f")
const WOOD_DARK := Color("7d5a36")
const STRAP := Color("5a5f63")


func _init() -> void:
	id = "scrap_tower"
	display_name = "Scrap Tower"
	description = "The robots stand on a stack of crates. Hit the crates to knock them down, then finish them on the floor."
	min_level = 7
	weight = 1.0
	banner = ""


func setup(st: Station, gen: LevelGen) -> void:
	var r := gen.rng
	var hz := st.size.z * 0.5
	var picks := gen.pick_enemies(st.budget * budget_mult)
	var on_tower := mini(picks.size(), MAX_ON_TOWER)
	# tower shape: 1 or 2 rows of 2-4 stacks; the back row is 2 or 3 crates high
	var cols := clampi(on_tower, 2, 4)
	var rows := 1 if on_tower <= cols else 2
	var levels := 2 if st.budget < 5.0 else (2 + r.randi() % 2)
	var z_mid := -clampf(hz * 0.35, 1.4, 1.9)
	var crates: Array = []
	var slots: Array = []       # [{pos: local feet position}] one per stack
	for row in rows:
		var z := z_mid
		if rows == 2:
			z = z_mid - CRATE * 0.5 if row == 0 else z_mid + CRATE * 0.5    # row 0 = back row
		var h := levels if row == 0 else 2
		for col in cols:
			var x := (col - (cols - 1) * 0.5) * CRATE
			for k in h:
				crates.append(_crate(st, gen, Vector3(x, CRATE * (k + 0.5), z)))
			slots.append({"pos": Vector3(x, CRATE * h, z)})
	# robots take the tower tops (random order), spares stand beside the tower
	var order: Array = range(slots.size())
	for i in range(order.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var held: Array = []
	var side := 1.0
	var spare := 0
	for i in picks.size():
		if i < on_tower:
			var slot: Dictionary = slots[order[i]]
			var robot := st.spawn_robot(picks[i], st.to_world(slot["pos"]))
			if robot != null:
				held.append({"r": robot, "y": robot.global_position.y})
		else:
			var x := clampf(side * (cols * CRATE * 0.5 + 0.9), -st.size.x * 0.5 + 1.3, st.size.x * 0.5 - 1.3)
			st.spawn_robot(picks[i], st.to_world(Vector3(x, 0, -0.6 - spare * 0.9)))
			side = -side
			spare += 1
	st.data["tower"] = {
		"crates": crates,
		"t": 0.0,
		"released": false,
		"held": held,
		"cols": cols,
		"rows": rows,
		"levels": levels,
	}
	# loose scrap on the deck around the foot of the tower (deco only, kept low)
	for i in 4:
		var sx := (-1.0 if i % 2 == 0 else 1.0) * (cols * CRATE * 0.5 + r.randf_range(0.5, 0.9))
		var p := Vector3(sx, 0.0, z_mid + r.randf_range(-0.8, 0.8))
		gen.add_deco(Mk.cyl(0.18, 0.06, Mk.vary(STRAP, r, 0.04), p + Vector3.UP * 0.03, Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6), st)
		gen.add_deco(Mk.box(Vector3(0.3, 0.04, 0.2), Mk.vary(Color("8a5a3a"), r, 0.04), p + Vector3(0.25, 0.02, 0.1), Vector3(0, r.randf_range(0, 90), 0), 0.0, 0.5, 0.5), st)


func tick(st: Station, dt: float) -> void:
	if not st.data.has("tower"):
		return
	var d: Dictionary = st.data["tower"]
	d["t"] += dt
	# crates: unfreeze (asleep) after the freeze time, free any that fall out of the world
	if not d["released"] and d["t"] >= FREEZE_TIME:
		d["released"] = true
		for c in d["crates"]:
			if is_instance_valid(c):
				var rb := c as RigidBody3D
				rb.freeze = false
				rb.sleeping = true
	if d["released"] and Game.level != null:
		for c in d["crates"]:
			if is_instance_valid(c) and c.global_position.y < Game.level.kill_y:
				c.queue_free()
	# robots hold the tower top until HOLD runs out or their crate is gone from under them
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


## One wooden crate: a RigidBody3D on layer 1 that stays frozen until the tower is released.
func _crate(st: Station, gen: LevelGen, pos: Vector3) -> RigidBody3D:
	var r := gen.rng
	var rb := RigidBody3D.new()
	rb.mass = CRATE_MASS
	rb.collision_layer = 1
	rb.collision_mask = 1
	rb.can_sleep = true
	rb.linear_damp = 0.1
	rb.angular_damp = 0.8
	var pm := PhysicsMaterial.new()
	pm.friction = 0.25
	pm.bounce = 0.05
	rb.physics_material_override = pm
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = true
	rb.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3.ONE * CRATE
	cs.shape = sh
	rb.add_child(cs)
	rb.add_child(Mk.box(Vector3.ONE * CRATE, Mk.vary(WOOD, r, 0.04)))
	# two straps so it reads as a crate
	rb.add_child(Mk.box(Vector3(CRATE + 0.02, 0.12, CRATE + 0.02), WOOD_DARK, Vector3(0, CRATE * 0.36, 0)))
	rb.add_child(Mk.box(Vector3(CRATE + 0.02, 0.12, CRATE + 0.02), WOOD_DARK, Vector3(0, -CRATE * 0.36, 0)))
	st.add_child(rb)
	return rb
