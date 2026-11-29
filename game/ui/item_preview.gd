class_name ItemPreview
extends Control
## A picture of an item (weapon or infusion), a robot or a biome island.
## Small previews (HUD slots, inventory cards, Library list, cards) are **still pictures**: rendered
## once by IconRenderer and cached per id and size, so they cost nothing per frame (v0.5 performance,
## PLAN 1.3 step 1). Big previews (px >= 200: the selected entry in the Library / Inventory) are a
## live, slowly turning 3D view in their own SubViewport.

const LIVE_MIN := 200

var item_id := ""
var locked := false
var spin_speed := 0.8
var live := false
var px := 96
var _tex: TextureRect
var _pivot: Node3D
var _vp: SubViewport
var _env: WorldEnvironment
var _default_env: Environment


func _init(id := "", size_px := 96, is_locked := false, is_live := size_px >= LIVE_MIN) -> void:
	item_id = id
	locked = is_locked
	live = is_live
	px = size_px
	custom_minimum_size = Vector2(px, px)
	size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	if live:
		var box := SubViewportContainer.new()
		box.stretch = false
		box.size = Vector2(px, px)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)
		var parts := make_stage(px)
		_vp = parts.vp
		_env = parts.env
		_default_env = parts.default_env
		_pivot = parts.pivot
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		box.add_child(_vp)
	else:
		_tex = TextureRect.new()
		_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_tex.size = Vector2(px, px)
		_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tex)
	set_item(item_id, locked)


func set_item(id: String, is_locked := false) -> void:
	item_id = id
	locked = is_locked
	modulate = Color(0.08, 0.12, 0.1, 0.75) if locked else Color.WHITE
	if live:
		if _pivot:
			fill_stage({"vp": _vp, "env": _env, "default_env": _default_env, "pivot": _pivot}, id)
		return
	if _tex == null:
		return
	_tex.texture = null
	if id == "":
		return
	var cached := IconRenderer.cached(id, px)
	if cached:
		_tex.texture = cached
		return
	IconRenderer.request(self, id, px)


## Called by IconRenderer when the picture of `id` at `size_px` is ready.
func icon_ready(id: String, size_px: int, tex: Texture2D) -> void:
	if _tex and id == item_id and size_px == px:
		_tex.texture = tex


func _process(_dt: float) -> void:
	if live and _pivot and is_visible_in_tree():
		# one shared clock: rebuilding a card never restarts the spin
		_pivot.rotation.y = fmod(TimeCtl.real_now() * spin_speed, TAU)


# ---------------------------------------------------------------- the 3D stage (shared with IconRenderer)

## A SubViewport with its own world, light, camera and an empty pivot (not yet in the tree).
static func make_stage(size_px: int) -> Dictionary:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.positional_shadow_atlas_size = 0
	vp.size = Vector2i(size_px, size_px)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.9, 0.8)
	e.ambient_light_energy = 0.7
	e.glow_enabled = false   # glow on a transparent SubViewport smears artifacts onto the screen
	env.environment = e
	vp.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	light.light_energy = 1.3
	vp.add_child(light)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.25, 1.35)
	cam.fov = 40
	vp.add_child(cam)
	cam.transform = Transform3D(Basis.looking_at(-cam.position, Vector3.UP), cam.position)
	var pivot := Node3D.new()
	vp.add_child(pivot)
	return {"vp": vp, "env": env, "default_env": e, "pivot": pivot}


## Puts the model of `id` on the stage (removing the old one).
static func fill_stage(stage: Dictionary, id: String) -> void:
	var pivot: Node3D = stage.pivot
	var envn: WorldEnvironment = stage.env
	var vp: SubViewport = stage.vp
	for c in pivot.get_children():
		c.queue_free()
	envn.environment = stage.default_env
	vp.transparent_bg = true
	if id == "":
		return
	var holder := Node3D.new()
	if id.begins_with("landmark:") or id.begins_with("small:"):
		var node: Node3D
		if id.begins_with("landmark:"):
			node = Landmarks.build({"id": "preview", "kind": id.trim_prefix("landmark:"), "yaw": 0.0})
			holder.scale = Vector3.ONE * 0.055
		else:
			var r := RandomNumberGenerator.new()
			r.seed = 7
			node = Landmarks.build_small(id.trim_prefix("small:"), r)
			holder.scale = Vector3.ONE * 0.16
		holder.add_child(node)
		holder.position.y = -0.35
		pivot.add_child(holder)
		return
	if id.begins_with("plant:"):
		holder.add_child(BuffPlant.build_visual(id.trim_prefix("plant:")))
		holder.position.y = -0.38
		holder.scale = Vector3.ONE * 0.95
		pivot.add_child(holder)
		return
	if Registry.enemies.has(id):
		pivot.add_child(holder)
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
		envn.environment = env
		vp.transparent_bg = false
		pivot.add_child(holder)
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
	pivot.add_child(holder)


static func _longest(n: Node, xf: Transform3D) -> float:
	var best := 0.0
	var here := xf * (n as Node3D).transform if n is Node3D else xf
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var box: AABB = here * (n as MeshInstance3D).mesh.get_aabb()
		best = maxf(box.size.x, maxf(box.size.y, box.size.z))
	for c in n.get_children():
		best = maxf(best, _longest(c, here))
	return best


## The union box of every mesh under n, in the space of xf.
static func _bounds(n: Node, xf: Transform3D) -> AABB:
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
