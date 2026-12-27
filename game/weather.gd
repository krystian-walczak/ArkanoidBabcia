class_name Weather
extends Node2D
## "Mahoniowe powietrze": dark clouds, wind and splinters of mahogany. Drawn in its own viewport between the
## photo and the texts, so blocks, ball and messages stay as clear as before. It changes nothing in
## the simulation.

const FADE := 0.8

## 0 to 1. The weather comes and goes slowly.
var strength := 0.0

var _time := 0.0
var _clouds: Array[ImageTexture] = []
var _splinters: Array[ImageTexture] = []


func animate(dt: float, on: bool) -> void:
	strength = move_toward(strength, 1.0 if on else 0.0, dt * FADE)
	_time += dt
	if strength > 0.0:
		queue_redraw()


func _draw() -> void:
	if _clouds.is_empty():
		_clouds = [Art.mahogany_clouds(0), Art.mahogany_clouds(1)]
		_splinters = Art.mahogany_splinters()
	draw_rect(Rect2(0, 0, 640, 360), Color(0.12, 0.03, 0.02, 0.35 * strength))
	for i in 3:
		var shift := fposmod(_time * (22.0 + i * 13.0) + i * 130.0, 320.0)
		var y := roundf(16.0 + i * 112.0 + sin(_time * 0.5 + i) * 6.0)
		for x in 3:
			draw_texture(_clouds[i % 2], Vector2(roundf(x * 320.0 + shift - 320.0), y), Color(1, 1, 1, strength * 0.8))
	for i in 16:
		# Gusts of wind.
		var speed := 170.0 + i * 13 % 90
		var at := Vector2(fposmod(_time * speed + i * 97.0, 760.0) - 60.0, 40.0 + i * 131 % 300)
		draw_rect(Rect2(at.round(), Vector2(26 + i * 7 % 30, 1)), Color(0.88, 0.55, 0.42, 0.5 * strength))
	for i in 46:
		# Splinters tumble in the wind.
		var speed := 70.0 + i * 29 % 70
		var at := Vector2(fposmod(_time * speed + i * 61.0, 660.0) - 10.0,
			25.0 + fposmod(_time * (14.0 + i % 5 * 6.0) + i * 83.0, 335.0) + sin(_time * 2.0 + i) * 4.0).round()
		draw_texture(_splinters[int(_time * 4.0 + i) % _splinters.size()], at, Color(1, 1, 1, strength))
