extends WeaponDef
## Comet Seed: a glowing ember seed. It is thrown UP, and a moment later comes down on the
## spot you aimed at (a red ring on the floor shows where) in a wide blast.
## Skills v0.6:
##   Rhythm  "Meteor Shower": every 8 hits (a blast hits every robot in it) the next comet comes
##           down as 5: the aimed one plus 4 around it, 0.15 s apart
##   Surge   "Starfall": every 25 kills, 20 s of +30% attack speed and comets fall after 0.3 s
##   Mastery "Shooting Star": +10% damage and area for good; Meteor Shower comes down as 7; every 30 s a comet
##           falls on the nearest robot within 30 m, no weapon needed (mastery_tick, event bar "Comet")
## Balance: damage 4.3 / cooldown 1.2 = 3.6 dps on one robot (BRIEF floor 3.5). The comets of a
## shower after the aimed one hit at 60% so one robot caught in all of them stays under 1.3x.

const FALL_DELAY := 0.6          # s from the throw until it lands
const STARFALL_DELAY := 0.3
const ARC_HEIGHT := 4.5          # m above the straight line at the top of the arc
const BLAST_RADIUS := 4.0
const SHAKE := 0.5
const RING_COLOR := Color("ff3a2a")
# Rhythm: Meteor Shower
const SHOWER_EVERY := 8          # hits
const SHOWER_RING := 2.5         # m from the aim point to the other comets
const SHOWER_GAP := 0.15         # s between comets
const SHOWER_EXTRA := 4
const SHOWER_EXTRA_MASTERED := 6
const CHILD_DAMAGE := 0.6
const SHOWER_COLOR := Color("a46bff")
# Surge: Starfall
const STARFALL_EVERY := 25       # kills
const STARFALL_SECS := 20.0
const STARFALL_MULTS := {"attack_speed": 1.3}
const STARFALL_COLOR := Color("ff7a3d")
# Mastery: Shooting Star
const STAR_MULTS := {"damage": 1.1, "area_size": 1.1}   # engine keys: _boom and the ring read area_size
const STAR_COLOR := Color("ffd34d")
const STRIKE_EVERY := 30.0       # s: a comet falls on the nearest robot, no weapon needed
const STRIKE_RANGE := 30.0       # m from the player


