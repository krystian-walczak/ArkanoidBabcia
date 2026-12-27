extends SceneTree
## Plays the real game scene with a simulated controller.
## Run: godot --headless --path . --script res://tests/pad_test.gd
## With a window and "-- C:/folder 1920x1080" it also saves pictures of the frame around the chosen button.

const SAVE := "user://pad_test_%d.json"

var _failures := 0
var _main: Node
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_main = load("res://game/main.tscn").instantiate()
	_main.pause_on_focus_loss = false
	_main.show_intros = false
	_main.save.path = SAVE % OS.get_process_id()
	_main.pictures_folder = ProjectSettings.globalize_path("user://pad_test")
	_main.wallpaper_arguments = ["--check"] as PackedStringArray
	if args.size() == 2:
		_out = args[0]
		root.mode = Window.MODE_WINDOWED
		root.borderless = true
	root.add_child(_main)
	if _out != "":
		root.size = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	await _frames(5)
	await _menus()
	await _play()
	await _names()
	await _settings()
	if _out == "":
		for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1024, 768), Vector2i(3440, 1440)]:
			root.size = size
			await _frames(3)
			await _reach("%dx%d" % [size.x, size.y])
	else:
		await _reach(args[1])
	DirAccess.remove_absolute(_main.save.path)
	DirAccess.remove_absolute(_main.save.path + ".bak")
	print("PAD TEST PASSED" if _failures == 0 else "PAD TEST FAILED")
	quit(mini(_failures, 1))


func _menus() -> void:
	_check(_main.screens._focused() == null, "without a controller no button has a frame")
	await _axis(JOY_AXIS_LEFT_X, 0.15)
	_check(not _main.pad.active, "a resting stick does nothing")
	await _press(JOY_BUTTON_A)
	_check(_main.pad.active and _at() == "play" and _main.state == 0, "the first press only shows the frame")
	await _press(JOY_BUTTON_DPAD_DOWN)
	_check(_at() == "album", "the D-pad moves one step")
	await _press(JOY_BUTTON_DPAD_UP)
	await _axis(JOY_AXIS_LEFT_Y, 0.9)
	_check(_at() == "album", "the stick moves one step")
	await create_timer(0.75).timeout
	_check(_at() == "quit", "holding the stick goes on")
	await _axis(JOY_AXIS_LEFT_Y, 0.0)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(3, 0)
	_main._input(motion)
	_check(_main.pad.active, "a nudge of the mouse changes nothing")
	motion.relative = Vector2(-1280, -666)
	_main._input(motion)
	_check(_main.pad.active, "one jump, as Windows reports for a new window, changes nothing")
	motion.relative = Vector2(12, 0)
	for i in 4:
		_main._input(motion)
	_check(not _main.pad.active and _main.screens._focused() == null, "the mouse takes over")
	await _press(JOY_BUTTON_B)
	_check(_main.pad.active and _at() == "quit", "the frame comes back where it was")
	for i in 3:
		await _press(JOY_BUTTON_DPAD_UP)
	await _press(JOY_BUTTON_A)
	_check(_main.state == 10 and _at() == "levels", "A opens the modes")
	await _press(JOY_BUTTON_A)
	_check(_main.state == 9 and _at() == "level:0", "the levels start at the next one to beat")
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_check(not _at().begins_with("level:") or _at() == "level:0", "a locked level cannot be chosen")
	await _press(JOY_BUTTON_B)
	_check(_main.state == 10, "B goes back")
	await _press(JOY_BUTTON_A)
	await _press(JOY_BUTTON_A)
	_check(_main.state == 1, "A starts the level")


