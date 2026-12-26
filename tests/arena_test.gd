extends SceneTree
## Tests the shrinking arena. Run all, or only some parts:
## godot --headless --path . --script res://tests/arena_test.gd [-- _rules _fuzz_a ...]

const SPEED_IDS: Array[String] = ["fast", "slow", "big", "small", "wide", "narrow", "sticky", "slippery", "reversed", "laser", "multi", "floor", "pierce"]

var _checks := 0
var _failures := 0


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for test: Callable in [_rules, _spread_out, _big_blocks, _not_in_chain, _shape, _full_walls, _steel, _help_later, _corners, _honey, _fuzz_a, _fuzz_b, _fuzz_c, _fuzz_d]:
		if not only.is_empty() and String(test.get_method()) not in only:
			continue
		var checks := _checks
		var before := _failures
		test.call()
		print("%s: %d checks, %d failed" % [test.get_method(), _checks - checks, _failures - before])
	print("ARENA TEST PASSED" if _failures == 0 else "ARENA TEST FAILED")
	quit(mini(_failures, 1))


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		if _failures <= 20:
			print("  FAIL: ", what)


## A level of 100 blocks of which only the given ones are left.
func _sim(blocks: Dictionary, difficulty: int = 0) -> GameSim:
	var level := Level.new()
	level.types["c"] = "classic"
	level.colors["c"] = Color.RED
	level.rows = PackedStringArray(["c".repeat(25) + ".", "c".repeat(25) + ".", "c".repeat(25) + ".", "c".repeat(25) + "."])
	var t := Tuning.new()
	t.drop_chance = 0.0
	t.loop_nudge_after = 1000.0
	var sim := GameSim.new()
	sim.start(level, t, difficulty)
	sim.god_mode = true
	for cell: Vector2i in sim.bricks.keys():
		sim.take(cell)
	for cell: Vector2i in blocks:
		sim.place(cell, blocks[cell], Color.RED)
	return sim


## A ball that flies up and down where there are no blocks.
func _idle(sim: GameSim, x: float = 320.0) -> void:
	sim.balls[0].stuck = false
	sim.balls[0].pos = Vector2(x, 250)
	sim.balls[0].dir = Vector2.UP


func _run(sim: GameSim, seconds: float) -> Array[int]:
	var found: Array[int] = []
	for i in roundi(seconds * 60.0):
		sim.step(1.0 / 60.0, 0.0)
		for e in sim.events:
			found.append(e.type)
		sim.events.clear()
	return found


func _rules() -> void:
	# Two blocks far apart, never hit: a step after 4 s, not before.
	var sim := _sim({Vector2i(0, 0): "classic", Vector2i(25, 0): "classic"})
	_idle(sim)
	_check(GameSim.Ev.SHRINK not in _run(sim, 3.9), "shrank too early")
	_check(GameSim.Ev.SHRINK in _run(sim, 0.3), "did not shrink after 4 s")
	# Too many blocks.
	var many := {}
	for i in Tuning.new().shrink_when_left + 1:
		many[Vector2i(i, 0)] = "classic"
	sim = _sim(many)
	_idle(sim, 600.0)
	_check(GameSim.Ev.SHRINK not in _run(sim, 10.0), "shrank with too many blocks")
	# A held ball stops the clock.
	sim = _sim({Vector2i(0, 0): "classic", Vector2i(25, 0): "classic"})
	_check(GameSim.Ev.SHRINK not in _run(sim, 20.0), "shrank before the launch")
	# Switched off.
	sim = _sim({Vector2i(0, 0): "classic", Vector2i(25, 0): "classic"})
	sim.tuning.shrink_steps = 0
	_idle(sim)
	_check(GameSim.Ev.SHRINK not in _run(sim, 10.0), "shrank although it is off")
	# The next level has the full arena.
	sim = _sim({Vector2i(0, 0): "classic", Vector2i(25, 0): "classic"})
	_idle(sim)
	_run(sim, 9.0)
	_check(sim.wall_left > GameSim.LEFT, "walls did not move")
	sim.start(sim.level, sim.tuning, 0)
	_check(sim.wall_left == GameSim.LEFT and sim.wall_right == GameSim.RIGHT and sim.shrunk == 0 and not sim.gliding(), "the arena was not restored")


