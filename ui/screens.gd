class_name Screens
extends Control
## HUD and full-screen menus in native resolution. Sizes are given for 1080p and scaled.

signal chosen(action: String)
signal photo_chosen(position: int)

const PER_PAGE := 6
const BLOCKS_PER_PAGE := 6

## Screens that remember the chosen button for the controller. The others start at the most useful one.
const REMEMBERED: Array[String] = ["menu", "modes", "settings", "pause", "album"]

## Screens that already use the whole width. The others are shown larger on narrow windows, like the nearly square
## second screen of a handheld.
const WIDE: Array[String] = ["levels", "album", "board", "blocks", "reward"]
const NARROW_WINDOW_ZOOM := 1.25

const TEXT := Color("fff8e8")
const INK := Color("0a0a18")

var ui_scale := 1.0
var game_rect := Rect2(0, 0, 1920, 1080)

## The normal font, and the one for "Tłusty wydruk".
var font: Font
var fat_font: Font

var _window := Vector2(1920, 1080)
var _text_scale := 1.0
var _kind := ""
var _data: Dictionary = {}
var _content: Control
var _hud := Control.new()
var _level_label := Label.new()
var _score_label := Label.new()
var _hint := Label.new()
var _message := Label.new()
var _large := false
var _status: Label
var _progress: ProgressBar
var _name_label: Label
var _bar: PanelContainer
## With a controller the buttons can have the focus. With mouse and keyboard they never do.
var _pad := false
var _actions: Dictionary[Button, String] = {}
var _last: Dictionary[String, String] = {}
var _name_help: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hud)
	for label: Label in [_level_label, _score_label, _hint, _message]:
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hud.add_child(label)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func layout(window: Vector2, p_game_rect: Rect2) -> void:
	_window = window
	ui_scale = _scale_for("")
	game_rect = p_game_rect
	theme = _make_theme(fat_font if _text_scale > 1.0 else font)
	_hint.theme = theme
	_message.theme = theme
	var unit := game_rect.size.x / 640.0
	# Font sizes first: a label is never smaller than its text, so the old font would keep it too tall.
	_message.add_theme_font_size_override("font_size", _fs(96 if _large else 64))
	for label: Label in [_level_label, _score_label]:
		# Little room next to the icons.
		label.add_theme_font_size_override("font_size", _px(46 * minf(_text_scale, 1.15)))
	var strip := Vector2(200, 24) * unit
	_level_label.position = game_rect.position + Vector2(10, 0) * unit
	_level_label.size = strip
	_score_label.position = game_rect.position + Vector2(430, 0) * unit
	_score_label.size = strip
	_hint.position = game_rect.position + Vector2(0, 240) * unit
	_hint.size = Vector2(640, 40) * unit
	_message.position = game_rect.position + Vector2(0, 208) * unit
	_message.size = Vector2(640, 34) * unit
	open(_kind, _data)


func _scale_for(kind: String) -> float:
	# Fat texts need the room themselves.
	var zoom := 1.0 if kind == "" or kind in WIDE else maxf(NARROW_WINDOW_ZOOM / _text_scale, 1.0)
	return minf(_window.x / 1920.0 * zoom, _window.y / 1080.0)


## Above 1 all texts are fat and larger.
func set_text_scale(value: float) -> void:
	if value != _text_scale:
		_text_scale = value
		layout(_window, game_rect)


func set_hud(show_it: bool, level_text: String, points: int, hint: String) -> void:
	_hud.visible = show_it
	_level_label.text = level_text
	_score_label.text = Polish.points(points)
	_hint.text = hint


## Tilts the texts around the game together with it. The menus stay straight.
func set_hud_transform(value: Transform2D) -> void:
	_hud.rotation = value.get_rotation()
	_hud.scale = value.get_scale()
	_hud.position = value.origin


func set_message(text: String, good: bool, large: bool = false) -> void:
	if large != _large:
		_large = large
		_message.add_theme_font_size_override("font_size", _fs(96 if large else 64))
	_message.text = text
	_message.modulate = Art.GOOD_LIGHT if good else Art.BAD_LIGHT


