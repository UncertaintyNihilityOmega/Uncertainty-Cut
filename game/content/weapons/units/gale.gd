extends ElementDef
## Gale: a throw that carries a gust. A hit blows the robot away from you, and a robot
## that is already in the air (a flyer, or one just knocked up) is caught by the wind
## and takes half again as much.

const KICK := 4.5            # m/s of horizontal push away from the player (divided by mass; halved on bosses)
const AIR_BONUS := 0.5       # share of the dealt damage added against airborne robots


func _init() -> void:
	id = "gale"
	display_name = "Gale Infusion"
	description = "A throw that carries a gust. Hits blow robots away from you, and anything already airborne is battered for extra."
	effects = ["Gust: hits push the robot about 3 m away from you", "Airborne robots and flyers take +%d%% damage" % int(AIR_BONUS * 100), "Extra pieces (bees, darts, splits) do not gust"]
	unlock_level = 41
	color = Color("c8fff0")
	damage_mult = 0.95
	speed_mult = 1.15


func decorate(visual: Node3D) -> void:
	visual.add_child(Mk.glowing(Mk.torus(0.12, 0.15, color, Vector3.ZERO, Vector3(90, 0, 0)), Color(0.78, 1.0, 0.94, 0.5), 2.0))
	visual.add_child(Mk.glowing(Mk.sphere(0.17, color), Color(0.78, 1.0, 0.94, 0.2), 1.2))


func on_hit(p: Projectile, h: Dictionary) -> void:
	var r: Robot = h.get("robot", null)
	if r == null or not is_instance_valid(r) or r.dead or r.is_projectile:
		return
	if p != null and p.data.get("child", false):
		return
	var lvl: Level = Game.level
	if lvl == null:
		return
	# in the air before this hit's own knockback lifted it? the engine already added a little lift,
	# so judge by the flag and by a clear upward speed
	var airborne: bool = r.flying or r.vel.y > 1.0
	var away: Vector3 = r.global_position - lvl.player_feet()
	away.y = 0.0
	if away.length() < 0.05:
		away = -lvl.thrower.facing()
		away.y = 0.0
	var kick: float = KICK * Skills.mult("knockback") / maxf(r.mass, 0.5)   # engine knockback buff key
	if r.boss:
		kick *= 0.5
	r.vel += away.normalized() * kick
	Fx.burst(h.pos, color, 1.0, 0.25)
	Audio.play("whoosh_big", h.pos, -8.0)
	if airborne:
		var dir: Vector3 = h.get("dir", Vector3.FORWARD)
		r.take_hit({"pos": h.pos, "dir": dir, "normal": -dir, "damage": float(h.get("dealt", 0.0)) * AIR_BONUS,
			"knockback": 0.0, "weakspot": false, "armor": 1.0, "part": null, "robot": r, "projectile": null,
			"weapon": str(h.get("weapon", "")), "sharp": false, "killed": false})
		Fx.popup(h.pos + Vector3.UP * 0.4, "GALE!", color)


func on_world_hit(_p: Projectile, res: Dictionary) -> void:
	Fx.sparks(res.position, color, 5, 3.0)
