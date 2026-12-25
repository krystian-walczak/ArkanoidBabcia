extends SceneTree
## Draws all levels into one picture for review.
## Run: godot --path . --script res://tools/contact_sheet.gd -- <output.png> [first level]
## Levels after 30 come from the generator.

const CELL := Vector2(660, 226)


class Sheet:
	extends Node2D

	## Kept as a member: textures must outlive _draw().
	var _art: Array[ImageTexture] = []

	func _draw() -> void:
		var args := OS.get_cmdline_user_args()
		var first := int(args[1]) if args.size() > 1 else 1
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(0, 0, CELL.x * 5, CELL.y * 6), Color("20284a"))
		for i in 30:
			var number := first + i
			var level := Level.load_file("res://data/levels/%02d.txt" % number) if number <= Generator.FIRST else Generator.make(number - 1, Tuning.new())
			var at := Vector2(i % 5, i / 5) * CELL + Vector2(18, 8)
			draw_rect(Rect2(at, Vector2(624, 208)), Color("2c3a5e"))
			var types := {}
			for type: String in level.types.values():
				types[type] = true
			types.erase("classic")
			draw_string(font, at + Vector2(8, 24), "%d. %s" % [number, level.title], HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
			draw_string(font, at + Vector2(330, 22), "%d bricks  %s" % [level.destructible_count(), ", ".join(types.keys())],
				HORIZONTAL_ALIGNMENT_RIGHT, 286, 17, Color("ffd23f"))
			var art := {}
			for y in level.rows.size():
				for x in Level.COLS:
					var key := level.rows[y][x]
					if key == ".":
						continue
					if not art.has(key):
						art[key] = BlockArt.texture(level.material(key), Materials.color_for(level.material(key), level.colors[key]))
						_art.append(art[key])
					draw_texture(art[key], at + Vector2(0, 36) + Vector2(x, y) * GameSim.CELL)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL * Vector2(5, 6))
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(Sheet.new())
	root.add_child(viewport)
	for i in 4:
		await process_frame
	print(error_string(viewport.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])))
	quit()