func _play() -> void:
	_check(_main.sim.has_stuck_ball(), "the press that started the level does not launch the ball")
	_check(_main.screens._hint.text.begins_with("Naciśnij"), "the hint speaks about a button")
	var x: float = _main.sim.paddle_x
	await _axis(JOY_AXIS_LEFT_X, -1.0)
	await _frames(5)
	await _axis(JOY_AXIS_LEFT_X, 0.0)
	_check(_main.sim.paddle_x < x, "the stick moves the paddle")
	x = _main.sim.paddle_x
	await _frames(5)
	_check(_main.sim.paddle_x == x, "a released stick stops it")
	await _press(JOY_BUTTON_DPAD_RIGHT, 5)
	_check(_main.sim.paddle_x > x, "the D-pad moves the paddle")
	var pad: Gamepad = _main.pad
	pad._stick.x = 0.5
	var half := pad.stick(0.2, 1.5)
	pad._stick.x = 0.55
	_check(half > 0.1 and half < 0.4 and pad.stick(0.2, 1.5) > half, "half way is slower than full, without steps")
	pad._stick.x = 1.0
	_check(is_equal_approx(pad.stick(0.2, 1.5), 1.0), "the end of the stick is full speed")
	pad._stick.x = 0.0
	for button in Gamepad.FIRE:
		_main._on_gm_command("restart")
		await _press(button)
		_check(not _main.sim.has_stuck_ball(), "button %d launches the ball" % button)
	_main._on_gm_command("restart")
	await _press(JOY_BUTTON_START)
	_check(_main.state == 2 and _at() == "resume", "Start pauses")
	await _press(JOY_BUTTON_START)
	_check(_main.state == 1, "Start goes on")
	await _press(JOY_BUTTON_BACK)
	await _press(JOY_BUTTON_B)
	_check(_main.state == 1, "B leaves the pause")
	_button(JOY_BUTTON_X, true)
	_main._on_pad_connected(0, false)
	_check(_main.state == 2 and not pad.fires(), "an unplugged controller pauses and holds nothing")
	await _press(JOY_BUTTON_A)
	_main._on_gm_command("win")
	_main._set_state(5)
	await _press(JOY_BUTTON_A)
	_check(_main.state == 5, "a press meant for the game does not skip the photo")
	await create_timer(0.7).timeout
	_check(_at() == "next", "the photo starts at the next level")
	await _press(JOY_BUTTON_A)
	_check(_main.state == 1 and _main.level_index == 1, "then A goes on")
	await _press(JOY_BUTTON_START)
	_main._on_chosen("menu")
	_main._on_chosen("album")
	await _frames(2)
	_check(_at() == "photo:0", "the album starts at the first photo")
	await _press(JOY_BUTTON_A)
	_check(_main._album_photo and _at() == "album", "A opens the photo")
	await _press(JOY_BUTTON_B)
	_check(not _main._album_photo and _at() == "photo:0", "B closes it, the frame is still there")
	await _press(JOY_BUTTON_B)
	_check(_main.state == 0, "B leaves the album")


func _names() -> void:
	_main.save.player_name = ""
	_main._on_chosen("mode:endless")
	_main._on_chosen("new_run")
	_main.sim.score = 500
	_main.run.score = 500
	_main._end_run()
	_main._show_result()
	await create_timer(0.7).timeout
	_check(_main.state == 12 and _at().begins_with("letter:"), "the name starts at the letters")
	await _press(JOY_BUTTON_A)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_A)
	_check(_main._typed.length() == 2, "letters can be chosen")
	await _press(JOY_BUTTON_B)
	_check(_main._typed.length() == 1, "B takes a letter back")
	await _press(JOY_BUTTON_START)
	_check(_main.state == 11 and _main.save.player_name.length() == 1, "Start finishes the name")
	_main._on_chosen("menu")


func _settings() -> void:
	_main._on_chosen("settings")
	await _frames(2)
	_check(_at() == "settings_done", "the settings start at the way out")
	await _press(JOY_BUTTON_DPAD_UP)
	_check(_at() == "vsync", "up from there is V-Sync")
	await _press(JOY_BUTTON_A)
	_check(not _main.save.vsync and _at() == "vsync", "a changed setting keeps the frame")
	await _press(JOY_BUTTON_A)
	_main._on_chosen("swap_ab")
	await _press(JOY_BUTTON_B)
	_check(not _main.save.vsync, "after the swap B confirms")
	_main._on_chosen("vsync")
	await _press(JOY_BUTTON_A)
	_check(_main.state == 0 and _main.screens.kind() == "menu", "and A goes back")
	var again := SaveGame.new()
	again.path = _main.save.path
	_check(again.load_game() and again.swap_ab, "the swap is saved")
	_main._on_chosen("swap_ab")
	_main._on_chosen("settings_done")


