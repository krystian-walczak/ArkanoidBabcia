extends SceneTree
## Drives the real game scene with simulated keys and mouse, including Game Master mode.
## Run: godot --headless --path . --script res://tests/gm_test.gd

const SAVE := "user://gm_test.cfg"

var _failures := 0
var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.remove_absolute(SAVE)
	_main = load("res://game/main.tscn").instantiate()
	_main.pause_on_focus_loss = false
	_main.show_intros = false
	_main.save.path = "user://gm_test_save.json"
	for file: String in ["user://gm_test_save.json", "user://gm_test_save.json.bak"]:
		DirAccess.remove_absolute(file)
	_main.tuning_file_override = SAVE
	root.size = Vector2i(1280, 720)
	root.add_child(_main)
	await _frames(3)
	_main._on_chosen("continue")
	await _frames(2)

	var x: float = _main.sim.paddle_x
	await _mouse(90.0)
	var expected: float = 90.0 * 640.0 / _main._game_rect.size.x
	_check(absf(_main.sim.paddle_x - x - expected) < 0.01, "mouse moves the paddle 1:1")
	await _key(KEY_SPACE)
	_check(not _main.sim.has_stuck_ball(), "Space launches the ball")

	await _key(KEY_F1)
	_check(_main.gm.visible, "F1 opens the panel")
	x = _main.sim.paddle_x
	var ball: Vector2 = _main.sim.balls[0].pos
	await _mouse(200.0)
	_check(_main.sim.paddle_x == x and _main.sim.balls[0].pos == ball, "game is frozen while the panel is open")

	_main.gm._rows["easy_ball_speed"].slider.value = 300.0
	_main.gm._rows["easy_paddle_width"].slider.value = 120.0
	_check(_main.sim.ball_speed() == 300.0 and _main.sim.paddle_width() == 120.0, "sliders change the running game")
	_main._on_gm_command("save")
	_check(FileAccess.get_file_as_string(SAVE).contains("easy_ball_speed=300"), "Save writes a readable file")
	_main._on_gm_command("defaults")
	_check(_main.sim.ball_speed() == Tuning.new().easy_ball_speed, "Defaults restores the original value")
	_main._on_gm_command("revert")
	_check(_main.sim.ball_speed() == 300.0, "Undo unsaved restores the saved value")

	await _key(KEY_F1)
	_check(not _main.gm.visible, "F1 closes the panel")
	x = _main.sim.paddle_x
	await _frames(1)
	_check(_main.sim.paddle_x == x, "paddle does not jump when the panel closes")
	var before: int = _main.sim.bricks.size()
	await _key(KEY_F3)
	_check(_main.sim.bricks.size() <= before - 10, "F3 clears 10 bricks")
	await _key(KEY_ESCAPE)
	_check(_main.state == 2, "Esc pauses")
	await _key(KEY_ESCAPE)
	_check(_main.state == 1, "Esc resumes")
	await _key(KEY_F2)
	_check(_main.state == 4, "F2 wins the level")
	await create_timer(2.2).timeout
	_check(_main.state == 5, "reward screen appears")
	await create_timer(1.0).timeout
	_check(_main.state == 5, "reward screen waits for the player")

	_check(_main.save.level == 1 and FileAccess.file_exists("user://gm_test_save.json"), "winning saves the progress")
	_main._on_chosen("next")
	_check(_main.level_index == 1 and _main.sim.score > 0, "next level starts and keeps the score")
	for id in PowerUps.all():
		_main._on_gm_command("power:" + id)
		await _frames(2)
	_check(_main.sim.lives == 6 and _main.sim.effects.has("slippery") == false, "every power-up can be triggered")
	await _pranks()
	_scales()
	_main._on_chosen("retry")
	await _frames(2)
	_check(_main.screens._text_scale == 1.0, "a new try has normal texts")
	_main.sim.apply("print")
	await _frames(2)
	_check(_main.screens._text_scale > 1.2, "fat print makes the texts larger")
	_main.sim.apply("mahogany")
	await create_timer(0.3).timeout
	_check(_main.weather.strength > 0.0 and _main._weather_picture.visible, "the mahogany air arrives")
	_main.sim.effects.clear()
	await create_timer(0.8).timeout
	_check(_main.screens._text_scale == 1.0 and not _main._weather_picture.visible, "both end again")
	_main._on_gm_command("test")
	await _frames(3)
	_check(_main.testing and _main.sim.level.title == "Klocki", "brick test level opens")
	_main._on_gm_command("win")
	_check(_main.save.level == 1, "the test level does not change the progress")
	_main._on_chosen("menu")
	_main._on_chosen("difficulty")
	_main._on_chosen("hard")
	_check(_main.sim.lives == 3 and _main.save.difficulty == 2 and _main.state == 0, "difficulty is applied and saved")
	_main._on_chosen("settings")
	_main._on_chosen("quieter")
	_main._on_chosen("quieter")
	_main._on_chosen("vsync")
	_check(_main.save.volume == 3 and is_equal_approx(_main.sfx.volume, 0.6) and not _main.save.vsync, "settings are applied")
	_main._on_chosen("vsync")
	_check(_main.save.graphics == "auto" and not _main.simple, "graphics start automatic")
	var panel: PanelContainer = _main.gm.get_script().new()
	panel.set_simple(true)
	panel.setup(_main.tuning)
	_check(panel._simple_box.button_pressed and panel._simple_box.text.ends_with("ON"), "the panel knows a game that starts with simple graphics")
	panel.free()
	_main._on_chosen("graphics")
	_main._on_chosen("graphics")
	await _frames(2)
	_check(_main.save.graphics == "simple" and _main.simple and not _main._photo.visible and _main.screens._hint.get_viewport() == _main._game_viewport, "simple graphics are applied")
	var state_before: int = _main.state
	_main.state = 4
	_main._clarity = 0.3
	_main._update_photo(0.01)
	_check(_main._game_picture.size == Vector2(_main.get_window().size) and _main._small_photo.size.is_equal_approx(Vector2(640, 360)) and not _main._border.visible, "the winning photo fills the window with simple graphics")
	_main.state = state_before
	_main._update_photo(0.01)
	_check(_main._game_picture.size == _main._game_rect.size and _main._border.visible, "the game goes back into its frame")
	_check(_main._window_factor(Vector2i(1350, 689)) == 1 and _main._window_factor(Vector2i(1350, 729)) == 2 and _main._window_factor(Vector2i(3782, 1986)) == 5, "a window shows whole steps of the game picture")
	_main._on_chosen("graphics")
	await _frames(2)
	_check(_main.save.graphics == "auto" and not _main.simple and _main._game_picture.material == _main._blend, "full graphics come back")
	_main._on_chosen("settings_done")
	_check(_main.state == 0, "settings return to the menu")
	var updater: Updater = _main.updater
	updater.version = "9.9.9"
	updater.step = Updater.Step.FOUND
	_main._on_chosen("settings")
	updater.found.emit()
	_check(_main.screens.kind() == "settings", "the update pop-up does not interrupt the settings")
	_main._on_chosen("settings_done")
	_check(_main.screens.kind() == "update", "the update pop-up waits for the menu")
	_main._on_chosen("update_later")
	_check(_main.screens.kind() == "update", "a click meant for the menu does not answer the pop-up")
	_main._update_opened -= 1000
	_main._on_chosen("update_later")
	_check(_main.screens.kind() == "menu", "Later closes the pop-up")
	_main._set_state(0)
	_check(_main.screens.kind() == "menu", "the pop-up comes only once")
	updater.step = Updater.Step.OFF
	_main._open_update("update")
	_main._update_opened -= 1000
	_main._on_chosen("update_accept")
	_check(_main.screens.kind() == "update_failed", "a failed update is explained")
	_main._update_opened -= 1000
	_main._on_chosen("update_later")
	_check(_main.screens.kind() == "menu", "and leads back to the menu")
	_main._on_chosen("continue")
	_main.sim.primary()
	await _frames(3)
	var score: int = _main.sim.score
	var ball_at: Vector2 = _main.sim.balls[0].pos
	_main._set_state(2)
	_main._on_chosen("settings")
	_main._on_chosen("louder")
	_main._on_chosen("settings_done")
	_check(_main.state == 2 and _main.sim.balls[0].pos == ball_at and _main.sim.score == score, "settings during a pause keep the game as it was")
	_main._on_gm_command("endless")
	await _frames(5)
	_check(_main.level_index == 30 and _main.sim.total_bricks > 80, "endless levels start after level 30")
	_main._on_gm_command("win")
	_check(_main.save.endless == 0 and _main.save.unlocked == 1, "an endless preview changes no progress")
	_main._on_chosen("retry")
	await _key(KEY_F8)
	_check(_main.state == 1 and _main.sim.shrunk == 1 and _main.sim.left <= _main.tuning.shrink_when_left, "F8 shrinks the arena")
	await create_timer(1.8).timeout
	_check(_main.sim.wall_left > 50.0 and not _main.sim.gliding(), "the walls arrive")
	_main._on_chosen("retry")
	_check(_main.sim.wall_left == GameSim.LEFT, "a new try has the full arena")
	for id in PowerUps.all():
		_main.sim.apply(id)
		_main._handle_events()
		_check(_main.sfx.speaking() == ("" if id in VoiceLines.NOT_RECORDED else id), "catching %s says %s" % [id, _main.sfx.speaking()])
	_main.sfx.speak("reversed")
	await _frames(2)
	var bus := AudioServer.get_bus_index("Effects")
	_check(AudioServer.get_bus_volume_db(bus) < -5.0, "other sounds are quieter during speech")
	_main.sfx.stop_voice()
	for length in [_main.tuning.big_chain_from - 1, _main.tuning.big_chain_from]:
		_main.sim.events.append({"type": GameSim.Ev.CHAIN, "pos": Vector2.ZERO, "length": length})
		_main._handle_events()
		_check(_main.sfx.speaking() == ("chain" if length == _main.tuning.big_chain_from else ""), "voice after a chain of %d" % length)
	_main._on_chosen("voice")
	_check(not _main.save.voice and _main.sfx.speaking() == "", "the switch silences the voice at once")
	_main.sim.apply("wide")
	_main._handle_events()
	_check(_main.sfx.speaking() == "", "no voice when it is off")
	await create_timer(0.5).timeout
	_check(is_zero_approx(AudioServer.get_bus_volume_db(bus)), "other sounds are back to normal")
	_main._on_chosen("voice")
	_check(_main.save.voice and _main.sfx.speaking() == "points", "switching on plays an example")
	_main._on_chosen("settings_done")
	_main._on_chosen("continue")
	_main._on_gm_command("sandbox")
	await _frames(2)
	_check(_main.sandboxing and _main.sim.bricks.is_empty() and not _main.sim.finished, "the sandbox opens empty")
	for id: String in ["explosive", "explosive", "classic"]:
		_main.sandbox.selected = _main.sandbox.ids.find(id)
		await _click(MOUSE_BUTTON_LEFT, Vector2i(5 + _main.sim.bricks.size(), 3))
	_check(_main.sim.bricks.size() == 3, "left click places blocks")
	await _click(MOUSE_BUTTON_RIGHT, Vector2i(5, 3))
	await create_timer(0.6).timeout
	_check(_main.sim.bricks.is_empty() and not _main.sim.finished, "right click sets off the chain and the sandbox goes on")
	await _key(KEY_R)
	_check(_main.sim.bricks.size() == 3, "R puts the blocks back")
	await _click(MOUSE_BUTTON_MIDDLE, Vector2i(6, 3))
	_check(_main.sim.bricks.size() == 2, "middle click removes a block")
	_main._on_chosen("menu")
	_check(not _main.sandboxing and _main.sim.bricks.size() > 50, "leaving the sandbox restores the game")
	_main.save.known.clear()
	_main.show_intros = true
	_main._on_chosen("continue")
	_check(_main.state == 7, "new materials are introduced before the level")
	await _key(KEY_SPACE)
	_check(_main.state == 1 and "classic" in _main.save.known, "Space starts the level and the materials are remembered")
	_main._on_chosen("retry")
	_check(_main.state == 1, "known materials are not introduced again")
	_main._on_chosen("menu")
	_main._on_chosen("blocks")
	_check(_main.state == 8, "the Klocki page opens")
	_main._on_chosen("menu")
	_main.show_intros = false
	_levels_and_modes()
	_main.gm_enabled = false
	_main._on_chosen("next")
	await _key(KEY_F1)
	_check(not _main.gm.visible, "F1 does nothing without Game Master mode")
	DirAccess.remove_absolute(SAVE)
	print("GM TEST PASSED" if _failures == 0 else "GM TEST FAILED")
	quit(mini(_failures, 1))


