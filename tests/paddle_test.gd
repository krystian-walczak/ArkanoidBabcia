extends SceneTree
## Audit of the paddle bounce. Run all, or only some parts:
## godot --headless --path . --script res://tests/paddle_test.gd [-- _law _moving ...]

const RATES: Array[float] = [60.0, 120.0, 144.0, 240.0, 20.0]
const NO_BRICKS := "..........................";

var _checks := 0
var _failures := 0
var _shown := 0


func _initialize() -> void:
	for test: Callable in [_law_easy, _law_normal, _law_hard, _moving, _sides, _trapped, _resize, _sticky, _fuzz]:
		var only := OS.get_cmdline_user_args()
		if not only.is_empty() and String(test.get_method()) not in only:
			continue
		var before := _failures
		_shown = 0
		var checks := _checks
		test.call()
		print("%s: %d checks, %d failed" % [test.get_method(), _checks - checks, _failures - before])
	print("PADDLE TEST PASSED" if _failures == 0 else "PADDLE TEST FAILED")
	quit(mini(_failures, 1))


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		_shown += 1
		if _shown <= 3:
			print("  FAIL: ", what)


## An empty arena with one hidden brick, so the level never ends.
func _sim(difficulty: int = 0, effects: Array = [], level_index: int = 0) -> GameSim:
	var level := Level.new()
	level.title = "test"
	level.colors = {"a": Color.RED}
	level.rows = ["a" + NO_BRICKS.substr(1)]
	var t := Tuning.new()
	t.drop_chance = 0.0
	t.help_when_left = 0
	t.shrink_steps = 0
	t.loop_nudge_after = 1000.0
	var sim := GameSim.new()
	sim.start(level, t, difficulty, 1, 0, level_index)
	for id: String in effects:
		if PowerUps.PADDLE_STEPS.has(id):
			# As far as it goes.
			for i in 5:
				sim.apply(id)
			sim.events.clear()
		else:
			sim.effects[id] = 1000.0
	return sim


func _throw(sim: GameSim, pos: Vector2, degrees: float) -> GameSim.Ball:
	var b := sim.balls[0]
	b.stuck = false
	b.pos = pos
	b.dir = Vector2.DOWN.rotated(-deg_to_rad(degrees))
	return b


func _angle(b: GameSim.Ball) -> float:
	return rad_to_deg(atan2(b.dir.x, -b.dir.y))


func _reach(sim: GameSim) -> float:
	return sim.call("paddle_reach") if sim.has_method("paddle_reach") else sim.paddle_width() * 0.5 + sim.ball_radius()


func _expected(sim: GameSim, offset: float) -> float:
	return clampf(offset / _reach(sim), -1.0, 1.0) * sim.tuning.max_bounce_angle


func _contacts(sim: GameSim) -> int:
	var n := 0
	for e: Dictionary in sim.events:
		n += int(e.type == GameSim.Ev.PADDLE)
	return n


func _law_easy() -> void:
	_law(0)


func _law_normal() -> void:
	_law(1)


func _law_hard() -> void:
	_law(2)


## Every size, ball, speed and refresh rate: the offset alone decides the angle.
func _law(only: int) -> void:
	for difficulty: int in [only]:
		for size: String in ["", "wide", "narrow"]:
			for ball: String in ["", "big", "small"]:
				for speed: String in ["", "slow", "fast"]:
					for level_index: int in [0, 29]:
						var on := [size, ball, speed].filter(func(s: String) -> bool: return s != "")
						var tag := "difficulty %d %s" % [difficulty, on]
						var reach := _reach(_sim(difficulty, on))
						for rate in RATES:
							var last := -INF
							for k in range(-20, 21):
								var offset := k / 20.0 * (reach - 0.05)
								for incoming: float in [0.0, 55.0]:
									var sim := _sim(difficulty, on, level_index)
									var y := GameSim.PADDLE_Y - sim.ball_radius()
									var start := Vector2(320 + offset - tan(deg_to_rad(incoming)) * 60.0, y - 60.0)
									var b := _throw(sim, start, incoming)
									var guard := 0
									while b.dir.y > 0.0 and guard < 400 and not b.stuck and sim.balls.has(b):
										sim.step(1.0 / rate, 0.0)
										guard += 1
									var out := _angle(b)
									_check(b.dir.y < 0.0 and _contacts(sim) == 1, "%s offset %.1f of %.1f at %d Hz: not saved exactly once" % [tag, offset, reach, rate])
									_check(absf(out - _expected(sim, offset)) < 0.05, "%s offset %.1f in %.0f at %d Hz: %.2f degrees, expected %.2f" % [tag, offset, incoming, rate, out, _expected(sim, offset)])
									if incoming == 0.0:
										_check(out > last, "%s offset %.1f: angle does not grow smoothly" % [tag, offset])
										last = out
							_check(last > 59.0, "%s: the edge gives only %.1f degrees" % [tag, last])


