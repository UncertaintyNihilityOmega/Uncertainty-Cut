class_name ItemPreview
extends SubViewportContainer
## A small live 3D view of an item (weapon or infusion), slowly turning.
## Used by inventory cards, the HUD loadout and the unlock popup.

var item_id := ""
var locked := false
var spin_speed := 0.8
var _pivot: Node3D
var _vp: SubViewport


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
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.9, 0.8)
	e.ambient_light_energy = 0.7
	e.glow_enabled = true
	e.glow_intensity = 0.6
	env.environment = e
	_vp.add_child(env)
	var light := DirectionalLight3D.new()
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
	if id == "":
		return
	var holder := Node3D.new()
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
		_pivot.rotation.y += TimeCtl.real_dt * spin_speed


func _longest(n: Node, xf: Transform3D) -> float:
	var best := 0.0
	var here := xf * (n as Node3D).transform if n is Node3D else xf
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var box: AABB = here * (n as MeshInstance3D).mesh.get_aabb()
		best = maxf(box.size.x, maxf(box.size.y, box.size.z))
	for c in n.get_children():
		best = maxf(best, _longest(c, here))
	return best
