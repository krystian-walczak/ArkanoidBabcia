class_name GameSim
extends RefCounted
## The whole game simulation, without nodes or rendering. Units are 640x360 pixels.
## Bricks and walls only flip direction components, so the ball's steepness changes only
## at the paddle (and in the rare loop nudge). That rules out near-horizontal flight.

enum Ev { WALL, PADDLE, BRICK, LAUNCH, BALL_LOST, WON, LEVEL_LOST }

const LEFT := 8.0
const RIGHT := 632.0
const TOP := 28.0
const BOTTOM := 360.0
const PADDLE_Y := 334.0
const PADDLE_H := 10.0
const CELL := Vector2(24, 12)
const GRID := Vector2(8, 44)
const NO_HIT := Vector3(INF, 0, 0)
const MAX_SUBSTEP := 4.0
const MAX_ANGLE_LIMIT := 72.0


class Ball:
	var pos := Vector2.ZERO
	var dir := Vector2.UP
	var stuck := true
	var stick_offset := 0.0
	var idle := 0.0


var tuning: Tuning
var level: Level
var difficulty := 0
var paddle_x := 320.0
var balls: Array[Ball] = []
var bricks: Dictionary[Vector2i, String] = {}
var total_bricks := 0
var score := 0
var lives := 0
var finished := false
var god_mode := false
## Filled by step(): dictionaries with "type", "pos" and, for bricks, "cell" and "key".
var events: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()


func start(p_level: Level, p_tuning: Tuning, p_difficulty: int, rng_seed: int = 1) -> void:
	level = p_level
	tuning = p_tuning
	difficulty = p_difficulty
	_rng.seed = rng_seed
	bricks.clear()
	for y in level.rows.size():
		for x in level.rows[y].length():
			if level.rows[y][x] != ".":
				bricks[Vector2i(x, y)] = level.rows[y][x]
	total_bricks = bricks.size()
	score = 0
	lives = tuning.lives(difficulty)
	finished = false
	paddle_x = 320.0
	events.clear()
	_serve()


func paddle_width() -> float:
	return tuning.paddle_width(difficulty)


func ball_speed() -> float:
	return tuning.ball_speed(difficulty)


func progress() -> float:
	return 1.0 - float(bricks.size()) / maxf(total_bricks, 1.0)


func has_stuck_ball() -> bool:
	return balls.any(func(b: Ball) -> bool: return b.stuck)


static func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(GRID + Vector2(cell) * CELL, CELL)


## Click or Space.
func primary() -> void:
	if finished:
		return
	for b in balls:
		if b.stuck:
			b.stuck = false
			b.dir = _paddle_direction(b.pos.x)
			b.idle = 0.0
			_emit(Ev.LAUNCH, b.pos)


## Advances by dt seconds while the paddle moves by paddle_delta pixels.
func step(dt: float, paddle_delta: float) -> void:
	if finished:
		return
	var from := paddle_x
	var half := paddle_width() * 0.5
	var to := clampf(paddle_x + paddle_delta, LEFT + half, RIGHT - half)
	var steps := maxi(1, ceili(ball_speed() * dt / MAX_SUBSTEP))
	for i in steps:
		paddle_x = lerpf(from, to, float(i + 1) / steps)
		for b in balls:
			if b.stuck:
				_hold(b)
			else:
				_move_ball(b, dt / steps)
		if bricks.is_empty():
			win()
		if finished:
			break
		_remove_lost_balls()
		if finished:
			break
	paddle_x = to


func win() -> void:
	if not finished:
		bricks.clear()
		finished = true
		_emit(Ev.WON, Vector2(320, 180))


func break_brick(cell: Vector2i) -> void:
	var key := bricks[cell]
	bricks.erase(cell)
	score += tuning.brick_points
	events.append({"type": Ev.BRICK, "pos": cell_rect(cell).get_center(), "cell": cell, "key": key})


func _emit(type: Ev, pos: Vector2) -> void:
	events.append({"type": type, "pos": pos})


func _serve() -> void:
	var b := Ball.new()
	b.stick_offset = 6.0
	balls = [b]
	_hold(b)


func _hold(b: Ball) -> void:
	b.pos = Vector2(paddle_x + b.stick_offset, PADDLE_Y - tuning.ball_radius)


func _remove_lost_balls() -> void:
	for i in range(balls.size() - 1, -1, -1):
		var b := balls[i]
		if b.pos.y - tuning.ball_radius <= BOTTOM:
			continue
		if god_mode:
			b.pos.y = PADDLE_Y - tuning.ball_radius
			b.dir.y = -absf(b.dir.y)
			continue
		balls.remove_at(i)
	if not balls.is_empty():
		return
	lives -= 1
	_emit(Ev.BALL_LOST, Vector2(paddle_x, BOTTOM))
	if lives <= 0:
		finished = true
		_emit(Ev.LEVEL_LOST, Vector2(320, 180))
	else:
		_serve()


func _paddle_direction(x: float) -> Vector2:
	var reach := paddle_width() * 0.5 + tuning.ball_radius
	var offset := clampf((x - paddle_x) / reach, -1.0, 1.0)
	return Vector2.UP.rotated(deg_to_rad(offset * tuning.max_bounce_angle))


