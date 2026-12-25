extends Node
## Connects input, simulation, drawing, screens and the Game Master panel.

enum State { MENU, PLAYING, PAUSED, LOST, WINNING, REWARD }

const GAME_SIZE := Vector2(640, 360)
const MAX_FRAME := 0.05
const REWARD_DELAY := 1.8
const SHIPPED_TUNING := "res://data/tuning.cfg"
const LEVEL_DIR := "res://data/levels/"
const TEST_LEVEL := "res://data/test_level.txt"
const MESSAGE_TIME := 2.2
const DIFFICULTIES: Array[String] = ["Łatwy", "Normalny", "Trudny"]

var tuning := Tuning.new()
var sim := GameSim.new()
var save := SaveGame.new()
## The level being played. The brick test level is not part of the progress.
var level_index := 0
var testing := false
var state := State.MENU
var pause_on_focus_loss := true
var gm_enabled := false
## Lets tests save somewhere harmless.
var tuning_file_override := ""
var gm := GmPanel.new()
var screens := Screens.new()
var view := GameView.new()
var sfx := Sfx.new()

var _bot := Bot.new()
var _photo := TextureRect.new()
var _photo_material := ShaderMaterial.new()
var _game_picture := TextureRect.new()
var _border := Control.new()
var _gm_tag := Label.new()
var _font := FontVariation.new()
var _game_rect := Rect2()
var _mouse_move := 0.0
var _key_time := 0.0
var _key_direction := 0.0
var _clarity := 0.0
var _brightness := 0.5
var _win_time := 0.0
var _levels: Array[String] = []
var _message := ""
var _message_good := true
var _message_time := 0.0


func _ready() -> void:
	Input.use_accumulated_input = false
	get_tree().auto_accept_quit = true
	_load_saved_tuning()
	gm_enabled = OS.has_feature("editor") or FileAccess.file_exists(_beside_exe("gamemaster.txt")) \
		or "--gm" in OS.get_cmdline_user_args()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.6
	for file in DirAccess.get_files_at(LEVEL_DIR):
		if file.ends_with(".txt"):
			_levels.append(file)
	_levels.sort()
	save.load_game()
	_build_scene()
	gm.set_difficulty(save.difficulty)
	level_index = save.level
	start_level()
	_set_state(State.MENU)
	get_window().size_changed.connect(_layout)
	_layout()


func _beside_exe(file: String) -> String:
	return OS.get_executable_path().get_base_dir().path_join(file)


func _tuning_file() -> String:
	if tuning_file_override != "":
		return tuning_file_override
	return SHIPPED_TUNING if OS.has_feature("editor") else _beside_exe("tuning.cfg")


func _load_saved_tuning() -> void:
	tuning.load_from(SHIPPED_TUNING)
	tuning.load_from(_tuning_file())


func _build_scene() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(GAME_SIZE)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(view)
	add_child(viewport)

	var back := _layer(-1)
	_photo_material.shader = load("res://photos/reveal_blur.gdshader")
	_photo.material = _photo_material
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_photo)
	_set_photo((load("res://assets/placeholder.png") as Texture2D).get_image())

	var middle := _layer(0)
	_game_picture.texture = viewport.get_texture()
	_game_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_game_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_game_picture)
	_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_border.draw.connect(_draw_border)
	middle.add_child(_border)

	var front := _layer(1)
	front.add_child(screens)
	screens.move_texts_to(back)
	screens.chosen.connect(_on_chosen)
	sfx.tuning = tuning
	add_child(sfx)

	var top := _layer(2)
	_gm_tag.text = "GM: F1"
	_gm_tag.modulate = Color(1, 0.82, 0.25, 0.7)
	_gm_tag.visible = gm_enabled
	top.add_child(_gm_tag)
	gm.visible = false
	gm.setup(tuning)
	gm.command.connect(_on_gm_command)
	top.add_child(gm)


func _layer(index: int) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = index
	add_child(layer)
	return layer


func _set_photo(image: Image) -> void:
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_photo.texture = texture
	_photo_material.set_shader_parameter("photo", texture)