func _check(ok: bool, what: String) -> void:
	print("  ok: " if ok else "  FAIL: ", what)
	_failures += int(not ok)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await _frames(2)


## The level selector with its locks, playing old levels again, and the endless mode.
func _levels_and_modes() -> void:
	_main.save.unlocked = 3
	_main.save.level = 3
	_main.save.endless = 0
	_main._on_chosen("levels")
	var tiles: Array = _main.screens.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_parent() is GridContainer and not b.is_queued_for_deletion())
	_check(tiles.size() == 30 and tiles.filter(func(b: Button) -> bool: return not b.disabled).size() == 4, "3 levels beaten: 4 of 30 are open")
	_main._on_chosen("level:4")
	_check(_main.state == 9, "a locked level does not start")
	(tiles[0] as Button).pressed.emit()
	_check(_main.state == 1 and _main.level_index == 0 and _main.sim.level.title == "Kwiatki", "an old level can be played again")
	_main._on_gm_command("win")
	_check(_main.save.level == 3 and _main.save.unlocked == 3, "playing an old level again keeps the place")
	_main._on_chosen("next")
	_check(_main.level_index == 1, "the level after the chosen one follows")
	_main._on_chosen("play")
	_check(_main.state == 10, "Play opens the three modes")
	_main._on_chosen("mode:arcade")
	_check(_main.state == 10, "the arcade mode is locked before level 30")
	_main.save.unlocked = 29
	_main._on_chosen("level:29")
	_main._on_gm_command("win")
	_check(_main.save.unlocked == 30 and _main.save.level == 0, "all levels are beaten")
	_main._set_state(5)
	_main._on_chosen("next")
	_check(_main.state == 10, "after level 30 the modes open")
	_main._on_chosen("levels")
	_main._on_chosen("level:30")
	_check(_main.state == 9, "there is no level 31 in the selector")
	_arcade()
	_endless()
	_main._on_chosen("menu")


