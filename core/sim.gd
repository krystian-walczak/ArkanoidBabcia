class_name GameSim
extends RefCounted
## The whole game simulation, without nodes or rendering. Units are 640x360 pixels.
## Bricks and walls only flip direction components, so the ball's steepness changes only
## at the paddle (and in the rare loop nudge). That rules out near-horizontal flight.

enum Ev { WALL, PADDLE, BRICK, LAUNCH, BALL_LOST, WON, LEVEL_LOST,
	CRACK, SOLID, CAUGHT, WARNING, LASER, FLOOR, HELP,
	EFFECT, MELT, HONEY, CHAIN, CHAIN_END, SHRINK, FADE }

## The full arena. The walls of the moment are wall_left, wall_right and ceiling.
const LEFT := 8.0
const RIGHT := 632.0
const TOP := 28.0
const BOTTOM := 360.0
const PADDLE_Y := 334.0
const PADDLE_H := 10.0
const FLOOR_Y := 352.0
const CELL := Vector2(24, 12)
const GRID := Vector2(8, 44)
const CAPSULE := Vector2(28, 14)
const NO_HIT := Vector3(INF, 0, 0)
const MAX_SUBSTEP := 4.0
const MAX_ANGLE_LIMIT := 72.0
## Room for the ball between the ceiling and the blocks after shrinking.
const SHRUNK_GAP := 16.0
const SHRUNK_COLUMNS := 4


class Ball:
	var pos := Vector2.ZERO
	var dir := Vector2.UP
	var stuck := true
	## Where it sits on the paddle, from -1 to 1 of paddle_reach(). It decides the release angle.
	var stick_at := 0.0
	var idle := 0.0
	var nudges := 0
	## Speed factor from the last ice, sand or gummy block. A new one replaces the old one.
	var boost := 1.0
	var boost_left := 0.0
	## Seconds until honey lets go.
	var held := 0.0


class Block:
	var id := "classic"
	var color := Color.WHITE
	## Hits left.
	var hits := 1
	## Wood on fire or a lit fuse.
	var burning := false
	## Distance from its cell while it glides to a new place, and where the glide began.
	var offset := Vector2.ZERO
	var glide_from := Vector2.ZERO


class Capsule:
	var id := ""
	var pos := Vector2.ZERO


var tuning: Tuning
var level: Level
var difficulty := 0
var level_index := 0
var paddle_x := 320.0
var balls: Array[Ball] = []
var bricks: Dictionary[Vector2i, Block] = {}
var reactions := Reactions.new()
var capsules: Array[Capsule] = []
var shots: Array[Vector2] = []
var wall_left := LEFT
var wall_right := RIGHT
var ceiling := TOP
## Shrinking steps made in this level.
var shrunk := 0
## Seconds left for each active timed effect.
var effects: Dictionary[String, float] = {}
var has_floor := false
## Destructible bricks at the start and now.
var total_bricks := 0
var left := 0
var score := 0
var lives := 0
var finished := false
var god_mode := false
## The debug sandbox never ends and never loses a ball.
var sandbox := false
## Filled by step(): dictionaries with "type", "pos" and sometimes "cell", "key" or "id".
var events: Array[Dictionary] = []
## Movement the slippery paddle still has to make.
var pending_slide := 0.0

var _rng := RandomNumberGenerator.new()
var _laser_wait := 0.0
var _quiet := 0.0
var _help_count := 0
## Seconds left of the current glide, and the walls before and after it (left, right, ceiling).
var _glide := 0.0
var _walls_from := Vector3(LEFT, RIGHT, TOP)
var _walls_to := Vector3(LEFT, RIGHT, TOP)


func start(p_level: Level, p_tuning: Tuning, p_difficulty: int, rng_seed: int = 1, p_score: int = 0,
		p_level_index: int = 0) -> void:
	level_index = p_level_index
	level = p_level
	tuning = p_tuning
	difficulty = p_difficulty
	_rng.seed = rng_seed
	bricks.clear()
	reactions = Reactions.new()
	left = 0
	for y in level.rows.size():
		for x in level.rows[y].length():
			var key := level.rows[y][x]
			if key != ".":
				place(Vector2i(x, y), level.material(key), level.colors.get(key, Color.WHITE))
	total_bricks = left
	score = p_score
	lives = tuning.lives(difficulty)
	finished = false
	sandbox = false
	paddle_x = 320.0
	capsules.clear()
	shots.clear()
	effects.clear()
	has_floor = false
	pending_slide = 0.0
	_laser_wait = 0.0
	_quiet = 0.0
	_help_count = 0
	wall_left = LEFT
	wall_right = RIGHT
	ceiling = TOP
	shrunk = 0
	_glide = 0.0
	events.clear()
	_serve()


