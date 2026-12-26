class_name Screens
extends Control
## HUD and full-screen menus in native resolution. Sizes are given for 1080p and scaled.

signal chosen(action: String)
signal photo_chosen(position: int)

const PER_PAGE := 6
const BLOCKS_PER_PAGE := 6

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
var _bar: PanelContainer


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
	ui_scale = minf(window.x / 1920.0, window.y / 1080.0)
	game_rect = p_game_rect
	theme = _make_theme(fat_font if _text_scale > 1.0 else font)
	_hint.theme = theme
	_message.theme = theme
	var unit := game_rect.size.x / 640.0
	var strip := Vector2(200, 24) * unit
	_level_label.position = game_rect.position + Vector2(10, 0) * unit
	_level_label.size = strip
	_score_label.position = game_rect.position + Vector2(430, 0) * unit
	_score_label.size = strip
	_hint.position = game_rect.position + Vector2(0, 240) * unit
	_hint.size = Vector2(640, 40) * unit
	_message.position = game_rect.position + Vector2(0, 208) * unit
	_message.size = Vector2(640, 34) * unit
	_message.add_theme_font_size_override("font_size", _fs(96 if _large else 64))
	for label: Label in [_level_label, _score_label]:
		# Little room next to the icons.
		label.add_theme_font_size_override("font_size", _px(46 * minf(_text_scale, 1.15)))
	open(_kind, _data)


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


func set_message(text: String, good: bool, large: bool = false) -> void:
	if large != _large:
		_large = large
		_message.add_theme_font_size_override("font_size", _fs(96 if large else 64))
	_message.text = text
	_message.modulate = Color("b8ffd0") if good else Color("ffc070")


## Puts the hint and message on a layer behind the game, so they never cover the ball.
func move_texts_to(layer: CanvasLayer) -> void:
	for label: Label in [_hint, _message]:
		label.reparent(layer, false)


## Kinds: see the match below, or "" for none.
func open(kind: String, data: Dictionary = {}) -> void:
	_kind = kind
	_data = data
	if _content:
		_content.queue_free()
		_content = null
	if kind == "":
		return
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_content)
	match kind:
		"menu":
			var level: int = data.get("level", 0)
			var endless: int = data.get("endless", 0)
			_card("Arkanoid Babci", 110, "", [["Graj dalej: poziom %d" % level if level > 0 else "Graj", "play"], ["Wybór poziomu", "levels"],
				["Gra bez końca: plansza %d" % (endless + 1) if endless > 0 else "Gra bez końca", "endless"],
				["Album ze zdjęciami", "album"], ["Ustawienia", "settings"], ["Koniec", "quit"]])
		"levels":
			_levels()
		"album":
			_album()
		"settings":
			_settings()
		"blocks":
			_blocks()
		"difficulty":
			_card("Poziom trudności", 84, "", [["Łatwy", "easy"], ["Normalny", "normal"], ["Trudny", "hard"]])
		"pause":
			_card("Pauza", 96, "", [["Graj dalej", "resume"], ["Ustawienia", "settings"], ["Menu główne", "menu"]])
		"lost":
			_card("Ojej!", 96, "Nic nie szkodzi, spróbujmy jeszcze raz.", [["Jeszcze raz", "retry"], ["Menu główne", "menu"]])
		"reward":
			_reward()
		"update":
			_card("Jest nowa wersja gry!", 84, "Wersja %s. Zdjęcia i postępy zostają." % data.get("version", ""),
				[["Zaktualizuj", "update_accept"], ["Później", "update_later"]])
		"update_running":
			_update_running()
		"update_failed":
			_card("Nie udało się", 84, "Gra działa dalej jak dotąd.", [["Jeszcze raz", "update_accept"], ["Później", "update_later"]]
				if data.get("version", "") != "" else [["Graj dalej", "update_later"]])


func kind() -> String:
	return _kind


func _update_running() -> void:
	var box := _card("Aktualizacja gry", 84, "", [])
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
	var note := _label("Potem gra uruchomi się sama.", 46, TEXT)
	box.add_child(note)
	var stop := _button("Anuluj", "update_later", false)
	stop.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(stop)
	set_progress(0.0)


## Between 0 and 1.
func set_progress(value: float) -> void:
	_progress.value = value
	_status.text = "Pobieranie: %d%%" % int(value * 100.0) if value < 0.95 else "Jeszcze chwilka..."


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
	box.add_theme_constant_override("separation", _px(20 if _kind in ["menu", "settings"] else 28))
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
	for line: Array in [["Głos robota: %s" % ("tak" if _data.get("voice", true) else "nie"), "voice"], ["Pełny ekran: %s" % ("tak" if _data.get("fullscreen", true) else "nie"), "fullscreen"],
			["Płynny obraz (V-Sync): %s" % ("tak" if _data.get("vsync", true) else "nie"), "vsync"], ["Gotowe", "settings_done"]]:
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
	row.add_child(_bar_button("Menu główne", "menu", 560, 54))


func _level_tile(index: int) -> Button:
	var done: int = _data.get("done", 0)
	var open_now := index <= done
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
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
		b.focus_mode = FOCUS_NONE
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
	b.focus_mode = FOCUS_NONE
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
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(state, "Button", Color.WHITE)
	return t


func _box(fill: Color, edge: Color, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(_px(6))
	s.set_content_margin_all(_px(margin))
	return s
