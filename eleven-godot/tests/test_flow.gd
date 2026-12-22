extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.skip_title()
	game.set_physics_process(false)
	assert(game.state == "ready")
	assert(game.select.visible and not game.hud.visible and not game.field.visible)
	game.begin()
	assert(game.state == "count" and game.hud.visible and game.field.visible and game.stadium.visible)
	game._physics_process(game.COUNT)
	assert(game.state == "play")
	game.select.step(1)
	assert(not game.select.visible)
	game.m.ball = Vector2(2,.05-game.Pitch.L)
	game.m.owner = -1
	game.m.bv = Vector2(0,-20)
	game._physics_process(.016)
	assert(game.state=="goal" and game.m.score==[1,0])
	assert(game.roar == 1)
	for i in 10:
		assert(game.actors[i].feeling == ("cheer" if i < 5 else "sulk"))
	game._physics_process(2)
	assert(game.state=="count" and game.m.owner==5)
	game._physics_process(game.COUNT)
	assert(game.state=="play" and game.m.owner==5 and game.actors[0].feeling == "" and game.actors[5].feeling == "")
	for i in 2:
		game.seconds = .01
		game._physics_process(.016)
		assert(game.state==("half" if i==0 else "over"))
		game.begin()
		game._physics_process(game.COUNT)
	assert(game.seconds==game.Run.HALF and game.half==1 and game.m.score==[0,0] and game.m.owner==0)
	print("PASS  kick-off with 3-2-1, goal, restart, half-time, full-time, rematch")
	# Events reach the right figure.
	game.m.launch(0,{},true,false)
	game.m.event = "shoot"
	game.react(0,game.m.cd.duplicate(),game.m.tackle_cd.duplicate())
	assert(game.actors[0].acting == "shoot")
	game.m.reset(0)
	var rest: Array = game.m.cd.duplicate()
	game.m.activate(1)
	game.react(0,rest,game.m.tackle_cd.duplicate())
	assert(game.actors[1].acting != "")
	# A wild minute with every button: nothing may break.
	seed(7)
	var seen := {}
	for t in 14400: # at least a minute, longer until every act has turned up
		for name in ["move_up","move_left","move_right","dash","pass","shoot","cross","skill"]:
			if randf() < .06:
				if Input.is_action_pressed(name):
					Input.action_release(name)
				else:
					Input.action_press(name)
		if game.state in ["half","over"]:
			game.begin() # play on: the clock runs out before every act has turned up
		game._physics_process(1/60.0)
		game._process(1/60.0)
		if not game.puffs.is_empty():
			seen["dust"] = true
		for a in game.actors:
			seen[a.acting] = true
			assert(a.position.is_finite())
		if t >= 3600 and seen.has("dust") and ["pass","shoot","cross","tackle"].all(func(n): return seen.has(n)):
			break
	assert(seen.has("dust"))
	for name in ["pass","shoot","cross","tackle"]:
		assert(seen.has(name),name)
	for name in ["move_up","move_left","move_right","dash","pass","shoot","cross","skill"]:
		Input.action_release(name)
	print("PASS  figures act and cheer, a minute of wild input")
	game.state = "over"
	game.line_up()
	assert(game.state == "ready" and game.select.visible and not game.field.visible)
	print("PASS  back to the line-up")
	for voice in game.sfx.get_children():
		voice.stop()
	await create_timer(.25).timeout
	quit()
