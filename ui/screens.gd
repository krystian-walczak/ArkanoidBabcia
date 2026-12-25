class_name Screens
extends Control
## HUD and full-screen menus in native resolution. Sizes are given for 1080p and scaled.

signal chosen(action: String)

const TEXT := Color("fff8e8")
const INK := Color("0a0a18")

var ui_scale := 1.0
var game_rect := Rect2(0, 0, 1920, 1080)

var _kind := ""
var _data: Dictionary = {}
var _content: Control
var _hud := Control.new()
var _level_label := Label.new()
var _score_label := Label.new()
var _hint := Label.new()
var _message := Label.new()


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


func layout(window: Vector2, p_game_rect: Rect2, base_font: Font) -> void:
	ui_scale = minf(window.x / 1920.0, window.y / 1080.0)
	game_rect = p_game_rect
	theme = _make_theme(base_font)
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
	_message.add_theme_font_size_override("font_size", _px(64))
	open(_kind, _data)


func set_hud(show_it: bool, level_text: String, points: int, hint: String) -> void:
	_hud.visible = show_it
	_level_label.text = level_text
	_score_label.text = Polish.points(points)
	_hint.text = hint


func set_message(text: String, good: bool) -> void:
	_message.text = text
	_message.modulate = Color("b8ffd0") if good else Color("ffc070")


## Puts the hint and message on a layer behind the game, so they never cover the ball.
func move_texts_to(layer: CanvasLayer) -> void:
	for label: Label in [_hint, _message]:
		label.reparent(layer, false)


## Kinds: "menu", "pause", "difficulty", "lost", "reward" or "" for none.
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
			_card("Arkanoid Babci", 110, "", [["Graj dalej" if data.get("started", false) else "Graj", "play"],
				["Poziom trudności: %s" % data.get("difficulty", ""), "difficulty"], ["Koniec", "quit"]])
		"difficulty":
			_card("Poziom trudności", 84, "", [["Łatwy", "easy"], ["Normalny", "normal"], ["Trudny", "hard"]])
		"pause":
			_card("Pauza", 96, "", [["Graj dalej", "resume"], ["Menu główne", "menu"]])
		"lost":
			_card("Ojej!", 96, "Nic nie szkodzi, spróbujmy jeszcze raz.", [["Jeszcze raz", "retry"], ["Menu główne", "menu"]])
		"reward":
			_reward(data.get("caption", ""))


func _card(title: String, title_size: int, message: String, buttons: Array) -> void:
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
	box.add_theme_constant_override("separation", _px(28))
	panel.add_child(box)
	var heading := _label(title, title_size, Color("ffd23f"))
	if _kind == "menu":
		# The pixel font is decorative only: its G looks like a B.
		heading.add_theme_font_override("font", load("res://assets/fonts/PixelifySans.ttf"))
	box.add_child(heading)
	if message != "":
		box.add_child(_label(message, 52, TEXT))
	for i in buttons.size():
		var b := _button(buttons[i][0], buttons[i][1], i == 0)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(b)


## A low bar, so the photo stays visible.
func _reward(caption: String) -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	panel.grow_vertical = GROW_DIRECTION_BEGIN
	_content.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _px(40))
	panel.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	var title := _label("Brawo, Babciu!", 80, Color("ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texts.add_child(title)
	if caption != "":
		var line := _label(caption, 44, TEXT)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		texts.add_child(line)
	var next := _button("Następny poziom", "next", true)
	next.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(next)


func _px(value: float) -> int:
	return maxi(1, roundi(value * ui_scale))


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _px(font_size))
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, action: String, main: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(_px(820 if main else 760), _px(130 if main else 100))
	b.add_theme_font_size_override("font_size", _px(68 if main else 52))
	b.pressed.connect(func() -> void: chosen.emit(action))
	return b


func _make_theme(base_font: Font) -> Theme:
	var t := Theme.new()
	t.default_font = base_font
	t.default_font_size = _px(46)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", _px(10))
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.08, 0.1, 0.22, 0.93), Color("66789f"), 40))
	t.set_stylebox("normal", "Button", _box(Color("2c5fc0"), Color("8fb8ff"), 20))
	t.set_stylebox("hover", "Button", _box(Color("3f7ae6"), Color("ffffff"), 20))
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
