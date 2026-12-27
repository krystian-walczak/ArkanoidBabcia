extends SceneTree
## Plays handmade or generated levels like three kinds of people, with power-ups, lives and all help on.
## Run parts in parallel:
## godot --headless --path . --script res://tests/players.gd -- noob <first index> <count> [games] [difficulty 0-2]
## Whole games of the arcade or endless mode: -- noob arcade <first game> <games> [difficulty]
## One line for each level: win share, seconds for a won game, lives lost, capsules caught, share of the time with a
## good effect, share with several balls, longest wait between two hits, hits by the ball for each brick.

const LIMIT := 1500.0
const DT := 1.0 / 60.0
## react: seconds until a new direction of the ball is noticed. error: how far off the paddle stands, in pixels. blunder: chance
## to misjudge a ball badly. speed: pixels a second. aim: how often the bounce is aimed. greed: chance to go for a capsule.
## Calibrated on the version that the family found "too easy": beginners won most levels there, the others nearly all.
const PEOPLE: Dictionary[String, Dictionary] = {
	"noob": {"difficulty": 0, "react": 0.4, "error": 13.0, "blunder": 0.03, "speed": 340.0, "aim": 0.0, "greed": 0.5, "wary": 0.2},
	"medium": {"difficulty": 1, "react": 0.25, "error": 8.0, "blunder": 0.012, "speed": 600.0, "aim": 0.35, "greed": 0.8, "wary": 0.7},
	"pro": {"difficulty": 2, "react": 0.15, "error": 4.0, "blunder": 0.004, "speed": 900.0, "aim": 0.8, "greed": 0.95, "wary": 0.95}}

var _who: Dictionary
var _ball: GameSim.Ball = null
var _was_down := false
var _wait := 0.0
var _offset := 0.0
var _wanted: Dictionary = {}
var _fire := 0.0
var _sim: GameSim


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_who = PEOPLE[args[0]]
	if args[1] in GameRun.MODES:
		_runs(args)
		quit()
		return
	var games := int(args[3]) if args.size() > 3 else 8
	var difficulty: int = int(args[4]) if args.size() > 4 else _who.difficulty
	for index in range(int(args[1]), int(args[1]) + int(args[2])):
		var sum := {"won": 0, "time": 0.0, "lost": 0, "caught": 0, "good": 0.0, "many": 0.0, "all": 0.0, "wait": 0.0, "bounces": 0, "bricks": 0}
		for game in games:
			seed(hash([index, game, args[0]]))
			_play(index, game, difficulty, sum)
		print("%-6s %3d  won %3d%%  %4d s  lives lost %.1f  caught %4.1f  good %2d%%  multi %2d%%  wait %2d s  bricks %d" % [args[0], index + 1, sum.won * 100 / games,
			sum.time / maxf(sum.won, 1), float(sum.lost) / games, float(sum.caught) / games, sum.good * 100 / sum.all, sum.many * 100 / sum.all, sum.wait, sum.bricks])
	quit()


## How far whole games get.
func _runs(args: PackedStringArray) -> void:
	var difficulty: int = int(args[4]) if args.size() > 4 else _who.difficulty
	var t := Tuning.new()
	for game in range(int(args[2]), int(args[2]) + int(args[3])):
		seed(hash([args[1], game, args[0]]))
		var run := GameRun.create(args[1], difficulty, t)
		var sum := {"won": 0, "time": 0.0, "lost": 0, "caught": 0, "good": 0.0, "many": 0.0, "all": 0.0, "wait": 0.0, "bounces": 0, "bricks": 0}
		while not run.is_complete() and run.index < 60:
			var won: int = sum.won
			_play(run.level_index(), hash([game, run.index]), difficulty, sum, run)
			if sum.won == won:
				break
			run.level_won(_sim)
		print("%-6s %-7s game %2d  levels %2d  points %6d  %3d min" % [args[0], args[1], game, run.index, _sim.score, sum.all / 60.0])


