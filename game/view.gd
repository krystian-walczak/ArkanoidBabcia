class_name GameView
extends Node2D
## Draws the simulation inside the 640x360 viewport and plays its small visual effects.

const FLASH_TIME := 0.09
const SHAKE_TIME := 0.10
const WALL_LIGHT := Color("a8b8dc")
const WALL_MID := Color("66789f")
const WALL_DARK := Color("39466a")
const OUTSIDE := Color(0.08, 0.1, 0.2, 0.45)

var sim: GameSim

## Debris: count, size, speed, upward push, gravity, life and colours (none = the block's own).
const DEBRIS: Dictionary[String, Array] = {
	"chip": [6, 3, 70, 40, 320, 0.4, []],
	"splinter": [6, 3, 80, 50, 260, 0.45, ["c88848", "7a4218"]],
	"dust": [8, 2, 45, 15, 120, 0.45, []],
	"spark": [7, 2, 120, 50, 260, 0.3, ["fff4a8", "ffb030"]],
	"shard": [8, 2, 90, 40, 380, 0.4, ["ffffff", "b8f0ff"]],
	"rag": [6, 3, 90, 40, 160, 0.4, []],
	"drop": [8, 2, 75, 70, 420, 0.4, []],
	"coin": [8, 3, 75, 110, 380, 0.5, ["ffe860", "ffb800"]],
	"confetti": [9, 2, 90, 70, 180, 0.5, ["f03848", "ffe030", "38c048", "3080f0"]]}
## Animation pictures per second.
const ANIMATION := {"explosive": 3.0, "electric": 5.0, "water": 4.0, "fire": 7.0, "gold": 3.0, "rainbow": 4.0}
const WOBBLE_TIME := 0.35
## Speed of the light that crosses the picture, and the length of its path with the pause.
const SHINE_SPEED := 55.0
const SHINE_GAP := 300.0
const MAX_FX := 48
const FADE_TIME := 0.7

class Look:
	var id := ""
	var hits := 0
	var frames: Array[ImageTexture] = []
	var speed := 0.0


var _time := 0.0
## The current pictures of each block, looked up again only when it changes.
var _looks: Dictionary[GameSim.Block, Look] = {}
## Blocks hit a moment ago, for the wobble and the swinging bell.
var _touched: Dictionary[Vector2i, float] = {}
var _cache: Dictionary[String, ImageTexture] = {}
var _heart := Art.heart()
var _particles: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
## Visible steps of chain reactions.
var _fx: Array[Dictionary] = []
## Steel that disappears when the arena shrinks.
var _fading: Array[Dictionary] = []
var _shake := 0.0
## Debug overlay: the last paddle contacts with their angles.
var show_bounces := false
var _bounces: Array[Dictionary] = []
## Recent ball positions, oldest first, for the trail.
var _trails: Dictionary[GameSim.Ball, PackedVector2Array] = {}


func show_sim(p_sim: GameSim) -> void:
	sim = p_sim
	_touched.clear()
	_looks.clear()
	# Draw everything this level can show now, not in the middle of the game.
	BlockArt.prepare(sim.bricks.values())
	_particles.clear()
	_flashes.clear()
	_fx.clear()
	_fading.clear()
	_bounces.clear()
	_trails.clear()
	_shake = 0.0


## Flashes are weaker inside a chain: many blocks may break together.
func brick_broken(cell: Vector2i, block: GameSim.Block, in_chain: bool = false) -> void:
	_flashes.append({"rect": GameSim.block_rect(cell, block), "time": FLASH_TIME, "strength": 0.35 if in_chain else 1.0})
	_shake = SHAKE_TIME
	_touched.erase(cell)
	_looks.erase(block)
	debris(cell, block, 1.0)


## Blocks change cells when the arena shrinks.
func arena_shrinks() -> void:
	_touched.clear()


func steel_fades(cell: Vector2i, block: GameSim.Block) -> void:
	_looks.erase(block)
	_fading.append({"rect": GameSim.block_rect(cell, block), "time": FADE_TIME, "picture": BlockArt.texture(block.id, block.color, 0, 0, block.size)})


func brick_cracked(cell: Vector2i, block: GameSim.Block) -> void:
	_touched[cell] = WOBBLE_TIME
	debris(cell, block, 0.4)


