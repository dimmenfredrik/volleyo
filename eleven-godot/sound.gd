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
## Relic sounds and their volume in dB (see _relic_cue).
const RELIC_CUES := {"relic_pick": -9.0, "relic_rare": -11.0, "relic_boss": -7.0, "pay": -9.0,
	"sponge": -7.0, "armband": -6.0, "rabbit": -8.0, "relic_ready": -14.0, "cup": -6.0}
var _rng := RandomNumberGenerator.new()
var _samples := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
## The music and its volume in dB, made by tools/music/music.py and street.py. There is no crowd loop under
## it: steady noise is only hiss.
const SONGS := {"menu": -9.0, "match": -11.5}
var _songs := {}
var _song := "menu"
var _hush := false
var _thrill := 0.0
var _crowd := 0.0
var _hype := false
var _ultras := 0.0
var _layers := AudioStreamSynchronized.new()

func _ready() -> void:
	_rng.seed = 5150
	for key in COLOURS:
		var args: Array = COLOURS[key]
		_samples[key] = _impact(args[0], args[1], args[2])
	for key in ["gull", "click", "skill", "whistle", "horn"]:
		_samples[key] = _call(key)
	_samples["goal"] = _stand()
	for key in MAP_CUES:
		_samples[key] = _map_cue(key)
	for key in RELIC_CUES:
		_samples[key] = _relic_cue(key)
	for key in TRICK_CUES:
		_samples[key] = _trick_cue(key)
	for i in 10:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_layers.stream_count = 3 # the match song, the crowd and the ultras on top, always in step
	_layers.set_sync_stream(0, _loop("match"))
	_layers.set_sync_stream(1, _loop("crowd"))
	_layers.set_sync_stream(2, _loop("ultras"))
	_layers.set_sync_stream_volume(1, -80.0)
	_layers.set_sync_stream_volume(2, -80.0)
	for key in SONGS:
		var player := AudioStreamPlayer.new()
		player.stream = _layers if key == "match" else _loop(key)
		player.volume_linear = 0.0
		add_child(player)
		_songs[key] = player

func _loop(song: String) -> AudioStreamWAV:
	var wav: AudioStreamWAV = load("res://music/%s.wav" % song)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	return wav

## Which song is on ("menu" or "match"), and quieter while you wait (paused, or another window
## in front). The old one fades out as the new one fades in. thrill, 0 to 1, is how exciting the
## match is: the drums, claps and singing come up fast and sink back slowly.
## hype: the ultras sing (kick-off, goals, sudden death), see main.gd.
func music(song: String, hush := false, thrill := 0.0, hype := false) -> void:
	_song = song
	_hush = hush
	_thrill = 0.0 if hush else clampf(thrill, 0.0, 1.0)
	_hype = hype and not hush

func _process(dt: float) -> void:
	_crowd = move_toward(_crowd, _thrill, dt * (1.2 if _thrill > _crowd else 0.25))
	_ultras = move_toward(_ultras, 1.0 if _hype else 0.0, dt * (2.5 if _hype else 0.35))
	_layers.set_sync_stream_volume(1, linear_to_db(maxf(_crowd * 0.6 * (1.0 - 0.7 * _ultras), 0.0001)))
	_layers.set_sync_stream_volume(2, linear_to_db(maxf(_ultras, 0.0001)))
	for key in _songs:
		var player: AudioStreamPlayer = _songs[key]
		var want := 0.0
		if key == _song:
			want = db_to_linear(SONGS[key]) * (0.3 if _hush else 1.0)
			if not player.playing:
				player.play()
		player.volume_linear = move_toward(player.volume_linear, want, dt * 0.35)
		if player.playing and want == 0.0 and player.volume_linear == 0.0:
			player.stop()

