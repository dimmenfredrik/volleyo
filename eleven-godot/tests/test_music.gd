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
	for key in sfx.SONGS:
		var wav: AudioStreamWAV = sfx._songs[key].stream
		check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.get_length() > 60 and absf(wav.loop_end / float(wav.mix_rate) - wav.get_length()) < .01, "%s loops all the way round (%.0f s)" % [key, wav.get_length()])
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
	game.state = "paused"
	game._process(.016)
	for k in 300:
		sfx._process(.05)
	check(play.volume_linear < full * .5 and play.volume_linear > 0.0, "Paused: the same song, quieter")
	for voice in sfx.get_children():
		voice.stop()
	print("Failures: %d" % failures)
	quit(1 if failures else 0)
