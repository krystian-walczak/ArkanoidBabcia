extends SceneTree
## Makes the robot voice in assets/voices from core/voice_lines.gd. Needs eSpeak NG on this computer,
## the game itself does not. Run, then import:
## godot --headless --path . --script res://tools/make_voices.gd [-- C:/path/espeak-ng.exe]

const ESPEAK := "C:/Program Files/eSpeak NG/espeak-ng.exe"
const RATE := 22050
## A line that comes closer than this to its longest time is spoken again, faster.
const RESERVE := 0.08
const GAP := 0.012
## eSpeak pitch and the frequency of the ring modulator: bright and quick, or low and gloomy.
const CHEERFUL := {"pitch": 62, "speed": 165, "ring": 70.0, "bend": 1.06}
const GLOOMY := {"pitch": 22, "speed": 150, "ring": 42.0, "bend": 0.9}
## Share of the robot effect. Clear words matter more.
const RING := 0.38
const LEVELS := 90.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var espeak := args[0] if args.size() > 0 else ESPEAK
	DirAccess.make_dir_recursive_absolute("res://assets/voices")
	var temp := OS.get_cache_dir().path_join("robot_voice_%d.wav" % OS.get_process_id())
	var list := OS.get_cache_dir().path_join("robot_voice_%d.txt" % OS.get_process_id())
	var failed := 0
	for id in VoiceLines.TEXT:
		var style := CHEERFUL if VoiceLines.cheerful(id) else GLOOMY
		# A file keeps Polish letters safe from the console's code page.
		var text := FileAccess.open(list, FileAccess.WRITE)
		text.store_string(VoiceLines.TEXT[id])
		text.close()
		var speed: int = style.speed
		var samples := PackedFloat32Array()
		while speed <= 260:
			var output := []
			if OS.execute(espeak, ["-v", "pl", "-b", "1", "-s", str(speed), "-p", str(style.pitch), "-a", "150", "-w", temp, "-f", list], output, true) != 0:
				print("FAILED: %s %s" % [id, output])
				break
			samples = _trim(_read(temp))
			if samples.size() / float(RATE) / float(style.bend) <= VoiceLines.max_seconds(id) - RESERVE:
				break
			speed += 8
		if samples.is_empty():
			failed += 1
			continue
		samples = _robot(_bend(samples, style.bend), style.ring)
		_save(id, samples)
		print("%s: %.2f s, speed %d" % [id, samples.size() / float(RATE), speed])
	DirAccess.remove_absolute(temp)
	DirAccess.remove_absolute(list)
	print("%d of %d lines made" % [VoiceLines.TEXT.size() - failed, VoiceLines.TEXT.size()])
	quit(mini(failed, 1))


func _read(path: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var wav := AudioStreamWAV.load_from_file(path)
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS or wav.mix_rate != RATE or wav.stereo:
		return out
	out.resize(wav.data.size() / 2)
	for i in out.size():
		out[i] = wav.data.decode_s16(i * 2) / 32768.0
	return out


## Cuts the silence at both ends.
func _trim(samples: PackedFloat32Array) -> PackedFloat32Array:
	var first := 0
	var last := samples.size() - 1
	while first < last and absf(samples[first]) < 0.012:
		first += 1
	while last > first and absf(samples[last]) < 0.012:
		last -= 1
	return samples.slice(maxi(first - int(GAP * RATE), 0), mini(last + int(GAP * RATE) * 2, samples.size()))


## Plays faster or slower, which moves the whole voice up or down.
func _bend(samples: PackedFloat32Array, factor: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(samples.size() / factor))
	for i in out.size():
		var at := i * factor
		var k := int(at)
		out[i] = lerpf(samples[k], samples[mini(k + 1, samples.size() - 1)], at - k)
	return out


## Ring modulation, a short metal echo and coarse steps, mixed with the clean voice.
func _robot(samples: PackedFloat32Array, ring: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(samples.size())
	var echo := int(0.009 * RATE)
	var peak := 0.001
	for i in samples.size():
		var value := lerpf(samples[i], samples[i] * sin(TAU * ring * i / RATE) * 1.4, RING)
		if i >= echo:
			value += samples[i - echo] * 0.3
		out[i] = value
		peak = maxf(peak, absf(value))
	var fade := int(0.01 * RATE)
	for i in out.size():
		# Gentle compression keeps quiet consonants audible.
		var value := tanh(out[i] / peak * 2.0) / tanh(2.0)
		value = roundf(value * LEVELS) / LEVELS
		out[i] = value * 0.8 * minf(minf(i, out.size() - 1 - i) / fade, 1.0)
	return out


func _save(id: String, samples: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -0.95, 0.95) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.save_to_wav(VoiceLines.file(id))
