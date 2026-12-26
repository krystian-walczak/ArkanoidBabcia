class_name BlockArt
extends RefCounted
## Draws every block material for its real size, 24x12 pixels for one cell: one bold symbol or pattern on a
## clear silhouette with a dark outline. Pictures are made once and kept.

## Size of the picture being drawn. Bigger blocks change it for a moment.
static var W := 24
static var H := 12
const OUTLINE := Color("0a0a18")

const SNOWFLAKE: Array[String] = ["....#....", ".#..#..#.", "..#.#.#..", "...###...", "#########", "...###...", "..#.#.#..", ".#..#..#.", "....#...."]
const BOMB: Array[String] = [".......oo.", "......o...", "..kkkkk...", ".kwwkkkk..", "kkwkkkkkk.", "kkkkkkkkk.", "kkkkkkkkk.", ".kkkkkkk..", "..kkkkk..."]
const ROCKET: Array[String] = ["...r...", "..rrr..", "..www..", "..wbw..", "..www..", ".rwwwr.", "rrwwwrr", "r.oyo.r", "...o..."]
const BOLT: Array[String] = ["....yyyy", "...yyyy.", "..yyyy..", ".yyyyyyy", "yyyyyyy.", "...yyy..", "..yyy...", ".yyy....", ".yy.....", "yy......"]
const DROP: Array[String] = ["...l...", "...l...", "..lll..", ".lllll.", "lwlllll", "lwlllll", "llwllll", ".lllll."]
const BELL: Array[String] = ["....b....", "..bbbbb..", "..bwbbd..", ".bbwbbdd.", ".bbwbbdd.", ".bbbbbdd.", "bbbbbbbdd", "kkkkkkkkk", "...yyy..."]
const COIN: Array[String] = ["..gggg..", ".gwwggg.", "gwgddggg", "gwgdgggg", "gggdggdg", "gggddgdg", ".ggggdg.", "..gggg.."]
const BOW: Array[String] = ["yy.......yy", "yyyy...yyyy", "yyyyywyyyyy", "yyyy...yyyy", "yy.......yy"]
## A small crack beside the symbol, so the symbol stays readable.
const CRACK_SIDE: Array[Vector2i] = [Vector2i(3, 1), Vector2i(4, 2), Vector2i(4, 3), Vector2i(5, 4), Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 7),
	Vector2i(2, 5), Vector2i(3, 5), Vector2i(20, 10), Vector2i(19, 9), Vector2i(19, 8), Vector2i(18, 7), Vector2i(19, 6), Vector2i(20, 5), Vector2i(20, 8)]
const STAR: Array[String] = ["....w....", "...www...", "...www...", "wwwwwwwww", ".wwwwwww.", "..wwwww..", ".www.www.", ".w.....w."]
const HEX: Array[String] = ["##....", "..#..#", "...##.", "..#..#"]

const CRACK_A: Array[Vector2i] = [Vector2i(9, 1), Vector2i(10, 2), Vector2i(9, 3), Vector2i(10, 4), Vector2i(11, 5), Vector2i(12, 5),
	Vector2i(13, 6), Vector2i(12, 7), Vector2i(13, 8), Vector2i(14, 9), Vector2i(14, 10), Vector2i(14, 5), Vector2i(15, 4),
	Vector2i(16, 3), Vector2i(17, 3), Vector2i(9, 6), Vector2i(8, 7), Vector2i(7, 7), Vector2i(6, 8)]
const CRACK_B: Array[Vector2i] = [Vector2i(3, 1), Vector2i(4, 2), Vector2i(4, 3), Vector2i(5, 4), Vector2i(6, 5), Vector2i(7, 6),
	Vector2i(18, 4), Vector2i(19, 5), Vector2i(19, 6), Vector2i(20, 7), Vector2i(21, 7), Vector2i(17, 9), Vector2i(18, 8)]

## Tinted materials with a light that runs across the level picture.
const SHINY: Array[String] = ["classic", "plated", "gummy", "balloon"]

static var _made: Dictionary[String, ImageTexture] = {}


static func texture(id: String, color: Color, damage: int = 0, frame: int = 0, size: Vector2i = Vector2i.ONE) -> ImageTexture:
	var key := "%s %s %d %d" % [id, color.to_html(), damage, frame]
	if size != Vector2i.ONE:
		key += str(size)
	if not _made.has(key):
		_made[key] = ImageTexture.create_from_image(image(id, color, damage, frame, size))
	return _made[key]


## Animation pictures. The bell has three positions: left, middle and right.
static func frames(id: String, size: Vector2i = Vector2i.ONE) -> Array:
	if id == "bell":
		return [-1, 0, 1]
	# The light needs two steps for each cell across and one for each cell down.
	return range(size.x * 2 + size.y if id in SHINY else int(Materials.TABLE[id].get("frames", 1)))


