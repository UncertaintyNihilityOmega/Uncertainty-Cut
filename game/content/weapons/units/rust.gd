extends ElementDef
## Rust: a throw that eats metal. A hit corrodes the robot for a few seconds: armour and shield
## plates give way three times as fast, and a corroded robot takes a fifth more from every hit.

const RUST_SECONDS := 4.0
const ARMOR_MULT := 3.0       # a hit on armour counts this many times (the extra hits land on the same plate)
const BONUS := 0.2            # extra damage on a corroded robot, a fraction of the hit
const FLECK_EVERY := 0.5      # seconds between rust flecks on a corroded robot


func _init() -> void:
	id = "rust"
	display_name = "Rust Infusion"
	description = "Orange flakes that eat metal. Hits corrode robots so armour and shields crumble fast and every blow bites deeper."
	effects = ["Corrode: armour and shield plates break %dx faster for %d s" % [int(ARMOR_MULT), int(RUST_SECONDS)], "Corroded robots take +%d%% from every hit" % int(BONUS * 100.0), "Extra pieces (bees, darts, splits) do not corrode"]
	unlock_level = 52
	color = Color("b86a3c")
	damage_mult = 0.95


func decorate(visual: Node3D) -> void:
	visual.add_child(Mk.glowing(Mk.sphere(0.1, color), Color(0.72, 0.42, 0.24, 0.5), 1.8))
	visual.add_child(Mk.glowing(Mk.torus(0.14, 0.17, Color("e08a3c"), Vector3.ZERO, Vector3(90, 0, 0)), Color(0.88, 0.54, 0.24, 0.4), 1.5))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot", null)
	if r == null or not is_instance_valid(r) or r.dead or r.is_projectile:
		return
	if p != null and p.data.get("child", false):
		return
	var was_rusty: bool = r.has_meta("rust_until") and float(r.get_meta("rust_until")) > r.age
	r.set_meta("rust_until", r.age + RUST_SECONDS)
	var at: Vector3 = h.get("pos", r.global_position + Vector3.UP)
	Fx.sparks(at, color, 5, 2.0)
	_flecks(r)
	var wid: String = p.owner_id if p != null else str(h.get("weapon", ""))
	var dir: Vector3 = h.get("dir", Vector3.FORWARD)
	var armor: float = float(h.get("armor", 1.0))
	# armour and shields: the same hit again, twice, on the same plate (a shield bot counts each one)
	if armor > 1.0:
		for i in int(ARMOR_MULT) - 1:
			if r.dead:
				return
			r.take_hit({"pos": at, "dir": dir, "normal": h.get("normal", Vector3.UP),
				"damage": float(h.get("damage", 1.0)), "knockback": 0.0, "weakspot": false,
				"armor": armor, "part": h.get("part", null), "robot": r,
				"projectile": null, "killed": false, "sharp": false, "weapon": wid})
		Audio.play("hit_metal", at, -6.0)
	# a robot that was already corroded takes a fifth more
	if was_rusty and not r.dead:
		var extra: float = float(h.get("dealt", 0.0)) * BONUS
		if extra > 0.0:
			r.take_hit({"pos": at, "dir": dir, "normal": h.get("normal", Vector3.UP),
				"damage": extra, "knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null,
				"robot": r, "projectile": null, "killed": false, "sharp": false, "weapon": wid})


## Rust flecks on the corroded robot, one spark burst per FLECK_EVERY, until it clears (no node kept).
func _flecks(r: Robot) -> void:
	if r.has_meta("rust_fleck_until") and float(r.get_meta("rust_fleck_until")) > r.age:
		return
	r.set_meta("rust_fleck_until", r.age + RUST_SECONDS)
	var tw: Tween = r.create_tween()
	for i in int(RUST_SECONDS / FLECK_EVERY):
		tw.tween_interval(FLECK_EVERY)
		tw.tween_callback(_fleck_once.bind(r))


func _fleck_once(r: Robot) -> void:
	if is_instance_valid(r) and not r.dead and r.has_meta("rust_until") and float(r.get_meta("rust_until")) > r.age:
		Fx.sparks(r.global_position + Vector3.UP * (1.1 * r.scale_factor), color, 3, 1.0)


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 6, 3.0)
