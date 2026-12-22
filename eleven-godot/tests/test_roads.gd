# Run from the project directory with godot --headless -s tests/test_roads.gd
# Solo only: the hand-picked first run, and what is left of the back roads: tough matches.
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
	# The back roads are gone: the season map's tough matches took their place (tests/test_map.gd).
	# What stays from them: a tough match is a hard team, and a burning one boosts the next upgrade.
	var r = Run.new(195, squad(), &"sunday_league", 1, 0, 3)
	var plain := Upgrades.offer(195, 2, squad())
	r.match_no = 2
	r.elites[2] = "burning"
	check(r.opponent().pool == "back" and r.opponent().get("burning", false) and Opponents.locals(195, 2).any(func(t): return t.name == r.opponent().name), "A burning tough match: a hard team, sharper still")
	check(r.opponent_for(3).name == Opponents.pick(195, 3).name, "The match after is as planned")
	r.finish([3, 1])
	var cards: Array = r.offer()
	var stats: Array = cards.filter(func(c): return c.has("stat")) # the last card is a trick (run/tricks.gd)
	var rare := true
	for c in stats:
		rare = rare and c.rarity == &"legendary"
	check(r.boosted() == &"legendary" and rare and stats.map(func(c): return c.stat) == plain.slice(0, stats.size()).map(func(c): return c.stat), "Win a burning tough match: the next upgrade is Legendary, same stats")
	check(cards[2].get("kind", "") == "trick" and cards[2].level == 2, "...and its trick comes as Trick II")
	check(r.reward_due(), "And a rare relic is owed")
	var cold = Run.new(195, squad())
	cold.match_no = 2
	cold.elites[2] = "elite"
	cold.finish([3, 1])
	var epic := true
	for c in cold.offer().filter(func(c): return c.has("stat")):
		epic = epic and Upgrades.ODDS.keys().find(c.rarity) >= Upgrades.ODDS.keys().find(&"epic")
	check(cold.boosted() == &"epic" and epic and cold.reward_due(), "A plain tough match: a relic and an Epic or better upgrade")
	# The screen, as main.gd opens it: the relic after the upgrade
	var u = game.upgrade
	cold.take(cold.offer()[0], &"gull")
	game.run = cold
	game.after_upgrade()
	check(u.visible and u.relic and u.room == "reward" and u.cards.size() == 3, "After the upgrade: pick one of three rare relics")
	var want: StringName = u.card().relic
	u.handle("ok")
	check(want in cold.relics and not cold.reward_due() and game.map_screen.visible, "Take it, then the map")
	print("Failures: %d" % failed)
	quit(failed)
