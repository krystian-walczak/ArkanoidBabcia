class_name Art
extends RefCounted
## Draws the pixel art in code: bevelled, dithered 16-bit style sprites.

const OUTLINE := Color("0a0a18")
## Everything good is green, everything bad violet and a surprise golden: capsules, timers, texts and sparks.
const GOOD := Color("1f9d55")
const BAD := Color("7a28c8")
const SURPRISE := Color("f0b020")
const GOOD_LIGHT := Color("b8ffd0")
const BAD_LIGHT := Color("e0b0ff")
const GOOD_SPARK := Color("8cf0a8")
const BAD_SPARK := Color("c070ff")
## 9x9 capsule icons.
const ICONS: Dictionary[String, Array] = {
	"surprise": ["..#####..", ".##...##.", ".##...##.", ".....##..", "....##...", "....##...", ".........", "....##...", "....##..."],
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
	"reversed": ["..#......", ".##......", "#########", ".##......", "..#...#..", "......##.", "#########", "......##.", "......#.."],
	"mahogany": ["..####...", ".######..", "########.", "#########", ".........", "######.#.", "......#..", ".######..", "........."],
	"serial": [".#######.", "#########", "##.....##", "#.##.##.#", "#.......#", "#.#####.#", "##.....##", "#########", ".#######."],
	"windue": [".........", ".###.....", "####.####", "####.####", "####.####", ".........", "####.####", "####.####", ".....###."],
	"print": ["#########", "#########", "##.###.##", "...###...", "...###...", "...###...", "...###...", "..#####..", "..#####.."],
	"foerter": [".........", "####.....", "#########", "#.......#", "#########", "#########", "#########", "#########", "........."],
	"drunk": ["..##.....", "....##...", "......#..", "....##...", "..##.....", ".#.......", "..##.....", "....#.##.", "......##."],
	"hiccup": ["....#....", "....#....", "....#....", "....#....", "....#....", ".........", "....#....", "....#....", "........."],
	"draught": ["....##...", "......#..", "######...", ".........", "########.", "........#", "#####.##.", ".....#...", "...##...."],
	"shy": ["..#.#.#..", ".........", "#.......#", "..#...#..", "#.......#", ".........", "#..###..#", ".........", "..#.#.#.."],
	"paddle_fast": [".........", "#..#.....", ".#..#....", "..#..#...", ".#..#....", "#..#.....", ".........", "#########", "#########"],
	"paddle_slow": ["...###...", "..#...#..", ".#######.", ".#######.", ".#######.", ".........", ".........", "#########", "#########"],
	"crooked": [".......##", ".....####", "...###.##", ".###...##", "##....##.", "##..###..", "#####....", "###......", "........."],
	"papers": ["#######..", "#.....##.", "#.###..#.", "#......#.", "#.####.#.", "#......#.", "#.####.#.", "#......#.", "########."],
	"sleepless": ["...####..", "..##.....", ".##......", ".##......", ".##......", ".##......", "..##...#.", "...#####.", "........."]}
## Left half of the star of a Turkish series, mirrored when drawn. An invented face, nobody real.
const FACE: Array[String] = [
	".......kkkkkkkkkk",
	".....kkhhhhhhhhhh",
	"...kkhhhhHHHhhhhh",
	"..khhhhHHHhhhhhhh",
	"..khhhHHhhhhhhhhh",
	".khhhHHhhhhhhhhhh",
	".khhhHhhhhhhhhhHH",
	".khhhhhhhhhhhhhhh",
	".khhhhhsssSSShhhh",
	".khhhhsssSSSSSSSS",
	".khhhsssSSSSSSSSS",
	".khhsskkkkkkkSSSS",
	".khhskkkkkkkkksSS",
	"kdkhsssssssssssSS",
	"kskhssskkkkkkssSS",
	"ksshsskwweewkssSS",
	"kdshssswweewsssSS",
	"kdshsssssssssssSS",
	".kdhbsssssssssdSS",
	"..khbbssssssssdSS",
	"..khbbBssssssddss",
	"..kbbbBBssssskddd",
	"..kbbbBBBbbbbbbbb",
	"..kbbbBBbbbbbbbbb",
	"...kbbbBbbkkkkkkk",
	"...kbbbBBbktttttt",
	"...kbbbbBBbkttttt",
	"....kbbbbBBbkmmmm",
	".....kbbbbBBbbkkk",
	"......kbbbbbBBBBB",
	".......kbbbbbbbbb",
	"........kkbbbbbbb",
	"..........kkkkbbb",
	".............kkkk"]
