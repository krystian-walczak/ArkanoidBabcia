extends SceneTree
## Headless tests. Exit code 0 = everything passed.

var _failures := 0
var _checks := 0


func _initialize() -> void:
	for test: Callable in [_level_files, _seams, _no_tunnelling, _refresh_rates, _angles, _paddle_edge,
			_bot_clears_level, _losing, _tuning_file, _plurals, _font_glyphs, _jokes, _no_endless_path,
			_effect_rules, _paddle_length, _grows_at_the_wall, _surprises, _tricky_effects, _controls, _brick_types, _last_brick_help, _items, _saving, _level_rules, _bot_a, _bot_b, _bot_c, _bot_d, _bot_e,
			_generated, _random_seeds, _settings, _chains_a, _chains_b, _chains_c, _introductions, _bigger_blocks, _extra_balls, _voices, _bot_generated_a, _bot_generated_b, _bot_generated_c, _updates, _leaderboard]:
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
	t.drop_chance = 0.0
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
		_check(level.unreachable().is_empty(), "%s has closed-in bricks" % file)
		var n := level.destructible_count()
		_check(n >= (60 if file == "01.txt" else 80) and n <= 180, "%s has %d bricks" % [file, n])


func _updates() -> void:
	for pair: Array in [["1.1.1", "1.1.0", true], ["v1.10.0", "1.9.9", true], ["2.0.0", "1.9.9", true], ["1.1.0", "1.1.0", false],
			["1.0.9", "1.1.0", false], ["", "1.0.0", false], ["1.2", "1.0.0", false], ["1.2.x", "1.0.0", false], ["-2.0.0", "1.0.0", false]]:
		_check(Updater.is_newer(pair[0], pair[1]) == pair[2], "version %s after %s" % [pair[0], pair[1]])
	_check(not Updater._numbers(Updater.current()).is_empty(), "the version of the game has three numbers")
	var asset := {"name": "ArkanoidBabcia-1.2.0.zip", "browser_download_url": Updater.DOWNLOADS + "v1.2.0/ArkanoidBabcia-1.2.0.zip", "digest": "sha256:" + "a".repeat(64)}
	var good := {"tag_name": "v1.2.0", "draft": false, "prerelease": false, "assets": [asset]}
	_check(Updater.read_release(JSON.stringify(good)).get("version") == "1.2.0", "a good release is understood")
	_check(Updater.read_release(JSON.stringify(good), Updater.DOWNLOADS, "apk").is_empty(), "Android ignores a release without a package")
	var package := asset.merged({"name": "ArkanoidBabcia-1.2.0.apk", "browser_download_url": Updater.DOWNLOADS + "v1.2.0/ArkanoidBabcia-1.2.0.apk"}, true)
	var both := JSON.stringify(good.merged({"assets": [asset, package]}, true))
	_check(str(Updater.read_release(both, Updater.DOWNLOADS, "apk").get("url")).ends_with(".apk") and str(Updater.read_release(both).get("url")).ends_with(".zip"), "each system takes its own file")
	for change: Dictionary in [{"tag_name": "nowa"}, {"tag_name": null}, {"draft": true}, {"prerelease": true}, {"assets": []}, {"assets": "x"}, {"assets": [3]},
			{"assets": [asset.merged({"browser_download_url": "https://example.com/ArkanoidBabcia-1.2.0.zip"}, true)]},
			{"assets": [asset.merged({"digest": null}, true)]}, {"assets": [asset.merged({"name": "inny.zip"}, true)]}]:
		_check(Updater.read_release(JSON.stringify(good.merged(change, true))).is_empty(), "a strange release is refused: %s" % change)
	for text: String in ["", "[]", "<html>", "{}"]:
		_check(Updater.read_release(text).is_empty(), "a strange answer is refused: " + text)


func _leaderboard() -> void:
	var board := Leaderboard.new()
	_check(board.add("a", 0, 0, 0) == -1, "no points, no place")
	for i in 10:
		_check(board.add("p%d" % i, 1000 - i * 100, i, 0) == i, "place %d" % i)
	_check(board.add("z", 100, 1, 0) == -1 and board.entries.size() == 10, "an equal result does not push out an older one")
	_check(board.add("nowa", 950, 3, 2) == 1 and board.entries.size() == 10 and board.entries[9].score == 200, "a better result pushes the last one out")
	for pair: Array in [["babcia", "BABCIA"], ["  żółw  ", "ŻÓŁW"], ["", "GRACZ"], ["???", "GRACZ"], ["a  b", "A B"], ["abcdefghijk", "ABCDEFGH"]]:
		_check(Leaderboard.clean_name(pair[0]) == pair[1], "name %s became %s" % [pair[0], Leaderboard.clean_name(pair[0])])
	var t := Tuning.new()
	var before := -1.0
	for i in 40:
		_check(t.endless_heat(i) >= before and t.endless_heat(i) <= 1.0, "the endless mode gets harder")
		before = t.endless_heat(i)
	_check(t.endless_heat(2) == 0.0 and t.endless_heat(4) > 0.0 and t.endless_heat(39) == 1.0, "warm-up and full strength")
	var run := GameRun.create("endless", 0, t)
	var sim := _sim(["a" + ".".repeat(25)])
	run.lives = 1
	run.apply(sim)
	run.level_won(sim)
	_check(run.lives == 2 and run.index == 1, "a completed board gives a life back")
	sim.lives = 7
	run.level_won(sim)
	_check(run.lives == 7, "lives from capsules stay")


## A ball hitting a flat row anywhere, seams included, breaks one brick and turns back.
func _level_rules() -> void:
	_check(DirAccess.get_files_at("res://data/levels").size() == 30, "there should be 30 levels")
	var closed := _grid(["ssssss" + ".".repeat(20), "saaaas" + ".".repeat(20), "ssssss" + ".".repeat(20)])
	closed.types = {"a": "classic", "s": "steel"}
	_check(closed.unreachable().size() == 4, "closed-in bricks were not found")
	var t := Tuning.new()
	_check(is_equal_approx(t.bad_share(2, 0), 0.375) and is_equal_approx(t.bad_share(2, 20), 0.5), "bad capsule growth")
	_check(t.level_speed(0) == 1.0 and t.level_speed(100) == t.level_speed(29), "speed growth")