## pitch: 0 for the cue's own; above 0 plays it at that pitch (the Tiki-taka pluck rises with the chain).
func play(cue: String, pitch := 0.0) -> void:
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
	if MAP_CUES.has(cue):
		player.volume_db = MAP_CUES[cue]
		player.pitch_scale = _rng.randf_range(0.96, 1.04) if cue in ["map_step", "map_hover"] else 1.0
	if cue in RELIC_CUES:
		player.volume_db = RELIC_CUES[cue]
	if cue in TRICK_CUES:
		player.volume_db = TRICK_CUES[cue]
	if pitch > 0:
		player.pitch_scale = pitch
	player.play()

func _sample(frames: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(frames.size() * 2)
	for i in frames.size():
		bytes.encode_s16(2 * i, int(clampf(frames[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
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

## The season map and its rooms (map_screen.gd), and their volume in dB.
const MAP_CUES := {"map_open": -9.0, "map_step": -9.0, "map_hover": -17.0, "chest": -8.0,
	"tent": -9.0, "life_lost": -6.0, "elite": -5.0}

func _map_cue(cue: String) -> AudioStreamWAV:
	var length: float = {"map_open": 1.15, "map_step": 0.26, "map_hover": 0.045, "chest": 1.0,
		"tent": 1.2, "life_lost": 1.0, "elite": 0.6}[cue]
	var frames := PackedFloat32Array()
	frames.resize(roundi(length * RATE))
	var phase := 0.0
	var phase2 := 0.0
	var low := 0.0
	var band := 0.0
	var bell := [0.0, 0.0, 0.0, 0.0]
	for i in frames.size():
		var t := float(i) / RATE
		var n := _rng.randf_range(-1.0, 1.0)
		low += 0.08 * (n - low)
		band += 0.5 * (n - band)
		var result := 0.0
		match cue:
			"map_open": # paper unrolling, crackles getting faster, then a soft horn swells
				var roll := clampf(t / 0.55, 0.0, 1.0)
				var crackle := (band - low) * (0.5 + 0.5 * sin(TAU * (9.0 + 26.0 * roll) * t))
				result = crackle * 0.32 * sin(PI * minf(1.0, t / 0.7)) * (1.0 - roll * 0.4)
				var swell := clampf((t - 0.25) / 0.6, 0.0, 1.0) * clampf((length - t) * 3.0, 0.0, 1.0)
				phase += STEP * 196.0
				phase2 += STEP * 293.7
				result += swell * (0.16 * sin(phase) + 0.05 * sin(2.0 * phase) + 0.1 * sin(phase2))
			"map_step": # a quill: two quick scratches
				var stroke := fmod(t, 0.12) / 0.12
				var env := sin(PI * stroke) * (1.0 if t < 0.24 else 0.0) * (1.0 - t * 2.4)
				result = (band - low * 0.6) * env * 0.42 * (0.7 + 0.3 * sin(TAU * 180.0 * t))
			"map_hover": # a tiny tick
				phase += STEP * 2400.0
				result = 0.3 * sin(phase) * exp(-120.0 * t)
			"chest": # a creaking lid, then coins
				if t < 0.45:
					phase += STEP * (120.0 + 140.0 * t + _rng.randf_range(-30, 30))
					var saw := fmod(phase / TAU, 1.0) * 2.0 - 1.0
					result = saw * 0.16 * sin(PI * t / 0.45) * (0.6 + 0.4 * sin(TAU * 31.0 * t))
				var k := t - 0.4
				if k > 0.0:
					for j in 4:
						var start := j * 0.09
						if k > start:
							bell[j] += STEP * [2637.0, 3136.0, 3951.0, 3520.0][j]
							result += 0.09 * sin(bell[j]) * exp(-9.0 * (k - start))
			"tent": # three soft bells, a little out of tune, with a shimmer
				for j in 3:
					var start := j * 0.18
					if t > start:
						bell[j] += STEP * [523.3, 622.3, 784.0][j] * (1.0 + 0.004 * sin(TAU * 5.0 * t))
						var e := exp(-3.2 * (t - start))
						result += e * (0.12 * sin(bell[j]) + 0.04 * sin(2.76 * bell[j]))
				result *= 0.8 + 0.2 * sin(TAU * 6.0 * t)
			"life_lost": # a low drum, then a whistle sliding down
				phase += STEP * (68.0 + 60.0 * exp(-30.0 * t))
				result = 0.55 * sin(phase) * exp(-7.0 * t)
				if t > 0.12:
					var w := t - 0.12
					phase2 += STEP * (700.0 - 300.0 * minf(1.0, w / 0.7))
					result += 0.14 * sin(phase2) * minf(1.0, w * 20.0) * clampf((0.82 - w) * 5.0, 0.0, 1.0)
			"elite": # two hits on a big drum
				for j in 2:
					var start := j * 0.2
					if t > start:
						var k := t - start
						bell[j] += STEP * (55.0 + 90.0 * exp(-40.0 * k))
						result += (0.6 - j * 0.2) * (sin(bell[j]) + low * 0.8 * exp(-30.0 * k)) * exp(-8.0 * k)
		frames[i] = result * minf(1.0, t * 800.0) * minf(1.0, (length - t) * 60.0)
	return _sample(frames)

func _stand() -> AudioStreamWAV:
	# A dark, soft swell of noise for the crowd under the closer stadium horn.
	var frames := PackedFloat32Array()
	var length := 2.75
	frames.resize(roundi(length * RATE))
	var low := 0.0
	var mid := 0.0
	var soft := 0.0
	var horn_phase := 0.0
	var notes := PackedFloat32Array([293.66, 369.99, 440.0, 587.33])
	for i in frames.size():
		var t := float(i) / RATE
		var n := _rng.randf_range(-1.0, 1.0)
		low += 0.058 * (n - low)
		mid += 0.23 * (n - mid)
		soft += 0.2 * (mid - low - soft) # takes the hiss off the top
		var sway := (0.78 + 0.12 * sin(t * 4.1) + 0.07 * sin(t * 8.2)) * minf(t * 7.0, 1.0) * minf(1.0, (length - t) * 0.64)
		var horn := 0.0
		var k := t - 0.09
		if k > 0.0 and k < 1.44:
			var idx := mini(3, int(k / 0.14))
			var since := k - idx * 0.14
			horn_phase += notes[idx] * STEP
			var tone := sin(horn_phase) + 0.4 * sin(2 * horn_phase) + 0.38 * sin(horn_phase * 1.5)
			horn = tone * 0.23 * (clampf((0.14 - since) * 140.0, 0.0, 1.0) if idx < 3 else 1.0) * minf(1.0, since * 125.0) * exp(-4.6 * since)
		frames[i] = soft * 1.3 * sway + horn
	return _sample(frames)

## Relic sounds, synthesised like the rest:
## relic_pick a bright two-note chime, relic_rare a rising sparkle, relic_boss a low ominous
## hit with a drone, pay a coin clink over a cloth swish, sponge a wet splash, armband a
## whoosh and a crowd swell, rabbit a magical rewind sweep, relic_ready a soft ping.
func _relic_cue(cue: String) -> AudioStreamWAV:
	var length: float = {"relic_pick": .7, "relic_rare": .9, "relic_boss": 1.5, "pay": .5,
		"sponge": .6, "armband": 1.4, "rabbit": 1.2, "relic_ready": .45, "cup": 3.4}[cue]
	var frames := PackedFloat32Array()
	frames.resize(roundi(length * RATE))
	var phase := 0.0
	var phase2 := 0.0
	var low := 0.0
	var mid := 0.0
	for i in frames.size():
		var t := float(i) / RATE
		var n := _rng.randf_range(-1.0, 1.0)
		low += 0.05 * (n - low)
		mid += 0.3 * (n - mid)
		var result := 0.0
		match cue:
			"relic_pick": # E6 then B6, bell-like
				var note := 1318.5 if t < .09 else 1975.5
				var k := t if t < .09 else t - .09
				phase += STEP * note
				result = (0.3 * sin(phase) + 0.12 * sin(2.76 * phase) + 0.06 * sin(5.4 * phase)) * exp(-5.0 * k) * minf(1.0, k * 400.0)
			"relic_rare": # a quick arpeggio up, each note a glassy tick
				var notes := [1046.5, 1318.5, 1568.0, 2093.0, 2637.0]
				var idx := mini(4, int(t / .07))
				var k := t - idx * .07
				phase += STEP * notes[idx]
				result = (0.22 * sin(phase) + 0.08 * sin(3.0 * phase)) * exp(-(9.0 if idx < 4 else 4.0) * k) * minf(1.0, k * 500.0)
				result += (mid - low) * 0.05 * exp(-3.0 * t) * sin(t * 90.0)
			"relic_boss": # a deep hit, then a low drone that beats against itself
				phase += STEP * (55.0 + 50.0 * exp(-12.0 * t))
				phase2 += STEP * 58.3
				var hit := (0.6 * sin(phase) + low * 1.4) * exp(-5.0 * t)
				var drone := (0.22 * sin(phase2) + 0.12 * sin(phase2 * 1.5) + 0.1 * sin(phase * 2.0)) * minf(1.0, t * 3.0) * minf(1.0, (length - t) * 2.0)
				result = hit + drone
			"pay": # two coins, and cloth swished over them
				for at in [0.02, 0.13]:
					if t >= at:
						var k: float = t - at
						result += (0.18 * sin(TAU * 3150.0 * k) + 0.12 * sin(TAU * 4720.0 * k)) * exp(-28.0 * k)
				result += (mid - low) * 0.5 * sin(PI * minf(1.0, t / length)) * (0.6 + 0.4 * sin(t * 40.0))
			"sponge": # a splash: a burst of wet noise with a falling bubble
				phase += STEP * (900.0 * exp(-6.0 * t) + 180.0)
				result = (n - mid) * 0.5 * exp(-9.0 * t) + mid * 0.3 * exp(-4.0 * t) + 0.12 * sin(phase) * exp(-7.0 * t)
			"armband": # a whoosh rising, then the crowd lifts
				var whoosh := (mid - low) * 1.2 * sin(PI * clampf(t / .45, 0.0, 1.0))
				var crowd := (mid - low) * 0.9 * clampf((t - .25) * 2.0, 0.0, 1.0) * minf(1.0, (length - t) * 1.6) * (0.8 + 0.2 * sin(t * 7.0))
				phase += STEP * (220.0 + 440.0 * clampf(t / .45, 0.0, 1.0))
				result = whoosh + crowd + 0.05 * sin(phase) * exp(-4.0 * t)
			"rabbit": # a tape rewinding: a fast falling sweep with a shimmer
				phase += STEP * (2400.0 * exp(-2.2 * t) + 160.0)
				phase2 += STEP * 7.0
				result = (0.2 * sin(phase) + 0.08 * sin(2.01 * phase)) * (0.6 + 0.4 * sin(phase2 * TAU * 2.0)) * minf(1.0, t * 30.0) * minf(1.0, (length - t) * 4.0)
				result += (mid - low) * 0.12 * exp(-2.0 * t)
			"cup": # brass: three short notes and a long chord, with the crowd rising under it
				var starts := [0.0, .17, .34, .51]
				var idx := 3 if t >= .51 else int(t / .17)
				var k: float = t - starts[idx]
				for note in ([392.0] if idx < 3 else [523.25, 659.25, 783.99]):
					for h in range(1, 6): # the higher the partial, the later it comes: that is brass
						result += sin(TAU * note * h * t) / h * .11 * minf(1.0, k * (60.0 / h)) * (exp(-9.0 * k) if idx < 3 else exp(-1.1 * k))
				result += (mid - low) * .8 * clampf((t - .4) * 1.5, 0.0, 1.0) * clampf((length - t) * .7, 0.0, 1.0) * (.8 + .2 * sin(t * 6.0))
			"relic_ready": # one soft ping
				phase += STEP * 1760.0
				result = (0.25 * sin(phase) + 0.08 * sin(2.0 * phase)) * exp(-9.0 * t) * minf(1.0, t * 600.0)
		if i >= 2600 and cue in ["relic_pick", "relic_rare", "relic_ready"]:
			result += 0.22 * frames[i - 2600] # a little shimmer of echo
		frames[i] = result * minf(1.0, (length - t) * 60.0)
	return _sample(frames)

## Trick sounds (run/tricks.gd), one for each family, and their volume in dB:
## trick_chaos a heavy thud, a crunch and the crowd going "oof"; trick_tiki a bright plucked
## string, two notes (main.gd raises its pitch with every pass in a row); trick_cannon a deep
## boom and a whoosh flying away.
const TRICK_CUES := {"perfect": -7.0, "trick_chaos": -5.0, "trick_tiki": -10.0, "trick_cannon": -5.0}

func _trick_cue(cue: String) -> AudioStreamWAV:
	var length: float = {"perfect": .6, "trick_chaos": .9, "trick_tiki": .42, "trick_cannon": 1.0}[cue]
	var frames := PackedFloat32Array()
	frames.resize(roundi(length * RATE))
	var phase := 0.0
	var phase2 := 0.0
	var low := 0.0
	var mid := 0.0
	var high := 0.0
	for i in frames.size():
		var t := float(i) / RATE
		var n := _rng.randf_range(-1.0, 1.0)
		low += 0.06 * (n - low)
		mid += 0.25 * (n - mid)
		high += 0.6 * (n - high)
		var result := 0.0
		match cue:
			"perfect": # three bells up, quick and clean
				for k in 3:
					var at := k * .055
					if t >= at:
						var q := t - at
						var f: float = [1046.5, 1568.0, 2093.0][k]
						result += (0.2 * sin(TAU * f * q) + 0.07 * sin(TAU * 2.76 * f * q)) * exp(-8.0 * q) * minf(1.0, q * 900.0)
			"trick_chaos": # thud, a crunch of noise, then a crowd "oof" that swells and dies
				phase += STEP * (48.0 + 110.0 * exp(-25.0 * t))
				result = 0.75 * sin(phase) * exp(-9.0 * t)
				result += (high - mid) * 0.55 * exp(-30.0 * t)
				var oof := clampf((t - .08) * 6.0, 0.0, 1.0) * exp(-3.2 * maxf(0.0, t - .2))
				phase2 += STEP * (330.0 - 120.0 * t) # a crowd vowel under the noise
				result += ((mid - low) * 0.9 + 0.05 * sin(phase2)) * oof * (0.8 + 0.2 * sin(t * 31.0))
			"trick_tiki": # two plucks a fifth apart, like a nylon string
				for k in 2:
					var at := k * .09
					if t >= at:
						var q := t - at
						var f: float = [659.3, 987.8][k]
						result += (0.24 * sin(TAU * f * q) + 0.1 * sin(TAU * 2.0 * f * q) + 0.05 * sin(TAU * 3.0 * f * q)) * exp(-11.0 * q) * minf(1.0, q * 900.0)
				result += (high - mid) * 0.04 * exp(-60.0 * t)
			"trick_cannon": # a boom, then a whoosh that rises and flies off
				phase += STEP * (38.0 + 70.0 * exp(-14.0 * t))
				result = (0.8 * sin(phase) + low * 1.6) * exp(-6.0 * t)
				var w := clampf((t - .05) / .5, 0.0, 1.0)
				var whoosh := (mid - low * 0.5) * sin(PI * w) * 0.9
				phase2 += STEP * (300.0 + 1500.0 * w)
				result += whoosh * (0.7 + 0.3 * sin(phase2)) * (1.0 - t / length)
		frames[i] = result * minf(1.0, t * 900.0) * minf(1.0, (length - t) * 40.0)
	return _sample(frames)