## The paddle rushes under the ball. What counts is where it is at the moment of contact.
func _moving() -> void:
	for effect: String in ["", "narrow", "big", "fast"]:
		for speed: float in [-3000.0, -1200.0, -400.0, 400.0, 1200.0, 3000.0]:
			for offset: float in [-0.8, -0.3, 0.0, 0.5, 0.9]:
				for rate in RATES:
					for phase: float in [0.1, 0.5, 0.9]:
						var sim := _sim(0, [effect] if effect != "" else [])
						# The ball touches the paddle's height inside a frame, not at its end.
						var frames := 4
						var time := (frames - 1 + phase) / rate
						var r := sim.ball_radius()
						var want := offset * _reach(sim)
						var moved := speed * time
						var start_x := 320.0 - moved
						var half := sim.paddle_width() * 0.5
						if start_x < 8 + half or start_x > 632 - half or absf(speed) / rate * (1.0 - phase) + 320 + half > 632:
							continue
						sim.paddle_x = start_x
						var b := _throw(sim, Vector2(320 + want, GameSim.PADDLE_Y - r - sim.ball_speed() * time), 0.0)
						for i in frames:
							sim.step(1.0 / rate, speed / rate)
						_check(b.dir.y < 0.0, "paddle at %d px/s, offset %.1f, %d Hz: ball not saved" % [speed, want, rate])
						if b.dir.y < 0.0:
							_check(absf(_angle(b) - _expected(sim, want)) < 0.5, "paddle at %d px/s, offset %.1f, %d Hz: %.1f degrees, expected %.1f" % [speed, want, rate, _angle(b), _expected(sim, want)])


## The paddle reaches the ball from the side at different depths.
func _sides() -> void:
	for ball: String in ["", "big", "small"]:
		for side: float in [-1.0, 1.0]:
			for rate in RATES:
				for depth: float in [-4.0, 0.0, 3.0, 4.5, 6.0, 9.0, 12.0]:
					var sim := _sim(0, [ball] if ball != "" else [])
					var half := sim.paddle_width() * 0.5
					sim.paddle_x = 320.0
					var x := 320.0 + side * (half + sim.ball_radius() + 3.0)
					var fall := sim.ball_speed() / rate
					# The centre is at this depth, measured from the paddle's top, when the frame ends.
					var b := _throw(sim, Vector2(x, GameSim.PADDLE_Y + depth - fall), 0.0)
					sim.step(1.0 / rate, side * 30.0)
					var saved := b.dir.y < 0.0
					var inside := absf(b.pos.x - sim.paddle_x) < half and b.pos.y > GameSim.PADDLE_Y and b.pos.y < GameSim.PADDLE_Y + GameSim.PADDLE_H
					if saved:
						_check(b.pos.y <= GameSim.PADDLE_Y - sim.ball_radius() + 0.01, "side hit at depth %.1f, %d Hz: saved but left inside the paddle" % [depth, rate])
						_check(signf(b.dir.x) == side, "side hit goes to the wrong side")
						_check(depth - fall <= GameSim.PADDLE_H * 0.5, "hit at depth %.1f, %d Hz: below the middle but saved" % [depth, rate])
					else:
						_check(depth > GameSim.PADDLE_H * 0.5 or not inside, "side hit at depth %.1f, %d Hz: should be saved" % [depth, rate])


## The ball falls into the gap between the paddle and the wall while the paddle closes it.
func _trapped() -> void:
	for ball: String in ["", "big", "small"]:
		for side: float in [-1.0, 1.0]:
			for gap in range(0, 40, 2):
				for push: float in [100.0, 600.0, 3000.0]:
					for rate in RATES:
						var sim := _sim(0, [ball] if ball != "" else [])
						var r := sim.ball_radius()
						var wall := GameSim.LEFT if side < 0 else GameSim.RIGHT
						sim.paddle_x = wall - side * (sim.paddle_width() * 0.5 + gap)
						var b := _throw(sim, Vector2(wall - side * r, GameSim.PADDLE_Y - 25.0), 20.0 * side)
						var saves := 0
						for i in ceili(0.5 * rate):
							var was_down := b.dir.y > 0.0
							sim.step(1.0 / rate, side * push / rate)
							if not sim.balls.has(b) or b.stuck:
								break
							saves += int(was_down and b.dir.y < 0.0)
							_check(b.pos.x >= GameSim.LEFT + r - 0.01 and b.pos.x <= GameSim.RIGHT - r + 0.01, "gap %d: ball pushed into the wall" % gap)
						_check(saves <= 1, "gap %d, push %d, %d Hz: bounced %d times" % [gap, push, rate, saves])