func _bot_a() -> void:
	_bot_plays(0)


func _bot_b() -> void:
	_bot_plays(1)


func _bot_c() -> void:
	_bot_plays(2)


func _bot_d() -> void:
	_bot_plays(3)


func _bot_e() -> void:
	_bot_plays(4)


func _generated() -> void:
	var t := Tuning.new()
	var before := PackedStringArray()
	var titles := {}
	var looks := {}
	var materials := {}
	for index in range(Generator.FIRST, Generator.FIRST + 1200):
		var level := Generator.make(index, t)
		_check(level != null, "level %d could not be generated" % (index + 1))
		if level == null:
			continue
		var problems := Generator.check(level, t)
		_check(problems.is_empty(), "level %d: %s" % [index + 1, ", ".join(problems)])
		var symmetric := true
		var solid := 0
		for row in level.rows:
			symmetric = symmetric and row == row.reverse()
			solid += row.count("#")
		_check(symmetric and solid <= t.endless_max_solid, "level %d: symmetry or solid bricks" % (index + 1))
		_check(level.rows != before, "level %d repeats the one before" % (index + 1))
		var here := {}
		for row in level.rows:
			for key in row:
				if key != ".":
					here[level.material(key)] = true
		for id: String in here:
			materials[id] = int(materials.get(id, 0)) + 1
		_check(here.size() <= Generator.MAX_MATERIALS, "level %d uses %d materials" % [index + 1, here.size()])
		_check(Generator._good_chain(level, t), "level %d has no good chain" % (index + 1))
		before = level.rows
		titles[level.title] = true
		looks["".join(level.rows)] = true
	_check(Generator.make(77, t).rows == Generator.make(77, t).rows, "the same number gives the same level")
	_check(titles.size() == Generator.THEMES.size(), "every colour theme is used")
	_check(looks.size() > 1100, "only %d different levels" % looks.size())
	print("  1200 levels, %d different, materials: %s" % [looks.size(), materials])
	_check(materials.size() == 21, "only %d materials used" % materials.size())


## The endless mode of many players: other seeds with every difficulty.
func _random_seeds() -> void:
	var t := Tuning.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 600:
		var index := Generator.FIRST + i % 120
		var level := Generator.make(index, t, absi(hash([rng.randi(), index])))
		_check(level != null and Generator.check(level, t).is_empty() and Generator._good_chain(level, t), "random level %d" % i)
	for file in DirAccess.get_files_at("res://data/levels"):
		var size := Level.load_file("res://data/levels/" + file).thumbnail().get_size()
		_check(size.x >= 16 and size.y >= 7 and size.x <= 52 and size.y <= 14, "picture of %s" % file)
	_check(DirAccess.get_files_at("res://data/levels").size() == Generator.FIRST, "the endless mode starts after the last file")


func _settings() -> void:
	var path := "user://settings_test.json"
	var save := SaveGame.new()
	save.path = path
	save.volume = 2
	save.vsync = false
	save.voice = false
	save.fullscreen = false
	save.graphics = "simple"
	save.swap_ab = true
	_check(save.save_game(), "settings are written")
	var again := SaveGame.new()
	again.path = path
	_check(again.load_game() and again.volume == 2 and not again.vsync and not again.voice and not again.fullscreen and again.graphics == "simple" and again.swap_ab, "settings are read back")
	FileAccess.open(path, FileAccess.WRITE).store_string('{"difficulty":1,"level":4,"unlocked":4,"score":90}')
	again = SaveGame.new()
	again.path = path
	_check(again.load_game() and again.level == 4 and again.volume == 5 and again.vsync and again.voice and again.fullscreen and again.graphics == "auto" and not again.swap_ab, "older saves still work")
	FileAccess.open(path, FileAccess.WRITE).store_string('{"difficulty":1,"level":4,"unlocked":4,"score":90,"volume":"x","vsync":7,"fullscreen":[],"graphics":3,"swap_ab":"x"}')
	_check(again.load_game() and again.level == 4 and again.volume == 5 and again.vsync and again.graphics == "auto" and not again.swap_ab, "damaged settings do not lose the progress")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")


## The rules of the brief for materials and planned chains in the handmade levels.
func _chains_a() -> void:
	_level_chains(range(0, 10))


func _chains_b() -> void:
	_level_chains(range(10, 20))


func _chains_c() -> void:
	_level_chains(range(20, 30))


func _level_chains(indexes: Array) -> void:
	for index: int in indexes:
		var level := Level.load_file("res://data/levels/%02d.txt" % (index + 1))
		var used := _materials_in(level)
		_check(used.size() <= 6, "level %d uses %d materials" % [index + 1, used.size()])
		if index < 2:
			continue
		var m := ChainCheck.measure(level)
		_check(m.reachable.length >= 3, "level %d: reachable chain of only %d" % [index + 1, m.reachable.length])
		if index in [9, 19, 29]:
			_check(m.reachable.share >= 0.6 and m.best.share <= 0.75, "level %d: chain clears %.0f%%" % [index + 1, m.reachable.share * 100])
		else:
			_check(m.best.share <= 0.36, "level %d: a chain clears %.0f%%" % [index + 1, m.best.share * 100])


func _materials_in(level: Level) -> Array:
	var used := {}
	for row in level.rows:
		for key in row:
			if key != ".":
				used[level.material(key)] = true
	return used.keys()


