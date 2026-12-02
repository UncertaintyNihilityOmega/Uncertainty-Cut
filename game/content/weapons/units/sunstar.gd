extends WeaponDef
## Sun Star: a four-pointed brass-and-reed throwing star. The fastest thrower
## in the pack; it slices through one robot and sticks in the next.
## Skill "Star Storm": every 30th throw opens 2 s of double-speed throwing, and the
## purple stars of the storm slice through three robots.
## (REVIEW P5-P8: 3 s gave 1.36x the normal rate over a cycle; 2 s gives 1.28x, under 1.3x.)

const STORM_EVERY := 30
const STORM_MS := 2000
const STORM_PIERCE := 3
const SKILL_GLOW := Color("a46bff")
const HALO_EVERY := 60           # hits
const HALO_SECS := 20.0
const HALO_COLOR := Color("ffb13b")
const MASTERY_STORM_MS := 3000   # Sunlit: the storm lasts 3 s


func _init() -> void:
	id = "sunstar"
	display_name = "Sun Star"
	description = "The fastest throw in the pack: a four-pointed brass star that whirrs out every 0.17 seconds and slices clean through one robot to hit the next."
	unlock_level = 2
	category = "disc"
	speed = 46.0
	gravity = 1.5
	damage = 1.0
	knockback = 2.5
	cooldown = 0.17
	stick = true
	pierce = 1
	spin = 22.0
	spin_axis = Vector3.UP
	align_to_velocity = true
	hit_radius = 0.12
	color = Color("f2b33d")
	trail_color = Color(1.0, 0.82, 0.4, 0.6)
	sound_throw = "whirr"
	skill_name = "Star Storm + Halo"
	skill_text = "Every 30 attacks: 2 s storm, double throw speed, stars cut 3 robots. Every 60 hits: 20 s of Halo, a sun aura hurts robots near you."
	mastery_kills = 200
	mastery_name = "Sunlit"
	mastery_text = "+10% attack speed, Storm 3 s, Halo for good and 1.5x bigger."


func build_mesh() -> Node3D:
	var root := Node3D.new()
	# four flat brass points around the hub, each with a reed inlay; the star lies in the XZ plane
	for k in 4:
		var pivot := Node3D.new()
		pivot.rotation_degrees = Vector3(0, k * 90.0, 0)
		pivot.add_child(Mk.prism(Vector3(0.09, 0.15, 0.018), color, Vector3(0, 0, -0.105), Vector3(-90, 0, 0), 0.0, 0.3, 0.8))
		pivot.add_child(Mk.box(Vector3(0.014, 0.012, 0.08), Color("5b7a4a"), Vector3(0, 0.01, -0.1), Vector3.ZERO, 0.0, 0.7, 0.0))
		root.add_child(pivot)
	# brass hub ring around a sun-amber centre
	root.add_child(Mk.torus(0.032, 0.066, Color("d9952a"), Vector3.ZERO, Vector3.ZERO, 0.0, 0.3, 0.85))
	var core := Mk.sphere(0.045, Color("ffb13b"), Vector3.ZERO, 12, 1.8)
	core.scale = Vector3(1.0, 0.5, 1.0)
	root.add_child(core)
	return root


func on_hit(_p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot")
	if r == null or r.is_projectile:
		return   # hits on enemy bolts never count
	Fx.sparks(h.pos, color, 5, 3.5)
	# Surge "Halo": every 60 hits (a piercing star counts one hit per robot)
	if Skills.every(Skills.count(id, "hits"), HALO_EVERY) and not Skills.has_mastery(id):   # mastered: the Halo is permanent
		Skills.add_buff("Halo", HALO_SECS, {"aura_damage": 0.5, "aura_radius": 3.0, "aura_every": 1.0}, HALO_COLOR)
		Audio.play("charge", h.pos, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"attack_speed": 1.1}, HALO_COLOR)
	Skills.remove_buff("Halo")   # the permanent ring (mastery_tick) takes over