func _play(index: int, game: int, difficulty: int, sum: Dictionary, run: GameRun = null) -> void:
	var t := Tuning.new()
	var level := Generator.make(index, t, absi(hash([run.level_seed, index])) if run else -1) if index >= 30 else Level.load_file("res://data/levels/%02d.txt" % (index + 1))
	var sim := GameSim.new()
	sim.start(level, t, difficulty, hash([index, game]), run.score if run else 0, index - Generator.FIRST if index >= Generator.FIRST else index)
	if run:
		run.apply(sim)
	elif index >= Generator.FIRST:
		sim.heat = t.endless_heat(index - Generator.FIRST)
	_sim = sim
	sum.bricks = sim.total_bricks
	var time := 0.0
	var quiet := 0.0
	_ball = null
	_wanted = {}
	var serve := 0.0
	while not sim.finished and time < LIMIT:
		serve = serve + DT if sim.has_stuck_ball() else 0.0
		if serve > 0.8:
			sim.primary()
			serve = 0.0
		_fire += DT
		if sim.effects.has("laser") and _fire > 0.4:
			_fire = 0.0
			sim.primary()
		sim.step(DT, _move(sim))
		time += DT
		quiet += DT
		sum.good += DT if sim.effects.keys().any(func(id: String) -> bool: return PowerUps.GOOD.has(id)) or sim.paddle_steps > 0 else 0.0
		sum.many += DT if sim.balls.size() > 1 else 0.0
		for e in sim.events:
			match e.type:
				GameSim.Ev.BRICK, GameSim.Ev.CRACK:
					sum.wait = maxf(sum.wait, quiet)
					quiet = 0.0
				GameSim.Ev.CAUGHT:
					sum.caught += 1
				GameSim.Ev.BALL_LOST:
					sum.lost += 1
		sim.events.clear()
	sum.all += time
	if sim.finished and sim.left == 0:
		sum.won += 1
		sum.time += time


func _move(sim: GameSim) -> float:
	var ball: GameSim.Ball = null
	for b in sim.balls:
		if not b.stuck and b.dir.y > 0.0 and (ball == null or b.pos.y > ball.pos.y):
			ball = b
	var goal := sim.paddle_x
	var due := INF
	if ball != null:
		var r := sim.ball_radius()
		due = (GameSim.PADDLE_Y - r - ball.pos.y) / (ball.dir.y * sim.ball_speed(ball))
		if ball != _ball or not _was_down:
			_ball = ball
			_wait = _who.react * randf_range(0.6, 1.4)
			_offset = randfn(0.0, _who.error)
			if randf() < _who.blunder:
				_offset += (1.0 if randf() < 0.5 else -1.0) * randf_range(40.0, 90.0)
			elif randf() < _who.aim:
				_offset += _aim(sim, ball)
		_was_down = true
		_wait -= DT
		if _wait <= 0.0:
			var landing := Bot._fold(ball.pos.x + ball.dir.x / ball.dir.y * (GameSim.PADDLE_Y - r - ball.pos.y), sim.wall_left + r, sim.wall_right - r)
			goal = landing - _offset
	else:
		_was_down = false
	# Goes for a capsule if there is time to be back for the ball.
	for c in sim.capsules:
		if not _wanted.has(c):
			_wanted[c] = randf() < _who.greed and (PowerUps.GOOD.has(c.id) or randf() > _who.wary)
		var arrives := (GameSim.PADDLE_Y - c.pos.y) / sim.tuning.capsule_speed
		if _wanted[c] and arrives > 0.0 and arrives < 1.8 and due > absf(goal - c.pos.x) / float(_who.speed) + 0.25:
			goal = c.pos.x
			break
	var limit: float = _who.speed * DT
	var delta := clampf(goal - sim.paddle_x - sim.pending_slide, -limit, limit)
	# Beginners need a while to cope with reversed controls.
	if sim.effects.has("reversed"):
		return -delta if randf() < 0.9 else delta
	return delta


func _aim(sim: GameSim, ball: GameSim.Ball) -> float:
	var cells := sim.destructible_cells()
	if cells.is_empty():
		return 0.0
	var cell: Vector2i = cells.pick_random()
	var target := GameSim.block_rect(cell, sim.bricks[cell]).get_center()
	var angle := rad_to_deg(atan2(target.x - ball.pos.x, GameSim.PADDLE_Y - target.y))
	return clampf(angle / sim.tuning.max_bounce_angle, -0.75, 0.75) * sim.paddle_reach()
