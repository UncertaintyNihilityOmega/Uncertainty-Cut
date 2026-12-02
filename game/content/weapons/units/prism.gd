extends WeaponDef
## Prism Shard: a cut-glass sword on a brass hilt (v0.6: it is swung, not thrown). Every
## robot a swing cuts shoots three coloured beams at robots near it, and while it sits in
## any slot it gives the player one shield heart.
## Skills v0.6:
##   Rhythm  "Glint": every 10 hits a broken shield heart comes back at once
##   Surge   "Rainbow Edge" (the user's design): after 6 kills the next swing has 3x area and 2x damage
##   Mastery "Spectrum": +15% miss chance and a permanent shield heart (no weapon needed), and Rainbow Edge needs only 4 kills

const BEAM_TARGETS := 3
const BEAM_RANGE := 9.0       # metres from the robot that was cut
const BEAM_DAMAGE := 0.7      # per beam, scaled by the swing's damage multiplier
const BEAM_SECONDS := 0.15
const BEAM_COLORS := [Color("ff5a5a"), Color("6dff7a"), Color("5aa8ff")]
# skill: Rainbow Edge
const CHARGE_NEEDED := 6
const MASTERY_NEEDED := 4     # kills for Rainbow Edge once mastered
const RAINBOW_SCALE := 1.73   # reach and arc x1.73 = 3x the area
const RAINBOW_DAMAGE := 2.0
# rhythm: Glint
const GLINT_EVERY := 10       # hits
const GLINT_COLOR := Color("9be8ff")
# mastery: Spectrum
# shield_bonus 1: the heart stays without the sword in a slot (the slotted sword adds its own on top)
const SPECTRUM_MULTS := {"miss_physical": 0.15, "miss_projectile": 0.15, "shield_bonus": 1}
const SPECTRUM_COLOR := Color("b48cff")
const RAINBOW_COLORS := [Color("ff5a5a"), Color("ffb13b"), Color("ffe94d"), Color("6dff7a"), Color("5aa8ff"), Color("b48cff")]


func _init() -> void:
	id = "prism"
	display_name = "Prism Shard"
	description = "A cut-glass sword on a brass hilt. Every robot it cuts shoots three beams at its neighbours, and carrying it grants a shield heart."
	effects = ["Refract: each robot cut splits into %d beams to the nearest other robots within %d m" % [BEAM_TARGETS, int(BEAM_RANGE)], "Each beam deals %.1f damage instantly and never misses" % BEAM_DAMAGE]
	unlock_level = 27
	category = "blade"
	sharp = 1                   # cut glass
	melee = true
	reach = 2.4                 # sword reach
	arc_deg = 120.0             # v0.6 swipe rule
	swing_time = 0.22
	slot_shield = 1             # one shield heart while it is in any of the 3 slots
	shield_regen = 60.0
	speed = 48.0                # unused by a sword
	gravity = 1.0
	damage = 3.0                # melee dps 7.1 = 1.23x kunai; the beams only add in a crowd
	knockback = 5.0
	cooldown = 0.42
	stick = false
	spin = 0.0
	align_to_velocity = true
	hit_radius = 0.0
	color = Color("9be8ff")
	trail_color = Color(0.7, 0.95, 1.0, 0.6)
	sound_throw = "whoosh_big"
	sound_hit = "crystal"
	skill_name = "Glint + Rainbow Edge"
	skill_text = "Every 10 hits: a broken shield heart returns at once. After 6 kills: the next swing is Rainbow Edge, three times the area and double damage."
	mastery_kills = 200
	mastery_name = "Spectrum"
	mastery_text = "+15% miss chance and +1 shield heart for good; Rainbow Edge after 4 kills."


# ---------------------------------------------------------------- skill

## Kills needed for Rainbow Edge: 6, or 4 once Spectrum is mastered.
func _needed() -> int:
	return MASTERY_NEEDED if Skills.has_mastery(id) else CHARGE_NEEDED


## The purple ring (the Surge): scrapped robots toward Rainbow Edge (full = the next swing is the rainbow one).
func skill_progress() -> float:
	_ensure_look()
	return minf(1.0, Skills.count(id, "charge") / float(_needed()))


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, SPECTRUM_MULTS, SPECTRUM_COLOR)


