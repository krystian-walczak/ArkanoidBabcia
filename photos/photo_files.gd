class_name PhotoFiles
extends RefCounted
## Reading photo files: format detection, EXIF rotation, captions and composing for a screen.
## Everything here is static and safe to call from a worker thread.

const EXTENSIONS: Array[String] = ["jpg", "jpeg", "png", "webp"]
const CAPTIONS := "podpisy.txt"
## Windows-1250 bytes for Polish letters, for caption files saved by old editors.
const CP1250 := {0xA5: "Ą", 0xC6: "Ć", 0xCA: "Ę", 0xA3: "Ł", 0xD1: "Ń", 0xD3: "Ó", 0x8C: "Ś", 0x8F: "Ź", 0xAF: "Ż",
	0xB9: "ą", 0xE6: "ć", 0xEA: "ę", 0xB3: "ł", 0xF1: "ń", 0xF3: "ó", 0x9C: "ś", 0x9F: "ź", 0xBF: "ż",
	0x84: "„", 0x94: "”", 0x96: "–", 0x97: "—"}


static func list(folder: String) -> Array[String]:
	var names: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return names
	for file in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower() in EXTENSIONS:
			names.append(file)
	names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return names


## Lines like "01.jpg = Wakacje nad morzem". Also accepts ":", ";" or a tab.
static func captions(folder: String) -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	var path := folder.path_join(CAPTIONS)
	if not FileAccess.file_exists(path):
		return result
	for line in decode_text(FileAccess.get_file_as_bytes(path)).split("\n"):
		var at := -1
		for mark: String in ["=", "\t", ":", ";"]:
			var found := line.find(mark)
			if found > 0 and (at < 0 or found < at):
				at = found
		if at > 0:
			result[line.left(at).strip_edges().to_lower()] = line.substr(at + 1).strip_edges()
	return result


static func decode_text(bytes: PackedByteArray) -> String:
	if bytes.size() >= 2 and bytes[0] == 0xFF and bytes[1] == 0xFE:
		return bytes.slice(2).get_string_from_utf16()
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		return bytes.slice(3).get_string_from_utf8()
	if _is_utf8(bytes):
		return bytes.get_string_from_utf8()
	var text := ""
	for b in bytes:
		text += CP1250.get(b, String.chr(b))
	return text


static func _is_utf8(bytes: PackedByteArray) -> bool:
	var i := 0
	while i < bytes.size():
		var b := bytes[i]
		var more := 0 if b < 0x80 else (1 if b >= 0xC2 and b < 0xE0 else (2 if b >= 0xE0 and b < 0xF0 else (3 if b >= 0xF0 and b < 0xF5 else -1)))
		if more < 0 or i + more >= bytes.size() + (1 if more == 0 else 0):
			return false
		for k in range(1, more + 1):
			if bytes[i + k] & 0xC0 != 0x80:
				return false
		i += more + 1
	return true


