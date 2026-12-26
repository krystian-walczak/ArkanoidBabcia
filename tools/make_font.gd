extends SceneTree
## Makes the game's own pixel font, assets/fonts/babcia.ttf, from the drawings below. Every pixel
## becomes a square outline, so the letters stay sharp at any size. Original drawings.
## Run, then import: godot --headless --path . --script res://tools/make_font.gd

const OUT := "res://assets/fonts/babcia.ttf"
const OUT_BOLD := "res://assets/fonts/babcia_bold.ttf"
## The fat version grows every pixel by this many font units to the sides, and by half of it up and down.
const FAT := 42
## Font units for one pixel, and pixels in the nominal font size.
const UNIT := 100
const EM := 11
const ASCENT := 11
const DESCENT := 3

## Rows from the top of the capitals, separated by "/". The base line is below the eighth row.
const GLYPHS := {
	"A": "..##../.####./##..##/##..##/######/##..##/##..##/##..##",
	"B": "#####./##..##/##..##/#####./##..##/##..##/##..##/#####.",
	"C": ".####./##..##/##..../##..../##..../##..../##..##/.####.",
	"D": "####../##.##./##..##/##..##/##..##/##..##/##.##./####..",
	"E": "######/##..../##..../#####./##..../##..../##..../######",
	"F": "######/##..../##..../#####./##..../##..../##..../##....",
	"G": ".####./##..##/##..../##..../##.###/##..##/##..##/.#####",
	"H": "##..##/##..##/##..##/######/##..##/##..##/##..##/##..##",
	"I": "####/.##./.##./.##./.##./.##./.##./####",
	"J": "..####/....##/....##/....##/....##/....##/##..##/.####.",
	"K": "##..##/##.##./####../###.../###.../####../##.##./##..##",
	"L": "##..../##..../##..../##..../##..../##..../##..../######",
	"M": "##....##/###..###/########/##.##.##/##.##.##/##....##/##....##/##....##",
	"N": "##...##/###..##/####.##/#######/##.####/##..###/##...##/##...##",
	"O": ".####./##..##/##..##/##..##/##..##/##..##/##..##/.####.",
	"P": "#####./##..##/##..##/##..##/#####./##..../##..../##....",
	"Q": ".####./##..##/##..##/##..##/##..##/##..##/##.##./.##.##",
	"R": "#####./##..##/##..##/##..##/#####./####../##.##./##..##",
	"S": ".####./##..##/##..../.####./....##/....##/##..##/.####.",
	"T": "######/..##../..##../..##../..##../..##../..##../..##..",
	"U": "##..##/##..##/##..##/##..##/##..##/##..##/##..##/.####.",
	"V": "##..##/##..##/##..##/##..##/.####./.####./..##../..##..",
	"W": "##....##/##....##/##....##/##.##.##/##.##.##/########/###..###/##....##",
	"X": "##..##/##..##/.####./..##../..##../.####./##..##/##..##",
	"Y": "##..##/##..##/##..##/.####./..##../..##../..##../..##..",
	"Z": "######/....##/...##./..##../.##.../##..../##..../######",
	"a": "//.####./....##/.#####/##..##/##..##/.#####",
	"b": "##..../##..../#####./##..##/##..##/##..##/##..##/#####.",
	"c": "//.####./##..##/##..../##..../##..##/.####.",
	"d": "....##/....##/.#####/##..##/##..##/##..##/##..##/.#####",
	"e": "//.####./##..##/######/##..../##..##/.####.",
	"f": "..###/.##../#####/.##../.##../.##../.##../.##..",
	"g": "//.#####/##..##/##..##/##..##/##..##/.#####/....##/.####.",
	"h": "##..../##..../#####./##..##/##..##/##..##/##..##/##..##",
	"i": "##/../##/##/##/##/##/##",
	"j": "..##/..../..##/..##/..##/..##/..##/..##/..##/###.",
	"k": "##..../##..../##..##/##.##./####../####../##.##./##..##",
	"l": "##./##./##./##./##./##./##./.##",
	"m": "//#######./##.##.##/##.##.##/##.##.##/##.##.##/##.##.##",
	"n": "//#####./##..##/##..##/##..##/##..##/##..##",
	"o": "//.####./##..##/##..##/##..##/##..##/.####.",
	"p": "//#####./##..##/##..##/##..##/##..##/#####./##..../##....",
	"q": "//.#####/##..##/##..##/##..##/##..##/.#####/....##/....##",
	"r": "//##.##/####./##.../##.../##.../##...",
	"s": "//.#####/##..../.####./....##/....##/#####.",
	"t": ".##../.##../#####/.##../.##../.##../.##../..###",
	"u": "//##..##/##..##/##..##/##..##/##..##/.#####",
	"v": "//##..##/##..##/##..##/.####./.####./..##..",
	"w": "//##....##/##.##.##/##.##.##/##.##.##/########/.##..##.",
	"x": "//##..##/.####./..##../..##../.####./##..##",
	"y": "//##..##/##..##/##..##/##..##/##..##/.#####/....##/.####.",
	"z": "//######/...##./..##../.##.../##..../######",
	"0": ".####./##..##/##..##/##..##/##..##/##..##/##..##/.####.",
	"1": "..##../.###../####../..##../..##../..##../..##../######",
	"2": ".####./##..##/....##/...##./..##../.##.../##..../######",
	"3": ".####./##..##/....##/..###./....##/....##/##..##/.####.",
	"4": "...##./..###./.####./##.##./##.##./######/...##./...##.",
	"5": "######/##..../##..../#####./....##/....##/##..##/.####.",
	"6": ".####./##..##/##..../#####./##..##/##..##/##..##/.####.",
	"7": "######/....##/....##/...##./..##../..##../..##../..##..",
	"8": ".####./##..##/##..##/.####./##..##/##..##/##..##/.####.",
	"9": ".####./##..##/##..##/##..##/.#####/....##/##..##/.####.",
	"Ł": ".##..../.##..../.##.##./.####../###..../.##..../.##..../.######",
	"ł": ".##./.##./.##./.###/###./.##./.##./..##",
	" ": "...", "!": "##/##/##/##/##/../##/##", "\"": "##.##/##.##/#..#.", "'": "##/##/#.",
	"#": ".##.##./#######/.##.##./.##.##./.##.##./#######/.##.##.",
	"$": "..##../.#####/##..../.####./....##/#####./..##..",
	"%": "##...##/##..##./...##../..##.../.##..../##..##./#...##.",
	"&": ".###.../##.##../##.##../.###.../##.####/##..##./##..##./.###.##",
	"(": "..##/.##./##../##../##../##../.##./..##", ")": "##../.##./..##/..##/..##/..##/.##./##..",
	"*": "/##..##/.####./######/.####./##..##", "+": "//..##../..##../######/..##../..##..",
	",": "//////.##/.##/##.", "-": "////#####", ".": "//////##/##", "/": "....##/....##/...##./..##../..##../.##.../##..../##....",
	":": "//##/##/../../##/##", ";": "//.##/.##/.../.../.##/.##/##.",
	"<": "/...##/..##./.##../##.../.##../..##./...##", "=": "///######/....../######", ">": "/##.../.##../..##./...##/..##./.##../##...",
	"?": ".####./##..##/....##/...##./..##../....../..##../..##..",
	"@": ".######./##....##/##.##.##/##.##.##/##.#####/##....../.######.",
	"[": "####/##../##../##../##../##../##../####", "]": "####/..##/..##/..##/..##/..##/..##/####",
	"\\": "##..../##..../.##.../..##../..##../...##./....##/....##", "^": "..##../.####./##..##", "_": "////////######", "`": "##./.##",
	"{": "..###/.##../.##../##.../.##../.##../.##../..###", "}": "###../..##./..##./...##/..##./..##./..##./###..", "|": "##/##/##/##/##/##/##/##/##",
	"~": "///.##..##/#######/##..##.",
	"„": "//////##.##/##.##/.#..#", "”": "##.##/##.##/.#..#", "–": "////#######", "…": "//////##.##.##/##.##.##", "×": "//##..##/.####./..##../.####./##..##",
	"↔": "/..#....#../.##....##./##########/##########/.##....##./..#....#.."}

