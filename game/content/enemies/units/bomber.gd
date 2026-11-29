extends Robot
## Fuse Beetle. A round rust-red beetle with a lit fuse on its back. It rolls
## fast and straight at you, stops, flashes its fuse for 0.7 s and blows itself
## up. Shoot the fuse from range: a dying beetle explodes too, which hurts
## everything nearby (other beetles go off in a chain).

const BLAST_RADIUS := 2.8
const BLAST_DAMAGE := 3.0
const BLAST_KNOCKBACK := 10.0

var _spark: MeshInstance3D       # the burning tip of the fuse
var _prog := 0.0                 # windup progress 0..1
var _step_sign := 1.0


func _init() -> void:
	id = "bomber"
	display_name = "Fuse Beetle"
	description = "Rolls at you and blows up. Shoot the lit fuse from afar, and keep it away from friends. Its own fuse hurts you; a shot one only hurts robots."
	min_level = 16
	threat = 1.4
	max_hp = 2.0
	speed = 2.8
	mass = 0.8
	attack_range = 1.6
	attack_windup = 0.7
	attack_cooldown = 1.0
	accent = Color("ff4b2b")


func build() -> void:
	var shell := Color("e6dcc3")
	var teal := Color("3f8f8a")
	var joint := Color("6f7f76")
	var rust := Color("c4683f")
	var cord := Color("d9c79a")
	# round enamel shell with a cream ridge down the back
	var dome := part(Mk.sphere(0.4, rust, Vector3(0, 0.5, 0.05), 14, 0.0, 0.55, 0.25))
	dome.scale = Vector3(1.0, 0.85, 1.2)
	dome.name = "Shell"
	part(Mk.box(Vector3(0.12, 0.05, 0.78), shell, Vector3(0, 0.83, 0.05), Vector3.ZERO, 0.0, 0.6, 0.2))
	part(Mk.box(Vector3(0.7, 0.05, 0.1), teal, Vector3(0, 0.74, 0.2), Vector3.ZERO, 0.0, 0.6, 0.3))
	# small head with two glowing eyes and mandibles
	part(Mk.sphere(0.17, shell, Vector3(0, 0.4, -0.44), 10, 0.0, 0.6, 0.2))
	for side in [-1.0, 1.0]:
		part(Mk.sphere(0.05, accent, Vector3(side * 0.08, 0.46, -0.57), 8, 2.2))
		part(Mk.box(Vector3(0.04, 0.04, 0.14), joint, Vector3(side * 0.07, 0.3, -0.6), Vector3(0, side * 15, 0), 0.0, 0.5, 0.6))
	# the fuse: socket, cord and a spark (all weak spots)
	part(Mk.cyl(0.06, 0.1, joint, Vector3(0, 0.9, 0.16), Vector3.ZERO, -1.0, 8, 0.0, 0.5, 0.6), null, true)
	part(Mk.cyl(0.02, 0.22, cord, Vector3(0, 1.06, 0.16), Vector3(8, 0, 0), -1.0, 6), null, true)
	_spark = part(Mk.sphere(0.065, accent, Vector3(0, 1.19, 0.19), 8, 2.5), null, true)
	_spark.name = "Fuse"
	# stubby legs: three per side hang from one swinging pivot
	for side in [-1.0, 1.0]:
		var leg := limb("leg_l" if side < 0 else "leg_r", Vector3(side * 0.3, 0.26, 0))
		for z in [-0.22, 0.0, 0.24]:
			part(Mk.box(Vector3(0.07, 0.26, 0.07), joint, Vector3(side * 0.05, -0.12, z), Vector3(0, 0, side * 20), 0.0, 0.5, 0.6), leg)


func think(dt: float) -> Vector3:
	if state != "windup":
		_prog = 0.0
	var v := super.think(dt)
	# the spark flickers, then swells and pulses as the fuse runs out
	if is_instance_valid(_spark):
		var pulse := 1.0 + 0.25 * sin(age * 22.0)
		_spark.scale = Vector3.ONE * (pulse + 1.6 * _prog * (0.5 + 0.5 * sin(age * 40.0)))
	# the whole beetle hunkers down while the fuse burns
	body_root.position.y = lerpf(body_root.position.y, -0.06 * _prog, clampf(10.0 * dt, 0.0, 1.0))
	if state == "walk":
		var s := signf(sin(_walk_phase))
		if s != _step_sign and s != 0.0:
			_step_sign = s
			if global_position.distance_to(level.player_feet()) < 6.0:
				Fx.shake(0.02)
	return v


func telegraph(progress: float) -> void:
	_prog = progress
	super.telegraph(progress)


## The fuse runs out: the beetle goes off next to the player and is gone.
func attack_player() -> void:
	if level and _player_in_reach(0.9):  # on foot you can step back out of reach
		level.hurt_player(damage, self)
	die(Vector3.ZERO, "blast", global_position + Vector3.UP * 0.5)


## Any death except falling off the map sets off the blast (chain reactions).
func on_death(how: String) -> void:
	if how == "fall":
		return
	Fx.explode(global_position + Vector3.UP * 0.5, BLAST_RADIUS, BLAST_DAMAGE, BLAST_KNOCKBACK, accent, [self])