## Puts a new block into a cell, replacing any old one.
func place(cell: Vector2i, id: String, color: Color) -> void:
	take(cell)
	var block := Block.new()
	block.id = id
	block.color = Materials.color_for(id, color)
	block.hits = Materials.hits(id)
	bricks[cell] = block
	left += int(not Materials.is_solid(id))


## Removes a block without any effect, points or drop.
func take(cell: Vector2i) -> void:
	if bricks.has(cell):
		left -= int(not Materials.is_solid(bricks[cell].id))
		bricks.erase(cell)


func paddle_width() -> float:
	var factor := 1.0
	if effects.has("wide"):
		factor = tuning.wide_factor
	elif effects.has("narrow"):
		factor = tuning.narrow_factor
	return tuning.paddle_width(difficulty) * clampf(factor, tuning.min_width_factor, tuning.max_width_factor)


## Without a ball: the speed of a ball that no block has changed.
func ball_speed(b: Ball = null) -> float:
	var factor := 1.0
	if effects.has("slow"):
		factor = tuning.slow_factor
	elif effects.has("fast"):
		factor = tuning.fast_factor
	if b and b.boost_left > 0.0:
		# Fades back smoothly.
		factor *= lerpf(1.0, b.boost, clampf(b.boost_left / tuning.block_speed_time, 0.0, 1.0))
	return tuning.ball_speed(difficulty) * tuning.level_speed(level_index) * clampf(factor, tuning.min_speed_factor, tuning.max_speed_factor)


func ball_radius() -> float:
	if effects.has("big"):
		return minf(tuning.ball_radius * tuning.big_ball_factor, 12.0)
	if effects.has("small"):
		return maxf(tuning.ball_radius * tuning.small_ball_factor, 2.5)
	return tuning.ball_radius


## Furthest distance from the paddle's centre at which a ball is saved. The same value scales the
## bounce angle, so the very edge gives exactly the steepest angle.
func paddle_reach() -> float:
	return paddle_width() * 0.5 + ball_radius() * tuning.paddle_edge_grace


func progress() -> float:
	return 1.0 - float(left) / maxf(total_bricks, 1.0)


func has_stuck_ball() -> bool:
	return balls.any(func(b: Ball) -> bool: return b.stuck)


static func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(GRID + Vector2(cell) * CELL, CELL)


## Where the block is now, also while it glides to its cell.
static func block_rect(cell: Vector2i, block: Block) -> Rect2:
	return Rect2(GRID + Vector2(cell) * CELL + block.offset, CELL)


func gliding() -> bool:
	return _glide > 0.0


func destructible_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in bricks:
		if not Materials.is_solid(bricks[cell].id):
			cells.append(cell)
	return cells


## Click or Space: releases a held ball, otherwise fires the laser.
func primary() -> void:
	if finished:
		return
	if not has_stuck_ball():
		fire()
		return
	for b in balls:
		if b.stuck:
			b.stuck = false
			b.dir = _paddle_direction(b.stick_at)
			b.idle = 0.0
			_emit(Ev.LAUNCH, b.pos)


## Fires if the laser is active and ready. Safe to call every frame while the button is held.
func fire() -> void:
	if finished or not effects.has("laser") or _laser_wait > 0.0:
		return
	_laser_wait = tuning.laser_interval
	var reach := paddle_width() * 0.5 - 7.0
	shots.append(Vector2(paddle_x - reach, PADDLE_Y - 4))
	shots.append(Vector2(paddle_x + reach, PADDLE_Y - 4))
	_emit(Ev.LASER, Vector2(paddle_x, PADDLE_Y))


