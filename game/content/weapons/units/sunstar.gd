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
	mastery_text = "+10% attack speed for good; Star Storm lasts 3 s."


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
	if Skills.every(Skills.count(id, "hits"), HALO_EVERY):
		Skills.add_buff("Halo", HALO_SECS, {"aura_damage": 0.5, "aura_radius": 3.0, "aura_every": 1.0}, HALO_COLOR)
		Audio.play("charge", h.pos, -4.0)


func on_mastery() -> void:
	Skills.add_mastery_buff(mastery_name, {"attack_speed": 1.1}, HALO_COLOR)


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