## At most three new materials at once, all of them known after level 14.
func _introductions() -> void:
	var known := {}
	for index in 14:
		var fresh := 0
		for id: String in _materials_in(Level.load_file("res://data/levels/%02d.txt" % (index + 1))):
			fresh += int(not known.has(id))
			known[id] = true
			_check(id != "concrete" or index > 4, "concrete in level %d" % (index + 1))
		_check(fresh <= 3, "level %d introduces %d materials" % [index + 1, fresh])
	_check(known.size() == 21, "only %d materials by level 14" % known.size())


## Every power-up has a line, and each file is short, loud enough and not clipped.
func _voices() -> void:
	for id in PowerUps.all() + (["chain"] as Array[String]):
		_check(VoiceLines.TEXT.has(id), "no voice line for %s" % id)
	_check(VoiceLines.TEXT.size() == PowerUps.all().size() + 1, "a voice line without a use")
	var known := {}
	for id in VoiceLines.NOT_RECORDED:
		_check(VoiceLines.TEXT.has(id) and not FileAccess.file_exists(VoiceLines.file(id)), "%s has a recording, take it off the list" % id)
	if not VoiceLines.NOT_RECORDED.is_empty():
		print("  NOTE: %d voice lines are not recorded yet" % VoiceLines.NOT_RECORDED.size())
	for id in VoiceLines.TEXT:
		if id in VoiceLines.NOT_RECORDED:
			continue
		var wav := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(VoiceLines.file(id)))
		_check(wav != null and wav.format == AudioStreamWAV.FORMAT_16_BITS, "voice %s cannot be read" % id)
		if wav == null:
			continue
		var peak := 0
		var energy := 0.0
		for i in wav.data.size() / 2:
			var value := absi(wav.data.decode_s16(i * 2))
			peak = maxi(peak, value)
			energy += pow(value / 32768.0, 2.0)
		var loud := sqrt(energy / (wav.data.size() / 2))
		_check(wav.get_length() > 0.25 and wav.get_length() <= VoiceLines.max_seconds(id), "voice %s is %.2f s long" % [id, wav.get_length()])
		_check(peak > 20000 and peak < 32000 and loud > 0.1, "voice %s: peak %d, loudness %.2f" % [id, peak, loud])
		_check(not known.has(wav.data.hex_encode().md5_text()), "voice %s is a copy" % id)
		known[wav.data.hex_encode().md5_text()] = true
		print("  %s: %.2f s, loudness %.2f" % [id, wav.get_length(), loud])


func _bigger_blocks() -> void:
	var head := "title: t\na = #ff0000 2x2\nc = #ff0000\nx = explosive 2x2\ngrid:\n"
	var wide := func(row: String) -> String: return row + ".".repeat(26 - row.length()) + "\n"
	var level := Level.parse(head + wide.call("aaaac") + wide.call("aaaa"))
	_check(level.errors.is_empty() and level.brick_count() == 3, "%d blocks: %s" % [level.brick_count(), level.errors])
	_check(not Level.parse(head + wide.call("aaa") + wide.call("aaa")).errors.is_empty(), "a broken big block was accepted")
	_check(not Level.parse(head.replace("explosive 2x2", "explosive 2x1") + wide.call("xx")).errors.is_empty(), "a stretched bomb was accepted")
	var t := Tuning.new()
	t.drop_chance = 0.0
	var sim := GameSim.new()
	sim.start(level, t, 0)
	_check(sim.left == 3 and sim.bricks.size() == 3 and sim.cover.size() == 6, "big blocks in the simulation")
	sim.hit_brick(Vector2i(1, 1))
	_check(sim.left == 2 and sim.cover.size() == 3 and sim.anchor(Vector2i(0, 0)).x < 0, "a hit on any cell breaks the whole block once")
	_check(sim.score == t.brick_points * 4, "a big block is worth its size")
	# A big bomb reaches as far around its own edge as a small one.
	var rows := ""
	for y in 8:
		rows += "c".repeat(12) + ("xx" if y in [3, 4] else "cc") + "c".repeat(12) + "\n"
	sim.start(Level.parse(head + rows), t, 0)
	sim.sandbox = true
	sim.hit_brick(Vector2i(13, 4))
	for i in 60:
		sim.step(1.0 / 60.0, 0.0)
	var gone := 26 * 8 - 3 - sim.left
	_check(not sim.bricks.has(Vector2i(11, 3)) and not sim.bricks.has(Vector2i(14, 4)) and not sim.bricks.has(Vector2i(12, 1)) and sim.bricks.has(Vector2i(10, 3)), "wrong blast")
	_check(gone == 17, "a big bomb destroyed %d blocks with itself" % gone)
	# A ball bounces off the real edge of a big block at every place and speed.
	for x10 in range(80, 1060, 13):
		sim.start(level, t, 0)
		sim.sandbox = true
		t.loop_nudge_after = 1000.0
		var b := _throw(sim, Vector2(x10 / 10.0 + 6.0, 200), Vector2(0.2, -1))
		var before := sim.left
		while sim.left == before and b.pos.y > 40:
			sim.step(1.0 / 60.0, 0.0)
			for cell in sim.bricks:
				var box := GameSim.block_rect(cell, sim.bricks[cell])
				_check(b.pos.distance_to(b.pos.clamp(box.position, box.end)) > 4.9, "ball inside a big block at %.1f" % (x10 / 10.0))


## The promised capsules arrive in every game, spread over the level.
func _extra_balls() -> void:
	for difficulty in 3:
		var sim := GameSim.new()
		var t := Tuning.new()
		var level := Level.load_file("res://data/levels/01.txt")
		sim.start(level, t, difficulty)
		sim.sandbox = true
		var given: Array[float] = []
		for cell in sim.destructible_cells():
			if not sim.bricks.has(cell):
				continue
			# Without chains, to look only at the spacing.
			sim.reactions.clear()
			sim.capsules.clear()
			sim.hit_brick(cell, true)
			if sim._balls_given > given.size():
				given.append(sim.progress())
		_check(given.size() == level.extra_balls, "%d of %d extra balls" % [given.size(), level.extra_balls])
		_check(given[0] < 0.3 and given[-1] < 0.65, "extra balls come at %s" % [given])


