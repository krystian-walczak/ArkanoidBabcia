extends Node
## Connects input, simulation, drawing, screens and the Game Master panel.

enum State { MENU, PLAYING, PAUSED, LOST, WINNING, REWARD, ALBUM, INTRO, BLOCKS, LEVELS, MODES, BOARD, NAME }

const GAME_SIZE := Vector2(640, 360)
## A whole scale is used if it fills at least this share of what a free one would.
const WHOLE_SCALE_FROM := 0.9
const MAX_FRAME := 0.05
const REWARD_DELAY := 1.8
## Simple graphics: from this clarity on the winning photo is shown sharp.
const SHARP_FROM := 0.97
const SHIPPED_TUNING := "res://data/tuning.cfg"
const LEVEL_DIR := "res://data/levels/"
const TEST_LEVEL := "res://data/test_level.txt"
const MESSAGE_TIME := 2.2
## The pop-up can appear just when the player clicks something in the menu. Such a click must not start or refuse the update.
const UPDATE_CLICK_DELAY := 600
## The same for the screen after the last life.
const NAME_CLICK_DELAY := 600
## The controller has no pointer, so a button pressed for the game could hit a new screen at once.
const PAD_DELAY := 600
## Some handhelds send Android's Back together with a button of the controller. Only the button counts then.
const BACK_AFTER_PAD := 300
## This much mouse movement in pixels ends the use of the controller.
const MOUSE_WAKE := 24.0
## One event counts for no more than this: Windows reports a huge jump when a window opens or comes to the front.
const MOUSE_WAKE_STEP := 8.0
const PRAISE: Array[String] = ["Brawo, Babciu!", "Wspaniale, Babciu!", "Cudownie, Babciu!", "Pięknie, Babciu!"]
const GRAPHICS_NAMES: Dictionary[String, String] = {"auto": "automatyczna", "full": "pełna", "simple": "prosta"}
## Graphics "cards" that are really the processor. Windows uses the first one when the driver is missing.
const SOFTWARE_ADAPTERS: Array[String] = ["microsoft basic render", "llvmpipe", "softpipe", "swiftshader"]
const DIFFICULTIES: Array[String] = ["Łatwy", "Normalny", "Trudny"]

var tuning := Tuning.new()
var sim := GameSim.new()
var save := SaveGame.new()
## The level being played. From Generator.FIRST on it is an endless level.
## The brick test level is not part of the progress.
var level_index := 0
var testing := false
## The attempt in the arcade or endless mode, or null while playing levels one by one.
var run: GameRun
## Developer sandbox for chain reactions, see game/sandbox.gd.
var sandboxing := false
var sandbox := Sandbox.new()
var library: PhotoLibrary
## Tests set these to keep away from the real folders and the real wallpaper.
var photo_folder := ""
var pictures_folder := ""
## Where the photos chosen on a handheld are copied to.
var import_folder := ""
var wallpaper_arguments: PackedStringArray = []
var state := State.MENU
var pause_on_focus_loss := true
## The cards that introduce new materials. Tests switch them off.
var show_intros := true
var gm_enabled := false
## Lets tests save somewhere harmless.
var tuning_file_override := ""
var gm := GmPanel.new()
var screens := Screens.new()
var view := GameView.new()
var weather := Weather.new()
var sfx := Sfx.new()
var confetti := Confetti.new()
var updater := Updater.new()
## An attempt that has ended and whose result the player has not seen yet: {mode, score, levels, place, complete}
var _result: Dictionary = {}
var _board_mode := GameRun.ARCADE
var _typed := ""
## The suggested name disappears with the first letter.
var _typed_fresh := true
var _name_opened := 0
var _update_offered := false
var _update_opened := 0

var pad := Gamepad.new()
## Mouse movement since the controller was used. A nudge of the table does not count.
var _mouse_wake := 0.0
var _state_opened := 0
var _pad_used := -BACK_AFTER_PAD

var _bot := Bot.new()
var _photo := TextureRect.new()
var _photo_material := ShaderMaterial.new()
var _game_picture := TextureRect.new()
var _weather_picture := TextureRect.new()
var _weather_viewport := SubViewport.new()
var _border := Control.new()
var _blend := CanvasItemMaterial.new()
var _opaque := ShaderMaterial.new()
## The same two for a scale that is not whole, a tilted screen or swapped colours.
var _blend_exact := ShaderMaterial.new()
var _opaque_exact := ShaderMaterial.new()
var _pranks := Pranks.new()
var _middle: CanvasLayer
## Simple graphics: the photo is drawn small, only when it changes, and goes below the blocks in the same 640x360 picture.
## So the screen is filled once, without mixing, instead of twice plus a blur of every pixel.
var simple := false
var _game_viewport := SubViewport.new()
var _back: CanvasLayer
var _small_photo := TextureRect.new()
var _small_viewport := SubViewport.new()
var _small_picture := TextureRect.new()
var _small_texts := Node2D.new()
var _small_drawn := Vector2(-1, -1)
var _small_wait := 0.0
## The winning photo fills the whole window, also with simple graphics.
var _small_wide := false
var _slow_time := 0.0
var _gm_tag := Label.new()
## For the developer texts. The game has its own font, see _pixel_font().
var _font := FontVariation.new()
var _game_rect := Rect2()
var _mouse_move := 0.0
var _key_time := 0.0
var _key_direction := 0.0
var _clarity := 0.0
var _brightness := 0.5
var _win_time := 0.0
var _levels: Array[String] = []
## The photo on screen, and whether its texture has arrived.
var _photo_id := PhotoLibrary.PLACEHOLDER
var _photo_ready := false
var _effect := 0
var _photo_shift := 0.0
var _album_page := 0
var _album_photo := false
var _blocks_page := 0
## Small pictures of the handmade levels for the level selector.
var _level_pictures: Dictionary[int, ImageTexture] = {}
## Where the settings screen returns to.
var _settings_from := State.MENU
var _saving := -1
var photo_import := PhotoImport.new()
var _saving_result := {}
## The next line for the Game Master button.
var _voice_test := 0
var _message := ""
var _message_good := true
var _message_large := false
var _message_time := 0.0