## Every button that is not disabled can be reached with the D-pad, on every screen.
func _reach(size: String) -> void:
	var runs := {"mode": "endless", "entries": [], "difficulties": ["", "", ""], "next": 4}
	var pictures: Array = []
	pictures.resize(6)
	_main.save.unlocked = 17
	for scale: float in [1.0, _main.tuning.fat_print_factor]:
		for screen: Array in [["menu", {}], ["modes", {"done": 30, "open": true}], ["modes", {"done": 3}], ["board", runs], ["name", {"score": 5}],
				["new_run", {"mode": "endless"}], ["levels", null], ["album", {"pictures": pictures, "pages": 3}],
				["settings", {"volume": 3, "difficulty": "Normalny", "graphics": "automatyczna", "swap_ab": false, "version": "Wersja 1.3.1"}],
				["settings", {"volume": 3, "graphics": "prosta"}], ["settings", {"volume": 0, "graphics": "automatyczna", "swap_ab": true}], ["settings", {"volume": 3, "difficulty": "Normalny", "graphics": "automatyczna", "swap_ab": true, "window": false}], ["settings", {"volume": 3, "difficulty": "Normalny", "graphics": "automatyczna", "swap_ab": true, "window": false, "photos": true, "version": "1"}],
				["photos", {"count": 128}], ["photos", {"step": PhotoImport.Step.DONE, "left_out": 3}], ["photos", {"step": PhotoImport.Step.NO_PHOTOS}],
				["photos", {"step": PhotoImport.Step.FAILED, "count": 1, "a": 1}], ["difficulty", {}], ["pause", {}], ["lost", {}],
				["reward", {"title": "Brawo, Babciu!", "caption": "Lato", "can_save": true}], ["reward", {"album": true, "can_save": true}],
				["blocks", {"ids": ["glass", "wood"], "pages": 2}], ["blocks", {"intro": true, "ids": ["glass"]}], ["update", {}], ["update_install", {}], ["update_failed", {"version": "2.0.0"}]]:
			# "Tłusty wydruk" only lasts while playing: during a pause and in the settings opened from there.
			if scale > 1.0 and (screen[0] not in ["pause", "settings"] or screen[1].has("difficulty")):
				continue
			var screens: Screens = _main.screens
			_main.set_process(false)
			if screen[1] == null:
				_main._open_levels()
			else:
				screens.open(screen[0], screen[1])
			screens.set_text_scale(scale)
			screens.set_pad(true)
			await _frames(3)
			var all: Array[Button] = []
			for b in screens._actions:
				if not b.disabled:
					all.append(b)
			var start := screens._focused()
			var seen: Array[Button] = [start]
			var i := 0
			while i < seen.size():
				for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					seen[i].grab_focus()
					screens.move_focus(step)
					if screens._focused() not in seen:
						seen.append(screens._focused())
				i += 1
			start.grab_focus()
			var lost := all.filter(func(b: Button) -> bool: return b not in seen)
			var name := "%s %s %.1f" % [size, screen[0], scale]
			_check(lost.is_empty(), "%s: all %d buttons can be reached%s" % [name, all.size(), "" if lost.is_empty() else ", not " + str(lost.map(func(b: Button) -> String: return screens._actions[b]))])
			var window := Rect2(Vector2.ZERO, root.size)
			var outside := all.filter(func(b: Button) -> bool: return not window.encloses(b.get_global_rect()))
			_check(outside.is_empty(), "%s: all buttons are on the screen" % name)
			if _out != "":
				await create_timer(0.1).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(_out.path_join("%s_%s_%d_%.1f.png" % [size, screen[0], (screen[1] as Dictionary).size() if screen[1] != null else 0, scale]))
	_main.screens.set_text_scale(1.0)
	_main.set_process(true)
	_main._set_state(0)


func _at() -> String:
	var b: Button = _main.screens._focused()
	return _main.screens._actions[b] if b else ""


func _button(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	_main._input(e)


func _press(button: JoyButton, frames: int = 2) -> void:
	_button(button, true)
	await _frames(frames)
	_button(button, false)
	await _frames(2)


func _axis(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	_main._input(e)
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		_failures += 1
		printerr("  FAIL: ", what)