## Letter: the base letter and its mark.
const MARKED := {"ć": "c'", "ń": "n'", "ó": "o'", "ś": "s'", "ź": "z'", "é": "e'", "á": "a'", "Ć": "C'", "Ń": "N'", "Ó": "O'", "Ś": "S'", "Ź": "Z'",
	"ż": "z.", "Ż": "Z.", "ą": "a,", "ę": "e,", "Ą": "A,", "Ę": "E,"}

var _grow := 0
var _glyphs: Array[PackedByteArray] = []
var _widths: Array[int] = []


func _initialize() -> void:
	_make(OUT, 0)
	_make(OUT_BOLD, FAT)
	quit()


func _make(path: String, grow: int) -> void:
	_grow = grow
	_glyphs.clear()
	_widths.clear()
	var codes: Dictionary[int, int] = {}
	# Glyph 0 stands for missing characters: a box.
	_add("######/##..##/##..##/##..##/##..##/##..##/##..##/######", "")
	for letter: String in GLYPHS:
		codes[letter.unicode_at(0)] = _glyphs.size()
		_add(GLYPHS[letter], "")
	for letter: String in MARKED:
		codes[letter.unicode_at(0)] = _glyphs.size()
		_add(GLYPHS[MARKED[letter][0]], MARKED[letter][1] + ("^" if letter == letter.to_upper() else ""))
	# A space that never breaks looks like a space.
	codes[0xA0] = codes[32]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(_font(codes))
	print("%d glyphs in %s" % [_glyphs.size(), path])


