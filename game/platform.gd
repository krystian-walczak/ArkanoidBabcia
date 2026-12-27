class_name Platform
extends RefCounted
## The only place that knows on which system the game runs. Everything else asks here what is possible.
## The game is made for Windows; handhelds and phones with Android can do less: the system owns the window, installs the
## downloaded updates and hides the folder of the program.

## Start the project on Windows with "-- --mobile" to try the other branch. Tests set this directly.
static var mobile := OS.has_feature("mobile") or (OS.has_feature("editor") and "--mobile" in OS.get_cmdline_user_args())


## The game can swap its own .exe for a newer one.
static func updates_itself() -> bool:
	return not mobile


## An update is a whole new package. The game downloads it and the system installs it, after asking the player.
static func installs_package() -> bool:
	return mobile


## There is a window that can leave the full screen.
static func has_window() -> bool:
	return not mobile


## tapeta.exe is beside the game.
static func sets_wallpaper() -> bool:
	return not mobile


## The mouse is hidden and held in the window while playing. A finger must stay free.
static func captures_mouse() -> bool:
	return not mobile


## The player chooses a folder and the game copies the photos, because nobody can reach the game's own folder.
static func picks_photos() -> bool:
	return mobile


## Where saved photos go. Godot writes shared files in a way that Android refuses in Pictures, but allows in Download.
static func pictures_folder() -> String:
	return OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS if mobile else OS.SYSTEM_DIR_PICTURES)


## The name of that folder for the player.
static func pictures_name() -> String:
	return "Pobrane" if mobile else "Obrazy"


## Photos, tuning.cfg and gamemaster.txt: beside the .exe, or in the game's own folder where there is no .exe.
static func files_folder() -> String:
	return ProjectSettings.globalize_path("user://").trim_suffix("/") if mobile else OS.get_executable_path().get_base_dir()
