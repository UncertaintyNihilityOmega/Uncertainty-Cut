class_name BuffPlant
extends Breakable
## Neon buff plants (v0.7, PLAN 4.1). Break one with any attack (throw, swing, explosion): a glowing
## ball flies to the player and gives the plant's buff. A broken plant grows back after REGROW
## seconds (10 min). Where plants grow is fixed by the seed (WorldGen / LevelGen place them).

const REGROW := 600.0

## kind -> name, colour, what it does (Library text) and the buff it gives.
const KINDS := {
	"green": {"name": "Green Glowcap", "color": Color("6dff8a"),
		"text": "Heals one heart. At full health: 1 minute of invincibility.", "where": "Every biome."},
	"blue": {"name": "Frost Glowcap", "color": Color("5ab8ff"),
		"text": "1 minute: robots miss you 50% of the time.", "where": "Cold biomes (at least one in each)."},
	"red": {"name": "Ember Glowcap", "color": Color("ff4a3d"),
		"text": "3 minutes: 1.5x damage.", "where": "Crimson Forest (at least one in each)."},
	"purple": {"name": "Echo Glowcap", "color": Color("b06bff"),
		"text": "3 minutes: combo and chain skills need 2 fewer hits or kills.", "where": "Every biome, rare."},
	"white": {"name": "Swift Glowcap", "color": Color("f4f6ff"),
		"text": "3 minutes: 3x walk speed and 1.5x attack speed.", "where": "Every biome, rare."},
	"shadow_rose": {"name": "Shadow Rose", "color": Color("3a2a4a"),
		"text": "6 minutes: every robot within 6 m of you is slowed by 50%.", "where": "Urban City (at least one in each)."},
	"cherry": {"name": "Tessa's Cherry Blossom", "color": Color("ff9fcf"),
		"text": "6 minutes: spinning petals around you cut robots that come close (the Lotus Chakram's spin).", "where": "Cherry Forest (at least one in each)."},
}

var kind := "green"
var plant_id := ""          # seeded id (for regrowth bookkeeping in the Open World)
var _visual: Node3D
var _shape: CollisionShape3D
var _regrow_t := 0.0


static func make_plant(k: String, id := "") -> BuffPlant:
	var p := BuffPlant.new()
	p.kind = k if KINDS.has(k) else "green"
	p.plant_id = id
	p.size = Vector3(0.9, 1.0, 0.9)
	p.sound = "crystal"
	return p


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	set_meta("breakable", self)
	add_to_group("breakables")
	add_to_group("buff_plants")
	_visual = build_visual(kind)
	add_child(_visual)
	_shape = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	_shape.shape = sh
	_shape.position = Vector3(0, size.y * 0.5, 0)
	add_child(_shape)


## The plant's look (also used by the Library picture). Origin at the ground.
static func build_visual(k: String) -> Node3D:
	var root := Node3D.new()
	var c: Color = KINDS.get(k, KINDS.green).color
	match k:
		"shadow_rose":
			root.add_child(Mk.cyl(0.03, 0.7, Color("2a3a2a"), Vector3(0, 0.35, 0), Vector3.ZERO, -1.0, 6))
			for i in 5:
				var a := TAU * i / 5.0
				root.add_child(Mk.sphere(0.12, c, Vector3(cos(a) * 0.09, 0.74, sin(a) * 0.09), 8, 0.6))
			root.add_child(Mk.sphere(0.09, Color("8a3aff"), Vector3(0, 0.8, 0), 8, 2.5))
			root.add_child(Mk.box(Vector3(0.22, 0.02, 0.1), Color("2f5a3a"), Vector3(0.1, 0.35, 0), Vector3(0, 0, 25)))
		"cherry":
			root.add_child(Mk.cyl(0.05, 0.6, Color("6b4a3a"), Vector3(0, 0.3, 0), Vector3.ZERO, 0.03, 6))
			for i in 5:
				var a := TAU * i / 5.0
				root.add_child(Mk.sphere(0.13, c, Vector3(cos(a) * 0.13, 0.66, sin(a) * 0.13), 8, 1.2))
			root.add_child(Mk.sphere(0.07, Color("ffe27a"), Vector3(0, 0.68, 0), 8, 2.5))
		_:
			root.add_child(Mk.cyl(0.1, 0.5, Color("efe6cf"), Vector3(0, 0.25, 0), Vector3.ZERO, 0.08, 8))
			var cap := Mk.sphere(0.36, c, Vector3(0, 0.55, 0), 12, 2.2)
			cap.scale = Vector3(1, 0.55, 1)
			root.add_child(cap)
			for i in 4:
				var a := TAU * i / 4.0 + 0.4
				root.add_child(Mk.sphere(0.05, Color.WHITE, Vector3(cos(a) * 0.2, 0.68, sin(a) * 0.2), 6, 1.5))
	for n in root.get_children():
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func is_grown() -> bool:
	return not is_broken