func debris(cell: Vector2i, block: GameSim.Block, share: float) -> void:
	var kind: Array = DEBRIS[Materials.TABLE[block.id].debris]
	var center := GameSim.block_rect(cell, block).get_center()
	var colors: Array = kind[6]
	var area := Vector2(block.size)
	for i in ceili(kind[0] * share * sim.tuning.particle_amount * sqrt(area.x * area.y)):
		_add_particle(center + Vector2(randf_range(-9, 9), randf_range(-3, 3)) * area,
			Vector2(randf_range(-1, 1) * kind[2], randf_range(-1, 0.4) * kind[2] * 0.7 - kind[3]),
			block.color if colors.is_empty() else Color(colors[i % colors.size()] as String), kind[5] * randf_range(0.7, 1.1), kind[1], kind[4])


func _add_particle(pos: Vector2, vel: Vector2, color: Color, life: float, size: float = 3.0, gravity: float = 320.0) -> void:
	if _particles.size() < sim.tuning.max_particles:
		_particles.append({"pos": pos, "vel": vel, "color": color, "time": life, "size": size, "gravity": gravity})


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
		_add_particle(Vector2(x, GameSim.PADDLE_Y - 2), Vector2(randf_range(-30, 30), randf_range(-130, -50)),
			Art.GOOD_SPARK if good else Art.BAD_SPARK, randf_range(0.2, 0.4))


## One step of a chain reaction, see GameSim.effect().
func reaction(e: Dictionary) -> void:
	var life := 0.25
	var amount: float = sim.tuning.particle_amount
	match e.kind:
		"blast":
			_shake = SHAKE_TIME
			_burst(e.pos, ceili(8 * amount), 150.0, [Color("ffb030"), Color("fff4a8")])
		"rocket":
			# It passes one row in each step, exactly when the blocks are hit.
			life = maxf((e.pos.y - e.to.y) / GameSim.CELL.y * e.radius, 0.1)
		"flame":
			life = sim.tuning.chain_step * 1.5 if e.pos != e.to else 0.3
		"splash":
			_burst(e.pos, ceili(8 * amount), 100.0, [Color("70c8ff"), Color("d0f0ff")], 420.0)
		"ring":
			life = 0.45
		"steam":
			life = 0.5
			for i in ceili(8 * amount):
				_add_particle(e.pos + Vector2(randf_range(-14, 14), randf_range(-4, 4)), Vector2(randf_range(-18, 18), randf_range(-50, -15)),
					Color(0.92, 0.96, 1.0, 0.6), randf_range(0.35, 0.6), 4.0, -40.0)
		"spark":
			life = 0.18
	# Very large chains keep only the newest effects.
	if _fx.size() >= MAX_FX:
		_fx.remove_at(0)
	_fx.append({"kind": e.kind, "from": e.pos, "to": e.to, "radius": e.radius, "time": life, "life": life, "seed": randi() % 1000})


func _burst(pos: Vector2, count: int, speed: float, colors: Array[Color], gravity: float = 320.0) -> void:
	for i in count:
		var a := randf() * TAU
		_add_particle(pos, Vector2(cos(a), sin(a)) * randf_range(0.4, 1.0) * speed, colors[i % colors.size()], randf_range(0.2, 0.4), 2.0, gravity)


func _draw_reactions() -> void:
	for f in _fx:
		var k: float = 1.0 - f.time / f.life
		var from: Vector2 = f.from
		var to: Vector2 = f.to
		var fade := 1.0 - k * k
		match f.kind:
			"blast":
				var radius: float = f.radius * lerpf(0.35, 1.0, sqrt(k))
				draw_circle(from, radius * (1.0 - k * 0.5), Color(1.0, 0.6, 0.15, 0.45 * fade))
				draw_arc(from, radius, 0, TAU, 28, Color(1.0, 0.9, 0.5, fade), 2.0)
			"splash":
				draw_arc(from, f.radius * lerpf(0.3, 1.0, sqrt(k)), 0, TAU, 28, Color(0.6, 0.88, 1.0, fade * 0.9), 2.0)
			"ring":
				for delay: float in [0.0, 0.25]:
					if k > delay:
						draw_arc(from, f.radius * (k - delay) / (1.0 - delay), 0, TAU, 28, Color(1.0, 0.85, 0.45, fade), 1.0)
			"steam":
				draw_circle(from, f.radius * lerpf(0.3, 0.9, k), Color(0.9, 0.95, 1.0, 0.3 * fade))
			"spark":
				for i in 4:
					var way := Vector2.RIGHT.rotated(TAU * i / 4.0 + f.seed)
					draw_line(from + way * 3.0, from + way * lerpf(6.0, 12.0, k), Color(1.0, 0.95, 0.4, fade), 1.0)
			"arc":
				_draw_lightning(from, to, f.seed, fade)
			"flame":
				var at := from.lerp(to, minf(k * 1.4, 1.0)).round()
				draw_texture(_art("spreading", Art.flame), at - Vector2(5, 7), Color(1, 1, 1, minf(fade * 1.5, 1.0)))
			"rocket":
				var at := Vector2(from.x, lerpf(from.y, to.y, k)).round()
				draw_line(at + Vector2(0, 5), Vector2(from.x, minf(at.y + 40.0, from.y)), Color(1.0, 0.75, 0.3, 0.6), 2.0)
				draw_texture(_art("rocket", Art.rocket), at - Vector2(5, 6))