const FACE_COLORS: Dictionary[String, String] = {"k": "150c0a", "h": "2a1a14", "H": "6a4430", "s": "d99a66", "S": "f0b884", "d": "b87848",
	"b": "3a241a", "B": "6e4632", "w": "ffffff", "e": "4a2810", "m": "b04848", "t": "ffffff"}


## Good capsules are round with a light rim, bad ones are angular with a spiked dark rim, a surprise is a box.
static func capsule(id: String) -> ImageTexture:
	var good := PowerUps.GOOD.has(id)
	var surprise := id == PowerUps.SURPRISE
	var w := int(GameSim.CAPSULE.x)
	var h := int(GameSim.CAPSULE.y)
	var fill := color_of(id)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var edge := mini(x, w - 1 - x)
			var from_middle := absf(y - (h - 1) * 0.5)
			var inset: float
			if surprise:
				inset = 4.0
			elif good:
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
				c = Color("fff8d0") if surprise else Color("d8ffe4") if good else (Color("ffb030") if x % 4 < 2 else OUTLINE)
			img.set_pixel(x, y, c)
	_stamp(img, id, Vector2i((w - 9) / 2, (h - 9) / 2 + 1), OUTLINE if surprise else Color.WHITE)
	return ImageTexture.create_from_image(img)


static func color_of(id: String) -> Color:
	if id == PowerUps.SURPRISE:
		return SURPRISE
	return GOOD if PowerUps.GOOD.has(id) else BAD


## Small icon for the timer list in the HUD.
static func badge(id: String) -> ImageTexture:
	var img := Image.create_empty(13, 13, false, Image.FORMAT_RGBA8)
	img.fill(color_of(id))
	_stamp(img, id, Vector2i(2, 2))
	return ImageTexture.create_from_image(img)


static func _stamp(img: Image, id: String, at: Vector2i, color: Color = Color.WHITE) -> void:
	for y in 9:
		var row: String = ICONS[id][y]
		for x in 9:
			if row[x] == "#":
				img.set_pixel(at.x + x, at.y + y, color)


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