func _add(drawing: String, mark: String) -> void:
	var cells: Dictionary[Vector2i, bool] = {}
	var rows := drawing.split("/")
	var width := 0
	for y in rows.size():
		width = maxi(width, rows[y].length())
		for x in rows[y].length():
			if rows[y][x] == "#":
				cells[Vector2i(x, y)] = true
	if mark != "":
		var top := -3 if mark.ends_with("^") else -1
		var middle := width / 2 - 1
		var spots: Array = {"'": [[1, 0], [0, 1]], ".": [[0, 1]], ",": [[1, 8 - top], [2, 9 - top]]}[mark[0]]
		for spot: Array in spots:
			for x in 2:
				cells[Vector2i(middle + int(spot[0]) + x, top + int(spot[1]))] = true
	_widths.append((width + 1) * UNIT + _grow * 2)
	_glyphs.append(_outline(cells))


## Rows of pixels, joined with equal rows below, as clockwise boxes.
func _outline(cells: Dictionary[Vector2i, bool]) -> PackedByteArray:
	var boxes: Array[Rect2i] = []
	var used: Dictionary[Vector2i, bool] = {}
	var order := cells.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for cell: Vector2i in order:
		if used.has(cell):
			continue
		var size := Vector2i(1, 1)
		while cells.has(cell + Vector2i(size.x, 0)) and not used.has(cell + Vector2i(size.x, 0)):
			size.x += 1
		while range(size.x).all(func(x: int) -> bool: return cells.has(cell + Vector2i(x, size.y))):
			size.y += 1
		for y in size.y:
			for x in size.x:
				used[cell + Vector2i(x, y)] = true
		boxes.append(Rect2i(cell, size))
	if boxes.is_empty():
		return PackedByteArray()
	var points: Array[Vector2i] = []
	for box in boxes:
		var a := Vector2i(box.position.x, 8 - box.position.y) * UNIT + Vector2i(0, _grow / 2)
		var b := Vector2i(box.end.x, 8 - box.end.y) * UNIT + Vector2i(_grow * 2, -_grow / 2)
		points.append_array([a, Vector2i(b.x, a.y), b, Vector2i(a.x, b.y)] as Array[Vector2i])
	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	var out := StreamPeerBuffer.new()
	out.big_endian = true
	for value: int in [boxes.size(), low.x, low.y, high.x, high.y]:
		out.put_16(value)
	for i in boxes.size():
		out.put_u16(i * 4 + 3)
	out.put_u16(0)
	for i in points.size():
		out.put_u8(1)
	var last := Vector2i.ZERO
	var ys := StreamPeerBuffer.new()
	ys.big_endian = true
	for p in points:
		out.put_16(p.x - last.x)
		ys.put_16(p.y - last.y)
		last = p
	return _pad(out.data_array + ys.data_array)


func _pad(data: PackedByteArray) -> PackedByteArray:
	while data.size() % 4 != 0:
		data.append(0)
	return data


