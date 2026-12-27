extends SceneTree
## The real game scene as on a handheld with Android, on Windows. What only a device can show is listed in docs/PLAN.md.
## Run: godot --headless --path . --script res://tests/platform_test.gd [-- C:/folder 1920x1080, with a window, for pictures]

var _failures := 0
var _main: Node
var _out := ""
var _photos := ""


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
	_photos = ProjectSettings.globalize_path("user://platform_test_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_photos)
	_main.import_folder = _photos.path_join("zdjecia")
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
	await _import()
	DirAccess.remove_absolute(_main.save.path)
	DirAccess.remove_absolute(_main.save.path + ".bak")
	print("PLATFORM TEST PASSED" if _failures == 0 else "PLATFORM TEST FAILED")
	quit(mini(_failures, 1))


## The chosen folder is an ordinary one here. Only Android itself can show its folder picker and its kind of address.
func _import() -> void:
	var target: String = _main.import_folder
	var source := _photos.path_join("wybrane")
	DirAccess.make_dir_recursive_absolute(source)
	var image := Image.create_empty(64, 36, false, Image.FORMAT_RGB8)
	image.fill(Color.RED)
	image.save_jpg(source.path_join("2 Żółw.jpg"))
	image.save_png(source.path_join("1.PNG"))
	_write(source.path_join("podpisy.txt"), "1.PNG = Gęś")
	_write(source.path_join("IMG_1.HEIC"), "x")
	_write(source.path_join("notatki.doc"), "x")
	_main._on_chosen("settings")
	_check(_has("photos"), "the settings offer to choose photos")
	_main._on_chosen("photos")
	_check(_has("photos_pick") and _has("settings"), "the question comes first")
	_main._on_folder_picked(false, [], 0)
	_check(Polish.photos(1) == "1 zdjęcie" and Polish.photos(3) == "3 zdjęcia" and Polish.photos(8) == "8 zdjęć", "photos are counted in good Polish")
	_check(_main.screens.kind() == "photos" and not DirAccess.dir_exists_absolute(target), "leaving the picker changes nothing")
	await _pick(source)
	_check(_main.photo_import.step == PhotoImport.Step.DONE and _main.library.files == (["1.PNG", "2 Żółw.jpg"] as Array[String]), "the photos are in the game")
	_check(_main.library.caption(0) == "Gęś" and _main.photo_import.left_out == 1, "with captions, and HEIC is mentioned")
	_check(DirAccess.get_files_at(target).size() == 3 and DirAccess.get_files_at(source).size() == 5, "nothing else is copied, the source stays")
	_check(FileAccess.get_sha256(target.path_join("1.PNG")) == FileAccess.get_sha256(source.path_join("1.PNG")), "the copies are exact")
	_check(DirAccess.get_directories_at(_photos).size() == 2, "no helper folder is left")
	_back()
	_check(_main.screens.kind() == "settings", "Back returns to the settings")
	_main._on_chosen("photos")
	var empty := _photos.path_join("puste")
	DirAccess.make_dir_recursive_absolute(empty)
	await _pick(empty)
	_check(_main.photo_import.step == PhotoImport.Step.NO_PHOTOS and _main.library.files.size() == 2, "a folder without photos keeps the old ones")
	# A photo that is listed but cannot be read.
	_main.photo_import.start(source, target)
	_main.photo_import.cancel()
	_check(DirAccess.get_files_at(target).size() == 3, "an interrupted copy keeps the old ones")
	_main.photo_import.start(source, target)
	_main._open_photos(PhotoImport.Step.COPYING)
	WorkerThreadPool.wait_for_task_completion(_main.photo_import._task)
	_main.photo_import._files.append({"name": "brak.jpg", "path": source.path_join("brak.jpg"), "size": 1})
	_main.photo_import._task = WorkerThreadPool.add_task(func() -> void: _main.photo_import._ok = _main.photo_import._copy_all())
	await _until_copied()
	_check(_main.photo_import.step == PhotoImport.Step.FAILED and DirAccess.get_files_at(target).size() == 3
		and _main.library.files.size() == 2 and _has("photos_pick"), "an unreadable photo keeps the old ones")
	DirAccess.remove_absolute(source.path_join("2 Żółw.jpg"))
	await _pick(source)
	_check(_main.library.files == (["1.PNG"] as Array[String]), "another choice takes the place of the first")
	DirAccess.rename_absolute(target, target + PhotoImport.OLD)
	DirAccess.make_dir_recursive_absolute(target + PhotoImport.NEW)
	PhotoImport.recover(target)
	_check(DirAccess.get_files_at(target).size() == 2 and DirAccess.get_directories_at(_photos).size() == 3, "a crash in the middle is put right")
	_main._on_chosen("menu")
	_main._on_chosen("continue")
	_main._set_state(2)
	_main._on_chosen("settings")
	_check(not _has("photos"), "photos cannot be changed during a level")
	for folder: String in [source, empty, target]:
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(_photos)


func _pick(folder: String) -> void:
	_main._on_folder_picked(true, [folder], 0)
	if _main.photo_import.step == PhotoImport.Step.COPYING:
		_main.screens.set_progress(0.5)
		_check(_main.screens._status.text == "Skopiowano: 50%", "the progress is shown")
		_back()
		_check(_main.screens.kind() == "photos", "Back does not leave the copying")
	await _until_copied()


func _until_copied() -> void:
	for i in 600:
		if _main.photo_import.step != PhotoImport.Step.COPYING:
			break
		await process_frame
	await _frames(2)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)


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
