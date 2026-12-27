class_name GmPanel
extends PanelContainer
## Game Master panel for tuning the game while it runs. Developer tool, so it is in English.
## Sliders are built from the exported ranges in Tuning: new values appear automatically.

signal command(id: String)
signal tuning_changed

const HELP := "F1 panel   F2 win   F3 clear 10 bricks   F4 bot   F5 restart   F6 bounces   F7 sandbox   F8 shrink"

var tuning: Tuning
var difficulty := 0
var game_speed := 1.0
var run_while_open := false
var bot := false
var endless_lives := false
var vsync := true
var simple := false
var _simple_box: Button
## -1 follows the real progress.
var clarity_preview := -1.0

var _saved := Tuning.new()
var _rows: Dictionary[String, Dictionary] = {}
var _extra_rows: Array[Dictionary] = []
var _status := Label.new()
var _message := Label.new()
var _bot_box: Button
var _pick: OptionButton


func setup(p_tuning: Tuning) -> void:
	tuning = p_tuning
	remember_saved()
	_build()
	refresh()


func layout(window: Vector2, base_font: Font) -> void:
	var s := minf(window.x / 1920.0, window.y / 1080.0)
	var t := Theme.new()
	t.default_font = base_font
	t.default_font_size = maxi(14, roundi(25 * s))
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.04, 0.05, 0.1, 0.94)
	back.set_content_margin_all(14 * s)
	t.set_stylebox("panel", "PanelContainer", back)
	t.set_stylebox("normal", "Button", _box(Color("26345c"), s))
	t.set_stylebox("hover", "Button", _box(Color("3a4f8a"), s))
	t.set_stylebox("pressed", "Button", _box(Color("2f8a4a"), s))
	theme = t
	size = Vector2(720 * s, window.y)
	position = Vector2(window.x - size.x, 0)
	for row: Dictionary in _rows.values() + _extra_rows:
		row.name.custom_minimum_size.x = 300 * s
		row.value.custom_minimum_size.x = 90 * s


