class_name Updater
extends Node
## Automatic updates from the GitHub releases page. The only networking code of the game: it asks which version
## is the newest and downloads it. It sends nothing about the player.
##
## 1. After the start, in the background: ask. A newer version is only announced, the player decides (accept).
## 2. Download the zip, compare its checksum, unpack into the folder "aktualizacja" and start the new version once,
##    hidden. It must report its own number.
## 3. The game closes, swaps the files and starts again. Never swap earlier: a running game still reads from its .exe.
##
## On Android step 2 only downloads the package and compares its checksum. Then the system asks the player and installs it.
## It refuses a package that was signed with another key or has a lower version/code. The download is kept until the
## game is up to date, because Android may close the game when the player allows it to install something.
##
## Every problem leaves the game as it is. Photos and progress are never touched.

signal found
signal failed
## Time to close the game. It starts again by itself.
signal ready_to_restart
## Android: the package is ready and the system has been asked to install it.
signal installing

const SOURCE := "https://api.github.com/repos/krystian-walczak/ArkanoidBabcia/releases/latest"
const DOWNLOADS := "https://github.com/krystian-walczak/ArkanoidBabcia/releases/download/"
## For tests with a server on the same computer.
const LOCAL := "http://127.0.0.1:"
const FOLDER := "aktualizacja"
const ZIP := "nowa.zip"
const PACKAGE := "nowa.apk"
## A file with this name beside the .exe switches updates off.
const OFF_FILE := "bez_aktualizacji.txt"
const EXE := "ArkanoidBabcia.exe"
## The only files an update may replace. The first one is required.
const FILES: Array[String] = [EXE, "tapeta.exe", "CZYTAJ.txt", "LICENCJE.txt"]
const CHECK := "--update-check="
## The new version ends with this code if it works.
const CHECK_OK := 42
const CHECK_SECONDS := 60.0
const START_DELAY := 0.3
## Passed to the old version when the files could not be swapped, so it can say so.
const FAILED := "--update-failed"
## For tests: accept the update without a click and close the game when there is nothing left to do.
const AUTO := "--update-auto"
const MAX_ZIP := 300_000_000

enum Step { IDLE, ASKING, FOUND, DOWNLOADING, UNPACKING, CHECKING, READY, OFF }

var step := Step.IDLE
## The newer version, once it is known.
var version := ""
## Why there is no update, for the log.
var reason := ""

var _source := SOURCE
var _downloads := DOWNLOADS
var _request: HTTPRequest
var _digest := ""
var _url := ""
var _thread: Thread
var _process_id := -1
var _waited := 0.0
## The package of an earlier start is being looked at. If it is not the right one, it is downloaded again.
var _reusing := false


## For the settings screen.
func describe() -> String:
	return "Wersja %s" % current() + ("\nDostępna nowa: %s" % version if step == Step.FOUND or step == Step.READY else "")


static func current() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## The version that this start should only check, or "". See step 2.
static func checked_version() -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(CHECK):
			return argument.trim_prefix(CHECK)
	return ""


## "1.10.0" is newer than "1.9.2". Anything that is not three numbers is never newer.
static func is_newer(other: String, than: String) -> bool:
	var a := _numbers(other)
	var b := _numbers(than)
	if a.is_empty() or b.is_empty():
		return false
	for i in 3:
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


static func _numbers(text: String) -> Array[int]:
	var parts := text.trim_prefix("v").split(".")
	var result: Array[int] = []
	if parts.size() != 3:
		return result
	for part in parts:
		if not part.is_valid_int() or part.length() > 6 or int(part) < 0:
			return [] as Array[int]
		result.append(int(part))
	return result


## Reads GitHub's answer: {version, url, digest}, or an empty one if anything looks wrong.
static func read_release(text: String, downloads: String = DOWNLOADS, ending: String = "zip") -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var release: Dictionary = json.data
	if release.get("draft") == true or release.get("prerelease") == true or not release.get("tag_name") is String or not release.get("assets") is Array:
		return {}
	var number := (release.tag_name as String).trim_prefix("v")
	if _numbers(number).is_empty():
		return {}
	for asset: Variant in release.assets:
		if not asset is Dictionary or asset.get("name") != "ArkanoidBabcia-%s.%s" % [number, ending]:
			continue
		var url := str(asset.get("browser_download_url"))
		var digest := str(asset.get("digest"))
		if url.begins_with(downloads) and digest.begins_with("sha256:") and digest.length() == 71:
			return {"version": number, "url": url, "digest": digest.trim_prefix("sha256:").to_lower()}
	return {}