## Puts the hint and message on a layer behind the game, so they never cover the ball.
func move_texts_to(layer: Node) -> void:
	for label: Label in [_hint, _message]:
		label.reparent(layer, false)


## Kinds: see the match below, or "" for none.
func open(kind: String, data: Dictionary = {}) -> void:
	var again := kind == _kind
	_remember()
	_actions.clear()
	_kind = kind
	_data = data
	if _content:
		_content.queue_free()
		_content = null
	ui_scale = _scale_for(kind)
	if kind == "":
		return
	_content = Control.new()
	_content.theme = _make_theme(fat_font if _text_scale > 1.0 else font)
	_content.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_content)
	match kind:
		"menu":
			_add_logo(_card("Babci Arkanoid", 110, "", [["Graj", "play"], ["Album ze zdjęciami", "album"], ["Ustawienia", "settings"], ["Koniec", "quit"]]))
		"modes":
			_modes()
		"board":
			_board()
		"name":
			_name_entry()
		"new_run":
			_card("Zacząć od nowa?", 84, "Poprzednia gra trafi do tabeli wyników.", [["Nowa gra", "new_run"], ["Wróć", "mode:" + str(data.mode)]])
		"levels":
			_levels()
		"album":
			_album()
		"settings":
			_settings()
		"blocks":
			_blocks()
		"photos":
			_photos()
		"difficulty":
			_card("Poziom trudności", 84, "", [["Łatwy", "easy"], ["Normalny", "normal"], ["Trudny", "hard"]])
		"pause":
			_card("Pauza", 96, "Gra zostanie zapamiętana." if data.get("run", false) else "", [["Graj dalej", "resume"], ["Ustawienia", "settings"], ["Menu główne", "menu"]])
		"lost":
			_card("Ojej!", 96, "Nic nie szkodzi, spróbujmy jeszcze raz.", [["Jeszcze raz", "retry"], ["Menu główne", "menu"]])
		"reward":
			_reward()
		"update":
			_card("Jest nowa wersja gry!", 84, "Wersja %s. Zdjęcia i postępy zostają." % data.get("version", ""),
				[["Zaktualizuj", "update_accept"], ["Później", "update_later"]])
		"update_running":
			_update_running()
		"update_install":
			_card("Nowa wersja jest pobrana!", 84, "Android zapyta, czy ją zainstalować.\nPotem otwórz grę jeszcze raz.",
				[["Zainstaluj", "update_accept"], ["Później", "update_later"]])
		"update_failed":
			_card("Nie udało się", 84, "Gra działa dalej jak dotąd.", [["Jeszcze raz", "update_accept"], ["Później", "update_later"]]
				if data.get("version", "") != "" else [["Graj dalej", "update_later"]])
	_apply_pad(_last.get(kind, "") if again or kind in REMEMBERED else "")


## Shows or hides the frame around the chosen button.
func set_pad(on: bool) -> void:
	if on == _pad:
		return
	_remember()
	_pad = on
	_apply_pad(_last.get(_kind, ""))


## Moves the frame to the next button in this direction, if there is one.
func move_focus(step: Vector2i) -> void:
	var now := _focused()
	if now == null:
		_apply_pad("")
		return
	var side := SIDE_LEFT if step.x < 0 else (SIDE_RIGHT if step.x > 0 else (SIDE_TOP if step.y < 0 else SIDE_BOTTOM))
	var next := now.find_valid_focus_neighbor(side)
	if next is Button and _actions.has(next as Button):
		next.grab_focus()


func press_focused() -> void:
	var now := _focused()
	if now:
		now.pressed.emit()


func _focused() -> Button:
	for b in _actions:
		if b.has_focus():
			return b
	return null


func _remember() -> void:
	var now := _focused()
	if now:
		_last[_kind] = _actions[now]


