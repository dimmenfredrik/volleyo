extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://test_flow.cfg"
	root.add_child(game)
	game.set_physics_process(false)
	assert(game.state == "ready")
	assert(game.select.visible and not game.hud.visible and not game.field.visible)
	game.begin()
	assert(game.hud.visible and game.field.visible and game.stadium.visible)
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
	assert(game.state=="play" and game.m.owner==5 and game.actors[0].feeling == "" and game.actors[5].feeling == "")
	for i in 2:
		game.seconds = .01
		game._physics_process(.016)
		assert(game.state==("half" if i==0 else "over"))
		game.begin()
	assert(game.seconds==90 and game.half==1 and game.m.score==[0,0] and game.m.owner==0)
	print("PASS  kick-off, goal, restart, half-time, full-time, rematch")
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
	# A wild minute with every button: nothing may break, whatever the look.
	seed(7)
	var seen := {}
	for t in 3600:
		for name in ["move_up","move_left","move_right","dash","pass","shoot","cross","skill"]:
			if randf() < .06:
				if Input.is_action_pressed(name):
					Input.action_release(name)
				else:
					Input.action_press(name)
		if t % 500 == 0:
			game.turn_look(1)
		game._physics_process(1/60.0)
		game._process(1/60.0)
		for a in game.actors:
			seen[a.acting] = true
			assert(a.position.is_finite())
	for name in ["pass","shoot","cross","tackle"]:
		assert(seen.has(name),name)
	for name in ["move_up","move_left","move_right","dash","pass","shoot","cross","skill"]:
		Input.action_release(name)
	print("PASS  figures act and cheer, a minute of wild input in all looks")
	game.state = "over"
	game.line_up()
	assert(game.state == "ready" and game.select.visible and not game.field.visible)
	print("PASS  back to the line-up")
	DirAccess.remove_absolute(game.save_path)
	for voice in game.sfx.get_children():
		voice.stop()
	await create_timer(.25).timeout
	quit()