## The family jokes: a huge picture instead of the ball, 34x34 pixels, about as round as the ball is.
static func joke_ball(id: String, piercing: bool) -> ImageTexture:
	var img := Image.create_empty(34, 34, false, Image.FORMAT_RGBA8)
	match id:
		"serial":
			for y in 34:
				for x in 17:
					var key := FACE[y][x]
					if key != ".":
						img.set_pixel(x, y, Color(FACE_COLORS[key]))
						img.set_pixel(33 - x, y, Color(FACE_COLORS[key]))
			# He looks to the side, one eyebrow up, with a shiny tooth.
			for x in range(21, 28):
				img.set_pixel(x, 10, Color(FACE_COLORS.k))
				img.set_pixel(x, 12, Color(FACE_COLORS.s))
			img.set_pixel(23, 15, Color(FACE_COLORS.w))
			img.set_pixel(23, 16, Color(FACE_COLORS.w))
			img.set_pixel(25, 15, Color(FACE_COLORS.e))
			img.set_pixel(25, 16, Color(FACE_COLORS.e))
			img.set_pixel(19, 25, Color("a8f0ff"))
		"windue":
			# Four waving panes in a black frame, falling apart into squares on the left.
			var panes: Array[Color] = [Color("e84828"), Color("48b038"), Color("2870e0"), Color("ffc820")]
			for x in 34:
				var wave := roundi(sin((x + 4) / 34.0 * TAU) * 2.5)
				for y in range(5, 29):
					var at := Vector2i(x, y + wave)
					if x < 10:
						# Loose squares get smaller towards the end.
						var part := (y - 5) % 6
						var column := x / 3
						if x % 3 < column + 1 and part >= 2 - column / 2 and part <= 2 + column and x > 0:
							img.set_pixelv(at, (panes[0] if y < 17 else panes[2]) if part % 5 != 0 else OUTLINE)
						continue
					var c := OUTLINE
					var inside := x > 11 and x < 32 and x != 21 and x != 22 and y > 6 and y < 27 and y != 16 and y != 17
					if inside:
						c = panes[int(x > 21) + 2 * int(y > 16)]
						if x in [12, 23] or y in [7, 18]:
							c = c.lightened(0.45)
						elif x in [20, 31] or y in [15, 26]:
							c = c.darkened(0.25)
					img.set_pixelv(at, c)
		"foerter":
			# A yellow folder with a sheet of paper inside.
			_bevel(img, Rect2i(2, 4, 14, 8), Color("f0c040"))
			_bevel(img, Rect2i(2, 7, 30, 22), Color("e0a830"))
			_bevel(img, Rect2i(5, 9, 24, 14), Color("fbfbff"))
			for x in range(8, 26):
				img.set_pixel(x, 11, Color("88a0d0"))
			_bevel(img, Rect2i(1, 13, 32, 17), Color("ffd860"))
			for y in range(15, 29):
				for x in range(3, 31):
					var depth := (y - 15) / 14.0 + (0.12 if (x + y) % 2 == 0 else 0.0)
					img.set_pixel(x, y, Color("ffe890").lerp(Color("f0b838"), clampf(roundf(depth * 4.0) / 4.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(_with_glow(img) if piercing else img)


static func _bevel(img: Image, rect: Rect2i, color: Color) -> void:
	img.fill_rect(rect, OUTLINE)
	img.fill_rect(rect.grow(-1), color.darkened(0.25))
	img.fill_rect(Rect2i(rect.position + Vector2i.ONE, rect.size - Vector2i(3, 3)), color.lightened(0.5))
	img.fill_rect(rect.grow(-2), color)


## An orange edge shows that this ball goes through blocks, like on the normal one.
static func _with_glow(img: Image) -> Image:
	var out := Image.create_empty(img.get_width() + 4, img.get_height() + 4, false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				out.fill_rect(Rect2i(x, y, 5, 5), Color("ff6a20"))
	out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(2, 2))
	return out


## Seamless clouds of mahogany air: dark red wood tones with a lighter, dithered edge.
static func mahogany_clouds(number: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 40 + number
	noise.frequency = 0.013
	noise.fractal_octaves = 3
	var size := Vector2i(320, 120)
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			# A cylinder in the noise makes the left and right edge meet.
			var turn := TAU * x / size.x
			var value := noise.get_noise_3d(cos(turn) * 51.0, sin(turn) * 51.0, y * 2.6) * 2.0
			value -= pow(absf(y / float(size.y) - 0.5) * 2.0, 3.0) * 1.2
			value += 0.06 if (x + y) % 2 == 0 else -0.06
			if value > 0.42:
				img.set_pixel(x, y, Color(0.11, 0.03, 0.025, 0.92))
			elif value > 0.24:
				img.set_pixel(x, y, Color(0.27, 0.08, 0.055, 0.85))
			elif value > 0.12:
				img.set_pixel(x, y, Color(0.5, 0.18, 0.11, 0.7))
	return ImageTexture.create_from_image(img)


## A splinter of mahogany in four positions, with light on its upper edge.
static func mahogany_splinters() -> Array[ImageTexture]:
	var colors := {"l": Color("c86040"), "d": Color("38100c")}
	return [_picture(["lllllll", "ddddddd"], colors), _picture(["....lll", "..lldd.", "llddd..", "dd....."], colors),
		_picture(["..ll", "..ld", ".ldd", ".ld.", "ldd.", "dd.."], colors), _picture(["lll....", "ddlll..", "..dddll", ".....dd"], colors)]


static func flame() -> ImageTexture:
	return _picture(["....r.....", "...rr..r..", "..roor.rr.", ".rooorror.", ".royooooor", "royyyoyoor", "royyyyyyor", ".royyyyor.", "..rrrrrr.."],
		{"r": Color("f04818"), "o": Color("ff9820"), "y": Color("fff080")})


static func rocket() -> ImageTexture:
	return _picture(["....kkk....", "...krrrk...", "..krrrrrk..", "..kwwwwwk..", "..kwbbwwk..", "..kwbbwwk..", ".kkwwwwwkk.", "krkwwwwwkrk", "krrkkkkkrrk", "kkk.yoy.kkk", "....yoy....", ".....y....."],
		{"k": OUTLINE, "r": Color("f03838"), "w": Color.WHITE, "b": Color("3080f0"), "y": Color("ffe040"), "o": Color("ff9020")})


static func _picture(rows: PackedStringArray, colors: Dictionary) -> ImageTexture:
	var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != ".":
				img.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(img)


static func heart() -> ImageTexture:
	var rows: PackedStringArray = [
		".kkk...kkk.", "krrrk.krrrk", "krwrrkrrrrk", "krwrrrrrrrk", "krrrrrrrrrk",
		".krrrrrrrk.", "..krrrrrk..", "...krrrk...", "....krk....", ".....k....."]
	var colors := {"k": OUTLINE, "r": Color("f03850"), "w": Color("ffc8d0")}
	return _picture(rows, colors)
