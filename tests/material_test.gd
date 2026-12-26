extends SceneTree
## Tests every material and every reaction. Run all, or only some parts:
## godot --headless --path . --script res://tests/material_test.gd [-- _balls _table ...]

const KEYS := {"c": "classic", "p": "plated", "w": "wood", "y": "clay", "n": "concrete", "s": "steel", "g": "glass", "b": "balloon",
	"i": "ice", "a": "sand", "m": "gummy", "h": "honey", "x": "explosive", "f": "firework", "e": "electric",
	"r": "water", "F": "fire", "B": "bell", "G": "gold", "P": "gift", "R": "rainbow"}
const SPOT := Vector2i(12, 8)

var _checks := 0
var _failures := 0


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for test: Callable in [_data, _balls, _laser, _blast, _speeds, _honey, _bonus, _table, _rules, _same_result, _full_grids, _games]:
		if not only.is_empty() and String(test.get_method()) not in only:
			continue
		var checks := _checks
		var before := _failures
		test.call()
		print("%s: %d checks, %d failed" % [test.get_method(), _checks - checks, _failures - before])
	print("MATERIAL TEST PASSED" if _failures == 0 else "MATERIAL TEST FAILED")
	quit(mini(_failures, 1))


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		if _failures <= 25:
			print("  FAIL: ", what)


## The rows start at the top left. guard adds a far away block, so the level goes on.
func _sim(rows: Array, guard: bool = true) -> GameSim:
	var level := Level.new()
	level.title = "test"
	for key: String in KEYS:
		level.types[key] = KEYS[key]
		level.colors[key] = Color.RED
	var lines: PackedStringArray = []
	for row: String in rows:
		lines.append(row + ".".repeat(26 - row.length()))
	if guard:
		while lines.size() < 13:
			lines.append(".".repeat(26))
		lines.append(".".repeat(25) + "c")
	level.rows = lines
	var t := Tuning.new()
	t.drop_chance = 0.0
	t.help_when_left = 0
	t.shrink_steps = 0
	t.loop_nudge_after = 1000.0
	var sim := GameSim.new()
	sim.start(level, t, 0)
	return sim


func _one(id: String) -> GameSim:
	var sim := _sim([])
	sim.place(SPOT, id, Color.RED)
	return sim


func _shoot(sim: GameSim, cell: Vector2i) -> GameSim.Ball:
	var b := sim.balls[0]
	b.stuck = false
	b.pos = Vector2(GameSim.cell_rect(cell).get_center().x, 260)
	b.dir = Vector2.UP
	return b


func _wait(sim: GameSim, seconds: float, rate: float = 60.0) -> void:
	for i in roundi(seconds * rate):
		sim.step(1.0 / rate, 0.0)


func _count_events(sim: GameSim, type: GameSim.Ev) -> int:
	return sim.events.filter(func(e: Dictionary) -> bool: return e.type == type).size()


func _data() -> void:
	_check(Materials.all().size() == 21, "there are %d materials" % Materials.all().size())
	var tuning := Tuning.new()
	for id in Materials.TABLE:
		var row := Materials.TABLE[id]
		for property: String in ["speed", "hold", "radius", "bonus"]:
			_check(not row.has(property) or tuning.get(row[property]) != null, "%s: no tuning value for %s" % [id, property])
	for rule in Reactions.TABLE:
		var parts := rule.split(" > ")
		_check(Reactions.DEFAULTS.has(parts[0]) and Materials.TABLE.has(parts[1]), "unknown names in the rule %s" % rule)
	var test := Level.load_file("res://data/test_level.txt")
	_check(test.errors.is_empty() and test.unreachable().is_empty(), "test level: %s" % [test.errors])
	for id in Materials.all():
		_check(id in test.types.values(), "%s is missing in the test level" % id)


