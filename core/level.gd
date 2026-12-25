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
		elif line.contains("="):
			var parts := line.split("=")
			var key := parts[0].strip_edges()
			# "#e8384f", "#e8384f glass" or just "wood", because some materials have a fixed colour.
			var words := parts[1].strip_edges().split(" ", false)
			var id := Materials.canonical(words[-1] if not words[-1].begins_with("#") else "classic")
			level.types[key] = id
			var own: String = Materials.TABLE[id].color if Materials.TABLE.has(id) else "ff00ff"
			level.colors[key] = Color.from_string(words[0], Color.MAGENTA) if words[0].begins_with("#") else Color(own)
	level._validate()
	return level


func material(key: String) -> String:
	return Materials.canonical(types.get(key, "classic"))


func brick_count() -> int:
	var count := 0
	for row in rows:
		count += row.length() - row.count(".")
	return count


func destructible_count() -> int:
	var count := 0
	for row in rows:
		for key in row:
			count += int(key != "." and not Materials.is_solid(material(key)))
	return count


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
