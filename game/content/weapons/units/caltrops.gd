extends WeaponDef
## Thistle Caltrops: a woven pouch of thistle spikes. It lands and scatters six spikes in
## a ring on the floor; any robot that walks onto one is hurt and slowed, once per spike.
## A trap you lay in the way of a rush. Flyers sail over it.

const SPIKES := 6
const SCATTER_RADIUS := 2.5   # metres
const TRIP_DIST := 0.5        # a walking robot this close to a spike steps on it
const TRIP_DAMAGE := 1.2
const SLOW_FACTOR := 0.6      # 40% slower ...
const SLOW_TIME := 2.0        # ... for 2 s
const TRIP_GAP := 0.4         # seconds before the same robot can step on another spike
const FIELD_LIFE := 10.0
## Rhythm "Burr": every 4th attack scatters 9 spikes instead of 6.
const BURR_EVERY := 4
const BURR_SPIKES := 9
const BURR_COLOR := Color("a46bff")
## Surge "Golden Thistle": every 20 robots tripped (counter "trips", 12 once Thistledown is mastered),
## the next scatter is 12 golden spikes that burst too.
const GOLD_EVERY := 20
const GOLD_EVERY_MASTERED := 12
const THISTLEDOWN_MULTS := {"move_speed": 1.1, "jump": 1.25, "splash_duration": 1.2}   # engine keys; the field life reads splash_duration
const THISTLEDOWN_COLOR := Color("ffd34d")
const GOLD_SPIKES := 12
const GOLD_BURST_RADIUS := 1.5
const GOLD_BURST_DAMAGE := 1.5
const GOLD_COLOR := Color("ffcf4a")


func _init() -> void:
	id = "caltrops"
	display_name = "Thistle Caltrops"
	description = "A woven pouch of thistle spikes. It scatters across the floor where it lands and pricks and slows whatever walks over it."
	effects = ["Scatters %d spikes in a %.1f m ring: %.1f damage and 40%% slow to a walker, once per spike, for %d s" % [SPIKES, SCATTER_RADIUS, TRIP_DAMAGE, FIELD_LIFE]]
	unlock_level = 42
	category = "special"
	speed = 24.0
	gravity = 12.0
	damage = 0.8
	knockback = 1.0
	cooldown = 0.7
	lifetime = 3.0
	stick = false
	spin = 8.0
	spin_axis = Vector3.RIGHT
	align_to_velocity = true
	hit_radius = 0.0            # lobbed rule: a ray, so the pouch lands where it was aimed
	color = Color("b59a5b")
	trail_color = Color(0.8, 0.7, 0.4, 0.5)
	sound_throw = "throw_light"
	sound_hit = "vine"
	skill_name = "Burr + Golden Thistle"
	skill_text = "Every 4 attacks: the scatter has 9 spikes instead of 6. Every 20 trips: the next scatter is 12 golden spikes that also burst."
	mastery_kills = 200
	mastery_name = "Thistledown"
	mastery_text = "+10% move speed, +25% jump, +20% spike time; Golden Thistle every 12 trips."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var reed := Color("b59a5b")
	var thistle := Color("6f8f3a")
	var gold := Color("f2b33d")
	# the woven pouch with a brass-tied neck at the back
	root.add_child(Mk.sphere(0.13, reed, Vector3.ZERO, 12, 0.0, 0.9))
	root.add_child(Mk.cyl(0.05, 0.08, reed, Vector3(0, 0, 0.14), Vector3(90, 0, 0), -1.0, 8, 0.0, 0.9))
	root.add_child(Mk.torus(0.04, 0.07, gold, Vector3(0, 0, 0.12), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	# five thistle spikes poking out (the neck takes the sixth side)
	root.add_child(Mk.cone(0.035, 0.2, thistle, Vector3(0.15, 0, 0), Vector3(0, 0, -90), 6))
	root.add_child(Mk.cone(0.035, 0.2, thistle, Vector3(-0.15, 0, 0), Vector3(0, 0, 90), 6))
	root.add_child(Mk.cone(0.035, 0.2, thistle, Vector3(0, 0.15, 0), Vector3.ZERO, 6))
	root.add_child(Mk.cone(0.035, 0.2, thistle, Vector3(0, -0.15, 0), Vector3(180, 0, 0), 6))
	root.add_child(Mk.cone(0.035, 0.2, thistle, Vector3(0, 0, -0.15), Vector3(-90, 0, 0), 6))
	# a purple thistle bloom on the tip
	root.add_child(Mk.glowing(Mk.sphere(0.04, Color("b48cff"), Vector3(0, 0, -0.27), 8), Color("b48cff"), 1.6))
	return root


# ---------------------------------------------------------------- landing

func on_hit(p: Projectile, h: Dictionary) -> void:
	_scatter(p, h.pos)
	p.finish()


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	_scatter(p, Vector3(res.position) + Vector3(res.normal) * 0.1)
	p.finish()
	return true


func on_expire(p: Projectile) -> void:
	_scatter(p, p.global_position)


## The spikes of one scatter: two close pairs for a robot standing on the landing spot,
## the rest spread over the ring. (Local x, z offsets.)
static func layout(n: int) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(0.35, 0.0), Vector2(-0.35, 0.0)]
	var rest := n - 2
	for k in rest:
		var r := lerpf(0.9, SCATTER_RADIUS, sqrt(float(k) / maxf(1.0, rest - 1.0)))
		var a := 0.7 + k * 2.4
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


func _scatter(p: Projectile, at: Vector3) -> void:
	if p.data.get("scattered", false):
		return
	p.data["scattered"] = true
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shots_root == null:
		return
	var golden: bool = p.data.get("golden", false)
	var field := Field.new()
	field.weapon_id = id
	field.golden = golden
	field.life = FIELD_LIFE * Skills.mult("splash_duration")   # Thistledown: +20%
	field.trip_dist = TRIP_DIST
	field.trip_damage = TRIP_DAMAGE * p.damage_mult
	field.slow_factor = SLOW_FACTOR
	field.slow_time = SLOW_TIME
	field.trip_gap = TRIP_GAP
	field.burst_radius = GOLD_BURST_RADIUS * Skills.mult("area_size")
	field.burst_damage = GOLD_BURST_DAMAGE * p.damage_mult * Skills.mult("area_damage")
	field.centre = at
	field.reach = SCATTER_RADIUS + TRIP_DIST + 1.5
	lvl.shots_root.add_child(field)
	var space := lvl.get_world_3d().direct_space_state
	var count := SPIKES
	if golden:
		count = GOLD_SPIKES
	elif p.data.get("burr", false):
		count = BURR_SPIKES
	for off in layout(count):
		var x := at.x + off.x
		var z := at.z + off.y
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, at.y + 0.6, z), Vector3(x, at.y - 4.0, z), 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or float(hit.normal.y) < 0.5:
			continue        # over a gap or a wall: that spike is lost
		field.add_spike(hit.position)
	Fx.sparks(at, GOLD_COLOR if golden else Color("7ee06a"), 10, 4.0)
	Audio.play("vine", at, -2.0)


