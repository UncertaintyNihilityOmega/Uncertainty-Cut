class_name Robot
extends Node3D
## Base robot enemy. One unit file in content/enemies/units/ = one subclass.
## Set stats in _init(); build the body in build() with part() and limb();
## override think() for a different movement/attack pattern.
## The robot's origin is at its feet; it faces -Z (toward the player when idle).
## On death every part() becomes a loose piece of physical scrap.

signal died(robot: Robot, how: String)

# --- stats (set in _init of the unit) ---
var id := ""
var display_name := ""
var description := ""
var min_level := 1
var threat := 1.0            # cost in a station's threat budget
var max_hp := 3.0
var speed := 1.5             # walking speed m/s
var mass := 1.0              # knockback is divided by this
var attack_range := 1.6      # metres from the player's feet to start an attack
var attack_windup := 0.9     # seconds of warning before a hit lands
var attack_cooldown := 1.6
var damage := 1              # hearts taken per hit
var flying := false          # ignores the floor; keeps hover_height above spawn
var hover_height := 0.0
var scale_factor := 1.0
var accent := Color("ff8a3d")  # eye / spark colour
var boss := false
var counts_as_kill := true   # false for spawned bullets/minions that should not count
var elite := false           # an Elite (Difficulty.make_elite): purple Z box
var dmg_mult := 1.0          # difficulty / Elite damage (against allies; the player always loses 1 heart a hit)

# allies (v0.8 ally engine, docs/PLAN.md Part 1 section 6). An ally is a Robot that fights for the player:
# it lives under Level.allies_root (not in level.robots()), the player's hits pass through it (its hit
# areas move to layer 16) and only robots can hurt it. Make one with Level.add_ally / Level.make_ally.
var ally := false
var ally_kind := "normal"    # normal (green X box) | immortal (pink) | special (gray: eggs, turrets, volcano)
var ally_mastery := false    # Mastery allies (paper dragon, unicorn…) never count toward the 12 and are never replaced
var aggro: Robot = null      # enemy: the ally that hit it last (it fights that ally); ally: the robot it fights
var lock_player := false     # enemy: always fights the player, whatever hit it
const ALLY_FOLLOW := 3.0     # an idle ally stops this close to the player
const ALLY_TELEPORT := 60.0  # farther than this from the player: back next to the player
const ALLY_SEEK := 30.0      # allies pick robots within this many metres of the player

# --- runtime (read by encounters, weapons and the HUD) ---
var hp := 3.0
var level: Level = null
var station: Station = null
var active := false
var dead := false
var vel := Vector3.ZERO      # knockback + fall velocity
var state := "idle"          # idle | walk | windup | stunned | fall
var age := 0.0
var parts: Array[MeshInstance3D] = []
var limbs := {}              # name -> Node3D pivot (animated by walk cycle)
var body_root: Node3D
var statuses := {}           # name -> {t: seconds left, ...}
var last_sharp := false      # was the last throwable that hit it sharp? decides cut vs burst on death
var last_hit_pos := Vector3.ZERO
var last_weapon_id := ""    # item that dealt the last hit (its bees and splashes count as it); for skills
var last_hit_dir := Vector3.FORWARD

var _attack_t := 0.0
var _walk_phase := 0.0
var _flash_t := 0.0
var _home_y := 0.0
var _on_ground := true
var _lod_dt := 0.0           # far robots: time saved up between their updates (see _physics_process)
var _anim_dt := 0.0
var _anim_n := 0
var _edge_n := 0
var _edge_turn := 0.0
var _edge_mult := 1.0        # 0 = no ground ahead in any direction tried (stand still)


func _ready() -> void:
	hp = max_hp
	attack_cooldown *= ATTACK_RATE
	body_root = Node3D.new()
	body_root.name = "Body"
	add_child(body_root)
	build()
	body_root.scale = Vector3.ONE * scale_factor
	_home_y = global_position.y if is_inside_tree() else position.y
	add_to_group("robots")


## Override: build the body from Mk helpers using part() and limb().
func build() -> void:
	part(Mk.box(Vector3(0.6, 0.9, 0.4), Color("d9d4c5"), Vector3(0, 0.9, 0)))


