extends SceneTree
## Generates every sound effect with simple two-operator FM and noise.
## Run: godot --headless --path . --script res://tools/make_sounds.gd

const RATE := 44100


func _initialize() -> void:
	_save("paddle", _notes([[220, 0.0, 0.10]], 1.0, 2.0, 0.6))
	_save("wall", _notes([[330, 0.0, 0.05]], 2.0, 1.0, 0.35))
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
	_save("shrink", _mix([[_notes([[392, 0.0, 0.12], [523, 0.1, 0.22]], 1.0, 1.4, 0.4), 0.0], [_sweep(140, 260, 0.6, 0.35), 0.1]]))
	_save("steam", _noise(0.45, 0.7, 0.3))
	_save("combo", _notes([[784, 0.0, 0.1], [988, 0.07, 0.1], [1175, 0.14, 0.1], [1568, 0.21, 0.35], [1175, 0.21, 0.35]], 1.0, 1.4, 0.32))
	_materials()
	quit()


## One sound for each block material, named m_<material>.
func _materials() -> void:
	_save("m_classic", _notes([[660, 0.0, 0.09], [990, 0.02, 0.09]], 2.0, 1.4, 0.5))
	_save("m_plated", _mix([[_notes([[740, 0.0, 0.12], [1109, 0.0, 0.08]], 2.76, 1.8, 0.35), 0.0], [_noise(0.03, 0.8, 0.35), 0.0]]))
	_save("m_wood", _mix([[_notes([[196, 0.0, 0.10], [294, 0.0, 0.05]], 1.41, 1.6, 0.6), 0.0], [_noise(0.03, 0.25, 0.4), 0.0]]))
	_save("m_clay", _mix([[_noise(0.05, 0.6, 0.55), 0.0], [_noise(0.06, 0.4, 0.4), 0.05], [_notes([[520, 0.0, 0.04]], 1.7, 2.0, 0.3), 0.0]]))
	_save("m_concrete", _mix([[_boom(0.2, 0.55), 0.0], [_noise(0.06, 0.3, 0.35), 0.0]]))
	_save("m_steel", _notes([[587, 0.0, 0.28], [880, 0.0, 0.2]], 2.76, 2.6, 0.26))
	_save("m_glass", _mix([[_noise(0.08, 1.0, 0.3), 0.0], [_notes([[2637, 0.0, 0.12], [3520, 0.03, 0.14], [2093, 0.06, 0.16], [4186, 0.09, 0.14]], 1.5, 0.6, 0.22), 0.0]]))
	_save("m_balloon", _mix([[_noise(0.035, 0.8, 0.8), 0.0], [_sweep(700, 160, 0.08, 0.5), 0.0]]))
	_save("m_ice", _mix([[_noise(0.02, 1.0, 0.6), 0.0], [_noise(0.02, 1.0, 0.45), 0.035], [_noise(0.03, 1.0, 0.35), 0.06], [_notes([[1976, 0.0, 0.09]], 2.4, 1.2, 0.3), 0.0]]))
	_save("m_sand", _mix([[_noise(0.07, 0.35, 0.6), 0.0], [_noise(0.12, 0.2, 0.7), 0.05]]))
	_save("m_gummy", _mix([[_sweep(150, 420, 0.12, 0.55), 0.0], [_sweep(420, 260, 0.14, 0.4), 0.11]]))
	_save("m_honey", _mix([[_sweep(360, 110, 0.14, 0.6), 0.0], [_sweep(130, 260, 0.09, 0.45), 0.13]]))
	_save("m_explosive", _boom(0.4, 0.55))
	_save("m_firework", _mix([[_sweep(700, 2300, 0.32, 0.25), 0.0], [_boom(0.3, 0.5), 0.3], [_noise(0.25, 0.9, 0.2), 0.32]]))
	_save("m_electric", _buzz(0.22, 0.4))
	_save("m_water", _mix([[_noise(0.22, 0.3, 0.6), 0.0], [_sweep(420, 900, 0.07, 0.3), 0.04], [_sweep(500, 1100, 0.06, 0.25), 0.13]]))
	_save("m_fire", _swell(0.32, 0.7))
	_save("m_bell", _notes([[1319, 0.0, 0.9], [2637, 0.0, 0.5]], 3.5, 0.9, 0.3))
	_save("m_gold", _notes([[1976, 0.0, 0.08], [2637, 0.06, 0.1], [2349, 0.13, 0.08], [3136, 0.19, 0.22]], 2.0, 0.8, 0.32))
	_save("m_gift", _mix([[_noise(0.03, 0.7, 0.45), 0.0], [_noise(0.05, 0.5, 0.4), 0.05], [_noise(0.03, 0.8, 0.45), 0.12], [_noise(0.08, 0.6, 0.35), 0.17]]))
	_save("m_rainbow", _notes([[523, 0.0, 0.1], [659, 0.05, 0.1], [784, 0.1, 0.1], [1047, 0.15, 0.1], [1319, 0.2, 0.25]], 1.0, 1.3, 0.4))


## parts: [samples, start in seconds].
func _mix(parts: Array) -> PackedFloat32Array:
	var length := 0
	for p: Array in parts:
		length = maxi(length, int(p[1] * RATE) + (p[0] as PackedFloat32Array).size())
	var out := PackedFloat32Array()
	out.resize(length)
	for p: Array in parts:
		var samples: PackedFloat32Array = p[0]
		var first := int(p[1] * RATE)
		for i in samples.size():
			out[first + i] += samples[i]
	return out


## Fading noise. bright: 1 is hiss, 0.1 is a dull rumble.
func _noise(length: float, bright: float, gain: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(length * 1000.0 + bright * 77.0)
	var value := 0.0
	for i in out.size():
		var fade := 1.0 - float(i) / out.size()
		value += (rng.randf_range(-1, 1) - value) * bright
		out[i] = value * fade * fade * minf(i / 40.0, 1.0) * gain
	return out


## Noise that rises and falls, like a flame catching.
func _swell(length: float, gain: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var value := 0.0
	for i in out.size():
		var shape := sin(PI * pow(float(i) / out.size(), 0.6))
		value += (rng.randf_range(-1, 1) - value) * (0.08 + 0.25 * shape)
		out[i] = value * shape * gain * 1.4
	return out


## A crackling electric buzz.
func _buzz(length: float, gain: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var pitch := 110.0
	var phase := 0.0
	for i in out.size():
		if i % 500 == 0:
			pitch = rng.randf_range(90, 420)
		phase += pitch / RATE
		var fade := 1.0 - float(i) / out.size()
		out[i] = (fmod(phase, 1.0) * 2.0 - 1.0 + rng.randf_range(-0.4, 0.4)) * fade * minf(i / 60.0, 1.0) * gain * 0.7
	return out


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