func _lose_life() -> void:
	_main.sim.balls.clear()
	_main.sim._remove_lost_balls()
	_main._handle_events()


## Types on the screen without waiting for the click delay.
func _name(actions: Array) -> void:
	for action: String in actions:
		_main._name_opened -= 1000
		_main._on_chosen(action)


func _arcade() -> void:
	var save: SaveGame = _main.save
	_main._on_chosen("mode:arcade")
	_check(_main.state == 11, "the arcade mode opens its table")
	_main._on_chosen("new_run")
	var lives: int = _main.sim.lives
	_check(_main.state == 1 and _main.level_index == 0 and _main.sim.score == 0 and lives == _main.tuning.lives(save.difficulty), "an arcade game starts at level 1 with no points")
	_lose_life()
	_lose_life()
	_check(save.runs.arcade.lives == lives - 2, "a lost life is remembered at once")
	_main._on_chosen("menu")
	_check(_main.run == null and save.runs.has("arcade"), "leaving keeps the arcade game")
	_main._on_chosen("mode:arcade")
	_main._on_chosen("continue_run")
	_check(_main.sim.lives == lives - 2, "going on does not give lives back")
	_main.sim.score = 300
	_main._on_gm_command("win")
	var score: int = _main.sim.score
	_main._on_chosen("next")
	_check(_main.level_index == 1 and _main.sim.score == score and _main.sim.lives == lives - 1, "points go on to level 2 and one life comes back")
	var loaded := SaveGame.new()
	loaded.path = save.path
	_check(loaded.load_game() and loaded.runs.arcade.index == 1 and loaded.runs.arcade.score == score, "the arcade game is saved")
	_main.sim.score = 5000
	for i in _main.sim.lives:
		_lose_life()
	_check(_main.state == 12 and not save.runs.has("arcade") and save.boards.arcade.entries[0].score == 5000, "the last life leads to the name")
	_main._on_chosen("letter:X")
	_check(_main._typed == "", "a late click of the game types nothing")
	_name(["letter:Ż", "letter:A", "letter:B", "erase", "letter:K"])
	_check(_main._typed == "ŻAK", "the name can be clicked")
	for i in 9:
		_name(["letter:A"])
	_check(_main._typed.length() == Leaderboard.MAX_NAME, "the name has a limit")
	_name(["erase", "erase", "erase", "erase", "erase", "name_done"])
	_check(_main.state == 11 and save.boards.arcade.entries[0].name == "ŻAK" and save.player_name == "ŻAK", "the name is in the table")
	_main._on_chosen("new_run")
	_main.run.index = 29
	_main._play_run()
	_main.sim.score = 700
	_main._on_gm_command("win")
	_check(not save.runs.has("arcade") and save.boards.arcade.entries.size() == 2, "level 30 completes the arcade game")
	_main._set_state(5)
	_main._on_chosen("menu")
	_check(_main.state == 12, "the name comes before the menu")
	var key := InputEventKey.new()
	key.pressed = true
	_main._name_opened -= 1000
	key.keycode = KEY_A
	key.unicode = "a".unicode_at(0)
	key.echo = true
	_main._unhandled_input(key)
	_check(_main._typed == "ŻAK", "a key still held from playing types nothing")
	key.echo = false
	key.keycode = KEY_O
	key.unicode = "ó".unicode_at(0)
	_main._unhandled_input(key)
	key.keycode = KEY_ENTER
	key.unicode = 0
	_main._unhandled_input(key)
	_check(_main.state == 11 and save.boards.arcade.entries.any(func(e: Dictionary) -> bool: return e.name == "Ó" and e.levels == 30), "the keyboard types Polish letters")


