# Run from the project directory with godot --headless -s tests/test_roads.gd
# Solo only: the hand-picked first run, and picking a road between matches.
extends SceneTree
const Run = preload("res://run/run.gd")
const Opponents = preload("res://run/opponents.gd")
const Upgrades = preload("res://run/upgrades.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func squad() -> Array:
	return [&"gull", &"troll", &"inky", &"king", &"bucket"]

func go():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	var s = game.setup
	# The first run
	s.open(game.look, -1, true)
	check(s.curated and s.seed == s.FIRST_SEED, "The very first run uses the hand-picked seed")
	s.open(game.look, 42, true)
	check(not s.curated and s.seed == 42, "A seed you give wins over the hand-picked one")
	s.open(game.look)
	check(not s.curated, "Later runs are random again")
	game.open_run()
	check(not s.curated, "A test never counts as a first run")
	s.close()
	# Roads
	var r = Run.new(195, squad())
	var due := []
	for n in range(1, Run.LENGTH + 1):
		r.match_no = n
		if r.road_due():
			due.append(n)
	check(due == [2, 3, 5], "A road to pick before matches 2, 3 and 5, not the window match or the final")
	var lobby = Run.new(195, squad())
	lobby.solo = false
	var any := false
	for n in range(1, Run.LENGTH + 1):
		lobby.match_no = n
		any = any or lobby.road_due()
	check(not any, "Never in multiplayer: everyone plays the same season")
	r.match_no = 2
	var offer: Array = r.road_offer()
	check(offer.size() == 2 and offer[0].team.name == Opponents.pick(195, 2).name and offer[1].team.pool == "back" and Opponents.HARD.any(func(t): return t.name == offer[1].team.name), "Main road: the planned team. Back road: a team from the hard pool")
	r.choose_road("back")
	check(not r.road_due() and r.opponent().pool == "back" and r.opponent_for(2).name == offer[1].team.name, "Taking the back road changes who you meet, for that match only")
	check(r.opponent_for(3).name == Opponents.pick(195, 3).name, "The match after is as planned")
	var plain := Upgrades.offer(195, 2, squad())
	r.finish([3, 1])
	var cards: Array = r.offer()
	var rare := true
	for c in cards:
		rare = rare and Upgrades.ODDS.keys().find(c.rarity) >= Upgrades.ODDS.keys().find(&"rare")
	check(r.boosted() and rare and cards.map(func(c): return c.stat) == plain.map(func(c): return c.stat), "A win on the back road makes the next upgrade Rare or better, same stats")
	var main_road = Run.new(195, squad())
	main_road.match_no = 2
	main_road.choose_road("main")
	main_road.finish([3, 1])
	check(not main_road.boosted() and main_road.offer() == plain, "The main road gives nothing extra")
	# The screen, as main.gd opens it
	var u = game.upgrade
	var run = Run.new(195, squad())
	run.match_no = 2
	run.village_at = 2 # the village is done
	game.run = run
	game.after_upgrade()
	check(u.visible and u.road and u.cards.size() == 2, "After the village comes the road")
	u.handle("right")
	u.handle("ok")
	check(run.roads.get(2) == "back" and not u.visible, "Pick the back road with right and A")
	print("Failures: %d" % failed)
	quit(failed)