func _apply_pad(wanted: String) -> void:
	for b in _actions:
		b.focus_mode = FOCUS_ALL if _pad and not b.disabled else FOCUS_NONE
	if is_instance_valid(_name_help) and _kind == "name":
		_name_help.text = "Wybierz litery, potem Gotowe:" if _pad or Platform.mobile else "Wpisz imię na klawiaturze albo klikaj litery:"
	if not _pad:
		return
	for action: String in [wanted, _first_action()]:
		for b in _actions:
			if _actions[b] == action and not b.disabled:
				b.grab_focus()
				return
	for b in _actions:
		if not b.disabled:
			b.grab_focus()
			return


## The button a controller starts at, or "" for the first one.
func _first_action() -> String:
	match _kind:
		"levels":
			return "level:%d" % mini(_data.get("done", 0), _data.get("count", 1) - 1)
		"new_run":
			# The answer that ends nothing.
			return "mode:" + str(_data.mode)
		"name":
			return "name_done" if _data.get("name", "") != "" else ""
		"settings":
			return "settings_done"
		"reward":
			return "album" if _data.get("album", false) else "next"
		"blocks":
			return "begin" if _data.get("intro", false) else "levels"
		"album":
			return "photo:0"
	return ""


## The brick tulip above the title, in whole multiples so that the pixels stay square.
func _add_logo(box: VBoxContainer) -> void:
	var picture := load("res://assets/logo.png") as Texture2D
	var logo := TextureRect.new()
	logo.texture = picture
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.texture_filter = TEXTURE_FILTER_NEAREST
	logo.custom_minimum_size = picture.get_size() * maxf(1.0, floorf(4.0 * ui_scale + 0.3))
	logo.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(logo)
	box.move_child(logo, 0)


func kind() -> String:
	return _kind


func _update_running() -> void:
	var box := _card("Aktualizacja gry", 84, "", [])
	_add_progress(box)
	var note := _label("Potem Android zapyta, czy zainstalować." if Platform.installs_package() else "Potem gra uruchomi się sama.", 46, TEXT)
	box.add_child(note)
	var stop := _button("Anuluj", "update_later", false)
	stop.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(stop)
	set_progress(0.0)


## Between 0 and 1.
func set_progress(value: float) -> void:
	_progress.value = value
	_status.text = "%s: %d%%" % ["Skopiowano" if _kind == "photos" else "Pobieranie", int(value * 100.0)] if value < 0.95 else "Jeszcze chwilka..."


func _card(title: String, title_size: int, message: String, buttons: Array) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.1, 0.55)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_content.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_content.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _px(12 if _kind == "name" else (20 if _kind in ["menu", "settings"] else 28)))
	panel.add_child(box)
	var heading := _label(title, title_size, Color("ffd23f"))
	box.add_child(heading)
	if message != "":
		box.add_child(_label(message, 52, TEXT))
	for i in buttons.size():
		var b := _button(buttons[i][0], buttons[i][1], i == 0)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(b)
	return box