func _box(color: Color, s: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(8 * s)
	return box


## The game switched by itself or in the settings.
func set_simple(on: bool) -> void:
	simple = on
	if _simple_box:
		_simple_box.set_pressed_no_signal(on)
		_simple_box.text = "Simple graphics: %s" % ("ON" if on else "OFF")


func set_status(text: String) -> void:
	_status.text = text


func show_message(text: String) -> void:
	_message.text = text


func remember_saved() -> void:
	for e in tuning.entries():
		_saved.set(e.name, tuning.get(e.name))


func set_difficulty(index: int) -> void:
	difficulty = index
	_pick.select(index)


func set_bot(on: bool) -> void:
	_bot_box.button_pressed = on


## Updates the sliders from the tuning values. Unsaved values are shown in yellow.
func refresh() -> void:
	for id in _rows:
		var value: float = tuning.get(id)
		_rows[id].slider.set_value_no_signal(value)
		_rows[id].value.text = String.num(value, 2)
		var changed := not is_equal_approx(value, _saved.get(id))
		_rows[id].name.modulate = Color("ffd23f") if changed else Color.WHITE


func _build() -> void:
	var box := VBoxContainer.new()
	add_child(box)
	var title := Label.new()
	title.text = "GAME MASTER"
	title.modulate = Color("ffd23f")
	box.add_child(title)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	var help := Label.new()
	help.text = HELP
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)

	_button_row(box, [["Save", "save"], ["Undo unsaved", "revert"], ["Defaults", "defaults"]])
	box.add_child(_message)
	_button_row(box, [["Win", "win"], ["Clear 10", "clear"], ["+1 life", "life"], ["Restart", "restart"]])

	_button_row(box, [["< Level", "previous"], ["Level >", "next"], ["Effect >", "effect"], ["Endless >", "endless"], ["Arcade", "arcade"], ["Game over", "game_over"]])
	_button_row(box, [["Block test", "test"], ["Intro cards", "intro"], ["All blocks", "all_blocks"], ["Bounces F6", "bounces"], ["Sandbox F7", "sandbox"], ["Shrink F8", "shrink"], ["Voice >", "voice"], ["Update", "update"]])
	for ids: Array in [PowerUps.GOOD.keys(), PowerUps.BAD.keys()]:
		var flow := HFlowContainer.new()
		box.add_child(flow)
		for id: String in ids:
			var b := Button.new()
			b.text = id
			b.focus_mode = FOCUS_NONE
			b.modulate = Color("b8ffd0") if PowerUps.GOOD.has(id) else Color("ffb0a0")
			b.pressed.connect(func() -> void: command.emit("power:" + id))
			flow.add_child(b)

	var options := HFlowContainer.new()
	box.add_child(options)
	var pick := OptionButton.new()
	_pick = pick
	pick.focus_mode = FOCUS_NONE
	for item: String in ["Łatwy", "Normalny", "Trudny"]:
		pick.add_item(item)
	pick.item_selected.connect(func(i: int) -> void:
		difficulty = i
		command.emit("restart"))
	options.add_child(pick)
	_check(options, "Run while open (bot plays)", false, func(on: bool) -> void: run_while_open = on)
	_bot_box = _check(options, "Bot", false, func(on: bool) -> void: bot = on)
	_check(options, "Can't lose ball", false, func(on: bool) -> void: endless_lives = on)
	_check(options, "V-Sync", true, func(on: bool) -> void:
		vsync = on
		command.emit("vsync"))
	_simple_box = _check(options, "Simple graphics", simple, func(on: bool) -> void:
		simple = on
		command.emit("graphics"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)

	_heading(list, "Testing only, not saved")
	var speed := _slider_row(list, "Game speed", 0.1, 2.0, 0.05)
	speed.slider.value = 1.0
	speed.value.text = "1"
	speed.slider.value_changed.connect(func(v: float) -> void:
		game_speed = v
		speed.value.text = String.num(v, 2))
	var preview := _slider_row(list, "Preview photo clarity", -0.05, 1.0, 0.05)
	preview.slider.value = -0.05
	preview.value.text = "auto"
	preview.slider.value_changed.connect(func(v: float) -> void:
		clarity_preview = v if v > -0.01 else -1.0
		preview.value.text = String.num(v, 2) if v > -0.01 else "auto")

	_extra_rows = [speed, preview]

	var group := ""
	for e in tuning.entries():
		if e.group != group:
			group = e.group
			_heading(list, group)
		var id: String = e.name
		var row := _slider_row(list, id.capitalize(), e.min, e.max, e.step)
		_rows[id] = row
		row.slider.value_changed.connect(func(v: float) -> void:
			tuning.set(id, v)
			refresh()
			tuning_changed.emit())


func _heading(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = "- %s -" % text
	label.modulate = Color("8fb8ff")
	parent.add_child(label)


func _slider_row(parent: Control, text: String, lo: float, hi: float, step: float) -> Dictionary:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = text
	label.clip_text = true
	label.tooltip_text = text
	label.mouse_filter = MOUSE_FILTER_PASS
	label.custom_minimum_size.x = 300
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.focus_mode = FOCUS_NONE
	# The wheel should scroll the list, not change values by accident.
	slider.scrollable = false
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(slider)
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x = 90
	row.add_child(value)
	return {"name": label, "slider": slider, "value": value}


func _button_row(parent: Control, items: Array) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	for item: Array in items:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = FOCUS_NONE
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: command.emit(item[1]))
		row.add_child(b)


func _check(parent: Control, text: String, on: bool, changed: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = FOCUS_NONE
	b.button_pressed = on
	b.text = "%s: %s" % [text, "ON" if on else "OFF"]
	b.toggled.connect(func(value: bool) -> void:
		b.text = "%s: %s" % [text, "ON" if value else "OFF"]
		changed.call(value))
	parent.add_child(b)
	return b