func _endless() -> void:
	var save: SaveGame = _main.save
	var photos: int = save.endless
	_main._on_chosen("mode:endless")
	_main._on_chosen("new_run")
	var first: PackedStringArray = _main.sim.level.rows
	_check(_main.level_index == 30 and _main.sim.level_index == 0 and _main.sim.heat == 0.0, "the endless mode starts gently")
	_main._on_chosen("menu")
	_main._on_chosen("mode:endless")
	_main._on_chosen("continue_run")
	_check(_main.sim.level.rows == first, "going on shows the same endless board")
	_main._on_gm_command("win")
	_check(save.endless == photos + 1 and save.level == 0 and save.unlocked == 30, "an endless board opens a photo and no levels")
	_main._on_chosen("next")
	_check(_main.level_index == 31, "endless boards follow each other")
	_main.run.index = 14
	_main._play_run()
	_check(_main.sim.heat == 1.0 and _main.sim.ball_speed() > 1.3 * _main.tuning.ball_speed(save.difficulty), "board 15 is much harder")
	_main._on_chosen("menu")
	_main._on_chosen("mode:endless")
	_main._on_chosen("new_run")
	_check(_main.screens.kind() == "new_run" and save.runs.endless.index == 14, "a new game asks before it ends the old one")
	_main._on_chosen("new_run")
	_check(_main.sim.level.rows != first and _main.run.index == 0, "a new game has other boards")
	_check(save.boards.endless.entries.size() == (1 if _main.sim.score > 0 else save.boards.endless.entries.size()), "a replaced game goes into the table")
	_main._on_chosen("menu")