## Advances by dt seconds while the player moves the paddle by paddle_delta pixels.
func step(dt: float, paddle_delta: float) -> void:
	if finished:
		return
	if balls.any(func(b: Ball) -> bool: return not b.stuck):
		_tick_effects(dt)
		_help_out(dt)
	_laser_wait = maxf(_laser_wait - dt, 0.0)
	_move_arena(dt)
	var half := paddle_width() * 0.5
	var from := clampf(paddle_x, wall_left + half, wall_right - half)
	var to := clampf(from + _controlled(paddle_delta, dt), wall_left + half, wall_right - half)
	if to == wall_left + half or to == wall_right - half:
		pending_slide = 0.0
	reactions.advance(self, dt)
	var fastest := ball_speed()
	for b in balls:
		fastest = maxf(fastest, ball_speed(b))
	var steps := maxi(1, ceili(fastest * dt / MAX_SUBSTEP))
	for i in steps:
		var paddle_from := lerpf(from, to, float(i) / steps)
		paddle_x = lerpf(from, to, float(i + 1) / steps)
		for b in balls:
			if b.stuck:
				_hold(b)
			else:
				_move_ball(b, dt / steps, paddle_from)
		if _all_done():
			win()
		if finished:
			break
		_remove_lost_balls()
		if finished:
			break
	paddle_x = to
	_keep_paddle_inside()
	if not finished:
		_move_shots(dt)
		_move_capsules(dt)
		if _all_done():
			win()


## A chain that destroyed the last block may finish first.
func _all_done() -> bool:
	return left <= 0 and not reactions.busy() and not sandbox


## Reversed controls flip the relative movement, so the paddle never jumps.
func _controlled(delta: float, dt: float) -> float:
	if effects.has("reversed"):
		return -delta
	if effects.has("slippery"):
		pending_slide += delta
		var move := pending_slide * (1.0 - exp(-dt / tuning.slippery_inertia))
		pending_slide -= move
		return move
	return delta


func win() -> void:
	if not finished:
		bricks.clear()
		reactions.clear()
		left = 0
		finished = true
		capsules.clear()
		shots.clear()
		effects.clear()
		_emit(Ev.WON, Vector2(320, 180))


func apply(id: String) -> void:
	events.append({"type": Ev.CAUGHT, "pos": Vector2(paddle_x, PADDLE_Y), "id": id})
	match id:
		"multi":
			_split_balls()
			return
		"floor":
			has_floor = true
			return
		"points":
			score += tuning.bonus_points
			return
		"life":
			lives = mini(lives + 1, 9)
			return
	var opposite: String = PowerUps.OPPOSITE.get(id, "")
	if effects.has(opposite):
		effects.erase(opposite)
	else:
		effects.erase(PowerUps.REPLACES.get(id, ""))
		effects[id] = tuning.reversed_time if id == "reversed" else tuning.effect_time
	pending_slide = 0.0
	_keep_paddle_inside()
	for b in balls:
		_keep_inside(b)


func drop(id: String, pos: Vector2) -> void:
	var c := Capsule.new()
	c.id = id
	c.pos = Vector2(clampf(pos.x, wall_left + CAPSULE.x * 0.5, wall_right - CAPSULE.x * 0.5), pos.y)
	capsules.append(c)


## A hit by the ball, the laser or the help. A strong hit destroys the block at once.
func hit_brick(cell: Vector2i, strong: bool = false) -> void:
	damage(cell, Reactions.ALL_HITS if strong else 1, null, reactions.clock)


## The only way blocks lose hits. chain is null for a direct hit.
func damage(cell: Vector2i, hits: int, chain: Reactions.Chain, at: float) -> void:
	var block := bricks[cell]
	if Materials.is_solid(block.id):
		if chain == null:
			events.append({"type": Ev.SOLID, "pos": block_rect(cell, block).get_center(), "cell": cell, "block": block})
		return
	_quiet = 0.0
	block.hits -= hits
	if block.hits > 0:
		events.append({"type": Ev.CRACK, "pos": block_rect(cell, block).get_center(), "cell": cell, "block": block, "step": chain.length if chain else 0})
	else:
		remove(cell, chain)
	# A bell rings with every hit, everything else reacts when it breaks.
	if Materials.has(block.id, "effect") and (block.hits <= 0 or block.id == "bell"):
		reactions.activate(self, chain, cell, block, at)


