extends RefCounted
## One hit freezes a scout: it stays put for a second. A third hit while the
## ice still holds shatters it for extra damage and thaws it.


func _park(lvl: Level) -> void:
	for r in lvl.robots():
		r.set_physics_process(false)
		r.global_position += Vector3(0, 80, 0)


## Throws one kunai at the robot and waits until it has taken the hit.
func _hit(c, lvl: Level, a: Robot) -> void:
	var hp0: float = a.hp
	lvl.thrower.throw_toward(Projectile.chest(a))
	var waited: int = 0
	while waited < 90 and is_instance_valid(a) and not a.dead and a.hp >= hp0 - 0.01:
		await c.frames(1)
		waited += 1
	await c.frames(2)


func run(c) -> Array:
	var errs: Array = []
	Save.data.loadout = ["kunai", "", ""]
	Save.data.infusion = "frost"
	var lvl: Level = c.make_level(5, {"biome": "verdant", "encounter": "wave", "enemy": "scout"})
	await c.arrive(lvl)
	_park(lvl)
	var st: Station = lvl.current_station()
	var a: Robot = st.spawn_robot("scout", st.to_world(Vector3(0, 0, -2.0)))
	a.hp = 30.0
	await c.frames(5)
	var hp0: float = a.hp
	await _hit(c, lvl, a)
	var frozen: bool = a.has_status("freeze")
	var loss1: float = hp0 - a.hp
	await c.frames(30)  # let the knockback settle, then watch it hold still
	var at: Vector3 = a.global_position
	await c.frames(40)
	var moved: Vector3 = a.global_position - at
	moved.y = 0.0
	var thawed_early: bool = not a.has_status("freeze")
	# a fresh scout takes three quick hits: the third shatters the ice
	var b: Robot = st.spawn_robot("scout", st.to_world(Vector3(1.5, 0, -2.5)))
	b.hp = 30.0
	await c.frames(5)
	var losses: Array = []
	for i in 3:
		var before: float = b.hp
		await _hit(c, lvl, b)
		losses.append(before - b.hp)
	var thawed: bool = not b.has_status("freeze")
	var e = Registry.elements["frost"]
	print("DATA frost: frozen=%s, moved %.2f m in 0.67 s, hit losses %.2f / %.2f / %.2f (third shatters), thawed after shatter=%s, damage_mult %.2f" % [str(frozen), moved.length(), losses[0], losses[1], losses[2], str(thawed), e.damage_mult])
	if loss1 <= 0.01:
		errs.append("the kunai did no damage to the scout")
	if not frozen:
		errs.append("the hit scout is not frozen")
	if thawed_early:
		errs.append("the freeze ended before 1 s was up")
	if moved.length() > 0.1:
		errs.append("the frozen scout moved %.2f m while frozen" % moved.length())
	if losses[2] < losses[1] + 1.5:
		errs.append("the third hit did not shatter the ice (losses %.2f then %.2f)" % [losses[1], losses[2]])
	if not thawed:
		errs.append("the scout is still frozen after the ice shattered")
	await c.free_level(lvl)
	return errs