func _init() -> void:
	id = "comet"
	display_name = "Comet Seed"
	description = "An ember seed that is thrown skyward and crashes down on the spot you aimed at, a wide blast that shoves robots away."
	effects = ["Lands %.1f s after the throw on the aimed spot; a red ring marks it" % FALL_DELAY, "Blast %.0f m wide, strong knockback" % BLAST_RADIUS]
	unlock_level = 48
	category = "explosive"
	speed = 30.0
	gravity = 0.0                # the flight is scripted in on_tick
	damage = 4.3
	knockback = 9.0
	cooldown = 1.2
	lifetime = 2.0
	stick = false
	spin = 8.0
	spin_axis = Vector3(0, 0, 1)
	align_to_velocity = true
	hit_radius = 0.0
	color = Color("ff7a3d")
	trail_color = Color(1.0, 0.55, 0.2, 0.7)
	sound_throw = "whoosh_big"
	sound_hit = "explode"
	skill_name = "Meteor Shower + Starfall"
	skill_text = "Every 8 hits: the next comet comes down as 5. Every 25 kills: Starfall, 20 s of +30% attack speed and comets fall after 0.3 s."
	mastery_kills = 200
	mastery_name = "Shooting Star"
	mastery_text = "+10% damage and area, 7-comet showers; a comet falls on a robot every 30 s."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var ember := Color("ff7a3d")
	# the seed: a dark husk round a glowing core
	root.add_child(Mk.sphere(0.11, Color("5a3320"), Vector3.ZERO, 12, 0.0, 0.9))
	root.add_child(Mk.glowing(Mk.sphere(0.075, ember, Vector3(0, 0, -0.045), 10), ember, 2.4))
	root.add_child(Mk.torus(0.02, 0.07, Color("f2b33d"), Vector3(0, 0, 0.0), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	# a flame tail streaming back (+Z)
	root.add_child(Mk.glowing(Mk.cone(0.08, 0.34, ember, Vector3(0, 0, 0.26), Vector3(90, 0, 0), 8), ember, 1.8))
	root.add_child(Mk.glowing(Mk.cone(0.045, 0.3, Color("ffd34d"), Vector3(0, 0, 0.3), Vector3(90, 0, 0), 8), Color("ffd34d"), 2.2))
	return root


# ---------------------------------------------------------------- the fall

## Where the comet is at time s (0..1): along the line from the hand to the aim point, lifted by an arc.
static func path(start: Vector3, target: Vector3, s: float) -> Vector3:
	return start.lerp(target, s) + Vector3.UP * ARC_HEIGHT * 4.0 * s * (1.0 - s)


func aim_path(start: Vector3, target: Vector3, _spd: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 25:
		out.append(path(start, target, i / 24.0))
	return out


## Sends one comet up and over onto `target`, landing `delay` s after it leaves the hand.
func _arm(p: Projectile, target: Vector3, delay: float) -> void:
	p.data["target"] = target
	p.data["delay"] = delay
	p.data["start"] = p.origin
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	# the red ring on the floor under the aim point: one mesh, gone when the comet is
	var space := lvl.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(target + Vector3.UP * 0.6, target + Vector3.DOWN * 6.0, 1)
	var hit := space.intersect_ray(q)
	var floor_pos: Vector3 = hit.position if not hit.is_empty() else target
	var ring_r: float = BLAST_RADIUS * Skills.mult("area_size")
	var ring := Mk.torus(ring_r - 0.12, ring_r, RING_COLOR, floor_pos + Vector3.UP * 0.07, Vector3.ZERO, 2.0, 0.6)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lvl.add_child(ring)
	p.data["ring"] = ring
	p.tree_exiting.connect(func(): if is_instance_valid(ring): ring.queue_free())


func on_tick(p: Projectile, dt: float) -> void:
	if not p.data.has("target") or p.spent:
		return
	var delay: float = p.data["delay"]
	var tgt: Vector3 = p.data["target"]
	if p.age >= delay:
		# it should have struck something on the way down; if not, it lands on the aim point
		_boom(p, tgt if p.global_position.distance_to(tgt) < 3.0 else p.global_position)
		return
	var next: Vector3 = path(p.data["start"], tgt, p.age / delay)
	p.vel = (next - p.global_position) / maxf(dt, 0.001)


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot")
	if r != null and not r.is_projectile and not p.data.get("child", false):
		_crossed(1)
	_boom(p, h.pos)


func on_world_hit(p: Projectile, res: Dictionary) -> bool:
	_boom(p, Vector3(res.position) + Vector3(res.normal) * 0.2)
	return true


## One blast: every robot within BLAST_RADIUS takes damage with falloff and a shove; each one that
## was not already hit directly counts as a hit (and may start the next Meteor Shower).
func _boom(p: Projectile, at: Vector3) -> void:
	if p.data.get("boomed", false):
		return
	p.data["boomed"] = true
	var lvl: Level = Game.level
	if lvl != null and is_instance_valid(lvl):
		var rad: float = BLAST_RADIUS * Skills.mult("area_size")      # engine area keys, like Fx.explode
		var area_dmg: float = Skills.mult("area_damage")
		Fx.burst(at, STARFALL_COLOR, rad, 0.4)
		Fx.sparks(at, Color("ffb13b"), 22, 9.0)
		Audio.play("explode", at)
		Fx.shake(SHAKE)
		var added := 0
		for r in lvl.robots_near(at, rad):
			if not is_instance_valid(r) or r.dead or r in p.hit_robots:
				continue
			var dir: Vector3 = r.global_position + Vector3.UP - at
			var falloff: float = clampf(1.0 - dir.length() / (rad + 0.5), 0.3, 1.0)
			dir = dir.normalized() if dir.length() > 0.01 else Vector3.UP
			if not r.is_projectile:
				Skills.add(id, "hits")
				added += 1
			r.take_hit({"pos": r.global_position + Vector3.UP, "dir": dir, "normal": -dir,
				"damage": damage * p.damage_mult * area_dmg * falloff, "knockback": knockback * Skills.mult("knockback") * falloff,
				"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": p, "killed": false,
				"sharp": false, "weapon": id})
		for b in lvl.get_tree().get_nodes_in_group("breakables"):
			if b is Node3D and (b as Node3D).global_position.distance_to(at) < rad + 0.5 and b.has_method("shatter"):
				b.shatter(at, ((b as Node3D).global_position - at).normalized() * 8.0)
		if added > 0 and not p.data.get("child", false):   # shower comets never recharge the shower (no endless showers)
			_crossed(added)
	p.finish()


func on_expire(p: Projectile) -> void:
	var ring = p.data.get("ring", null)
	if ring != null and is_instance_valid(ring):
		ring.queue_free()


# ---------------------------------------------------------------- skill

## Meteor Shower is charged once the hit count crosses a multiple of 8 (a blast adds several at once).
func _crossed(added: int) -> void:
	var n := Skills.count(id, "hits")
	if floori(n / float(SHOWER_EVERY)) > floori((n - added) / float(SHOWER_EVERY)):
		Skills.put(id, "charged", 1)
		Audio.play("charge", Vector3.ZERO, -4.0)


## 1.0 while the next comet is a shower or Starfall runs, else the Surge: kills toward Starfall.
func skill_progress() -> float:
	if Skills.count(id, "charged") > 0 or Skills.has_buff("Starfall"):
		return 1.0
	return (Skills.count(id, "kills") % STARFALL_EVERY) / float(STARFALL_EVERY)


func on_any_kill(_r: Robot, by: String) -> void:
	if by != id:
		return
	if Skills.every(Skills.count(id, "kills"), STARFALL_EVERY):
		Skills.add_buff("Starfall", STARFALL_SECS, STARFALL_MULTS, STARFALL_COLOR)
		Audio.play("charge", Vector3.ZERO, -4.0)
		if Game.level != null and is_instance_valid(Game.level):
			Fx.burst(Game.level.player_eye() + Vector3.DOWN * 1.0, STARFALL_COLOR, 1.6, 0.4)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, STAR_MULTS, STAR_COLOR)


func on_skill_throw(t: Thrower, shots: Array, target: Vector3) -> void:
	if shots.is_empty():
		return
	var delay: float = STARFALL_DELAY if Skills.has_buff("Starfall") else FALL_DELAY
	var first: Projectile = shots[0]
	_arm(first, target, delay)
	if Skills.count(id, "charged") <= 0:
		return
	Skills.put(id, "charged", 0)
	_glow(first)
	Audio.play("charge", first.global_position, -4.0)
	var extra: int = SHOWER_EXTRA_MASTERED if Skills.has_mastery(id) else SHOWER_EXTRA
	for k in extra:
		var a: float = TAU * k / float(extra) + PI * 0.25
		var spot := target + Vector3(cos(a), 0.0, sin(a)) * SHOWER_RING
		t.get_tree().create_timer(SHOWER_GAP * (k + 1), false).timeout.connect(_launch_extra.bind(t, spot, delay))


## A later comet of the shower, from the hand, onto a spot beside the aim point.
func _launch_extra(t: Thrower, spot: Vector3, delay: float) -> void:
	if not is_instance_valid(t) or t.level == null or not is_instance_valid(t.level) or t.level.finished:
		return
	var p: Projectile = t.launch(self, t.hand.global_position, Vector3.UP * 5.0)
	p.data["child"] = true
	p.data["skill"] = true
	p.damage_mult *= CHILD_DAMAGE
	_arm(p, spot, delay)
	_glow(p)


## Runs every frame once mastered, whatever the loadout (real seconds): every 30 s one comet falls on the
## nearest robot within 30 m. The timer waits (the bar stays full) while no robot is in range. The comet is a
## skill child (full blast, the normal keys), so it never recharges Meteor Shower.
func mastery_tick(lvl: Level, dt: float) -> void:
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null or lvl.thrower == null or lvl.preview or lvl.finished:
		return
	var t: float = minf(float(lvl.get_meta("comet_t", 0.0)) + dt, STRIKE_EVERY)
	lvl.set_meta("comet_t", t)
	if t < STRIKE_EVERY:
		return
	var feet: Vector3 = lvl.player_feet()
	var best: Robot = null
	var best_d := STRIKE_RANGE + 1.0
	for r in lvl.robots_near(feet, STRIKE_RANGE):
		if not is_instance_valid(r) or r.dead or r.is_projectile:
			continue
		var d: float = r.global_position.distance_to(feet)
		if d <= STRIKE_RANGE and d < best_d:
			best = r
			best_d = d
	if best == null:
		return
	lvl.set_meta("comet_t", 0.0)
	var p: Projectile = lvl.thrower.launch(self, lvl.thrower.hand.global_position, Vector3.UP * 5.0)
	p.data["child"] = true
	p.data["skill"] = true
	_arm(p, best.global_position, FALL_DELAY)
	_glow(p, STAR_COLOR)
	Audio.play("whoosh_big", feet, -4.0)


## The Comet bar (Mastery): time since the last strike / 30 s; text = seconds left.
func event_bars() -> Array:
	var lvl: Level = Game.level
	if not Skills.has_mastery(id) or lvl == null or not is_instance_valid(lvl):
		return []
	var t: float = float(lvl.get_meta("comet_t", 0.0))
	return [{"name": "Comet", "icon": "*", "color": STAR_COLOR, "value": clampf(t / STRIKE_EVERY, 0.0, 1.0), "text": "%d s" % ceili(maxf(STRIKE_EVERY - t, 0.0))}]


func _glow(p: Projectile, color: Color = SHOWER_COLOR) -> void:
	var g := Mk.glow(color, 2.0)
	for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = g
