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
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = "user://test_%d.json" % OS.get_process_id()
	main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	root.add_child(main)
	for size in _sizes:
		root.position = Vector2i.ZERO
		root.size = size
		await _wait(0.4)
		var tag := "%dx%d" % [size.x, size.y]
		print(tag, " actual ", root.size)
		main.gm.visible = false
		main.gm.set_bot(false)
		main._on_chosen("menu")
		await _shot(tag + "_1menu")
		main.save.unlocked = 11
		main._on_chosen("levels")
		await _shot(tag + "_1levels")
		main._on_chosen("modes")
		await _shot(tag + "_1modes")
		main.save.unlocked = 30
		main._on_chosen("mode:endless")
		await _shot(tag + "_1board_empty")
		var names: Array[String] = ["BABCIA", "KASIA", "ŻÓŁW", "WWWWWWWW", "MAREK", "ALA", "GRACZ"]
		for i in names.size():
			main.save.boards.arcade.add(names[i], 128450 - i * 17310, 30 - i * 3, i % 3)
		main.save.runs.arcade = GameRun.create("arcade", 0, main.tuning)
		main.save.runs.arcade.index = 11
		main._on_chosen("modes")
		await _shot(tag + "_1modes_open")
		main._board_mode = "arcade"
		main._result = {"mode": "arcade", "place": 2, "score": 93830, "complete": false}
		main._set_state(12)
		main._typed = "BAB"
		main.screens.set_name_text("BAB")
		await _shot(tag + "_1name")
		main._set_state(11)
		await _shot(tag + "_1board")
		main.save.runs.clear()
		main.save.unlocked = 0
		main.save.level = 0
		main.save.endless = 0
		main._on_chosen("menu")
		main._on_chosen("settings")
		await _shot(tag + "_2settings")
		main._on_chosen("settings_done")
		main._on_chosen("difficulty")
		await _shot(tag + "_2difficulty")
		main._on_chosen("easy")
		main._on_chosen("continue")
		main.gm.set_bot(true)
		await _wait(2.0)
		main.gm.game_speed = 0.0
		for id: String in ["big", "laser", "pierce", "sticky", "wide", "floor", "multi"]:
			main._on_gm_command("power:" + id)
		main.sim.fire()
		var x := 60.0
		for id in PowerUps.all():
			main.sim.drop(id, Vector2(x, 235 if PowerUps.GOOD.has(id) else 260))
			x += 34.0
		main.sim.drop(PowerUps.SURPRISE, Vector2(600, 285))
		await _shot(tag + "_3powerups")
		main.sim.capsules.clear()
		for id: String in ["reversed", "fast", "small", "small", "fewer"]:
			main._on_gm_command("power:" + id)
		await _shot(tag + "_4reversed")
		main._on_gm_command("test")
		for cell: Vector2i in main.sim.destructible_cells():
			if cell.y == 3 and cell.x % 2 == 0:
				main.sim.hit_brick(cell)
		main._on_gm_command("power:slippery")
		await _shot(tag + "_5bricks")
		main.gm.visible = true
		await _shot(tag + "_6gm")
		main.gm.visible = false
		main._on_gm_command("next")
		await _shot(tag + "_7level2")
		main.gm.game_speed = 1.0
		main._on_gm_command("endless")
		await _wait(1.0)
		await _shot(tag + "_7endless")
		main._on_gm_command("win")
		await _wait(0.5)
		await _shot(tag + "_7win")
		await _wait(1.6)
		await _shot(tag + "_8reward")
	DirAccess.remove_absolute(main.save.path)
	DirAccess.remove_absolute(main.save.path + ".bak")
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(id: String) -> void:
	await _wait(0.25)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(id + ".png"))
