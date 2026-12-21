extends SceneTree
## The start screen: Press Start, the menu, and where each item leads, by keyboard or pad.
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var t = game.title
	assert(t.visible and t.stage == "press" and not game.select.visible)
	assert(game.menu() == t)
	print("PASS  the game opens on Press Start, not the line-up")
	assert(not t.handle("down") and t.stage == "press")
	assert(t.handle("ok") and t.stage == "menu" and t.item() == "run")
	print("PASS  Start opens the menu on Play Run")
	t.handle("up")
	assert(t.item() == "quit")
	t.handle("down")
	t.handle("down")
	assert(t.item() == "quick")
	print("PASS  up and down wrap round the five items")
	assert(t.handle("back") and t.stage == "press")
	t.handle("ok")
	print("PASS  B goes back to Press Start")
	t.pick = 1
	t.handle("ok")
	assert(game.select.visible)
	t.step(1)
	assert(not t.visible and game.menu() == game.select)
	print("PASS  Quick Match opens the line-up")
	game.to_title()
	assert(t.visible and t.stage == "press")
	print("PASS  B on the line-up goes back to the start screen")
	t.handle("ok")
	t.pick = 0
	t.handle("ok")
	assert(game.setup.visible)
	t.step(1)
	assert(game.menu() == game.setup)
	print("PASS  Play Run opens the new run")
	game.leave_run()
	assert(t.visible and game.menu() == t)
	print("PASS  leaving the run setup goes back to the start screen")
	t.handle("ok")
	t.pick = 2
	t.handle("ok")
	assert(game.history_screen.visible and game.history_screen.busy())
	game.history_screen.handle("back")
	assert(not game.history_screen.visible and t.visible)
	print("PASS  Run History opens over the menu, and B closes it")
	t.pick = 3
	t.handle("ok")
	assert(game.controls_screen.visible)
	game.controls_screen.close()
	print("PASS  Controls opens the controls screen over the menu")
	t.stage = "menu"
	for i in 5:
		assert(t.row(i).has_point(t.row(i).get_center()))
	assert(t.click(t.row(4).get_center()) and t.item() == "quit")
	print("PASS  the mouse picks menu items")
	print("Failures: 0")
	quit()