func _spread_out() -> void:
	var sim := _sim({Vector2i(12, 0): "classic", Vector2i(13, 5): "classic"})
	_idle(sim, 200.0)
	_check(GameSim.Ev.SHRINK not in _run(sim, 10.0), "shrank although all blocks are in the middle")
	sim = _sim({Vector2i(0, 0): "classic"})
	_idle(sim)
	_check(GameSim.Ev.SHRINK in _run(sim, 4.2), "a single block should count")


## Bigger blocks and a full row: nothing overlaps, everything stays inside.
func _big_blocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wider := 0
	for run in 1000:
		var sim := _sim({})
		for i in 200:
			var size := Vector2i(rng.randi_range(1, 4), rng.randi_range(1, 3))
			var cell := Vector2i(rng.randi_range(0, 26 - size.x), rng.randi_range(0, 14 - size.y))
			var used := 0
			for c in sim.bricks:
				used += sim.bricks[c].size.x * sim.bricks[c].size.y
			if sim.left < 16 and used + size.x * size.y <= GameSim.MAX_GROUP_CELLS:
				sim.place(cell, "classic", Color.RED, size)
		_covers(sim)
		var count := sim.left
		sim.shrink_now()
		_check(sim.left == count, "blocks lost: %d of %d" % [sim.left, count])
		_covers(sim)
		while sim.gliding():
			sim.step(1.0 / 60.0, 0.0)
		_inside(sim, "run %d" % run)
		for cell in sim.bricks:
			wider += int(cell.x < 9 or cell.x + sim.bricks[cell].size.x > 17)
	print("  %d big blocks beside the group" % wider)


## Every cell belongs to exactly one block.
func _covers(sim: GameSim) -> void:
	var owner := {}
	for cell in sim.bricks:
		for c in GameSim.cells_of(cell, sim.bricks[cell].size):
			_check(not owner.has(c) and sim.anchor(c) == cell, "cell %s has two blocks" % c)
			owner[c] = cell
	_check(owner.size() == sim.bricks.size() + sim.cover.size(), "old cells remain")


func _not_in_chain() -> void:
	# A long fuse burns while the time runs out.
	var blocks := {Vector2i(0, 0): "wood", Vector2i(25, 9): "classic", Vector2i(1, 0): "explosive"}
	var sim := _sim(blocks)
	sim.tuning.fuse_time = 3.0
	sim.tuning.shrink_after = 0.5
	_idle(sim)
	sim.place(Vector2i(0, 1), "fire", Color.RED)
	sim.hit_brick(Vector2i(0, 1))
	var waited := false
	for i in 60 * 12:
		var busy := sim.reactions.busy()
		sim.step(1.0 / 60.0, 0.0)
		for e in sim.events:
			if e.type == GameSim.Ev.SHRINK:
				_check(not sim.reactions.busy(), "shrank during a chain")
				waited = true
		sim.events.clear()
		_check(not (busy and sim.gliding() and not waited), "glides during a chain")
	_check(waited, "never shrank after the chain")


func _shape() -> void:
	for count in range(1, 17):
		var blocks := {}
		for i in count:
			blocks[Vector2i((i * 11) % 26, (i * 5) % 14)] = "concrete" if i % 2 else "gummy"
		var sim := _sim(blocks)
		var rows := {}
		for cell in sim.bricks:
			rows[sim.bricks[cell]] = cell.y
		var damaged: GameSim.Block = sim.bricks.values()[0]
		damaged.hits = 1
		var before := sim.bricks.values()
		sim.shrink_now()
		_check(sim.bricks.size() == count and before.all(func(b: GameSim.Block) -> bool: return b in sim.bricks.values()), "%d blocks: some are lost" % count)
		for step in 3:
			sim.step(0.0, 0.0)
			while sim.gliding():
				sim.step(1.0 / 60.0, 0.0)
				_inside(sim, "%d blocks, step %d" % [count, step])
			for cell in sim.bricks:
				_check(sim.bricks[cell].offset == Vector2.ZERO, "a block stopped between cells")
			for cell in sim.bricks:
				_check(cell.x >= 9 and cell.x <= 16, "%d blocks: column %d is not in the middle" % [count, cell.x])
				_check(cell.y == rows[sim.bricks[cell]], "%d blocks: a block changed its row" % count)
			sim.shrink_now()
		_check(damaged.hits == 1 and damaged in sim.bricks.values(), "damage changed")
		_check(sim.shrunk == 3, "%d steps" % sim.shrunk)
		sim.shrink_now()
		_check(sim.shrunk == 3, "a fourth step")