func _settings() -> void:
	var box := _card("Ustawienia", 84, "", [])
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(20))
	box.add_child(row)
	var volume: int = _data.get("volume", 0)
	row.add_child(_bar_button("–", "quieter", 140, 64))
	# Blocks and a number, so the level is clear without relying on colour.
	var text := _label("Dźwięk: %s" % ("wyłączony" if volume == 0 else "%d z %d" % [volume, SaveGame.MAX_VOLUME]), 52, TEXT)
	text.custom_minimum_size.x = _px(520)
	row.add_child(text)
	row.add_child(_bar_button("+", "louder", 140, 64))
	if _data.get("difficulty", "") != "":
		var difficulty := _button("Poziom trudności: %s" % _data.difficulty, "difficulty", false)
		difficulty.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(difficulty)
	# Side by side, so that everything fits on the screen, also with "Tłusty wydruk".
	var small: Array[Array] = [["Głos robota: %s" % ("tak" if _data.get("voice", true) else "nie"), "voice"]]
	if _data.get("window", true):
		small.append(["Pełny ekran: %s" % ("tak" if _data.get("fullscreen", true) else "nie"), "fullscreen"])
	var graphics: Array = ["Grafika: %s" % _data.get("graphics", ""), "graphics"]
	var lines: Array[Array] = [["Płynny obraz (V-Sync): %s" % ("tak" if _data.get("vsync", true) else "nie"), "vsync"]]
	if _data.has("swap_ab") or small.size() == 1:
		small.append(graphics)
	else:
		lines.append(graphics)
	if _data.has("swap_ab"):
		# Only with a controller.
		small.append(["Zamień A i B: %s" % ("tak" if _data.swap_ab else "nie"), "swap_ab"])
	if _data.get("photos", false):
		small.append(["Wybierz zdjęcia", "photos"])
	for i in range(0, small.size(), 2):
		_side_by_side(box, small.slice(i, i + 2))
	lines.append(["Gotowe", "settings_done"])
	for line in lines:
		var b := _button(line[0], line[1], line[1] == "settings_done")
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(b)
	if _data.get("version", "") != "":
		# In the corner: the card has no room to spare with "Tłusty wydruk".
		var version := _label(_data.version, 30, TEXT)
		version.grow_horizontal = GROW_DIRECTION_BEGIN
		version.grow_vertical = GROW_DIRECTION_BEGIN
		version.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, _px(24))
		_content.add_child(version)


func _add_progress(box: VBoxContainer) -> void:
	_status = _label("", 52, TEXT)
	box.add_child(_status)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.max_value = 1.0
	_progress.step = 0.0
	_progress.custom_minimum_size = Vector2(_px(1000), _px(60))
	_progress.add_theme_stylebox_override("background", _box(Color("20263c"), Color("4a5370"), 0))
	_progress.add_theme_stylebox_override("fill", _box(Color("ffd23f"), Color("fff8e8"), 0))
	box.add_child(_progress)


## Choosing a folder with photos: the question, the copying and the result.
func _photos() -> void:
	match _data.get("step", PhotoImport.Step.IDLE):
		PhotoImport.Step.COPYING:
			_add_progress(_card("Kopiuję zdjęcia...", 84, "To może chwilę potrwać.", []))
		PhotoImport.Step.DONE:
			var text := "Zdjęcia w grze: %d." % _data.get("count", 0)
			if _data.get("left_out", 0) > 0:
				text += "\nPominięte: %d. Gra nie otwiera plików HEIC." % _data.left_out
			_card("Gotowe!", 84, text, [["Dobrze", "settings"]])
		PhotoImport.Step.NO_PHOTOS:
			_card("Brak zdjęć", 84, "W tym folderze nie ma zdjęć, które gra otworzy.\nPotrzebne są pliki JPG, PNG albo WebP.",
				[["Wybierz inny folder", "photos_pick"], ["Wróć", "settings"]])
		PhotoImport.Step.FAILED:
			_card("Nie udało się", 84, "Dotychczasowe zdjęcia zostają bez zmian.", [["Jeszcze raz", "photos_pick"], ["Wróć", "settings"]])
		_:
			_card("Twoje zdjęcia", 84, "Wybierz folder ze zdjęciami. Gra zrobi ich kopię."
				+ ("\nTeraz w grze: %s. Nowe je zastąpią." % Polish.photos(_data.count) if _data.get("count", 0) > 0 else ""),
				[["Wybierz folder", "photos_pick"], ["Wróć", "settings"]])


func _side_by_side(box: VBoxContainer, buttons: Array[Array]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(20))
	box.add_child(row)
	for line in buttons:
		row.add_child(_bar_button(line[0], line[1], 560, 52))


