class_name SaveGame
extends RefCounted
## Progress on disk. Written to a temporary file first, and the previous save is kept as a
## backup, so a power cut can never destroy the progress.

const MAX_VOLUME := 5

var path := "user://save.json"
var difficulty := 0
## Index of the level to play next.
var level := 0
## How many levels have been completed, which is also the number of unlocked photos.
var unlocked := 0
var score := 0
## Settings. Older saves without them get these defaults.
var volume := MAX_VOLUME
var vsync := true
var fullscreen := true
var voice := true
## Block materials the player has already been shown.
var known: Array[String] = []


func load_game() -> bool:
	return _read(path) or _read(path + ".bak")


func save_game() -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": 1, "difficulty": difficulty, "level": level,
		"unlocked": unlocked, "score": score, "volume": volume, "vsync": vsync, "fullscreen": fullscreen, "voice": voice, "known": known}, "\t"))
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


## On unless the file clearly says off.
func _flag(value: Variant) -> bool:
	return value if value is bool else true


func _read(file: String) -> bool:
	var data: Variant = _parse(file)
	if data == null:
		return false
	difficulty = clampi(int(data.difficulty), 0, 2)
	level = maxi(int(data.level), 0)
	unlocked = maxi(int(data.unlocked), 0)
	score = maxi(int(data.score), 0)
	var loud: Variant = data.get("volume")
	volume = clampi(int(loud), 0, MAX_VOLUME) if loud is float or loud is int else MAX_VOLUME
	vsync = _flag(data.get("vsync"))
	fullscreen = _flag(data.get("fullscreen"))
	voice = _flag(data.get("voice"))
	known.clear()
	var blocks: Variant = data.get("known")
	if blocks is Array:
		for id: Variant in blocks:
			if id is String and Materials.TABLE.has(id) and id not in known:
				known.append(id)
	return true