## All the spikes of one scatter. Lives 10 s; checks every robot against its spikes each frame.
class Field extends Node3D:
	var weapon_id := ""
	var golden := false
	var life := 10.0
	var trip_dist := 0.5
	var trip_damage := 1.2
	var slow_factor := 0.6
	var slow_time := 2.0
	var trip_gap := 0.4
	var burst_radius := 1.5
	var burst_damage := 1.5
	var spikes: Array = []          # {"pos": Vector3, "node": Node3D, "used": bool}
	var centre := Vector3.ZERO      # landing spot; robots are looked up around it
	var reach := 4.5                # look-up radius: the scatter ring + trip distance + robot size
	const SCAN_EVERY := 0.1
	var _scan := 0.0
	var _t := 0.0

	func _ready() -> void:
		add_to_group("caltrop_field")

	func add_spike(floor_pos: Vector3) -> void:
		var node := Node3D.new()
		var main := Color("ffcf4a") if golden else Color("6f8f3a")
		var side := Color("f2b33d") if golden else Color("5b7a4a")
		var glow := 1.2 if golden else 0.0
		node.add_child(Mk.cone(0.05, 0.34, main, Vector3(0, 0.17, 0), Vector3.ZERO, 6, glow))
		node.add_child(Mk.cone(0.035, 0.24, side, Vector3(0.07, 0.11, 0.02), Vector3(0, 0, -22), 6, glow))
		node.add_child(Mk.cone(0.035, 0.24, side, Vector3(-0.06, 0.11, -0.04), Vector3(0, 0, 22), 6, glow))
		add_child(node)
		node.global_position = floor_pos
		node.rotation.y = spikes.size() * 1.7
		spikes.append({"pos": floor_pos, "node": node, "used": false})

	func _process(dt: float) -> void:
		_t += dt
		if _t >= life:
			queue_free()
			return
		if _t > life - 0.6:
			var k := clampf((life - _t) / 0.6, 0.05, 1.0)
			for s in spikes:
				if not s["used"] and is_instance_valid(s["node"]):
					(s["node"] as Node3D).scale = Vector3(1, k, 1)
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl):
			return
		_scan -= dt
		if _scan > 0.0:
			return
		_scan = SCAN_EVERY        # BRIEF performance rule: robots_near at most every 0.1 s
		for r in lvl.robots_near(centre, reach):
			if not is_instance_valid(r) or r.dead or r.flying or r.is_projectile:
				continue
			if r.age < float(r.get_meta("caltrop_ready", -1.0)):
				continue
			for s in spikes:
				if s["used"]:
					continue
				var off: Vector3 = r.global_position - s["pos"]
				if Vector2(off.x, off.z).length() > trip_dist * maxf(1.0, r.scale_factor) or absf(off.y) > 1.0:
					continue
				_trip(r, s)
				break

	func _trip(r: Robot, s: Dictionary) -> void:
		s["used"] = true
		r.set_meta("caltrop_ready", r.age + trip_gap)
		if is_instance_valid(s["node"]):
			(s["node"] as Node3D).queue_free()
		var at: Vector3 = s["pos"]
		Fx.sparks(at + Vector3.UP * 0.2, Color("ffcf4a") if golden else Color("7ee06a"), 8, 3.0)
		Audio.play("vine", at, -4.0)
		Skills.add(weapon_id, "trips")
		r.add_status("slow", slow_time, {"factor": slow_factor})
		r.take_hit({"pos": r.global_position + Vector3.UP * 0.2, "dir": Vector3.UP, "normal": Vector3.UP,
			"damage": trip_damage, "knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null,
			"robot": r, "projectile": null, "killed": false, "sharp": true, "weapon": weapon_id})
		if golden:
			_burst(at)

	## Golden spikes burst round themselves; a robot takes a burst at most every 0.25 s however many go off.
	func _burst(at: Vector3) -> void:
		Fx.burst(at + Vector3.UP * 0.3, Color("ffcf4a"), burst_radius, 0.3)
		var lvl: Level = Game.level
		for r in lvl.robots():
			if not is_instance_valid(r) or r.dead:
				continue
			if (r.global_position + Vector3.UP * 0.8).distance_to(at) > burst_radius * maxf(1.0, r.scale_factor):
				continue
			if r.age < float(r.get_meta("caltrop_burst_ready", -1.0)):
				continue
			r.set_meta("caltrop_burst_ready", r.age + 0.25)
			var d: Vector3 = r.global_position - at
			d.y = 0.0
			d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
			r.take_hit({"pos": r.global_position + Vector3.UP, "dir": d, "normal": -d, "damage": burst_damage,
				"knockback": 2.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r,
				"projectile": null, "killed": false, "sharp": false, "weapon": weapon_id})


