extends ElementDef
## Tide: a throw wrapped in a wave. A hit splashes the robot soaked: it is shoved half
## as hard again and stays wet for a few seconds. Wet robots take double Storm lightning.

const WET_SECONDS := 4.0
const PUSH_EXTRA := 0.5      # extra knockback, on top of the weapon's own (x1.5 in all)
const DRIP_EVERY := 0.5      # seconds between drip sparks on a wet robot


func _init() -> void:
	id = "tide"
	display_name = "Tide Infusion"
	description = "A throw wrapped in a wave. Hits shove robots harder and leave them dripping wet, which Storm lightning loves."
	effects = ["Splash: hits push robots 50%% harder and leave them wet for %d s" % int(WET_SECONDS), "Wet robots take double damage from Storm chains", "Extra pieces (bees, darts, splits) do not splash"]
	unlock_level = 35
	color = Color("4fb3ff")
	damage_mult = 1.0
	speed_mult = 0.95


func decorate(visual: Node3D) -> void:
	var drop := Mk.glowing(Mk.sphere(0.1, color), Color(0.31, 0.7, 1.0, 0.5), 2.2)
	drop.scale = Vector3(0.85, 0.85, 1.35)
	visual.add_child(drop)
	visual.add_child(Mk.glowing(Mk.sphere(0.18, color), Color(0.31, 0.7, 1.0, 0.2), 1.2))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot", null)
	if r == null or not is_instance_valid(r) or r.dead or r.is_projectile:
		return
	if p != null and p.data.get("child", false):
		return
	Fx.burst(h.pos, color, 0.8, 0.2)
	# the extra push, the same way the engine pushes
	var dir: Vector3 = h.get("dir", Vector3.FORWARD)
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() > 0.01:
		var kb: float = float(h.get("knockback", 0.0)) * PUSH_EXTRA / r.mass
		r.vel += flat.normalized() * kb + Vector3.UP * kb * 0.25
	r.set_meta("wet_until", r.age + WET_SECONDS)
	_drip(r)


## Blue drips on the wet robot, one spark burst per DRIP_EVERY, until it dries (no node kept).
func _drip(r: Robot) -> void:
	if r.has_meta("tide_drip_until") and float(r.get_meta("tide_drip_until")) > r.age:
		return
	r.set_meta("tide_drip_until", r.age + WET_SECONDS)
	var tw: Tween = r.create_tween()
	for i in int(WET_SECONDS / DRIP_EVERY):
		tw.tween_interval(DRIP_EVERY)
		tw.tween_callback(_drip_once.bind(r))


func _drip_once(r: Robot) -> void:
	if is_instance_valid(r) and not r.dead and r.has_meta("wet_until") and float(r.get_meta("wet_until")) > r.age:
		Fx.sparks(r.global_position + Vector3.UP * (1.2 * r.scale_factor), color, 3, 1.2)


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 6, 3.0)
