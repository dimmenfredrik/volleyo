extends SceneTree
# Run from the project directory with godot --headless --path . --script res://tests/test_acts.gd
# The three acts of a season: what a boss gives, the act's own map, and what Spike and Rocket do.
const Run = preload("res://run/run.gd")
const Roster = preload("res://characters/roster.gd")
const Looks = preload("res://looks/looks.gd")
const Loadout = preload("res://run/loadout.gd")
const SQUAD := [&"gull", &"troll", &"inky", &"king", &"bucket"]
const DT := 1.0 / 60
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func go():
	rewards()
	drawings()
	spike()
	rocket()
	await screens()
	print("Failures: %d" % failed)
	quit(failed)

func at_boss(score: Array):
	var r = Run.new(4, SQUAD)
	r.match_no = 3
	r.hurt = 1
	r.finish(score)
	r.match_no = 4
	return r

func rewards():
	var won = at_boss([2, 0])
	check(won.lives() == 2 and won.relic_due() and won.window_due(), "Beat a boss: a lost life back, a relic and the transfer window")
	var drew = at_boss([1, 1])
	check(drew.lives() == 1 and drew.relic_due() and drew.window_due(), "A draw: no life, but the relic and the window")
	var lost = Run.new(4, SQUAD, &"sunday_league", 0)
	lost.match_no = 3
	check(lost.finish([0, 1]) == "life", "Lose with a life left and the run goes on")
	lost.skip()
	check(not lost.relic_due() and lost.window_due(), "...without the relic, but the window opens")
	won.take_relic(won.relic_offer()[0].relic)
	won.camp(won.window_offer()[2])
	check(not won.relic_due() and not won.window_due(), "Each of them once")
	won.match_no = 7
	check(won.relic_due() and won.window_due() and won.act() == 2, "And again after the second act")
	var full = Run.new(4, SQUAD)
	full.match_no = 3
	full.finish([1, 0])
	check(full.lives() == full.lives_max(), "Never more lives than you started with")

func drawings():
	var missing := []
	for who in ["spike", "rocket"]:
		for part in ["head", "blink", "yell", "hurt", "torso", "arm", "hand", "thigh", "foot"]:
			if Looks.texture(Looks.CHOSEN, who, part) == null:
				missing.append(who + " " + part)
	check(missing.is_empty() and "spike" in Looks.NAMES and "rocket" in Looks.NAMES, "Every drawing of Spike and Rocket exists %s" % [missing])
	check(not (&"spike" in Roster.ids()) and not (&"rocket" in Roster.ids()), "They can not be drafted or signed")

func game_with(foes: Array):
	var m = load("res://match.gd").new()
	m.load_teams(Loadout.build(SQUAD), Loadout.build(foes))
	m.reset(0)
	return m

## A hard shot a metre to the side of the keeper: does it come back out?
func parried(keeper: StringName) -> bool:
	var m = game_with([&"skull", &"hound", &"moth", &"chilli", keeper])
	for i in 9:
		m.p[i] = Vector2(15, 20)
	m.p[9] = Vector2(0, -32)
	m.last_touch = 0
	m.owner = -1
	m.shooting = true
	m.free_time = 1.0
	m.height = 0
	m.ball = Vector2(1.0, -31.9)
	m.bv = Vector2(0, -40)
	m.flight(DT)
	return m.owner != 9

func spike():
	check(parried(&"bucket") and not parried(&"spike"), "A hard shot bounces off Bucket and sticks to Spike")
	check(Roster.find(&"spike").speed < Roster.find(&"bucket").speed - 1, "Spike is slow on his feet")
	var waits := []
	for keeper in [&"bucket", &"spike"]:
		var m = game_with([&"skull", &"hound", &"moth", &"chilli", keeper])
		m.claim(9)
		m.held = 1.0
		var a: Dictionary = m.brain._on_ball(m, 9, 5, 1.0)
		waits.append(a.has("target"))
	check(waits == [true, false], "After a second Bucket has thrown the ball, and Spike is still pulling at it")

func rocket():
	var c = Roster.find(&"rocket")
	check(c.speed < 7.2 and c.rush > 20 and c.duration > .9, "Rocket crawls, but his rocket carries him %.0f m" % (c.rush * c.duration))

func screens():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	game.select.visible = false
	var ms = game.map_screen
	for sd in 12:
		for a in 3:
			var run = Run.new(sd, SQUAD)
			if a > 0:
				run.match_no = a * 3 + 1
				run.at = run.map().rows[a * 6 - 1][0]
				run.route = [run.at]
			game.run = run
			game.open_map()
			var mine: Array = run.map().nodes.filter(func(n): return ms.on_sheet(n.id))
			var kinds: Array = mine.map(func(n): return n.kind)
			if sd == 0:
				check(ms.act() == a and ms.at_start() and mine.all(func(n): return n.row / 6 == a) and kinds.count(&"final") + kinds.count(&"boss") == 1, "The map of act %d shows that act and its boss, nothing further" % (a + 1))
			var clear: bool = ms.things.size() >= 4
			for t in ms.things:
				for n in mine:
					clear = clear and ms.spot(n.id).distance_to(t[1]) > t[2] * .5 + 25
			if not clear:
				check(false, "Seed %d act %d: the drawings keep clear of the nodes (%d drawings)" % [sd, a + 1, ms.things.size()])
			var tall := 0.0
			for n in mine.filter(func(n): return n.kind in [&"elite", &"boss", &"final"]):
				ms.hover = n.id
				ms.note_end = 0.0
				ms.chrome.queue_redraw()
				await process_frame
				tall = maxf(tall, ms.note_end)
			if tall > ms.BOTTOM or tall == 0.0:
				check(false, "Seed %d act %d: a note is too long (%.0f)" % [sd, a + 1, tall])
			ms.close()
	check(failed == 0, "Drawings keep clear of the paths and every note fits, 36 maps")
	var run = Run.new(3, SQUAD)
	run.match_no = 3
	run.at = run.map().rows[4][0]
	run.route = [run.at]
	game.run = run
	game.enter_node(run.map().rows[5][0])
	check(game.intro.visible and game.intro.crew.size() == 5 and "act 1" in game.intro.format(), "A boss has a screen of its own before the match")
	game.intro.handle("ok")
	check(game.state == "count" and game.m.boss == null and game.m.venue == run.venue(), "Then the match, on the act's ground and not on the quay")
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