## Unpacks the listed files. An empty text means success.
static func unpack(zip: String, folder: String) -> String:
	var reader := ZIPReader.new()
	if reader.open(zip) != OK:
		return "the zip cannot be opened"
	var inside := reader.get_files()
	var problem := ""
	for file in FILES:
		var path := "ArkanoidBabcia/" + file
		if path not in inside:
			if file == EXE:
				problem = "the zip has no game"
			continue
		var bytes := reader.read_file(path)
		var out := FileAccess.open(folder.path_join(file), FileAccess.WRITE)
		if bytes.is_empty() or out == null or not out.store_buffer(bytes):
			problem = "cannot unpack %s" % file
			break
		out.close()
	reader.close()
	return problem


## Puts the new files into place. The old game stays in the update folder. True if the new version is in place.
static func swap(folder: String, exe: String) -> bool:
	var fresh := folder.path_join(EXE)
	var old := folder.path_join("poprzednia_wersja.old")
	if not FileAccess.file_exists(fresh):
		return false
	if FileAccess.file_exists(old) and DirAccess.remove_absolute(old) != OK:
		return false
	# Windows lets a running program be renamed, only not deleted.
	if DirAccess.rename_absolute(exe, old) != OK:
		return false
	if DirAccess.rename_absolute(fresh, exe) != OK:
		DirAccess.rename_absolute(old, exe)
		return false
	for file in FILES.slice(1):
		if FileAccess.file_exists(folder.path_join(file)):
			DirAccess.rename_absolute(folder.path_join(file), exe.get_base_dir().path_join(file))
	return true


func _ready() -> void:
	set_process(false)
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("editor") or "--bot" in args or "--no-update" in args or checked_version() != "" or FileAccess.file_exists(Platform.files_folder().path_join(OFF_FILE)):
		step = Step.OFF
		return
	# Windows may have held a file of the last attempt for a moment too long.
	if not Platform.installs_package():
		_clean()
	if FAILED in args:
		step = Step.OFF
		(func() -> void: failed.emit()).call_deferred()
		return
	for argument in args:
		if argument.begins_with("--update-from=" + LOCAL):
			_source = argument.trim_prefix("--update-from=")
			_downloads = LOCAL
	get_tree().create_timer(START_DELAY).timeout.connect(_ask)


func _exe() -> String:
	return OS.get_executable_path()


func _folder() -> String:
	return Platform.files_folder().path_join(FOLDER)


func _download_path() -> String:
	return _folder().path_join(PACKAGE if Platform.installs_package() else ZIP)


func _stop(why: String) -> void:
	reason = why
	var wanted := step in [Step.DOWNLOADING, Step.UNPACKING, Step.CHECKING]
	# The player may try again.
	step = Step.FOUND if wanted else Step.IDLE
	set_process(false)
	if _request:
		_request.queue_free()
		_request = null
	print("Update: ", why)
	if wanted:
		_clean()
		failed.emit()
	if AUTO in OS.get_cmdline_user_args():
		get_tree().quit()


## Starts the download that was announced.
func accept() -> void:
	if step != Step.FOUND:
		failed.emit()
		return
	DirAccess.make_dir_recursive_absolute(_folder())
	_reusing = Platform.installs_package() and FileAccess.file_exists(_download_path())
	if _reusing:
		_start_preparing()
	else:
		_download()


func _download() -> void:
	_clean()
	step = Step.DOWNLOADING
	_request = _new_request(3600.0, MAX_ZIP)
	_request.download_chunk_size = 262144
	_request.download_file = _download_path()
	_request.request_completed.connect(_on_downloaded)
	if _request.request(_url) != OK:
		_stop("the download did not start")


## Asks Android to install the downloaded package. The system shows its own questions and closes the game when it agrees.
func install() -> void:
	if step == Step.READY and OS.shell_open(_download_path()) != OK:
		step = Step.FOUND
		print("Update: Android cannot open the package")
		failed.emit()


## The player changed their mind. The update stays available.
func cancel() -> void:
	if step not in [Step.DOWNLOADING, Step.UNPACKING, Step.CHECKING]:
		return
	_abort()
	step = Step.FOUND
	set_process(false)
	_clean()
	print("Update: cancelled")


func _abort() -> void:
	if _request:
		_request.cancel_request()
		_request.queue_free()
		_request = null
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	_end_check()


