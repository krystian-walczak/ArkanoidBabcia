extends SceneTree
## Draws every material with its damage states, enlarged, in colour and in greyscale.
## Run: godot --path . --script res://tools/block_sheet.gd -- <output.png>

const CARD := Vector2(640, 206)


class Sheet:
	extends Node2D

	var _keep: Array[ImageTexture] = []

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, CARD * Vector2(4, 6)), Color("44587c"))
		var font := ThemeDB.fallback_font
		var ids := Materials.all()
		for i in ids.size():
			var id := ids[i]
			var at := Vector2(i % 4, i / 4) * CARD + Vector2(14, 8)
			var hits := Materials.hits(id)
			var text := "nie do rozbicia" if Materials.is_solid(id) else "trafienia: %d" % hits
			draw_string(font, at + Vector2(0, 24), "%d. %s" % [i + 1, Materials.TABLE[id].name], HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
			draw_string(font, at + Vector2(240, 24), text, HORIZONTAL_ALIGNMENT_RIGHT, 366, 18, Color("ffe070"))
			for damage in hits:
				var img := BlockArt.image(id, Color(Materials.TABLE[id].color as String), damage)
				_draw_image(img, at + Vector2(damage * 152, 38), 6)
				_draw_image(img, at + Vector2(damage * 152, 122), 1)
				var grey := img.duplicate() as Image
				grey.convert(Image.FORMAT_LA8)
				_draw_image(grey, at + Vector2(damage * 152 + 30, 122), 5)

	func _draw_image(img: Image, at: Vector2, factor: int) -> void:
		var t := ImageTexture.create_from_image(img)
		_keep.append(t)
		draw_texture_rect(t, Rect2(at, img.get_size() * factor), false)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CARD * Vector2(4, 6))
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(Sheet.new())
	root.add_child(viewport)
	for i in 4:
		await process_frame
	print(error_string(viewport.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])))
	quit()