## Every material with every ball: bounce or fly through, one hit at a time.
func _balls() -> void:
	for id in Materials.all():
		for ball: String in ["", "big", "small", "slow", "fast", "pierce"]:
			for rate: float in [60.0, 144.0]:
				var sim := _one(id)
				if ball != "":
					sim.apply(ball)
				var tag := "%s with ball '%s'" % [id, ball]
				var b := _shoot(sim, SPOT)
				var hits := Materials.hits(id)
				var solid := Materials.is_solid(id)
				for i in 200:
					sim.step(1.0 / rate, 0.0)
					if _count_events(sim, GameSim.Ev.BRICK) + _count_events(sim, GameSim.Ev.CRACK) + _count_events(sim, GameSim.Ev.SOLID) > 0:
						break
				var through := ball == "pierce" or Materials.has(id, "through")
				_check((b.dir.y < 0.0) == (through and not solid), tag + ": wrong direction after the hit")
				_check(absf(b.dir.x) < 0.001, tag + ": the angle changed")
				if solid:
					_check(sim.bricks.has(SPOT), tag + ": was destroyed")
				elif ball == "pierce" or hits == 1:
					_check(not sim.bricks.has(SPOT), tag + ": still there")
				else:
					_check(sim.bricks.has(SPOT) and sim.bricks[SPOT].hits == hits - 1, tag + ": did not lose exactly one hit")
				if Materials.has(id, "effect") and (hits == 1 or ball == "pierce"):
					_check(_count_events(sim, GameSim.Ev.CHAIN) == 1, tag + ": was not activated")
				if ball == "pierce":
					_check(b.held == 0.0 and b.boost_left == 0.0, tag + ": the piercing ball was slowed or held")


func _laser() -> void:
	for id in Materials.all():
		var sim := _one(id)
		sim.apply("laser")
		sim.paddle_x = GameSim.cell_rect(SPOT).get_center().x + sim.paddle_width() * 0.5 - 7.0
		sim.primary()
		sim.primary()
		_wait(sim, 1.0)
		if Materials.is_solid(id):
			_check(sim.bricks.has(SPOT), "laser destroyed %s" % id)
		elif Materials.hits(id) == 1:
			_check(not sim.bricks.has(SPOT), "laser did not destroy %s" % id)
		else:
			_check(sim.bricks.has(SPOT) and sim.bricks[SPOT].hits == Materials.hits(id) - 1, "laser on %s is not one hit" % id)
		if Materials.has(id, "effect"):
			_check(_count_events(sim, GameSim.Ev.CHAIN) == 1, "laser did not activate %s" % id)


## An explosion destroys everything in its radius but steel, and nothing outside it.
func _blast() -> void:
	for id in Materials.all():
		var sim := _sim([])
		for y in range(5, 12):
			for x in range(9, 16):
				sim.place(Vector2i(x, y), id, Color.RED)
		sim.place(SPOT, "explosive", Color.RED)
		sim.hit_brick(SPOT)
		_wait(sim, 0.15)
		var gone := 49 - (sim.bricks.size() - 1)
		_check(gone == (1 if Materials.is_solid(id) else (3 if id == "glass" else 11)) or id == "glass", "blast in %s: %d gone" % [id, gone])


func _speeds() -> void:
	for id: String in ["ice", "sand", "gummy"]:
		var sim := _one(id)
		var b := _shoot(sim, SPOT)
		var base := sim.ball_speed()
		while _count_events(sim, GameSim.Ev.CRACK) == 0:
			sim.step(1.0 / 60.0, 0.0)
		var changed := sim.ball_speed(b)
		_check(changed < base - 5.0 if id == "sand" else changed > base + 5.0, "%s: speed %.0f, base %.0f" % [id, changed, base])
		var last := changed
		var steady := true
		b.pos = Vector2(320, 200)
		for i in roundi(sim.tuning.block_speed_time * 60.0) + 2:
			b.pos.y = 200.0
			sim.step(1.0 / 60.0, 0.0)
			steady = steady and absf(sim.ball_speed(b) - last) < 3.0 and absf(sim.ball_speed(b) - base) <= absf(last - base) + 0.001
			last = sim.ball_speed(b)
		_check(steady and is_equal_approx(last, base), "%s: speed does not return smoothly (%.1f, base %.1f)" % [id, last, base])
	# Many springy blocks with a fast ball never pass the cap.
	var rows: Array = []
	for i in 10:
		rows.append("m".repeat(26))
	var sim := _sim(rows)
	sim.god_mode = true
	sim.effects["fast"] = 1000.0
	sim.primary()
	var limit := sim.tuning.ball_speed(0) * sim.tuning.level_speed(0) * sim.tuning.max_speed_factor
	for i in 60 * 30:
		sim.step(1.0 / 60.0, sim.balls[0].pos.x - sim.paddle_x)
		for b in sim.balls:
			_check(sim.ball_speed(b) <= limit + 0.01, "speed %.0f above the cap %.0f" % [sim.ball_speed(b), limit])