## Between 0 and 1. The download is nearly all of the work.
func progress() -> float:
	if step == Step.DOWNLOADING and _request:
		return 0.95 * _request.get_downloaded_bytes() / maxf(_request.get_body_size(), 1.0) if _request.get_body_size() > 0 else 0.0
	return 0.95 if step in [Step.UNPACKING, Step.CHECKING] else (1.0 if step == Step.READY else 0.0)


## Removes what an unfinished update left behind, but not the previous version.
func _clean() -> void:
	for file: String in FILES + ([ZIP, PACKAGE] as Array[String]):
		if FileAccess.file_exists(_folder().path_join(file)):
			DirAccess.remove_absolute(_folder().path_join(file))


func _ask() -> void:
	step = Step.ASKING
	_request = _new_request(20.0, 2_000_000)
	_request.request_completed.connect(_on_answer)
	if _request.request(_source, ["Accept: application/vnd.github+json"]) != OK:
		_stop("no connection")


func _new_request(seconds: float, limit: int) -> HTTPRequest:
	var request := HTTPRequest.new()
	request.use_threads = true
	request.timeout = seconds
	request.body_size_limit = limit
	add_child(request)
	return request


func _on_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_stop("no answer (%d, %d)" % [result, code])
		return
	var release := read_release(body.get_string_from_utf8(), _downloads, "apk" if Platform.installs_package() else "zip")
	if release.is_empty():
		_stop("unusable answer")
		_clean()
		return
	if not is_newer(release.version as String, current()):
		_stop("up to date")
		_clean()
		return
	_request.queue_free()
	_request = null
	version = release.version
	_digest = release.digest
	_url = release.url
	step = Step.FOUND
	print("Update: %s is available" % version)
	found.emit()
	if AUTO in OS.get_cmdline_user_args():
		accept()


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_stop("the download failed (%d, %d)" % [result, code])
		return
	_request.queue_free()
	_request = null
	_start_preparing()


func _start_preparing() -> void:
	step = Step.UNPACKING
	_thread = Thread.new()
	_thread.start(_check_package.bind(_download_path(), _digest) if Platform.installs_package() else _prepare.bind(_folder(), _digest), Thread.PRIORITY_LOW)
	set_process(true)


## Runs in the background, like _prepare.
static func _check_package(path: String, digest: String) -> String:
	return "" if FileAccess.get_sha256(path) == digest else "wrong checksum"


## Runs in the background.
static func _prepare(folder: String, digest: String) -> String:
	var zip := folder.path_join(ZIP)
	if FileAccess.get_sha256(zip) != digest:
		return "wrong checksum"
	var problem := unpack(zip, folder)
	DirAccess.remove_absolute(zip)
	return problem


func _process(delta: float) -> void:
	if step == Step.UNPACKING and not _thread.is_alive():
		var problem: String = _thread.wait_to_finish()
		_thread = null
		if problem != "" and _reusing:
			_reusing = false
			set_process(false)
			_download()
			return
		if problem != "":
			_stop(problem)
			return
		if Platform.installs_package():
			step = Step.READY
			set_process(false)
			print("Update: %s is ready to install" % version)
			installing.emit()
			install()
			return
		_process_id = OS.create_process(_folder().path_join(EXE), ["--headless", "--", CHECK + version])
		if _process_id <= 0:
			_stop("the new version does not start")
			return
		step = Step.CHECKING
		_waited = 0.0
	elif step == Step.CHECKING:
		_waited += delta
		if not OS.is_process_running(_process_id):
			var code := OS.get_process_exit_code(_process_id)
			_process_id = -1
			if code != CHECK_OK:
				_stop("the new version failed its check (%d)" % code)
				return
			step = Step.READY
			set_process(false)
			print("Update: %s is ready" % version)
			ready_to_restart.emit()
		elif _waited > CHECK_SECONDS:
			_end_check()
			_stop("the new version hangs")


## Only ever ends the process started here.
func _end_check() -> void:
	if _process_id > 0 and OS.is_process_running(_process_id):
		OS.kill(_process_id)
	_process_id = -1


func _exit_tree() -> void:
	_abort()
	if step == Step.READY and not Platform.installs_package():
		# Asked before the swap, because Windows may follow the renamed file.
		var exe := _exe()
		var done := swap(_folder(), exe)
		print("Update: installed" if done else "Update: could not replace the files")
		var args := OS.get_cmdline_user_args()
		if not done:
			args.append(FAILED)
		OS.create_process(exe, PackedStringArray(["--"]) + args)
	elif step in [Step.DOWNLOADING, Step.UNPACKING, Step.CHECKING]:
		_clean()
