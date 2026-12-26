class_name GameRun
extends RefCounted
## One attempt in the arcade or endless mode. Lives and points carry over from level to level, and losing the last life
## ends it. It is saved after every level and every lost life, so closing the game never ends an attempt.

const ARCADE := "arcade"
const ENDLESS := "endless"
const MODES: Array[String] = [ARCADE, ENDLESS]
const MAX_LIVES := 9

var mode := ARCADE
## Levels completed so far, which is also the index of the level to play.
var index := 0
var score := 0
var lives := 1
var difficulty := 0
## Makes the levels of every endless attempt different.
var level_seed := 0


static func create(p_mode: String, p_difficulty: int, tuning: Tuning) -> GameRun:
	var run := GameRun.new()
	run.mode = p_mode
	run.difficulty = p_difficulty
	run.lives = tuning.lives(p_difficulty)
	run.level_seed = randi()
	return run


func is_endless() -> bool:
	return mode == ENDLESS


## Index for the level files and the generator.
func level_index() -> int:
	return Generator.FIRST + index if is_endless() else index


## Prepares a level that has just been started.
func apply(sim: GameSim) -> void:
	sim.lives = lives
	sim.points_factor = sim.tuning.run_points(difficulty)
	if is_endless():
		sim.heat = sim.tuning.endless_heat(index)
		sim.points_factor *= 1.0 + index * sim.tuning.endless_points_growth


## A lost life counts at once. Points and lives won in a level count when it is completed.
func life_lost(sim: GameSim) -> void:
	lives = clampi(mini(lives, sim.lives), 1, MAX_LIVES)


func level_won(sim: GameSim) -> void:
	score = sim.score
	index += 1
	# A completed level gives lives back, but never more than at the start. Lives from capsules may go above that.
	lives = clampi(maxi(sim.lives, mini(sim.lives + sim.tuning.run_lives_back, sim.tuning.lives(difficulty))), 1, MAX_LIVES)


func is_complete() -> bool:
	return not is_endless() and index >= Generator.FIRST


func to_data() -> Dictionary:
	return {"index": index, "score": score, "lives": lives, "difficulty": difficulty, "seed": level_seed}


## Null if the saved values make no sense.
static func from_data(p_mode: String, data: Variant) -> GameRun:
	if not data is Dictionary:
		return null
	for key: String in ["index", "score", "lives", "difficulty", "seed"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var run := GameRun.new()
	run.mode = p_mode
	run.index = maxi(int(data.index), 0)
	run.score = maxi(int(data.score), 0)
	run.lives = clampi(int(data.lives), 1, MAX_LIVES)
	run.difficulty = clampi(int(data.difficulty), 0, 2)
	run.level_seed = int(data.seed)
	return null if run.is_complete() else run
