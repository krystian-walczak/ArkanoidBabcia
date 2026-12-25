class_name Art
extends RefCounted
## Draws the pixel art in code: bevelled, dithered 16-bit style sprites.

const OUTLINE := Color("0a0a18")
## 9x9 capsule icons.
const ICONS: Dictionary[String, Array] = {
	"wide": [".........", "..#...#..", ".##...##.", "#########", "#########", ".##...##.", "..#...#..", ".........", "........."],
	"narrow": [".........", ".#.....#.", ".##...##.", "####.####", "####.####", ".##...##.", ".#.....#.", ".........", "........."],
	"multi": ["...##....", "..####...", "..####...", "...##....", ".........", ".##...##.", "####.####", "####.####", ".##...##."],
	"slow": ["#########", ".#.....#.", "..#####..", "...###...", "....#....", "...#.#...", "..#.#.#..", ".#.###.#.", "#########"],
	"fast": [".........", "#...#....", "##..##...", ".##..##..", "..##..##.", ".##..##..", "##..##...", "#...#....", "........."],
	"big": ["..#####..", ".#######.", "#########", "#########", "#########", "#########", "#########", ".#######.", "..#####.."],
	"small": [".........", ".........", ".........", "...###...", "...###...", "...###...", ".........", ".........", "........."],
	"sticky": ["...#.#...", "..#####..", ".#######.", "#########", "#.##.##.#", "#.##.##.#", "..#...#..", "..#......", "........."],
	"laser": ["#.......#", "#.......#", "#.......#", ".........", "#.......#", "#.......#", ".........", "#########", "#########"],
	"pierce": ["....#....", "...###...", "..#####..", ".#######.", "...###...", "...###...", "...###...", "...###...", "...###..."],
	"floor": [".........", "....#....", "...###...", "..#.#.#..", "....#....", ".........", "#########", "#########", "........."],
	"life": [".##...##.", "####.####", "#########", "#########", ".#######.", "..#####..", "...###...", "....#....", "........."],
	"points": ["....#....", "....#....", "...###...", "#########", ".#######.", "..#####..", ".###.###.", ".#.....#.", "........."],
	"fewer": [".........", ".........", ".........", "#########", "#########", "#########", ".........", ".........", "........."],
	"slippery": [".........", ".##...##.", "#..#.#..#", "....#....", ".........", ".##...##.", "#..#.#..#", "....#....", "........."],
	"reversed": ["..#......", ".##......", "#########", ".##......", "..#...#..", "......##.", "#########", "......##.", "......#.."]}


static func brick(color: Color, type: String = "normal", cracked: bool = false) -> ImageTexture:
	var size := Vector2i(GameSim.CELL)
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(OUTLINE)
	var light := color.lerp(Color.WHITE, 0.55)
	var dark := color.lerp(Color("101030"), 0.45)
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var c := color
			if y == 1 or x == 1:
				c = light
			elif y == size.y - 2 or x == size.x - 2:
				c = dark
			elif y >= 7 and (x + y) % 2 == 0:
				c = color.lerp(dark, 0.5)
			elif y == 3 and x > 2 and x < 8:
				c = light
			match type:
				"tough":
					# A second, inner bevel looks like a thicker brick.
					if y == 3 or x == 4 or x == 5:
						c = light if y < size.y - 3 and x < size.x - 5 else c
					if (y == size.y - 4 and x > 4) or (x == size.x - 6 and y > 3):
						c = dark
				"solid":
					var corner := (x == 3 or x == size.x - 4) and (y == 3 or y == size.y - 4)
					if corner:
						c = OUTLINE
					elif (x + y) % 6 < 2 and x > 5 and x < size.x - 6 and y > 2 and y < size.y - 3:
						c = dark
				"explosive":
					var d := Vector2(absf(x - 11.5), absf(y - 5.5))
					if d.x + d.y * 1.4 < 5.5:
						c = Color("fff4a8") if d.x + d.y < 3.0 else Color("d02818")
					elif d.x > 7.0 and (x + y) % 4 < 2:
						c = OUTLINE
			img.set_pixel(x, y, c)
	if cracked:
		for p: Vector2i in [Vector2i(9, 1), Vector2i(10, 2), Vector2i(9, 3), Vector2i(10, 4), Vector2i(11, 5), Vector2i(12, 5),
				Vector2i(13, 6), Vector2i(12, 7), Vector2i(13, 8), Vector2i(14, 9), Vector2i(14, 10), Vector2i(14, 5),
				Vector2i(15, 4), Vector2i(16, 3), Vector2i(17, 3), Vector2i(9, 6), Vector2i(8, 7), Vector2i(7, 7), Vector2i(6, 8)]:
			img.set_pixel(p.x, p.y, OUTLINE)
			img.set_pixel(p.x + 1, p.y, OUTLINE)
	return ImageTexture.create_from_image(img)


