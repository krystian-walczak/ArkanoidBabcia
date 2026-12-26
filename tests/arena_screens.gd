extends SceneTree
## Pictures of the shrinking arena in the real game: before, in the middle of each step, at the end.
## Run: godot --path . --script res://tests/arena_screens.gd -- <output.png> <level> [width x height]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(1920, 1080)
	if args.size() > 2:
		size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	var main: Node = load("res://game/main.tscn").instantiate()
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = "user://test_%d.json" % OS.get_process_id()
	main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	root.add_child(main)
	root.position = Vector2i.ZERO
	root.size = size
	main.level_index = int(args[1])
	main._on_gm_command("previous")
	await create_timer(0.8).timeout
	main.sim.god_mode = true
	main.gm.endless_lives = true
	main.tuning.drop_chance = 0.0
	main.sim.primary()
	var sheet := Image.create_empty(size.x * 2, size.y * 2, false, Image.FORMAT_RGB8)
	# Seconds to wait before each picture.
	var waits: Array[float] = [0.4, 0.6, 1.4, 1.6]
	for i in 4:
		if i in [1, 2]:
			main._on_gm_command("shrink")
		elif i == 3:
			main._on_gm_command("shrink")
			main.sim.apply("floor")
		await create_timer(waits[i]).timeout
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, size), Vector2i(i % 2, i / 2) * size)
		if i in [1, 2]:
			await create_timer(1.3).timeout
	sheet.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	sheet.save_png(args[0])
	quit()
