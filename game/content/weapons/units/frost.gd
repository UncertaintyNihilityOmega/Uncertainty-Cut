extends ElementDef
## Frost: a sliver of glacier. A hit freezes the robot solid for a moment, and
## frozen robots take extra damage. Hit a frozen robot a third time and the ice
## shatters in a burst that bites for extra.

const FREEZE_SECONDS := 1.6
const BOSS_FREEZE_SECONDS := 0.8   # big machines thaw faster
const SHATTER_HITS := 3
const SHATTER_DAMAGE := 1.2         # x1.5 on the frozen robot; cycle with the kunai stays near 1.1x
const THAW_SECONDS := 1.0           # after a shatter the robot cannot be frozen again for this long


func _init() -> void:
	id = "frost"
	display_name = "Frost Infusion"
	description = "A sliver of glacier. Hits freeze robots solid, and a third hit on a frozen robot shatters the ice for extra damage."
	effects = ["Freeze: robots stop for %.1f s (bosses %.1f s) and take x1.5 damage while frozen" % [FREEZE_SECONDS, BOSS_FREEZE_SECONDS], "Shatter: hit %d on a frozen robot breaks the ice for %.1f extra damage" % [SHATTER_HITS, SHATTER_DAMAGE]]
	unlock_level = 17
	color = Color("9be8ff")
	damage_mult = 0.85
	speed_mult = 0.95


func decorate(visual: Node3D) -> void:
	# a crystal made of two crossed glowing prisms, inside a faint cyan halo
	visual.add_child(Mk.glowing(Mk.prism(Vector3(0.1, 0.24, 0.1), color, Vector3.ZERO, Vector3(-90, 0, 0)), Color(0.6, 0.92, 1.0, 0.7), 2.5))
	visual.add_child(Mk.glowing(Mk.prism(Vector3(0.1, 0.18, 0.1), color, Vector3.ZERO, Vector3(-90, 0, 90)), Color(0.6, 0.92, 1.0, 0.7), 2.5))
	visual.add_child(Mk.glowing(Mk.sphere(0.13, color), Color(0.6, 0.92, 1.0, 0.25), 1.2))


func on_hit(_p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.robot
	if not is_instance_valid(r) or r.dead:
		return
	# hits are counted on the robot itself; the count restarts once it has thawed.
	# (take_hit has already run, so a robot frozen before this hit still has the status.)
	# just shattered: the robot stands free for THAW_SECONDS, or fast throwers would lock it forever
	if r.age < float(r.get_meta("frost_free_until", -1.0)):
		return
	var was_frozen: bool = r.has_status("freeze")
	var n: int = (int(r.get_meta("frost_hits", 0)) + 1) if was_frozen else 1
	r.set_meta("frost_hits", n)
	r.add_status("freeze", BOSS_FREEZE_SECONDS if r.boss else FREEZE_SECONDS)
	Fx.burst(h.pos, color, 0.7, 0.25)
	if n >= SHATTER_HITS:
		_shatter(r, h)


## The ice around the robot bursts: extra damage, then it stands free again.
func _shatter(r: Robot, h: Dictionary) -> void:
	r.set_meta("frost_hits", 0)
	r.set_meta("frost_free_until", r.age + THAW_SECONDS)
	var at: Vector3 = r.global_position + Vector3.UP * (1.0 * r.scale_factor)
	var dir: Vector3 = Vector3(h.dir).normalized()
	Audio.play("freeze", at, -2.0)
	Fx.burst(at, color, 1.6, 0.35)
	Fx.sparks(at, color, 14, 5.0)
	r.take_hit({"pos": at, "dir": dir, "normal": -dir, "damage": SHATTER_DAMAGE, "knockback": 0.0,
		"weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": null, "killed": false})
	if is_instance_valid(r) and not r.dead and r.statuses.has("freeze"):
		r.statuses["freeze"]["t"] = 0.0  # the ice is gone; the status ends on the next tick


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 5, 3.0)