func _table(parts: Array) -> PackedByteArray:
	# Pairs: number of bytes, value.
	var out := StreamPeerBuffer.new()
	out.big_endian = true
	for i in range(0, parts.size(), 2):
		match parts[i]:
			1: out.put_u8(parts[i + 1])
			2: out.put_u16(int(parts[i + 1]) & 0xffff)
			4: out.put_u32(parts[i + 1])
	return out.data_array


func _font(codes: Dictionary[int, int]) -> PackedByteArray:
	var glyf := PackedByteArray()
	var loca: Array = [4, 0]
	var hmtx: Array = []
	for i in _glyphs.size():
		glyf.append_array(_glyphs[i])
		loca.append_array([4, glyf.size()])
		hmtx.append_array([2, _widths[i], 2, 0])
	var sorted := codes.keys()
	sorted.sort()
	# One cmap segment for each character keeps this simple.
	var count := sorted.size() + 1
	var search := 1
	while search * 2 <= count:
		search *= 2
	var ends: Array = []
	var starts: Array = []
	var deltas: Array = []
	var offsets: Array = []
	for code: int in sorted:
		ends.append_array([2, code])
		starts.append_array([2, code])
		deltas.append_array([2, codes[code] - code])
		offsets.append_array([2, 0])
	var cmap: Array = [2, 0, 2, 1, 2, 3, 2, 1, 4, 12, 2, 4, 2, 16 + count * 8, 2, 0, 2, count * 2, 2, search * 2,
		2, int(log(search) / log(2.0) + 0.5), 2, (count - search) * 2]
	cmap += ends + [2, 0xffff, 2, 0] + starts + [2, 0xffff] + deltas + [2, 1] + offsets + [2, 0]
	var title := "Babcia Pixel".to_utf16_buffer()
	for i in range(0, title.size(), 2):
		var swap := title[i]
		title[i] = title[i + 1]
		title[i + 1] = swap
	var widest: int = _widths.max()
	var tables: Dictionary[String, PackedByteArray] = {
		"cmap": _table(cmap),
		"glyf": glyf,
		"head": _table([4, 0x10000, 4, 0x10000, 4, 0, 4, 0x5F0F3CF5, 2, 3, 2, EM * UNIT, 4, 0, 4, 0, 4, 0, 4, 0,
			2, 0, 2, -DESCENT * UNIT, 2, widest, 2, ASCENT * UNIT, 2, 0, 2, 8, 2, 2, 2, 1, 2, 0]),
		"hhea": _table([4, 0x10000, 2, ASCENT * UNIT, 2, -DESCENT * UNIT, 2, 0, 2, widest, 2, 0, 2, 0, 2, widest, 2, 1, 2, 0, 2, 0,
			2, 0, 2, 0, 2, 0, 2, 0, 2, 0, 2, _glyphs.size()]),
		"hmtx": _table(hmtx),
		"loca": _table(loca),
		"maxp": _table([4, 0x10000, 2, _glyphs.size(), 2, 200, 2, 50, 2, 0, 2, 0, 2, 1, 2, 0, 2, 0, 2, 0, 2, 0, 2, 0, 2, 0, 2, 0, 2, 0]),
		"name": _table([2, 0, 2, 2, 2, 30, 2, 3, 2, 1, 2, 0x409, 2, 1, 2, title.size(), 2, 0, 2, 3, 2, 1, 2, 0x409, 2, 4, 2, title.size(), 2, 0]) + title,
		"post": _table([4, 0x30000, 4, 0, 2, 0, 2, 0, 4, 0, 4, 0, 4, 0, 4, 0, 4, 0])}
	var header: Array = [4, 0x10000, 2, tables.size(), 2, 128, 2, 3, 2, tables.size() * 16 - 128]
	var body := PackedByteArray()
	var at := 12 + tables.size() * 16
	for tag: String in tables:
		var size := tables[tag].size()
		var data := _pad(tables[tag])
		var sum := 0
		for i in range(0, data.size(), 4):
			sum = (sum + (data[i] << 24 | data[i + 1] << 16 | data[i + 2] << 8 | data[i + 3])) & 0xffffffff
		for c in tag:
			header.append_array([1, c.unicode_at(0)])
		header.append_array([4, sum, 4, at + body.size(), 4, size])
		body.append_array(data)
	return _table(header) + body
