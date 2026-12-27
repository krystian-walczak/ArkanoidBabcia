class_name Sfx
extends Node
## Plays the generated sound effects with a slight random pitch.

const IDS: Array[String] = ["paddle", "wall", "launch", "lost", "fail", "click", "win",
	"good", "bad", "warning", "laser", "life", "steam", "combo", "shrink"]
## At most this many material sounds may start within BUSY_TIME, or a big chain becomes noise.
const MAX_AT_ONCE := 4
const BUSY_TIME := 90
## All sounds except the voice, so they can be quieter while the robot speaks.
const BUS := "Effects"
const DUCK_SPEED := 40.0

var tuning: Tuning
## The player's own setting, from 0 to 1.
var volume := 1.0
var voice_on := true
var _recent: Array[int] = []
var _players: Dictionary[String, AudioStreamPlayer] = {}
var _voice := AudioStreamPlayer.new()
var _voices: Dictionary[String, AudioStream] = {}
var _duck := 0.0


func _ready() -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	var ids := IDS.duplicate()
	for id: String in Materials.TABLE:
		ids.append("m_" + id)
	for id in ids:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/sounds/%s.wav" % id)
		player.max_polyphony = 4
		player.bus = BUS
		add_child(player)
		_players[id] = player
	for id in VoiceLines.TEXT:
		if id not in VoiceLines.NOT_RECORDED:
			_voices[id] = load(VoiceLines.file(id))
	add_child(_voice)


func _process(delta: float) -> void:
	# Down at once, back up smoothly.
	var wanted := -tuning.voice_duck if _voice.playing else 0.0
	var next := wanted if wanted < _duck else move_toward(_duck, wanted, DUCK_SPEED * delta)
	if next != _duck:
		_duck = next
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), _duck)


## The robot says one line at a time: a new one replaces the old one.
func speak(id: String) -> void:
	if not voice_on or tuning.voice_volume * volume <= 0.0:
		return
	if not _voices.has(id):
		# The line before would name the wrong thing.
		_voice.stop()
		return
	_voice.stream = _voices[id]
	_voice.volume_db = linear_to_db(tuning.voice_volume * volume)
	_voice.play()


func stop_voice() -> void:
	_voice.stop()


## The line being spoken, or "".
func speaking() -> String:
	return _voices.find_key(_voice.stream) if _voice.playing else ""


## The sound of a block. Each step of a chain is one semitone higher, up to an octave.
func play_block(id: String, step: int, softer: bool) -> void:
	var now := Time.get_ticks_msec()
	while not _recent.is_empty() and now - _recent[0] > BUSY_TIME:
		_recent.pop_front()
	if _recent.size() >= MAX_AT_ONCE:
		return
	_recent.append(now)
	play("m_" + id, step == 0, pow(2.0, clampi(step - 1, 0, 12) / 12.0) * (0.85 if softer else 1.0))


func play(id: String, vary: bool = false, pitch: float = 1.0) -> void:
	if tuning.sound_volume * volume <= 0.0:
		return
	var player := _players[id]
	player.volume_db = linear_to_db(tuning.sound_volume * volume)
	player.pitch_scale = pitch + (randf_range(-1, 1) * tuning.pitch_variation if vary else 0.0)
	player.play()