## Destroys a block: points, power-up and debris, but no reaction of its own.
func remove(cell: Vector2i, chain: Reactions.Chain) -> void:
	var block := bricks[cell]
	var pos := block_rect(cell, block).get_center()
	bricks.erase(cell)
	left -= 1
	_quiet = 0.0
	if chain:
		chain.destroyed += 1
	add_points(tuning.brick_points + roundi(Materials.value(block.id, "bonus", tuning, 0.0)))
	events.append({"type": Ev.BRICK, "pos": pos, "cell": cell, "block": block, "step": chain.length if chain else 0})
	var promised: String = Materials.TABLE[block.id].get("drop", "")
	if promised == "" and (capsules.size() >= tuning.max_falling or _rng.randf() >= tuning.drop_chance):
		return
	if chain and chain.drops >= tuning.max_drops_per_chain:
		if promised != "":
			add_points(tuning.points_instead_of_drop)
		return
	if chain:
		chain.drops += 1
	var bad_share := tuning.bad_share(difficulty, level_index)
	if promised != "":
		bad_share = tuning.gift_bad_share if promised == "any" else 0.0
	drop(PowerUps.pick(_rng, _rng.randf() < bad_share), pos)


func add_points(points: int) -> void:
	score += roundi(points * (tuning.fewer_points_factor if effects.has("fewer") else 1.0))


## Ice that melts keeps its place but becomes another material.
func transform(cell: Vector2i, id: String) -> void:
	var block := bricks[cell]
	block.id = id
	block.color = Materials.color_for(id, block.color)
	block.hits = Materials.hits(id)
	events.append({"type": Ev.MELT, "pos": block_rect(cell, block).get_center(), "cell": cell, "block": block})


## Something to show: blast, rocket, spark, splash, flame, ring, steam or arc.
func effect(kind: String, from: Vector2, to: Vector2, chain: Reactions.Chain, radius: float) -> void:
	events.append({"type": Ev.EFFECT, "pos": from, "to": to, "kind": kind, "step": chain.length, "radius": radius})


func chain_grew(chain: Reactions.Chain, cell: Vector2i) -> void:
	_quiet = 0.0
	if chain.length > 1:
		add_points(tuning.chain_points * mini(chain.length - 1, 20))
	events.append({"type": Ev.CHAIN, "pos": cell_rect(cell).get_center(), "length": chain.length})


func chain_ended(chain: Reactions.Chain) -> void:
	events.append({"type": Ev.CHAIN_END, "pos": Vector2(320, 180), "length": chain.length, "destroyed": chain.destroyed})


func _emit(type: Ev, pos: Vector2) -> void:
	events.append({"type": type, "pos": pos})


func _tick_effects(dt: float) -> void:
	for id: String in effects.keys():
		var before := effects[id]
		effects[id] = before - dt
		if id == "reversed" and before > tuning.reversed_warning and effects[id] <= tuning.reversed_warning:
			_emit(Ev.WARNING, Vector2(paddle_x, PADDLE_Y))
		if effects[id] <= 0.0:
			effects.erase(id)
			if id == "slippery":
				pending_slide = 0.0


## With few bricks left and no hit for a while: first a laser capsule, then a brick breaks.
func _help_out(dt: float) -> void:
	if sandbox:
		return
	_quiet += dt
	# The walls come first. The old help waits until they cannot move any further.
	if gliding():
		_quiet = 0.0
	if _wants_to_shrink():
		if _quiet >= tuning.shrink_after and not reactions.busy():
			_shrink()
		return
	if left > tuning.help_when_left or left == 0 or _quiet < tuning.help_after:
		return
	_quiet = 0.0
	_help_count += 1
	var cells := destructible_cells()
	var cell := cells[_rng.randi_range(0, cells.size() - 1)]
	_emit(Ev.HELP, block_rect(cell, bricks[cell]).get_center())
	if _help_count % 2 == 1:
		drop("laser", Vector2(paddle_x, 200))
	else:
		hit_brick(cell, true)


func _wants_to_shrink() -> bool:
	if shrunk >= tuning.shrink_steps or left <= 0 or left > mini(tuning.shrink_when_left, ceili(total_bricks * tuning.shrink_when_share)):
		return false
	return shrunk > 0 or left == 1 or _spread() >= tuning.shrink_spread


## Largest distance between two of the remaining blocks.
func _spread() -> float:
	var cells := destructible_cells()
	var furthest := 0.0
	for i in cells.size():
		for j in i:
			furthest = maxf(furthest, (Vector2(cells[i] - cells[j]) * CELL).length())
	return furthest


