extends SceneTree
## Pictures of the family power-ups in the real game.
## Run: godot --path . --script res://tests/joke_screens.gd -- <output folder> 1920x1080


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var p := args[1].split("x")
	var main: Node = load("res://game/main.tscn").instantiate()
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = "user://test_%d.json" % OS.get_process_id()
	main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	root.add_child(main)
	root.position = Vector2i.ZERO
	root.size = Vector2i(int(p[0]), int(p[1]))
	for id: String in ["big", "serial", "windue", "foerter", "mahogany", "print", "drunk", "draught", "shy", "crooked", "papers", "sleepless"]:
		main._on_chosen("continue")
		main.gm.set_bot(true)
		await create_timer(0.8).timeout
		main._on_gm_command("power:" + id)
		if id == "windue":
			main._on_gm_command("power:pierce")
		await create_timer(3.0 if id == "papers" else 1.5).timeout
		if main.state != 1:
			print("the game went on without ", id)
		await _shot(args[0].path_join("%s_%s.png" % [args[1], id]))
	main._set_state(2)
	await _shot(args[0].path_join("%s_print_pause.png" % args[1]))
	main._on_chosen("settings")
	await _shot(args[0].path_join("%s_print_settings.png" % args[1]))
	DirAccess.remove_absolute(main.save.path)
	DirAccess.remove_absolute(main.save.path + ".bak")
	quit()


func _shot(path: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(path)
