extends SceneTree
## Checks that the input actions exist and the main scene loads.
## Exits with code 0 on success and 1 on failure.

const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"primary", &"pause"]


func _initialize() -> void:
	var failures: Array[String] = []
	for action in ACTIONS:
		if not InputMap.has_action(action):
			failures.append("missing input action: %s" % action)
		elif InputMap.action_get_events(action).is_empty():
			failures.append("no keys bound to: %s" % action)

	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene := load(path) as PackedScene
	if scene == null:
		failures.append("could not load main scene: %s" % path)
	else:
		var instance := scene.instantiate()
		if instance.get_script() == null:
			failures.append("main scene has no script")
		instance.free()

	for failure in failures:
		printerr("FAIL: ", failure)
	if failures.is_empty():
		print("SMOKE TEST PASSED")
	quit(0 if failures.is_empty() else 1)
