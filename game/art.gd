class_name Art
extends RefCounted
## Draws the pixel art in code: bevelled, dithered 16-bit style sprites.

const OUTLINE := Color("0a0a18")


static func brick(color: Color) -> ImageTexture:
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
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func paddle(width: int) -> ImageTexture:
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
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func ball(radius: float) -> ImageTexture:
	var size := ceili(radius) * 2 + 4
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var middle := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5) - middle
			if p.length() <= radius:
				var shade := p.dot(Vector2(0.7, 0.7)) / radius
				img.set_pixel(x, y, Color("ffd860") if shade > 0.45 else (Color("fff2b0") if shade > 0.05 else Color.WHITE))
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