## Robots scrapped by this sword (or its beams) charge the edge, up to 6.
func on_any_kill(_r: Robot, by: String) -> void:
	if by != id:
		return
	var n: int = Skills.count(id, "charge")
	if n >= _needed():
		return
	Skills.put(id, "charge", n + 1)
	if n + 1 >= _needed():
		Audio.play("charge", Vector3.ZERO, -4.0)
		_ensure_look()


## Thrower.swing() asks for the shape once per swing, before any robot is hit: a full charge
## is spent here (so robots scrapped by the rainbow swing count toward the next charge).
func swing_shape() -> Dictionary:
	if Skills.count(id, "charge") >= _needed():
		Skills.put(id, "charge", 0)
		Skills.put(id, "rainbow", 1)
		return {"reach": reach * RAINBOW_SCALE, "arc_deg": arc_deg * RAINBOW_SCALE, "damage_mult": RAINBOW_DAMAGE}
	return {"reach": reach, "arc_deg": arc_deg, "damage_mult": 1.0}


## After the swing: the beams from every robot it cut, and the rainbow flourish.
func on_swing(t: Thrower, hits: Array) -> void:
	var rainbow: bool = Skills.count(id, "rainbow") > 0
	if rainbow:
		Skills.put(id, "rainbow", 0)
		_remove_look()
		_ensure_look()      # kills of this very swing may have charged it again
		var eye: Vector3 = Game.level.player_eye()
		var fwd: Vector3 = t.facing()
		for k in RAINBOW_COLORS.size():
			var a: float = lerpf(0.75, -0.75, k / 5.0)
			Fx.sparks(eye + fwd.rotated(Vector3.UP, a) * reach * RAINBOW_SCALE * 0.8 + Vector3.DOWN * 0.3, RAINBOW_COLORS[k], 8, 4.0)
		Audio.play("charge", eye, -4.0)
	var struck: Array = []
	var added := 0            # hits this swing (enemy bolts never count)
	for h in hits:
		struck.append(h.robot)
		if is_instance_valid(h.robot) and not h.robot.is_projectile:
			added += 1
	# Glint: a swing can add several hits at once, so test the crossing of a multiple of 10
	var n_hits: int = Skills.count(id, "hits")
	if added > 0 and floori(n_hits / float(GLINT_EVERY)) > floori((n_hits - added) / float(GLINT_EVERY)):
		_glint(t)
	for h in hits:
		_beams(h, struck)


## Glint: a broken shield heart comes back at once (nothing happens with the shield full).
func _glint(t: Thrower) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.shield >= lvl.shield_max:
		return
	lvl.shield += 1
	lvl.shield_t = shield_regen
	var at: Vector3 = lvl.player_eye() + t.facing() * 0.6
	Fx.popup(at, "+shield", GLINT_COLOR)
	Fx.sparks(at, GLINT_COLOR, 10, 3.0)
	Audio.play("crystal", at, -2.0)


## Three beams from one cut robot to the nearest robots this swing did not already hit.
func _beams(h: Dictionary, struck: Array) -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl):
		return
	var from: Vector3 = h.pos
	var found: Array = []
	for r in lvl.robots_near(from, BEAM_RANGE):
		if r in struck or not is_instance_valid(r) or r.dead or r.is_projectile:
			continue
		found.append([r.global_position.distance_to(from), r])
	if found.is_empty():
		return
	found.sort_custom(func(a, b): return a[0] < b[0])
	var mult: float = float(h.damage) / damage
	Audio.play("crystal", from, -2.0)
	for i in mini(BEAM_TARGETS, found.size()):
		var r: Robot = found[i][1]
		if not is_instance_valid(r) or r.dead:
			continue
		var col: Color = BEAM_COLORS[i % BEAM_COLORS.size()]
		var to: Vector3 = r.global_position + Vector3.UP * (1.0 * r.scale_factor)
		var dir: Vector3 = (to - from).normalized()
		r.take_hit({"pos": to, "dir": dir, "normal": -dir, "damage": BEAM_DAMAGE * mult, "knockback": 0.0,
			"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": null, "killed": false, "sharp": true, "weapon": id})
		_draw_beam(lvl, from, to, col)
		Fx.sparks(to, col, 4, 3.0)