## A bar below the photo. The photo itself moves up, so nothing covers it.
func _reward() -> void:
	_bar = PanelContainer.new()
	_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_bar.grow_vertical = GROW_DIRECTION_BEGIN
	_content.add_child(_bar)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", _px(14))
	_bar.add_child(box)
	var texts := HBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", _px(40))
	box.add_child(texts)
	if _data.get("title", "") != "":
		texts.add_child(_label(_data.title, 64, Color("ffd23f")))
	_status = _label("", 46, TEXT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.max_lines_visible = 2
	_status.custom_minimum_size.y = _px(112)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.clip_text = false
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.size_flags_horizontal = SIZE_EXPAND_FILL
	texts.add_child(_status)
	_write_status(_data.get("caption", ""))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(30))
	box.add_child(row)
	if _data.get("can_save", false):
		row.add_child(_bar_button("Zapisz zdjęcie", "save_photo", 480, 48))
		if _data.get("wallpaper", true):
			row.add_child(_bar_button("Ustaw jako tapetę", "wallpaper", 560, 48))
	if _data.get("album", false):
		row.add_child(_bar_button("Wróć do albumu", "album", 640, 58))
	else:
		row.add_child(_bar_button(_data.get("next", "Następny poziom"), "next", 640, 58))


## All handmade levels on one page. Closed ones show a padlock, completed ones a tick.
func _levels() -> void:
	var back := ColorRect.new()
	back.color = Color("141a34")
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_content.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _px(16))
	_content.add_child(box)
	box.add_child(_label("Wybierz poziom", 72, Color("ffd23f")))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", _px(16))
	grid.add_theme_constant_override("v_separation", _px(14))
	box.add_child(grid)
	for i: int in _data.get("count", 0):
		grid.add_child(_level_tile(i))
	box.add_child(_label("Ukończ poziom, aby otworzyć następny.", 42, TEXT))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(30))
	box.add_child(row)
	row.add_child(_bar_button("Klocki", "blocks", 380, 50))
	row.add_child(_bar_button("Wróć", "modes", 560, 54))


func _level_tile(index: int) -> Button:
	var done: int = _data.get("done", 0)
	var open_now := index <= done
	var b := Button.new()
	_actions[b] = "level:%d" % index
	b.custom_minimum_size = Vector2(_px(292), _px(134))
	b.disabled = not open_now
	b.pressed.connect(func() -> void: chosen.emit("level:%d" % index))
	if index == done:
		# The next level to beat stands out.
		for state: String in ["normal", "hover"]:
			b.add_theme_stylebox_override(state, _box(Color("2f8a45") if state == "normal" else Color("3aa856"), Color("ffd23f"), 20))
	var number := _label(str(index + 1), 60, TEXT if open_now else Color("8a94b4"))
	number.position = Vector2(_px(8), 0)
	number.size = Vector2(_px(92), _px(134))
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(number)
	var picture: Texture2D = _data.pictures[index] if open_now else null
	b.draw.connect(func() -> void:
		var area := Rect2(_px(102), _px(14), _px(176), _px(106))
		if not open_now:
			_draw_padlock(b, area.get_center(), ui_scale)
			return
		# Whole multiples keep the pixels square.
		var size := picture.get_size()
		size *= maxf(1.0, floorf(minf(area.size.x / size.x, area.size.y / size.y)))
		b.draw_texture_rect(picture, Rect2((area.get_center() - size * 0.5).round(), size), false)
		if index < done:
			var tick: PackedVector2Array = []
			for p: Vector2 in [Vector2(16, 108), Vector2(26, 118), Vector2(46, 94)]:
				tick.append(p * ui_scale)
			b.draw_polyline(tick, INK, 14 * ui_scale)
			b.draw_polyline(tick, Color("b8ffd0"), 7 * ui_scale))
	b.texture_filter = TEXTURE_FILTER_NEAREST
	return b


func _draw_padlock(on: Control, center: Vector2, unit: float) -> void:
	var color := Color("8a94b4")
	on.draw_arc(center + Vector2(0, -12) * unit, 15 * unit, PI, TAU, 16, color, 7 * unit)
	on.draw_rect(Rect2(center + Vector2(-24, -12) * unit, Vector2(48, 40) * unit), color)
	on.draw_rect(Rect2(center + Vector2(-4, 0) * unit, Vector2(8, 16) * unit), INK)