## Registers a mesh as a hittable piece of the robot. weakspot = double damage.
## armor > 1 divides damage taken on this part.
func part(mi: MeshInstance3D, parent: Node3D = null, weakspot := false, armor := 1.0) -> MeshInstance3D:
	var p: Node3D = parent if parent != null else body_root
	p.add_child(mi)
	mi.set_meta("part", true)
	parts.append(mi)
	var area := Area3D.new()
	area.collision_layer = 2
	area.collision_mask = 0
	area.monitoring = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	var aabb := mi.mesh.get_aabb() if mi.mesh else AABB(Vector3(-0.1, -0.1, -0.1), Vector3.ONE * 0.2)
	sh.size = (aabb.size * mi.scale.abs()).max(Vector3.ONE * 0.12)
	cs.shape = sh
	cs.position = aabb.get_center() * mi.scale
	area.add_child(cs)
	mi.add_child(area)
	area.set_meta("robot", self)
	area.set_meta("part", mi)
	area.set_meta("weakspot", weakspot)
	area.set_meta("armor", armor)
	return mi


## A pivot for an animated limb. Names leg_l, leg_r, arm_l, arm_r swing while walking.
func limb(limb_name: String, pivot_pos: Vector3, parent: Node3D = null) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = pivot_pos
	(parent if parent != null else body_root).add_child(pivot)
	limbs[limb_name] = pivot
	return pivot


func activate() -> void:
	active = true


func has_status(s: String) -> bool:
	return statuses.has(s)


## Adds or refreshes a status. Known: burn{dps}, poison{dps}, freeze, shock, root, slow{factor}.
## Enemy projectiles (seed bolts, ...) set this: no debuff ever changes them (user, v0.6 rules); they can
## still be cut down by attacks and blocked by shields. Hits on them do not count as weapon hits.
var is_projectile := false


func add_status(s: String, seconds: float, extra := {}) -> void:
	if dead:
		return
	if is_projectile and s in ["freeze", "slow", "shock", "root", "burn", "poison", "wet"]:
		return
	# a robot finished by a status (burn, poison…) or a fall after one counts for the weapon that
	# gave it (user 2026-11-30: every kill a weapon causes counts toward its Mastery)
	var wid := str(extra.get("weapon", Fx.source_weapon))
	if wid == "" and last_weapon_id == "":
		var w := Skills.held()
		wid = w.id if w != null else ""
	if wid != "":
		last_weapon_id = wid
	var cur: Dictionary = statuses.get(s, {"t": 0.0})
	cur["t"] = maxf(float(cur["t"]), seconds)
	cur.merge(extra, true)
	statuses[s] = cur
	_on_status_changed()


func speed_mult() -> float:
	if has_status("freeze") or has_status("shock") or has_status("root"):
		return 0.0
	var m := 1.0
	if has_status("slow"):
		m = float(statuses["slow"].get("factor", 0.5))
	if ally and level != null:
		m *= 1.0 + level.ally_bonus("move_speed")
	return m


## Entity LOD (run 6): robots far from the player think, animate and raycast only every
## 2nd (over 30 m) or 4th (over 60 m) physics frame, with the saved-up time, staggered by
## instance id so the work is spread over the frames. Bosses and projectiles always update.
const LOD_NEAR := 30.0
const LOD_FAR := 60.0


## Slow-mo runs physics at up to 240 ticks/s for smooth flight; robots still update only ~60 times
## per real second (every 4th tick at 240), which cut their cost 4x while the player throws.
## In front of the camera (a wide cone; robots right beside or behind the camera are not drawn).
func _in_view() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return true
	var to := global_position - cam.global_position
	return to.length_squared() < 9.0 or (-cam.global_basis.z).dot(to.normalized()) > 0.2


func _lod_every() -> int:
	var base := maxi(1, Engine.physics_ticks_per_second / 60)
	if boss or is_projectile or level == null or not is_inside_tree():
		return base
	var d2 := global_position.distance_squared_to(level.player_feet())
	if d2 > LOD_FAR * LOD_FAR:
		return base * 4
	if d2 > LOD_NEAR * LOD_NEAR:
		return base * 2
	return base