static func prepare(blocks: Array) -> void:
	var seen := {}
	for block: GameSim.Block in blocks:
		if not seen.has([block.id, block.color, block.size]):
			seen[[block.id, block.color, block.size]] = true
			_prepare(block.id, block.color, block.size)
	if blocks.any(func(b: GameSim.Block) -> bool: return b.id == "ice"):
		_prepare("water", Color(Materials.TABLE.water.color as String))
	for frame in 3:
		texture("burning", Color.ORANGE, 0, frame)


static func _prepare(id: String, color: Color, size: Vector2i = Vector2i.ONE) -> void:
	for damage in Materials.hits(id):
		for frame: int in frames(id, size):
			texture(id, color, damage, frame, size)


static func image(id: String, color: Color, damage: int = 0, frame: int = 0, size: Vector2i = Vector2i.ONE) -> Image:
	if size != Vector2i.ONE:
		if Materials.STRETCHES.has(id):
			W = 24 * size.x
			H = 12 * size.y
			var big := image(id, color, damage, frame)
			W = 24
			H = 12
			return big
		# Symbols grow with the block, in whole pixels.
		var img := image(id, color, damage, frame)
		img.resize(W * size.x, H * size.y, Image.INTERPOLATE_NEAREST)
		return img
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var light := color.lerp(Color.WHITE, 0.55)
	var dark := color.lerp(Color("101030"), 0.45)
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var c := _pixel(id, x, y, color, light, dark, damage, frame)
			if c.a > 0.0:
				img.set_pixel(x, y, c)
	_symbol(img, id, color, damage, frame)
	if frame > 0 and id in SHINY:
		_shine(img, frame)
	_outline(img)
	return img