func _layout() -> void:
	var window := Vector2(get_window().size)
	var factor := maxf(1.0, floorf(minf(window.x / GAME_SIZE.x, window.y / GAME_SIZE.y)))
	_game_rect = Rect2(((window - GAME_SIZE * factor) * 0.5).floor(), GAME_SIZE * factor)
	_game_picture.position = _game_rect.position
	_game_picture.size = _game_rect.size
	var photo_size := _photo.texture.get_size()
	var fit := photo_size * minf(window.x / photo_size.x, window.y / photo_size.y)
	_photo.position = ((window - fit) * 0.5).floor()
	_photo.size = fit
	_gm_tag.add_theme_font_override("font", _font)
	_gm_tag.add_theme_font_size_override("font_size", maxi(12, roundi(22 * window.y / 1080.0)))
	_gm_tag.position = Vector2(_game_rect.position.x + 12 * factor, _game_rect.end.y - 14 * factor)
	screens.layout(window, _game_rect, _font)
	gm.layout(window, _font)
	_border.queue_redraw()


## Checkered bevelled border around the playfield on screens that are not a multiple of 640x360.
func _draw_border() -> void:
	var window := Vector2(get_window().size)
	var r := _game_rect
	var areas: Array[Rect2] = [
		Rect2(0, 0, window.x, r.position.y), Rect2(0, r.end.y, window.x, window.y - r.end.y),
		Rect2(0, r.position.y, r.position.x, r.size.y), Rect2(r.end.x, r.position.y, window.x - r.end.x, r.size.y)]
	for area in areas:
		if not area.has_area():
			continue
		_border.draw_rect(area, Color("141a34"))
		var cell := 24.0
		for y in range(floori(area.position.y / cell), ceili(area.end.y / cell)):
			for x in range(floori(area.position.x / cell), ceili(area.end.x / cell)):
				if (x + y) % 2 == 0:
					_border.draw_rect(Rect2(x * cell, y * cell, cell, cell).intersection(area), Color("1c2446"))
	_border.draw_rect(r.grow(2), Color("66789f"), false, 4.0)


func start_level() -> void:
	# Until all levels exist, the game starts over after the last one.
	var file := TEST_LEVEL if testing else LEVEL_DIR + _levels[level_index % _levels.size()]
	sim.start(Level.load_file(file), tuning, gm.difficulty, randi(), save.score,
		0 if testing else level_index)
	_message_time = 0.0
	view.show_sim(sim)
	_clarity = tuning.clarity(0.0)
	_brightness = tuning.photo_brightness
	_mouse_move = 0.0


func _set_state(next: State) -> void:
	state = next
	match next:
		State.MENU:
			screens.open("menu", {"started": save.level > 0, "difficulty": DIFFICULTIES[save.difficulty]})
		State.PAUSED:
			screens.open("pause")
		State.LOST:
			screens.open("lost")
		State.REWARD:
			screens.open("reward", {"caption": "Tu będzie rodzinne zdjęcie"})
		_:
			screens.open("")
	_win_time = 0.0
	_update_mouse()


func _update_mouse() -> void:
	var play := state == State.PLAYING and not gm.visible
	var wanted := Input.MOUSE_MODE_CAPTURED if play else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
	_mouse_move = 0.0
	_key_direction = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_on_focus_loss and state == State.PLAYING and not gm.visible:
		_set_state(State.PAUSED)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if state == State.PLAYING and not gm.visible:
			_mouse_move += (event as InputEventMouseMotion).relative.x
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := event as InputEventKey
		if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
			_toggle_fullscreen()
		elif gm_enabled:
			match key.keycode:
				KEY_F1:
					gm.visible = not gm.visible
					_update_mouse()
				KEY_F2:
					_on_gm_command("win")
				KEY_F3:
					_on_gm_command("clear")
				KEY_F4:
					gm.set_bot(not gm.bot)
				KEY_F5:
					_on_gm_command("restart")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if gm.visible:
			gm.visible = false
			_update_mouse()
		elif state == State.PLAYING:
			_set_state(State.PAUSED)
		elif state == State.PAUSED:
			_set_state(State.PLAYING)
	elif event.is_action_pressed("primary") and state == State.PLAYING and not gm.visible:
		sim.primary()


