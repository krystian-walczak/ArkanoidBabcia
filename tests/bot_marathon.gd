extends SceneTree
## The bot plays many generated levels without power-ups or help. Slow: run parts in parallel.
## Run: godot --headless --path . --script res://tests/bot_marathon.gd -- <first index> <count> [shrink] [random]
## With "random" other seeds are used, as in the endless mode. With "shrink" the arena may shrink. An index below 30 is a handmade level.
## Prints one line for each level: number, seconds, seconds with the ball alone.

const LIMIT := 1800.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]))
	for index in range(int(args[0]), int(args[0]) + int(args[1])):
		var t := Tuning.new()
		t.drop_chance = 0.0
		t.help_when_left = 0
		if "shrink" not in args:
			t.shrink_steps = 0
		var level := Generator.make(index, t, absi(hash([randi(), index])) if "random" in args else -1) if index >= 30 else Level.load_file("res://data/levels/%02d.txt" % (index + 1))
		var sim := GameSim.new()
		sim.start(level, t, 0, 5, 0, index)
		sim.god_mode = true
		var bot := Bot.new()
		var time := 0.0
		while not sim.finished and time < LIMIT:
			if sim.has_stuck_ball():
				sim.primary()
			sim.step(1.0 / 60.0, bot.paddle_delta(sim, 1.0 / 60.0))
			time += 1.0 / 60.0
			sim.events.clear()
		print("%s %d %d %s" % ["DONE" if sim.finished else "STUCK", index + 1, time, level.title])
	quit()