## Pixels between 1 and 22 across, 1 and 10 down. Transparent ones are outside the silhouette.
static func _pixel(id: String, x: int, y: int, color: Color, light: Color, dark: Color, damage: int, frame: int) -> Color:
	var none := Color.TRANSPARENT
	var bevel := color
	if y == 1 or x == 1:
		bevel = light
	elif y == H - 2 or x == W - 2:
		bevel = dark
	match id:
		"classic":
			if y >= H - 5 and (x + y) % 2 == 0 and bevel == color:
				return color.lerp(dark, 0.5)
			return Color.WHITE if y == 3 and x > 2 and x < W * 3 / 8 else bevel
		"plated":
			# A metal frame with rivets. Without it, it looks like a classic block.
			if damage > 0:
				return _pixel("classic", x, y, color, light, dark, 0, frame)
			var edge := mini(mini(x - 1, W - 2 - x) - 1, mini(y - 1, H - 2 - y))
			if (x in [3, W - 4]) and (y in [2, H - 3]):
				return OUTLINE
			if edge < 2:
				return Color("eef4ff") if y == 1 or x == 1 else (Color("6c7890") if y == H - 2 or x == W - 2 else Color("b4c0d4"))
			return OUTLINE if edge == 2 and (y == 3 or x == 4) else (light if y == 4 else color)
		"wood":
			# A long splinter is missing after the first hit.
			if damage > 0 and y <= 3 and x > 12 - y * 2 and x < 19 - y:
				return none
			var grain := Color("7a4218")
			if (y == 4 and x % 11 != 3) or (y == 8 and x % 9 != 5):
				return grain
			if (y == 6 or y == 5) and (x == 3 or x == W - 4):
				return Color("f0f0f8") if y == 5 else OUTLINE
			var knot := Vector2(x - 13.5, (y - 6) * 1.5).length()
			if knot < 3.7:
				return Color("4a240c") if knot < 1.8 else (grain if knot > 2.6 else light)
			return bevel
		"clay":
			# Broken in half after the first hit.
			if damage > 0 and absi(x - 11 - [0, 1, 0, -1, 0, 1, 2, 1, 0, 1, 0, 0][y]) < 2:
				return none
			var row := (y - 1) / 4
			if y == 4 or y == 8 or posmod(x + row * 4, 8) == 0:
				return Color("f0d8b8")
			return color.lightened(0.18) if y in [1, 5, 9] else color
		"concrete":
			if damage > 2 and (y < 4 and x > 4 and x < 12 or y > 7 and x > 15):
				return none
			if damage > 1 and (x + y < 6 or x - y > 17 or (y > 8 and x > 9 and x < 13)):
				return none
			if y >= 8:
				return Color("ffcc20") if posmod(x + y, 6) < 3 else Color("202028")
			return dark if (x * 7 + y * 13) % 11 == 0 else (light if (x * 5 + y * 3) % 13 == 0 else bevel)
		"steel":
			var corner := (x == 3 or x == W - 4) and (y == 3 or y == H - 4)
			if corner:
				return Color("e8f0ff")
			if absi(x - 3) + absi(y - 3) == 1 or absi(x - W + 4) + absi(y - 3) == 1 or absi(x - 3) + absi(y - H + 4) == 1 or absi(x - W + 4) + absi(y - H + 4) == 1:
				return Color("20283c")
			if x + y >= 15 and x + y <= 18:
				return Color("a8bcdc") if x + y < 18 else Color("7c90b4")
			return bevel
		"glass":
			if y == 1 or y == H - 2 or x == 1 or x == W - 2:
				return Color(light.lerp(Color.WHITE, 0.6), 1.0)
			if (x + y) % 34 in [11, 12, 18]:
				return Color(1, 1, 1, 0.95)
			return Color(color, 0.55)
		"balloon":
			var p := Vector2((x - 11.5) / 9.5, (y - 4.8) / 4.2)
			if p.length() > 1.0:
				return light if y == 10 and absi(x * 2 - 23) < 4 else none
			if Vector2((x - 7.5) / 2.6, (y - 3.5) / 1.6).length() < 1.0:
				return Color.WHITE
			return dark if p.dot(Vector2(0.5, 0.8)) > 0.62 else color
		"ice":
			if damage > 0 and (x + y < 5 or x - y > 18 or x + (11 - y) > 29):
				return none
			if x == 1 or y == 1 or x == W - 2 or y == H - 2:
				return Color.WHITE
			return Color.WHITE if (x < 4 or x > W - 5) and (x + y) % 2 == 0 else color
		"sand":
			var top: int = [2, 2, 1, 1, 2, 3, 2, 1][x % 8]
			if damage > 0:
				top = [7, 6, 5, 4, 4, 5, 6, 7][clampi(absi(x - 11) * 2 / 3, 0, 7)] if absi(x - 11) > 3 else 4
			if y < top:
				return none
			if y == top:
				return light
			return Color("b08c4c") if (x + y * 2) % 5 == 0 else (color.darkened(0.12) if y > 8 else color)
		"gummy":
			var edge := mini(x - 1, W - 2 - x)
			var side := mini(y - 1, H - 2 - y)
			if edge + side < 3:
				return none
			if damage > 0 and Vector2(x - W + 3, (y - 3) * 1.1).length() < 6.0:
				return none
			var sugar := Vector2(x % 24, y % 12)
			if sugar.distance_to(Vector2(6, 4)) < 1.6 or sugar.distance_to(Vector2(12, 7)) < 1.2 or sugar.distance_to(Vector2(17, 4)) < 1.2:
				return Color(light.lerp(Color.WHITE, 0.4), 0.95)
			return Color(light if edge + side == 3 or y == 1 else (dark if y == H - 2 else color), 0.8)
		"honey":
			if y > 8 and not (x in [4, 5, 6, 14, 15] or (y == 9 and x in [3, 7, 13, 16, 19, 20])):
				return none
			if y == 1:
				return Color("ffe890")
			return Color("8c4a08") if HEX[(y + 2) % 4][(x + 1) % 6] == "#" and y < 9 else (Color("ffc040") if y < 5 else color)
		"explosive":
			return Color("181010") if x == 3 or x == 4 or x == W - 5 or x == W - 4 else bevel
		"firework":
			if Vector2i(x, y) in [Vector2i(3, 3), Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 3), Vector2i(19, 7), Vector2i(18, 8),
					Vector2i(19, 8), Vector2i(20, 8), Vector2i(19, 9), Vector2i(3, 8), Vector2i(20, 3), Vector2i(6, 7), Vector2i(17, 4)]:
				return Color("ffe040")
			return bevel
		"electric":
			return color.lightened(0.35) if frame == 2 and (x < 5 or x > 18) and y % 3 == 1 else bevel
		"water":
			var wave: int = [2, 2, 3, 4, 4, 3][posmod(x + frame * 2, 6)]
			if y < wave - 1:
				return none
			if y == wave or y == wave - 1:
				return Color("a0e0ff")
			return Color("4488f0") if y == wave + 4 and (x < 7 or x > 16) else color
		"fire":
			if y >= 9:
				return Color("ff7020") if (x * 3 + frame) % 7 == 0 else Color("2c1c20")
			var tip: int = [6, 4, 2, 1, 3, 5, 6, 3, 1, 2, 4, 6, 4, 2, 1, 2, 4, 5, 3, 1, 3, 5][posmod(x - 1 + frame * 7, 22)]
			if y < tip:
				return none
			return Color("fff080") if y > tip + 4 else (Color("ffb820") if y > tip + 1 else color)
		"bell":
			return bevel
		"gold":
			# An ingot: narrower at the top.
			var inset := 3 - y / 3
			if x < 1 + inset or x > W - 2 - inset:
				return none
			if posmod(x + y - frame * 9, 36) < 2:
				return Color.WHITE
			return Color("fff4a0") if y == 1 or x == 1 + inset else (Color("c08008") if y == H - 2 or x == W - 2 - inset else color)
		"gift":
			return Color("ffe040") if absi(x * 2 - 23) < 4 or y == 7 else bevel
		"rainbow":
			var bands: Array[Color] = [Color("f03848"), Color("ff9020"), Color("ffe030"), Color("38c048"), Color("3080f0"), Color("9040d8")]
			return bands[posmod((x + y) / 3 + frame, 6)]
		"burning":
			var flame: int = [9, 7, 5, 6, 8, 9, 6, 4, 6, 8, 9][posmod(x + frame * 4, 11)]
			return none if y < flame else (Color("ffe860") if y > flame + 2 else Color("ff8020"))
	return bevel


