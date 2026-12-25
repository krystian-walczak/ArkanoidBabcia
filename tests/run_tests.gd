extends SceneTree
## Headless tests. Exit code 0 = everything passed.

var _failures := 0
var _checks := 0


func _initialize() -> void:
	for test: Callable in [_level_files, _seams, _no_tunnelling, _refresh_rates, _angles, _paddle_edge,
			_bot_clears_level, _losing, _tuning_file, _plurals, _font_glyphs]:
		var only := OS.get_cmdline_user_args()
		if not only.is_empty() and String(test.get_method()) not in only:
			continue
		print(test.get_method())
		test.call()
	print("%d checks, %d failed" % [_checks, _failures])
	print("ALL TESTS PASSED" if _failures == 0 else "TESTS FAILED")
	quit(mini(_failures, 1))


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("  FAIL: ", what)


func _grid(rows: PackedStringArray) -> Level:
	var level := Level.new()
	level.title = "test"
	level.colors = {"a": Color.RED}
	level.rows = rows
	return level


func _sim(rows: PackedStringArray, speed: float = 170.0) -> GameSim:
	var t := Tuning.new()
	t.easy_ball_speed = speed
	var sim := GameSim.new()
	sim.start(_grid(rows), t, 0)
	return sim


func _throw(sim: GameSim, pos: Vector2, dir: Vector2) -> GameSim.Ball:
	var b := sim.balls[0]
	b.stuck = false
	b.pos = pos
	b.dir = dir.normalized()
	b.idle = 0.0
	return b


func _level_files() -> void:
	for file in DirAccess.get_files_at("res://data/levels"):
		var level := Level.load_file("res://data/levels/" + file)
		_check(level.errors.is_empty(), "%s: %s" % [file, ", ".join(level.errors)])
		var n := level.brick_count()
		_check(n >= 80 and n <= 160, "%s has %d bricks" % [file, n])


## A ball hitting a flat row anywhere, seams included, breaks one brick and turns back.
func _seams() -> void:
	for x10 in range(1500, 3500, 7):
		var sim := _sim(["a".repeat(26)])
		var b := _throw(sim, Vector2(x10 / 10.0, 80), Vector2(0.5, -1))
		for i in 30:
			sim.step(1.0 / 120.0, 0.0)
			if sim.bricks.size() < 26:
				break
		_check(sim.bricks.size() == 25 and b.dir.y > 0.0 and b.dir.x > 0.0, "seam at x=%.1f" % (x10 / 10.0))


## Far above the real maximum speed and at low frame rates, the ball never gets into a brick.
func _no_tunnelling() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for run in 300:
		var sim := _sim(["a".repeat(26), "a".repeat(26)], 2000.0)
		var b := _throw(sim, Vector2(rng.randf_range(30, 610), rng.randf_range(120, 300)), Vector2(rng.randf_range(-1.7, 1.7), -1))
		var broken := 0
		while b.dir.y < 0.0 and broken < 3:
			sim.step(1.0 / 30.0, 0.0)
			broken = 52 - sim.bricks.size()
			if sim.finished or sim.has_stuck_ball():
				break
		_check(broken >= 1, "ball passed through, run %d" % run)
	# Long random flight: always inside the field and never overlapping a brick.
	var sim := _sim(["a".repeat(26), "a.".repeat(13), "a".repeat(26), ".a".repeat(13)], 1000.0)
	sim.god_mode = true
	var b := _throw(sim, Vector2(300, 250), Vector2(0.4, -1))
	var inside := true
	var clean := true
	for i in 6000:
		if sim.finished:
			break
		sim.step(1.0 / 60.0, 0.0)
		inside = inside and b.pos.x >= 12.9 and b.pos.x <= 627.1 and b.pos.y >= 32.9
		for cell in sim.bricks:
			var box := GameSim.cell_rect(cell)
			clean = clean and b.pos.distance_to(b.pos.clamp(box.position, box.end)) > 4.9
	_check(inside, "ball left the field")
	_check(clean, "ball overlapped a brick")


func _refresh_rates() -> void:
	var results: Array[Vector2] = []
	var left: Array[int] = []
	for hz: int in [60, 120, 144, 240]:
		var sim := _sim(["a".repeat(26)])
		sim.god_mode = true
		var b := _throw(sim, Vector2(300, 250), Vector2(0.4, -1))
		for i in hz * 3:
			sim.step(1.0 / hz, 0.0)
		results.append(b.pos)
		left.append(sim.bricks.size())
	for i in range(1, 4):
		_check(results[i].distance_to(results[0]) < 0.5, "different result at another refresh rate: %s" % [results])
		_check(left[i] == left[0], "different bricks: %s" % [left])