## Any hit breaks it: a ball of light flies to the player and gives the buff.
func shatter(at: Vector3, _push: Vector3) -> void:
	if is_broken:
		return
	is_broken = true
	broken.emit(at)
	Audio.play(sound, at)
	Fx.burst(global_position + Vector3.UP * 0.5, KINDS[kind].color, 1.2, 0.35)
	_visual.visible = false
	_shape.disabled = true
	_regrow_t = REGROW
	var lvl: Level = Game.level
	if lvl and is_instance_valid(lvl) and lvl is OpenWorld and plant_id != "":
		(lvl as OpenWorld).plants_broken[plant_id] = float(lvl.stats.time)
	_send_orb()


## Shown broken, growing back in `left` seconds (a chunk rebuilt after the plant was broken).
func set_broken(left: float) -> void:
	is_broken = true
	_visual.visible = false
	_shape.disabled = true
	_regrow_t = left


func _process(dt: float) -> void:
	if not is_broken:
		return
	_regrow_t -= dt
	if _regrow_t <= 0.0:
		is_broken = false
		_visual.visible = true
		_shape.disabled = false
		Fx.sparks(global_position + Vector3.UP * 0.4, KINDS[kind].color, 6, 1.5)


func _send_orb() -> void:
	var lvl: Level = Game.level
	if lvl == null or not is_instance_valid(lvl) or lvl.player == null:
		BuffPlant.apply(kind)
		return
	var orb := Mk.sphere(0.22, KINDS[kind].color, Vector3.ZERO, 10, 3.0)
	lvl.add_child(orb)
	orb.global_position = global_position + Vector3.UP * 0.6
	var k := kind
	var start := orb.global_position
	var tw := orb.create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(lvl) and lvl.player:
			var to := lvl.player.global_position + Vector3.UP * 1.1
			orb.global_position = start.lerp(to, t * t) + Vector3.UP * sin(t * PI) * 1.2, 0.0, 1.0, 0.6)
	tw.tween_callback(func():
		BuffPlant.apply(k)
		orb.queue_free())


## The buff of a plant kind, on the player (also used by tests).
static func apply(k: String) -> void:
	var lvl: Level = Game.level
	var c: Color = KINDS.get(k, KINDS.green).color
	var nm: String = KINDS.get(k, KINDS.green).name
	match k:
		"green":
			if lvl and is_instance_valid(lvl) and lvl.hearts < lvl.max_hearts:
				lvl.hearts += 1
				Audio.play("heal")
				if lvl.player:
					Fx.popup(lvl.player.global_position + Vector3.UP * 2.2, "+♥", Color("ff8a8a"), 48)
				return
			Skills.add_buff("Invincible", 60.0, {"damage_taken": 0.0}, c)
		"blue":
			Skills.add_buff(nm, 60.0, {"damage_taken": 0.5}, c)
		"red":
			Skills.add_buff(nm, 180.0, {"damage": 1.5}, c)
		"purple":
			Skills.add_buff(nm, 180.0, {"combo_minus": 2.0}, c)
		"white":
			Skills.add_buff(nm, 180.0, {"move_speed": 3.0, "attack_speed": 1.5}, c)
		"shadow_rose":
			Skills.add_buff(nm, 360.0, {"aura_slow": 0.5, "aura_radius": 6.0}, c)
		"cherry":
			var dmg := 1.0
			if Registry.weapons.has("chakram"):
				dmg = float(Registry.weapons["chakram"].damage) * 0.6
			Skills.add_buff(nm, 360.0, {"aura_damage": dmg, "aura_radius": 3.2, "aura_every": 0.6}, c)
	Audio.play("unlock")
	Game.banner(nm.to_upper())
