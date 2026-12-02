extends WeaponDef
## Solar Spear: a sun-bronze spear that is HELD, not thrown. A click DASHES toward your aim (user design,
## no swing any more) and the spear pricks every robot in front of you while you move, harder the faster
## you go: damage x your speed (standing 0.25x, walking 1x, sprinting 1.5x, dashing ~2.8x). Its amber
## tip glows brighter the faster you go.
## Skills v0.6:
##   Rhythm  "Flare": every 25 hits the next dash leaves a 6 m trail of sunfire for 4 s
##   Surge   "Solar Wind": every 40 kills, 20 s of +30% move speed and double reach
##   Mastery "Corona": a ghost spear of light rides in front of you, always (held or not); its kills count
##           for the weapon in your hand. Also 2x dash distance, 2x dash speed and +1 shield for good.
## Balance (BRIEF dps rule vs the kunai 5.8): the spear hurts only by contact. A dash through a scout every
## cooldown (0.45 s) lands ONE prick of 2.4 x 2.8 x 35% = 2.4 (the dash passes the robot in 0.1 s, the
## 0.35 s gap blocks a second one) = 5.3 dps (0.9x); sprinting past a robot 3.6 dps, walking 2.4 dps.
## Contact needs real movement (3 m/s or more), so standing next to a robot never double-dips.

const REACH := 3.0
const SPEED_MIN := 0.25          # damage factor floor (standing)
const SPEED_MAX := 3.0           # damage factor ceiling
const HARD_FACTOR := 1.4         # from here (a sprint) a contact prick knocks robots back harder
const BASE_KNOCKBACK := 1.0
const HARD_KNOCKBACK := 4.0
const CONTACT_GAP := 0.35        # s between contact hits on the same robot
const CONTACT_SHARE := 0.35      # a contact hit is this share of damage x factor
const CONTACT_MIN_SPEED := 3.0   # m/s needed for contact hits
const CONTACT_EVERY := 0.1       # s between robot look-ups (every frame while a dash runs: it is only 0.2 s)
const GHOST_FRONT := 1.2         # m: the ghost spear's centre in front of the player
const GHOST_LEN := 2.0           # m: how far the ghost reaches
const AMBER := Color("ffb13b")
# Rhythm: Flare
const FLARE_EVERY := 25          # hits
const TRAIL_SEGMENTS := 6        # 1 m each
const TRAIL_LIFE := 4.0
const TRAIL_SHARE := 0.2         # of damage, every 0.5 s = 40% per second
const TRAIL_GAP := 0.5
const TRAIL_RANGE := 1.0         # m from a segment
# Surge: Solar Wind
const WIND_EVERY := 40           # kills
const WIND_SECS := 20.0
const WIND_MULTS := {"move_speed": 1.3, "weapon_size": 2.0}   # engine key: the contact reach doubles (_wind)
const WIND_COLOR := Color("ffd34d")
# Mastery: Corona
const CORONA_COLOR := Color("ffb13b")
const CORONA_MULTS := {"shield_bonus": 1}   # engine sum key: +1 shield heart, no weapon needed (the 2x dash reads has_mastery)


