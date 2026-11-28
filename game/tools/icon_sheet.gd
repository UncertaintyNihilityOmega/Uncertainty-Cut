extends SceneTree
## Rasterises the icon candidates in res://tools/icons/icon_NN.svg with Godot's own
## SVG loader (the same one make_icon.gd uses) into one contact sheet:
## res://tools/icons/sheet.png (5 x 2, 200 px each, numbered left to right, top to bottom).
## Run: godot --headless --path game -s res://tools/icon_sheet.gd

const CELL := 200
const PAD := 12


func _init() -> void:
	# optional user arg: the file prefix ("icon" or "hex"); writes res://tools/icons/<prefix>_sheet.png
	var prefix := "icon"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		prefix = args[0]
	var sheet := Image.create(5 * (CELL + PAD) + PAD, 2 * (CELL + PAD) + PAD, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("eef0ea"))
	for i in 10:
		var path := "res://tools/icons/%s_%02d.svg" % [prefix, i + 1]
		var src := FileAccess.get_file_as_string(path)
		var img := Image.new()
		var err := img.load_svg_from_string(src, float(CELL) / 256.0)
		if err != OK:
			push_error("could not load %s" % path)
			continue
		img.convert(Image.FORMAT_RGBA8)
		var at := Vector2i(PAD + (i % 5) * (CELL + PAD), PAD + (i / 5) * (CELL + PAD))
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
	sheet.save_png("res://tools/icons/%s.png" % ("sheet" if prefix == "icon" else prefix + "_sheet"))
	print("sheet written")
	quit()
