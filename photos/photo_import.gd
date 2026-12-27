class_name PhotoImport
extends RefCounted
## Copies the photos of a chosen folder into the game's own folder, for systems where the player cannot reach that folder.
## The copies go to a second folder first and take the place of the old ones only when all of them are there.
## The chosen folder is only read.

const NEW := "_nowe"
const OLD := "_stare"
const CHUNK := 1 << 20
## Photos of iPhones and some other phones. The game cannot open them.
const UNREADABLE: Array[String] = ["heic", "heif"]

enum Step { IDLE, COPYING, DONE, NO_PHOTOS, FAILED }

var step := Step.IDLE
## Photos copied, and photos left out because the game cannot open them.
var copied := 0
var left_out := 0

var _files: Array[Dictionary] = []
var _target := ""
var _bytes := 0
var _bytes_done := 0
var _task := -1
var _ok := false
var _cancel := false


## The files of a folder as {"name", "path", "size"}. Understands the address that Android's folder picker returns:
## Godot can read a single file from there, but not list the folder, so that part asks Android itself.
static func list(folder: String) -> Array[Dictionary]:
	var files: Array[Dictionary] = []
	if not folder.begins_with("content://"):
		for name in DirAccess.get_files_at(folder):
			files.append({"name": name, "path": folder.path_join(name), "size": FileAccess.get_size(folder.path_join(name))})
		return files
	if not Engine.has_singleton("AndroidRuntime"):
		return files
	var resolver: Object = Engine.get_singleton("AndroidRuntime").call("getActivity").getContentResolver()
	var contract: Object = JavaClassWrapper.wrap("android.provider.DocumentsContract")
	var tree: Object = JavaClassWrapper.wrap("android.net.Uri").parse(folder)
	var children: Object = contract.buildChildDocumentsUriUsingTree(tree, contract.getTreeDocumentId(tree))
	# Godot needs all six arguments, and texts in place of null.
	var rows: Object = resolver.query(children, PackedStringArray(["document_id", "_display_name", "mime_type", "_size"]), "", PackedStringArray(), "", null)
	if JavaClassWrapper.get_exception() != null or rows == null:
		return files
	while rows.moveToNext():
		if rows.getString(2) != "vnd.android.document/directory":
			files.append({"name": rows.getString(1), "path": contract.buildDocumentUriUsingTree(tree, rows.getString(0)).toString(),
				"size": str(rows.getString(3)).to_int()})
	rows.close()
	return files


## Puts things right after the game was closed in the middle of an import. Call before the folder is read.
static func recover(target: String) -> void:
	if DirAccess.dir_exists_absolute(target + OLD) and not DirAccess.dir_exists_absolute(target):
		DirAccess.rename_absolute(target + OLD, target)
	_remove(target + OLD)
	_remove(target + NEW)


func start(folder: String, target: String) -> void:
	if step == Step.COPYING:
		return
	copied = 0
	left_out = 0
	_bytes = 0
	_bytes_done = 0
	_target = target
	_files.clear()
	for file in list(folder):
		# Only the name itself, never a way out of the folder.
		file.name = str(file.name).get_file()
		var ending: String = file.name.get_extension().to_lower()
		if ending in UNREADABLE:
			left_out += 1
		elif ending in PhotoFiles.EXTENSIONS or file.name.to_lower() == PhotoFiles.CAPTIONS:
			_files.append(file)
			_bytes += file.size
	if not _files.any(func(file: Dictionary) -> bool: return file.name.get_extension().to_lower() in PhotoFiles.EXTENSIONS):
		step = Step.NO_PHOTOS
		return
	step = Step.COPYING
	_ok = false
	_cancel = false
	_task = WorkerThreadPool.add_task(func() -> void: _ok = _copy_all(), false, "photo import")


func progress() -> float:
	return clampf(float(_bytes_done) / maxf(_bytes, 1.0), 0.0, 1.0)


## Call every frame. True once, when the copying has ended. The new photos are not in place before accept().
func poll() -> bool:
	if _task == -1 or not WorkerThreadPool.is_task_completed(_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	step = Step.DONE if _ok else Step.FAILED
	if not _ok:
		_remove(_target + NEW)
	return true


## Swaps the folders. Nothing may be reading the old photos now.
func accept() -> void:
	if step != Step.DONE:
		return
	_remove(_target + OLD)
	var had := DirAccess.dir_exists_absolute(_target)
	if had and DirAccess.rename_absolute(_target, _target + OLD) != OK:
		step = Step.FAILED
	elif DirAccess.rename_absolute(_target + NEW, _target) != OK:
		step = Step.FAILED
		if had:
			DirAccess.rename_absolute(_target + OLD, _target)
	_remove(_target + (OLD if step == Step.DONE else NEW))


## Stops the copying, for the end of the game.
func cancel() -> void:
	_cancel = true
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		step = Step.IDLE
		_remove(_target + NEW)


## On a worker thread. One missing file ends it: better the old photos than half of the new ones.
func _copy_all() -> bool:
	_remove(_target + NEW)
	if DirAccess.make_dir_recursive_absolute(_target + NEW) != OK:
		return false
	for file in _files:
		var from := FileAccess.open(file.path, FileAccess.READ)
		var to := FileAccess.open((_target + NEW).path_join(file.name), FileAccess.WRITE)
		if from == null or to == null:
			return false
		var size := from.get_length()
		while from.get_position() < size:
			var part := from.get_buffer(mini(CHUNK, size - from.get_position()))
			if _cancel or part.is_empty() or not to.store_buffer(part):
				return false
			_bytes_done += part.size()
		to.close()
		# A full disk may show only now.
		if FileAccess.get_size((_target + NEW).path_join(file.name)) != size:
			return false
		if file.name.to_lower() != PhotoFiles.CAPTIONS:
			copied += 1
	return true


## Only for the two helper folders, which hold nothing but copies made here.
static func _remove(folder: String) -> void:
	if not (folder.ends_with(NEW) or folder.ends_with(OLD)) or not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
