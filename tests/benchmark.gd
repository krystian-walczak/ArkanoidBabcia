extends SceneTree
## Measures the frame rate at 1920x1080 with V-Sync off while the bot plays.
## With "-- chains": full grids of reactive blocks going off again and again, nine balls in play.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = "user://test_%d.json" % OS.get_process_id()
	main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.add_child(main)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var chains := "chains" in OS.get_cmdline_user_args()
	if chains:
		main._on_gm_command("sandbox")
	else:
		main._on_chosen("continue")
	main.gm.set_bot(true)
	await create_timer(1.0).timeout
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	var grid := 0
	while times.size() < 100000 and main.state == 1:
		if chains and not main.sim.reactions.busy():
			main.sandbox.fill_random(grid, [["explosive"], ["electric", "water"], ["fire", "wood", "ice"], Materials.all()][grid % 4] as Array)
			main.sim.apply("multi")
			main.sandbox.hit(Vector2i(13, 7))
			main.sandbox.hit(Vector2i(4, 3))
			grid += 1
			last = Time.get_ticks_usec()
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		if Time.get_ticks_msec() > 9000:
			break
	times.sort()
	var total := 0.0
	for t in times:
		total += t
	print("average %.2f ms, 99th percentile %.2f ms, worst %.2f ms, %d frames" % [
		total / times.size(), times[int(times.size() * 0.99)], times[-1], times.size()])
	quit()