## The three ways to play. A locked one says what opens it.
func _modes() -> void:
	var box := _card("Wybierz grę", 84, "", [])
	var done: int = _data.get("done", 0)
	var count: int = _data.get("count", 30)
	var best: Array = _data.get("best", [0, 0])
	var is_open: bool = _data.get("open", false)
	box.add_child(_mode_button("Wybór poziomu", "Ukończone poziomy: %d z %d" % [done, count], "levels", true))
	var arcade := "%d poziomów po kolei, walka o rekord." % count if best[0] == 0 else "Rekord: %s" % Polish.points(best[0])
	box.add_child(_mode_button("Tryb arcade", arcade if is_open else "Najpierw ukończ wszystkie poziomy.", "mode:" + GameRun.ARCADE, is_open))
	box.add_child(_mode_button("Gra bez końca", "Losowe plansze, najtrudniejsza gra." if best[1] == 0 else "Rekord: %s" % Polish.points(best[1]), "mode:" + GameRun.ENDLESS, true))
	var back := _button("Wróć", "menu", false)
	back.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(back)


func _mode_button(title: String, text: String, action: String, is_open: bool) -> Button:
	var b := _button("", action, true)
	b.custom_minimum_size = Vector2(_px(1160), _px(176))
	b.disabled = not is_open
	var texts := VBoxContainer.new()
	texts.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", _px(4))
	texts.mouse_filter = MOUSE_FILTER_IGNORE
	texts.add_child(_label(title, 64, TEXT if is_open else Color("a8b0c4")))
	texts.add_child(_label(text, 40, TEXT if is_open else Color("a8b0c4")))
	b.add_child(texts)
	if not is_open:
		b.draw.connect(func() -> void: _draw_padlock(b, Vector2(76, 92) * ui_scale, ui_scale * 1.3))
	return b


## The best results of a mode and the buttons to play it.
func _board() -> void:
	var back := ColorRect.new()
	back.color = Color(0.08, 0.1, 0.2, 0.94)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_content.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _px(16))
	_content.add_child(box)
	var endless: bool = _data.mode == GameRun.ENDLESS
	box.add_child(_label("Gra bez końca" if endless else "Tryb arcade", 80, Color("ffd23f")))
	var place: int = _data.get("place", -1)
	var score: int = _data.get("score", 0)
	var text := "Losowe plansze, coraz trudniejsze." if endless else "Wszystkie poziomy po kolei."
	if place < 0 and score > 0:
		text = "Twój wynik: %s" % Polish.points(score)
	else:
		text += " Życia przechodzą dalej."
	box.add_child(_label(text, 42, TEXT))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", _px(36))
	grid.add_theme_constant_override("v_separation", _px(2))
	box.add_child(grid)
	var entries: Array = _data.get("entries", [])
	_board_row(grid, ["", "Imię", "Punkty", "Plansze" if endless else "Poziomy", "Trudność"], Color("8fb8ff"))
	for i in Leaderboard.SIZE:
		if i < entries.size():
			var entry: Dictionary = entries[i]
			# The new result has a mark too, not only a colour.
			_board_row(grid, ["> %d." % (i + 1) if i == place else "%d." % (i + 1), entry.name, str(int(entry.score)), str(int(entry.levels)), _data.difficulties[int(entry.difficulty)]],
				Color("ffd23f") if i == place else TEXT)
		else:
			_board_row(grid, ["%d." % (i + 1), "-", "-", "-", "-"], Color("66789f"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(30))
	box.add_child(row)
	var next: int = _data.get("next", 0)
	if next > 0:
		row.add_child(_bar_button("Graj dalej: %s %d" % ["plansza" if endless else "poziom", next], "continue_run", 800, 54))
	row.add_child(_bar_button("Nowa gra", "new_run", 420, 54))
	row.add_child(_bar_button("Wróć", "modes", 340, 54))


func _board_row(grid: GridContainer, texts: Array, color: Color) -> void:
	for i in 5:
		var label := _label(texts[i], 42, color)
		label.custom_minimum_size.x = _px([110, 340, 260, 210, 270][i])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 1 else (HORIZONTAL_ALIGNMENT_CENTER if i == 4 else HORIZONTAL_ALIGNMENT_RIGHT)
		grid.add_child(label)


## Typing the name like in an arcade, with the mouse or the keyboard.
func _name_entry() -> void:
	var box := _card("Brawo! Wszystkie poziomy!" if _data.get("complete", false) else "Koniec gry!", 84, "", [])
	box.add_child(_label("Miejsce %d: %s" % [_data.get("place", 1), Polish.points(_data.get("score", 0))], 54, TEXT))
	_name_help = _label("", 44, TEXT)
	box.add_child(_name_help)
	_name_label = _label("", 90, Color("ffd23f"))
	box.add_child(_name_label)
	set_name_text(_data.get("name", ""))
	var grid := GridContainer.new()
	grid.columns = 12
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", _px(10))
	grid.add_theme_constant_override("v_separation", _px(10))
	box.add_child(grid)
	for letter in Leaderboard.LETTERS:
		grid.add_child(_letter_button(letter, "letter:" + letter))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(30))
	box.add_child(row)
	row.add_child(_bar_button("Usuń literę", "erase", 480, 50))
	row.add_child(_bar_button("Gotowe", "name_done", 560, 60))


