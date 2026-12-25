class_name Level
extends RefCounted
## A brick picture parsed from a text file. See data/levels/01.txt for the format.

const COLS := 26
const ROWS := 14
const TYPES: Array[String] = ["normal", "tough", "solid", "explosive"]

var title := ""
var colors: Dictionary[String, Color] = {}
## Brick type for each character: normal, tough (two hits), solid or explosive.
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
			var words := parts[1].strip_edges().split(" ", false)
			level.colors[key] = Color.from_string(words[0], Color.MAGENTA)
			level.types[key] = words[1] if words.size() > 1 else "normal"
	level._validate()
	return level


func brick_count() -> int:
	var count := 0
	for row in rows:
		count += row.length() - row.count(".")
	return count


func _validate() -> void:
	for key in types:
		if types[key] not in TYPES:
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