func _toggle_fullscreen() -> void:
	var w := get_window()
	if w.mode == Window.MODE_WINDOWED:
		w.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	else:
		w.mode = Window.MODE_WINDOWED


func _process(delta: float) -> void:
	var frozen := gm.visible and not gm.run_while_open
	var dt := 0.0 if frozen else minf(delta, MAX_FRAME) * gm.game_speed
	if state == State.PLAYING and dt > 0.0:
		_play(dt)
	elif state == State.WINNING:
		_win_time += dt
		if _win_time >= REWARD_DELAY:
			_set_state(State.REWARD)
	view.animate(dt)
	_update_photo(minf(delta, MAX_FRAME))
	_update_hud()


func _play(dt: float) -> void:
	var move := 0.0
	if gm.bot or gm.visible:
		if sim.has_stuck_ball():
			sim.primary()
		sim.fire()
		move = _bot.paddle_delta(sim, dt)
	else:
		move = _mouse_move * tuning.mouse_sensitivity * GAME_SIZE.x / _game_rect.size.x + _keyboard_move(dt)
		# Holding the button keeps firing, which is easier than fast clicking.
		if Input.is_action_pressed("primary") and not sim.has_stuck_ball():
			sim.fire()
	_mouse_move = 0.0
	_message_time -= dt
	sim.god_mode = gm.endless_lives
	sim.step(dt, move)
	_handle_events()


func _keyboard_move(dt: float) -> float:
	var direction := Input.get_axis("move_left", "move_right")
	if direction != _key_direction:
		_key_direction = direction
		_key_time = 0.0
	_key_time += dt
	var ramp := 1.0 if tuning.key_ramp_time <= 0.0 else minf(_key_time / tuning.key_ramp_time, 1.0)
	return direction * lerpf(tuning.key_start_speed, tuning.key_max_speed, ramp) * dt


func _handle_events() -> void:
	var events := sim.events.duplicate()
	sim.events.clear()
	for e: Dictionary in events:
		match e.type:
			GameSim.Ev.WALL:
				sfx.play("wall", true)
			GameSim.Ev.PADDLE:
				sfx.play("paddle", true)
			GameSim.Ev.LAUNCH:
				sfx.play("launch")
			GameSim.Ev.BRICK:
				sfx.play("brick", true)
				view.brick_broken(e.cell, e.key)
			GameSim.Ev.CRACK:
				sfx.play("tough", true)
			GameSim.Ev.SOLID:
				sfx.play("solid", true)
			GameSim.Ev.EXPLODE:
				sfx.play("explode")
				view.explosion(e.pos)
			GameSim.Ev.LASER:
				sfx.play("laser", true)
			GameSim.Ev.FLOOR:
				sfx.play("wall")
			GameSim.Ev.WARNING:
				sfx.play("warning")
			GameSim.Ev.HELP:
				_show_message("Mała pomoc!", true)
			GameSim.Ev.CAUGHT:
				var good := PowerUps.GOOD.has(e.id)
				sfx.play("life" if e.id == "life" else ("good" if good else "bad"))
				_show_message(PowerUps.LABELS[e.id], good)
			GameSim.Ev.BALL_LOST:
				if sim.lives > 0:
					sfx.play("lost")
			GameSim.Ev.LEVEL_LOST:
				sfx.play("fail")
				_set_state(State.LOST)
			GameSim.Ev.WON:
				sfx.play("win")
				if not testing and not save.complete_level(level_index, sim.score):
					push_warning("Could not save the progress")
				_set_state(State.WINNING)


func _show_message(text: String, good: bool) -> void:
	_message = text
	_message_good = good
	_message_time = MESSAGE_TIME


