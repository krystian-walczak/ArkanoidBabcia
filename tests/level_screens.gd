extends SceneTree
## Saves a picture of handmade levels in the real game, joined two in a row.
## Run: godot --path . --script res://tests/level_screens.gd -- <output.png> 1 2 3 4 5 6


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = load("res://game/main.tscn").instantiate()
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = "user://test_%d.json" % OS.get_process_id()
	main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	root.add_child(main)
	root.position = Vector2i.ZERO
	root.size = Vector2i(1920, 1080)
	var count := args.size() - 1
	var sheet := Image.create_empty(3840, 1080 * ceili(count / 2.0), false, Image.FORMAT_RGB8)
	for i in count:
		main.level_index = int(args[i + 1])
		main._on_gm_command("previous")
		await create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(0, 0, 1920, 1080), Vector2i(i % 2 * 1920, i / 2 * 1080))
	sheet.resize(sheet.get_width() / 2, sheet.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	sheet.save_png(args[0])
	quit()
