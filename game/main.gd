extends Node
## Entry scene: a 3D world slot and the UI layer. Game drives everything else.

var world: Node3D
var ui: UiRoot
var backdrop: MenuBackdrop
var menu_pictures_off := false   # tools/menu_pics.gd: the menu shows the live world it photographs


func _ready() -> void:
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	var back := CanvasLayer.new()
	back.name = "Backdrop"
	back.layer = -1
	add_child(back)
	backdrop = MenuBackdrop.new()
	backdrop.visible = false
	back.add_child(backdrop)
	var layer := CanvasLayer.new()
	layer.name = "UI"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	ui = UiRoot.new()
	layer.add_child(ui)
	Settings.fit_window()
	Game.register_main(self)
	Game.show_menu()
