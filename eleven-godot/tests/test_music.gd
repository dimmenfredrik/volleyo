extends SceneTree
## The music: both songs load and loop, the right one is on, they cross-fade, nothing else drones.
var failures := 0

func check(ok: bool, what: String):
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += 0 if ok else 1

func _initialize():
	go.call_deferred()

func go():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var sfx = game.sfx
	sfx.set_process(false)
	var layers: AudioStreamSynchronized = sfx._layers
	var wavs := {"menu": sfx._songs.menu.stream, "match": layers.get_sync_stream(0), "crowd": layers.get_sync_stream(1), "ultras": layers.get_sync_stream(2)}
	for key in wavs:
		var wav: AudioStreamWAV = wavs[key]
		check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.get_length() > 60 and absf(wav.loop_end / float(wav.mix_rate) - wav.get_length()) < .01, "%s loops all the way round (%.0f s)" % [key, wav.get_length()])
	check(wavs.match.loop_end == wavs.crowd.loop_end * 2 and wavs.ultras.loop_end == wavs.crowd.loop_end, "The crowd and the ultras go round exactly twice in the match song")
	var droning := false
	for key in sfx._samples:
		droning = droning or sfx._samples[key].loop_mode != AudioStreamWAV.LOOP_DISABLED
	check(not droning, "No looping noise under the game")
	game.state = "ready"
	game._process(.016)
	for k in 300:
		sfx._process(.05)
	var menu: AudioStreamPlayer = sfx._songs.menu
	var play: AudioStreamPlayer = sfx._songs.match
	check(menu.volume_linear > .3 and play.volume_linear == 0.0 and not play.playing, "Menus: the harbour waltz")
	game.state = "play"
	game._process(.016)
	sfx._process(.3)
	check(menu.volume_linear > 0.0 and play.volume_linear > 0.0, "Kick-off: one fades into the other")
	for k in 300:
		sfx._process(.05)
	var full := play.volume_linear
	check(full > .15 and menu.volume_linear == 0.0 and not menu.playing, "Then only the match song")
	# The crowd only joins in when something happens
	var crowd := func(): return layers.get_sync_stream_volume(1)
	game.roar = 0.0
	game.m.owner = 0
	game.m.ball = Vector2.ZERO
	check(game.thrill() == 0.0 and crowd.call() < -60, "Midfield: just the calm song")
	game.m.ball = Vector2(0, -28)
	check(game.thrill() > .3, "An attack near their goal is exciting")
	game.m.owner = 5
	check(game.thrill() == 0.0, "Their own defender on the ball there is not")
	game.state = "goal"
	game._process(.016)
	for k in 30:
		sfx._process(.05)
	check(crowd.call() > -6, "Goal: the whole stand joins in")
	game.state = "play"
	game.roar = 0.0
	game._process(.016)
	for k in 30:
		sfx._process(.05)
	check(crowd.call() < -5 and crowd.call() > -30, "...and sinks back slowly")
	for k in 200:
		sfx._process(.05)
	check(crowd.call() < -60, "Until it is calm again")
	# The ultras: loud from the kick-off of a match, gone after some 20 seconds
	var ultras := func(): return layers.get_sync_stream_volume(2)
	check(ultras.call() < -60, "No ultras in the middle of the match")
	game.state = "over"
	game.begin()
	for k in 40:
		game._process(.05)
		sfx._process(.05)
	check(ultras.call() > -1, "Kick-off: the ultras sing")
	game.state = "paused"
	for k in 100:
		game._process(.05)
		sfx._process(.05)
	check(ultras.call() < -60 and game.hype > 10, "Paused: they wait for you")
	game.state = "play"
	for k in 500:
		game._process(.05)
		sfx._process(.05)
	check(ultras.call() < -60 and game.hype == 0.0, "...and calm again after the opening")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.state = "ready"
	game._process(.016)
	check(sfx._hush, "Another window in front: the music steps back")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game._process(.016)
	check(not sfx._hush, "...and returns with you")
	game.state = "paused"
	game._process(.016)
	for k in 300:
		sfx._process(.05)
	check(play.volume_linear < full * .5 and play.volume_linear > 0.0, "Paused: the same song, quieter")
	for voice in sfx.get_children():
		voice.stop()
	print("Failures: %d" % failures)
	quit(1 if failures else 0)
