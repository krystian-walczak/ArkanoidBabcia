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
	DirAccess.remove_absolute(_main.save.path)
	quit()


func _shot(id: String, wait: float = 0.25) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(id + ".png"))