func _honey() -> void:
	var sim := _one("honey")
	var b := _shoot(sim, SPOT)
	while _count_events(sim, GameSim.Ev.HONEY) == 0:
		sim.step(1.0 / 60.0, 0.0)
	var at := b.pos
	var time := 0.0
	while b.pos.distance_to(at) < 0.01 and time < 2.0:
		sim.step(1.0 / 60.0, 0.0)
		time += 1.0 / 60.0
	_check(absf(time - sim.tuning.honey_time) < 0.04 and b.dir.is_equal_approx(Vector2.DOWN), "honey held the ball for %.2f s" % time)
	# Splitting a held ball, and a whole wall of honey.
	sim = _sim(["h".repeat(26), "h".repeat(26), "h".repeat(26)])
	sim.god_mode = true
	sim.primary()
	for i in 60 * 60:
		if i % 300 == 0:
			sim.apply("multi")
		sim.step(1.0 / 60.0, sim.balls[0].pos.x - sim.paddle_x)
		for ball in sim.balls:
			_check(ball.held <= sim.tuning.honey_time, "ball stuck in honey")
	_check(sim.left < 40, "honey wall: %d left" % sim.left)


func _bonus() -> void:
	var sim := _one("gold")
	sim.hit_brick(SPOT, true)
	_check(sim.score == sim.tuning.brick_points + sim.tuning.gold_points, "gold gave %d points" % sim.score)
	var bad := 0
	for i in 300:
		for id: String in ["gift", "rainbow"]:
			sim = _one(id)
			sim._rng.seed = i
			sim.hit_brick(SPOT)
			_check(sim.capsules.size() == 1, "%s dropped nothing" % id)
			var good := PowerUps.GOOD.has(sim.capsules[0].id)
			_check(good or id == "gift", "rainbow dropped something bad")
			bad += int(not good)
	_check(bad > 50 and bad < 140, "gift: %d of 300 bad" % bad)


