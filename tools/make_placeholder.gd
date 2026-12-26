extends SceneTree
## Draws the built-in placeholder photo. The icon comes from make_logo.gd. No real photos involved.
## Run: godot --headless --path . --script res://tools/make_placeholder.gd

const W := 1920
const H := 1080


func _initialize() -> void:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
	for y in H:
		for x in W:
			img.set_pixel(x, y, _scene(x, y))
	print("placeholder: ", error_string(img.save_png("res://assets/placeholder.png")))

	quit()


func _scene(x: int, y: int) -> Color:
	var p := Vector2(x, y)
	var c := Color("4f9be8").lerp(Color("ffe3b0"), clampf(y / 700.0, 0, 1))
	if p.distance_to(Vector2(1500, 230)) < 110:
		c = Color("fff2a0")
	if y > 560 + sin(x * 0.004) * 70:
		c = Color("6fae6a")
	if y > 700 + sin(x * 0.003 + 2.0) * 50:
		c = Color("3f8f4a").lerp(Color("2c6b38"), (y - 650) / 430.0)
	# House.
	if x > 220 and x < 720 and y > 470 and y < 830:
		c = Color("f4e0bc")
		if x > 420 and x < 520 and y > 640:
			c = Color("7a4a2c")
		if (absi(x - 320) < 45 or absi(x - 620) < 45) and absi(y - 600) < 45:
			c = Color("7ec4ee")
	if y > 300 and y <= 470 and absf(x - 470) < (y - 300) * 1.75:
		c = Color("b8443a")
	# Tree.
	if absi(x - 1650) < 28 and y > 600 and y < 860:
		c = Color("6b4527")
	if p.distance_to(Vector2(1650, 540)) < 150:
		c = Color("2f7d3c")
	# Family: grandma in the middle.
	for person: Array in [[930, 1.0, "3d6fc4", "5a3a22"], [1110, 0.92, "c8447c", "e6e6ea"], [1280, 0.68, "f0a030", "8a5a30"]]:
		var s: float = person[1]
		var feet := 960.0
		var head := Vector2(person[0], feet - 400 * s)
		if y < feet and y > head.y + 50 * s and absf(x - head.x) < 48 * s + (y - head.y) * 0.14:
			c = Color(person[2])
		if p.distance_to(head + Vector2(0, -12) * s) < 66 * s:
			c = Color(person[3])
		if p.distance_to(head + Vector2(0, 10) * s) < 52 * s:
			c = Color("f2c49c")
		for side: float in [-18.0, 18.0]:
			if p.distance_to(head + Vector2(side, 4) * s) < 6 * s:
				c = Color("2a2030")
		var mouth := p.distance_to(head + Vector2(0, 18) * s)
		if mouth > 18 * s and mouth < 23 * s and y > head.y + 26 * s:
			c = Color("a03040")
	return c
