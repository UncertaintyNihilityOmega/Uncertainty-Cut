extends ElementDef
## GOLD UNIT (infusions). Solar: throws carry stored sunlight. A hit sets the
## robot burning and flashes a small sunburst that scorches robots close by.


func _init() -> void:
	id = "solar"
	display_name = "Solar Infusion"
	description = "Sunlight stored in amber. Hits set robots burning and flare a small sunburst that scorches anything next to them."
	effects = ["Burn: the robot hit takes 1 damage per second for 3 s", "Sunburst: robots within 1.6 m burn 0.8 per second for 2 s"]
	unlock_level = 3
	color = Color("ffb13b")
	damage_mult = 1.0


func decorate(visual: Node3D) -> void:
	visual.add_child(Mk.glowing(Mk.sphere(0.12, color), Color(1.0, 0.75, 0.25, 0.45), 2.5))
	visual.add_child(Mk.glowing(Mk.torus(0.16, 0.19, color, Vector3.ZERO, Vector3(90, 0, 0)), Color(1.0, 0.6, 0.15, 0.5), 2.0))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.robot
	if is_instance_valid(r) and not r.dead:
		r.add_status("burn", 3.0, {"dps": 1.0})
	var area: float = Skills.mult("area_size")      # engine keys: the sunburst is an area (radius, damage)
	Fx.burst(h.pos, color, 1.2 * area, 0.3)
	var lvl: Level = Game.level
	if lvl == null:
		return
	for other in lvl.robots_near(h.pos, 1.6 * area):
		if other != r:
			other.add_status("burn", 2.0, {"dps": 0.8 * Skills.mult("area_damage")})
	Audio.play("sizzle", h.pos, -4.0)


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 6, 3.0)