## A crooked line that keeps its shape, so nothing strobes.
func _draw_lightning(from: Vector2, to: Vector2, shape: int, strength: float) -> void:
	var points: PackedVector2Array = [from]
	var side := (to - from).orthogonal().normalized()
	var parts := maxi(3, int(from.distance_to(to) / 7.0))
	for i in range(1, parts):
		points.append(from.lerp(to, float(i) / parts) + side * float((shape * (i * 7 + 3)) % 9 - 4))
	points.append(to)
	draw_polyline(points, Color(0.35, 0.15, 0.7, strength), 4.0)
	draw_polyline(points, Color(1.0, 0.95, 0.45, strength), 2.0)


func animate(dt: float) -> void:
	_shake = maxf(_shake - dt, 0.0)
	_time += dt
	for cell: Vector2i in _touched.keys():
		_touched[cell] -= dt
		if _touched[cell] <= 0.0:
			_touched.erase(cell)
	for list: Array[Dictionary] in [_particles, _flashes, _fx, _fading]:
		for i in range(list.size() - 1, -1, -1):
			list[i].time -= dt
			if list[i].time <= 0.0:
				list.remove_at(i)
	for p in _particles:
		p.vel.y += p.gravity * dt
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
		_draw_block(cell, sim.bricks[cell])
	for f in _fading:
		draw_texture_rect(f.picture, f.rect, false, Color(1, 1, 1, f.time / FADE_TIME))
	for f in _flashes:
		draw_rect(f.rect, Color(1, 1, 1, f.time / FLASH_TIME * f.strength))
	_draw_reactions()
	for p in _particles:
		var at: Vector2 = p.pos.round()
		draw_rect(Rect2(at, Vector2(p.size, p.size)), p.color)

	if sim.has_floor:
		var from := roundi(sim.wall_left)
		var to := roundi(sim.wall_right)
		draw_rect(Rect2(from, GameSim.FLOOR_Y - 1, to - from, 5), Art.OUTLINE)
		for x in range(from, to, 8):
			draw_rect(Rect2(x, GameSim.FLOOR_Y, mini(6, to - x), 3), Color("7ff0c0"))
	for s in sim.shots:
		draw_rect(Rect2(s.round() - Vector2(2, 6), Vector2(4, 11)), Art.OUTLINE)
		draw_rect(Rect2(s.round() - Vector2(1, 5), Vector2(2, 9)), Color("ff7a5a"))
	_draw_paddle()
	var piercing := sim.effects.has("pierce")
	var radius := sim.ball_radius()
	var ball := _art("ball%.2f%s" % [radius, piercing], func() -> ImageTexture: return Art.ball(radius, piercing))
	# The trail would give the shy ball away.
	var hidden := sim.effects.has("shy")
	if sim.effects.has("draught"):
		_draw_draught()
	for b: GameSim.Ball in _trails:
		var trail := _trails[b]
		if hidden:
			break
		for i in trail.size():
			var half := roundf(lerpf(1.0, radius * 0.6, float(i) / trail.size()))
			draw_rect(Rect2(trail[i].round() - Vector2(half, half), Vector2(half, half) * 2.0), Color(1.0, 0.93, 0.6, 0.18 + 0.3 * i / trail.size()))
	var joke := sim.joke_ball()
	if joke != "":
		ball = _art("joke%s%s" % [joke, piercing], Art.joke_ball.bind(joke, piercing))
	for b in sim.balls:
		var color := Color.WHITE
		if hidden and not b.stuck:
			color.a = lerpf(sim.tuning.shy_alpha, 1.0, clampf((b.pos.y - sim.tuning.shy_above) / sim.tuning.shy_fade, 0.0, 1.0))
		if joke != "":
			# The picture is drawn for a radius of 17 pixels.
			var size := (ball.get_size() * radius / 17.0).round()
			draw_texture_rect(ball, Rect2((b.pos - size * 0.5).round(), size), false, color)
			continue
		draw_texture(ball, (b.pos - ball.get_size() * 0.5).round(), color)
	for c in sim.capsules:
		draw_texture(_art("capsule" + c.id, Art.capsule.bind(c.id)), (c.pos - GameSim.CAPSULE * 0.5).round())
	if show_bounces:
		_draw_bounces()


