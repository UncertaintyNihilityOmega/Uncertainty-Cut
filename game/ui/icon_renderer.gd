class_name IconRenderer
extends Node
## Renders still pictures of items, robots and biomes for ItemPreview, at most BATCH at a time, and
## keeps them (id|px -> ImageTexture) for the whole session. One hidden node under the tree root
## does the work, so a preview that is freed while it waits is simply skipped.

const BATCH := 12
## Sizes the menus use; warm() renders these for every item, robot and biome behind the main menu.
const WARM := {"weapons": [104, 64], "elements": [104, 64], "enemies": [64], "biomes": [64]}

static var _cache := {}
static var _node: IconRenderer
var _queue: Array[String] = []   # keys waiting to render, in order
var _waiting := {}               # key -> Array of WeakRef (previews that want it)
var _busy := 0


static func cached(id: String, px: int) -> Texture2D:
	return _cache.get("%s|%d" % [id, px])


static func request(preview: Control, id: String, px: int) -> void:
	if DisplayServer.get_name() == "headless":
		return   # nothing is drawn headless; tests never need the pictures
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if _node == null or not is_instance_valid(_node):
		_node = IconRenderer.new()
		_node.name = "IconRenderer"
		_node.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_node)
	_node._want("%s|%d" % [id, px], preview)


## Renders the menu pictures ahead of time (once per session), so the Inventory and Library open full.
static func warm() -> void:
	if DisplayServer.get_name() == "headless" or (_node and is_instance_valid(_node) and _node._warmed):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if _node == null or not is_instance_valid(_node):
		_node = IconRenderer.new()
		_node.name = "IconRenderer"
		_node.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_node)
	_node._warmed = true
	for group in WARM:
		var ids: Array = (Registry.get(group) as Dictionary).keys()
		for id in ids:
			for px in WARM[group]:
				_node._want("%s|%d" % [id, px], null)


var _warmed := false


func _want(key: String, preview: Control) -> void:
	if _cache.has(key):
		return
	if not _waiting.has(key):
		_waiting[key] = []
		_queue.append(key)
	if preview:
		_waiting[key].append(weakref(preview))


func _process(_dt: float) -> void:
	while _busy < BATCH and not _queue.is_empty():
		_render(_queue.pop_front())


func _render(key: String) -> void:
	_busy += 1
	var parts := key.rsplit("|", true, 1)
	var id := parts[0]
	var px := int(parts[1])
	var stage := ItemPreview.make_stage(px)
	var vp: SubViewport = stage.vp
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	ItemPreview.fill_stage(stage, id)
	# two drawn frames: the first one may still miss meshes added this frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	_busy -= 1
	var want: Array = _waiting.get(key, [])
	_waiting.erase(key)
	if img == null or img.is_empty():
		return
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	for w in want:
		var p = (w as WeakRef).get_ref()
		if p and is_instance_valid(p):
			p.icon_ready(id, px, tex)
