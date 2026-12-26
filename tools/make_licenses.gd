extends SceneTree
## Writes the licence notices of Godot and its libraries. The game's font is our own. Called by build_release.ps1.
## Run: godot --headless --path . --script res://tools/make_licenses.gd -- <output file>


func _initialize() -> void:
	var text := "This game uses the Godot Engine (https://godotengine.org/license).\n\n" + Engine.get_license_text()
	text += "\n\n==== Components of the Godot Engine ====\n"
	for component: Dictionary in Engine.get_copyright_info():
		text += "\n%s\n" % component.name
		for part: Dictionary in component.parts:
			text += "  Copyright: %s\n  License: %s\n" % ["; ".join(part.copyright), part.license]
	var licenses := Engine.get_license_info()
	for id: String in licenses:
		text += "\n\n==== %s ====\n\n%s\n" % [id, licenses[id]]
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(text.replace("\r\n", "\n").replace("\n", "\r\n"))
	quit()
