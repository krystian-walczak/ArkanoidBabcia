extends SceneTree
## Fills dev_photos/ with generated test photos of every awkward kind. No real photos involved.
## Run: godot --headless --path . --script res://tools/make_dev_photos.gd [-- <folder>]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	make(args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://dev_photos"))
	print("photos written")
	quit()


static func make(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var base := (load("res://assets/placeholder.png") as Texture2D).get_image()
	base.convert(Image.FORMAT_RGB8)
	# 12 megapixels, 4:3.
	var big := base.get_region(Rect2i(240, 0, 1440, 1080))
	big.resize(4000, 3000)
	_write(folder, "01.jpg", big.save_jpg_to_buffer(0.9))
	# Portrait, stored sideways like phones do (orientation 6).
	var tall := base.get_region(Rect2i(780, 200, 640, 853))
	tall.resize(1500, 2000)
	tall.rotate_90(COUNTERCLOCKWISE)
	_write(folder, "02 Żółw i gęś.jpg", with_exif(tall.save_jpg_to_buffer(0.9), 6))
	var see_through := base.duplicate() as Image
	see_through.convert(Image.FORMAT_RGBA8)
	see_through.fill_rect(Rect2i(0, 0, 500, 300), Color(1, 0, 0, 0))
	_write(folder, "03.png", see_through.save_png_to_buffer())
	var wide := base.get_region(Rect2i(0, 400, 1920, 480))
	_write(folder, "04 panorama.webp", wide.save_webp_to_buffer(true, 0.9))
	var tiny := base.duplicate() as Image
	tiny.resize(48, 36)
	_write(folder, "05.JPEG", tiny.save_jpg_to_buffer(0.9))
	_write(folder, "06 zepsute.jpg", "to nie jest zdjecie, tylko tekst".to_utf8_buffer())
	_write(folder, "07 naprawde png.jpg", base.save_png_to_buffer())
	_write(folder, "10.jpg", base.save_jpg_to_buffer(0.8))
	_write(folder, "podpisy.txt", ("01.jpg = Wakacje nad morzem, lato 1998\r\n02 Żółw i gęś.jpg = Zażółć gęślą jaźń\r\n"
		+ "03.png = Bardzo długi podpis o tym, jak cała rodzina pojechała razem nad jezioro i Babcia złowiła największą rybę\r\n").to_utf8_buffer())


static func _write(folder: String, name: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
	file.store_buffer(bytes)


static func tiff(value: int, big: bool = true) -> PackedByteArray:
	if big:
		return PackedByteArray([0x4D, 0x4D, 0, 42, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1, 0, value, 0, 0, 0, 0, 0, 0])
	return PackedByteArray([0x49, 0x49, 42, 0, 8, 0, 0, 0, 1, 0, 0x12, 1, 3, 0, 1, 0, 0, 0, value, 0, 0, 0, 0, 0, 0, 0])


static func with_exif(jpg: PackedByteArray, value: int, big: bool = true) -> PackedByteArray:
	var data := "Exif".to_ascii_buffer() + PackedByteArray([0, 0]) + tiff(value, big)
	var result := jpg.slice(0, 2) + PackedByteArray([0xFF, 0xE1, 0, data.size() + 2]) + data
	return result + jpg.slice(2)