func _ready() -> void:
	if Updater.checked_version() != "":
		_check_update()
		return
	Input.use_accumulated_input = false
	RenderingServer.set_default_clear_color(Color("0d1226"))
	get_tree().auto_accept_quit = true
	get_window().title = "Babci Arkanoid"
	_load_saved_tuning()
	gm_enabled = OS.has_feature("editor") or FileAccess.file_exists(_beside_exe("gamemaster.txt")) \
		or "--gm" in OS.get_cmdline_user_args()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.6
	screens.font = _pixel_font("res://assets/fonts/babcia.ttf")
	screens.fat_font = _pixel_font("res://assets/fonts/babcia_bold.ttf")
	for file in DirAccess.get_files_at(LEVEL_DIR):
		if file.ends_with(".txt"):
			_levels.append(file)
	_levels.sort()
	save.load_game()
	_apply_settings()
	library = PhotoLibrary.new((load("res://assets/placeholder.png") as Texture2D).get_image())
	if photo_folder == "":
		# Development never touches the real folder.
		photo_folder = ProjectSettings.globalize_path("res://dev_photos") if OS.has_feature("editor") else _beside_exe("zdjecia")
	if pictures_folder == "":
		pictures_folder = Platform.pictures_folder()
	if import_folder == "":
		import_folder = _beside_exe("zdjecia")
	if Platform.picks_photos():
		PhotoImport.recover(import_folder)
	library.open(photo_folder)
	pad.swapped = save.swap_ab
	Input.joy_connection_changed.connect(_on_pad_connected)
	_build_scene()
	gm.set_difficulty(save.difficulty)
	level_index = save.level
	get_window().size_changed.connect(_layout)
	_layout()
	start_level()
	_set_state(State.MENU)
	updater.found.connect(_offer_update)
	updater.failed.connect(_open_update.bind("update_failed"))
	updater.ready_to_restart.connect(get_tree().quit)
	updater.installing.connect(_open_update.bind("update_install"))
	add_child(updater)
	if gm_enabled and "--bot" in OS.get_cmdline_user_args():
		# For testing the exported game without anyone at the keyboard.
		pause_on_focus_loss = false
		gm.set_bot(true)
		_on_chosen("continue")


## The pop-up about a new version, only over the main menu and once per start. During a game it waits for the menu.
func _offer_update() -> void:
	if not _update_offered and updater.step == Updater.Step.FOUND and screens.kind() == "menu":
		_update_offered = true
		_open_update("update")


func _open_update(kind: String) -> void:
	_update_opened = Time.get_ticks_msec()
	screens.open(kind, {"version": updater.version})


## An older version has downloaded this one and wants to know if it works. Reads no save and opens no photos.
func _check_update() -> void:
	set_process(false)
	var ok := Updater.checked_version() == Updater.current() and load("res://photos/reveal.gdshader") is Shader \
		and load("res://assets/fonts/babcia.ttf") is FontFile and DirAccess.get_files_at(LEVEL_DIR).size() >= Generator.FIRST
	for file in DirAccess.get_files_at(LEVEL_DIR):
		ok = ok and Level.load_file(LEVEL_DIR + file).errors.is_empty()
	get_tree().quit(Updater.CHECK_OK if ok else 1)


## The game's own font, see tools/make_font.gd. Letters it lacks, for example in captions, come from Godot's font.
func _pixel_font(path: String) -> FontVariation:
	var file := load(path) as FontFile
	file.hinting = TextServer.HINTING_NONE
	file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var font := FontVariation.new()
	font.base_font = file
	font.fallbacks = [ThemeDB.fallback_font]
	return font


func _beside_exe(file: String) -> String:
	return Platform.files_folder().path_join(file)


func _tuning_file() -> String:
	if tuning_file_override != "":
		return tuning_file_override
	return SHIPPED_TUNING if OS.has_feature("editor") else _beside_exe("tuning.cfg")


func _load_saved_tuning() -> void:
	tuning.load_from(SHIPPED_TUNING)
	tuning.load_from(_tuning_file())


func _build_scene() -> void:
	var viewport := _game_viewport
	viewport.size = Vector2i(GAME_SIZE)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_small_viewport.size = Vector2i(GAME_SIZE)
	_small_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_small_photo.material = _photo_material
	_small_photo.texture = PlaceholderTexture2D.new()
	_small_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_small_viewport.add_child(_small_photo)
	add_child(_small_viewport)
	_small_picture.texture = _small_viewport.get_texture()
	viewport.add_child(_small_picture)
	viewport.add_child(_small_texts)
	viewport.add_child(view)
	_pranks.font = screens.font
	# The papers come out from behind the top edge and never cover the level and the points.
	var below_top := Control.new()
	below_top.position = Vector2(0, GameSim.TOP)
	below_top.size = GAME_SIZE - below_top.position
	below_top.clip_contents = true
	below_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pranks.position = -below_top.position
	below_top.add_child(_pranks)
	viewport.add_child(below_top)
	viewport.add_child(sandbox)
	add_child(viewport)

	var back := _layer(-1)
	_back = back
	_photo_material.shader = load("res://photos/reveal.gdshader")
	_photo.material = _photo_material
	# Never put the photo itself here: the filter of this node would replace the one in the
	# shader, and without mipmaps the hidden photo stays far too sharp.
	_photo.texture = PlaceholderTexture2D.new()
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_photo)

	_weather_viewport.size = Vector2i(GAME_SIZE)
	_weather_viewport.transparent_bg = true
	_weather_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_weather_viewport.add_child(weather)
	add_child(_weather_viewport)
	_weather_picture.texture = _weather_viewport.get_texture()
	_weather_picture.visible = false
	back.add_child(_weather_picture)

	var middle := _layer(0)
	_game_picture.texture = viewport.get_texture()
	for picture: TextureRect in [_game_picture, _weather_picture]:
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The viewport already multiplied its colours by their alpha. Doing it again would darken
	# everything see-through.
	_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_game_picture.material = _blend
	_weather_picture.material = _blend
	_opaque.shader = load("res://game/opaque.gdshader")
	_blend_exact.shader = load("res://game/picture.gdshader")
	_opaque_exact.shader = load("res://game/picture_opaque.gdshader")
	_middle = middle
	middle.add_child(_game_picture)
	_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_border.draw.connect(_draw_border)
	middle.add_child(_border)
	middle.add_child(confetti)

	var front := _layer(1)
	front.add_child(screens)
	screens.move_texts_to(back)
	_set_simple(_wants_simple())
	screens.chosen.connect(_on_chosen)
	screens.photo_chosen.connect(_on_photo_chosen)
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


func _wants_simple() -> bool:
	if save.graphics != "auto":
		return save.graphics == "simple"
	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	return SOFTWARE_ADAPTERS.any(func(name: String) -> bool: return adapter.contains(name))


func _set_simple(on: bool) -> void:
	_slow_time = 0.0
	gm.set_simple(on)
	if on == simple:
		return
	simple = on
	_small_picture.visible = on
	_game_viewport.transparent_bg = not on
	if on:
		_weather_picture.reparent(_game_viewport, false)
		_game_viewport.move_child(_weather_picture, _small_picture.get_index() + 1)
	else:
		_weather_picture.reparent(_back, false)
		_back.move_child(_weather_picture, _photo.get_index() + 1)
	screens.move_texts_to(_small_texts if on else _back)
	_layout()


