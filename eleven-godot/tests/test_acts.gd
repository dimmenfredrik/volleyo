extends SceneTree
# Run from the project directory with godot --headless --path . --script res://tests/test_acts.gd
# The three acts of a season: what a boss gives, the act's own map, and what the eight newcomers do.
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
	locals()
	await screens()
	print("Failures: %d" % failed)
	quit(failed)

func at_boss(score: Array):
	var r = Run.new(4, SQUAD)
	r.match_no = Run.ACT
	r.hurt = 1
	r.finish(score)
	r.match_no = Run.ACT + 1
	return r

func rewards():
	var won = at_boss([2, 0])
	check(won.lives() == 2 and won.relic_due() and won.window_due(), "Beat a boss: a lost life back, a relic and the transfer window")
	var drew = at_boss([1, 1])
	check(drew.lives() == 1 and drew.relic_due() and drew.window_due(), "A draw: no life, but the relic and the window")
	var lost = Run.new(4, SQUAD, &"sunday_league", 0)
	lost.match_no = Run.ACT
	check(lost.finish([0, 1]) == "life", "Lose with a life left and the run goes on")
	lost.skip()
	check(not lost.relic_due() and lost.window_due(), "...without the relic, but the window opens")
	won.take_relic(won.relic_offer()[0].relic)
	won.camp(won.window_offer()[2])
	check(not won.relic_due() and not won.window_due(), "Each of them once")
	won.match_no = Run.ACT * 2 + 1
	check(won.relic_due() and won.window_due() and won.act() == 2, "And again after the second act")
	var full = Run.new(4, SQUAD)
	full.match_no = Run.ACT
	full.finish([1, 0])
	check(full.lives() == full.lives_max(), "Never more lives than you started with")

func drawings():
	var missing := []
	for who in ["spike", "rocket", "cinder", "wally", "bandit", "zorb", "blorg", "grim"]:
		for part in ["head", "blink", "yell", "hurt", "torso", "arm", "hand", "thigh", "foot"]:
			if Looks.texture(Looks.CHOSEN, who, part) == null:
				missing.append(who + " " + part)
	check(missing.is_empty() and "spike" in Looks.NAMES and "rocket" in Looks.NAMES, "Every drawing of the eight newcomers exists %s" % [missing])
	check(Roster.BOSSES.keys().all(func(id): return not (id in Roster.ids())), "They can not be drafted or signed")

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

func alone(foes: Array):
	var m = game_with(foes)
	for i in 10:
		m.p[i] = Vector2(-20 + i * 1.5, 30 if i < 5 else -30)
	return m