## For Game Master mode: thins the level out and shrinks at once.
func shrink_now() -> void:
	if finished or sandbox or gliding() or shrunk >= maxi(tuning.shrink_steps, 1):
		return
	reactions.clear()
	var cells := destructible_cells()
	for i in cells.size():
		# Keeps blocks from all over the picture.
		if cells.size() > tuning.shrink_when_left and i % ceili(float(cells.size()) / tuning.shrink_when_left) != 0:
			take(cells[i])
	_shrink()


## Starts one step: new walls, and a compact group of blocks below the new ceiling. Blocks change
## cells at once and glide there. Walls and blocks share one clock, so no block leaves the arena.
func _shrink() -> void:
	shrunk += 1
	_quiet = 0.0
	var part := minf(float(shrunk) / maxi(tuning.shrink_steps, 1), 1.0)
	var inset := (RIGHT - LEFT) * (1.0 - tuning.shrink_min_width) * 0.5 * part
	_walls_from = Vector3(wall_left, wall_right, ceiling)
	_walls_to = Vector3(LEFT + inset, RIGHT - inset, TOP + tuning.shrink_ceiling * part)
	_glide = tuning.shrink_time
	for cell: Vector2i in bricks.keys():
		if Materials.is_solid(bricks[cell].id):
			events.append({"type": Ev.FADE, "pos": cell_rect(cell).get_center(), "cell": cell, "block": bricks[cell]})
			take(cell)
	# Rows keep their order from top to bottom, and blocks in a row from left to right.
	var cells := destructible_cells()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var columns := maxi(SHRUNK_COLUMNS, ceili(cells.size() / 4.0))
	var top_row := ceili((_walls_to.z + SHRUNK_GAP - GRID.y) / CELL.y)
	var moved: Dictionary[Vector2i, Block] = {}
	for start in range(0, cells.size(), columns):
		var row := cells.slice(start, start + columns)
		row.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
		for i in row.size():
			var target := Vector2i(Level.COLS / 2 - row.size() / 2 + i, top_row + start / columns)
			var block := bricks[row[i]]
			block.glide_from = Vector2(row[i] - target) * CELL
			block.offset = block.glide_from
			moved[target] = block
	bricks = moved
	events.append({"type": Ev.SHRINK, "pos": Vector2(320, 180), "step": shrunk})


## Moves walls and blocks, and gently pushes everything back inside.
func _move_arena(dt: float) -> void:
	if not gliding():
		return
	_glide = maxf(_glide - dt, 0.0)
	var done := smoothstep(0.0, 1.0, 1.0 - _glide / maxf(tuning.shrink_time, 0.01))
	var walls := _walls_from.lerp(_walls_to, done)
	wall_left = walls.x
	wall_right = walls.y
	ceiling = walls.z
	for cell in bricks:
		bricks[cell].offset = bricks[cell].glide_from * (1.0 - done)
	for b in balls:
		_keep_inside(b)
	for c in capsules:
		c.pos.x = clampf(c.pos.x, wall_left + CAPSULE.x * 0.5, wall_right - CAPSULE.x * 0.5)
		c.pos.y = maxf(c.pos.y, ceiling + CAPSULE.y * 0.5)
	for i in shots.size():
		shots[i].x = clampf(shots[i].x, wall_left + 2.0, wall_right - 2.0)


## The cell of the block at a point, or (-1, -1).
func block_at(pos: Vector2) -> Vector2i:
	if gliding():
		for cell in bricks:
			if block_rect(cell, bricks[cell]).has_point(pos):
				return cell
		return Vector2i(-1, -1)
	var cell := Vector2i(((pos - GRID) / CELL).floor())
	return cell if bricks.has(cell) else Vector2i(-1, -1)


func _serve() -> void:
	var b := Ball.new()
	b.stick_at = 6.0 / paddle_reach()
	balls = [b]
	_hold(b)


func _hold(b: Ball) -> void:
	b.pos = Vector2(paddle_x + b.stick_at * paddle_reach(), PADDLE_Y - ball_radius())
	_keep_inside(b)


## The same for a paddle that has just grown, also when a bad effect ends.
func _keep_paddle_inside() -> void:
	var half := paddle_width() * 0.5
	paddle_x = clampf(paddle_x, wall_left + half, wall_right - half)


## A ball that has just grown must not stick into a wall.
func _keep_inside(b: Ball) -> void:
	var r := ball_radius()
	b.pos.x = clampf(b.pos.x, wall_left + r, wall_right - r)
	b.pos.y = maxf(b.pos.y, ceiling + r)