# ---------------------------------------------------------------- Sunlit: the permanent Halo
## After the Mastery the Halo needs no weapon and no 60 hits: mastery_tick keeps one reusable ring under
## the player that hurts every robot within 4.5 m once a second (radius x area_size, damage x area_damage).
## Kills by the aura count for the weapon in your hand (PLAN Part 1 section 5; the Sunstar when none).
func mastery_tick(lvl: Level, dt: float) -> void:
	if lvl == null or lvl.player == null or lvl.shots_root == null:
		return
	var halo: SunHalo = lvl.shots_root.get_node_or_null("SunHalo") as SunHalo
	if halo == null:
		halo = SunHalo.new()
		halo.name = "SunHalo"
		halo.setup(id, HALO_COLOR)
		lvl.shots_root.add_child(halo)
	halo.step(lvl, dt)


class SunHalo extends Node3D:
	const EVERY := 1.0            # s between pulses (real time)
	const DAMAGE := 0.5
	const RADIUS := 4.5           # m (the Halo's 3 m x 1.5)
	var wid := ""
	var tint := Color.WHITE
	var ring: MeshInstance3D
	var _t := 0.0
	var _idle := 0.0

	func setup(weapon_id: String, color: Color) -> void:
		wid = weapon_id
		tint = color
		ring = Mk.torus(0.97, 1.0, color, Vector3.ZERO, Vector3.ZERO, 1.5)
		add_child(ring)
		visible = false

	func step(lvl: Level, dt: float) -> void:
		_idle = 0.0
		var rad := RADIUS * Skills.mult("area_size")
		global_position = lvl.player_feet() + Vector3.UP * 0.08
		ring.scale = Vector3(rad, 1.0, rad)
		visible = true
		_t += dt
		if _t < EVERY:
			return
		_t -= EVERY
		Fx.burst(global_position + Vector3.UP * 0.3, tint, rad, 0.3)
		var at := lvl.player.global_position
		var dmg := DAMAGE * Skills.mult("area_damage")
		var held: WeaponDef = Skills.held()
		var by: String = held.id if held != null else wid
		for r in lvl.robots_near(at, rad):
			if not is_instance_valid(r) or r.dead or r.global_position.distance_to(at) > rad:
				continue
			r.take_hit({"pos": r.global_position + Vector3.UP, "dir": (r.global_position - at).normalized(),
				"normal": Vector3.UP, "damage": dmg, "knockback": 0.0, "weakspot": false, "armor": 1.0,
				"part": null, "robot": r, "projectile": null, "killed": false, "sharp": false, "weapon": by})

	## No mastery_tick for a moment (Mastery off, level over): the ring hides itself.
	func _process(dt: float) -> void:
		_idle += dt
		if _idle > 0.25:
			visible = false



func _storm_ms() -> int:
	return MASTERY_STORM_MS if Skills.has_mastery(id) else STORM_MS


# ---------------------------------------------------------------- skill

func _storm_on() -> bool:
	var until: int = Skills.count(id, "storm_until")
	var now := Time.get_ticks_msec()
	return until > now and until <= now + MASTERY_STORM_MS  # a stale value from an older session does not count


## Purple ring (BRIEF "Ring"): the Surge (hits toward Halo); full while the storm runs and when the
## next star opens it (the Rhythm charges the next attack).
func skill_progress() -> float:
	if _storm_on() or Skills.count(id, "throws") % STORM_EVERY == STORM_EVERY - 1:
		return 1.0
	return (Skills.count(id, "hits") % HALO_EVERY) / float(HALO_EVERY)


## The 30th star opens the storm. While it runs every star pierces 3 robots and the
## next cooldown is halved; the storm's own throws do not count toward the next storm
## (else firing non-stop would keep it on for ever).
func on_skill_throw(t: Thrower, shots: Array, _target: Vector3) -> void:
	if not _storm_on():
		if not Skills.every(Skills.count(id, "throws"), STORM_EVERY):
			return
		Skills.put(id, "storm_until", Time.get_ticks_msec() + _storm_ms())
		Audio.play("charge", t.hand.global_position, -4.0)
	Skills.put(id, "throws", 0)
	var now_s: float = TimeCtl.real_now()
	t._next_ok = now_s + maxf(t._next_ok - now_s, 0.0) * 0.5   # half of the real cooldown (infusion and buffs kept)
	for p in shots:
		p.pierce_left = STORM_PIERCE
		p.data["storm"] = true
		for mi in p.visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = Mk.glow(SKILL_GLOW, 2.0)
