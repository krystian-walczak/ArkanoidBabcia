extends SceneTree
## Generates every sound effect with simple two-operator FM and noise.
## Run: godot --headless --path . --script res://tools/make_sounds.gd

const RATE := 44100


func _initialize() -> void:
	_save("paddle", _notes([[220, 0.0, 0.10]], 1.0, 2.0, 0.6))
	_save("wall", _notes([[330, 0.0, 0.05]], 2.0, 1.0, 0.35))
	_save("brick", _notes([[660, 0.0, 0.09], [990, 0.02, 0.09]], 2.0, 1.4, 0.5))
	_save("launch", _sweep(260, 620, 0.16, 0.5))
	_save("lost", _sweep(420, 90, 0.55, 0.6))
	_save("fail", _notes([[330, 0.0, 0.25], [262, 0.2, 0.25], [196, 0.4, 0.55]], 1.0, 1.5, 0.55))
	_save("click", _notes([[520, 0.0, 0.06]], 1.0, 1.0, 0.45))
	_save("win", _notes([[523, 0.0, 0.18], [659, 0.13, 0.18], [784, 0.26, 0.18], [1047, 0.39, 0.7],
		[784, 0.39, 0.7], [523, 0.39, 0.7]], 1.0, 1.8, 0.42))
	_save("good", _notes([[523, 0.0, 0.1], [784, 0.07, 0.18]], 1.0, 1.4, 0.5))
	_save("life", _notes([[523, 0.0, 0.1], [659, 0.08, 0.1], [784, 0.16, 0.1], [1047, 0.24, 0.3]], 1.0, 1.4, 0.45))
	_save("bad", _notes([[311, 0.0, 0.14], [220, 0.1, 0.24]], 1.5, 2.2, 0.5))
	_save("warning", _notes([[587, 0.0, 0.1], [587, 0.16, 0.1], [587, 0.32, 0.1]], 1.0, 1.0, 0.5))
	_save("laser", _sweep(880, 300, 0.12, 0.32))
	_save("tough", _notes([[440, 0.0, 0.07]], 3.0, 2.0, 0.45))
	_save("solid", _notes([[294, 0.0, 0.16]], 2.76, 2.4, 0.38))
	_save("explode", _boom(0.4, 0.55))
	quit()


## notes: [frequency, start, length] in Hz and seconds.
func _notes(notes: Array, ratio: float, index: float, gain: float) -> PackedFloat32Array:
	var length := 0.0
	for n: Array in notes:
		length = maxf(length, n[1] + n[2])
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	for n: Array in notes:
		var first := int(n[1] * RATE)
		var count := int(n[2] * RATE)
		for i in count:
			if first + i >= out.size():
				break
			var t := float(i) / RATE
			var fade := 1.0 - float(i) / count
			var phase := TAU * float(n[0]) * t
			out[first + i] += sin(phase + sin(phase * ratio) * index * fade) * fade * fade * minf(t * 500.0, 1.0) * gain
	return out


func _sweep(from: float, to: float, length: float, gain: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var phase := 0.0
	for i in out.size():
		var k := float(i) / out.size()
		phase += TAU * lerpf(from, to, k) / RATE
		out[i] = sin(phase + sin(phase * 2.0) * 0.8) * (1.0 - k) * minf(i / 90.0, 1.0) * gain
	return out


## Low-passed noise with a falling tone, soft enough not to startle.
func _boom(length: float, gain: float) -> PackedFloat32Array:
	var out := _sweep(150, 45, length, gain)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var noise := 0.0
	for i in out.size():
		var fade := 1.0 - float(i) / out.size()
		noise += (rng.randf_range(-1, 1) - noise) * 0.12
		out[i] += noise * fade * fade * gain * 1.6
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
	print(id, ": ", error_string(wav.save_to_wav("res://assets/sounds/%s.wav" % id)))