func _physics_process(frame_dt: float) -> void:
	if dead:
		return
	var every := _lod_every()
	_lod_dt += frame_dt
	if every > 1 and (Engine.get_physics_frames() + get_instance_id()) % every != 0:
		return
	var dt := minf(_lod_dt, 0.1 * Engine.time_scale + 0.0001)
	_lod_dt = 0.0
	age += dt
	_tick_statuses(dt)
	if dead:
		return
	# limbs (run 6 crowd profile: ~30 µs a robot): only for robots in front of the camera, and at
	# most every 2nd update; the saved-up time keeps the walk cycle speed right
	_anim_dt += dt
	_anim_n += 1
	if _anim_n % 2 == 0 or _flash_t > 0.0 or state == "windup":
		if _in_view():
			_animate(_anim_dt)
		_anim_dt = 0.0
	var move := Vector3.ZERO
	if active and level != null:
		move = ally_think(dt) if ally else think(dt)
	if flying:
		vel = vel.move_toward(Vector3.ZERO, 5.0 * dt)
		global_position += (_keep_over_island(move) + vel) * dt
		if has_status("freeze") or has_status("shock"):
			vel.y -= 12.0 * dt  # frozen flyers drop
	else:
		_ground_step(dt, move)
	if level != null and global_position.y < level.kill_y:
		if ally:
			ally_teleport()   # allies never fall to their death: back next to the player
		else:
			die(Vector3.ZERO, "fall", global_position)


## Override for custom AI. Return the wanted horizontal velocity (m/s).
## Default: walk to the foe (the player, or the ally that hit it last), wind up, hit.
## Custom AIs should aim at target_feet() and hit with strike() so allies work with them too.
func think(dt: float) -> Vector3:
	return _chase(foe(), target_feet(), dt)


## Walk to target, wind up, then hit f (null = the player).
func _chase(f: Robot, target: Vector3, dt: float) -> Vector3:
	var to := target - global_position
	to.y = 0.0
	var d := to.length()
	face(target, dt)
	if d > attack_range or absf(target.y - global_position.y) > reach_height():
		if _attack_t > 0.0:
			_attack_t = 0.0
		state = "walk"
		return to / maxf(d, 0.001) * speed * speed_mult()
	state = "windup"
	if speed_mult() > 0.0:
		_attack_t += dt
	telegraph(clampf(_attack_t / attack_windup, 0.0, 1.0))
	if _attack_t >= attack_windup:
		_attack_t = -attack_cooldown / (1.0 + (level.ally_bonus("attack_speed") if ally else 0.0))
		if f != null:
			hit_foe(f)
		else:
			attack_player()
	return Vector3.ZERO


## ---------------------------------------------------------------- allies (v0.8)

## Who this robot fights. Enemy: the ally that hit it last (null = the player). Ally: a robot near the player,
## a different one from the other allies when it can (Level.pick_ally_target); null = nothing to fight.
func foe() -> Robot:
	if ally:
		if aggro == null or not is_instance_valid(aggro) or aggro.dead or aggro.ally \
				or aggro.global_position.distance_to(level.player_feet()) > ALLY_SEEK * 1.5:
			aggro = level.pick_ally_target(self) if level else null
		return aggro
	if lock_player or aggro == null or not is_instance_valid(aggro) or aggro.dead or not aggro.ally:
		return null
	return aggro


## Where this robot is heading: its foe's feet, else the player's feet.
func target_feet() -> Vector3:
	var f := foe()
	if f != null:
		return f.global_position
	return level.player_feet()


## Hits the foe if it is a robot (an ally or, for allies, an enemy), else the player. For custom attacks.
func strike() -> void:
	var f := foe()
	if f != null:
		hit_foe(f)
	else:
		attack_player()


## A melee hit on another robot: damage x dmg_mult hp (allies: kills count for the weapon in hand).
func hit_foe(f: Robot) -> void:
	if f == null or not is_instance_valid(f) or f.dead:
		return
	var to := f.global_position - global_position
	if absf(to.y) <= reach_height() + f.reach_height() and Vector2(to.x, to.z).length() <= attack_range + 0.9 + 0.5 * f.scale_factor:
		var h := {"damage": float(damage) * dmg_mult * (1.0 + (level.ally_bonus("damage") if ally else 0.0)),
			"dir": to.normalized(), "knockback": 2.0,
			"pos": f.global_position + Vector3.UP * 0.8 * f.scale_factor, "robot": f, "from_robot": self,
			"sharp": false, "weakspot": false, "armor": 1.0, "part": null}
		if ally:
			var held: WeaponDef = Skills.held()
			h["weapon"] = held.id if held != null else ""
		f.take_hit(h)
	Audio.play("robot_attack", global_position)


