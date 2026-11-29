class_name ItemPreview
extends SubViewportContainer
## A small live 3D view of an item (weapon or infusion), a robot or a biome island,
## slowly turning. Used by inventory cards, the HUD loadout, the unlock popup and the Library.

var item_id := ""
var locked := false
var spin_speed := 0.8
var _pivot: Node3D
var _vp: SubViewport
var _env: WorldEnvironment
var _light: DirectionalLight3D
var _default_env: Environment


func _init(id := "", px := 96, is_locked := false) -> void:
	item_id = id
	locked = is_locked
	custom_minimum_size = Vector2(px, px)
	stretch = false
	size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = Vector2i(custom_minimum_size)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := WorldEnvironment.new()
	_env = env
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.9, 0.8)
	e.ambient_light_energy = 0.7
	e.glow_enabled = false   # glow on a transparent SubViewport smears artifacts onto the screen
	e.glow_intensity = 0.6
	env.environment = e
	_default_env = e
	_vp.add_child(env)
	var light := DirectionalLight3D.new()
	_light = light
	light.rotation_degrees = Vector3(-40, 30, 0)
	light.light_energy = 1.3
	_vp.add_child(light)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.25, 1.35)
	cam.fov = 40
	_vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	set_item(item_id, locked)


func set_item(id: String, is_locked := false) -> void:
	item_id = id
	locked = is_locked
	if _pivot == null:
		return
	for c in _pivot.get_children():
		c.queue_free()
	modulate = Color(0.08, 0.12, 0.1, 0.75) if locked else Color.WHITE
	_env.environment = _default_env
	_vp.transparent_bg = true
	if id == "":
		return
	var holder := Node3D.new()
	if Registry.enemies.has(id):
		_pivot.add_child(holder)
		var r := Registry.make_enemy(id)
		r.process_mode = Node.PROCESS_MODE_DISABLED
		r.rotation.y = PI
		holder.add_child(r)
		var box := _bounds(r, Transform3D())
		var k := 0.9 / maxf(maxf(box.size.y, maxf(box.size.x, box.size.z)), 0.1)
		holder.scale = Vector3.ONE * k
		holder.position = -box.get_center() * k
		return
	if Registry.biomes.has(id):
		var b: BiomeDef = Registry.biomes[id]
		var env := b.make_environment()
		env.fog_enabled = false
		Settings.apply_environment(env)   # glow off by default: Glow drew sliding bars here (v0.5)
		_env.environment = env
		_vp.transparent_bg = false
		_pivot.add_child(holder)
		var gen := LevelGen.new(1, holder)
		gen.biome = b
		# one decorated station, the way it looks in a level
		var size := Vector3(9.0, 4.0, 9.0)
		b.build_platform(gen, Vector3.ZERO, size, 0.0)
		var st := Station.new()
		st.size = size
		st.gen = gen
		holder.add_child(st)
		b.decorate_station(gen, st)
		b.build_bridge(gen, Vector3(0, 0, 4.5), Vector3(0, -0.6, 9.5))
		holder.scale = Vector3.ONE * 0.075
		holder.position.y = -0.12
		return
	if Registry.weapons.has(id):
		var w: WeaponDef = Registry.weapons[id]
		var m := w.build_mesh()
		holder.add_child(m)
		holder.rotation_degrees = Vector3(0, 90, 35)
		holder.scale = Vector3.ONE * (0.8 / maxf(_longest(m, Transform3D()), 0.1))
	elif Registry.elements.has(id):
		var el: ElementDef = Registry.elements[id]
		holder.add_child(Mk.sphere(0.16, el.color, Vector3.ZERO, 16, 1.5))
		el.decorate(holder)
		holder.scale = Vector3.ONE * 1.6
	_pivot.add_child(holder)


func _process(_dt: float) -> void:
	if _pivot and is_visible_in_tree():
		# one shared clock: rebuilding a card never restarts the spin
		_pivot.rotation.y = fmod(TimeCtl.real_now() * spin_speed, TAU)


func _longest(n: Node, xf: Transform3D) -> float:
	var best := 0.0
	var here := xf * (n as Node3D).transform if n is Node3D else xf
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var box: AABB = here * (n as MeshInstance3D).mesh.get_aabb()
		best = maxf(box.size.x, maxf(box.size.y, box.size.z))
	for c in n.get_children():
		best = maxf(best, _longest(c, here))
	return best


## The union box of every mesh under n, in the space of xf.
func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var started := false
	var here := xf * (n as Node3D).transform if n is Node3D else xf
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = here * (n as MeshInstance3D).mesh.get_aabb()
		started = true
	for c in n.get_children():
		if not (c is Node3D):
			continue
		var b := _bounds(c, here)
		if b.size == Vector3.ZERO and b.position == Vector3.ZERO:
			continue
		out = b if not started else out.merge(b)
		started = true
	return out