## A band of light in two positions. The view lets it run across the whole picture.
static func _shine(img: Image, frame: int) -> void:
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and x + y >= frame * 12 and x + y < frame * 12 + 7:
				img.set_pixel(x, y, Color(c.lerp(Color.WHITE, 0.6), c.a))


static func _symbol(img: Image, id: String, color: Color, damage: int, frame: int) -> void:
	match id:
		"ice":
			_stamp(img, SNOWFLAKE, Vector2i(7, 1), {"#": Color("2070b8")}, false)
		"explosive":
			_stamp(img, BOMB, Vector2i(7, 2), {"k": Color("101018"), "w": Color("b0b0c8"), "o": Color("e8c890")}, false)
			var spark := Vector2i(16, 2)
			for d: Vector2i in [Vector2i.ZERO, Vector2i.UP] if frame == 0 else [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
				img.set_pixelv(spark + d, Color("fff060") if frame == 1 else Color("ffb030"))
		"firework":
			_stamp(img, ROCKET, Vector2i(8, 1), {"r": Color("f03838"), "w": Color.WHITE, "b": Color("3080f0"), "o": Color("ff9020"), "y": Color("ffe040")})
		"electric":
			_stamp(img, BOLT, Vector2i(8, 1), {"y": [Color("ffe820"), Color("ffffa0"), Color("ffd010")][frame]})
		"water":
			_stamp(img, DROP, Vector2i(8, 2), {"l": Color("70c8ff"), "w": Color.WHITE})
		"bell":
			_stamp(img, BELL, Vector2i(7 + frame, 1), {"b": Color("ffd070"), "w": Color.WHITE, "d": Color("d89030"), "k": Color("5a3010"), "y": Color("fff0a0")})
		"gold":
			_stamp(img, COIN, Vector2i(8, 2), {"g": Color("ffe860"), "w": Color.WHITE, "d": Color("a06800")})
		"gift":
			_stamp(img, BOW, Vector2i(6, 1), {"y": Color("ffe040"), "w": Color.WHITE})
		"rainbow":
			_stamp(img, STAR, Vector2i(7, 2), {"w": Color.WHITE})
	if damage > 0 and id in ["bell", "gold"]:
		for p in CRACK_SIDE + (CRACK_A if damage > 1 else [] as Array[Vector2i]):
			if img.get_pixelv(p).a > 0.0:
				img.set_pixelv(p, OUTLINE)
	elif damage > 0 and id in ["concrete", "ice"]:
		var crack := Color("103c70") if id == "ice" else OUTLINE
		for p in CRACK_A:
			for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT]:
				if img.get_pixelv(p + d).a > 0.0:
					img.set_pixelv(p + d, crack)
		if damage > 1:
			for p in CRACK_B:
				if img.get_pixelv(p).a > 0.0:
					img.set_pixelv(p, crack)


## Letters are looked up in colors, dots stay as they are.
static func _stamp(img: Image, rows: Array[String], at: Vector2i, colors: Dictionary, outlined: bool = true) -> void:
	var inside := Rect2i(1, 1, W - 2, H - 2)
	for solid: bool in [false, true]:
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == ".":
					continue
				var p := at + Vector2i(x, y)
				if solid:
					if inside.has_point(p):
						img.set_pixelv(p, colors[rows[y][x]])
				elif outlined:
					for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
						if inside.has_point(p + d):
							img.set_pixelv(p + d, OUTLINE)


static func _outline(img: Image) -> void:
	var filled := img.duplicate() as Image
	for y in H:
		for x in W:
			if filled.get_pixel(x, y).a > 0.0:
				continue
			for dy in range(maxi(y - 1, 0), mini(y + 2, H)):
				for dx in range(maxi(x - 1, 0), mini(x + 2, W)):
					if filled.get_pixel(dx, dy).a > 0.0:
						img.set_pixel(x, y, OUTLINE)
