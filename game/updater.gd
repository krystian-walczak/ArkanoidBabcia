class_name Updater
extends Node
## Automatic updates from the GitHub releases page. The only networking code of the game: it asks which version
## is the newest and downloads it. It sends nothing about the player.
##
## 1. After the start, in the background: ask, download the zip, compare its checksum.
## 2. Unpack into the folder "aktualizacja" and start the new version once, hidden. It must report its own number.
## 3. When the game closes, swap the files. Never earlier: a running game still reads from its .exe.
##
## Every problem ends the update quietly and the game stays as it is. Photos and progress are never touched.

const SOURCE := "https://api.github.com/repos/krystian-walczak/ArkanoidBabcia/releases/latest"
const DOWNLOADS := "https://github.com/krystian-walczak/ArkanoidBabcia/releases/download/"
## For tests with a server on the same computer.
const LOCAL := "http://127.0.0.1:"
const FOLDER := "aktualizacja"
## A file with this name beside the .exe switches updates off.
const OFF_FILE := "bez_aktualizacji.txt"
const EXE := "ArkanoidBabcia.exe"
## The only files an update may replace. The first one is required.
const FILES: Array[String] = [EXE, "tapeta.exe", "CZYTAJ.txt", "LICENCJE.txt"]
const CHECK := "--update-check="
## The new version ends with this code if it works.
const CHECK_OK := 42
const CHECK_SECONDS := 60.0
const START_DELAY := 3.0
const MAX_ZIP := 300_000_000

enum Step { IDLE, ASKING, DOWNLOADING, UNPACKING, WAITING, CHECKING, READY, OFF }

var step := Step.IDLE
## The newer version, once it is known.
var version := ""
## True while a level is being played: the new version is then not started for its check, which could make the ball stutter.
var hold := false
## Why there is no update, for the log.
var reason := ""

var _source := SOURCE
var _downloads := DOWNLOADS
var _request: HTTPRequest
var _digest := ""
var _thread: Thread
var _process_id := -1
var _waited := 0.0


## For the settings screen.
func describe() -> String:
	return "Wersja %s" % current() + ("\nNowa gotowa: %s" % version if step == Step.READY else "")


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
static func read_release(text: String, downloads: String = DOWNLOADS) -> Dictionary:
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
		if not asset is Dictionary or asset.get("name") != "ArkanoidBabcia-%s.zip" % number:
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
	if OS.has_feature("editor") or "--bot" in args or "--no-update" in args or checked_version() != "" or FileAccess.file_exists(_exe().get_base_dir().path_join(OFF_FILE)):
		step = Step.OFF
		return
	for argument in args:
		if argument.begins_with("--update-from=" + LOCAL):
			_source = argument.trim_prefix("--update-from=")
			_downloads = LOCAL
	get_tree().create_timer(START_DELAY).timeout.connect(_ask)


func _exe() -> String:
	return OS.get_executable_path()


func _folder() -> String:
	return _exe().get_base_dir().path_join(FOLDER)


func _stop(why: String) -> void:
	reason = why
	step = Step.IDLE
	set_process(false)
	if _request:
		_request.queue_free()
		_request = null
	print("Update: ", why)
	if why != "up to date":
		_clean()


## Removes what an unfinished update left behind, but not the previous version.
func _clean() -> void:
	for file: String in FILES + (["nowa.zip"] as Array[String]):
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
	var release := read_release(body.get_string_from_utf8(), _downloads)
	if release.is_empty():
		_stop("unusable answer")
		return
	if not is_newer(release.version as String, current()):
		_stop("up to date")
		return
	_request.queue_free()
	_request = null
	version = release.version
	_digest = release.digest
	DirAccess.make_dir_recursive_absolute(_folder())
	_clean()
	step = Step.DOWNLOADING
	_request = _new_request(3600.0, MAX_ZIP)
	_request.download_chunk_size = 262144
	_request.download_file = _folder().path_join("nowa.zip")
	_request.request_completed.connect(_on_downloaded)
	if _request.request(release.url as String) != OK:
		_stop("the download did not start")


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_stop("the download failed (%d, %d)" % [result, code])
		return
	_request.queue_free()
	_request = null
	step = Step.UNPACKING
	_thread = Thread.new()
	_thread.start(_prepare.bind(_folder(), _digest), Thread.PRIORITY_LOW)
	set_process(true)


## Runs in the background.
static func _prepare(folder: String, digest: String) -> String:
	var zip := folder.path_join("nowa.zip")
	if FileAccess.get_sha256(zip) != digest:
		return "wrong checksum"
	var problem := unpack(zip, folder)
	DirAccess.remove_absolute(zip)
	return problem


func _process(delta: float) -> void:
	if step == Step.UNPACKING and not _thread.is_alive():
		var problem: String = _thread.wait_to_finish()
		_thread = null
		if problem != "":
			_stop(problem)
			return
		step = Step.WAITING
	elif step == Step.WAITING and not hold:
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
		elif _waited > CHECK_SECONDS:
			_end_check()
			_stop("the new version hangs")


## Only ever ends the process started here.
func _end_check() -> void:
	if _process_id > 0 and OS.is_process_running(_process_id):
		OS.kill(_process_id)
	_process_id = -1


func _exit_tree() -> void:
	if _request:
		_request.cancel_request()
	if _thread:
		_thread.wait_to_finish()
	_end_check()
	if step == Step.READY:
		print("Update: installed" if swap(_folder(), _exe()) else "Update: could not replace the files")
	elif step != Step.OFF and step != Step.IDLE:
		_clean()
