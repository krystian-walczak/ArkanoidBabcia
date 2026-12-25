class_name SaveGame
extends RefCounted
## Progress on disk. Written to a temporary file first, and the previous save is kept as a
## backup, so a power cut can never destroy the progress.

var path := "user://save.json"
var difficulty := 0
## Index of the level to play next.
var level := 0
## How many levels have been completed, which is also the number of unlocked photos.
var unlocked := 0
var score := 0


func load_game() -> bool:
	return _read(path) or _read(path + ".bak")


func save_game() -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": 1, "difficulty": difficulty, "level": level,
		"unlocked": unlocked, "score": score}, "\t"))
	file.close()
	if file.get_error() != OK:
		return false
	# Keep the old save only if it is readable, never replace a good backup with a broken file.
	if _parse(path) is Dictionary:
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


func complete_level(index: int, total_score: int) -> bool:
	unlocked = maxi(unlocked, index + 1)
	level = index + 1
	score = total_score
	return save_game()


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


func _read(file: String) -> bool:
	var data: Variant = _parse(file)
	if data == null:
		return false
	difficulty = clampi(int(data.difficulty), 0, 2)
	level = maxi(int(data.level), 0)
	unlocked = maxi(int(data.unlocked), 0)
	score = maxi(int(data.score), 0)
	return true
