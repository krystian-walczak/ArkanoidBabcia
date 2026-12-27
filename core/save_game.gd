class_name SaveGame
extends RefCounted
## Progress on disk. Written to a temporary file first, and the previous save is kept as a
## backup, so a power cut can never destroy the progress.

const MAX_VOLUME := 5
## "auto" picks simple graphics on computers that draw slowly.
const GRAPHICS: Array[String] = ["auto", "full", "simple"]

var path := "user://save.json"
var difficulty := 0
## Index of the handmade level to play next.
var level := 0
## How many handmade levels have been completed. The one after them is open too.
var unlocked := 0
## How many endless boards have been completed in all attempts together. Each one shows another photo.
var endless := 0
## Unfinished attempts and the best results by mode, see GameRun.MODES.
var runs: Dictionary[String, GameRun] = {}
var boards: Dictionary[String, Leaderboard] = {GameRun.ARCADE: Leaderboard.new(), GameRun.ENDLESS: Leaderboard.new()}
## The name typed last.
var player_name := ""
var score := 0
## Settings. Older saves without them get these defaults.
var volume := MAX_VOLUME
var vsync := true
var fullscreen := true
var voice := true
var graphics := GRAPHICS[0]
## For controllers that report A and B the other way round.
var swap_ab := false
## Block materials the player has already been shown.
var known: Array[String] = []


func load_game() -> bool:
	return _read(path) or _read(path + ".bak")


func save_game() -> bool:
	var saved_runs := {}
	var saved_boards := {}
	for mode in GameRun.MODES:
		if runs.has(mode):
			saved_runs[mode] = runs[mode].to_data()
		saved_boards[mode] = boards[mode].entries
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": 1, "difficulty": difficulty, "level": level,
		"unlocked": unlocked, "endless": endless, "runs": saved_runs, "boards": saved_boards, "player_name": player_name, "score": score, "volume": volume, "vsync": vsync, "fullscreen": fullscreen, "voice": voice, "graphics": graphics, "swap_ab": swap_ab, "known": known}, "\t"))
	file.close()
	if file.get_error() != OK:
		return false
	# Keep the old save only if it is readable, never replace a good backup with a broken file.
	if _parse(path) is Dictionary:
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


## Of the 30 handmade levels, one by one.
func complete_level(index: int, total_score: int) -> bool:
	unlocked = maxi(unlocked, index + 1)
	# Playing an old level again does not lose the place. After the last one it starts over.
	level = unlocked if unlocked < Generator.FIRST else (index + 1) % Generator.FIRST
	score = total_score
	return save_game()


## Of an attempt in the arcade or endless mode.
func complete_run_level(run: GameRun) -> bool:
	if run.is_endless():
		endless += 1
	return save_game()


func arcade_open() -> bool:
	return unlocked >= Generator.FIRST


## Ends the attempt and puts it into the table under the last name. Returns the place, or -1.
func finish_run(run: GameRun) -> int:
	runs.erase(run.mode)
	var place := boards[run.mode].add(player_name, run.score, run.index, run.difficulty)
	save_game()
	return place


func rename(mode: String, place: int, text: String) -> void:
	player_name = Leaderboard.clean_name(text)
	boards[mode].entries[place].name = player_name
	save_game()


func _parse(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return null
	for key: String in ["difficulty", "level", "unlocked", "score"]:
		var value: Variant = (json.data as Dictionary).get(key)
		if not (value is float or value is int):
			return null
	return json.data


## On unless the file clearly says off.
func _flag(value: Variant) -> bool:
	return value if value is bool else true


func _read(file: String) -> bool:
	var data: Variant = _parse(file)
	if data == null:
		return false
	difficulty = clampi(int(data.difficulty), 0, 2)
	unlocked = maxi(int(data.unlocked), 0)
	# Older saves counted endless levels as levels after the last handmade one.
	var more: Variant = data.get("endless")
	endless = maxi(int(more), 0) if more is float or more is int else maxi(unlocked - Generator.FIRST, 0)
	runs.clear()
	var old_runs: Variant = data.get("runs")
	var old_boards: Variant = data.get("boards")
	for mode in GameRun.MODES:
		var run := GameRun.from_data(mode, old_runs.get(mode)) if old_runs is Dictionary else null
		if run:
			runs[mode] = run
		elif mode == GameRun.ENDLESS and not data.has("runs") and endless > 0:
			# Up to version 1.2.0 the endless mode was one long game. Its place becomes an unfinished attempt.
			runs[mode] = GameRun.create(mode, difficulty, Tuning.new())
			runs[mode].index = endless
		boards[mode] = Leaderboard.from_data(old_boards.get(mode) if old_boards is Dictionary else null)
	var last_name: Variant = data.get("player_name")
	player_name = Leaderboard.clean_name(last_name) if last_name is String and last_name != "" else ""
	unlocked = mini(unlocked, Generator.FIRST)
	level = unlocked if unlocked < Generator.FIRST else clampi(int(data.level), 0, Generator.FIRST) % Generator.FIRST
	score = maxi(int(data.score), 0)
	var loud: Variant = data.get("volume")
	volume = clampi(int(loud), 0, MAX_VOLUME) if loud is float or loud is int else MAX_VOLUME
	vsync = _flag(data.get("vsync"))
	fullscreen = _flag(data.get("fullscreen"))
	voice = _flag(data.get("voice"))
	var look: Variant = data.get("graphics")
	graphics = look if look is String and look in GRAPHICS else GRAPHICS[0]
	var swap: Variant = data.get("swap_ab")
	swap_ab = swap is bool and swap
	known.clear()
	var blocks: Variant = data.get("known")
	if blocks is Array:
		for id: Variant in blocks:
			if id is String and Materials.TABLE.has(id) and id not in known:
				known.append(id)
	return true
