class_name Generator
extends RefCounted
## Endless levels. The same number and seed always give the same level, so it can be tried again. A level is a symmetric shape, a colour theme and a colour
## pattern, materials within a budget, and one planned reactive group whose trigger can be reached
## from below. Results that fail check() or have a weak or too strong chain are thrown away.

const FIRST := 30
const ATTEMPTS := 200
## Average of the autoplay bot on the handmade levels. Only used to estimate the duration.
const SECONDS_PER_HIT := 2.3
const SHAPES: Array[String] = ["ellipse", "diamond", "ring", "heart", "flower", "star", "hourglass", "bow",
	"waves", "chevrons", "pyramid", "castle", "arch", "columns"]
## Reactive groups, see _place_group().
const GROUPS: Array[String] = ["fuse", "pool", "wood", "ice", "lights", "rockets", "beach"]
const BONUS: Array[String] = ["gold", "gift", "rainbow", "honey", "bell", "balloon", "clay"]
const MAX_MATERIALS := 6
const PATTERNS: Array[String] = ["rings", "bands", "columns", "chevrons", "outline"]
const THEMES: Dictionary[String, Array] = {
	"Morskie fale": ["3450b0", "5a8cff", "7ed8f0", "f4f4fa", "e0b888"],
	"Zachód słońca": ["9a5ae0", "f078c8", "e8384f", "f5903d", "ffd23f"],
	"Wiosenna łąka": ["1f7d3c", "38b048", "ffd23f", "f078c8", "f4f4fa"],
	"Cukierki": ["f078c8", "f4f4fa", "7ed8f0", "ffd23f", "9a5ae0"],
	"Złota jesień": ["9a5c34", "e8384f", "f5903d", "ffd23f", "e0b888"],
	"Zimowy poranek": ["5a8cff", "7ed8f0", "f4f4fa", "a8b0c4", "9a5ae0"],
	"Tęczowy dzień": ["e8384f", "f5903d", "ffd23f", "38b048", "5a8cff"],
	"Owocowy koszyk": ["e8384f", "38b048", "f5903d", "9a5ae0", "ffd23f"],
	"Lawendowe pole": ["9a5ae0", "f078c8", "38b048", "f4f4fa", "5a8cff"],
	"Miodowe ciasteczka": ["9a5c34", "e0b888", "ffd23f", "f4f4fa", "f5903d"],
}


## Null only if nothing passed the checks, which the tests prove does not happen.
## The index sets the difficulty, the seed the look. Without a seed the index is used.
static func make(level_index: int, tuning: Tuning, level_seed: int = -1) -> Level:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash((level_index if level_seed < 0 else level_seed) * 7919 + 17)
	for i in ATTEMPTS:
		var level := _build(rng, level_index, tuning)
		if check(level, tuning).is_empty() and _good_chain(level, tuning):
			return level
	return null


## The planned trigger is the first block of the group, always reachable from below.
static func trigger(level: Level) -> Vector2i:
	return level.get_meta("trigger", Vector2i(-1, -1))


static func _good_chain(level: Level, tuning: Tuning) -> bool:
	if trigger(level).x < 0:
		return false
	var chain := ChainCheck.run(level, tuning, trigger(level))
	return chain.length >= 3 and chain.share <= tuning.endless_max_chain_share


## Everything wrong with a generated level. Empty means it is good to play.
static func check(level: Level, tuning: Tuning) -> PackedStringArray:
	var problems := level.errors.duplicate()
	var count := level.destructible_count()
	if count < tuning.endless_min_bricks or count > tuning.endless_max_bricks:
		problems.append("%d bricks" % count)
	if not level.unreachable().is_empty():
		problems.append("closed-in bricks")
	var used_rows := 0
	var lowest := 0
	for y in level.rows.size():
		if level.rows[y].count(".") < Level.COLS:
			used_rows += 1
			lowest = y
	if used_rows < 7:
		problems.append("too flat")
	if GameSim.PADDLE_Y - GameSim.cell_rect(Vector2i(0, lowest)).end.y < tuning.endless_open_space:
		problems.append("too close to the paddle")
	if expected_seconds(level) > tuning.endless_max_minutes * 60.0:
		problems.append("takes too long")
	return problems


static func expected_seconds(level: Level) -> float:
	var hits := 0
	for row in level.rows:
		for key in row:
			if key != "." and not Materials.is_solid(level.material(key)):
				hits += Materials.hits(level.material(key))
	return hits * SECONDS_PER_HIT