## The safety net of "auto": also a real graphics chip can be too slow.
func _watch_speed(delta: float) -> void:
	if simple or save.graphics != "auto" or state != State.PLAYING or gm.visible:
		_slow_time = 0.0
		return
	_slow_time = _slow_time + delta if delta * 1000.0 > tuning.slow_frame_ms else maxf(_slow_time - delta * 3.0, 0.0)
	if _slow_time >= tuning.slow_frame_time:
		_set_simple(true)


## Draws the small photo again if it looks different now.
func _update_small_photo(delta: float) -> void:
	_small_wait -= delta
	var now := Vector2(_photo_material.get_shader_parameter("clarity"), _brightness)
	var change := (now - _small_drawn).abs()
	if _small_wait > 0.0 or maxf(change.x, change.y) < 0.002:
		return
	_small_drawn = now
	_small_wait = 1.0 / tuning.simple_photo_rate
	_small_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _refresh_small_photo() -> void:
	_small_drawn = Vector2(-1, -1)
	_small_wait = 0.0


func _layer(index: int) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = index
	add_child(layer)
	return layer


func _screen_size() -> Vector2i:
	return get_window().size.max(Vector2i(320, 180))


## Shows a photo as soon as it is loaded. Until then the background stays dark.
func _show_photo(id: int, effect: int) -> void:
	_photo_id = id
	_photo_ready = false
	_effect = effect
	_photo_material.set_shader_parameter("effect", effect)
	_refresh_small_photo()
	library.request(id, _screen_size())
	_take_photo()


func _take_photo() -> void:
	if _photo_ready:
		return
	var texture := library.texture(_photo_id, _screen_size())
	_photo.visible = texture != null
	if texture:
		_photo_ready = true
		_photo_material.set_shader_parameter("photo", texture)
		_refresh_small_photo()


func _preload_next() -> void:
	var next := library.photo_for(_photo_index(1))
	library.keep_only([_photo_id, library.photo_for(_photo_index()), next], _screen_size())
	library.request(next, _screen_size())


## Moves the photo up on the reward screen, so that the bar never covers it.
func _place_photo() -> void:
	var window := Vector2(_screen_size())
	var free := window.y - screens.bar_height()
	var scale := lerpf(1.0, (free - window.y * 0.02) / window.y, _photo_shift)
	_photo.size = window * scale
	_photo.position = Vector2((window.x - _photo.size.x) * 0.5, window.y * 0.01 * _photo_shift).round()


## Screen pixels for one game pixel. A whole number keeps every pixel equal, but on small or nearly square screens it
## can waste half of the space. Then the game fills the width or height, see picture.gdshaderinc.
static func game_factor(window: Vector2) -> float:
	var full := minf(window.x / GAME_SIZE.x, window.y / GAME_SIZE.y)
	var whole := floorf(full)
	return whole if whole >= full * WHOLE_SCALE_FROM else maxf(full, 0.1)


func _layout() -> void:
	var window := Vector2(get_window().size)
	var factor := game_factor(window)
	var size := (GAME_SIZE * factor).floor()
	_game_rect = Rect2(((window - size) * 0.5).floor(), size)
	_weather_picture.position = Vector2.ZERO if simple else _game_rect.position
	_weather_picture.size = GAME_SIZE if simple else _game_rect.size
	_small_texts.scale = Vector2.ONE / factor
	_small_texts.position = -_game_rect.position / factor
	_place_game_picture()
	_place_photo()
	_gm_tag.add_theme_font_override("font", _font)
	_gm_tag.add_theme_font_size_override("font_size", maxi(12, roundi(22 * window.y / 1080.0)))
	_gm_tag.position = Vector2(_game_rect.position.x + 12 * factor, _game_rect.end.y - 14 * factor)
	screens.layout(window, _game_rect)
	gm.layout(window, _font)
	if library.texture(_photo_id, _screen_size()) == null:
		_show_photo(_photo_id, _effect)
	if state == State.ALBUM and not _album_photo:
		_open_album()
	_border.queue_redraw()


func _place_game_picture() -> void:
	var window := Vector2(get_window().size)
	var part := Rect2(Vector2.ZERO, window) if _small_wide else _game_rect
	_game_picture.position = part.position
	_game_picture.size = part.size
	# The same part of the photo as in the full picture.
	_small_photo.position = -part.position * GAME_SIZE / part.size
	_small_photo.size = window * GAME_SIZE / part.size
	_dress_picture()
	_refresh_small_photo()


## Chooses how the game picture is copied to the screen. The plain ways are the fastest and enough for most of the time.
func _dress_picture() -> void:
	var factor := _game_picture.size / GAME_SIZE
	var exact := _small_wide or (factor == factor.floor() and _pranks.tilt == 0.0)
	var negative := _pranks.negative
	for picture: TextureRect in [_game_picture, _weather_picture]:
		# With simple graphics the weather is already inside the game picture.
		var inside := picture == _weather_picture and simple
		var special := not inside and (not exact or negative > 0.0)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if inside or exact else CanvasItem.TEXTURE_FILTER_LINEAR
		if simple and not inside:
			picture.material = _opaque_exact if special else _opaque
		else:
			picture.material = _blend_exact if special else _blend
	for material: ShaderMaterial in [_blend_exact, _opaque_exact]:
		material.set_shader_parameter("sharp", Vector2.ZERO if exact else factor)
		material.set_shader_parameter("invert", negative)
	# With simple graphics the photo is part of the game picture, which swaps all colours at once.
	_photo_material.set_shader_parameter("invert", 0.0 if simple else negative)


## The jokes that disturb the view. They belong to the running game: menus stay straight and in their own colours.
func _update_pranks(dt: float) -> void:
	var before := Vector2(_pranks.tilt, _pranks.negative)
	if state == State.PLAYING:
		_pranks.animate(dt, sim.effects, tuning)
	elif state != State.PAUSED:
		_pranks.clear()
	if before == Vector2(_pranks.tilt, _pranks.negative):
		return
	var window := Vector2(get_window().size)
	var turned := _pranks.transform_for(window, _game_rect.size)
	_back.transform = turned
	_middle.transform = turned
	screens.set_hud_transform(turned)
	_dress_picture()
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
		_border.draw_rect(area, _pranks.color(Color("141a34")))
		var cell := 24.0
		for y in range(floori(area.position.y / cell), ceili(area.end.y / cell)):
			for x in range(floori(area.position.x / cell), ceili(area.end.x / cell)):
				if (x + y) % 2 == 0:
					_border.draw_rect(Rect2(x * cell, y * cell, cell, cell).intersection(area), _pranks.color(Color("1c2446")))
	_border.draw_rect(r.grow(2), _pranks.color(Color("66789f")), false, 4.0)


func _is_endless() -> bool:
	return level_index >= Generator.FIRST