## Default ally AI: fight its foe like an enemy fights the player; with none, follow the player and stop
## ALLY_FOLLOW m away; too far away: back next to the player. Override for flying or special allies.
func ally_think(dt: float) -> Vector3:
	var feet := level.player_feet()
	if global_position.distance_to(feet) > ALLY_TELEPORT:
		ally_teleport()
		return Vector3.ZERO
	var f := foe()
	if f != null:
		return _chase(f, f.global_position, dt)
	_attack_t = 0.0
	var to := feet - global_position
	to.y = 0.0
	var d := to.length()
	if d <= ALLY_FOLLOW:
		state = "idle"
		return Vector3.ZERO
	face(feet, dt)
	state = "walk"
	return to / d * speed * speed_mult() * (1.8 if d > 10.0 else 1.0)


## Puts the ally on the ground 2-3 m beside the player (flyers at their hover height).
func ally_teleport() -> void:
	if level == null:
		return
	var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(2.0, 3.0)
	global_position = level.player_feet() + side + Vector3.UP * (hover_height if flying else 0.3)
	vel = Vector3.ZERO
	Fx.sparks(global_position + Vector3.UP * 0.8, Color("8ef0a0"), 10, 3.0)


## Turns this robot into an ally (called by Level.add_ally / make_ally).
func become_ally(kind := "normal", mastery := false) -> void:
	ally = true
	ally_kind = kind
	ally_mastery = mastery
	aggro = null
	station = null
	counts_as_kill = false
	active = true
	_attack_t = 0.0
	for mi in parts:
		if is_instance_valid(mi):
			for c in mi.get_children():
				if c is Area3D:
					(c as Area3D).collision_layer = 16   # out of the player's sweeps (mask 1|2|8)


func attack_player() -> void:
	# on foot the player can step back out of reach during the wind-up
	if level and _player_in_reach(0.9):
		level.hurt_player(damage, self)
	Audio.play("robot_attack", global_position)


## Height rule (user 2026-12-02): a robot never hits a player standing well above or below it.
const REACH_UP := 1.5
const ATTACK_RATE := 0.5     # user 2026-12-02: robots attack twice as fast (cooldowns halved; warnings kept)


func reach_height() -> float:
	return REACH_UP * maxf(1.0, scale_factor)


func _player_in_reach(margin: float) -> bool:
	var to := level.player_feet() - global_position
	if absf(to.y) > reach_height():
		return false
	to.y = 0.0
	return to.length() <= attack_range + margin


## Visual warning before an attack. progress 0..1.
func telegraph(progress: float) -> void:
	if progress > 0.0 and fmod(age, 0.2) < 0.1:
		set_overlay(Mk.glow(Color(1, 0.25, 0.15, 0.35 * progress), 1.0))
	elif _flash_t <= 0.0:
		set_overlay(_status_overlay())


func face(target: Vector3, dt: float, turn_speed := 6.0) -> void:
	var to := target - global_position
	to.y = 0.0
	if to.length() < 0.01:
		return
	var want := atan2(-to.x, -to.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(turn_speed * dt, 0.0, 1.0))


