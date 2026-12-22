extends SceneTree
## The saved season: everything comes back, at the right place, and it is gone when it is over.
const Save = preload("res://run/save.gd")
const Run = preload("res://run/run.gd")
const SQUAD := [&"gull", &"troll", &"inky", &"king", &"bucket"]
var failures := 0

func check(ok: bool, what: String):
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += 0 if ok else 1

func _initialize():
	go.call_deferred()

## What the run would offer and meet from here on.
func ahead(run) -> String:
	return var_to_str([run.offer(), run.village_offer(), run.reachable(), run.map(), run.lives(), run.teams()[0].rules, run.teams()[1].rules, run.cost(&"rabbit_foot"), run.squad, run.raw])

func open_game():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	return game

func go():
	Save.path = "user://season_test.sav"
	Save.testing = true
	Save.clear()
	check(Save.read().is_empty(), "No season to begin with")

	# Every number of a run in the middle of things
	var run = Run.new(77, SQUAD, &"bruisers", 1, 0, 3)
	run.enter(run.reachable()[0])
	run.finish([3, 1])
	run.take({"stat": &"speed", "rarity": &"epic"}, &"gull")
	run.learn({"trick": &"curler", "level": 1})
	run.gain_relic(&"rabbit_foot")
	run.hurt = 1
	Save.write(run, "next")
	var back: Dictionary = Save.read()
	var same := true
	for prop in run.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not prop.name in Save.SKIP:
			if var_to_str(run.get(prop.name)) != var_to_str(back.run.get(prop.name)):
				same = false
				print("  differs: ", prop.name)
	check(same and back.stage == "next", "Squad, upgrades, tricks, relics, lives and route all come back")
	check(ahead(run) == ahead(back.run), "...and so does everything the season has in store")

	# A broken file is no season, and no crash
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string("not a season at all")
	f.close()
	check(Save.read().is_empty(), "A broken file counts as no season")
	Save.clear()

	# Through the real game: start, close it, open it again
	var game = open_game()
	check(game.title.items.size() == 6, "Nothing saved: no Continue")
	game.run = Run.new(5, SQUAD)
	game.after_upgrade()
	check(game.map_screen.visible and Save.read().stage == "next", "On the map the season is saved")
	game.enter_node(game.run.reachable()[0])
	game.free()

	game = open_game()
	var t = game.title
	check(t.items[0][0] == "continue" and t.items[1][1] == "NEW RUN" and "Match 1 of 12" in t.items[0][2], "The start screen offers Continue: \"%s\"" % t.items[0][2])
	t.stage = "menu"
	var inside := true
	for i in t.items.size():
		inside = inside and t.row(i).end.y < 622
	check(inside and t.item() == "continue", "Seven rows fit, and Continue is picked first")
	t.handle("ok")
	check(game.running and game.run.seed == 5 and game.state == "count", "Left in the middle of a match: it starts again from kick-off")
	game.m.score = [3, 0]
	game.full_time()
	check(Save.read().stage == "upgrade", "Won: the upgrade is still yours if you leave now")
	game.free()

	game = open_game()
	game.go_on_season()
	check(game.upgrade.visible and game.run.results.size() == 1, "...and there it is")
	game.run.take({"stat": &"speed", "rarity": &"rare"}, &"gull")
	game.after_upgrade()
	check(Save.read().run.match_no == 2, "Taken: on to match 2")

	# Lost with a life left, then lost for good
	game.play_run()
	game.m.score = [0, 3]
	game.full_time()
	check(Save.read().stage == "life" and Save.read().run.lives() == 1, "A loss is saved too: closing the game does not bring the life back")
	game.free()
	game = open_game()
	game.go_on_season()
	check(game.run.match_no == 3 and game.run.lives() == 1, "...you go on to the next floor")
	game.play_run()
	game.m.score = [0, 3]
	game.full_time()
	check(Save.read().is_empty(), "Season over: nothing left to continue")

	# Every room on the map opens again
	var ok := true
	for kind in [&"village", &"tent", &"chest", &"physio"]:
		var found := false
		for sd in 60:
			var r = Run.new(sd, SQUAD)
			for n in r.map().nodes.size():
				if r.map().nodes[n].kind == kind:
					r.at = n
					r.match_no = 2
					Save.write(r, "room")
					game.upgrade.visible = false
					game.go_on_season()
					ok = ok and game.upgrade.visible
					found = true
					break
			if found:
				break
		ok = ok and found
	check(ok, "Village, tent, chest and physio: the stop opens again")
	game.free()
	Save.clear()
	Save.testing = false
	print("Failures: %d" % failures)
	quit(1 if failures else 0)