## Paddle or ball changes size in the frames around the contact.
func _resize() -> void:
	for id: String in ["wide", "narrow", "big", "small", "slow", "fast"]:
		for before: String in ["", "wide", "narrow", "big", "small"]:
			for k in range(-10, 11):
				for rate in RATES:
					for frame in 5:
						var sim := _sim(0, [before] if before != "" else [])
						var offset := k / 10.0 * (_reach(sim) - 0.1)
						var r := sim.ball_radius()
						var b := _throw(sim, Vector2(320 + offset, GameSim.PADDLE_Y - r - sim.ball_speed() / rate * 2.5), 0.0)
						for i in 12:
							if i == frame:
								sim.apply(id)
								sim.events.clear()
							sim.step(1.0 / rate, 0.0)
							if not sim.balls.has(b) or b.stuck:
								break
							var deep := b.pos.y + sim.ball_radius() - GameSim.PADDLE_Y
							var over := absf(b.pos.x - sim.paddle_x) < sim.paddle_width() * 0.5
							_check(not (over and deep > 0.05 and b.pos.y < GameSim.PADDLE_Y + 5.0 and b.dir.y > 0.0), "%s during contact, offset %.1f: ball sinks into the paddle" % [id, offset])
							_check(not (over and deep > 0.05 and b.dir.y < 0.0 and b.pos.y > GameSim.PADDLE_Y), "%s during contact, offset %.1f: ball rises through the paddle" % [id, offset])
						_check(_contacts(sim) <= 1, "%s during contact: %d contacts" % [id, _contacts(sim)])


## A caught ball leaves at the angle of the place where it was caught.
func _sticky() -> void:
	for paddle_x: float in [320.0, 0.0, 640.0]:
		for ball: String in ["", "big", "small"]:
			for k in range(-10, 11):
				for resize: String in ["", "wide", "narrow"]:
					var sim := _sim(0, ["sticky"] + ([ball] if ball != "" else []))
					var half := sim.paddle_width() * 0.5
					sim.paddle_x = clampf(paddle_x, GameSim.LEFT + half, GameSim.RIGHT - half)
					var offset := k / 10.0 * (_reach(sim) - 0.05)
					var x := sim.paddle_x + offset
					var r := sim.ball_radius()
					if x < GameSim.LEFT + r or x > GameSim.RIGHT - r:
						continue
					var want := _expected(sim, offset)
					var b := _throw(sim, Vector2(x, GameSim.PADDLE_Y - r - 10.0), 0.0)
					for i in 30:
						sim.step(1.0 / 60.0, 0.0)
					_check(b.stuck, "offset %.1f: not caught" % offset)
					if resize != "":
						sim.apply(resize)
						sim.step(1.0 / 60.0, 0.0)
					# Drag it into a wall and back before the release.
					for move: float in [-700.0, 300.0]:
						sim.step(1.0 / 60.0, move)
					sim.primary()
					_check(b.dir.y < 0.0 and absf(_angle(b) - want) < 0.1, "caught at offset %.1f near x %d %s: released at %.1f, expected %.1f" % [offset, sim.paddle_x, resize, _angle(b), want])


## Long random games with everything mixed. Twice each: the results must be identical.
func _fuzz() -> void:
	for game in 40:
		var ends: Array[String] = []
		for repeat in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = game
			var sim := _sim(game % 3)
			# The sandbox goes on after the only block is gone.
			sim.sandbox = true
			sim.tuning.loop_nudge_after = 4.0
			sim.primary()
			var trail := 0.0
			for i in 2500:
				if rng.randf() < 0.01:
					sim.apply(PowerUps.all()[rng.randi() % PowerUps.all().size()])
				if sim.has_stuck_ball() and rng.randf() < 0.1:
					sim.primary()
				var dt := 1.0 / RATES[rng.randi() % 5]
				var target := sim.balls[0].pos.x + rng.randf_range(-60, 60)
				var falling: Dictionary[GameSim.Ball, bool] = {}
				for b in sim.balls:
					falling[b] = b.dir.y > 0.0 and not b.stuck
				sim.step(dt, clampf(target - sim.paddle_x, -4000 * dt, 4000 * dt))
				var net := sim.events.any(func(e: Dictionary) -> bool: return e.type == GameSim.Ev.FLOOR)
				for b in sim.balls:
					trail += b.pos.x
					if b.stuck:
						continue
					var r := sim.ball_radius()
					_check(b.dir.is_finite() and absf(b.dir.length() - 1.0) < 0.01, "game %d: broken direction" % game)
					_check(absf(b.dir.y) > 0.3, "game %d: nearly horizontal flight" % game)
					_check(b.pos.x > GameSim.LEFT + r - 0.1 and b.pos.x < GameSim.RIGHT - r + 0.1 and b.pos.y > GameSim.TOP + r - 0.1, "game %d: ball outside" % game)
					var inside := absf(b.pos.x - sim.paddle_x) < sim.paddle_width() * 0.5 - 1.0 and b.pos.y + r > GameSim.PADDLE_Y + 0.1 and b.pos.y < GameSim.PADDLE_Y + 5.0
					_check(not (inside and b.dir.y > 0.0), "game %d: ball falls through the paddle" % game)
					# The safety net below the paddle sends balls up as well.
					if falling.get(b, false) and b.dir.y < 0.0 and b.pos.y > 200.0 and not net:
						_check(b.pos.y + r <= GameSim.PADDLE_Y + 0.1 or b.pos.y > GameSim.PADDLE_Y + 10.0, "game %d: ball bounced inside the paddle" % game)
				sim.events.clear()
			ends.append("%f %f %d" % [trail, sim.paddle_x, sim.score])
		_check(ends[0] == ends[1], "game %d: the same game ended differently" % game)
