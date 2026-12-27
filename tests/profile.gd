extends SceneTree
## Where the time of a frame goes at 1920x1080: processor, graphics chip, photo effects, memory.
## Run it alone: godot --path . --script res://tests/profile.gd -- <level index> [effect such as mahogany]


func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://game/main.tscn").instantiate()
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = "user://test_%d.json" % OS.get_process_id()
	main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	var t0 := Time.get_ticks_usec()
	root.add_child(main)
	print("scene ready %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	main.level_index = int(a[0])
	t0 = Time.get_ticks_usec()
	main._on_chosen("retry")
	print("level start %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	main.gm.set_bot(true)
	main.sim.god_mode = true
	if a.size() > 1:
		main.sim.apply(a[1])
	for vp: Viewport in [root, main.view.get_viewport(), main._weather_viewport]:
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	await create_timer(1.0).timeout
	var s := {"n": 0, "process": 0.0, "draw": 0.0, "root_cpu": 0.0, "root_gpu": 0.0, "game_cpu": 0.0, "game_gpu": 0.0, "weather_gpu": 0.0, "calls": 0.0}
	var until := Time.get_ticks_msec() + 5000
	var t := Time.get_ticks_usec()
	while Time.get_ticks_msec() < until:
		await process_frame
		s.n += 1
		s.process += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		s.root_cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		s.root_gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		s.game_cpu += RenderingServer.viewport_get_measured_render_time_cpu(main.view.get_viewport().get_viewport_rid())
		s.game_gpu += RenderingServer.viewport_get_measured_render_time_gpu(main.view.get_viewport().get_viewport_rid())
		s.weather_gpu += RenderingServer.viewport_get_measured_render_time_gpu(main._weather_viewport.get_viewport_rid())
		s.calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var line := "frame %.2f ms" % ((Time.get_ticks_usec() - t) / 1000.0 / s.n)
	for k: String in s:
		if k != "n" and k != "draw":
			line += "  %s %.2f" % [k, s[k] / s.n]
	print(line)
	for effect in 6:
		main._photo_material.set_shader_parameter("effect", effect)
		await create_timer(0.2).timeout
		var gpu := 0.0
		for i in 100:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		print("  photo effect %d: %.2f ms on the graphics chip" % [effect, gpu / 100.0])
	# Single parts, timed alone.
	var parts := {"sim.step": func() -> void: main.sim.step(0.0, 0.0), "animate": func() -> void: main.view.animate(0.0), "hud": main._update_hud}
	for k: String in parts:
		t = Time.get_ticks_usec()
		for i in 300:
			parts[k].call()
		print("  %s %.3f ms" % [k, (Time.get_ticks_usec() - t) / 300000.0])
	print("mem %.0f MB, video %.0f MB, texture %.0f MB, objects %d" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.OBJECT_COUNT)])
	quit()