func _move_ball(b: Ball, dt: float) -> void:
	var r := tuning.ball_radius
	b.idle += dt
	if b.idle > tuning.loop_nudge_after:
		_nudge(b)
	var left := ball_speed() * dt
	# A few bounces can happen in one sub-step, for example in a corner.
	for _bounce in 8:
		var hit := Vector3(left, 0, 0)
		var kind := -1
		var hit_cell := Vector2i.ZERO

		if b.dir.x < 0.0:
			var t := maxf((LEFT + r - b.pos.x) / b.dir.x, 0.0)
			if t < hit.x:
				hit = Vector3(t, 1, 0)
				kind = Ev.WALL
		elif b.dir.x > 0.0:
			var t := maxf((RIGHT - r - b.pos.x) / b.dir.x, 0.0)
			if t < hit.x:
				hit = Vector3(t, -1, 0)
				kind = Ev.WALL
		if b.dir.y < 0.0:
			var t := maxf((TOP + r - b.pos.y) / b.dir.y, 0.0)
			if t < hit.x:
				hit = Vector3(t, 0, 1)
				kind = Ev.WALL
		elif b.dir.y > 0.0 and b.pos.y < PADDLE_Y + PADDLE_H:
			# A ball already level with the paddle can still be saved from the side.
			var t := maxf((PADDLE_Y - r - b.pos.y) / b.dir.y, 0.0)
			var x := b.pos.x + b.dir.x * t
			if t < hit.x and absf(x - paddle_x) <= paddle_width() * 0.5 + r * 0.8:
				hit = Vector3(t, 0, -1)
				kind = Ev.PADDLE

		var end := b.pos + b.dir * hit.x
		var lo := ((b.pos.min(end) - Vector2(r, r) - GRID) / CELL).floor()
		var hi := ((b.pos.max(end) + Vector2(r, r) - GRID) / CELL).floor()
		for cy in range(maxi(int(lo.y), 0), mini(int(hi.y), Level.ROWS - 1) + 1):
			for cx in range(maxi(int(lo.x), 0), mini(int(hi.x), Level.COLS - 1) + 1):
				var cell := Vector2i(cx, cy)
				if not bricks.has(cell):
					continue
				var h := sweep_circle(b.pos, b.dir, r, cell_rect(cell))
				if h.x < hit.x:
					hit = h
					kind = Ev.BRICK
					hit_cell = cell

		b.pos += b.dir * hit.x
		left -= hit.x
		if kind == -1:
			return
		if kind == Ev.PADDLE:
			b.dir = _paddle_direction(b.pos.x)
			b.idle = 0.0
			_emit(Ev.PADDLE, b.pos)
		else:
			b.dir = _reflect(b.dir, Vector2(hit.y, hit.z))
			if kind == Ev.BRICK:
				b.idle = 0.0
				break_brick(hit_cell)
			else:
				_emit(Ev.WALL, b.pos)


## Flips the components that point into the surface, the dominant axis first.
static func _reflect(dir: Vector2, normal: Vector2) -> Vector2:
	var flip_x := dir.x * normal.x < 0.0
	var flip_y := dir.y * normal.y < 0.0
	if flip_x and flip_y:
		if absf(normal.x) > absf(normal.y):
			flip_y = false
		else:
			flip_x = false
	var result := Vector2(-dir.x if flip_x else dir.x, -dir.y if flip_y else dir.y)
	if result.dot(normal) < 0.0:
		if result.x * normal.x < 0.0:
			result.x = -result.x
		if result.y * normal.y < 0.0:
			result.y = -result.y
	return result


## Turns a ball that has hit nothing useful for a while, to break endless loops.
func _nudge(b: Ball) -> void:
	b.idle = 0.0
	var vertical := signf(b.dir.y) if b.dir.y != 0.0 else -1.0
	var angle := rad_to_deg(atan2(b.dir.x, absf(b.dir.y)))
	var turn := tuning.loop_nudge_angle * (1.0 if _rng.randf() < 0.5 else -1.0)
	if absf(angle + turn) > minf(tuning.max_bounce_angle, MAX_ANGLE_LIMIT):
		turn = -turn
	var a := deg_to_rad(angle + turn)
	b.dir = Vector2(sin(a), cos(a) * vertical)


## First contact of a moving circle with a box: (distance, normal x, normal y).
static func sweep_circle(pos: Vector2, dir: Vector2, r: float, box: Rect2) -> Vector3:
	var nearest := pos.clamp(box.position, box.end)
	var gap := pos - nearest
	if gap.length_squared() < (r - 0.01) * (r - 0.01):
		# Already overlapping, for example after the ball grew.
		var n := gap.normalized()
		if gap == Vector2.ZERO:
			var c := (pos - box.get_center()) / box.size
			n = Vector2(signf(c.x), 0) if absf(c.x) > absf(c.y) else Vector2(0, signf(c.y))
		return Vector3(0, n.x, n.y) if dir.dot(n) < 0.0 else NO_HIT

	var best := NO_HIT
	if dir.x != 0.0:
		var face := box.position.x - r if dir.x > 0.0 else box.end.x + r
		var t := (face - pos.x) / dir.x
		var y := pos.y + dir.y * t
		if t > -0.02 and y >= box.position.y and y <= box.end.y:
			best = Vector3(maxf(t, 0.0), -signf(dir.x), 0)
	if dir.y != 0.0:
		var face := box.position.y - r if dir.y > 0.0 else box.end.y + r
		var t := (face - pos.y) / dir.y
		var x := pos.x + dir.x * t
		if t > -0.02 and t < best.x and x >= box.position.x and x <= box.end.x:
			best = Vector3(maxf(t, 0.0), 0, -signf(dir.y))
	for corner: Vector2 in [box.position, box.end, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)]:
		var m := pos - corner
		var along := m.dot(dir)
		var disc := along * along - m.length_squared() + r * r
		if along >= 0.0 or disc < 0.0:
			continue
		var t := maxf(-along - sqrt(disc), 0.0)
		if t < best.x:
			var n := (m + dir * t) / r
			best = Vector3(t, n.x, n.y)
	return best