func _init() -> void:
	id = "solar_spear"
	display_name = "Solar Spear"
	description = "Held, not thrown: click to dash. A sun-bronze spear that pricks every robot you run into, harder the faster you go."
	effects = ["Click: dash toward your aim (no swing)", "Running into robots pricks them: x%.2f standing, x1 walking, more sprinting and dashing (up to x%.0f)" % [SPEED_MIN, SPEED_MAX], "A fast prick knocks robots back harder"]
	unlock_level = 50
	category = "blade"
	sharp = 1
	melee = true
	reach = REACH
	arc_deg = 30.0
	swing_time = 0.25
	speed = 40.0                 # unused by a melee item
	gravity = 0.0
	damage = 2.4
	knockback = BASE_KNOCKBACK
	cooldown = 0.45
	stick = false
	color = Color("c8913a")
	trail_color = Color(1.0, 0.78, 0.3, 0.7)
	sound_throw = "whoosh_big"
	sound_hit = "hit_metal"
	skill_name = "Flare + Solar Wind"
	skill_text = "Every 25 hits: your next dash leaves a 6 m trail of sunfire. Every 40 kills: Solar Wind, +30% move speed and double reach for 20 s."
	mastery_kills = 200
	mastery_name = "Corona"
	mastery_text = "A ghost spear rides ahead (its kills count for your weapon); dash 2x; +1 shield."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var bronze := Color("c8913a")
	var gold := Color("f2b33d")
	# long bronze shaft, grip behind the hand
	root.add_child(Mk.cyl(0.024, 1.4, bronze, Vector3(0, 0, -0.2), Vector3(90, 0, 0), -1.0, 8, 0.0, 0.35, 0.7))
	# the leaf-shaped sun-amber tip, glowing (its overlay shows the speed)
	var tip := Mk.glowing(Mk.cone(0.065, 0.36, AMBER, Vector3(0, 0, -1.07), Vector3(-90, 0, 0), 6), AMBER, 1.6)
	tip.name = "Tip"
	root.add_child(tip)
	# brass collar under the tip, two gold rings, a butt cap
	root.add_child(Mk.cyl(0.04, 0.07, Color("d9952a"), Vector3(0, 0, -0.9), Vector3(90, 0, 0), -1.0, 8, 0.0, 0.3, 0.8))
	root.add_child(Mk.torus(0.016, 0.042, gold, Vector3(0, 0, -0.55), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	root.add_child(Mk.torus(0.016, 0.042, gold, Vector3(0, 0, 0.05), Vector3(90, 0, 0), 0.0, 0.3, 0.8))
	root.add_child(Mk.sphere(0.034, gold, Vector3(0, 0, 0.51), 8, 0.0, 0.3, 0.8))
	return root


# ---------------------------------------------------------------- speed damage

## Horizontal speed of the player in m/s (a running dash counts at the dash speed).
static func player_speed(lvl: Level) -> float:
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null:
		return 0.0
	var v := Vector2(lvl.player.velocity.x, lvl.player.velocity.z).length()
	if lvl.player.is_dashing():     # a dash counts at its own speed even when a wall or a robot slows the body
		var ds = lvl.player.get("_dash_speed")
		if ds != null:
			v = maxf(v, float(ds))
	return v


## The damage factor: horizontal speed / walking speed, from x0.25 (standing) to x3 (dashing, flying).
static func speed_factor(lvl: Level) -> float:
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null:
		return 1.0
	return clampf(player_speed(lvl) / PlayerBody.WALK, SPEED_MIN, SPEED_MAX)


## Contact reach follows the weapon_size key like the swing (Solar Wind = weapon_size 2.0).
func _wind() -> float:
	return Skills.mult("weapon_size")


## The click: DASH toward the aim point on the floor plane instead of swinging (the Thrower sets the
## cooldown). Mastered, the dash is 2x as far and 2x as fast. Counts as an attack ("throws").
func on_attack(t: Thrower, target: Vector3) -> bool:
	var lvl: Level = t.level
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null:
		return false
	var dir: Vector3 = target - lvl.player.global_position
	dir.y = 0.0
	if dir.length() < 0.5:
		dir = t.facing()
	var m := 2.0 if Skills.has_mastery(id) else 1.0
	lvl.player.dash(dir.normalized(), m, m)
	Skills.add(id, "throws")
	lvl.stats.throws += 1
	Game.note("throws")
	Audio.play(sound_throw, lvl.player.global_position, -2.0)
	Fx.sparks(lvl.player_eye() + dir.normalized() * 1.2 + Vector3.DOWN * 0.3, AMBER, 6, 3.0)
	return true


# ---------------------------------------------------------------- held: contact hits, glow, dash

func on_held(t: Thrower, dt: float) -> void:
	var lvl: Level = t.level
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null:
		return
	_glow_tip(t)
	# Flare: the next dash (rising edge) lays the sunfire trail
	var dashing: bool = lvl.player.is_dashing()
	var was: bool = bool(lvl.get_meta("spear_dashing", false))
	lvl.set_meta("spear_dashing", dashing)
	if dashing and not was and Skills.count(id, "flare") > 0:
		Skills.put(id, "flare", 0)
		_lay_trail(lvl, t)
	# contact hits while running, looked up every 0.1 s; every frame during a dash (it lasts 0.2 s and a
	# 34 m/s mastered dash crosses the spear's reach in under 0.1 s); a dash pricks along its own line
	var fwd: Vector3 = t.facing()
	if dashing:
		var dd = lvl.player.get("_dash_dir")
		if dd != null and (dd as Vector3).length() > 0.1:
			fwd = (dd as Vector3).normalized()
	var left: float = float(lvl.get_meta("spear_scan", 0.0)) - dt
	if left <= 0.0 or dashing:
		left = CONTACT_EVERY
		_after_hits(_contact(lvl, fwd, REACH * _wind(), false))
	lvl.set_meta("spear_scan", left)


## The tip glows with the speed factor; the overlay changes only when the factor moved by more than 0.2.
func _glow_tip(t: Thrower) -> void:
	var hand: Node3D = t._hand_mesh
	if hand == null or not is_instance_valid(hand):
		return
	var f := speed_factor(t.level)
	if absf(f - float(hand.get_meta("spear_glow", -9.0))) <= 0.2:
		return
	hand.set_meta("spear_glow", f)
	var tip := hand.get_node_or_null("Tip") as MeshInstance3D
	if tip != null:
		tip.material_overlay = Mk.glow(Color(AMBER.r, AMBER.g, AMBER.b, 0.6), snappedf(f, 0.25))


## Pricks every robot in front of the player (the held cone, or the ghost's short bar), each at most
## every 0.35 s, for damage x speed factor x 35%. Needs real movement. Returns the hits it added.
func _contact(lvl: Level, fwd: Vector3, reach_m: float, ghost: bool) -> int:
	if player_speed(lvl) < CONTACT_MIN_SPEED:
		return 0
	var eye: Vector3 = lvl.player_eye()
	var f := speed_factor(lvl)
	var dmg_mult := Skills.mult("damage")
	# the item that gets the kill: the ghost's kills count for the weapon in your hand (PLAN Part 1 section 5)
	var by := id
	if ghost:
		var held: WeaponDef = Skills.held()
		if held != null:
			by = held.id
	var half_tan := tan(deg_to_rad(arc_deg * 0.5))
	var added := 0
	for r in lvl.robots_near(eye, reach_m + 1.0):
		if not is_instance_valid(r) or r.dead:
			continue
		if r.age < float(r.get_meta("spear_ready", -1.0)):
			continue
		var c: Vector3 = Projectile.chest(r)
		var flat := Vector3(c.x - eye.x, 0.0, c.z - eye.z)
		var along: float = flat.dot(fwd)
		var side: float = absf(flat.x * fwd.z - flat.z * fwd.x)
		var margin := 0.45 * r.scale_factor
		if ghost:
			if along < 0.2 or along > GHOST_LEN + margin or side > 0.35 + margin:
				continue
		else:
			if along < 0.2 or along > reach_m + margin or side > half_tan * along + margin:
				continue
		if absf(c.y - (eye.y - 0.4)) > 1.5 * r.scale_factor:
			continue
		r.set_meta("spear_ready", r.age + CONTACT_GAP)
		if not r.is_projectile:
			Skills.add(id, "hits")
			added += 1
		r.take_hit({"pos": c, "dir": fwd, "normal": -fwd, "damage": damage * f * CONTACT_SHARE * dmg_mult,
			"knockback": (HARD_KNOCKBACK if f >= HARD_FACTOR else BASE_KNOCKBACK) * Skills.mult("knockback"), "weakspot": false, "armor": 1.0, "part": null, "robot": r,
			"projectile": null, "killed": false, "sharp": true, "weapon": by})
		Fx.sparks(c, AMBER, 4, 3.0)
	return added


## Hits that came from outside the engine's swing count (contact hits) or after it: the Flare crossing.
func _after_hits(added: int) -> void:
	if added <= 0:
		return
	var n := Skills.count(id, "hits")
	if floori(n / float(FLARE_EVERY)) > floori((n - added) / float(FLARE_EVERY)):
		Skills.put(id, "flare", 1)
		Audio.play("charge", Vector3.ZERO, -4.0)


# ---------------------------------------------------------------- skill

## 1.0 while the next dash is a Flare or Solar Wind runs, else the Surge: kills toward Solar Wind.
func skill_progress() -> float:
	if Skills.count(id, "flare") > 0 or Skills.has_buff("Solar Wind"):
		return 1.0
	return (Skills.count(id, "kills") % WIND_EVERY) / float(WIND_EVERY)


func on_any_kill(_r: Robot, by: String) -> void:
	if by != id:
		return
	if Skills.every(Skills.count(id, "kills"), WIND_EVERY):
		Skills.add_buff("Solar Wind", WIND_SECS, WIND_MULTS, WIND_COLOR)
		Audio.play("charge", Vector3.ZERO, -4.0)
		if Game.level != null and is_instance_valid(Game.level):
			Fx.burst(Game.level.player_eye() + Vector3.DOWN * 1.0, WIND_COLOR, 1.6, 0.4)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, CORONA_MULTS, CORONA_COLOR)


# ---------------------------------------------------------------- Flare: the sunfire trail

## Lays 6 one-metre segments of sunfire along the dash, from where the player stands.
func _lay_trail(lvl: Level, t: Thrower) -> void:
	var dir: Vector3 = t.facing()
	var dd = lvl.player.get("_dash_dir")
	if dd != null and (dd as Vector3).length() > 0.1:
		dir = (dd as Vector3).normalized()
	var start: Vector3 = lvl.player.global_position
	var trail := SunTrail.new()
	trail.name = "SunTrail"
	trail.weapon_id = id
	trail.life = TRAIL_LIFE * Skills.mult("splash_duration")
	trail.tick_damage = damage * TRAIL_SHARE
	trail.gap = TRAIL_GAP
	trail.range_m = TRAIL_RANGE
	lvl.add_child(trail)
	var space := lvl.get_world_3d().direct_space_state
	for k in TRAIL_SEGMENTS:
		var at: Vector3 = start + dir * (0.5 + k)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 3.0, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue        # over a gap: no fire there
		trail.add_segment(hit.position, dir)
	trail.centre = start + dir * (TRAIL_SEGMENTS * 0.5)
	Audio.play("sizzle", start, -4.0)
	Fx.sparks(start, AMBER, 10, 4.0)


## One node, up to 6 flat glowing segments. Hurts robots standing within 1 m of a segment (0.2 x
## damage every 0.5 s, never stacking across segments), then burns out.
class SunTrail extends Node3D:
	var weapon_id := ""
	var life := 4.0
	var tick_damage := 0.48
	var gap := 0.5
	var range_m := 1.0
	var centre := Vector3.ZERO
	var segs: Array = []        # {"pos": Vector3, "node": Node3D}
	var _t := 0.0
	var _scan := 0.0

	func add_segment(pos: Vector3, dir: Vector3) -> void:
		var amber := Color("ffb13b")
		var mi := Mk.glowing(Mk.box(Vector3(1.3, 0.05, 1.0), amber), Color(1.0, 0.62, 0.2, 0.75), 2.2)
		add_child(mi)
		mi.global_position = pos + Vector3.UP * 0.06
		mi.rotation.y = atan2(-dir.x, -dir.z)
		segs.append({"pos": pos, "node": mi})

	func _process(dt: float) -> void:
		_t += dt
		if _t >= life:
			queue_free()
			return
		if _t > life - 0.5:
			var k := clampf((life - _t) / 0.5, 0.05, 1.0)
			for s in segs:
				(s["node"] as Node3D).scale = Vector3(1.0, k, 1.0)
		_scan -= dt
		if _scan > 0.0:
			return
		_scan = 0.1
		var lvl: Level = Game.level
		if lvl == null or not is_instance_valid(lvl):
			return
		for r in lvl.robots_near(centre, TRAIL_REACH):
			if not is_instance_valid(r) or r.dead or r.age < float(r.get_meta("spear_trail_ready", -1.0)):
				continue
			for s in segs:
				var off: Vector3 = r.global_position - (s["pos"] as Vector3)
				if Vector2(off.x, off.z).length() > range_m * maxf(1.0, r.scale_factor) or absf(off.y) > 1.2:
					continue
				r.set_meta("spear_trail_ready", r.age + gap)
				var d := Vector3.UP
				r.take_hit({"pos": r.global_position + Vector3.UP * 0.4, "dir": d, "normal": d, "damage": tick_damage,
					"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r,
					"projectile": null, "killed": false, "sharp": false, "weapon": weapon_id})
				Fx.sparks(r.global_position + Vector3.UP * 0.3, Color("ffb13b"), 3, 2.0)
				break

	const TRAIL_REACH := 5.0


# ---------------------------------------------------------------- Corona: the ghost spear

## Runs every frame once mastered, whatever the loadout: ONE ghost spear of light rides in front
## of the player at chest height and pricks robots like the held spear does.
func mastery_tick(lvl: Level, dt: float) -> void:
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null or lvl.thrower == null or lvl.preview or lvl.finished:
		return
	var g: Ghost = lvl.get_node_or_null("SpearGhost") as Ghost
	if g == null:
		g = Ghost.new()
		g.name = "SpearGhost"
		lvl.add_child(g)
		g.build()
	var fwd: Vector3 = lvl.thrower.facing()
	g.global_position = lvl.player.global_position + Vector3.UP * 1.1 + fwd * GHOST_FRONT
	g.rotation.y = atan2(-fwd.x, -fwd.z)
	g.visible = true
	g.scan -= dt
	if g.scan <= 0.0:
		g.scan = CONTACT_EVERY
		_after_hits(_contact(lvl, fwd, GHOST_LEN, true))


## The ghost spear: three translucent glowing parts. It hides itself when the Mastery is off.
class Ghost extends Node3D:
	var scan := 0.0

	func build() -> void:
		var gold := Color(1.0, 0.78, 0.3, 0.45)
		add_child(Mk.glowing(Mk.box(Vector3(0.05, 0.05, 1.5), Color("ffd34d")), gold, 1.6))
		add_child(Mk.glowing(Mk.cone(0.08, 0.4, Color("ffb13b"), Vector3(0, 0, -0.95), Vector3(-90, 0, 0), 6), Color(1.0, 0.7, 0.25, 0.5), 2.0))
		add_child(Mk.glowing(Mk.torus(0.02, 0.07, Color("ffd34d"), Vector3(0, 0, 0.1), Vector3(90, 0, 0)), gold, 1.6))

	func _process(_dt: float) -> void:
		if not Skills.has_mastery("solar_spear"):
			visible = false