func _bot_generated_a() -> void:
	_bot_plays_generated([30, 41, 52, 63, 74])


func _bot_generated_b() -> void:
	_bot_plays_generated([85, 96, 107, 118, 129])


func _bot_generated_c() -> void:
	_bot_plays_generated([140, 251, 362, 573, 999])


func _bot_plays_generated(indexes: Array[int]) -> void:
	seed(12)
	for index in indexes:
		var t := Tuning.new()
		t.drop_chance = 0.0
		t.help_when_left = 0
		t.shrink_steps = 0
		var sim := GameSim.new()
		var level := Generator.make(index, t)
		sim.start(level, t, 0, 5, 0, index)
		sim.god_mode = true
		var bot := Bot.new()
		var time := 0.0
		while not sim.finished and time < 1800.0:
			if sim.has_stuck_ball():
				sim.primary()
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			time += 1.0 / 60.0
			sim.events.clear()
		_check(sim.finished, "generated level %d was not completed, %d left" % [index + 1, sim.left])
		print("  generated %d: %d s, estimated %d s" % [index + 1, time, Generator.expected_seconds(level)])


## Every fifth level: the bot must finish without power-ups or help with the last bricks,
## so the level itself is proven to be completable. Then it plays with the normal rules.
func _bot_plays(part: int) -> void:
	seed(11)
	for index in range(part, 30, 5):
		var file := "res://data/levels/%02d.txt" % (index + 1)
		var times: Array[float] = []
		var lost := 0
		for plain: bool in [true, false]:
			var t := Tuning.new()
			if plain:
				t.drop_chance = 0.0
				t.help_when_left = 0
				t.shrink_steps = 0
			var sim := GameSim.new()
			sim.start(Level.load_file(file), t, 0, 5, 0, index)
			sim.god_mode = plain
			var bot := Bot.new()
			var time := 0.0
			while not sim.finished and time < 1800.0:
				if sim.has_stuck_ball():
					sim.primary()
				if not plain:
					sim.fire()
				sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
				time += 1.0 / 60.0
				sim.events.clear()
			_check(sim.finished and sim.left == 0, "%s was not completed (plain rules: %s, %d left)" % [file, plain, sim.left])
			times.append(time)
			lost = t.lives(0) - sim.lives
		print("  level %02d: %d s without help, %d s with normal rules, lives lost %d" % [index + 1, times[0], times[1], lost])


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
	# Long random flight: always inside the field and never overlapping a brick. Without shrinking,
	# because gliding blocks may pass over the ball.
	var sim := _sim(["a".repeat(26), "a.".repeat(13), "a".repeat(26), ".a".repeat(13)], 1000.0)
	sim.tuning.shrink_steps = 0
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
		sim.start(Level.load_file("res://data/levels/02.txt"), Tuning.new(), difficulty)
		sim.god_mode = true
		var bot := Bot.new()
		var time := 0.0
		while not sim.finished and time < 900.0:
			sim.primary()
			sim.events.clear()
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			time += 1.0 / 60.0
		_check(sim.finished, "bot did not finish level 2 at difficulty %d" % difficulty)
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
	# Both fonts need every character that a script or a level can show to the player.
	var used := "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ„”–…"
	for i in range(32, 127):
		used += char(i)
	for folder: String in ["res://ui/", "res://core/", "res://game/", "res://data/levels/"]:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() in ["gd", "txt"]:
				for c in FileAccess.get_file_as_string(folder + file):
					if c.unicode_at(0) > 126 and c not in used:
						used += c
	for path: String in ["res://assets/fonts/babcia.ttf", "res://assets/fonts/babcia_bold.ttf"]:
		var font := load(path) as FontFile
		for c in used:
			_check(font.has_char(c.unicode_at(0)), "%s lacks %s" % [path, c])
			_check(font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 110).x > 0.0, "%s: %s has no width" % [path, c])


## The family power-ups: size and rules of the huge balls, and long games with them.
func _jokes() -> void:
	var sim := _sim(["a".repeat(26)])
	sim.apply("big")
	var big := sim.ball_radius()
	for id in PowerUps.JOKE_BALLS:
		sim.apply(id)
		_check(is_equal_approx(sim.ball_radius(), big * 2.0) and sim.joke_ball() == id and sim.effects.size() == 1, "%s is twice as large as the big ball" % id)
	sim.apply("small")
	_check(sim.joke_ball() == "" and sim.ball_radius() < 5.0, "a small ball ends the joke")
	sim.apply("print")
	sim.apply("mahogany")
	_check(sim.effects.size() == 3 and is_equal_approx(sim.effects.print, 15.0), "fat print and weather last 15 s next to other effects")
	var width := sim.paddle_width()
	var speed := sim.ball_speed()
	sim.effects.clear()
	_check(sim.paddle_width() == width and sim.ball_speed() == speed, "fat print and weather change nothing in the game")
	# The bot with a huge ball all the time: always inside, always finishes.
	for index in 30:
		var t := Tuning.new()
		t.drop_chance = 0.0
		sim = GameSim.new()
		sim.start(Level.load_file("res://data/levels/%02d.txt" % (index + 1)), t, 0, index, 0, index)
		sim.god_mode = true
		var bot := Bot.new()
		var time := 0.0
		var clean := true
		while not sim.finished and time < 900.0:
			sim.effects[PowerUps.JOKE_BALLS[index % 3]] = 10.0
			if sim.has_stuck_ball():
				sim.primary()
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			time += 1.0 / 60.0
			var r := sim.ball_radius()
			for b in sim.balls:
				clean = clean and b.pos.is_finite() and b.pos.x >= sim.wall_left + r - 1.0 and b.pos.x <= sim.wall_right - r + 1.0 and b.pos.y >= GameSim.TOP + r - 1.0
			sim.events.clear()
		_check(sim.finished, "level %d with a huge ball is not finished" % (index + 1))
		_check(clean, "level %d: huge ball outside" % (index + 1))
	# All of them can fall from the first level on.
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for i in 2000:
		seen[PowerUps.pick(rng, false)] = true
	for id: String in ["mahogany", "serial", "windue", "print", "foerter"]:
		_check(seen.has(id) and PowerUps.GOOD.has(id), "%s never falls" % id)


