extends SceneTree
## Photo loading, captions, saving, the wallpaper helper (check only) and the Album in the real scene.
## Needs tapeta.exe, so run tools/build_release.ps1 once before.
## Run: godot --headless --path . --script res://tests/photo_test.gd
## It prints loader errors for the deliberately damaged files.

const Maker := preload("res://tools/make_dev_photos.gd")

var _failures := 0
var _checks := 0
var _dir := ProjectSettings.globalize_path("user://photo_test")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_wipe(_dir)
	Maker.make(_dir.path_join("in"))
	_orientations()
	_broken_files()
	_captions()
	_composing()
	_mapping()
	_saving()
	await _scene()
	await _empty_folder()
	_wipe(_dir)
	print("%d checks, %d failed" % [_checks, _failures])
	print("PHOTO TEST PASSED" if _failures == 0 else "PHOTO TEST FAILED")
	quit(mini(_failures, 1))


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("  FAIL: ", what)


## Only ever deletes the folder of this test.
func _wipe(folder: String) -> void:
	if not folder.contains("photo_test") or not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		_wipe(folder.path_join(sub))
	DirAccess.remove_absolute(folder)


func _bytes(name: String, bytes: PackedByteArray) -> String:
	var path := _dir.path_join(name)
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
	return path


## Builds the stored pixels from the EXIF definition: where row 0 and column 0 are seen.
func _orientations() -> void:
	var w := 64
	var h := 32
	var colors: Array[Color] = [Color.RED, Color.GREEN, Color.BLUE, Color.WHITE]
	for value in range(1, 9):
		var turned := value >= 5
		var stored := Image.create_empty(h if turned else w, w if turned else h, false, Image.FORMAT_RGB8)
		for row in stored.get_height():
			for col in stored.get_width():
				var x := 0
				var y := 0
				if turned:
					x = row if value in [5, 8] else w - 1 - row
					y = col if value in [5, 6] else h - 1 - col
				else:
					x = col if value in [1, 4] else w - 1 - col
					y = row if value in [1, 2] else h - 1 - row
				stored.set_pixel(col, row, colors[int(x >= w / 2) + 2 * int(y >= h / 2)])
		for big: bool in [true, false]:
			var image := PhotoFiles.load_photo(_bytes("o.jpg", Maker.with_exif(stored.save_jpg_to_buffer(1.0), value, big)))
			var ok := image != null and image.get_size() == Vector2i(w, h)
			if ok:
				for i in 4:
					var seen := image.get_pixel(12 + (i % 2) * 40, 8 + (i / 2) * 16)
					ok = ok and Vector3(seen.r - colors[i].r, seen.g - colors[i].g, seen.b - colors[i].b).length() < 0.3
			_check(ok, "orientation %d, big endian %s" % [value, big])
	var t := Maker.tiff(6)
	var png := PackedByteArray([0, 0, 0, t.size()]) + "eXIf".to_ascii_buffer() + t + PackedByteArray([0, 0, 0, 0])
	var webp := "EXIF".to_ascii_buffer() + PackedByteArray([t.size(), 0, 0, 0]) + t
	_check(PhotoFiles.orientation(PhotoFiles._chunk(png, 0, "eXIf", true)) == 6, "PNG orientation")
	_check(PhotoFiles.orientation(PhotoFiles._chunk(webp, 0, "EXIF", false)) == 6, "WEBP orientation")


func _broken_files() -> void:
	var good := FileAccess.get_file_as_bytes(_dir.path_join("in/10.jpg"))
	_check(PhotoFiles.load_photo(_dir.path_join("in/none.jpg")) == null, "missing file")
	_check(PhotoFiles.load_photo(_dir.path_join("in/06 zepsute.jpg")) == null, "text file named jpg")
	_check(PhotoFiles.load_photo(_bytes("b.jpg", PackedByteArray())) == null, "empty file")
	_check(PhotoFiles.load_photo(_bytes("b.jpg", good.slice(0, 200))) == null, "header only")
	# Half a photo may load partly or not at all. It must only not crash.
	PhotoFiles.load_photo(_bytes("b.jpg", good.slice(0, good.size() / 2)))
	PhotoFiles.load_photo(_bytes("b.png", FileAccess.get_file_as_bytes(_dir.path_join("in/03.png")).slice(0, 5000)))
	seed(3)
	var small := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
	var tagged := Maker.with_exif(small.save_jpg_to_buffer(0.8), 6)
	for i in 300:
		var bytes := tagged.duplicate()
		for k in 6:
			bytes[randi_range(2, 60)] = randi() % 256
		PhotoFiles.orientation(PhotoFiles._jpeg_exif(bytes))
	_check(true, "random damage in the EXIF block")
	for name: String in ["01.jpg", "02 Żółw i gęś.jpg", "03.png", "04 panorama.webp", "05.JPEG", "07 naprawde png.jpg"]:
		_check(PhotoFiles.load_photo(_dir.path_join("in").path_join(name)) != null, "loads " + name)


