extends SceneTree
## Pictures of the reward screen and Album, plus one sheet with all reveal effects at 1920x1080.
## Run: godot --path . --script res://tests/photo_screens.gd -- <output folder> 1920x1080

var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var p := args[1].split("x")
	var main: Node = load("res://game/main.tscn").instantiate()
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = "user://photo_screens_%d.json" % OS.get_process_id()
	main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	main.pictures_folder = _out.path_join("saved")
	root.add_child(main)
	root.position = Vector2i.ZERO
	root.size = Vector2i(int(p[0]), int(p[1]))
	await _wait(0.5)
	main._on_chosen("album")
	await _shot(args[1] + "_a_empty")
	for level in 8:
		main._on_chosen("continue")
		if level == 0 and args[1] == "1920x1080":
			await _effects(main)
		main._on_gm_command("win")
		main._set_state(5)
		if level < 4:
			await _wait(1.2)
			await _shot(args[1] + "_b_reward%d" % (level + 1))
	main._on_chosen("save_photo")
	await _wait(0.8)
	await _shot(args[1] + "_c_saved")
	main._on_chosen("menu")
	await _shot(args[1] + "_d_menu")
	main._on_chosen("album")
	await _wait(2.5)
	await _shot(args[1] + "_e_album")
	main._on_photo_chosen(1)
	await _wait(1.0)
	await _shot(args[1] + "_f_photo")
	DirAccess.remove_absolute(main.save.path)
	DirAccess.remove_absolute(main.save.path + ".bak")
	quit()


## Rows are effects, columns are the share of destroyed bricks.
func _effects(main: Node) -> void:
	await _wait(1.0)
	var steps: Array[float] = [0.0, 0.3, 0.5, 0.65, 0.85, 1.0]
	var sheet := Image.create_empty(480 * steps.size(), 270 * 6, false, Image.FORMAT_RGB8)
	main._game_picture.modulate = Color(0, 0, 0, 0)
	for effect in 6:
		main._show_photo(main._photo_id, effect)
		for i in steps.size():
			main.gm.clarity_preview = main.tuning.clarity(steps[i])
			await _wait(0.1)
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			image.resize(480, 270, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(image, Rect2i(0, 0, 480, 270), Vector2i(i * 480, effect * 270))
	sheet.save_png(_out.path_join("effects.png"))
	main.gm.clarity_preview = -1.0
	main._game_picture.modulate = Color.WHITE


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(id: String) -> void:
	await _wait(0.25)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(id + ".png"))