func _letter_button(letter: String, action: String) -> Button:
	var b := _button(letter, action, false)
	b.custom_minimum_size = Vector2(_px(104), _px(96))
	b.add_theme_font_size_override("font_size", _fs(54))
	return b


## The places that are still free are shown as lines.
func set_name_text(text: String) -> void:
	_data.name = text
	_name_label.text = text + "_".repeat(Leaderboard.MAX_NAME - text.length())


func _bar_button(text: String, action: String, width: int, font_size: int) -> Button:
	var b := _button(text, action, false)
	b.custom_minimum_size = Vector2(_px(width), _px(110))
	b.add_theme_font_size_override("font_size", _fs(font_size))
	return b


## Shows the result of saving next to the title.
func set_status(text: String, good: bool) -> void:
	if is_instance_valid(_status):
		_write_status(text)
		_status.add_theme_color_override("font_color", Color("b8ffd0") if good else Color("ffc070"))


## Long captions take two lines in slightly smaller letters.
func _write_status(text: String) -> void:
	_status.text = text
	_status.add_theme_font_size_override("font_size", _fs(46 if text.length() <= 42 else 38))


## Height of the bar on the photo screens.
func bar_height() -> float:
	return _bar.get_combined_minimum_size().y if is_instance_valid(_bar) and _kind == "reward" else 0.0


