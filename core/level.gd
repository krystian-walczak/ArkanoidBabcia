class_name Level
extends RefCounted
## A brick picture parsed from a text file. See data/levels/01.txt for the format.

const COLS := 26
const ROWS := 14

var title := ""
var colors: Dictionary[String, Color] = {}
## Material for each character, see core/materials.gd.
var types: Dictionary[String, String] = {}
var rows: PackedStringArray = []
## Size in cells for characters that stand for bigger blocks. The picture still shows every cell.
var sizes: Dictionary[String, Vector2i] = {}
## Multi-ball capsules that this level gives for certain, spread over its blocks.
var extra_balls := 0
var errors: PackedStringArray = []


static func load_file(path: String) -> Level:
	var text := FileAccess.get_file_as_string(path)
	var level := parse(text)
	if text.is_empty():
		level.errors.append("cannot read %s" % path)
	return level


static func parse(text: String) -> Level:
	var level := Level.new()
	var in_grid := false
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("//"):
			continue
		if in_grid:
			level.rows.append(line)
		elif line == "grid:":
			in_grid = true
		elif line.begins_with("title:"):
			level.title = line.trim_prefix("title:").strip_edges()
		elif line.begins_with("extra balls:"):
			level.extra_balls = clampi(int(line.trim_prefix("extra balls:")), 0, 9)
		elif line.contains("="):
			var parts := line.split("=")
			var key := parts[0].strip_edges()
			# "#e8384f", "#e8384f glass" or just "wood", because some materials have a fixed colour.
			# A size such as 2x1 may stand at the end.
			var words := parts[1].strip_edges().split(" ", false)
			var size := words[-1].split("x")
			if size.size() == 2 and size[0].is_valid_int() and size[1].is_valid_int():
				level.sizes[key] = Vector2i(int(size[0]), int(size[1]))
				words.remove_at(words.size() - 1)
			var id := Materials.canonical(words[-1] if not words[-1].begins_with("#") else "classic")
			level.types[key] = id
			var own: String = Materials.TABLE[id].color if Materials.TABLE.has(id) else "ff00ff"
			level.colors[key] = Color.from_string(words[0], Color.MAGENTA) if words[0].begins_with("#") else Color(own)
	level._validate()
	return level


func material(key: String) -> String:
	return Materials.canonical(types.get(key, "classic"))


## Every block with its top left cell, character and size. Bigger blocks are found from the top left.
func blocks() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var used: Dictionary[Vector2i, bool] = {}
	for y in rows.size():
		for x in rows[y].length():
			var cell := Vector2i(x, y)
			var key := rows[y][x]
			if key == "." or used.has(cell):
				continue
			var size: Vector2i = sizes.get(key, Vector2i.ONE)
			if size != Vector2i.ONE:
				for c in GameSim.cells_of(cell, size):
					if c.y >= rows.size() or c.x >= rows[c.y].length() or rows[c.y][c.x] != key or used.has(c):
						# Not a whole block, _validate() reports it.
						size = Vector2i.ONE
				for c in GameSim.cells_of(cell, size):
					used[c] = true
			found.append({"cell": cell, "key": key, "size": size})
	return found


## A tiny picture without the empty edges, two pixels for each cell because bricks are twice as wide.
func thumbnail() -> Image:
	var image := Image.create_empty(COLS * 2, ROWS, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key := rows[y][x]
			if key != ".":
				image.fill_rect(Rect2i(x * 2, y, 2, 1), Materials.color_for(material(key), colors.get(key, Color.WHITE)))
	return image.get_region(image.get_used_rect()) if image.get_used_rect().has_area() else image


func brick_count() -> int:
	return blocks().size()


func destructible_count() -> int:
	return blocks().filter(func(b: Dictionary) -> bool: return not Materials.is_solid(material(b.key))).size()


## Bricks that a ball could never reach because solid bricks close them in.
func unreachable() -> Array[Vector2i]:
	# Flood fill from below through everything that is not solid, with a free border on top.
	var seen: Dictionary[Vector2i, bool] = {}
	var queue: Array[Vector2i] = [Vector2i(0, ROWS)]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if seen.has(c) or c.x < 0 or c.x >= COLS or c.y < -1 or c.y > ROWS:
			continue
		if c.y >= 0 and c.y < rows.size() and rows[c.y][c.x] != "." and Materials.is_solid(material(rows[c.y][c.x])):
			continue
		seen[c] = true
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			queue.append(c + d)
	var closed: Array[Vector2i] = []
	for y in rows.size():
		for x in COLS:
			if rows[y][x] != "." and not Materials.is_solid(material(rows[y][x])) and not seen.has(Vector2i(x, y)):
				closed.append(Vector2i(x, y))
	return closed


func _validate() -> void:
	for key in types:
		if not Materials.TABLE.has(Materials.canonical(types[key])):
			errors.append("unknown brick type '%s'" % types[key])
	for key in sizes:
		var size := sizes[key]
		if size.x < 1 or size.y < 1 or size.x > 4 or size.y > 3:
			errors.append("size of '%s' must be 1x1 to 4x3" % key)
		elif size.x != size.y and not Materials.STRETCHES.has(material(key)):
			errors.append("%s blocks can only be 2x2 or 3x3" % material(key))
	for b in blocks():
		if b.size != sizes.get(b.key, Vector2i.ONE):
			errors.append("the block '%s' at column %d, row %d is not whole" % [b.key, b.cell.x + 1, b.cell.y + 1])
	if title.is_empty():
		errors.append("missing title")
	if rows.is_empty() or rows.size() > ROWS:
		errors.append("needs 1-%d rows, has %d" % [ROWS, rows.size()])
	for y in rows.size():
		if rows[y].length() != COLS:
			errors.append("row %d has %d cells, needs %d" % [y + 1, rows[y].length(), COLS])
		for cell in rows[y]:
			if cell != "." and not colors.has(cell):
				errors.append("row %d uses unknown colour '%s'" % [y + 1, cell])
