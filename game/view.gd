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
var _cache: Dictionary[String, ImageTexture] = {}
var _heart := Art.heart()
var _particles: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _shake := 0.0
## Debug overlay: the last paddle contacts with their angles.
var show_bounces := false
var _bounces: Array[Dictionary] = []
## Recent ball positions, oldest first, for the trail.
var _trails: Dictionary[GameSim.Ball, PackedVector2Array] = {}


func show_sim(p_sim: GameSim) -> void:
	sim = p_sim
	_brick_art.clear()
	for key in sim.level.colors:
		var type := sim.level.types.get(key, "normal") as String
		_brick_art[key] = Art.brick(sim.level.colors[key], type)
		_brick_art[key + "cracked"] = Art.brick(sim.level.colors[key], type, true)
	_particles.clear()
	_flashes.clear()
	_bounces.clear()
	_trails.clear()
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


func paddle_hit(event: Dictionary) -> void:
	_bounces.append(event)
	if _bounces.size() > 3:
		_bounces.remove_at(0)


## Contact point, incoming path (blue) and outgoing path (green). The newest is the brightest.
func _draw_bounces() -> void:
	var font := ThemeDB.fallback_font
	for i in _bounces.size():
		var e := _bounces[i]
		var at: Vector2 = e.pos
		var strength := float(i + 1) / _bounces.size()
		draw_line(at - e["in"] * 70.0, at, Color(0.4, 0.75, 1.0, strength), 1.0)
		draw_line(at, at + e.out * 70.0, Color(0.4, 1.0, 0.5, strength), 1.0)
		draw_rect(Rect2(at.round() - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.3, 0.3, strength))
	if not _bounces.is_empty():
		var e: Dictionary = _bounces[-1]
		var text := "in %.1f deg   out %.1f deg   hit at %d%%" % [rad_to_deg(atan2(e["in"].x, e["in"].y)), rad_to_deg(atan2(e.out.x, -e.out.y)), roundi(e.at * 100.0)]
		draw_string_outline(font, Vector2(16, 325), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Art.OUTLINE)
		draw_string(font, Vector2(16, 325), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


## Sparkles where a capsule was caught.
func sparkle(good: bool) -> void:
	for i in 10:
		var x := sim.paddle_x + randf_range(-0.5, 0.5) * sim.paddle_width()
		_particles.append({"pos": Vector2(x, GameSim.PADDLE_Y - 2), "vel": Vector2(randf_range(-30, 30), randf_range(-130, -50)),
			"color": Color("8cf0a8") if good else Color("ff7a5a"), "time": randf_range(0.2, 0.4)})


func explosion(pos: Vector2) -> void:
	_shake = SHAKE_TIME * 1.5
	for i in 14:
		var a := randf() * TAU
		_particles.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * randf_range(60, 170),
			"color": Color("ffb030") if i % 2 == 0 else Color("fff4a8"), "time": randf_range(0.2, 0.4)})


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
	_update_trails(dt)
	var strength := sim.tuning.shake_pixels if sim and _shake > 0.0 else 0.0
	position = Vector2(randf_range(-strength, strength), randf_range(-strength, strength)).round()
	queue_redraw()


## Dots keep the same distance at every ball speed and refresh rate.
func _update_trails(dt: float) -> void:
	if sim == null or dt <= 0.0:
		return
	for ball: GameSim.Ball in _trails.keys():
		if ball not in sim.balls:
			_trails.erase(ball)
	for ball in sim.balls:
		var trail: PackedVector2Array = _trails.get(ball, PackedVector2Array())
		if ball.stuck:
			trail.clear()
		elif trail.is_empty() or trail[-1].distance_to(ball.pos) >= 7.0:
			trail.append(ball.pos)
		while trail.size() > sim.tuning.trail_dots:
			trail.remove_at(0)
		_trails[ball] = trail


