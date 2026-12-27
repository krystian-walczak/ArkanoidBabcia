extends SceneTree
## Draws the logo, a yellow tulip made of bricks with a ball and a paddle: assets/logo.png for the menu, assets/icon.png
## and the two layers of the Android icon, which the system cuts to a circle or another shape.
## Run: godot --headless --path . --script res://tools/make_logo.gd, then --import.

const SIZE := 64
const BRICK := Vector2i(8, 5)
const INK := Color("0a0a18")
## l, y and o are the light, middle and dark yellow petals, g and d the stem and the leaves.
const COLORS: Dictionary[String, Color] = {"l": Color("fff08c"), "y": Color("ffd83a"), "o": Color("ffbb1c"), "g": Color("3cc050"), "d": Color("25933c")}
const TULIP: Array[String] = [
	"o.l.o",
	"oylyo",
	"oylyo",
	"oylyo",
	".yly.",
	"..g..",
	"..g..",
	"d.g.d",
	"ddgdd",
	".dgd.",
]


func _initialize() -> void:
	var logo := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var corner := Vector2i((SIZE - TULIP[0].length() * BRICK.x) / 2, 2)
	for y in TULIP.size():
		for x in TULIP[y].length():
			if TULIP[y][x] != ".":
				_box(logo, Rect2i(corner + Vector2i(x, y) * BRICK, BRICK - Vector2i.ONE), COLORS[TULIP[y][x]])
	_ball(logo, Vector2(54.5, 30.5), 4.6)
	_box(logo, Rect2i(13, 55, 38, 7), Color("a9bddf"))
	_box(logo, Rect2i(13, 55, 8, 7), Color("e8485a"))
	_box(logo, Rect2i(43, 55, 8, 7), Color("e8485a"))
	_outline(logo)
	print("logo: ", error_string(logo.save_png("res://assets/logo.png")))

	var icon := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			# Stepped corners like on an old console.
			if mini(x, SIZE - 1 - x) + mini(y, SIZE - 1 - y) >= 5:
				icon.set_pixel(x, y, Color("2a3f86").lerp(Color("18204c"), floorf(y / 8.0) / 7.0))
	icon.blend_rect(logo, Rect2i(0, 0, SIZE, SIZE), Vector2i.ZERO)
	icon.resize(256, 256, Image.INTERPOLATE_NEAREST)
	print("icon: ", error_string(icon.save_png("res://assets/icon.png")))
	# Only the middle 264 of 432 pixels are always visible.
	var layer := Image.create_empty(432, 432, false, Image.FORMAT_RGBA8)
	var large := logo.duplicate() as Image
	large.resize(SIZE * 3, SIZE * 3, Image.INTERPOLATE_NEAREST)
	layer.blit_rect(large, Rect2i(Vector2i.ZERO, large.get_size()), (layer.get_size() - large.get_size()) / 2)
	print("android foreground: ", error_string(layer.save_png("res://assets/android_foreground.png")))
	for y in 432:
		layer.fill_rect(Rect2i(0, y, 432, 1), Color("2a3f86").lerp(Color("18204c"), floorf(y / 54.0) / 7.0))
	print("android background: ", error_string(layer.save_png("res://assets/android_background.png")))
	quit()


## A block with a light edge above and on the left and a dark one below and on the right.
func _box(img: Image, rect: Rect2i, color: Color) -> void:
	img.fill_rect(rect, color.darkened(0.3))
	img.fill_rect(Rect2i(rect.position, rect.size - Vector2i.ONE), color.lightened(0.45))
	img.fill_rect(Rect2i(rect.position + Vector2i.ONE, rect.size - Vector2i(2, 2)), color)


func _ball(img: Image, center: Vector2, radius: float) -> void:
	for y in SIZE:
		for x in SIZE:
			var from := Vector2(x + 0.5, y + 0.5) - center
			if from.length() <= radius:
				img.set_pixel(x, y, Color.WHITE if (from + Vector2(1, 1)).length() < radius * 0.75 else Color("b4c0dc"))


## Fills the gaps between the bricks and draws a dark line around everything.
func _outline(img: Image) -> void:
	var before := img.duplicate() as Image
	for y in SIZE:
		for x in SIZE:
			if before.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				var p := Vector2i(x, y) + d
				if Rect2i(0, 0, SIZE, SIZE).has_point(p) and before.get_pixelv(p).a > 0.0:
					img.set_pixel(x, y, INK)
					break
