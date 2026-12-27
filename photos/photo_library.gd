class_name PhotoLibrary
extends RefCounted
## The photo folder: which photo belongs to which level, and loading in the background.

const EFFECTS := 6
const PLACEHOLDER := -1
const THUMBNAIL := Vector2i(480, 270)

var folder := ""
var files: Array[String] = []

var _captions: Dictionary[String, String] = {}
var _placeholder: Image
var _textures: Dictionary[String, ImageTexture] = {}
var _tasks: Dictionary[String, int] = {}
var _results: Dictionary[String, Image] = {}
var _damaged: Dictionary[int, bool] = {}
var _lock := Mutex.new()


func _init(placeholder: Image) -> void:
	_placeholder = placeholder
	_placeholder.convert(Image.FORMAT_RGB8)


func open(p_folder: String) -> void:
	# The numbers mean other photos now.
	finish()
	_results.clear()
	_textures.clear()
	_damaged.clear()
	folder = p_folder
	files = PhotoFiles.list(folder)
	_captions = PhotoFiles.captions(folder)


## Photos repeat when there are fewer than levels. More photos simply continue in later levels.
func photo_for(level_index: int) -> int:
	return PLACEHOLDER if files.is_empty() else level_index % files.size()


## Rotates between levels, and a repeated photo always gets a different effect.
func effect_for(level_index: int) -> int:
	if files.is_empty():
		return level_index % EFFECTS
	return (level_index % files.size() + level_index / files.size()) % EFFECTS


func caption(id: int) -> String:
	return "" if id < 0 else _captions.get(files[id].to_lower(), "")


## The original file, or an empty text for the placeholder and damaged files.
func original(id: int) -> String:
	return "" if id < 0 or _damaged.has(id) else folder.path_join(files[id])


## Starts loading in the background unless it is already loaded or on its way.
func request(id: int, size: Vector2i) -> void:
	var key := _key(id, size)
	if _textures.has(key) or _tasks.has(key):
		return
	_tasks[key] = WorkerThreadPool.add_task(_load.bind(key, id, size), false, "photo")


## The finished picture, or null while it is still loading.
func texture(id: int, size: Vector2i) -> ImageTexture:
	return _textures.get(_key(id, size))


## Call every frame. Turns finished pictures into textures, one per frame. True if any arrived.
func poll() -> bool:
	for key: String in _tasks.keys():
		if WorkerThreadPool.is_task_completed(_tasks[key]):
			WorkerThreadPool.wait_for_task_completion(_tasks[key])
			_tasks.erase(key)
			_lock.lock()
			var image: Image = _results.get(key)
			_results.erase(key)
			_lock.unlock()
			if image == null:
				image = _placeholder
			_textures[key] = ImageTexture.create_from_image(image)
			return true
	return false


## Frees all large pictures except the listed photos. Album thumbnails are small and stay.
func keep_only(ids: Array[int], size: Vector2i) -> void:
	var wanted := ids.map(func(id: int) -> String: return _key(id, size))
	for key: String in _textures.keys():
		if key not in wanted and not key.ends_with(":%dx%d" % [THUMBNAIL.x, THUMBNAIL.y]):
			_textures.erase(key)


func finish() -> void:
	for task: int in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()


## The full photo for saving or the wallpaper. Slow, call it from a worker thread.
func composed(id: int, size: Vector2i) -> Image:
	var photo: Image = null
	if id >= 0:
		photo = PhotoFiles.load_photo(folder.path_join(files[id]))
	return PhotoFiles.compose(photo if photo else _placeholder, size)


func _key(id: int, size: Vector2i) -> String:
	return "%d:%dx%d" % [id, size.x, size.y]


func _load(key: String, id: int, size: Vector2i) -> void:
	var photo: Image = null
	if id >= 0:
		photo = PhotoFiles.load_photo(folder.path_join(files[id]))
	var image := PhotoFiles.compose(photo if photo else _placeholder, size)
	image.generate_mipmaps()
	_lock.lock()
	if id >= 0 and photo == null:
		_damaged[id] = true
	_results[key] = image
	_lock.unlock()