## The upright photo, or null when the file is missing, damaged or not a picture.
static func load_photo(path: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 16:
		return null
	# Trust the content, not the extension.
	var image := Image.new()
	var error := ERR_FILE_UNRECOGNIZED
	var exif := PackedByteArray()
	if bytes[0] == 0xFF and bytes[1] == 0xD8:
		error = image.load_jpg_from_buffer(bytes)
		exif = _jpeg_exif(bytes)
	elif bytes[0] == 0x89 and bytes[1] == 0x50:
		error = image.load_png_from_buffer(bytes)
		exif = _chunk(bytes, 8, "eXIf", true)
	elif bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		error = image.load_webp_from_buffer(bytes)
		exif = _chunk(bytes, 12, "EXIF", false)
	if error != OK or image.is_empty():
		return null
	if image.detect_alpha() != Image.ALPHA_NONE:
		image.convert(Image.FORMAT_RGBA8)
		var white := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		white.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
		image = white
	image.convert(Image.FORMAT_RGB8)
	rotate_upright(image, orientation(exif))
	return image


static func rotate_upright(image: Image, value: int) -> void:
	match value:
		2:
			image.flip_x()
		3:
			image.rotate_180()
		4:
			image.flip_y()
		5:
			image.flip_x()
			image.rotate_90(COUNTERCLOCKWISE)
		6:
			image.rotate_90(CLOCKWISE)
		7:
			image.flip_x()
			image.rotate_90(CLOCKWISE)
		8:
			image.rotate_90(COUNTERCLOCKWISE)


## Reads the orientation tag (1-8) from an EXIF block that starts with the TIFF header.
static func orientation(tiff: PackedByteArray) -> int:
	if tiff.size() < 14:
		return 1
	var big := tiff[0] == 0x4D
	var at := _number(tiff, 4, 4, big)
	if at + 2 > tiff.size():
		return 1
	for i in _number(tiff, at, 2, big):
		var entry := at + 2 + i * 12
		if entry + 12 > tiff.size():
			return 1
		if _number(tiff, entry, 2, big) == 0x0112:
			var value := _number(tiff, entry + 8, 2, big)
			return value if value >= 1 and value <= 8 else 1
	return 1


static func _number(bytes: PackedByteArray, at: int, size: int, big: bool) -> int:
	var value := 0
	for i in size:
		value |= bytes[at + i] << (8 * (size - 1 - i if big else i))
	return value


static func _jpeg_exif(bytes: PackedByteArray) -> PackedByteArray:
	var at := 2
	while at + 4 < bytes.size() and bytes[at] == 0xFF:
		var marker := bytes[at + 1]
		if marker == 0xDA:
			break
		var length := _number(bytes, at + 2, 2, true)
		if marker == 0xE1 and bytes.slice(at + 4, at + 8).get_string_from_ascii() == "Exif":
			return bytes.slice(at + 10, at + 2 + length)
		at += 2 + length
	return PackedByteArray()


## Finds a chunk in a PNG (length, name, data, checksum) or WEBP (name, length, data).
static func _chunk(bytes: PackedByteArray, at: int, id: String, png: bool) -> PackedByteArray:
	while at + 8 <= bytes.size():
		var length := _number(bytes, at if png else at + 4, 4, png)
		var found := bytes.slice(at + 4 if png else at, at + 8 if png else at + 4).get_string_from_ascii()
		if found == id:
			var data := bytes.slice(at + 8, at + 8 + length)
			return data.slice(6) if data.slice(0, 4).get_string_from_ascii() == "Exif" else data
		at += 8 + length + (4 if png else length % 2)
	return PackedByteArray()


## The whole photo fitted into the given size, over a dark blurred copy that fills the sides.
static func compose(photo: Image, size: Vector2i) -> Image:
	var source := Vector2(photo.get_size())
	var scale := minf(size.x / source.x, size.y / source.y)
	var fitted := Vector2i((source * scale).round()).clamp(Vector2i.ONE, size)
	var front: Image = photo.duplicate()
	while front.get_width() >= fitted.x * 4 and front.get_height() >= fitted.y * 4:
		front.shrink_x2()
	front.resize(fitted.x, fitted.y, Image.INTERPOLATE_LANCZOS)
	if fitted == size:
		return front
	var cover := minf(source.x / size.x, source.y / size.y)
	var part := Vector2i((Vector2(size) * cover).floor()).clamp(Vector2i.ONE, photo.get_size())
	var back := front.duplicate() as Image
	var k := Vector2(fitted) / source
	var region := Rect2i(Vector2i(Vector2(photo.get_size() - part) * 0.5 * k), Vector2i((Vector2(part) * k).max(Vector2.ONE)))
	back = back.get_region(region.intersection(Rect2i(Vector2i.ZERO, fitted)))
	# So few pixels that only soft colours remain, never a distorted face.
	back.generate_mipmaps()
	back.resize(9, maxi(2, roundi(9.0 * size.y / size.x)), Image.INTERPOLATE_TRILINEAR)
	back.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)
	back.adjust_bcs(0.55, 1.0, 0.9)
	back.blit_rect(front, Rect2i(Vector2i.ZERO, fitted), (size - fitted) / 2)
	return back