## A paddle that rests in the corner must not keep the ball on one path for ever.
func _no_endless_path() -> void:
	for id: String in ["steel", "classic"]:
		var worst := 0.0
		for game in 60:
			var t := Tuning.new()
			t.drop_chance = 0.0
			t.shrink_steps = 0
			var level := _grid(["a".repeat(26), ".".repeat(26), "..ss..................ss.."])
			level.types = {"a": "classic", "s": id}
			var sim := GameSim.new()
			sim.start(level, t, game % 3, game)
			sim.god_mode = true
			sim.paddle_x = 0.0
			_throw(sim, Vector2(30 + game * 4, 250), Vector2(-0.9 + game * 0.03, -1))
			var quiet := 0.0
			for i in 60 * 240:
				sim.step(1.0 / 60.0, -50.0)
				quiet += 1.0 / 60.0
				for e in sim.events:
					if e.type in [GameSim.Ev.BRICK, GameSim.Ev.CRACK]:
						quiet = 0.0
				worst = maxf(worst, quiet)
				sim.events.clear()
				if sim.finished:
					break
		_check(worst < 100.0, "%s: %d s without a hit" % [id, worst])


func _effect_rules() -> void:
	for pair: Array in [["slow", "fast"], ["big", "small"], ["paddle_fast", "paddle_slow"]]:
		var sim := _sim(["a".repeat(26)])
		sim.apply(pair[0])
		_check(sim.effects.has(pair[0]), "%s not active" % pair[0])
		sim.apply(pair[1])
		_check(sim.effects.is_empty(), "%s and %s did not cancel" % pair)
	var sim := _sim(["a".repeat(26)])
	sim.apply("fast")
	sim.tuning.fast_factor = 2.0
	_check(sim.ball_speed() <= 170.0 * 1.41, "limits not respected")
	sim.effects.clear()
	sim.apply("slippery")
	sim.apply("reversed")
	_check(sim.effects.keys() == ["reversed"], "reversed did not replace slippery")
	sim.apply("slippery")
	_check(sim.effects.keys() == ["slippery"], "slippery did not replace reversed")
	# Every effect ends on time, and a lost ball clears only the bad ones.
	sim = _sim(["a" + ".".repeat(25)])
	sim.god_mode = true
	# No help with the last brick here, it would drop another laser.
	sim.tuning.help_when_left = 0
	sim.tuning.shrink_steps = 0
	_throw(sim, Vector2(500, 200), Vector2(0.2, 1))
	for id in PowerUps.all():
		if id not in PowerUps.INSTANT and id not in ["wide", "narrow", "fast", "small", "slippery", "paddle_fast", "paddle_slow", "crooked"]:
			sim.apply(id)
	_check(sim.effects.size() == 11, "expected eleven effects, got %s" % [sim.effects.keys()])
	_check(sim.effects.has("shy") and not sim.effects.has("drunk") and sim.effects.has("sleepless") and not sim.effects.has("papers"), "only the newest of a group stays")
	var warned := 0
	for i in 60 * 16:
		sim.primary()
		sim.step(1.0 / 60.0, 0.0)
		for e in sim.events:
			warned += int(e.type == GameSim.Ev.WARNING)
		sim.events.clear()
		if i == 60 * 8:
			_check(not sim.effects.has("reversed") and not sim.effects.has("sleepless"), "reversed or a prank lasted too long")
	_check(sim.effects.is_empty() and warned == 1, "effects left: %s, warnings: %d" % [sim.effects.keys(), warned])
	sim = _sim(["a".repeat(26)])
	for id: String in ["pierce", "narrow", "fast", "reversed", "fewer", "drunk", "papers"]:
		sim.apply(id)
	_throw(sim, Vector2(100, 350), Vector2.DOWN)
	for i in 30:
		sim.step(1.0 / 60.0, 0.0)
	_check(sim.effects.keys() == ["pierce"] and sim.lives == 4 and sim.paddle_steps == -1, "after losing a ball: %s" % [sim.effects.keys()])


## The length of the paddle: one step for each capsule until the end of the level, within limits.
func _paddle_length() -> void:
	for difficulty in 3:
		for heat: float in [0.0, 1.0]:
			var sim := _sim(["a".repeat(26)])
			sim.difficulty = difficulty
			sim.heat = heat
			var tag := "difficulty %d, heat %d" % [difficulty, heat]
			var base := sim.paddle_width()
			sim.apply("wide")
			_check(is_equal_approx(sim.paddle_width(), base * 1.25), "%s: one step is %.0f of %.0f" % [tag, sim.paddle_width(), base])
			sim.apply("narrow")
			_check(sim.paddle_width() == base, "%s: opposite steps" % tag)
			sim.events.clear()
			for id: String in ["wide", "narrow"]:
				# Every capsule changes something until the limit, and then says so.
				var before := sim.paddle_width()
				for i in 12:
					sim.apply(id)
					var width := sim.paddle_width()
					_check(sim.events.back().limit == (width == before), "%s: %s %d" % [tag, id, i])
					before = width
				_check(before == (minf(base * 1.75, 218.4) if id == "wide" else maxf(base * 0.6, 36.0)), "%s: %s ends at %.1f" % [tag, id, before])
				_check(sim.events.back().limit, "%s: no limit" % tag)
	# It lasts for minutes and through a lost ball, and a new level starts normally.
	var sim := _sim(["a".repeat(26)])
	sim.tuning.help_when_left = 0
	sim.apply("narrow")
	var short := sim.paddle_width()
	sim.god_mode = true
	sim.sandbox = true
	for i in 60 * 120:
		sim.primary()
		sim.step(1.0 / 60.0, 0.0)
	_check(sim.paddle_width() == short, "the short paddle did not last")
	sim.start(sim.level, sim.tuning, 0)
	_check(sim.paddle_width() == sim.tuning.easy_paddle_width, "a new level keeps the old paddle")
	# In the small arena the longest paddle is shorter, and one step back still shows.
	for i in 5:
		sim.apply("wide")
	sim.wall_left = 150.0
	sim.wall_right = 490.0
	_check(is_equal_approx(sim.paddle_width(), 340.0 * 0.35), "in the small arena: %.0f" % sim.paddle_width())
	sim.apply("wide")
	_check(sim.events.back().limit, "longer than the small arena allows")
	sim.apply("narrow")
	_check(sim.paddle_width() < 340.0 * 0.35 - 1.0 and not sim.events.back().limit, "a step that nobody sees")


