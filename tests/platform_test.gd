extends SceneTree
## The real game scene as on a handheld with Android, on Windows. What only a device can show is listed in docs/PLAN.md.
## Run: godot --headless --path . --script res://tests/platform_test.gd [-- C:/folder 1920x1080, with a window, for pictures]

var _failures := 0
var _main: Node
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_check(Platform.updates_itself() and Platform.has_window() and Platform.sets_wallpaper() and Platform.captures_mouse()
		and Platform.files_folder() == OS.get_executable_path().get_base_dir(), "Windows can do everything")
	_check(Platform.pictures_folder() == OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) and Platform.pictures_name() == "Obrazy", "Windows saves photos to Pictures")
	Platform.mobile = true
	_check(Platform.pictures_folder() == OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS) and Platform.pictures_name() == "Pobrane", "Android saves them to Download")
	_main = load("res://game/main.tscn").instantiate()
	_main.show_intros = false
	_main.pause_on_focus_loss = false
	_main.save.path = "user://platform_test_%d.json" % OS.get_process_id()
	var saved := SaveGame.new()
	saved.path = _main.save.path
	saved.fullscreen = false
	saved.save_game()
	if args.size() == 2:
		_out = args[0]
	root.add_child(_main)
	if _out != "":
		root.mode = Window.MODE_WINDOWED
		root.borderless = true
		root.size = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	await _frames(5)
	var folder: String = _main._beside_exe("zdjecia")
	_check(folder == ProjectSettings.globalize_path("user://zdjecia") and not folder.contains("//"), "files are in the folder of the game")
	_check(_main.updater.step == Updater.Step.OFF, "the updater is off")
	_check(ProjectSettings.get_setting("application/config/quit_on_go_back") == false, "Back does not close the game by itself")
	var mode := root.mode
	_main._toggle_fullscreen()
	_check(root.mode == mode and not _main.save.fullscreen, "there is no window to change")

	_main._on_chosen("settings")
	await _shot("settings")
	_check(not _has("fullscreen") and _has("voice") and _has("graphics") and _has("vsync"), "the settings have no full screen")
	_back()
	_check(_main.screens.kind() == "menu", "Back leaves the settings")
	_main._on_chosen("continue")
	await _frames(3)
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "a finger stays free")
	_check(_main.screens._hint.text.begins_with("Dotknij"), "the hint speaks about touching")
	await _shot("play")
	var x: float = _main.sim.paddle_x
	var finger := InputEventScreenDrag.new()
	finger.relative = Vector2(90, 0)
	finger.position = Vector2(500, 300)
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(410, 300)
	touch.pressed = true
	Input.parse_input_event(touch)
	Input.parse_input_event(finger)
	await _frames(3)
	_check(_main.sim.paddle_x > x + 1.0, "a finger moves the paddle")
	_check(not _main.sim.has_stuck_ball(), "a touch launches the ball")
	_back()
	_check(_main.state == 2, "Back pauses the game")
	_back()
	_check(_main.state == 1, "and goes on")
	_main.pause_on_focus_loss = true
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(_main.state == 2, "another app or a dark screen pauses the game")
	_main._on_chosen("resume")

	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_B
	press.pressed = true
	_main._input(press)
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(_main.state == 1, "a button that also sends Back only counts once")
	_main._use_pad(false)
	_main._on_gm_command("win")
	_main._set_state(5)
	_main.screens.open("reward", {"title": "Brawo, Babciu!", "can_save": true, "wallpaper": Platform.sets_wallpaper()})
	await _shot("reward")
	_check(_has("save_photo") and not _has("wallpaper") and _has("next"), "a photo can be saved, but not made the wallpaper")
	_back()
	_check(_main.state == 5, "Back does not skip the photo")
	_main.save.unlocked = 2
	_main._on_chosen("menu")
	_main._on_chosen("album")
	_main._on_photo_chosen(0)
	_check(not _has("wallpaper") and _has("album"), "the same in the album")
	_back()
	_back()
	_check(_main.screens.kind() == "menu", "Back leaves the album step by step")
	DirAccess.remove_absolute(_main.save.path)
	DirAccess.remove_absolute(_main.save.path + ".bak")
	print("PLATFORM TEST PASSED" if _failures == 0 else "PLATFORM TEST FAILED")
	quit(mini(_failures, 1))


func _back() -> void:
	_main._pad_used = -1000
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _has(action: String) -> bool:
	return action in _main.screens._actions.values()


func _shot(id: String) -> void:
	await _frames(2)
	if _out == "":
		return
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s.png" % id))


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		_failures += 1
		printerr("  FAIL: ", what)