func _angles() -> void:
	var level := Level.load_file("res://data/levels/01.txt")
	var t := Tuning.new()
	var steepest := 0.0
	for run in 5:
		var sim := GameSim.new()
		sim.start(level, t, 0, run)
		var bot := Bot.new()
		sim.primary()
		for i in 60 * 120:
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			if sim.finished:
				break
			for b in sim.balls:
				if not b.stuck:
					steepest = maxf(steepest, rad_to_deg(atan2(absf(b.dir.x), absf(b.dir.y))))
	_check(steepest <= t.max_bounce_angle + 0.1, "angle reached %.1f degrees" % steepest)
	# An endless vertical loop must be broken up.
	var sim := _sim(["a" + ".".repeat(25)])
	sim.god_mode = true
	var b := _throw(sim, Vector2(500, 200), Vector2.UP)
	for i in 60 * 10:
		sim.step(1.0 / 60.0, 0.0)
	_check(absf(b.dir.x) > 0.01, "vertical loop was not broken")


func _paddle_edge() -> void:
	for offset: float in [-46.0, -20.0, 0.0, 20.0, 46.0]:
		var sim := _sim(["a" + ".".repeat(25)])
		var b := _throw(sim, Vector2(320 + offset, 320), Vector2.DOWN)
		for i in 12:
			sim.step(1.0 / 60.0, 0.0)
		_check(b.dir.y < 0.0, "paddle missed the ball at %.0f" % offset)
		_check(is_zero_approx(offset) or signf(b.dir.x) == signf(offset), "wrong direction at %.0f" % offset)


func _bot_clears_level() -> void:
	seed(3)
	for difficulty in 3:
		var sim := GameSim.new()
		sim.start(Level.load_file("res://data/levels/01.txt"), Tuning.new(), difficulty)
		sim.god_mode = true
		var bot := Bot.new()
		var time := 0.0
		while not sim.finished and time < 900.0:
			sim.primary()
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			time += 1.0 / 60.0
		_check(sim.finished, "bot did not finish level 1 at difficulty %d" % difficulty)
		print("  difficulty %d cleared by the bot in %d s" % [difficulty, time])


func _losing() -> void:
	var sim := _sim(["a".repeat(26)])
	var lost := 0
	for i in 60 * 60:
		if sim.has_stuck_ball():
			_throw(sim, Vector2(100, 300), Vector2.DOWN)
		sim.step(1.0 / 60.0, 0.0)
		if sim.finished:
			break
	for e in sim.events:
		lost += int(e.type == GameSim.Ev.BALL_LOST)
	_check(sim.finished and sim.lives == 0 and lost == 5, "expected five lost balls, got %d" % lost)
	_check(sim.events[-1].type == GameSim.Ev.LEVEL_LOST, "no level lost event")


func _tuning_file() -> void:
	var path := "user://test_tuning.cfg"
	var a := Tuning.new()
	_check(a.entries().size() > 25, "tuning entries missing")
	a.easy_ball_speed = 200.0
	a.easy_lives = 7
	_check(a.save_to(path) == OK, "tuning not saved")
	var b := Tuning.new()
	_check(b.load_from(path) and b.easy_ball_speed == 200.0 and b.easy_lives == 7, "tuning not restored")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[Ball]\nball_radius=9999\nmax_bounce_angle=\"x\"\n")
	file.close()
	var c := Tuning.new()
	c.load_from(path)
	_check(c.ball_radius == 10.0 and c.max_bounce_angle == 60.0, "bad tuning values were accepted")
	DirAccess.remove_absolute(path)
	for i in 100:
		_check(a.clarity((i + 1) / 100.0) >= a.clarity(i / 100.0), "photo gets less clear")


func _plurals() -> void:
	var expected := {0: "0 żyć", 1: "1 życie", 2: "2 życia", 4: "4 życia", 5: "5 żyć", 12: "12 żyć", 22: "22 życia", 112: "112 żyć"}
	for n: int in expected:
		_check(Polish.lives(n) == expected[n], "plural of %d" % n)


func _font_glyphs() -> void:
	var font := ThemeDB.fallback_font
	for c in "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ„”–!?%":
		_check(font.has_char(c.unicode_at(0)), "font lacks %s" % c)