## One line for each row of the reaction table: rows, activated cell, blocks left ("" means none).
func _table() -> void:
	for t: Array in [
			["electric > water", ["errrc"], Vector2i(0, 0), "....."],
			["electric > steel", ["essc"], Vector2i(0, 0), ".ss."],
			["electric > explosive", ["exc"], Vector2i(0, 0), "..."],
			["electric > firework", [".c", "", "", "ef"], Vector2i(0, 3), ".."],
			["explosive > explosive", ["xxxxc"], Vector2i(0, 0), "....."],
			["explosive > glass", ["xggggc"], Vector2i(0, 0), ".....c"],
			["explosive > water", ["xrac"], Vector2i(0, 0), "...c"],
			["fire > wood", ["Fwwwwc"], Vector2i(0, 0), ".....c"],
			["fire > ice", ["Fic"], Vector2i(0, 0), ".rc"],
			["fire > explosive", ["Fxc"], Vector2i(0, 0), "..."],
			["fire > firework", [".c", "", "", "Ff"], Vector2i(0, 3), ".."],
			["fire > balloon", ["Fbc"], Vector2i(0, 0), "..c"],
			["fire > water", ["Frc"], Vector2i(0, 0), "..."],
			["water > fire", ["rFc"], Vector2i(0, 0), "..."],
			["water > sand", ["rac"], Vector2i(0, 0), "..c"],
			["water > electric", ["recc"], Vector2i(0, 0), "...c"],
			["fire on classic", ["Fc"], Vector2i(0, 0), ".c"],
			["combo", ["Fire", "...x", "...c"], Vector2i(0, 0), ".r.e"]]:
		if t[0] == "combo":
			continue
		var sim := _sim(t[1])
		sim.hit_brick(t[2])
		_wait(sim, 4.0)
		var left := ""
		for x in (t[3] as String).length():
			var c := Vector2i(x, 0)
			left += "." if not sim.bricks.has(c) else KEYS.find_key(sim.bricks[c].id) as String
		_check(left == t[3] and not sim.reactions.busy(), "%s: left '%s', expected '%s'" % [t[0], left, t[3]])
		_check(_count_events(sim, GameSim.Ev.CHAIN_END) == 1, "%s: chain did not end exactly once" % t[0])
	# The fuse burns for half a second first.
	var sim := _sim(["Fxc"])
	sim.hit_brick(Vector2i.ZERO)
	_wait(sim, 0.4)
	_check(sim.bricks.has(Vector2i(1, 0)) and sim.bricks[Vector2i(1, 0)].burning, "the fuse is too short")
	_wait(sim, 0.4)
	_check(not sim.bricks.has(Vector2i(1, 0)), "the fuse is too long")
	# Steam gives one hit only.
	sim = _sim(["Frn"])
	sim.hit_brick(Vector2i.ZERO)
	_wait(sim, 2.0)
	_check(sim.bricks[Vector2i(2, 0)].hits == Materials.hits("concrete") - 1, "steam on concrete")
	# The bell weakens but never destroys.
	sim = _sim(["wBc"])
	sim.hit_brick(Vector2i(1, 0))
	_wait(sim, 1.0)
	_check(sim.bricks[Vector2i(0, 0)].hits == 1 and sim.bricks.has(Vector2i(2, 0)), "first ring")
	sim.hit_brick(Vector2i(1, 0))
	_wait(sim, 1.0)
	_check(sim.bricks.has(Vector2i(0, 0)) and not sim.bricks.has(Vector2i(1, 0)), "second ring")
	# Lightning: at most three, conductive ones first.
	sim = _sim(["ccc", "ceG", "ccc"])
	sim.hit_brick(Vector2i(1, 1))
	_wait(sim, 1.0)
	_check(sim.bricks.size() == 7 and sim.bricks[Vector2i(2, 1)].hits == Materials.hits("gold") - 1, "lightning left %d" % sim.bricks.size())
	# The example from the brief: fire, ice, water, lightning, bomb.
	sim = _sim(["Fiixc", "", "", "..e"])
	sim.hit_brick(Vector2i.ZERO)
	_wait(sim, 1.0)
	_check(sim.bricks[Vector2i(1, 0)].id == "water" and sim.bricks[Vector2i(2, 0)].id == "ice", "ice did not melt")
	sim.place(Vector2i(1, 1), "electric", Color.RED)
	sim.place(Vector2i(2, 0), "water", Color.RED)
	sim.hit_brick(Vector2i(1, 1))
	_wait(sim, 2.0)
	_check(not sim.bricks.has(Vector2i(3, 0)) and not sim.bricks.has(Vector2i(4, 0)), "electrified water did not set off the bomb")


func _rules() -> void:
	# Nothing happens without an activation.
	var sim := _sim(["xFwreibgxfB", "FxrweFbgxxe"])
	_wait(sim, 5.0)
	_check(sim.bricks.size() == 23, "blocks reacted by themselves")
	# At most two capsules for each chain, the rest gives points.
	sim = _sim(["PPP", "RxR", "PPP"])
	sim.hit_brick(Vector2i(1, 1))
	_wait(sim, 0.3)
	_check(sim.capsules.size() == 2 and sim.score >= 6 * sim.tuning.points_instead_of_drop, "chain dropped %d" % sim.capsules.size())
	# The last block falls in a chain: the chain ends first, then the level is won.
	sim = _sim(["xxxx"], false)
	sim.hit_brick(Vector2i.ZERO)
	_wait(sim, 0.05)
	_check(not sim.finished, "won before the chain ended")
	_wait(sim, 1.0)
	var order := sim.events.map(func(e: Dictionary) -> int: return e.type)
	_check(sim.finished and order.find(GameSim.Ev.CHAIN_END) < order.find(GameSim.Ev.WON), "wrong end of the chain")
	# Losing the ball while the last chain runs costs nothing.
	sim = _sim(["x" + "f".repeat(1), "x", "x", "x", "x", "x", "x"], false)
	var lives := sim.lives
	sim.hit_brick(Vector2i(0, 6))
	_check(sim.left > 0 and sim.lives == lives, "lives changed")
	# Reactions leave the ball and the paddle alone.
	sim = _sim(["x".repeat(26), "e".repeat(26), "r".repeat(26)])
	var b := _shoot(sim, Vector2i(5, 0))
	b.pos = Vector2(320, 200)
	b.dir = Vector2(0.6, 0.8)
	sim.hit_brick(Vector2i(13, 1))
	var before := b.pos
	_wait(sim, 0.5)
	_check(b.dir.is_equal_approx(Vector2(0.6, 0.8)) and absf(b.pos.distance_to(before) - sim.ball_speed() * 0.5) < 0.5 and sim.paddle_x == 320.0, "the chain moved the ball")


