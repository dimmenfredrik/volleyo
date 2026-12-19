extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	assert(game.state == "ready")
	game.begin()
	game.m.ball = Vector2(2,.05-game.Pitch.L)
	game.m.owner = -1
	game.m.bv = Vector2(0,-20)
	game._physics_process(.016)
	assert(game.state=="goal" and game.m.score==[1,0])
	game._physics_process(2)
	assert(game.state=="play" and game.m.owner==5)
	for i in 2:
		game.seconds = .01
		game._physics_process(.016)
		assert(game.state==("half" if i==0 else "over"))
		game.begin()
	assert(game.seconds==90 and game.half==1 and game.m.score==[0,0] and game.m.owner==0)
	print("PASS  kick-off, goal, restart, half-time, full-time, rematch")
	for voice in game.sfx.get_children():
		voice.stop()
	await create_timer(.25).timeout
	quit()