static func _build(rng: RandomNumberGenerator, level_index: int, tuning: Tuning) -> Level:
	var shape := SHAPES[rng.randi() % SHAPES.size()]
	var cut := SHAPES[rng.randi() % 6]
	var mode := rng.randi() % 4
	var petals := rng.randi_range(3, 7)
	var stretch := Vector2(rng.randf_range(0.75, 1.0), rng.randf_range(0.85, 1.0))
	var inside: Dictionary[Vector2i, bool] = {}
	for y in Level.ROWS:
		for x in Level.COLS / 2:
			var p := _point(x, y) / stretch
			var filled := false
			match mode:
				0:
					filled = _inside(shape, p, petals)
				1:
					# A shape with another, smaller one cut out of the middle.
					filled = _inside(shape, p, petals) and not _inside(cut, p * 2.6, petals)
				2:
					# A shape in a frame of itself.
					filled = _inside(shape, p * 1.6, petals) or (_inside(shape, p, petals) and not _inside(shape, p * 1.25, petals))
				3:
					# Three small shapes side by side.
					filled = _inside(shape, Vector2((fposmod(p.x + 0.34, 0.68) - 0.34) * 3.1, p.y), petals)
			if filled:
				inside[Vector2i(x, y)] = true

	var pattern := PATTERNS[rng.randi() % PATTERNS.size()]
	var shift := rng.randi() % 5
	var zones: Dictionary[Vector2i, int] = {}
	var zone_size: Array[int] = [0, 0, 0, 0, 0]
	for cell in inside:
		var zone := posmod(_zone(pattern, cell, inside) + shift, 5)
		zones[cell] = zone
		zone_size[zone] += 2

	# Special bricks within a budget that grows slowly.
	var growth := clampf(float(level_index - FIRST) / maxf(tuning.endless_growth_levels, 1.0), 0.0, 1.0)
	var tough_budget := inside.size() * 2 * lerpf(tuning.endless_tough_share * 0.4, tuning.endless_tough_share, growth)
	var tough_zone := -1
	var first := rng.randi() % 5
	for i in 5:
		var zone := (first + i) % 5
		if zone_size[zone] > 0 and zone_size[zone] <= tough_budget and (tough_zone < 0 or zone_size[zone] > zone_size[tough_zone]):
			tough_zone = zone
	var special: Dictionary[Vector2i, String] = {}
	var start := _place_group(special, GROUPS[rng.randi() % GROUPS.size()], inside, rng, tuning)
	# Glass or balloons in one zone, gummy or plated blocks in the largest zone that fits the budget.
	var light_zone := (first + 1 + rng.randi() % 4) % 5
	var light := "glass" if rng.randf() < 0.7 else "balloon"
	var tough := "plated" if rng.randf() < 0.65 else "gummy"
	var used := {"classic": true, tough: true, light: true}
	for id: String in special.values():
		used[id] = true
	var extras: Array[Array] = [[BONUS[rng.randi() % BONUS.size()], rng.randi_range(1, 3)], ["steel", rng.randi_range(0, tuning.endless_max_solid / 2)],
		["concrete", rng.randi_range(0, 2) if growth > 0.4 else 0]]
	for extra: Array in extras:
		if extra[1] > 0 and (used.has(extra[0]) or used.size() < MAX_MATERIALS):
			used[extra[0]] = true
			_place(special, extra[0], extra[1], inside, rng)

	var level := Level.new()
	# Steps of three through ten themes: neighbours never look alike.
	var theme := THEMES.keys()[level_index * 3 % THEMES.size()] as String
	level.title = theme
	for i in 5:
		level.colors["abcde"[i]] = Color(THEMES[theme][i])
		level.types["abcde"[i]] = tough if i == tough_zone else (light if i == light_zone else "classic")
	for id: String in special.values():
		var key := _key(id)
		level.types[key] = id
		level.colors[key] = Materials.color_for(id, Color(THEMES[theme][light_zone] as String))
	level.set_meta("trigger", start)
	for y in Level.ROWS:
		var half := ""
		for x in Level.COLS / 2:
			var cell := Vector2i(x, y)
			half += (_key(special[cell]) if special.has(cell) else "abcde"[zones[cell]]) if inside.has(cell) else "."
		level.rows.append(half + half.reverse())
	level._validate()
	return level


## One character for each material, apart from the zones a-e.
static func _key(id: String) -> String:
	return "#" if id == "steel" else char("A".unicode_at(0) + Materials.TABLE.keys().find(id))


## Puts one planned reaction into the left half; the mirror gives the other. It starts at a block
## with nothing below it, so the ball can always get there. Returns that block.
static func _place_group(special: Dictionary[Vector2i, String], group: String, inside: Dictionary[Vector2i, bool],
		rng: RandomNumberGenerator, tuning: Tuning) -> Vector2i:
	var open: Array[Vector2i] = []
	for cell in inside:
		if range(cell.y + 1, Level.ROWS).all(func(y: int) -> bool: return not inside.has(Vector2i(cell.x, y))):
			open.append(cell)
	if open.is_empty():
		return Vector2i(-1, -1)
	open.sort()
	var start := open[rng.randi() % open.size()]
	match group:
		"fuse":
			for cell in _path(start, inside, rng.randi_range(3, tuning.endless_path_length), rng):
				special[cell] = "explosive"
		"lights":
			for cell in _path(start, inside, rng.randi_range(4, tuning.endless_path_length + 2), rng):
				special[cell] = "electric"
		"wood":
			for cell in _path(start, inside, tuning.endless_path_length + 2, rng):
				special[cell] = "wood"
			special[start] = "fire"
		"pool":
			for cell in _blob(start, inside, tuning.endless_pool_size, rng):
				special[cell] = "water"
			special[start] = "electric"
		"ice":
			# Fire melts the ice. Fire or water further away then makes steam.
			var cells := _blob(start, inside, tuning.endless_pool_size, rng)
			for i in cells.size():
				special[cells[i]] = "water" if i % 4 == 3 else "ice"
			special[start] = "fire"
		"beach":
			var cells := _blob(start, inside, tuning.endless_pool_size, rng)
			for i in cells.size():
				special[cells[i]] = "water" if i % 4 == 0 else "sand"
		"rockets":
			# Rockets hit the ones above them and a bomb at the top of the column.
			var above := start
			var count := 0
			for y in range(start.y, -1, -1):
				if inside.has(Vector2i(start.x, y)):
					above = Vector2i(start.x, y)
					if count % 3 == 0:
						special[above] = "firework"
					count += 1
			if above != start:
				special[above] = "explosive"
	return start