# ---------------------------------------------------------------- rainbow look in the hand

## While charged and held, the blade in the hand cycles through the rainbow.
func _ensure_look() -> void:
	if Skills.count(id, "charge") < _needed():
		return
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.thrower == null or lvl.thrower.weapon() != self:
		return
	var hand: Node3D = lvl.thrower._hand_mesh
	if hand == null or not is_instance_valid(hand) or hand.get_node_or_null("RainbowLook") != null:
		return
	var look := RainbowLook.new()
	look.name = "RainbowLook"
	hand.add_child(look)
	look.apply(hand)


func _remove_look() -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.thrower == null:
		return
	var hand: Node3D = lvl.thrower._hand_mesh
	if hand == null or not is_instance_valid(hand):
		return
	var look: Node = hand.get_node_or_null("RainbowLook")
	if look != null:
		(look as RainbowLook).clear(hand)
		look.queue_free()


## A glow overlay whose hue turns every frame; lives under the hand model and goes with it.
class RainbowLook extends Node:
	var mat := StandardMaterial3D.new()
	var t := 0.0

	func _init() -> void:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 1.5

	func apply(hand: Node) -> void:
		for mi in hand.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = mat

	func clear(hand: Node) -> void:
		for mi in hand.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = null

	func _process(dt: float) -> void:
		t += dt
		var c := Color.from_hsv(fmod(t * 0.9, 1.0), 0.75, 1.0)
		mat.albedo_color = Color(c.r, c.g, c.b, 0.45)
		mat.emission = c


func build_mesh() -> Node3D:
	var root := Node3D.new()
	var glass := Color(0.6, 0.93, 1.0, 0.6)
	var brass := Color("f2b33d")
	# the blade: a three-sided glass bar along -Z with a pointed glass tip
	root.add_child(Mk.cyl(0.055, 0.5, glass, Vector3(0, 0, -0.32), Vector3(90, 0, 0), -1.0, 3, 0.8, 0.1, 0.1))
	root.add_child(Mk.cone(0.055, 0.14, Color(0.75, 0.97, 1.0, 0.8), Vector3(0, 0, -0.64), Vector3(-90, 0, 0), 3))
	# a rainbow glint down the middle of the glass
	root.add_child(Mk.glowing(Mk.box(Vector3(0.016, 0.016, 0.46), Color("ffd0f0"), Vector3(0, 0, -0.32)), Color(1.0, 0.85, 0.95, 0.8), 2.5))
	# brass crossguard, grip wrapped in reed, brass pommel
	root.add_child(Mk.box(Vector3(0.24, 0.035, 0.05), brass, Vector3(0, 0, -0.04), Vector3.ZERO, 0.0, 0.3, 0.8))
	root.add_child(Mk.cyl(0.022, 0.18, Color("5b7a4a"), Vector3(0, 0, 0.07), Vector3(90, 0, 0), -1.0, 8))
	root.add_child(Mk.sphere(0.035, brass, Vector3(0, 0, 0.18), 8, 0.0, 0.3, 0.8))
	return root


## A thin glowing bar stretched between two points; it frees itself after a blink.
func _draw_beam(lvl: Level, a: Vector3, b: Vector3, col: Color) -> void:
	var seg_len: float = a.distance_to(b)
	if seg_len < 0.05:
		return
	var beam := Mk.glowing(Mk.box(Vector3(0.05, 0.05, seg_len), col), Color(col.r, col.g, col.b, 0.9), 3.5)
	lvl.add_child(beam)
	var fwd: Vector3 = (b - a).normalized()
	var up := Vector3.UP if absf(fwd.y) < 0.98 else Vector3.RIGHT
	beam.global_transform = Transform3D(Basis.looking_at(fwd, up), a.lerp(b, 0.5))
	var tw := lvl.create_tween()
	tw.tween_interval(BEAM_SECONDS)
	tw.tween_callback(beam.queue_free)