## A small ball lying at a wall in honey grows back when the effect ends, but never into the wall.
func _grows_at_the_wall() -> void:
	var sim := _sim(["a".repeat(26)])
	sim.tuning.help_when_left = 0
	sim.apply("small")
	sim.effects.small = 0.1
	var b := _throw(sim, Vector2(GameSim.RIGHT - sim.ball_radius(), 200), Vector2(0.5, -1))
	b.held = 1.0
	for i in 20:
		sim.step(1.0 / 60.0, 0.0)
	_check(sim.effects.is_empty() and b.pos.x + sim.ball_radius() <= GameSim.RIGHT + 0.01, "the ball grew %.2f into the wall" % (b.pos.x + sim.ball_radius() - GameSim.RIGHT))


## Question marks turn into good and bad things, and each kind of capsule falls from level 1 on.
func _surprises() -> void:
	var bad := 0
	var seen := {}
	for i in 1000:
		var sim := _sim(["a".repeat(26)])
		sim._rng.seed = i
		sim.apply(PowerUps.SURPRISE)
		_check(sim.events.size() == 1 and PowerUps.LABELS.has(sim.events[0].id), "a surprise without a name")
		seen[sim.events[0].id] = true
		bad += int(PowerUps.BAD.has(sim.events[0].id))
	_check(seen.size() == 30 and bad > 440 and bad < 560, "surprises: %d kinds, %d of 1000 bad" % [seen.size(), bad])
	var count := {"good": 0, "bad": 0, "surprise": 0}
	for game in 400:
		var sim := _sim(["a".repeat(26)])
		sim._rng.seed = game
		sim.tuning.drop_chance = 1.0
		sim.tuning.max_falling = 100
		for cell in sim.destructible_cells().slice(0, 10):
			sim.hit_brick(cell)
		for c in sim.capsules:
			count["surprise" if c.id == PowerUps.SURPRISE else "good" if PowerUps.GOOD.has(c.id) else "bad"] += 1
	print("  easy level 1, of 4000 capsules: ", count)
	_check(absf(count.surprise / 4000.0 - 0.15) < 0.03 and absf(count.bad / 4000.0 - 0.85 * 0.225) < 0.03, "shares on level 1: %s" % count)


## The bad effects that change the flight or the paddle: they work, stay fair and let every level end.
func _tricky_effects() -> void:
	# Pixels of the paddle for ten pixels of the hand.
	for pair: Array in [["paddle_fast", 17.0], ["paddle_slow", 5.5], ["reversed", -10.0]]:
		var sim := _sim(["a".repeat(26)])
		sim.apply(pair[0])
		var before := sim.paddle_x
		sim.step(1.0 / 60.0, 10.0)
		_check(is_equal_approx(sim.paddle_x - before, pair[1]), "%s moves the paddle by %.2f" % [pair[0], sim.paddle_x - before])
	var limit := deg_to_rad(Tuning.new().max_bounce_angle) + 0.001
	for id: String in ["drunk", "draught", "hiccup"]:
		var shapes: Array[PackedVector2Array] = []
		for fps: int in [30, 60, 240]:
			var sim := _sim(["a".repeat(26)])
			sim.apply(id)
			sim.effects[id] = 10.0
			sim.wind = 1.0
			_throw(sim, Vector2(320, 100), Vector2(0.1, 1))
			var b := sim.balls[0]
			var straight := b.dir
			var bent := 0.0
			var path := PackedVector2Array()
			var fastest := 0.0
			while b.dir.y > 0.0 and b.pos.y < 320.0:
				var from := b.dir
				var low := b.pos.y > GameSim.PADDLE_Y - sim.tuning.straight_before_paddle
				sim.step(1.0 / fps, 0.0)
				fastest = maxf(fastest, sim.ball_speed(b) / sim.ball_speed())
				bent = maxf(bent, rad_to_deg(absf(straight.angle_to(b.dir))))
				_check(not low or b.dir.y <= 0.0 or b.dir.is_equal_approx(from), "%s bends the ball right above the paddle" % id)
				_check(not low or sim.ball_speed(b) == sim.ball_speed(), "%s changes the speed right above the paddle" % id)
				path.append(b.pos)
			_check(bent > 20.0 if id != "hiccup" else bent < 0.1 and fastest > 1.3, "%s: bent by %.0f degrees, %.2f times as fast" % [id, bent, fastest])
			shapes.append(path)
		if id != "hiccup":
			# The way must not depend on the frame rate.
			var slow_end := shapes[0][shapes[0].size() - 1].x
			var quick_end := shapes[2][shapes[2].size() - 1].x
			_check(absf(slow_end - quick_end) < 6.0, "%s: ends at %.1f or %.1f" % [id, slow_end, quick_end])
	# The bot with one of them all the time on all handmade levels.
	for index in 30:
		var id: String = ["drunk", "draught", "hiccup", "paddle_slow", "paddle_fast"][index % 5]
		var t := Tuning.new()
		t.drop_chance = 0.0
		var sim := GameSim.new()
		sim.start(Level.load_file("res://data/levels/%02d.txt" % (index + 1)), t, 0, index, 0, index)
		sim.god_mode = true
		var bot := Bot.new()
		var time := 0.0
		var clean := true
		var missed := 0
		var saved := 0
		while not sim.finished and time < 1200.0:
			sim.effects[id] = 10.0 + fmod(time, 1.3)
			if sim.has_stuck_ball():
				sim.primary()
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			time += 1.0 / 60.0
			for b in sim.balls:
				clean = clean and b.pos.is_finite() and is_equal_approx(b.dir.length(), 1.0) and atan2(absf(b.dir.x), absf(b.dir.y)) <= limit
				missed += int(b.pos.y > GameSim.PADDLE_Y + 15.0)
			for e in sim.events:
				saved += int(e.type == GameSim.Ev.PADDLE)
			sim.events.clear()
		_check(sim.finished, "level %d with %s is not finished" % [index + 1, id])
		_check(clean, "level %d with %s: a ball flies too flat" % [index + 1, id])
		print("  level %d, %s: %d s, %d saves, %d frames below the paddle" % [index + 1, id, time, saved, missed])