func _update_photo(dt: float) -> void:
	var won := state == State.WINNING or state == State.REWARD
	var blend := 1.0 - exp(-tuning.reveal_smoothing * dt)
	_clarity = lerpf(_clarity, 1.0 if won else tuning.clarity(sim.progress()), blend)
	_brightness = lerpf(_brightness, 1.0 if won else tuning.photo_brightness, blend)
	if state == State.REWARD:
		_clarity = 1.0
		_brightness = 1.0
	_photo_material.set_shader_parameter("clarity", _clarity if gm.clarity_preview < 0.0 else gm.clarity_preview)
	_photo_material.set_shader_parameter("brightness", _brightness)
	_game_picture.visible = not won
	_border.visible = not won
	_gm_tag.visible = gm_enabled and not won


func _update_hud() -> void:
	var playing := state == State.PLAYING or state == State.PAUSED
	var hint := ""
	if state == State.PLAYING and sim.has_stuck_ball():
		hint = "Kliknij, aby wypuścić piłkę"
	screens.set_hud(playing, "Test" if testing else "Poziom %d" % (level_index + 1), sim.score, hint)
	if not playing:
		screens.set_message("", true)
	elif sim.effects.has("reversed"):
		screens.set_message("↔ Odwrócone sterowanie! %d" % ceili(sim.effects.reversed), false)
	else:
		# The name of the picture is shown until the first launch.
		var title := sim.level.title if state == State.PLAYING and sim.has_stuck_ball() and sim.left == sim.total_bricks else ""
		screens.set_message(_message if _message_time > 0.0 else title, _message_good or _message_time <= 0.0)
	if gm.visible:
		var angle := 0.0
		if not sim.balls.is_empty():
			var d := sim.balls[0].dir
			angle = rad_to_deg(atan2(d.x, absf(d.y)))
		gm.set_status("%d FPS   ball %d px/s at %d deg   bricks %d/%d   photo %d%%" % [Engine.get_frames_per_second(),
			sim.ball_speed(), angle, sim.left, sim.total_bricks, _clarity * 100.0])


func _on_chosen(action: String) -> void:
	sfx.play("click")
	match action:
		"play", "retry", "next":
			if action != "retry":
				testing = false
				level_index = save.level
			start_level()
			_set_state(State.PLAYING)
		"resume":
			_set_state(State.PLAYING)
		"difficulty":
			screens.open("difficulty")
		"easy", "normal", "hard":
			save.difficulty = ["easy", "normal", "hard"].find(action)
			save.save_game()
			gm.set_difficulty(save.difficulty)
			start_level()
			_set_state(State.MENU)
		"menu":
			testing = false
			level_index = save.level
			start_level()
			_set_state(State.MENU)
		"quit":
			get_tree().quit()


func _on_gm_command(id: String) -> void:
	if id.begins_with("power:"):
		if state == State.PLAYING:
			sim.apply(id.trim_prefix("power:"))
			_handle_events()
		return
	match id:
		"save":
			var error := tuning.save_to(_tuning_file())
			if error == OK:
				gm.remember_saved()
				gm.show_message("Saved to %s" % ProjectSettings.globalize_path(_tuning_file()).get_file())
			else:
				gm.show_message("Could not save: %s" % error_string(error))
		"revert":
			tuning.reset()
			_load_saved_tuning()
			gm.show_message("Back to the saved values")
		"defaults":
			tuning.reset()
			gm.show_message("Defaults loaded, not saved yet")
		"restart":
			start_level()
			_set_state(State.PLAYING)
		"previous", "next":
			testing = false
			level_index = maxi(level_index + (1 if id == "next" else -1), 0)
			start_level()
			_set_state(State.PLAYING)
		"test":
			testing = true
			start_level()
			_set_state(State.PLAYING)
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if gm.vsync else DisplayServer.VSYNC_DISABLED)
		"win", "clear", "life":
			if state != State.PLAYING:
				return
			if id == "win":
				sim.win()
			elif id == "life":
				sim.lives += 1
			else:
				for i in mini(10, sim.left):
					if sim.left > 0:
						sim.hit_brick(sim.destructible_cells().pick_random(), true)
				if sim.left == 0:
					sim.win()
			_handle_events()
	gm.refresh()