func _full_walls() -> void:
	var sim := _sim({Vector2i(0, 0): "classic", Vector2i(25, 0): "classic"})
	_idle(sim, 320.0)
	sim.tuning.help_when_left = 0
	for cell in sim.bricks:
		sim.bricks[cell].hits = 1000
	for i in 3:
		sim.shrink_now()
		_run(sim, 2.0)
	var share := (sim.wall_right - sim.wall_left) / (GameSim.RIGHT - GameSim.LEFT)
	_check(absf(share - 0.55) < 0.001, "smallest width is %.3f" % share)
	_check(is_equal_approx(sim.wall_left - GameSim.LEFT, GameSim.RIGHT - sim.wall_right), "not in the middle")
	var lowest := 0.0
	for cell in sim.bricks:
		lowest = maxf(lowest, GameSim.cell_rect(cell).end.y)
	_check(GameSim.PADDLE_Y - lowest >= 150.0, "only %.0f px above the paddle" % (GameSim.PADDLE_Y - lowest))
	# The paddle and the ball keep their size and speed.
	_check(sim.paddle_width() == sim.tuning.easy_paddle_width and is_equal_approx(sim.ball_speed(), sim.tuning.ball_speed(0) * sim.tuning.level_speed(0)), "paddle or speed changed")
	# The paddle reaches both new walls and nothing beyond.
	for way: float in [-400.0, 400.0]:
		sim.step(1.0 / 60.0, way)
		var edge := sim.paddle_x + signf(way) * sim.paddle_width() * 0.5
		_check(is_equal_approx(edge, sim.wall_left if way < 0.0 else sim.wall_right), "paddle stops at %.1f" % edge)


func _steel() -> void:
	var sim := _sim({Vector2i(0, 0): "wood", Vector2i(20, 3): "classic", Vector2i(5, 5): "steel", Vector2i(6, 5): "steel"})
	_idle(sim, 600.0)
	var found := _run(sim, 4.3)
	_check(found.count(GameSim.Ev.FADE) == 2, "steel should fade")
	_check(sim.bricks.size() == 2 and sim.left == 2, "%d blocks remain" % sim.bricks.size())


## The old help comes only after the last step.
func _help_later() -> void:
	var sim := _sim({Vector2i(0, 0): "classic", Vector2i(25, 0): "classic"})
	# Out of the way of the group in the middle.
	_idle(sim, 200.0)
	var order: Array[int] = []
	for i in 60 * 120:
		sim.step(1.0 / 60.0, 0.0)
		for e in sim.events:
			if e.type in [GameSim.Ev.SHRINK, GameSim.Ev.HELP]:
				order.append(e.type)
		sim.events.clear()
		if sim.finished:
			break
	_check(order.slice(0, 4) == [GameSim.Ev.SHRINK, GameSim.Ev.SHRINK, GameSim.Ev.SHRINK, GameSim.Ev.HELP], "order: %s" % [order])
	_check(sim.finished, "the help did not finish the level")


## Ball, paddle and capsule in every corner while the walls arrive.
func _corners() -> void:
	for x: float in [13.0, 20.0, 60.0, 580.0, 627.0]:
		for y: float in [33.0, 60.0, 150.0, 300.0, 328.0]:
			for angle in range(0, 360, 20):
				if absi(angle % 180 - 90) < 25:
					continue
				var sim := _sim({Vector2i(1, 1): "concrete", Vector2i(24, 9): "concrete", Vector2i(12, 5): "honey"})
				_idle(sim)
				sim.balls[0].pos = Vector2(x, y)
				sim.balls[0].dir = Vector2.UP.rotated(deg_to_rad(angle))
				sim.paddle_x = x
				sim.drop("wide", Vector2(x, y))
				sim.shrink_now()
				for i in 130:
					sim.step(1.0 / 60.0, -5.0 if x < 320.0 else 5.0)
					if not _inside(sim, "x %.0f y %.0f angle %d frame %d" % [x, y, angle, i]):
						return


func _honey() -> void:
	# Held by honey while the walls pass: pushed along, released on time, still flying.
	for x: float in [14.0, 40.0, 600.0]:
		var sim := _sim({Vector2i(1, 9): "classic", Vector2i(24, 1): "classic"})
		_idle(sim)
		var b := sim.balls[0]
		b.pos = Vector2(x, 40)
		b.held = 0.3
		sim.shrink_now()
		_run(sim, 0.35)
		_check(b.held <= 0.0, "honey did not let go")
		for i in 100:
			sim.step(1.0 / 60.0, 0.0)
			_inside(sim, "honey at %.0f" % x)