## A crooked line of touching blocks that mostly climbs.
static func _path(start: Vector2i, inside: Dictionary[Vector2i, bool], length: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var path: Array[Vector2i] = [start]
	while path.size() < length:
		var options: Array[Vector2i] = []
		for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var next := path[-1] + d
			if inside.has(next) and next not in path:
				options.append(next)
		if options.is_empty():
			break
		path.append(options[rng.randi() % options.size()])
	return path


## A connected group of blocks around the start, wider than tall.
static func _blob(start: Vector2i, inside: Dictionary[Vector2i, bool], size: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var blob: Array[Vector2i] = [start]
	var edge: Array[Vector2i] = [start]
	while blob.size() < size and not edge.is_empty():
		var at := edge[rng.randi() % edge.size()]
		var options: Array[Vector2i] = []
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if inside.has(at + d) and at + d not in blob:
				options.append(at + d)
		if options.is_empty():
			edge.erase(at)
			continue
		var next := options[rng.randi() % options.size()]
		blob.append(next)
		edge.append(next)
	return blob


## Mirrored pairs of special bricks. They never touch each other, so solid ones cannot form a wall.
static func _place(special: Dictionary[Vector2i, String], id: String, pairs: int, inside: Dictionary[Vector2i, bool],
		rng: RandomNumberGenerator) -> void:
	var cells := inside.keys()
	if cells.is_empty():
		return
	for i in pairs:
		for attempt in 20:
			var cell: Vector2i = cells[rng.randi() % cells.size()]
			var free := cell.x < Level.COLS / 2 - 1
			for other in special:
				free = free and maxi(absi(other.x - cell.x), absi(other.y - cell.y)) > 1
			if free:
				special[cell] = id
				break


## Cell centre from -1 to 1 in both directions.
static func _point(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) / (Level.COLS * 0.5) - 1.0, (y + 0.5) / (Level.ROWS * 0.5) - 1.0)


static func _zone(pattern: String, cell: Vector2i, inside: Dictionary[Vector2i, bool]) -> int:
	var p := _point(cell.x, cell.y)
	match pattern:
		"rings":
			return floori(p.length() * 4.0)
		"bands":
			return cell.y / 2
		"columns":
			return cell.x / 2
		"chevrons":
			return floori((p.y + absf(p.x) + 1.0) * 2.5)
	# "outline": edge bricks in one colour, bands inside.
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var next := cell + d
		if not inside.has(next) and next.x < Level.COLS / 2:
			return 0
	return 1 + cell.y / 3


static func _inside(shape: String, p: Vector2, petals: int) -> bool:
	var a := absf(p.x)
	var r := p.length()
	if a > 1.0 or absf(p.y) > 1.0:
		return false
	match shape:
		"ellipse":
			return r <= 1.0
		"diamond":
			return a + absf(p.y) <= 1.05
		"ring":
			return (r <= 1.0 and r > 0.62) or r < 0.34
		"heart":
			var x := p.x * 1.2
			var y := 0.2 - p.y * 1.15
			return pow(x * x + y * y - 1.0, 3.0) - x * x * y * y * y <= 0.0
		"flower":
			return r <= 0.72 + 0.3 * cos(petals * atan2(p.x, -p.y))
		"star":
			return r <= 0.5 + 0.55 * pow(absf(cos(petals * 0.5 * atan2(p.x, -p.y))), 2.0)
		"hourglass":
			return a <= 0.22 + 0.75 * absf(p.y)
		"bow":
			return absf(p.y) <= 0.25 + 0.72 * a
		"waves":
			return fposmod(p.y + 0.16 * cos(p.x * TAU) + 1.0, 0.58) < 0.36
		"chevrons":
			return fposmod(p.y + a * 0.6 + 1.0, 0.58) < 0.36
		"pyramid":
			return a <= 0.2 + 0.2 * floorf((p.y + 1.0) * 2.0)
		"castle":
			return p.y > -0.25 or (p.y > -0.85 and fposmod(a + 0.13, 0.5) < 0.27)
		"arch":
			return r <= 1.05 and not (a < 0.42 and p.y > 0.0) and p.y > -0.9
		"columns":
			return fposmod(a + 0.1, 0.4) < 0.22 or absf(p.y) > 0.72
	return false
