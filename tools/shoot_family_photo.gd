extends SceneTree
## Vyfotí rodinu na konci hry přímo ve hře, tak jak v závěru ztuhne. Bez ukazatelů a večerní barvy.
## Pouští ho tools/make_family_photo.sh: -- red|rainbow výsledek.png

const TICK := 1.0 / 30.0
const DUSK := 0.12


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_shoot(OS.get_cmdline_user_args())


func _shoot(arguments: PackedStringArray) -> void:
	Main.chosen = StringName(arguments[0])
	var scene: PackedScene = load("res://world/main.tscn")
	var main: Main = scene.instantiate()
	main.opens_with_hatching = false
	root.add_child(main)
	await process_frame
	main.set_process(false)
	Finale.prepare(main.game.chick)
	main.game.visit(Levels.FIRST)
	while main.game.finale == null or not main.game.finale.is_frozen():
		main.game.tick(TICK)
		main._show_world(TICK)
	main._show_ui()
	main._finale._screen.visible = false
	var ui: CanvasLayer = main.get_node("Ui")
	ui.visible = false
	main._daylight.refresh(DUSK)
	for _i in 3:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var side := roundi(image.get_height() * FinaleView.PHOTO_SIDE)
	var corner := (image.get_size() - Vector2i(side, side)) / 2
	image.get_region(Rect2i(corner, Vector2i(side, side))).save_png(arguments[1])
	main.queue_free()
	await process_frame
	quit()
