extends SceneTree
## Saves pictures of the materials, their cards and the reactions.
## Run: godot --path . --script res://tests/block_screens.gd -- <output folder> 1920x1080

var _main: Node
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	_main = load("res://game/main.tscn").instantiate()
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	_main.pause_on_focus_loss = false
	_main.show_intros = false
	_main.save.path = "user://test_%d.json" % OS.get_process_id()
	_main.save.graphics = "simple" if OS.get_environment("GRAPHICS") == "simple" else "full"
	root.add_child(_main)
	root.position = Vector2i.ZERO
	root.size = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	await _shot("b1_menu", 0.6)
	_main._on_gm_command("test")
	await _shot("b2_all")
	for cell: Vector2i in _main.sim.destructible_cells():
		if _main.sim.bricks[cell].hits > 1:
			_main.sim.bricks[cell].hits -= 1 + cell.x % 2 if _main.sim.bricks[cell].hits > 2 else 1
	await _shot("b3_damaged")
	_main._on_gm_command("intro")
	await _shot("b4_intro")
	_main._on_gm_command("all_blocks")
	for page in 4:
		await _shot("b5_page%d" % (page + 1))
		_main._on_chosen("blocks_forward")
	# Chains in slow motion: time only moves when _advance() is called.
	_main.gm.game_speed = 0.0
	await _chain("c1_bombs", ["ggggggxx.....ccc", "ggggggxxxx..xccc", "bbccccc..xxxx.cc"], Vector2i(8, 1), [0.06, 0.25, 0.3])
	await _chain("c2_electric", ["...cccc.....sssscc", "..errrrr...ess..cc", "...rrrrr........cc", "...nnnn"], Vector2i(2, 1), [0.13, 0.12, 0.2])
	await _chain("c3_fire", ["Fwwwwwwx.", "wwiii.bb.f", ".wrrr....F"], Vector2i(0, 0), [0.2, 0.3, 0.45])
	await _chain("c4_rocket", ["cccc", "cggc", "cccc", "....", ".fB.", "wwww"], Vector2i(1, 4), [0.2, 0.2])
	_main.sandbox.fill_random(3, Materials.all())
	_main.sandbox.hit(Vector2i(13, 7))
	_main._show_message("", true)
	for i in 4:
		_main.sandbox.hit(_main.sim.bricks.keys()[40 + i * 50])
		_advance(0.15)
		await _shot("c5_full%d" % (i + 1), 0.05)
	DirAccess.remove_absolute(_main.save.path)
	quit()


const KEYS := {"c": "classic", "w": "wood", "n": "concrete", "s": "steel", "g": "glass", "b": "balloon", "i": "ice",
	"x": "explosive", "f": "firework", "e": "electric", "r": "water", "F": "fire", "B": "bell"}


func _chain(id: String, rows: Array, start: Vector2i, times: Array) -> void:
	_main._on_gm_command("sandbox")
	for y in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != ".":
				_main.sandbox.put(Vector2i(x + 4, y + 3), KEYS[rows[y][x]])
	_main.sandbox.hit(start + Vector2i(4, 3))
	for i in times.size():
		_advance(times[i])
		await _shot("%s_%d" % [id, i + 1], 0.05)


func _advance(seconds: float) -> void:
	for i in roundi(seconds * 120.0):
		_main._play(1.0 / 120.0)
		_main.view.animate(1.0 / 120.0)


func _shot(id: String, wait: float = 0.25) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(id + ".png"))