func _captions() -> void:
	var text := "01.jpg = Wakacje: morze\r\nŻółw.JPG: Zażółć gęślą jaźń\r\n\r\nbez znaku\r\n= pusty\r\n"
	var cp := PackedByteArray()
	for i in text.length():
		var found: Variant = PhotoFiles.CP1250.find_key(text[i])
		cp.append(found if found != null else text.unicode_at(i))
	var kinds := {"utf8": text.to_utf8_buffer(), "bom": PackedByteArray([0xEF, 0xBB, 0xBF]) + text.to_utf8_buffer(),
		"utf16": PackedByteArray([0xFF, 0xFE]) + text.to_utf16_buffer(), "cp1250": cp}
	for kind: String in kinds:
		_bytes(PhotoFiles.CAPTIONS, kinds[kind])
		var c := PhotoFiles.captions(_dir)
		_check(c.size() == 2 and c.get("01.jpg") == "Wakacje: morze" and c.get("żółw.jpg") == "Zażółć gęślą jaźń",
			"captions in %s: %s" % [kind, c])
	_check(PhotoFiles.captions(_dir.path_join("nothing")).is_empty(), "no caption file")


func _composing() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(480, 270), Vector2i(1920, 1200)]:
		for shape: Vector2i in [Vector2i(600, 800), Vector2i(3000, 300), Vector2i(1, 1), Vector2i(1, 3000), Vector2i(1920, 1080), Vector2i(48, 36)]:
			var photo := Image.create_empty(shape.x, shape.y, false, Image.FORMAT_RGB8)
			photo.fill(Color.WHITE)
			var out := PhotoFiles.compose(photo, size)
			_check(out.get_size() == size, "%s on %s" % [shape, size])
			# The whole photo is there: its bright area has the shape of the photo.
			var scale := minf(float(size.x) / shape.x, float(size.y) / shape.y)
			var edge := size / 2 - Vector2i(Vector2(shape) * scale * 0.5) + Vector2i(2, 2)
			if shape.x * scale > 6 and shape.y * scale > 6:
				_check(out.get_pixelv(edge).r > 0.95 and out.get_pixelv(size - edge - Vector2i.ONE).r > 0.95, "%s is not cropped on %s" % [shape, size])


func _mapping() -> void:
	var library := PhotoLibrary.new(Image.create_empty(16, 9, false, Image.FORMAT_RGB8))
	library.open(_dir.path_join("in"))
	_check(library.files.size() == 8 and library.files[7] == "10.jpg", "8 photos, 10 sorted after 07: %s" % [library.files])
	_check(library.photo_for(0) == 0 and library.photo_for(8) == 0 and library.photo_for(7) == 7, "photos repeat")
	for count in range(1, 13):
		library.files.resize(count)
		var used := {}
		var fresh := true
		for level in count * PhotoLibrary.EFFECTS:
			var key := "%d-%d" % [library.photo_for(level), library.effect_for(level)]
			fresh = fresh and not used.has(key)
			used[key] = true
		_check(fresh, "%d photos: a repeated photo gets a new effect" % count)
	library.open(_dir.path_join("nothing"))
	_check(library.photo_for(5) == PhotoLibrary.PLACEHOLDER and library.original(-1) == "", "missing folder uses the placeholder")