## Thin gusts of wind show the side the ball is blown to.
func _draw_draught() -> void:
	var width := sim.wall_right - sim.wall_left
	for i in 14:
		var length := 22.0 + i * 7 % 26
		var x := fposmod(sim.wind * _time * (190.0 + i * 31 % 110) + i * 97.0, width + length) - length
		var from := maxf(x, 0.0)
		var at := Vector2(sim.wall_left + from, 60.0 + i * 131 % 235).round()
		draw_rect(Rect2(at, Vector2(roundf(minf(x + length, width) - from), 1)), Color(0.85, 0.93, 1.0, 0.45))


func _make_look(block: GameSim.Block) -> Look:
	var look := Look.new()
	look.id = block.id
	look.hits = block.hits
	look.speed = ANIMATION.get(block.id, 0.0)
	for frame in BlockArt.frames(block.id, block.size):
		look.frames.append(BlockArt.texture(block.id, block.color, Materials.hits(block.id) - block.hits, frame, block.size))
	return look


func _draw_block(cell: Vector2i, block: GameSim.Block) -> void:
	var rect := GameSim.block_rect(cell, block)
	rect.position = rect.position.round()
	var look: Look = _looks.get(block)
	if look == null or look.hits != block.hits or look.id != block.id:
		look = _make_look(block)
		_looks[block] = look
	var frame := 0
	if look.speed > 0.0:
		# Neighbours are not in step, so a group never blinks as one.
		frame = posmod(int(_time * look.speed + cell.x * 0.7 + cell.y * 1.3), look.frames.size())
	elif block.id == "bell":
		frame = 1
	elif block.id in BlockArt.SHINY:
		# The light crosses this block step by step, then it moves on to the next one.
		frame = clampi(int(fmod(_time * SHINE_SPEED, SHINE_GAP) - cell.x * 2 - cell.y) + 1, 0, look.frames.size()) % look.frames.size()
	if _touched.has(cell):
		var swing := sin(_touched[cell] * 40.0) * _touched[cell] / WOBBLE_TIME
		if block.id == "bell":
			frame = roundi(swing * 1.4) + 1
		elif block.id == "gummy":
			rect = rect.grow_individual(swing * 3.0, -swing * 1.5, swing * 3.0, -swing * 1.5)
	draw_texture_rect(look.frames[frame], rect, false)
	if block.burning:
		draw_texture_rect(BlockArt.texture("burning", Color.ORANGE, 0, int(_time * 9.0) % 3), rect, false)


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
	# The fat level number needs more room.
	var from := 140.0 if sim.effects.has("print") else 118.0
	for id in sim.effects:
		var x := from + i * 26.0 if i < 5 else 390.0 + (i - 5) * 26.0
		var full := sim.tuning.duration(id)
		draw_texture(_art("badge" + id, Art.badge.bind(id)), Vector2(x, 3))
		draw_rect(Rect2(x - 3, 18, 19, 4), Art.OUTLINE)
		draw_rect(Rect2(x - 2, 19, roundf(17.0 * clampf(sim.effects[id] / full, 0.0, 1.0)), 2), Color("ffe040") if PowerUps.GOOD.has(id) else Art.BAD_SPARK)
		i += 1


func _draw_frame() -> void:
	draw_rect(Rect2(0, 0, 640, 24), Color("141a34"))
	var left := roundf(sim.wall_left) - 8.0
	var right := roundf(sim.wall_right)
	var top := GameSim.TOP
	var width := right + 8.0 - left
	if left > 0.0:
		# The photo stays visible outside the smaller arena, only calmer.
		for outside: Rect2 in [Rect2(0, 24, left, 336), Rect2(right + 8, 24, 632 - right, 336)]:
			draw_rect(outside, OUTSIDE)
	draw_rect(Rect2(left, top - 4, width, 1), WALL_LIGHT)
	draw_rect(Rect2(left, top - 3, width, 2), WALL_MID)
	draw_rect(Rect2(left, top - 1, width, 1), WALL_DARK)
	for x: float in [left, right]:
		draw_rect(Rect2(x, top, 8, 360 - top), WALL_MID)
		draw_rect(Rect2(x + 1, top, 2, 360 - top), WALL_LIGHT)
		draw_rect(Rect2(x + 6, top, 2, 360 - top), WALL_DARK)
		for y in range(int(top) + 20, 360, 40):
			draw_rect(Rect2(x, y, 8, 1), WALL_DARK)
			draw_rect(Rect2(x, y + 1, 8, 1), WALL_LIGHT)
	var start := 320.0 - sim.lives * 7.0
	for i in sim.lives:
		draw_texture(_heart, Vector2(roundf(start + i * 14.0) + 1, 7))
	_draw_timers()
