class_name Confetti
extends Control
## A short burst of chunky paper squares when a level is won.

const COLORS: Array[Color] = [Color("e8384f"), Color("ffd23f"), Color("38b048"), Color("5a8cff"), Color("f078c8"), Color("f4f4fa")]

var _pieces: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func burst(count: int) -> void:
	_pieces.clear()
	for i in count:
		var left := i % 2 == 0
		_pieces.append({"pos": Vector2(0.0 if left else 1.0, 0.75), "time": randf_range(1.6, 2.6), "turn": randf() * TAU,
			"vel": Vector2(randf_range(0.1, 0.75) * (1 if left else -1), randf_range(-1.35, -0.6)), "color": COLORS[i % COLORS.size()]})


func clear() -> void:
	_pieces.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _pieces.is_empty():
		return
	var dt := minf(delta, 0.05)
	for i in range(_pieces.size() - 1, -1, -1):
		var p := _pieces[i]
		p.time -= dt
		p.vel.y += 1.1 * dt
		p.vel *= 1.0 - 0.7 * dt
		p.pos += p.vel * dt
		p.turn += 7.0 * dt
		if p.time <= 0.0:
			_pieces.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var unit := maxf(1.0, floorf(size.y / 360.0))
	for p in _pieces:
		# Paper turning in the air: the height changes, the corners stay square.
		var piece := Vector2(5, 1 + roundf(4.0 * absf(sin(p.turn)))) * unit
		draw_rect(Rect2((p.pos * size / unit).round() * unit - piece * 0.5, piece), p.color)