func _album() -> void:
	var back := ColorRect.new()
	back.color = Color("141a34")
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_content.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _px(26))
	_content.add_child(box)
	box.add_child(_label("Album", 84, Color("ffd23f")))
	var pictures: Array = _data.get("pictures", [])
	if pictures.is_empty():
		box.add_child(_label("Ukończ pierwszy poziom,\naby odkryć pierwsze zdjęcie.", 56, TEXT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", _px(34))
	grid.add_theme_constant_override("v_separation", _px(26))
	box.add_child(grid)
	for i in pictures.size():
		var b := Button.new()
		_actions[b] = "photo:%d" % i
		b.custom_minimum_size = Vector2(_px(520), _px(306))
		b.icon = pictures[i]
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if pictures[i] == null:
			b.text = "Chwileczkę..."
		b.pressed.connect(func() -> void: photo_chosen.emit(i))
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(30))
	box.add_child(row)
	var pages: int = _data.get("pages", 1)
	if pages > 1:
		row.add_child(_bar_button("< Wstecz", "album_back", 380, 50))
	row.add_child(_bar_button("Menu główne", "menu", 560, 54))
	if pages > 1:
		row.add_child(_bar_button("Dalej >", "album_forward", 380, 50))


## New materials before a level, or all the discovered ones from the menu.
func _blocks() -> void:
	var intro: bool = _data.get("intro", false)
	var back := ColorRect.new()
	back.color = Color(0.08, 0.1, 0.2, 0.94)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_content.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _px(36))
	_content.add_child(box)
	var ids: Array = _data.get("ids", [])
	var title := "Klocki"
	if intro:
		title = "Nowy klocek!" if ids.size() == 1 else "Nowe klocki!"
	box.add_child(_label(title, 84, Color("ffd23f")))
	if ids.is_empty():
		box.add_child(_label("Zagraj, aby poznać pierwsze klocki.", 56, TEXT))
	var grid := GridContainer.new()
	grid.columns = 1 if ids.size() < 3 else 2
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", _px(34))
	grid.add_theme_constant_override("v_separation", _px(28))
	box.add_child(grid)
	for id: String in ids:
		grid.add_child(_block_card(id))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(30))
	box.add_child(row)
	var pages: int = _data.get("pages", 1)
	if pages > 1:
		row.add_child(_bar_button("< Wstecz", "blocks_back", 380, 50))
	row.add_child(_bar_button("Zaczynamy!" if intro else "Wróć", "begin" if intro else "levels", 560, 54))
	if pages > 1:
		row.add_child(_bar_button("Dalej >", "blocks_forward", 380, 50))


func _block_card(id: String) -> Control:
	var info := Materials.TABLE[id]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(_px(880), _px(196))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _px(30))
	panel.add_child(row)
	var picture := TextureRect.new()
	picture.texture = BlockArt.texture(id, Color(info.color as String))
	picture.texture_filter = TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# A whole multiple of 24x12 keeps the pixels square.
	picture.custom_minimum_size = Vector2(24, 12) * maxi(2, roundi(9 * ui_scale))
	picture.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(picture)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	for line: Array in [[info.name, 52, Color("ffd23f")], [info.text, 40, TEXT]]:
		var label := _label(line[0], line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(label)
	return panel


func _px(value: float) -> int:
	return maxi(1, roundi(value * ui_scale))


## Font size: like _px(), but also larger during "Tłusty wydruk".
func _fs(value: float) -> int:
	return _px(value * _text_scale)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _fs(font_size))
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, action: String, main: bool) -> Button:
	var b := Button.new()
	b.text = text
	_actions[b] = action
	b.custom_minimum_size = Vector2(_px(820 if main else 760), _px(130 if main else 100))
	b.add_theme_font_size_override("font_size", _fs(68 if main else 52))
	b.pressed.connect(func() -> void: chosen.emit(action))
	return b


func _make_theme(base_font: Font) -> Theme:
	var t := Theme.new()
	t.default_font = base_font
	t.default_font_size = _fs(46)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", _px(10))
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.08, 0.1, 0.22, 0.93), Color("66789f"), 40))
	t.set_stylebox("normal", "Button", _box(Color("2c5fc0"), Color("8fb8ff"), 20))
	t.set_stylebox("hover", "Button", _box(Color("3f7ae6"), Color("ffffff"), 20))
	t.set_stylebox("disabled", "Button", _box(Color("20263c"), Color("4a5370"), 20))
	t.set_stylebox("pressed", "Button", _box(Color("1c3f88"), Color("8fb8ff"), 20))
	# A thick frame around the button, so that the choice is clear without relying on colour.
	var frame := _box(Color.TRANSPARENT, Color("ffd23f"), 20)
	frame.draw_center = false
	frame.set_border_width_all(_px(12))
	frame.set_expand_margin_all(_px(10))
	t.set_stylebox("focus", "Button", frame)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Button", Color.WHITE)
	return t


func _box(fill: Color, edge: Color, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(_px(6))
	s.set_content_margin_all(_px(margin))
	return s