## True if everything is inside the walls of this moment.
func _inside(sim: GameSim, where: String) -> bool:
	var before := _failures
	var r := sim.ball_radius()
	for b in sim.balls:
		_check(b.pos.x >= sim.wall_left + r - 0.01 and b.pos.x <= sim.wall_right - r + 0.01 and b.pos.y >= GameSim.TOP + r - 0.01, "ball outside at %s: %s" % [b.pos, where])
		_check(absf(b.dir.length() - 1.0) < 0.001 and b.dir.is_finite(), "ball direction %s: %s" % [b.dir, where])
	var half := sim.paddle_width() * 0.5
	_check(sim.paddle_x - half >= sim.wall_left - 0.01 and sim.paddle_x + half <= sim.wall_right + 0.01, "paddle outside: " + where)
	for c in sim.capsules:
		_check(c.pos.x >= sim.wall_left + 13.9 and c.pos.x <= sim.wall_right - 13.9, "capsule outside: " + where)
	for cell in sim.bricks:
		var rect := GameSim.block_rect(cell, sim.bricks[cell])
		_check(rect.position.x >= sim.wall_left - 0.01 and rect.end.x <= sim.wall_right + 0.01 and rect.position.y >= GameSim.TOP, "block outside: " + where)
	return _failures == before


func _fuzz_a() -> void:
	_fuzz(1)


func _fuzz_b() -> void:
	_fuzz(2)


func _fuzz_c() -> void:
	_fuzz(3)


func _fuzz_d() -> void:
	_fuzz(4)


## Random blocks, power-ups, frame rates and paddle moves. No ball may stay inside a block or
## leave the arena, no ball is lost by a wall, and every game must end.
func _fuzz(number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	seed(number)
	var ids := Materials.all()
	var longest := 0.0
	for game in 150:
		var blocks := {}
		for i in rng.randi_range(1, 8):
			blocks[Vector2i(rng.randi_range(0, 25), rng.randi_range(0, 13))] = ids[rng.randi() % ids.size()]
		blocks[Vector2i(rng.randi_range(0, 25), rng.randi_range(0, 13))] = "classic"
		var sim := _sim(blocks, rng.randi_range(0, 2))
		for i in rng.randi_range(0, 3):
			sim.place(Vector2i(rng.randi_range(0, 24), rng.randi_range(0, 12)), ids[rng.randi() % ids.size()], Color.RED, Vector2i(2, 2))
		sim.tuning.shrink_after = rng.randf_range(0.5, 6.0)
		sim.tuning.loop_nudge_after = Tuning.new().loop_nudge_after
		sim.god_mode = game % 2 == 0
		sim.lives = 9
		var rate: float = [30.0, 60.0, 144.0, 240.0][rng.randi() % 4]
		var bot := Bot.new()
		var time := 0.0
		var inside_for: Dictionary[GameSim.Ball, float] = {}
		while not sim.finished and time < 400.0:
			if sim.has_stuck_ball() and rng.randf() < 0.05:
				sim.primary()
			sim.fire()
			if rng.randf() < 0.5 / rate:
				sim.apply(SPEED_IDS[rng.randi() % SPEED_IDS.size()])
			if rng.randf() < 0.5 / rate:
				sim.drop("points", Vector2(rng.randf_range(0, 640), rng.randf_range(40, 300)))
			sim.step(1.0 / rate, bot.paddle_delta(sim, 1.0 / rate))
			time += 1.0 / rate
			sim.events.clear()
			if sim.finished:
				break
			if not _inside(sim, "game %d of %d at %.1f s" % [game, number, time]):
				return
			for b in sim.balls:
				var overlaps := false
				for cell in sim.bricks:
					overlaps = overlaps or GameSim.block_rect(cell, sim.bricks[cell]).has_point(b.pos)
				inside_for[b] = inside_for.get(b, 0.0) + 1.0 / rate if overlaps and b.held <= 0.0 else 0.0
				_check(inside_for[b] < 0.5, "ball stays in a block: game %d of %d at %.1f s" % [game, number, time])
		_check(sim.finished, "game %d of %d never ended, %d left" % [game, number, sim.left])
		longest = maxf(longest, time)
	print("  longest game %.0f s" % longest)