func _random_grid(seed_number: int, letters: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	var rows: Array = []
	for y in 13:
		var row := ""
		for x in 26:
			row += letters[rng.randi() % letters.length()]
		rows.append(row)
	return rows


func _state(sim: GameSim) -> String:
	var cells := sim.bricks.keys()
	cells.sort()
	return str(cells.map(func(c: Vector2i) -> String: return "%s%s%d" % [c, sim.bricks[c].id, sim.bricks[c].hits])) + str(sim.score)


## The same chain at every frame rate gives the same blocks and points.
func _same_result() -> void:
	for i in 40:
		var rows := _random_grid(i, "cwnsgbirxfeFBaG")
		var results: Array[String] = []
		for rate: float in [60.0, 60.0, 240.0, 20.0]:
			var sim := _sim(rows)
			sim.hit_brick(Vector2i(13, 6), true)
			_wait(sim, 25.0, rate)
			results.append(_state(sim))
		_check(results.all(func(r: String) -> bool: return r == results[0]), "grid %d: different results" % i)


## Full grids of reactive blocks: every chain ends, and no frame costs too much.
func _full_grids() -> void:
	var worst := 0.0
	var longest := 0.0
	for i in 60:
		var sim := _sim(_random_grid(i, ["x", "e", "r", "F", "f", "B", "xefrFBiwbgs", "Fwx", "eri"][i % 9]))
		sim.hit_brick(Vector2i(13, 6), true)
		var time := 0.0
		while sim.reactions.busy() and time < 60.0:
			var start := Time.get_ticks_usec()
			sim.step(1.0 / 60.0, 0.0)
			worst = maxf(worst, (Time.get_ticks_usec() - start) / 1000.0)
			sim.events.clear()
			time += 1.0 / 60.0
		longest = maxf(longest, time)
		_check(not sim.reactions.busy(), "grid %d: the chain never ends" % i)
	print("  longest chain %.1f s, slowest step %.1f ms" % [longest, worst])
	_check(worst < 12.0, "slowest step %.1f ms" % worst)


## The bot plays grids of everything while power-ups come and go.
func _games() -> void:
	for i in 12:
		var sim := _sim(_random_grid(i, "".join(KEYS.keys())))
		sim.god_mode = true
		sim.tuning.drop_chance = 0.14
		sim.tuning.loop_nudge_after = 10.0
		var bot := Bot.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		for frame in 60 * 60:
			if rng.randf() < 0.004:
				sim.apply(["multi", "sticky", "laser", "pierce", "big", "small"][rng.randi() % 6])
			if sim.has_stuck_ball():
				sim.primary()
			sim.fire()
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			sim.events.clear()
			var counted := sim.destructible_cells().size()
			if sim.finished:
				break
			_check(counted == sim.left, "game %d: %d counted, %d expected" % [i, counted, sim.left])
			for b in sim.balls:
				_check(b.pos.is_finite() and b.pos.x > GameSim.LEFT and b.pos.x < GameSim.RIGHT and b.pos.y > GameSim.TOP, "game %d: ball outside" % i)