## The endless mode shows new photos in every attempt, so they do not depend on the board.
func _photo_index(ahead: int = 0) -> int:
	return (Generator.FIRST + save.endless if run and run.is_endless() else level_index) + ahead


func _make_level() -> Level:
	if testing:
		return Level.load_file(TEST_LEVEL)
	if _is_endless():
		var level := Generator.make(level_index, tuning, absi(hash([run.level_seed if run else 0, level_index])))
		if level:
			return level
		push_warning("No generated level for %d, using a handmade one" % level_index)
	return Level.load_file(LEVEL_DIR + _levels[level_index % _levels.size()])


func start_level(in_sandbox: bool = false) -> void:
	sandboxing = in_sandbox
	sandbox.visible = in_sandbox
	sandbox.sim = sim
	var level := Level.new() if in_sandbox else _make_level()
	# The endless mode begins as gently as level 1.
	sim.start(level, tuning, run.difficulty if run else gm.difficulty, randi(), run.score if run else save.score,
		0 if testing else (level_index - Generator.FIRST if _is_endless() else level_index))
	sim.sandbox = in_sandbox
	if run:
		run.apply(sim)
	_message_time = 0.0
	weather.strength = 0.0
	_pranks.stop()
	confetti.clear()
	view.show_sim(sim)
	_clarity = tuning.clarity(0.0)
	_brightness = tuning.photo_brightness
	_mouse_move = 0.0
	var index := 0 if testing else _photo_index()
	_show_photo(library.photo_for(index), library.effect_for(index))
	_preload_next()


func _set_state(next: State) -> void:
	state = next
	_state_opened = Time.get_ticks_msec()
	_photo_shift = 0.0
	_album_photo = false
	match next:
		State.MENU:
			screens.open("menu")
			_offer_update()
		State.PAUSED:
			screens.open("pause", {"run": run != null})
		State.LOST:
			screens.open("lost")
		State.REWARD:
			screens.open("reward", {"title": _praise(), "caption": library.caption(_photo_id),
				"next": ("Wyniki" if not _result.is_empty() else "Dalej") if level_index == Generator.FIRST - 1 else ("Następna plansza" if _is_endless() else "Następny poziom"),
				"can_save": library.original(_photo_id) != "", "wallpaper": Platform.sets_wallpaper()})
		State.ALBUM:
			_open_album()
		State.INTRO:
			screens.open("blocks", {"intro": true, "ids": _new_materials()})
		State.BLOCKS:
			_open_blocks()
		State.LEVELS:
			_open_levels()
		State.MODES:
			screens.open("modes", {"done": save.unlocked, "count": Generator.FIRST, "open": save.arcade_open(),
				"best": GameRun.MODES.map(func(mode: String) -> int: return int(save.boards[mode].entries[0].score) if not save.boards[mode].entries.is_empty() else 0)})
		State.BOARD:
			_open_board()
		State.NAME:
			_typed = save.player_name
			_typed_fresh = true
			_name_opened = Time.get_ticks_msec()
			screens.open("name", {"complete": _result.complete, "place": int(_result.place) + 1, "score": _result.score, "name": _typed})
		_:
			screens.open("")
	_win_time = 0.0
	_update_mouse()


## Materials of this level that the player has not met yet, at most one screen of them.
func _new_materials() -> Array[String]:
	var ids: Array[String] = []
	for id in Materials.all():
		if id not in save.known and sim.bricks.values().any(func(b: GameSim.Block) -> bool: return b.id == id):
			ids.append(id)
	return ids.slice(0, Screens.BLOCKS_PER_PAGE)


func _begin_playing() -> void:
	_set_state(State.INTRO if show_intros and not testing and not _new_materials().is_empty() else State.PLAYING)


func _open_blocks() -> void:
	var ids := Materials.all().filter(func(id: String) -> bool: return id in save.known)
	var pages := maxi(1, ceili(float(ids.size()) / Screens.BLOCKS_PER_PAGE))
	_blocks_page = posmod(_blocks_page, pages)
	screens.open("blocks", {"ids": ids.slice(_blocks_page * Screens.BLOCKS_PER_PAGE, (_blocks_page + 1) * Screens.BLOCKS_PER_PAGE), "pages": pages})


func _open_levels() -> void:
	var pictures: Array[ImageTexture] = []
	for i in mini(save.unlocked + 1, Generator.FIRST):
		if not _level_pictures.has(i):
			_level_pictures[i] = ImageTexture.create_from_image(Level.load_file(LEVEL_DIR + _levels[i]).thumbnail())
		pictures.append(_level_pictures[i])
	screens.open("levels", {"pictures": pictures, "done": save.unlocked, "count": Generator.FIRST})


func _open_board() -> void:
	var saved: GameRun = save.runs.get(_board_mode)
	screens.open("board", {"mode": _board_mode, "entries": save.boards[_board_mode].entries, "difficulties": DIFFICULTIES,
		"next": saved.index + 1 if saved else 0, "place": _result.get("place", -1), "score": _result.get("score", 0)})


## Puts the attempt into the table at once, so the result is safe even if the game is closed before the name is typed.
func _end_run() -> void:
	_result = {"mode": run.mode, "score": run.score, "levels": run.index, "complete": run.is_complete()}
	_result.place = save.finish_run(run)
	run = null


func _show_result() -> void:
	_board_mode = _result.mode
	_set_state(State.NAME if _result.place >= 0 else State.BOARD)


func _play_run() -> void:
	testing = false
	level_index = run.level_index()
	start_level()
	_begin_playing()


func _type(letter: String) -> void:
	if _typed_fresh:
		_typed = ""
	_typed_fresh = false
	if _typed.length() < Leaderboard.MAX_NAME and (letter != " " or (_typed != "" and not _typed.ends_with(" "))):
		_typed += letter
	screens.set_name_text(_typed)


func _praise() -> String:
	if not testing and level_index == Generator.FIRST - 1:
		return "Brawo! Wszystkie obrazki!"
	return PRAISE[level_index % PRAISE.size()]


func _update_mouse() -> void:
	var play := state == State.PLAYING and not gm.visible and not sandboxing
	var wanted := Input.MOUSE_MODE_CAPTURED if play and Platform.captures_mouse() else (Input.MOUSE_MODE_HIDDEN if pad.active else Input.MOUSE_MODE_VISIBLE)
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
	_mouse_move = 0.0
	_key_direction = 0.0


func _use_pad(on: bool) -> void:
	_mouse_wake = 0.0
	if pad.active != on:
		pad.active = on
		screens.set_pad(on)
		_update_mouse()


func _on_pad_connected(_device: int, connected: bool) -> void:
	pad.release()
	if not connected and pad.active and state == State.PLAYING and not gm.visible:
		_set_state(State.PAUSED)
	if screens.kind() == "settings":
		_open_settings()