func _split_balls() -> void:
	for b in balls.duplicate():
		if b.stuck or balls.size() >= 9:
			continue
		var angle := rad_to_deg(atan2(b.dir.x, absf(b.dir.y)))
		for turn: float in [-20.0, 20.0]:
			var extra := Ball.new()
			extra.stuck = false
			extra.pos = b.pos
			var a := deg_to_rad(clampf(angle + turn, -tuning.max_bounce_angle, tuning.max_bounce_angle))
			extra.dir = Vector2(sin(a), cos(a) * (1.0 if b.dir.y > 0.0 else -1.0))
			balls.append(extra)


func _remove_lost_balls() -> void:
	var r := ball_radius()
	for i in range(balls.size() - 1, -1, -1):
		var b := balls[i]
		if b.stuck:
			continue
		if has_floor and b.dir.y > 0.0 and b.pos.y + r >= FLOOR_Y:
			has_floor = false
			b.pos.y = FLOOR_Y - r
			b.dir.y = -b.dir.y
			_emit(Ev.FLOOR, b.pos)
			continue
		if b.pos.y - r <= BOTTOM:
			continue
		if god_mode or sandbox or left <= 0:
			b.pos.y = PADDLE_Y - r
			b.dir.y = -absf(b.dir.y)
			continue
		balls.remove_at(i)
	if not balls.is_empty():
		return
	lives -= 1
	for id in PowerUps.BAD:
		effects.erase(id)
	pending_slide = 0.0
	capsules.clear()
	shots.clear()
	_emit(Ev.BALL_LOST, Vector2(paddle_x, BOTTOM))
	if lives <= 0:
		finished = true
		_emit(Ev.LEVEL_LOST, Vector2(320, 180))
	else:
		_serve()


func _move_shots(dt: float) -> void:
	var steps := maxi(1, ceili(tuning.laser_speed * dt / 6.0))
	for i in range(shots.size() - 1, -1, -1):
		for s in steps:
			shots[i].y -= tuning.laser_speed * dt / steps
			var cell := block_at(shots[i])
			var hit := cell.x >= 0
			if hit:
				hit_brick(cell)
			if hit or shots[i].y < ceiling:
				shots.remove_at(i)
				break


func _move_capsules(dt: float) -> void:
	var paddle := Rect2(paddle_x - paddle_width() * 0.5, PADDLE_Y, paddle_width(), PADDLE_H)
	for c in capsules.duplicate():
		c.pos.y += tuning.capsule_speed * dt
		if paddle.intersects(Rect2(c.pos - CAPSULE * 0.5, CAPSULE)):
			capsules.erase(c)
			apply(c.id)
		elif c.pos.y > BOTTOM + CAPSULE.y:
			capsules.erase(c)


## The only place that decides a paddle angle. at: -1 left edge, 0 centre, 1 right edge.
func _paddle_direction(at: float) -> Vector2:
	return Vector2.UP.rotated(deg_to_rad(clampf(at, -1.0, 1.0) * tuning.max_bounce_angle))


## One rule for the top, corners and sides: a falling ball is saved at the first moment when it is
## within reach of the paddle and its centre is not deeper than paddle_save_depth.
## The paddle moves from paddle_from (at distance 0) with paddle_slope pixels per pixel of ball path.
## Returns the distance to that moment, or INF.
func _paddle_contact(b: Ball, distance: float, paddle_from: float, paddle_slope: float) -> float:
	if b.dir.y <= 0.0:
		return INF
	var begin := maxf((PADDLE_Y - ball_radius() - b.pos.y) / b.dir.y, 0.0)
	var end := minf((PADDLE_Y + tuning.paddle_save_depth - b.pos.y) / b.dir.y, distance)
	var gap := b.pos.x - paddle_from
	var closing := b.dir.x - paddle_slope
	var reach := paddle_reach()
	if is_zero_approx(closing):
		if absf(gap) > reach:
			return INF
	else:
		var first := (-reach - gap) / closing
		var second := (reach - gap) / closing
		begin = maxf(begin, minf(first, second))
		end = minf(end, maxf(first, second))
	return begin if begin <= end else INF


