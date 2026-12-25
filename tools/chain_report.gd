extends SceneTree
## Prints the materials and the largest chain of each handmade level.
## Run: godot --headless --path . --script res://tools/chain_report.gd [-- first last]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 1 else 1
	var last := int(args[1]) if args.size() > 1 else 30
	for number in range(first, last + 1):
		var level := Level.load_file("res://data/levels/%02d.txt" % number)
		var used := {}
		var hits := 0
		for row in level.rows:
			for key in row:
				if key != ".":
					var id := level.material(key)
					used[id] = true
					hits += 0 if Materials.is_solid(id) else Materials.hits(id)
		if not level.errors.is_empty():
			print("%02d ERRORS: %s" % [number, ", ".join(level.errors)])
			continue
		var m := ChainCheck.measure(level)
		print("| %d | %s | %d | %d | %d | %.0f%% | %d at %s | %s |" % [number, level.title, level.destructible_count(), hits, m.best.length,
			m.best.share * 100.0, m.reachable.length, m.reachable.cell, ", ".join(used.keys())])
	quit()