## Everything a controller does except moving, which is read once a frame.
func _pad_event(event: InputEvent) -> void:
	if not pad.handle(event) or gm.visible:
		return
	_pad_used = Time.get_ticks_msec()
	var woke := not pad.active
	_use_pad(true)
	if not event is InputEventJoypadButton:
		return
	var button := (event as InputEventJoypadButton).button_index
	if state == State.PLAYING:
		if button == JOY_BUTTON_START or button == JOY_BUTTON_BACK:
			_set_state(State.PAUSED)
		elif button in Gamepad.FIRE:
			sim.primary()
		return
	# The first press only shows where the frame is.
	if woke or screens.kind() == "" or Time.get_ticks_msec() - _state_opened < (PAD_DELAY if state in [State.REWARD, State.LOST, State.NAME, State.INTRO] else 0):
		return
	if pad.is_confirm(button):
		screens.press_focused()
	elif state == State.NAME:
		if button == JOY_BUTTON_START:
			_on_chosen("name_done")
		elif pad.is_back(button):
			_on_chosen("erase")
	elif pad.is_back(button) or (button == JOY_BUTTON_START and screens.kind() in ["pause", "blocks"]):
		_go_back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_system_back()
	# Android sends the second one when the screen is switched off or another app comes to the front.
	var left := what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED
	if left:
		pad.release()
	if left and pause_on_focus_loss and state == State.PLAYING and not gm.visible:
		_set_state(State.PAUSED)


## The Back button or gesture of Android.
func _on_system_back() -> void:
	if Time.get_ticks_msec() - _pad_used < BACK_AFTER_PAD:
		return
	if gm.visible:
		gm.visible = false
		_update_mouse()
	elif screens.kind() == "menu":
		get_tree().quit()
	else:
		_go_back()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_pad_event(event)
		# Godot would move the focus a second time.
		get_viewport().set_input_as_handled()
		return
	if pad.active:
		if event is InputEventMouseMotion:
			_mouse_wake += minf((event as InputEventMouseMotion).relative.length(), MOUSE_WAKE_STEP)
		if _mouse_wake > MOUSE_WAKE or ((event is InputEventMouseButton or event is InputEventKey) and event.is_pressed()):
			_use_pad(false)
	if sandboxing and state == State.PLAYING and not gm.visible:
		var at := (get_viewport().get_mouse_position() if not event is InputEventMouse else (event as InputEventMouse).position)
		if sandbox.handle(event, (_middle.transform.affine_inverse() * at - _game_rect.position) * GAME_SIZE.x / _game_rect.size.x):
			get_viewport().set_input_as_handled()
			return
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
				KEY_F6:
					_on_gm_command("bounces")
				KEY_F7:
					_on_gm_command("sandbox")
				KEY_F8:
					_on_gm_command("shrink")


## Esc, or B on a controller.
func _go_back() -> void:
	if screens.kind() == "settings":
		_on_chosen("settings_done")
	elif screens.kind() == "photos":
		if photo_import.step != PhotoImport.Step.COPYING:
			_on_chosen("settings")
	elif screens.kind() == "difficulty":
		_on_chosen("settings")
	elif state == State.PLAYING:
		_set_state(State.PAUSED)
	elif state == State.PAUSED:
		_set_state(State.PLAYING)
	elif state == State.ALBUM:
		_on_chosen("album" if _album_photo else "menu")
	elif state == State.BLOCKS:
		_on_chosen("levels")
	elif screens.kind() == "new_run":
		_on_chosen("mode:" + _board_mode)
	elif state == State.LEVELS or state == State.BOARD:
		_on_chosen("modes")
	elif state == State.MODES:
		_on_chosen("menu")
	elif state == State.INTRO:
		_on_chosen("begin")
	elif screens.kind().begins_with("update"):
		_on_chosen("update_later")


## Typing the name on the keyboard. The letters on the screen do the same. A key that is held down does not repeat its
## letter: it can still be A or D from moving the paddle.
func _name_key(event: InputEventKey) -> void:
	var letter := char(event.unicode).to_upper() if event.unicode >= 32 else ""
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		if not event.echo:
			_on_chosen("name_done")
	elif event.keycode == KEY_BACKSPACE:
		_on_chosen("erase")
	elif letter != "" and not event.echo and (letter in Leaderboard.LETTERS or letter in " 0123456789"):
		_on_chosen("letter:" + letter)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.NAME:
		if event is InputEventKey and event.pressed and not gm.visible:
			_name_key(event)
		return
	if event.is_action_pressed("pause"):
		if gm.visible:
			gm.visible = false
			_update_mouse()
		else:
			_go_back()
	elif event.is_action_pressed("primary") and state == State.INTRO and event is InputEventKey:
		_on_chosen("begin")
	elif event.is_action_pressed("primary") and state == State.PLAYING and not gm.visible:
		sim.primary()


func _toggle_fullscreen() -> void:
	if not Platform.has_window():
		return
	var w := get_window()
	save.fullscreen = w.mode == Window.MODE_WINDOWED
	if save.fullscreen:
		w.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	else:
		_open_window()
	save.save_game()


## A window in the middle of the screen, as large as the whole steps of the game picture allow.
func _open_window() -> void:
	get_window().mode = Window.MODE_WINDOWED
	var frame := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var screen := DisplayServer.window_get_current_screen()
	var area := DisplayServer.screen_get_usable_rect(screen)
	var factor := _window_factor(area.size - frame)
	if factor < 2:
		# On a small laptop the taskbar may cover the edge below the paddle. That is better than a tiny game.
		area = Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen))
		factor = _window_factor(area.size - frame)
	if factor < 1:
		return
	var inside := Vector2i(GAME_SIZE) * factor
	var corner := DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
	get_window().size = inside
	get_window().position = area.position + (area.size - frame - inside) / 2 + corner


func _window_factor(free: Vector2i) -> int:
	return floori(minf(free.x / GAME_SIZE.x, free.y / GAME_SIZE.y))


## The window starts in full screen, so only the other choice needs a change.
func _apply_settings() -> void:
	sfx.volume = float(save.volume) / SaveGame.MAX_VOLUME
	sfx.voice_on = save.voice
	gm.vsync = save.vsync
	if not save.vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if not save.fullscreen and Platform.has_window():
		_open_window()


func _open_settings() -> void:
	var data := {"volume": save.volume, "vsync": save.vsync, "fullscreen": save.fullscreen, "voice": save.voice,
		"graphics": GRAPHICS_NAMES[save.graphics], "window": Platform.has_window(),
		# Another difficulty restarts the level, so it cannot be changed during a pause.
		"difficulty": DIFFICULTIES[save.difficulty] if _settings_from == State.MENU else "",
		"version": updater.describe()}
	# Other photos during a level would change the one behind the bricks.
	data.photos = Platform.picks_photos() and _settings_from == State.MENU
	if pad.active or not Input.get_connected_joypads().is_empty():
		data.swap_ab = save.swap_ab
	screens.open("settings", data)


