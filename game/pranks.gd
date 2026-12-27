class_name Pranks
extends Node2D
## Three family jokes that disturb the view for a short time: "Krzywo gadam" tilts the screen, "Weź mi tu zrób" drops
## papers with jobs to do, "Całą noc nie spałam" swaps the colours. They change nothing in the simulation.
## The papers are drawn here, inside the 640x360 picture. The tilt and the colours are applied by main.gd.

const TITLE := "Weź mi tu zrób:"
const JOBS: Array[String] = ["umyć okna", "obrać ziemniaki", "podlać kwiatki", "naprawić kran", "wynieść śmieci",
	"zetrzeć kurze", "upiec sernik", "zadzwonić do cioci", "wytrzepać dywan", "ugotować rosół", "powiesić pranie",
	"ustawić telewizor", "nakarmić kota", "wnieść zakupy", "kupić chleb", "przykręcić półkę", "przesunąć szafę",
	"znaleźć okulary", "zgrać zdjęcia", "ulepić pierogi"]
const PAPER := Vector2(132, 88)
const JOBS_ON_PAPER := 5
const LINE := 13
## The font has 11 units for each em, so at this size one unit is one game pixel.
const FONT_SIZE := 11
const LANES := 4
const FADE := 2.5

class Paper:
	var pos := Vector2.ZERO
	var time := 0.0
	var jobs: Array[String] = []
	var done := 0


var font: Font
## Degrees, and 0 to 1.
var tilt := 0.0
var negative := 0.0

var _tilt_goal := 0.0
var _tilt_wait := 0.0
var _papers: Array[Paper] = []
var _paper_wait := 0.0
var _strength := 0.0
var _low_alpha := 0.0
var _lane := -1
var _jobs_left: Array[String] = []


func animate(dt: float, effects: Dictionary[String, float], tuning: Tuning) -> void:
	_tilt_wait -= dt
	if not effects.has("crooked"):
		_tilt_goal = 0.0
		_tilt_wait = 0.0
	elif _tilt_wait <= 0.0:
		_tilt_wait = tuning.tilt_every
		var side := -signf(_tilt_goal) if _tilt_goal != 0.0 else [-1.0, 1.0].pick_random() as float
		_tilt_goal = side * randf_range(minf(tuning.tilt_min, tuning.tilt_max), tuning.tilt_max)
	tilt = lerpf(tilt, _tilt_goal, 1.0 - exp(-tuning.tilt_smoothing * dt))
	if _tilt_goal == 0.0 and absf(tilt) < 0.05:
		tilt = 0.0
	negative = move_toward(negative, 1.0 if effects.has("sleepless") else 0.0, dt / tuning.negative_fade)
	_animate_papers(dt, effects.has("papers"), tuning)


func _animate_papers(dt: float, on: bool, tuning: Tuning) -> void:
	if not on and _papers.is_empty():
		_paper_wait = 0.0
		return
	_strength = move_toward(_strength, 1.0 if on else 0.0, dt * FADE)
	_paper_wait -= dt
	if on and _paper_wait <= 0.0:
		_paper_wait = tuning.paper_every
		_papers.append(_new_paper())
	for paper in _papers.duplicate():
		paper.time += dt
		paper.pos.y += tuning.paper_speed * dt
		if paper.pos.y > GameSim.BOTTOM or _strength <= 0.0:
			_papers.erase(paper)
	_low_alpha = tuning.paper_low_alpha
	queue_redraw()



func _new_paper() -> Paper:
	var paper := Paper.new()
	# Never twice in the same place.
	_lane = (_lane + randi_range(1, LANES - 1)) % LANES if _lane >= 0 else randi() % LANES
	paper.pos = Vector2(14.0 + _lane * (612.0 - PAPER.x) / (LANES - 1), GameSim.TOP - PAPER.y)
	paper.time = randf() * TAU
	for i in JOBS_ON_PAPER:
		if _jobs_left.is_empty():
			_jobs_left = JOBS.duplicate()
			_jobs_left.shuffle()
		paper.jobs.append(_jobs_left.pop_back())
	paper.done = randi() % JOBS_ON_PAPER
	return paper


## Everything back to normal at once.
func clear() -> void:
	stop()
	tilt = 0.0
	negative = 0.0


## Ends the papers. The tilt and the colours go back smoothly on their own.
func stop() -> void:
	_tilt_goal = 0.0
	_strength = 0.0
	if not _papers.is_empty():
		_papers.clear()
		queue_redraw()


## Turns everything around the middle of the window, just small enough that the whole game stays visible.
func transform_for(window: Vector2, game: Vector2) -> Transform2D:
	if tilt == 0.0:
		return Transform2D.IDENTITY
	var a := absf(deg_to_rad(tilt))
	var needed := Vector2(game.x * cos(a) + game.y * sin(a), game.x * sin(a) + game.y * cos(a))
	var fit := minf(1.0, minf(window.x / needed.x, window.y / needed.y))
	var middle := window * 0.5
	return Transform2D(deg_to_rad(tilt), Vector2(fit, fit), 0.0, middle).translated_local(-middle)


func color(normal: Color) -> Color:
	return normal.lerp(normal.inverted(), negative)


func _draw() -> void:
	for paper in _papers:
		var at := (paper.pos + Vector2(sin(paper.time * 2.2) * 9.0, 0)).round()
		# Papers get see-through on their way down, so the ball can always be seen before it reaches the paddle.
		var low := clampf((at.y + PAPER.y - 230.0) / 70.0, 0.0, 1.0)
		var alpha := lerpf(1.0, _low_alpha, low) * _strength
		draw_rect(Rect2(at + Vector2(3, 3), PAPER), Color(0, 0, 0, 0.35 * alpha))
		draw_rect(Rect2(at, PAPER), Color(0.55, 0.5, 0.42, alpha))
		draw_rect(Rect2(at + Vector2.ONE, PAPER - Vector2(2, 2)), Color(1.0, 0.98, 0.9, alpha))
		# The bent corner.
		draw_rect(Rect2(at + Vector2(PAPER.x - 8, 0), Vector2(8, 8)), Color(0.8, 0.75, 0.64, alpha))
		var ink := Color(0.12, 0.16, 0.42, alpha)
		draw_string(font, at + Vector2(7, 13), TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.75, 0.1, 0.12, alpha))
		for i in paper.jobs.size():
			var base := at + Vector2(7, 28 + i * LINE)
			draw_rect(Rect2(at + Vector2(4, 30 + i * LINE), Vector2(PAPER.x - 8, 1)), Color(0.62, 0.75, 0.9, alpha * 0.7))
			draw_rect(Rect2(base + Vector2(0, -7), Vector2(7, 7)), ink)
			draw_rect(Rect2(base + Vector2(1, -6), Vector2(5, 5)), Color(1.0, 0.98, 0.9, alpha))
			if i == paper.done:
				draw_rect(Rect2(base + Vector2(2, -5), Vector2(3, 3)), ink)
			draw_string(font, base + Vector2(11, 0), paper.jobs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, ink)
