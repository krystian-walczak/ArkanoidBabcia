class_name Sfx
extends Node
## Plays the generated sound effects with a slight random pitch.

const IDS: Array[String] = ["paddle", "wall", "launch", "lost", "fail", "click", "win",
	"good", "bad", "warning", "laser", "life", "steam", "combo", "shrink"]
## At most this many material sounds may start within BUSY_TIME, or a big chain becomes noise.
const MAX_AT_ONCE := 4
const BUSY_TIME := 90

var tuning: Tuning
## The player's own setting, from 0 to 1.
var volume := 1.0
var _recent: Array[int] = []
var _players: Dictionary[String, AudioStreamPlayer] = {}


func _ready() -> void:
	var ids := IDS.duplicate()
	for id: String in Materials.TABLE:
		ids.append("m_" + id)
	for id in ids:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/sounds/%s.wav" % id)
		player.max_polyphony = 4
		add_child(player)
		_players[id] = player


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
