extends ElementDef
## Echo: a seashell that remembers. Every robot hit comes back as a pale pink ghost hit
## a moment later, for half of the damage, on the same robot if it is still standing.

const ECHO_DELAY := 0.4     # seconds until the ghost hit lands
const ECHO_SHARE := 0.5     # of the damage of the hit that was echoed


func _init() -> void:
	id = "echo"
	display_name = "Echo Infusion"
	description = "A seashell that remembers every blow. Each hit comes back a moment later as a ghost hit on the same robot."
	effects = ["Ghost hit: %.1f s after a hit, the same robot takes %d%% of that damage again" % [ECHO_DELAY, int(ECHO_SHARE * 100)], "Extra pieces (bees, darts, splits) do not echo"]
	unlock_level = 31
	color = Color("ff8ad8")
	damage_mult = 0.9
	cooldown_mult = 1.1


func decorate(visual: Node3D) -> void:
	visual.add_child(Mk.glowing(Mk.torus(0.13, 0.16, color, Vector3.ZERO, Vector3(90, 0, 0)), Color(1.0, 0.54, 0.85, 0.55), 2.2))
	visual.add_child(Mk.glowing(Mk.sphere(0.2, color), Color(1.0, 0.54, 0.85, 0.22), 1.2))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot", null)
	if r == null or not is_instance_valid(r) or r.dead or r.is_projectile:
		return
	if p != null and p.data.get("child", false):
		return
	var dmg: float = float(h.get("damage", 0.0)) * ECHO_SHARE
	if dmg <= 0.0:
		return
	var tree: SceneTree = r.get_tree()
	if tree == null:
		return
	var dir: Vector3 = h.get("dir", Vector3.FORWARD)
	var weapon: String = str(h.get("weapon", ""))
	var armor: float = float(h.get("armor", 1.0))
	tree.create_timer(ECHO_DELAY).timeout.connect(_ghost.bind(r, dmg, dir, weapon, armor))


## The ghost hit: no knockback, no weak spot, not sharp; it does not echo again.
func _ghost(who: Variant, dmg: float, dir: Vector3, weapon: String, armor: float) -> void:
	if not is_instance_valid(who):
		return
	var r: Robot = who
	if r.dead or not r.is_inside_tree():
		return
	var at: Vector3 = r.global_position + Vector3.UP * (1.0 * r.scale_factor)
	Fx.burst(at, color, 0.9, 0.25)
	r.take_hit({"pos": at, "dir": dir, "normal": -dir, "damage": dmg, "knockback": 0.0, "weakspot": false,
		"armor": armor, "part": null, "robot": r, "projectile": null, "weapon": weapon, "sharp": false, "killed": false})


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 5, 3.0)