func _move_ball(b: Ball, dt: float, paddle_from: float) -> void:
	var r := ball_radius()
	if b.held > 0.0:
		b.held -= dt
		if b.held > 0.0:
			return
		dt = -b.held
		b.held = 0.0
	b.idle += dt
	if b.idle > tuning.loop_nudge_after:
		_nudge(b)
	var full := ball_speed(b) * dt
	b.boost_left = maxf(b.boost_left - dt, 0.0)
	var distance := full
	var paddle_slope := (paddle_x - paddle_from) / maxf(full, 0.0001)
	# A few contacts can happen in one sub-step, for example in a corner.
	for _contact in 12:
		var hit := Vector3(distance, 0, 0)
		var kind := -1
		var hit_cell := Vector2i.ZERO

		if b.dir.x < 0.0:
			var t := maxf((wall_left + r - b.pos.x) / b.dir.x, 0.0)
			if t < hit.x:
				hit = Vector3(t, 1, 0)
				kind = Ev.WALL
		elif b.dir.x > 0.0:
			var t := maxf((wall_right - r - b.pos.x) / b.dir.x, 0.0)
			if t < hit.x:
				hit = Vector3(t, -1, 0)
				kind = Ev.WALL
		if b.dir.y < 0.0:
			var t := maxf((ceiling + r - b.pos.y) / b.dir.y, 0.0)
			if t < hit.x:
				hit = Vector3(t, 0, 1)
				kind = Ev.WALL
		var paddle_now := paddle_from + paddle_slope * (full - distance)
		var saved_at := _paddle_contact(b, distance, paddle_now, paddle_slope)
		if saved_at <= hit.x:
			hit = Vector3(saved_at, 0, -1)
			kind = Ev.PADDLE

		var end := b.pos + b.dir * hit.x
		var lo := ((b.pos.min(end) - Vector2(r, r) - GRID) / CELL).floor()
		var hi := ((b.pos.max(end) + Vector2(r, r) - GRID) / CELL).floor()
		# Gliding blocks are between cells, and there are only a few of them.
		if gliding():
			lo = Vector2.ZERO
			hi = -Vector2.ONE
			for cell in bricks:
				var h := sweep_circle(b.pos, b.dir, r, block_rect(cell, bricks[cell]))
				if h.x < hit.x:
					hit = h
					kind = Ev.BRICK
					hit_cell = cell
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
		distance -= hit.x
		if kind == -1:
			return
		if kind == Ev.PADDLE:
			var touched := b.pos
			var incoming := b.dir
			b.idle = 0.0
			b.stick_at = clampf((b.pos.x - paddle_now - paddle_slope * hit.x) / paddle_reach(), -1.0, 1.0)
			b.dir = _paddle_direction(b.stick_at)
			# A late save from the side lifts the ball onto the paddle, never through it.
			b.pos.y = minf(b.pos.y, PADDLE_Y - r)
			events.append({"type": Ev.PADDLE, "pos": touched, "in": incoming, "out": b.dir, "at": b.stick_at})
			if effects.has("sticky"):
				b.stuck = true
				_hold(b)
				return
			continue
		var normal := Vector2(hit.y, hit.z)
		if kind == Ev.WALL:
			b.dir = _reflect(b.dir, normal)
			_emit(Ev.WALL, b.pos)
			continue
		var id := bricks[hit_cell].id
		var solid := Materials.is_solid(id)
		var pierce := effects.has("pierce")
		if solid or not (pierce or Materials.has(id, "through")):
			b.dir = _reflect(b.dir, normal)
		if not solid:
			b.idle = 0.0
		hit_brick(hit_cell, pierce)
		if pierce:
			continue
		if Materials.has(id, "speed"):
			b.boost = Materials.value(id, "speed", tuning, 1.0)
			b.boost_left = tuning.block_speed_time
		if Materials.has(id, "hold"):
			# The honey is already gone, so nothing can trap the ball. It just waits in the air.
			b.held = Materials.value(id, "hold", tuning, 0.0)
			_emit(Ev.HONEY, b.pos)
			return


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


## Turns a ball that has hit nothing useful for a while, to break endless loops. The turn follows a
## fixed pattern, so the same situation always ends the same way.
func _nudge(b: Ball) -> void:
	b.idle = 0.0
	var vertical := signf(b.dir.y) if b.dir.y != 0.0 else -1.0
	var angle := rad_to_deg(atan2(b.dir.x, absf(b.dir.y)))
	b.nudges += 1
	var towards_middle := 1.0 if b.pos.x < (wall_left + wall_right) * 0.5 else -1.0
	var turn := tuning.loop_nudge_angle * towards_middle * (1.0 + 0.5 * (b.nudges % 3))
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
