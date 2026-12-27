class_name PhotoExport
extends RefCounted
## Saves photos to the Pictures folder and sets the wallpaper. Returns Polish messages.
## The functions can be slow, call them from a worker thread.

const FOLDER := "ArkanoidBabcia"


## Copies the original file without ever overwriting another one.
static func save_copy(source: String, pictures: String, place: String = "Obrazy") -> Dictionary:
	var failed := {"ok": false, "text": "Nie udało się zapisać zdjęcia. Spróbuj jeszcze raz."}
	if source.is_empty() or pictures.is_empty():
		return failed
	var folder := pictures.path_join(FOLDER)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return failed
	var name := source.get_file()
	var target := folder.path_join(name)
	var n := 2
	while FileAccess.file_exists(target):
		if FileAccess.get_sha256(target) == FileAccess.get_sha256(source):
			return {"ok": true, "text": "To zdjęcie jest już zapisane w folderze %s." % place}
		target = folder.path_join("%s (%d).%s" % [name.get_basename(), n, name.get_extension()])
		n += 1
	if DirAccess.copy_absolute(source, target) != OK or not FileAccess.file_exists(target):
		return failed
	return {"ok": true, "text": "Zdjęcie zapisane w folderze %s!" % place}


## Saves a permanent copy sized for the screen and hands it to the wallpaper helper.
static func set_wallpaper(image: Image, helper: String, folder: String, extra: PackedStringArray = []) -> Dictionary:
	var failed := {"ok": false, "text": "Nie udało się ustawić tapety. Możesz grać dalej."}
	if not FileAccess.file_exists(helper) or DirAccess.make_dir_recursive_absolute(folder) != OK:
		return failed
	# A new name each time: Windows ignores a changed file with the same name.
	var target := folder.path_join("tapeta_%d.png" % Time.get_ticks_usec())
	while FileAccess.file_exists(target):
		target = folder.path_join("tapeta_%d.png" % (Time.get_ticks_usec() + randi() % 1000))
	if image.save_png(target) != OK:
		return failed
	var arguments := PackedStringArray([target.replace("/", "\\")])
	arguments.append_array(extra)
	if OS.execute(helper, arguments) != 0:
		DirAccess.remove_absolute(target)
		return failed
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("tapeta_") and file != target.get_file():
			DirAccess.remove_absolute(folder.path_join(file))
	return {"ok": true, "text": "Gotowe! Zdjęcie jest teraz tapetą."}