func _ground_step(dt: float, move: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 0.9
	var to := global_position + Vector3.DOWN * 0.35
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and vel.y <= 0.5:
		move = _route_bridges(space, move)
		move = _avoid_edge(space, move)
		_on_ground = true
		global_position.y = hit.position.y
		vel.y = 0.0
		vel.x = move_toward(vel.x, 0.0, 9.0 * dt)
		vel.z = move_toward(vel.z, 0.0, 9.0 * dt)
	else:
		_on_ground = false
		state = "fall"
		vel.y -= 18.0 * dt
		move *= 0.2
	global_position += (move + vel) * dt


## Robots never walk off an edge on their own: probe the ground a step ahead; if
## there is none within 5 m below (a crate top or a ledge may be stepped off; the void may not), try sliding left or right of the
## wanted direction, else stand still. Knockback (vel) is not limited, so ring-outs
## still work.
func _avoid_edge(space: PhysicsDirectSpaceState3D, move: Vector3) -> Vector3:
	var spd := Vector3(move.x, 0.0, move.z).length()
	if spd < 0.01:
		return move
	var dir := Vector3(move.x, 0.0, move.z) / spd
	# the probes run every 3rd update (a robot walks under 0.2 m in between, the probe reaches
	# 0.8 m ahead); the turn found is reused in between (run 6 crowd cost)
	_edge_n += 1
	if _edge_n % 3 != 0:
		return dir.rotated(Vector3.UP, _edge_turn) * spd * _edge_mult
	var reach := 0.45 * scale_factor + 0.35
	for turn in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var d := dir.rotated(Vector3.UP, turn)
		if _ground_at(space, global_position + d * reach):
			_edge_turn = turn
			_edge_mult = 1.0 if turn == 0.0 else 0.7
			return d * spd * _edge_mult
	_edge_turn = 0.0
	_edge_mult = 0.0
	return Vector3.ZERO


## Bridges (v0.5, user: robots fell walking to a bridge from a platform corner). On a
## bridge deck a robot walks along the deck. On a platform, a robot about to walk off
## the edge toward a bridge that leads its way first walks to the bridge mouth (1.5 m in
## front of the bridge, on the platform), then onto the deck.
const MOUTH := 1.5

func _route_bridges(space: PhysicsDirectSpaceState3D, move: Vector3) -> Vector3:
	var spd := Vector2(move.x, move.z).length()
	if spd < 0.01 or level == null or level.gen == null or level.gen.bridges.is_empty():
		return move
	var dir := Vector3(move.x, 0.0, move.z) / spd
	var pos := global_position
	var best: Dictionary = {}
	var best_score := -INF
	for br in level.gen.bridges:
		var a: Vector3 = br.a
		var b: Vector3 = br.b
		var span := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var length := span.length()
		if length < 0.1:
			continue
		var axis := span / length
		var rel := Vector3(pos.x - a.x, 0.0, pos.z - a.z)
		var along := rel.dot(axis)
		var side := rel.dot(axis.cross(Vector3.UP))
		var half: float = br.width * 0.5
		# on the deck: follow it, nudged back to the middle
		if along > -0.2 and along < length + 0.2 and absf(side) < half + 0.3 and absf(pos.y - lerpf(a.y, b.y, clampf(along / length, 0.0, 1.0))) < 1.0:
			var s := 1.0 if dir.dot(axis) >= 0.0 else -1.0
			var steer := axis * s - axis.cross(Vector3.UP) * clampf(side / half, -1.0, 1.0) * 0.5
			return steer.normalized() * spd
		# a bridge end on this robot's level that leads the way it wants to go
		for e in 2:
			var end: Vector3 = a if e == 0 else b
			var out := axis if e == 0 else -axis        # from this end across the bridge
			if absf(end.y - pos.y) > 0.5 or out.dot(dir) < 0.2:   # bridge ends are flush with platform tops
				continue
			var d := Vector2(end.x - pos.x, end.z - pos.z).length()
			if d > 16.0:
				continue
			var score := out.dot(dir) * 2.0 - d * 0.1
			if score > best_score:
				best_score = score
				best = {"end": end, "out": out}
	if best.is_empty():
		return move
	# only when the straight way runs out of level ground a step ahead
	var ahead := pos + dir * (0.45 * scale_factor + 0.6)
	if _ground_within(space, ahead, 1.0):
		return move
	var end: Vector3 = best.end
	var out: Vector3 = best.out
	var mouth := end - out * MOUTH
	var to_mouth := Vector3(mouth.x - pos.x, 0.0, mouth.z - pos.z)
	var rel_end := Vector3(pos.x - end.x, 0.0, pos.z - end.z)
	var lined_up := absf(rel_end.dot(out.cross(Vector3.UP))) < 0.8 and rel_end.dot(out) > -MOUTH - 0.6
	if lined_up or to_mouth.length() < 0.4:
		return out * spd
	return to_mouth.normalized() * spd


## Ground no more than depth below a point's height (level ground, not a ledge).
func _ground_within(space: PhysicsDirectSpaceState3D, at: Vector3, depth: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * depth, 1)
	return not space.intersect_ray(q).is_empty()


func _ground_at(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 5.0, 1)
	return not space.intersect_ray(q).is_empty()


## Flying robots steer only inside their island (with a 2 m margin); a move that
## would carry them further out is cut to its sideways part. Dives move the robot
## directly and are not limited.
func _keep_over_island(move: Vector3) -> Vector3:
	if station == null or not is_instance_valid(station):
		return move
	var basis_inv := Basis(Vector3.UP, -station.yaw)
	var local := basis_inv * (global_position - station.center)
	var lm := basis_inv * move
	var hx := station.size.x * 0.5 + 2.0
	var hz := station.size.z * 0.5 + 2.0
	if local.x > hx and lm.x > 0.0 or local.x < -hx and lm.x < 0.0:
		lm.x = -absf(lm.x) * signf(local.x) * 0.5
	if local.z > hz and lm.z > 0.0 or local.z < -hz and lm.z < 0.0:
		lm.z = -absf(lm.z) * signf(local.z) * 0.5
	return Basis(Vector3.UP, station.yaw) * lm


func _animate(dt: float) -> void:
	var moving := state == "walk"
	_walk_phase += dt * (speed * 4.5 if moving else 0.0)
	var swing := sin(_walk_phase) * (0.6 if moving else 0.0)
	if limbs.has("leg_l"):
		limbs["leg_l"].rotation.x = lerp(limbs["leg_l"].rotation.x, swing, 0.3)
	if limbs.has("leg_r"):
		limbs["leg_r"].rotation.x = lerp(limbs["leg_r"].rotation.x, -swing, 0.3)
	var arm_target := -1.3 if state == "windup" else -swing * 0.7
	if limbs.has("arm_l"):
		limbs["arm_l"].rotation.x = lerp(limbs["arm_l"].rotation.x, arm_target, 0.25)
	if limbs.has("arm_r"):
		limbs["arm_r"].rotation.x = lerp(limbs["arm_r"].rotation.x, (arm_target if state == "windup" else swing * 0.7), 0.25)
	body_root.position.y = absf(sin(_walk_phase)) * 0.05 if moving else 0.0
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0:
			set_overlay(_status_overlay())


## Applies a hit from a projectile or explosion. See WeaponDef.on_hit for h.
func take_hit(h: Dictionary) -> void:
	if dead:
		return
	var src = h.get("from_robot", null)
	if ally and src == null:
		return   # the player can never hurt allies (rule 6): only robots can
	if ally and (ally_kind == "immortal" or randf() < level.ally_bonus("miss_physical")):
		if ally_kind != "immortal":
			Fx.popup(global_position + Vector3.UP * 1.6 * scale_factor, "MISS", Color("c8f0ff"), 32)
		return
	if not ally:
		# robots fight the last one who hit them (rule 6): an ally, or the player again
		aggro = src as Robot if src != null and is_instance_valid(src) and (src as Robot).ally else null
	_remember_hit(h)
	var dmg: float = float(h.get("damage", 1.0))
	if h.get("weakspot", false):
		dmg *= 2.0
	dmg /= float(h.get("armor", 1.0))
	if has_status("freeze"):
		dmg *= 1.5
	dmg = modify_damage(dmg, h)
	hp -= dmg
	h["dealt"] = dmg
	var dir: Vector3 = h.get("dir", Vector3.FORWARD)
	var kb: float = 0.0 if is_projectile else float(h.get("knockback", 0.0)) / mass   # enemy bolts are never pushed
	vel += Vector3(dir.x, 0, dir.z).normalized() * kb + Vector3.UP * kb * 0.25
	_flash_t = 0.07
	set_overlay(Mk.glow(Color(1, 1, 1, 0.55), 1.5))
	var pos: Vector3 = h.get("pos", global_position + Vector3.UP)
	Fx.sparks(pos, accent, 8 if dmg < 3.0 else 14)
	Audio.play("hit_metal", pos, -2.0)
	if h.get("weakspot", false):
		Fx.popup(pos + Vector3.UP * 0.3, "CRIT!", Color("ffd34d"))
	on_hit(h)
	if hp <= 0.0:
		h["killed"] = true
		die(dir * float(h.get("knockback", 3.0)), "kill", pos)


## Keeps what the death will look like: the last throwable's edge, where and which
## way it struck. h.sharp (explosions set false) wins over the projectile's item.
func _remember_hit(h: Dictionary) -> void:
	var pj = h.get("projectile", null)
	if h.has("sharp"):
		last_sharp = bool(h["sharp"])
	elif pj != null and is_instance_valid(pj) and pj is Projectile and (pj as Projectile).def != null:
		last_sharp = (pj as Projectile).def.is_sharp()
	var wid: String = str(h.get("weapon", ""))
	if wid == "" and pj != null and is_instance_valid(pj) and pj is Projectile:
		wid = (pj as Projectile).owner_id
	if wid == "":
		wid = Fx.source_weapon
	if wid != "":
		last_weapon_id = wid
	last_hit_pos = h.get("pos", global_position + Vector3.UP)
	var d: Vector3 = h.get("dir", Vector3.FORWARD)
	if d.length() > 0.01:
		last_hit_dir = d.normalized()


## Knocks one part off a living robot as loose physical Scrap (shields, armour plates):
## its hit areas go, it leaves `parts`, and it flies off along impulse (m/s, + a little up).
func break_off(mi: MeshInstance3D, impulse: Vector3) -> Scrap:
	if not is_instance_valid(mi) or mi.mesh == null:
		return null
	for c in mi.get_children():
		if c is Area3D:
			c.queue_free()
	var xf := mi.global_transform
	var size := (mi.mesh.get_aabb().size * xf.basis.get_scale()).max(Vector3.ONE * 0.08)
	var rb := Scrap.new()
	rb.collision_layer = 4
	rb.collision_mask = 1 | 4
	rb.mass = clampf(size.x * size.y * size.z * 30.0, 0.3, 6.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	rb.add_child(cs)
	var holder: Node3D = level.scrap_root if level else get_parent()
	holder.add_child(rb)
	rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * mi.mesh.get_aabb().get_center())
	mi.reparent(rb, true)
	rb.apply_central_impulse((impulse + Vector3.UP * 3.0) * rb.mass)
	rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	parts.erase(mi)
	return rb


## Override to change damage (shields, armour states). Return the final damage.
func modify_damage(dmg: float, _h: Dictionary) -> float:
	return dmg


## Override for reactions to being hit (after damage).
func on_hit(_h: Dictionary) -> void:
	pass


## Override for a death effect (explosions...). Called before the body breaks.
func on_death(_how: String) -> void:
	pass


func die(impulse: Vector3, how: String, at: Vector3) -> void:
	if dead:
		return
	dead = true
	active = false
	on_death(how)
	died.emit(self, how)
	# sharp items cut the robot apart along the last hit; blunt ones (and falls) burst it.
	# Damage over time (burn, poison) finishes it the way the last throwable would have.
	if how != "fall" and last_sharp:
		Fx.cut(self, impulse, last_hit_pos if how != "kill" else at, last_hit_dir)
	else:
		Fx.shatter(self, impulse, at)
	queue_free()


func set_overlay(m: Material) -> void:
	for p in parts:
		if is_instance_valid(p):
			p.material_overlay = m


func _status_overlay() -> Material:
	if has_status("freeze"):
		return Mk.glow(Color(0.55, 0.85, 1.0, 0.45), 1.2)
	if has_status("root"):
		return Mk.glow(Color(0.4, 0.9, 0.3, 0.3), 1.0)
	if has_status("burn"):
		return Mk.glow(Color(1.0, 0.45, 0.1, 0.25 + 0.15 * sin(age * 20.0)), 1.2)
	if has_status("poison"):
		return Mk.glow(Color(0.55, 0.95, 0.2, 0.22 + 0.12 * sin(age * 9.0)), 1.1)
	if has_status("shock"):
		return Mk.glow(Color(0.75, 0.6, 1.0, 0.4), 1.5)
	return null


func _on_status_changed() -> void:
	if _flash_t <= 0.0:
		set_overlay(_status_overlay())


func _tick_statuses(dt: float) -> void:
	if statuses.is_empty():
		return
	var ended := []
	for s in statuses:
		var st: Dictionary = statuses[s]
		st["t"] = float(st["t"]) - dt
		if s == "burn" or s == "poison":
			st["acc"] = float(st.get("acc", 0.0)) + dt
			if float(st["acc"]) >= 0.5:
				st["acc"] = 0.0
				hp -= float(st.get("dps", 1.0)) * 0.5 * (Skills.mult("poison_damage") if s == "poison" else 1.0)
				Fx.sparks(global_position + Vector3.UP * 1.0, Color("ff7a1a") if s == "burn" else Color("9be23a"), 3, 2.0)
				if hp <= 0.0:
					die(Vector3.UP * 2.0, s, global_position + Vector3.UP)
					return
		if float(st["t"]) <= 0.0:
			ended.append(s)
	for s in ended:
		statuses.erase(s)
	if not ended.is_empty() or statuses.has("burn") or statuses.has("poison"):
		_on_status_changed()