func _saving() -> void:
	var out := _dir.path_join("Obrazy")
	var source := _dir.path_join("in/02 Żółw i gęś.jpg")
	_check(PhotoExport.save_copy(source, out).ok, "saves a copy")
	var saved := out.path_join("ArkanoidBabcia/02 Żółw i gęś.jpg")
	_check(FileAccess.get_sha256(saved) == FileAccess.get_sha256(source), "the copy is identical")
	PhotoExport.save_copy(source, out)
	_check(DirAccess.get_files_at(saved.get_base_dir()).size() == 1, "saving twice keeps one copy")
	FileAccess.open(saved, FileAccess.WRITE).store_string("inny plik")
	_check(PhotoExport.save_copy(source, out).ok and FileAccess.get_file_as_string(saved) == "inny plik"
		and DirAccess.get_files_at(saved.get_base_dir()).size() == 2, "never overwrites another file")
	_check(not PhotoExport.save_copy(source, source).ok, "impossible folder gives a friendly failure")
	_check(not PhotoExport.save_copy(_dir.path_join("in/none.jpg"), out).ok, "missing original gives a friendly failure")

	var helper := ProjectSettings.globalize_path("res://release/ArkanoidBabcia/tapeta.exe")
	var folder := _dir.path_join("tapeta ąę")
	var image := Image.create_empty(320, 180, false, Image.FORMAT_RGB8)
	for i in 2:
		_check(PhotoExport.set_wallpaper(image, helper, folder, ["--check"]).ok, "wallpaper helper accepts the picture")
	_check(DirAccess.get_files_at(folder).size() == 1, "old wallpaper copies are removed")
	_check(not PhotoExport.set_wallpaper(image, helper + "x", folder, ["--check"]).ok, "missing helper gives a friendly failure")
	_check(OS.execute(helper, [_dir.path_join("in/06 zepsute.jpg").replace("/", "\\"), "--check"]) != 0, "helper refuses a damaged picture")


func _open(folder: String) -> Node:
	var main: Node = load("res://game/main.tscn").instantiate()
	main.pause_on_focus_loss = false
	main.show_intros = false
	main.save.path = _dir.path_join("save.json")
	main.photo_folder = folder
	main.pictures_folder = _dir.path_join("scene")
	main.wallpaper_arguments = PackedStringArray(["--check"])
	root.add_child(main)
	return main


func _until(condition: Callable) -> bool:
	for i in 1200:
		if condition.call():
			return true
		await create_timer(0.01).timeout
	return false


func _scene() -> void:
	var main := _open(_dir.path_join("in"))
	_check(await _until(func() -> bool: return main._photo_ready), "the first photo arrives")
	main._on_chosen("album")
	_check(main._album_ids().is_empty(), "the Album starts empty")
	main._on_chosen("menu")
	for level in 10:
		main._on_chosen("continue")
		main._on_gm_command("win")
		main._set_state(5)
		_check(await _until(func() -> bool: return main._photo_ready), "photo of level %d" % (level + 1))
		if level == 5:
			_check(main.library.original(main._photo_id) == "", "a damaged photo cannot be saved")
	main._on_chosen("save_photo")
	_check(await _until(func() -> bool: return main._saving == -1) and main._saving_result.ok, "saves from the reward screen")
	main._on_chosen("wallpaper")
	_check(await _until(func() -> bool: return main._saving == -1) and main._saving_result.ok, "wallpaper from the reward screen")
	_check(main._album_ids().size() == 8, "the Album shows every photo once")
	main._on_chosen("menu")
	main._on_chosen("album")
	main._on_chosen("album_forward")
	_check(main._album_page == 1, "second Album page")
	main._on_photo_chosen(1)
	_check(main._photo_id == 7 and await _until(func() -> bool: return main._photo_ready), "opens a photo from the Album")
	main._on_chosen("album")
	main._on_chosen("album_back")
	_check(main._album_page == 0, "back to the first page")
	main._on_chosen("save_photo")
	main.queue_free()
	await process_frame


func _empty_folder() -> void:
	var main := _open(_dir.path_join("nothing"))
	_check(await _until(func() -> bool: return main._photo_ready), "placeholder without a photo folder")
	main._on_chosen("album")
	main._on_photo_chosen(0)
	_check(main._photo_id == -1, "the placeholder opens in the Album")
	main.queue_free()
	await process_frame
