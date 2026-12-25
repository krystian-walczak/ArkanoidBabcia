extends SceneTree
## Runs the real game and saves a picture of each screen.
## Run: godot --path . --script res://tests/screenshots.gd -- <output folder> 1920x1080 [more sizes]

var _sizes: Array[Vector2i] = []

var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	for i in range(1, args.size()):
		var p := args[i].split("x")
		_sizes.append(Vector2i(int(p[0]), int(p[1])))
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.add_child(main)
	main.pause_on_focus_loss = false
	for size in _sizes:
		root.position = Vector2i.ZERO
		root.size = size
		await _wait(0.4)
		var tag := "%dx%d" % [size.x, size.y]
		print(tag, " actual ", root.size)
		main.gm.visible = false
		main.gm.set_bot(false)
		main._set_state(0)
		await _shot(tag + "_1menu")
		main._on_chosen("menu")
		main._on_chosen("play")
		await _shot(tag + "_2serve")
		main.gm.set_bot(true)
		await _wait(3.0)
		await _shot(tag + "_3play")
		for i in 6:
			main._on_gm_command("clear")
		await _wait(2.0)
		await _shot(tag + "_4late")
		main._set_state(2)
		await _shot(tag + "_5pause")
		main._set_state(3)
		await _shot(tag + "_6lost")
		main._set_state(1)
		main.gm.visible = true
		await _shot(tag + "_7gm")
		main.gm.visible = false
		main._on_gm_command("win")
		await _wait(2.5)
		print("state after win: ", main.state)
		await _shot(tag + "_8reward")
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(id: String) -> void:
	await _wait(0.25)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(id + ".png"))