func _process(delta: float) -> void:
	if pad.active and state != State.PLAYING and screens.kind() != "" and not gm.visible:
		var step := pad.menu_step(delta)
		if step != Vector2i.ZERO:
			screens.move_focus(step)
	var frozen := gm.visible and not gm.run_while_open
	var dt := 0.0 if frozen else minf(delta, MAX_FRAME) * gm.game_speed
	if state == State.PLAYING and dt > 0.0:
		_play(dt)
	elif state == State.INTRO and gm.bot:
		_on_chosen("begin")
	elif state == State.WINNING:
		_win_time += dt
		if _win_time >= REWARD_DELAY:
			_set_state(State.REWARD)
	view.animate(dt)
	_update_weather(dt)
	_update_pranks(dt)
	if library.poll():
		_take_photo()
		if state == State.ALBUM and not _album_photo:
			_open_album()
	_finish_saving()
	_watch_import()
	_update_photo(minf(delta, MAX_FRAME))
	_watch_speed(delta)
	_update_hud()
	if screens.kind() == "update_running":
		screens.set_progress(updater.progress())


func _play(dt: float) -> void:
	var move := 0.0
	if gm.bot or gm.visible:
		if sim.has_stuck_ball():
			sim.primary()
		sim.fire()
		move = _bot.paddle_delta(sim, dt)
	else:
		move = _mouse_move * tuning.mouse_sensitivity * GAME_SIZE.x / _game_rect.size.x + _keyboard_move(dt) \
			+ pad.stick(tuning.stick_dead_zone, tuning.stick_curve) * tuning.stick_max_speed * dt
		# Holding the button keeps firing, which is easier than fast clicking.
		if (Input.is_action_pressed("primary") or pad.fires()) and not sim.has_stuck_ball() and not sandboxing:
			sim.fire()
	_mouse_move = 0.0
	_message_time -= dt
	sim.god_mode = gm.endless_lives
	sim.step(dt, move)
	_handle_events()


func _update_weather(dt: float) -> void:
	weather.animate(dt, sim.effects.has("mahogany"))
	var on := weather.strength > 0.0 and view.visible
	_weather_picture.visible = on
	_weather_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _keyboard_move(dt: float) -> float:
	var direction := clampf(Input.get_axis("move_left", "move_right") + pad.d_pad(), -1.0, 1.0)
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
				view.paddle_hit(e)
			GameSim.Ev.LAUNCH:
				sfx.play("launch")
			GameSim.Ev.BRICK:
				sfx.play_block(e.block.id, e.step, false)
				view.brick_broken(e.cell, e.block, e.step > 0)
			GameSim.Ev.CRACK:
				sfx.play_block(e.block.id, e.step, true)
				view.brick_cracked(e.cell, e.block)
			GameSim.Ev.SOLID:
				sfx.play_block(e.block.id, 0, false)
				view.debris(e.cell, e.block, 0.6)
			GameSim.Ev.EFFECT:
				view.reaction(e)
				if e.kind == "steam":
					sfx.play("steam", true)
			GameSim.Ev.MELT:
				sfx.play_block("ice", 1, false)
				view.brick_cracked(e.cell, e.block)
			GameSim.Ev.HONEY:
				sfx.play("m_honey")
			GameSim.Ev.CHAIN:
				if e.length == tuning.big_chain_from:
					sfx.speak("chain")
				if e.length >= tuning.chain_label_from:
					_show_message("Wielka reakcja!" if e.length >= tuning.big_chain_from else "Reakcja x%d!" % e.length, true, true)
			GameSim.Ev.CHAIN_END:
				if e.length >= tuning.chain_label_from:
					sfx.play("combo", false, 1.12 if e.length >= tuning.big_chain_from else 1.0)
			GameSim.Ev.LASER:
				sfx.play("laser", true)
			GameSim.Ev.FLOOR:
				sfx.play("wall")
			GameSim.Ev.WARNING:
				sfx.play("warning")
			GameSim.Ev.SHRINK:
				sfx.play("shrink")
				view.arena_shrinks()
				_show_message("Plansza się zmniejsza!", true)
			GameSim.Ev.FADE:
				view.steel_fades(e.cell, e.block)
			GameSim.Ev.HELP:
				_show_message("Mała pomoc!", true)
			GameSim.Ev.CAUGHT:
				var good := PowerUps.GOOD.has(e.id)
				view.sparkle(good)
				sfx.play("life" if e.id == "life" else ("good" if good else "bad"))
				if e.limit:
					_show_message(PowerUps.AT_LIMIT[e.id], good)
				else:
					sfx.speak(e.id)
					_show_message(PowerUps.LABELS[e.id], good)
			GameSim.Ev.BALL_LOST:
				if sim.lives > 0:
					sfx.play("lost")
					if run:
						run.life_lost(sim)
						save.save_game()
			GameSim.Ev.LEVEL_LOST:
				sfx.play("fail")
				if run:
					run.score = sim.score
					_end_run()
					_show_result()
				else:
					_set_state(State.LOST)
			GameSim.Ev.WON:
				sfx.play("win")
				if not testing and not _save_win():
					push_warning("Could not save the progress")
				_set_state(State.WINNING)
				confetti.burst(tuning.confetti_pieces)


func _save_win() -> bool:
	if run:
		run.level_won(sim)
		if run.is_complete():
			_end_run()
			return true
		return save.complete_run_level(run)
	# Endless boards without an attempt are only a preview in Game Master mode.
	return true if _is_endless() else save.complete_level(level_index, sim.score)


func _show_message(text: String, good: bool, large: bool = false) -> void:
	_message_large = large
	_message = text
	_message_good = good
	_message_time = MESSAGE_TIME


func _update_photo(dt: float) -> void:
	var won := state == State.WINNING or state == State.REWARD or state == State.ALBUM
	var blend := 1.0 - exp(-tuning.reveal_smoothing * dt)
	_clarity = lerpf(_clarity, 1.0 if won else tuning.clarity(0.0 if sandboxing else sim.progress()), blend)
	_brightness = lerpf(_brightness, 1.0 if won else tuning.photo_brightness, blend)
	if state == State.REWARD or state == State.ALBUM:
		_clarity = 1.0
		_brightness = 1.0
		if _photo_shift < 1.0:
			_photo_shift = 1.0 if _album_photo else minf(_photo_shift + dt * 3.0, 1.0)
	_place_photo()
	_photo_material.set_shader_parameter("clarity", _clarity if gm.clarity_preview < 0.0 else gm.clarity_preview)
	_photo_material.set_shader_parameter("brightness", _brightness)
	view.visible = not won
	# With simple graphics the winning photo clears in the small picture, and the sharp one takes over at the end.
	var game_on := not won or (simple and state == State.WINNING and _clarity < SHARP_FROM)
	if _small_wide != (won and game_on):
		_small_wide = won and game_on
		_place_game_picture()
	if simple and won and not game_on:
		_photo_material.set_shader_parameter("clarity", 1.0)
	_game_picture.visible = game_on
	_game_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if game_on else SubViewport.UPDATE_DISABLED
	_border.visible = not won
	_photo.visible = _photo_ready and not (simple and game_on)
	if simple:
		_small_picture.visible = _photo_ready
		if game_on:
			_update_small_photo(dt)
	_gm_tag.visible = gm_enabled and not won