## Good capsules are round with a light rim, bad ones are angular with a spiked dark rim.
static func capsule(id: String) -> ImageTexture:
	var good := PowerUps.GOOD.has(id)
	var w := int(GameSim.CAPSULE.x)
	var h := int(GameSim.CAPSULE.y)
	var fill := Color("1f9d55") if good else Color("a01838")
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var edge := mini(x, w - 1 - x)
			var from_middle := absf(y - (h - 1) * 0.5)
			var inset: float
			if good:
				inset = 7.0 - sqrt(maxf(49.0 - from_middle * from_middle, 0.0))
			else:
				inset = from_middle * 1.4
			var depth := minf(edge - inset, minf(y, h - 1 - y))
			if depth < 0.0:
				continue
			var c := fill.lightened(0.25) if y < h / 2 else fill
			if depth < 1.0:
				c = OUTLINE
			elif depth < 2.0:
				c = Color("d8ffe4") if good else (Color("ffb030") if x % 4 < 2 else OUTLINE)
			img.set_pixel(x, y, c)
	_stamp(img, id, Vector2i((w - 9) / 2, (h - 9) / 2 + 1))
	return ImageTexture.create_from_image(img)


## Small icon for the timer list in the HUD.
static func badge(id: String) -> ImageTexture:
	var img := Image.create_empty(13, 13, false, Image.FORMAT_RGBA8)
	img.fill(Color("1f9d55") if PowerUps.GOOD.has(id) else Color("a01838"))
	_stamp(img, id, Vector2i(2, 2))
	return ImageTexture.create_from_image(img)


static func _stamp(img: Image, id: String, at: Vector2i) -> void:
	for y in 9:
		var row: String = ICONS[id][y]
		for x in 9:
			if row[x] == "#":
				img.set_pixel(at.x + x, at.y + y, Color.WHITE)


## Styles: normal, sticky, slippery, reversed. Each has its own pattern, not only a colour.
static func paddle(width: int, style: String = "normal") -> ImageTexture:
	var h := int(GameSim.PADDLE_H)
	var img := Image.create_empty(width + 2, h + 2, false, Image.FORMAT_RGBA8)
	var ramp: Array[Color] = [Color("ffffff"), Color("dfe8f8"), Color("b8c8e4"), Color("a0b4d8"),
		Color("8ca0c8"), Color("7488b4"), Color("60749c"), Color("506088"), Color("404c70"), Color("303a58")]
	var last := img.get_width() - 1
	for y in h + 2:
		for x in width + 2:
			var edge := mini(x, last - x)
			var inset := 2 if y == 0 or y == h + 1 else (1 if y == 1 or y == h else 0)
			if edge < inset:
				continue
			var c := OUTLINE
			if y > 0 and y <= h and edge > inset:
				c = ramp[y - 1]
				if edge < 13:
					c = Color("ff5a4a").lerp(ramp[y - 1], 0.25).darkened(y * 0.045)
				elif edge < 15:
					c = OUTLINE
				elif y > 5 and (x + y) % 2 == 0:
					c = c.darkened(0.12)
				match style:
					"sticky":
						if y <= 3 or (y <= 6 and x % 9 < 3):
							c = Color("7be04a") if y > 1 else Color("d8ffb0")
					"slippery":
						c = c.lerp(Color("58d8ff"), 0.55)
						if (x + y * 2) % 12 < 2:
							c = Color.WHITE
					"reversed":
						# Arrows pointing outwards from the middle to both ends.
						c = Color("7a1fa8").darkened(y * 0.03)
						if posmod(edge - absi(y * 2 - h - 1) / 2, 10) < 4 and y > 1 and y < h:
							c = Color("ffe040")
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func ball(radius: float, piercing: bool = false) -> ImageTexture:
	var size := ceili(radius) * 2 + 4
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var middle := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5) - middle
			if p.length() <= radius:
				var shade := p.dot(Vector2(0.7, 0.7)) / radius
				var c := Color("ffd860") if shade > 0.45 else (Color("fff2b0") if shade > 0.05 else Color.WHITE)
				if piercing and p.length() > radius * 0.45:
					c = Color("ff6a20")
				img.set_pixel(x, y, c)
			elif p.length() <= radius + 1.6:
				img.set_pixel(x, y, OUTLINE)
	return ImageTexture.create_from_image(img)


static func heart() -> ImageTexture:
	var rows: PackedStringArray = [
		".kkk...kkk.", "krrrk.krrrk", "krwrrkrrrrk", "krwrrrrrrrk", "krrrrrrrrrk",
		".krrrrrrrk.", "..krrrrrk..", "...krrrk...", "....krk....", ".....k....."]
	var colors := {"k": OUTLINE, "r": Color("f03850"), "w": Color("ffc8d0")}
	var img := Image.create_empty(11, 10, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != ".":
				img.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(img)
