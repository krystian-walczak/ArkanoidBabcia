class_name Sandbox
extends Node2D
## Developer sandbox for chain reactions: place blocks with the mouse and set them off.
## Lives inside the 640x360 game picture and is drawn above it.

const HELP := "left: place   right: hit   middle: remove   wheel: choose   C clear   R repeat   F random   Space: ball"
const PALETTE := Vector2(40, 272)
const STEP := 28.0
const ROWS := 16

var sim: GameSim
var selected := 0
var ids := Materials.all()
## The blocks before the last hit, so the same chain can be repeated with R.
var _before: Dictionary[Vector2i, String] = {}
var _mouse := Vector2(-100, -100)


## Returns false for events it does not use. pos is in game pixels.
func handle(event: InputEvent, pos: Vector2) -> bool:
	if event is InputEventMouseMotion:
		_mouse = pos
		var held := (event as InputEventMouseMotion).button_mask
		if held & MOUSE_BUTTON_MASK_LEFT:
			_place(pos)
		elif held & MOUSE_BUTTON_MASK_MIDDLE:
			sim.take(cell_at(pos))
	elif event is InputEventMouseButton:
		_mouse = pos
		if event.is_pressed():
			_click((event as InputEventMouseButton).button_index, pos)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).keycode:
			KEY_C:
				_fill({})
			KEY_R:
				_fill(_before)
			KEY_F:
				fill_random(randi(), ids)
			_:
				return false
	else:
		return false
	queue_redraw()
	return true


func _click(button: MouseButton, pos: Vector2) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			var at := (pos - PALETTE) / Vector2(STEP, 12)
			if at.y >= 0.0 and at.y < 1.0 and at.x >= 0.0 and at.x < ids.size():
				selected = int(at.x)
			else:
				_place(pos)
		MOUSE_BUTTON_RIGHT:
			hit(cell_at(pos))
		MOUSE_BUTTON_MIDDLE:
			sim.take(cell_at(pos))
		MOUSE_BUTTON_WHEEL_UP:
			selected = posmod(selected - 1, ids.size())
		MOUSE_BUTTON_WHEEL_DOWN:
			selected = posmod(selected + 1, ids.size())


static func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(((pos - GameSim.GRID) / GameSim.CELL).floor())


func _place(pos: Vector2) -> void:
	var cell := cell_at(pos)
	if Rect2i(0, 0, Level.COLS, ROWS).has_point(cell) and (not sim.bricks.has(cell) or sim.bricks[cell].id != ids[selected]):
		put(cell, ids[selected])


func put(cell: Vector2i, id: String) -> void:
	sim.place(cell, id, Color(Materials.TABLE[id].color as String))


func hit(cell: Vector2i) -> void:
	if not sim.bricks.has(cell):
		return
	if not sim.reactions.busy():
		_before.clear()
		for c in sim.bricks:
			_before[c] = sim.bricks[c].id
	sim.hit_brick(cell)


func _fill(blocks: Dictionary[Vector2i, String]) -> void:
	sim.reactions.clear()
	for cell: Vector2i in sim.bricks.keys():
		sim.take(cell)
	for cell in blocks:
		put(cell, blocks[cell])


func fill_random(seed_number: int, from: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	var blocks: Dictionary[Vector2i, String] = {}
	for y in 14:
		for x in Level.COLS:
			blocks[Vector2i(x, y)] = from[rng.randi() % from.size()]
	_fill(blocks)


func _draw() -> void:
	if sim == null:
		return
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(PALETTE - Vector2(6, 16), Vector2(STEP * ids.size() + 8, 46)), Color(0.04, 0.05, 0.1, 0.85))
	for i in ids.size():
		var at := PALETTE + Vector2(i * STEP, 0)
		draw_texture(BlockArt.texture(ids[i], Color(Materials.TABLE[ids[i]].color as String)), at)
		if i == selected:
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(26, 14)), Color.WHITE, false, 1.0)
	draw_string(font, PALETTE + Vector2(0, -4), "%s (%s)" % [ids[selected], Materials.TABLE[ids[selected]].name], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffd23f"))
	draw_string(font, PALETTE + Vector2(0, 25), HELP, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	var cell := cell_at(_mouse)
	if Rect2i(0, 0, Level.COLS, ROWS).has_point(cell):
		draw_rect(GameSim.cell_rect(cell), Color(1, 1, 1, 0.7), false, 1.0)
		var id: String = sim.bricks[cell].id if sim.bricks.has(cell) else ids[selected]
		var radius := Materials.value(id, "radius", sim.tuning, 0.0)
		if radius > 0.0:
			draw_arc(GameSim.cell_rect(cell).get_center(), radius, 0, TAU, 40, Color(1, 1, 1, 0.45), 1.0)