func _update_hud() -> void:
	var playing := state == State.PLAYING or state == State.PAUSED
	var hint := ""
	screens.set_text_scale(tuning.fat_print_factor if playing and sim.effects.has("print") else 1.0)
	if state == State.PLAYING and sim.has_stuck_ball() and not sandboxing:
		hint = "Naciśnij przycisk, aby wypuścić piłkę" if pad.active else ("Dotknij, aby wypuścić piłkę" if Platform.mobile else "Kliknij, aby wypuścić piłkę")
	screens.set_hud(playing, "Test" if testing else ("Plansza %d" % (level_index - Generator.FIRST + 1) if _is_endless() else ("Arcade: %d z %d" % [level_index + 1, Generator.FIRST] if run else "Poziom %d" % (level_index + 1))), sim.score, hint)
	if not playing:
		screens.set_message("", true)
	elif sim.effects.has("reversed"):
		screens.set_message("↔ Odwrócone sterowanie! %d" % ceili(sim.effects.reversed), false)
	else:
		# The name of the picture is shown until the first launch.
		var title := sim.level.title if not sandboxing and state == State.PLAYING and sim.has_stuck_ball() and sim.left == sim.total_bricks else ""
		screens.set_message(_message if _message_time > 0.0 else title, _message_good or _message_time <= 0.0, _message_large and _message_time > 0.0)
	if gm.visible:
		var angle := 0.0
		if not sim.balls.is_empty():
			var d := sim.balls[0].dir
			angle = rad_to_deg(atan2(d.x, absf(d.y)))
		gm.set_status("%d FPS   ball %d px/s at %d deg   bricks %d/%d   photo %d%%" % [Engine.get_frames_per_second(),
			sim.ball_speed(), angle, sim.left, sim.total_bricks, _clarity * 100.0])


func _on_chosen(action: String) -> void:
	sfx.play("click")
	if action.begins_with("level:"):
		var wanted := int(action.trim_prefix("level:"))
		if wanted <= save.unlocked and wanted < Generator.FIRST:
			_play_level(wanted)
		return
	if action.begins_with("mode:"):
		var wanted_mode := action.trim_prefix("mode:")
		if wanted_mode == GameRun.ENDLESS or save.arcade_open():
			_board_mode = wanted_mode
			_result = {}
			_set_state(State.BOARD)
		return
	if state == State.NAME:
		_on_name_chosen(action)
		return
	match action:
		"play", "modes":
			_set_state(State.MODES)
		"continue":
			_play_level(save.level)
		"new_run":
			# An unfinished attempt goes into the table before a new one replaces it.
			if save.runs.has(_board_mode):
				if screens.kind() != "new_run":
					screens.open("new_run", {"mode": _board_mode})
					return
				save.finish_run(save.runs[_board_mode])
			run = GameRun.create(_board_mode, save.difficulty, tuning)
			save.runs[_board_mode] = run
			save.save_game()
			_result = {}
			_play_run()
		"continue_run":
			run = save.runs.get(_board_mode)
			_result = {}
			if run:
				_play_run()
		"next":
			if not _result.is_empty():
				_show_result()
			elif run:
				_play_run()
			elif not testing and level_index == Generator.FIRST - 1:
				_set_state(State.MODES)
			else:
				_play_level(save.level if testing else level_index + 1)
		"retry":
			start_level()
			_begin_playing()
		"levels":
			_set_state(State.LEVELS)
		"begin":
			for id in _new_materials():
				save.known.append(id)
			save.save_game()
			_begin_playing()
		"blocks":
			_set_state(State.BLOCKS)
		"blocks_back", "blocks_forward":
			_blocks_page += 1 if action == "blocks_forward" else -1
			_open_blocks()
		"resume":
			_set_state(State.PLAYING)
		"album":
			_set_state(State.ALBUM)
		"album_back", "album_forward":
			_album_page += 1 if action == "album_forward" else -1
			_open_album()
		"save_photo", "wallpaper":
			_start_saving(action == "wallpaper")
		"difficulty":
			screens.open("difficulty")
		"settings":
			_settings_from = state
			_open_settings()
		"photos":
			_open_photos(PhotoImport.Step.IDLE)
		"photos_pick":
			DisplayServer.file_dialog_show("Wybierz folder ze zdjęciami", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_DIR, [], _on_folder_picked)
		"settings_done":
			_set_state(_settings_from)
		"quieter", "louder":
			save.volume = clampi(save.volume + (1 if action == "louder" else -1), 0, SaveGame.MAX_VOLUME)
			sfx.volume = float(save.volume) / SaveGame.MAX_VOLUME
			save.save_game()
			# An example at the new volume.
			sfx.play("m_classic")
			_open_settings()
		"voice":
			save.voice = not save.voice
			sfx.voice_on = save.voice
			save.save_game()
			# An example, or silence at once.
			if save.voice:
				sfx.speak("points")
			else:
				sfx.stop_voice()
			_open_settings()
		"fullscreen":
			_toggle_fullscreen()
			_open_settings()
		"vsync":
			save.vsync = not save.vsync
			gm.vsync = save.vsync
			_on_gm_command("vsync")
			save.save_game()
			_open_settings()
		"graphics":
			save.graphics = SaveGame.GRAPHICS[(SaveGame.GRAPHICS.find(save.graphics) + 1) % SaveGame.GRAPHICS.size()]
			_set_simple(_wants_simple())
			save.save_game()
			_open_settings()
		"swap_ab":
			save.swap_ab = not save.swap_ab
			pad.swapped = save.swap_ab
			save.save_game()
			_open_settings()
		"easy", "normal", "hard":
			save.difficulty = ["easy", "normal", "hard"].find(action)
			save.save_game()
			gm.set_difficulty(save.difficulty)
			start_level()
			_open_settings()
		"menu":
			if state == State.REWARD and not _result.is_empty():
				# The name first.
				_show_result()
				return
			_result = {}
			run = null
			testing = false
			level_index = save.level
			start_level()
			_set_state(State.MENU)
		"update_accept", "update_later":
			if Time.get_ticks_msec() - _update_opened < UPDATE_CLICK_DELAY:
				return
			if action == "update_later":
				updater.cancel()
				_set_state(State.MENU)
			elif updater.step == Updater.Step.READY:
				updater.install()
			else:
				screens.open("update_running", {"version": updater.version})
				updater.accept()
		"quit":
			get_tree().quit()