## The paddle never jumps when reversed or slippery controls start or end.
func _controls() -> void:
	for id: String in ["reversed", "slippery", "paddle_fast", "paddle_slow"]:
		var sim := _sim(["a" + ".".repeat(25)])
		sim.god_mode = true
		_throw(sim, Vector2(500, 200), Vector2(0.2, 1))
		sim.step(1.0 / 60.0, 10.0)
		_check(is_equal_approx(sim.paddle_x, 330.0), "normal movement")
		sim.apply(id)
		sim.step(1.0 / 60.0, 0.0)
		_check(sim.paddle_x == 330.0, "%s: jump at the start" % id)
		sim.step(1.0 / 60.0, 10.0)
		if id == "reversed":
			_check(is_equal_approx(sim.paddle_x, 320.0), "movement was not reversed")
		elif id == "slippery":
			_check(sim.paddle_x > 330.0 and sim.paddle_x < 340.0, "slippery has no inertia")
			for i in 90:
				sim.step(1.0 / 60.0, 0.0)
			_check(absf(sim.paddle_x - 340.0) < 0.1, "slippery loses movement")
		var largest := 0.0
		var ended := false
		for i in 60 * 20:
			var before := sim.paddle_x
			var move := 2.0 if (i / 40) % 2 == 0 else -2.0
			sim.step(1.0 / 60.0, move)
			largest = maxf(largest, absf(sim.paddle_x - before))
			if not ended and not sim.effects.has(id):
				ended = true
				before = sim.paddle_x
				sim.step(1.0 / 60.0, 0.0)
				_check(sim.paddle_x == before, "%s: jump at the end" % id)
		_check(ended and largest <= 2.01 * maxf(sim.tuning.paddle_fast_factor if id == "paddle_fast" else 1.0, 1.0), "%s: largest step %.2f px" % [id, largest])


func _typed(rows: PackedStringArray) -> GameSim:
	var sim := _sim(["a" + ".".repeat(25)])
	var level := _grid(rows)
	level.colors = {"a": Color.RED, "t": Color.RED, "s": Color.RED, "e": Color.RED}
	level.types = {"a": "classic", "t": "wood", "s": "steel", "e": "explosive"}
	sim.start(level, sim.tuning, 0)
	return sim


func _cracked(sim: GameSim) -> int:
	return sim.bricks.values().filter(func(b: GameSim.Block) -> bool: return b.hits < Materials.hits(b.id)).size()


## Details are in material_test.gd.
func _brick_types() -> void:
	var sim := _typed(["ts" + ".".repeat(24)])
	_check(sim.total_bricks == 1, "solid bricks must not count")
	sim.hit_brick(Vector2i(0, 0))
	_check(sim.left == 1 and _cracked(sim) == 1, "tough brick should crack first")
	sim.hit_brick(Vector2i(1, 0))
	_check(sim.bricks.size() == 2, "solid brick broke")
	sim.hit_brick(Vector2i(0, 0))
	sim.step(0.01, 0.0)
	_check(sim.finished, "level should end with only solid bricks left")
	sim = _typed(["aaaaaa" + ".".repeat(20), "aeteas" + ".".repeat(20), "aaaaaa" + ".".repeat(20)])
	sim.hit_brick(Vector2i(1, 1))
	for i in 20:
		sim.step(1.0 / 60.0, 0.0)
	_check(sim.bricks.size() == 9 and not sim.bricks.has(Vector2i(2, 1)), "explosion left %d bricks" % sim.bricks.size())
	sim.hit_brick(Vector2i(3, 1))
	for i in 20:
		sim.step(1.0 / 60.0, 0.0)
	_check(sim.bricks.keys().all(func(c: Vector2i) -> bool: return c.x == 5), "second explosion")
	# One ball contact on a tough brick is one hit.
	for x in range(20, 620, 13):
		sim = _typed(["t".repeat(26)])
		var b := _throw(sim, Vector2(x, 70), Vector2(0.4, -1))
		for i in 60:
			sim.step(1.0 / 120.0, 0.0)
		_check(sim.left == 26 and _cracked(sim) == 1, "double hit at x=%d" % x)
		_check(b.dir.y > 0.0, "ball did not bounce at x=%d" % x)
	# A piercing ball goes through, but not through solid bricks.
	sim = _typed(["s".repeat(26), "t".repeat(26), "a".repeat(26)])
	sim.apply("pierce")
	var b := _throw(sim, Vector2(300, 120), Vector2(0.1, -1))
	for i in 60:
		sim.step(1.0 / 120.0, 0.0)
	_check(b.dir.y > 0.0 and sim.left <= 50 and sim.bricks.size() - sim.left == 26, "piercing ball: %d left" % sim.left)