func _draw() -> void:
	if sim == null:
		return
	_draw_frame()
	for cell in sim.bricks:
		var key := sim.bricks[cell] + ("cracked" if sim.cracked.has(cell) else "")
		draw_texture(_brick_art[key], GameSim.cell_rect(cell).position)
	for f in _flashes:
		draw_rect(GameSim.cell_rect(f.cell), Color(1, 1, 1, f.time / FLASH_TIME))
	for p in _particles:
		var at: Vector2 = p.pos.round()
		draw_rect(Rect2(at - Vector2.ONE, Vector2(5, 5)), Art.OUTLINE)
		draw_rect(Rect2(at, Vector2(3, 3)), p.color)

	if sim.has_floor:
		draw_rect(Rect2(8, GameSim.FLOOR_Y - 1, 624, 5), Art.OUTLINE)
		for x in range(8, 632, 8):
			draw_rect(Rect2(x, GameSim.FLOOR_Y, 6, 3), Color("7ff0c0"))
	for s in sim.shots:
		draw_rect(Rect2(s.round() - Vector2(2, 6), Vector2(4, 11)), Art.OUTLINE)
		draw_rect(Rect2(s.round() - Vector2(1, 5), Vector2(2, 9)), Color("ff7a5a"))
	_draw_paddle()
	var piercing := sim.effects.has("pierce")
	var radius := sim.ball_radius()
	var ball := _art("ball%.2f%s" % [radius, piercing], func() -> ImageTexture: return Art.ball(radius, piercing))
	for b: GameSim.Ball in _trails:
		var trail := _trails[b]
		for i in trail.size():
			var half := roundf(lerpf(1.0, radius * 0.6, float(i) / trail.size()))
			draw_rect(Rect2(trail[i].round() - Vector2(half, half), Vector2(half, half) * 2.0), Color(1.0, 0.93, 0.6, 0.18 + 0.3 * i / trail.size()))
	for b in sim.balls:
		draw_texture(ball, (b.pos - ball.get_size() * 0.5).round())
	for c in sim.capsules:
		draw_texture(_art("capsule" + c.id, Art.capsule.bind(c.id)), (c.pos - GameSim.CAPSULE * 0.5).round())
	if show_bounces:
		_draw_bounces()


func _art(key: String, make: Callable) -> ImageTexture:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


func _draw_paddle() -> void:
	var width := roundi(sim.paddle_width())
	var style := "normal"
	for id: String in ["sticky", "slippery", "reversed"]:
		if sim.effects.has(id):
			style = id
	# Blink while the reversed controls are about to end.
	if style == "reversed" and sim.effects.reversed < sim.tuning.reversed_warning and fmod(sim.effects.reversed, 0.3) < 0.15:
		style = "normal"
	var left := roundf(sim.paddle_x - width * 0.5)
	draw_texture(_art("paddle%d%s" % [width, style], Art.paddle.bind(width, style)), Vector2(left - 1, GameSim.PADDLE_Y - 1))
	if sim.effects.has("laser"):
		for x: float in [left + 4, left + width - 10]:
			draw_rect(Rect2(x, GameSim.PADDLE_Y - 6, 6, 8), Art.OUTLINE)
			draw_rect(Rect2(x + 1, GameSim.PADDLE_Y - 5, 4, 6), Color("ff7a5a"))


## Icons with shrinking bars for the active timed effects, on both sides of the hearts.
func _draw_timers() -> void:
	var i := 0
	for id in sim.effects:
		var x := 118.0 + i * 26.0 if i < 5 else 390.0 + (i - 5) * 26.0
		var full := sim.tuning.reversed_time if id == "reversed" else sim.tuning.effect_time
		draw_texture(_art("badge" + id, Art.badge.bind(id)), Vector2(x, 3))
		draw_rect(Rect2(x - 3, 18, 19, 4), Art.OUTLINE)
		draw_rect(Rect2(x - 2, 19, roundf(17.0 * clampf(sim.effects[id] / full, 0.0, 1.0)), 2), Color("ffe040"))
		i += 1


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
	_draw_timers()
