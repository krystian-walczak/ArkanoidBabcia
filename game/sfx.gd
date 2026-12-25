class_name Sfx
extends Node
## Plays the generated sound effects with a slight random pitch.

const IDS: Array[String] = ["paddle", "wall", "brick", "launch", "lost", "fail", "click", "win",
	"good", "bad", "warning", "laser", "tough", "solid", "explode", "life"]

var tuning: Tuning
## The player's own setting, from 0 to 1.
var volume := 1.0
var _players: Dictionary[String, AudioStreamPlayer] = {}


func _ready() -> void:
	for id in IDS:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/sounds/%s.wav" % id)
		player.max_polyphony = 4
		add_child(player)
		_players[id] = player


func play(id: String, vary: bool = false) -> void:
	if tuning.sound_volume * volume <= 0.0:
		return
	var player := _players[id]
	player.volume_db = linear_to_db(tuning.sound_volume * volume)
	player.pitch_scale = 1.0 + (randf_range(-1, 1) * tuning.pitch_variation if vary else 0.0)
	player.play()