func locals():
	# Cinder: hotter and hotter, then it goes over.
	var kicks := []
	for wait in [0.0, 2.2]:
		var m = alone([&"cinder", &"hound", &"moth", &"gull", &"bucket"])
		m.p[5] = Vector2(0, 5)
		m.claim(5)
		m.held = wait
		m.launch(5, {"placement": 3.0}, true, false)
		kicks.append(m.bv.length())
	check(kicks[1] > kicks[0] * 1.3, "Cinder shoots harder after two seconds on the ball (%.0f, then %.0f m/s)" % kicks)
	var m = alone([&"cinder", &"hound", &"moth", &"gull", &"bucket"])
	m.p[5] = Vector2(0, 5)
	m.claim(5)
	m.held = m.BOIL
	m.boil_over(5)
	check(m.owner < 0 and m.stun[5] > .5 and m.event == "boil", "Too long, and Cinder boils over and loses it")
	# A hot shot burns through a defender in the way, a cold one does not.
	var through := []
	for wait in [0.0, 2.2]:
		m = alone([&"cinder", &"hound", &"moth", &"gull", &"bucket"])
		m.p[5] = Vector2(0, 5)
		m.p[1] = Vector2(0, 11)
		m.claim(5)
		m.ball = m.p[5]
		m.held = wait
		m.launch(5, {"placement": 0.0}, true, false)
		m.vz = 0
		for k in 20:
			m.flight(DT)
			m.bv = m.bump(m.bv, 5)
		through.append(m.ball.y > 12)
	check(through == [false, true], "A hot shot burns through a defender in the way, a cold one does not")
	# Wally: slides past and stays down, or wins the ball and keeps going.
	m = alone([&"wally", &"hound", &"moth", &"gull", &"yeti"])
	m.claim(0)
	m.p[5] = Vector2(0, 0)
	m.facing[5] = Vector2.RIGHT
	m.activate(5)
	var longest := 0.0
	for k in 60:
		m.step(DT, {})
		longest = maxf(longest, m.stun[5])
	check(longest > .6 and m.p[5].x > 8, "Wally slides %.0f m on his belly, and lies there after a miss" % m.p[5].x)
	# Bandit: takes it without knocking anyone over, and lies longer when knocked over.
	m = alone([&"bandit", &"hound", &"moth", &"gull", &"yeti"])
	m.claim(0)
	m.p[5] = m.p[0] + Vector2(2.5, 0)
	m.shield = 0
	m.activate(5)
	check(m.owner == 5 and m.stun[0] == 0, "Bandit picks your pocket, and you are still on your feet")
	m.knock(0, 5, .5)
	check(m.stun[5] > .8, "Bandit is light: a tackle puts him down for long")
	m = alone([&"bandit", &"hound", &"moth", &"gull", &"yeti"])
	m.claim(4)
	m.p[5] = m.p[4] + Vector2(2, 0)
	m.shield = 0
	m.activate(5)
	check(m.owner == 4, "...but not out of a keeper's hands")
	# Zorb: over a whole row of players, on every ground.
	var fine := true
	for venue in [&"moon", &"city"]:
		m = alone([&"zorb", &"hound", &"moth", &"gull", &"yeti"])
		m.set_venue(venue)
		m.p[5] = Vector2(0, -8)
		m.p[6] = Vector2(0, 8)
		for i in 4:
			m.p[i] = Vector2(-3 + i * 2, 0)
		m.claim(5)
		m.facing[5] = Vector2.DOWN
		m.ball = m.p[5]
		m.activate(5)
		var over := 0.0
		for k in 120:
			m.flight(DT)
			if absf(m.ball.y) < .4:
				over = m.height
			if m.owner >= 0:
				break
		fine = fine and over > 2.6 and m.owner == 6
	check(fine, "Zorb floats the ball over four players and down to a teammate, on the moon too")
	var Opponents = load("res://run/opponents.gd")
	var met := true
	for sd in 40:
		var here: StringName = Run.Venues.act_ground(sd, 2)
		var local: StringName = &"bandit" if here == &"city" else &"zorb"
		met = met and [9, 10, 11].any(func(n): return local in Opponents.pick(sd, n).squad)
	check(met, "You meet Bandit on the rooftop and Zorb on the moon in every season")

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
				run.match_no = a * Run.ACT + 1
				run.at = run.map().rows[a * 8 - 1][0]
				run.route = [run.at]
			game.run = run
			game.open_map()
			var mine: Array = run.map().nodes.filter(func(n): return ms.on_sheet(n.id))
			var kinds: Array = mine.map(func(n): return n.kind)
			if sd == 0:
				check(ms.act() == a and ms.at_start() and mine.all(func(n): return n.row / 8 == a) and kinds.count(&"final") + kinds.count(&"boss") == 1, "The map of act %d shows that act and its boss, nothing further" % (a + 1))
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
	run.match_no = Run.ACT
	run.at = run.map().rows[6][0]
	run.route = [run.at]
	game.run = run
	game.enter_node(run.map().rows[7][0])
	check(game.intro.visible and game.intro.crew.size() == 5 and "act 1" in game.intro.format(), "A boss has a screen of its own before the match")
	game.intro.handle("ok")
	check(game.state == "count" and game.m.boss == null and game.m.venue == run.venue(), "Then the match, on the act's ground and not on the quay")
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