# ---------------------------------------------------------------- skill

## Trips needed for the next golden scatter (12 once Thistledown is mastered).
func _gold_every() -> int:
	return GOLD_EVERY_MASTERED if Skills.has_mastery(id) else GOLD_EVERY


## 1.0 when the next attack is special (golden charged, or the next one is a 4th attack),
## else the Surge: trips toward the golden scatter.
func skill_progress() -> float:
	var need := _gold_every()
	if Skills.count(id, "trips") >= need or Skills.every(Skills.count(id, "throws") + 1, BURR_EVERY):
		return 1.0
	return Skills.count(id, "trips") / float(need)


func on_skill_throw(_t: Thrower, shots: Array, _target: Vector3) -> void:
	var need := _gold_every()
	var golden: bool = Skills.count(id, "trips") >= need
	var burr: bool = not golden and Skills.every(Skills.count(id, "throws"), BURR_EVERY)
	if not golden and not burr:
		return
	if golden:
		Skills.put(id, "trips", Skills.count(id, "trips") - need)
	for p in shots:
		p.data["golden" if golden else "burr"] = true
		p.data["skill"] = true
		var glow := Mk.glow(GOLD_COLOR if golden else BURR_COLOR, 2.0)
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = glow
	if shots.size() > 0:
		Audio.play("charge", shots[0].global_position, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, THISTLEDOWN_MULTS, THISTLEDOWN_COLOR)
