extends Node
## Renders the main-menu background pictures (PLAN 1.3 step 2), in a real window:
##   godot --path game --resolution 1920x1080 res://tools/menu_pics.tscn
## (or node engine/menu_pics.mjs). One JPG per Open World biome (a fly-over view of a spot deep in
## that biome) and one per Islands world (the orbiting level view), into res://ui/menu_bg/.
## MenuBackdrop shows them; re-run this after adding a biome.

const OUT := "res://ui/menu_bg"
const ISLANDS := {"verdant": 1, "canopy": 6, "dunes": 12, "cherry": 21, "urban": 24, "crimson": 27}

var main: Node


func _ready() -> void:
	Save.disabled = true
	Settings.disabled = true
	Settings.values = Settings.DEFAULTS.duplicate()
	Settings.values["shadows"] = 2
	Settings.values["msaa"] = 2
	Settings.values["render_distance"] = 8
	Settings.values["vsync"] = false
	Settings.apply_all()
	Save.data = Save.defaults()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	main = load("res://main.tscn").instantiate()
	main.set("menu_pictures_off", true)
	add_child(main)
	await wait(0.5)
	main.ui.visible = false
	# Open World biomes: the best spot of each biome near the origin of the "menu" seed
	var wg := WorldGen.new(WorldGen.seed_from_text("menu"))
	for bi in WorldGen.BIOMES.size():
		var b: Dictionary = WorldGen.BIOMES[bi]
		var spot := _find_spot(wg, bi)
		if spot == Vector2.INF:
			print("PIC skip ", b.id)
			continue
		Game._clear_level()
		var ow := OpenWorld.new("menu", true)
		Game.level = ow
		main.world.add_child(ow)
		ow._last_pos = Vector3(spot.x, 0.0, spot.y)
		ow._fly_t = 0.0
		ow._biome_now = ""
		await wait(7.0)   # chunks around the new spot, sky blended to the biome
		await _save("open_%s" % b.id)
	# Islands worlds: the orbiting level view
	for id in ISLANDS:
		if not Registry.biomes.has(id):
			continue
		Game._clear_level()
		Game.test_overrides = {"biome": id}
		var lvl := Level.new(int(ISLANDS[id]), true)
		Game.level = lvl
		main.world.add_child(lvl)
		await wait(2.5)
		await _save("islands_%s" % id)
	Game.test_overrides = {}
	print("PIC_DONE")
	get_tree().quit()


## A land spot where biome bi has >= 85% weight, gentle and above the sea, searched in a spiral.
func _find_spot(wg: WorldGen, bi: int) -> Vector2:
	for ring in 160:
		var steps := maxi(1, ring * 6)
		for s in steps:
			var a := TAU * s / steps
			var p := Vector2(cos(a), sin(a)) * ring * 40.0
			var w := wg.weights_at(p.x, p.y)
			if w[bi] < 0.85:
				continue
			if wg.height_at(p.x, p.y) < WorldGen.SEA + 3.0:
				continue
			# the camera flies 0.6/-0.8 for a while: the path ahead should stay in the biome too
			var ahead := p + Vector2(0.6, -0.8) * 60.0
			if wg.weights_at(ahead.x, ahead.y)[bi] < 0.6:
				continue
			return p - Vector2(0.6, -0.8) * 20.0
	return Vector2.INF


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("%s/%s.jpg" % [OUT, name])
	img.save_jpg(path, 0.86)
	print("PIC ", path)


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout
