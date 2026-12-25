class_name GameView
extends Node2D
## Draws the simulation inside the 640x360 viewport and plays its small visual effects.

const FLASH_TIME := 0.09
const SHAKE_TIME := 0.10
const WALL_LIGHT := Color("a8b8dc")
const WALL_MID := Color("66789f")
const WALL_DARK := Color("39466a")

var sim: GameSim

var _brick_art: Dictionary[String, ImageTexture] = {}
var _paddle_art: ImageTexture
var _paddle_size := -1
var _ball_art: ImageTexture
var _ball_size := -1.0
var _heart := Art.heart()
var _particles: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _shake := 0.0


func show_sim(p_sim: GameSim) -> void:
	sim = p_sim
	_brick_art.clear()
	for key in sim.level.colors:
		_brick_art[key] = Art.brick(sim.level.colors[key])
	_particles.clear()
	_flashes.clear()
	_shake = 0.0


func brick_broken(cell: Vector2i, key: String) -> void:
	_flashes.append({"cell": cell, "time": FLASH_TIME})
	_shake = SHAKE_TIME
	var center := GameSim.cell_rect(cell).get_center()
	for i in sim.tuning.particles_per_brick:
		_particles.append({
			"pos": center + Vector2(randf_range(-9, 9), randf_range(-3, 3)),
			"vel": Vector2(randf_range(-70, 70), randf_range(-80, 20)),
			"color": sim.level.colors[key], "time": randf_range(0.25, 0.45)})


func animate(dt: float) -> void:
	_shake = maxf(_shake - dt, 0.0)
	for list: Array[Dictionary] in [_particles, _flashes]:
		for i in range(list.size() - 1, -1, -1):
			list[i].time -= dt
			if list[i].time <= 0.0:
				list.remove_at(i)
	for p in _particles:
		p.vel.y += 320.0 * dt
		p.pos += p.vel * dt
	var strength := sim.tuning.shake_pixels if sim and _shake > 0.0 else 0.0
	position = Vector2(randf_range(-strength, strength), randf_range(-strength, strength)).round()
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	_draw_frame()
	for cell in sim.bricks:
		draw_texture(_brick_art[sim.bricks[cell]], GameSim.cell_rect(cell).position)
	for f in _flashes:
		draw_rect(GameSim.cell_rect(f.cell), Color(1, 1, 1, f.time / FLASH_TIME))
	for p in _particles:
		var at: Vector2 = p.pos.round()
		draw_rect(Rect2(at - Vector2.ONE, Vector2(5, 5)), Art.OUTLINE)
		draw_rect(Rect2(at, Vector2(3, 3)), p.color)

	var width := roundi(sim.paddle_width())
	if width != _paddle_size:
		_paddle_size = width
		_paddle_art = Art.paddle(width)
	draw_texture(_paddle_art, Vector2(roundf(sim.paddle_x - width * 0.5) - 1, GameSim.PADDLE_Y - 1))

	if sim.tuning.ball_radius != _ball_size:
		_ball_size = sim.tuning.ball_radius
		_ball_art = Art.ball(_ball_size)
	for b in sim.balls:
		draw_texture(_ball_art, (b.pos - _ball_art.get_size() * 0.5).round())


func _draw_frame() -> void:
	draw_rect(Rect2(0, 0, 640, 24), Color("141a34"))
	draw_rect(Rect2(0, 24, 640, 1), WALL_LIGHT)
	draw_rect(Rect2(0, 25, 640, 2), WALL_MID)
	draw_rect(Rect2(0, 27, 640, 1), WALL_DARK)
	for x: float in [0.0, 632.0]:
		draw_rect(Rect2(x, 28, 8, 332), WALL_MID)
		draw_rect(Rect2(x + 1, 28, 2, 332), WALL_LIGHT)
		draw_rect(Rect2(x + 6, 28, 2, 332), WALL_DARK)
		for y in range(48, 360, 40):
			draw_rect(Rect2(x, y, 8, 1), WALL_DARK)
			draw_rect(Rect2(x, y + 1, 8, 1), WALL_LIGHT)
	var start := 320.0 - sim.lives * 7.0
	for i in sim.lives:
		draw_texture(_heart, Vector2(roundf(start + i * 14.0) + 1, 7))