func _last_brick_help() -> void:
	var sim := _sim(["a.a" + ".".repeat(23)])
	sim.god_mode = true
	_throw(sim, Vector2(500, 200), Vector2(0.0, 1))
	sim.tuning.loop_nudge_after = 1000.0
	var helped := 0
	for i in 60 * 120:
		sim.step(1.0 / 60.0, 0.0)
		for e in sim.events:
			helped += int(e.type == GameSim.Ev.HELP)
		sim.events.clear()
		if sim.finished:
			break
	_check(sim.finished and helped >= 2, "help did not finish the level (%d)" % helped)


func _items() -> void:
	var sim := _sim(["a".repeat(26)])
	_throw(sim, Vector2(320, 250), Vector2(0.1, -1))
	sim.apply("multi")
	_check(sim.balls.size() == 3, "multi-ball made %d balls" % sim.balls.size())
	sim.apply("laser")
	sim.primary()
	_check(sim.shots.size() == 2, "laser did not fire")
	sim.primary()
	_check(sim.shots.size() == 2, "laser ignores its interval")
	for i in 60:
		sim.step(1.0 / 60.0, 0.0)
	_check(sim.left <= 24, "laser hit nothing")
	sim = _sim(["a".repeat(26)])
	sim.apply("floor")
	var b := _throw(sim, Vector2(60, 340), Vector2.DOWN)
	for i in 20:
		sim.step(1.0 / 60.0, 0.0)
	_check(b.dir.y < 0.0 and sim.lives == 5 and not sim.has_floor, "safety floor")
	sim = _sim(["a".repeat(26)])
	sim.apply("sticky")
	b = _throw(sim, Vector2(330, 320), Vector2.DOWN)
	for i in 20:
		sim.step(1.0 / 60.0, 0.0)
	_check(b.stuck and is_equal_approx(b.stick_at * sim.paddle_reach(), 10.0), "ball did not stick")
	sim.primary()
	_check(not b.stuck and b.dir.x > 0.0, "sticky ball was not released")
	sim.drop("life", Vector2(320, 325))
	for i in 20:
		sim.step(1.0 / 60.0, 0.0)
	_check(sim.lives == 6 and sim.capsules.is_empty(), "capsule was not caught")
	# About the configured share of bad capsules, and every kind appears.
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for i in 2000:
		seen[PowerUps.pick(rng, i % 2 == 0)] = true
	_check(seen.size() == 30 and Art.ICONS.size() == 31 and PowerUps.LABELS.size() == 30, "power-up lists differ")


func _saving() -> void:
	var path := "user://test_save.json"
	for file: String in [path, path + ".bak", path + ".tmp"]:
		DirAccess.remove_absolute(file)
	var a := SaveGame.new()
	a.path = path
	_check(not a.load_game() and a.level == 0, "missing save should give a new game")
	a.difficulty = 2
	_check(a.complete_level(0, 500) and a.complete_level(1, 900), "could not save")
	var b := SaveGame.new()
	b.path = path
	_check(b.load_game() and b.level == 2 and b.unlocked == 2 and b.score == 900 and b.difficulty == 2, "save not restored")
	b.complete_level(0, 950)
	_check(b.unlocked == 2 and b.level == 2, "replaying an old level lost unlocked photos or the place")
	b.complete_level(2, 1000)
	b.boards.arcade.add("babcia", 700, 9, 0)
	b.runs.endless = GameRun.create("endless", 1, Tuning.new())
	b.runs.endless.index = 6
	b.player_name = "ALA"
	for i in 5:
		b.complete_run_level(b.runs.endless)
	var d := SaveGame.new()
	d.path = path
	_check(d.load_game() and d.unlocked == 3 and d.level == 3 and d.endless == 5, "endless progress not restored")
	_check(d.runs.keys() == ["endless"] and d.runs.endless.to_data() == b.runs.endless.to_data() and d.player_name == "ALA", "unfinished game not restored")
	_check(d.boards.arcade.entries == b.boards.arcade.entries and d.boards.arcade.entries[0].name == "BABCIA", "leaderboard not restored")
	# A save from before the endless mode: 30 levels and 4 generated ones.
	FileAccess.open(path, FileAccess.WRITE).store_string('{"difficulty":0,"level":34,"unlocked":34,"score":90}')
	_check(d.load_game() and d.unlocked == 30 and d.endless == 4 and d.level == 0, "old endless progress lost")
	# Version 1.2.0 kept the place in the endless mode as a number.
	FileAccess.open(path, FileAccess.WRITE).store_string('{"difficulty":0,"level":3,"unlocked":3,"score":90,"endless":7,"endless_seed":5}')
	_check(d.load_game() and d.endless == 7 and d.runs.endless.index == 7 and d.runs.endless.lives == 5, "the old place in the endless mode is lost")
	for odd: String in ['"x"', '{"arcade":3,"endless":{"index":"a"}}', '{"arcade":[{"score":"x"},7,{"score":5,"levels":1,"difficulty":9,"name":null}]}']:
		FileAccess.open(path, FileAccess.WRITE).store_string('{"difficulty":0,"level":3,"unlocked":3,"score":90,"runs":%s,"boards":%s}' % [odd, odd])
		_check(d.load_game() and d.unlocked == 3 and d.runs.is_empty(), "strange runs or tables break the save: " + odd)
	FileAccess.open(path, FileAccess.WRITE).store_string('{"difficulty":0,"level":0,"unlocked":30,"score":90}')
	d.load_game()
	d.complete_level(29, 100)
	_check(d.level == 0 and d.unlocked == 30, "after the last level")
	d.save_game()
	for broken: String in ["", "{", "[]", "{\"level\": \"x\"}"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		var c := SaveGame.new()
		c.path = path
		_check(c.load_game() and c.unlocked >= 2, "backup not used for %s" % broken)
	for file: String in [path, path + ".bak", path + ".tmp"]:
		DirAccess.remove_absolute(file)
