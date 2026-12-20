extends Node

# Short, locally synthesised samples. Keep match randomness independent of audio.
const RATE := 22050
const STEP := TAU / RATE
const COLOURS := {
	"pass": [0.21, 158.0, 0.20],
	"shoot": [0.37, 120.0, 0.27],
	"save": [0.33, 95.0, 0.52],
	"hit": [0.34, 78.0, 0.38],
	"crate": [0.26, 66.0, 0.16],
}
var _rng := RandomNumberGenerator.new()
var _samples := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}

func _ready() -> void:
	_rng.seed = 5150
	for key in COLOURS:
		var args: Array = COLOURS[key]
		_samples[key] = _impact(args[0], args[1], args[2])
	for key in ["gull", "click", "skill", "whistle", "horn"]:
		_samples[key] = _call(key)
	_samples["goal"] = _stand(true)
	for i in 10:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	var bed := AudioStreamPlayer.new()
	bed.stream = _stand(false)
	bed.volume_db = -18.0
	add_child(bed)
	bed.play()

func play(cue: String) -> void:
	if not _samples.has(cue):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(cue, -500)) < (160 if cue == "hit" else 55):
		return
	_last[cue] = now
	# Reserve a dedicated voice for goal celebrations.
	var player := _voices[0]
	if cue != "goal":
		player = _voices[_next + 1]
		_next = (_next + 1) % (_voices.size() - 1)
	player.stream = _samples[cue]
	player.pitch_scale = _rng.randf_range(0.94, 1.06) if COLOURS.has(cue) or cue == "gull" else 1.0
	player.volume_db = -5.0 if cue in ["shoot", "goal", "hit"] else -8.0
	if cue in ["crate", "horn"]:
		player.volume_db = -13.0
	player.play()

func _sample(frames: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(frames.size() * 2)
	for i in frames.size():
		bytes.encode_s16(2 * i, int(clampf(frames[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = frames.size()
	return wav

func _impact(length: float, base: float, noise: float) -> AudioStreamWAV:
	var frames := PackedFloat32Array()
	frames.resize(roundi(length * RATE))
	var phase := 0.0
	var low := 0.0
	for i in frames.size():
		var t := float(i) / RATE
		var progress := t / length
		phase += base * STEP * (0.75 + 2.5 * exp(-100.0 * t))
		low += 0.62 * (_rng.randf_range(-1.0, 1.0) - low)
		var thud := (0.68 * sin(phase) + 0.15 * sin(phase * 2.18)) * exp(-7.0 * progress)
		var slap := low * noise * (exp(-13.0 * progress) + 0.46 * exp(-4.0 * progress))
		frames[i] = 0.73 * (thud + slap) * minf(1.0, t * 1100.0)
		if i >= 1470:
			frames[i] += frames[i - 1470] * 0.13
	return _sample(frames)

func _call(cue: String) -> AudioStreamWAV:
	var length: float = {"click": 0.10, "whistle": 0.68, "gull": 0.77, "skill": 0.43, "horn": 1.1}[cue]
	var frames := PackedFloat32Array()
	frames.resize(roundi(length * RATE))
	var phase := 0.0
	var low := 0.0
	for i in frames.size():
		var t := float(i) / RATE
		var result := 0.0
		match cue:
			"gull":
				var pulse := fmod(t, 0.34) / 0.34
				var f := 720.0 + 560.0 * sin(PI * pow(pulse, 0.65)) - 315.0 * t
				phase += STEP * (f + 24.0 * sin(195.0 * t) + _rng.randf_range(-70, 70))
				var cry := 0.38 * sin(phase) + 0.17 * sin(2.0 * phase) + 0.1 * sin(3.0 * phase)
				if t < 0.68:
					result = cry * minf(1.0, pulse * 13.0) * pow(1.0 - pulse, 1.15)
			"whistle":
				var env := minf(1.0, t * 55.0) * clampf((0.41 - t) * 26.0, 0.0, 1.0)
				phase += STEP * (2030.0 + 330.0 * env + 17.0 * sin(213.0 * t))
				result = env * (0.17 * sin(phase) + 0.09 * sin(1.014 * phase) + 0.046 * sin(2.0 * phase))
			"skill":
				low += 0.29 * (_rng.randf_range(-1.0, 1.0) - low)
				phase += STEP * (240.0 + 1900.0 * t)
				result = (0.37 * sin(phase) + 0.19 * sin(phase * 1.5) + low * 0.36) * sin(PI * t / length) * exp(-6.0 * t)
			"horn": # a ship far away
				phase += STEP * 98.0
				result = (0.3 * sin(phase) + 0.1 * sin(2.0 * phase)) * minf(1.0, t * 6.0) * minf(1.0, (length - t) * 3.0)
			"click":
				phase += STEP * (732.0 if t < 0.032 else 1100.0)
				result = 0.40 * sin(phase) * exp(-51.0 * t)
		if i >= 2150:
			result += 0.19 * frames[i - 2150]
		frames[i] = result * minf(1.0, (length - t) * 75.0)
	return _sample(frames)

func _stand(cheer: bool) -> AudioStreamWAV:
	# Overlapping noise bands evoke a distant crowd under the closer stadium horn.
	var frames := PackedFloat32Array()
	var length := 2.75 if cheer else 5.0
	frames.resize(roundi(length * RATE))
	var low := 0.0
	var mid := 0.0
	var near := 0.0
	var horn_phase := 0.0
	var notes := PackedFloat32Array([293.66, 369.99, 440.0, 587.33])
	for i in frames.size():
		var t := float(i) / RATE
		var n := _rng.randf_range(-1.0, 1.0)
		low += 0.058 * (n - low)
		mid += 0.23 * (n - mid)
		near += 0.44 * (n - near)
		var crowd := (mid - low) * 1.05 + 0.31 * (near - mid)
		var sway := 0.78 + 0.12 * sin(t * 4.1) + 0.07 * sin(t * 8.2)
		var horn := 0.0
		if cheer:
			sway *= minf(t * 7.0, 1.0) * minf(1.0, (length - t) * 0.64)
			var k := t - 0.09
			if k > 0.0 and k < 1.44:
				var idx := mini(3, int(k / 0.14))
				var since := k - idx * 0.14
				horn_phase += notes[idx] * STEP
				var tone := sin(horn_phase) + 0.4 * sin(2 * horn_phase) + 0.38 * sin(horn_phase * 1.5)
				horn = tone * 0.23 * (clampf((0.14 - since) * 140.0, 0.0, 1.0) if idx < 3 else 1.0) * minf(1.0, since * 125.0) * exp(-4.6 * since)
		else:
			sway *= minf(1.0, minf(t, length - t) * 110.0)
		frames[i] = crowd * sway + horn
	return _sample(frames, not cheer)