func _on_name_chosen(action: String) -> void:
	if Time.get_ticks_msec() - _name_opened < NAME_CLICK_DELAY:
		return
	if action.begins_with("letter:"):
		_type(action.trim_prefix("letter:"))
	elif action == "erase":
		_typed = _typed.left(-1)
		_typed_fresh = false
		screens.set_name_text(_typed)
	elif action == "name_done":
		save.rename(_result.mode, _result.place, _typed)
		_set_state(State.BOARD)


func _play_level(index: int) -> void:
	run = null
	testing = false
	level_index = index
	start_level()
	_begin_playing()


## Photos of completed levels from both modes, each photo once.
func _album_ids() -> Array[int]:
	var ids: Array[int] = []
	for i: int in range(save.unlocked) + range(Generator.FIRST, Generator.FIRST + save.endless):
		var id := library.photo_for(i)
		if id not in ids:
			ids.append(id)
	return ids


func _open_album() -> void:
	var ids := _album_ids()
	var pages := maxi(1, ceili(float(ids.size()) / Screens.PER_PAGE))
	_album_page = posmod(_album_page, pages)
	var pictures: Array = []
	for id in ids.slice(_album_page * Screens.PER_PAGE, (_album_page + 1) * Screens.PER_PAGE):
		library.request(id, PhotoLibrary.THUMBNAIL)
		pictures.append(library.texture(id, PhotoLibrary.THUMBNAIL))
	screens.open("album", {"pictures": pictures, "pages": pages})


func _on_photo_chosen(at: int) -> void:
	sfx.play("click")
	_album_photo = true
	var id := _album_ids()[_album_page * Screens.PER_PAGE + at]
	library.keep_only([id], _screen_size())
	_show_photo(id, 0)
	screens.open("reward", {"caption": library.caption(_photo_id), "can_save": library.original(_photo_id) != "", "wallpaper": Platform.sets_wallpaper(), "album": true})


## Saving runs on a worker thread, so the game never freezes.
func _start_saving(wallpaper: bool) -> void:
	if _saving != -1:
		return
	screens.set_status("Chwileczkę...", true)
	var id := _photo_id
	var screen := DisplayServer.screen_get_size(DisplayServer.get_primary_screen()).max(Vector2i(640, 360))
	_saving = WorkerThreadPool.add_task(func() -> void:
		if wallpaper:
			var helper := ProjectSettings.globalize_path("res://release/ArkanoidBabcia/tapeta.exe") if OS.has_feature("editor") \
				else _beside_exe("tapeta.exe")
			_saving_result = PhotoExport.set_wallpaper(library.composed(id, screen), helper,
				ProjectSettings.globalize_path("user://tapeta"), wallpaper_arguments)
		else:
			_saving_result = PhotoExport.save_copy(library.original(id), pictures_folder, Platform.pictures_name()))


func _open_photos(step: PhotoImport.Step) -> void:
	screens.open("photos", {"step": step, "count": library.files.size(), "left_out": photo_import.left_out})


func _on_folder_picked(ok: bool, paths: PackedStringArray, _filter: int) -> void:
	if not ok or paths.is_empty() or screens.kind() != "photos" or photo_import.step == PhotoImport.Step.COPYING:
		return
	photo_import.start(paths[0], import_folder)
	_open_photos(photo_import.step)


func _watch_import() -> void:
	if photo_import.step != PhotoImport.Step.COPYING:
		return
	if screens.kind() == "photos":
		screens.set_progress(photo_import.progress())
	if not photo_import.poll():
		return
	if photo_import.step == PhotoImport.Step.DONE:
		library.finish()
		photo_import.accept()
	if photo_import.step == PhotoImport.Step.DONE:
		photo_folder = import_folder
		library.open(photo_folder)
		_album_page = 0
		_show_photo(library.photo_for(_photo_index()), library.effect_for(_photo_index()))
	sfx.play("good" if photo_import.step == PhotoImport.Step.DONE else "bad")
	_open_photos(photo_import.step)


func _finish_saving() -> void:
	if _saving != -1 and WorkerThreadPool.is_task_completed(_saving):
		WorkerThreadPool.wait_for_task_completion(_saving)
		_saving = -1
		screens.set_status(_saving_result.text, _saving_result.ok)
		sfx.play("good" if _saving_result.ok else "bad")


func _exit_tree() -> void:
	if _saving != -1:
		WorkerThreadPool.wait_for_task_completion(_saving)
	photo_import.cancel()
	library.finish()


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
			run = null
			level_index = maxi(level_index + (1 if id == "next" else -1), 0)
			start_level()
			_set_state(State.PLAYING)
		"bounces":
			view.show_bounces = not view.show_bounces
		"endless":
			testing = false
			run = null
			level_index = maxi(level_index + 1, Generator.FIRST)
			start_level()
			_set_state(State.PLAYING)
		"effect":
			_show_photo(_photo_id, (_effect + 1) % PhotoLibrary.EFFECTS)
		"intro":
			# Shows the cards of this level again.
			for block: GameSim.Block in sim.bricks.values():
				save.known.erase(block.id)
			_set_state(State.INTRO)
		"all_blocks":
			# Not saved until the next real save.
			save.known = Materials.all()
			_set_state(State.BLOCKS)
		"sandbox":
			testing = true
			run = null
			start_level(true)
			gm.visible = false
			_set_state(State.PLAYING)
		"test":
			testing = true
			run = null
			start_level()
			_set_state(State.PLAYING)
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if gm.vsync else DisplayServer.VSYNC_DISABLED)
		"graphics":
			# Not saved, like the other choices of this panel.
			_set_simple(gm.simple)
		"voice":
			var line: String = VoiceLines.TEXT.keys()[_voice_test % VoiceLines.TEXT.size()]
			_voice_test += 1
			sfx.speak(line)
			gm.show_message("%s: %s" % [line, VoiceLines.TEXT[line]])
		"arcade":
			# Without beating the 30 levels first.
			_board_mode = GameRun.ARCADE
			_result = {}
			run = null
			_set_state(State.BOARD)
		"game_over":
			if run and state == State.PLAYING:
				sim.lives = 1
				sim.balls.clear()
				sim._remove_lost_balls()
				_handle_events()
			else:
				gm.show_message("Only in an arcade or endless game")
		"update":
			_set_state(State.MENU)
			_open_update("update")
		"win", "clear", "life", "shrink":
			if state != State.PLAYING:
				return
			if id == "win":
				sim.win()
			elif id == "shrink":
				sim.shrink_now()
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