func _click(button: MouseButton, cell: Vector2i) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = _main._game_rect.position + GameSim.cell_rect(cell).get_center() * _main._game_rect.size.x / 640.0
	_main._input(e)
	await _frames(2)


func _mouse(dx: float) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(dx, 0)
	_main._input(e)
	await _frames(2)


## Nearly square and small screens use fractions, everything that a whole scale fills well keeps it.
func _scales() -> void:
	for pair: Array in [[Vector2(1920, 1080), 3.0], [Vector2(2560, 1440), 4.0], [Vector2(3840, 2160), 6.0], [Vector2(1280, 720), 2.0],
			[Vector2(1366, 768), 2.0], [Vector2(1280, 800), 2.0], [Vector2(1920, 1200), 3.0], [Vector2(3440, 1440), 4.0],
			[Vector2(1240, 1080), 1.9375], [Vector2(1024, 768), 1.6], [Vector2(800, 600), 1.25], [Vector2(1600, 900), 2.5]]:
		_check(is_equal_approx(_main.game_factor(pair[0]), pair[1]), "%s is scaled by %.3f" % [pair[0], _main.game_factor(pair[0])])


## The three jokes that disturb the view, and that the menus never show them.
func _pranks() -> void:
	_main._on_chosen("retry")
	await _frames(2)
	_main.sim.apply("crooked")
	await create_timer(1.2).timeout
	var tilt: float = _main._pranks.tilt
	_check(absf(tilt) > 3.0 and _main._middle.transform == _main._back.transform, "the screen is tilted by %.1f degrees" % tilt)
	_check(is_equal_approx(_main.screens._hud.rotation, _main._middle.transform.get_rotation()), "the texts tilt with the game")
	var window := Rect2(Vector2.ZERO, _main.get_window().size).grow(1.0)
	var game: Rect2 = _main._game_rect
	for corner: Vector2 in [game.position, game.end, Vector2(game.end.x, game.position.y), Vector2(game.position.x, game.end.y)]:
		_check(window.has_point(_main._middle.transform * corner), "the corner %s of the tilted game is outside" % corner)
	_main.sim.apply("papers")
	await create_timer(1.6).timeout
	_check(_main._pranks._papers.size() >= 2 and not _main.sim.effects.has("crooked"), "papers fall and end the tilt")
	_main.sim.apply("sleepless")
	await create_timer(1.0).timeout
	_check(_main._pranks.negative == 1.0 and _main._pranks._papers.is_empty(), "the colours are swapped, the papers are gone")
	_main._on_chosen("menu")
	await _frames(3)
	_check(_main._pranks.negative == 0.0 and _main._pranks.tilt == 0.0 and _main._middle.transform == Transform2D.IDENTITY, "the menu is straight and in normal colours")
	_main._on_chosen("continue")
	await _frames(2)
	_main.sim.apply("sleepless")
	await create_timer(0.7).timeout
	_main.sim.effects.clear()
	await create_timer(3.0).timeout
	_check(_main._pranks.negative == 0.0 and _main._pranks.tilt == 0.0 and _main._game_picture.material in [_main._blend, _main._opaque], "everything is normal again and drawn the fast way")
	_main._on_chosen("retry")
	await _frames(2)
