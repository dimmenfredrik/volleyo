# Run from the project directory with godot --headless -s tests/test_styles.gd
# Styles with strengths and weaknesses, the relics they unlock, and the lesson in the first match.
extends SceneTree
const Match = preload("res://match.gd")
const Run = preload("res://run/run.gd")
const Heat = preload("res://run/heat.gd")
const Relics = preload("res://run/relics.gd")
const Unlocks = preload("res://run/unlocks.gd")
const Loadout = preload("res://run/loadout.gd")
const Philosophies = preload("res://run/philosophies.gd")
const SQUAD := [&"gull", &"troll", &"inky", &"king", &"bucket"]
const DT := 1.0 / 60
var failed := 0

func check(ok: bool, what: String):
	print("PASS  " if ok else "FAIL  ", what)
	failed += 0 if ok else 1

func _initialize():
	go.call_deferred()

## A match with these relics, everyone else far away.
func game(relics := [], style := &"sunday_league"):
	var m = Match.new()
	var home := Loadout.build(SQUAD, style)
	home.rules["relics"] = relics
	m.load_teams(home, Loadout.build(SQUAD))
	m.new_match()
	m.reset(0)
	for i in 10:
		m.p[i] = Vector2(-14 + i * 3, 20 if i < 5 else -24)
	m.p[4] = Vector2(0, 30)
	m.p[0] = Vector2(0, 5)
	m.ball = Vector2(0, 4)
	m.shield = 0
	return m

func pass_speed(style: StringName, loft: bool) -> float:
	var m = game([], style)
	m.launch(0, {"target": 1}, false, loft)
	return m.bv.length()

func go():
	Heat.path = "user://styles_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Heat.path))
	Relics.opened = []

	# styles
	check(pass_speed(&"bruisers", true) > pass_speed(&"sunday_league", true) * 1.15, "Bruisers: long balls are faster")
	check(pass_speed(&"bruisers", false) < pass_speed(&"sunday_league", false) * .9, "...and short passes slower")
	var stuns := Philosophies.FIRST.map(func(id): return Philosophies.rules(id).tackle_stun)
	check(stuns.max() == Philosophies.rules(&"bruisers").tackle_stun and stuns.min() == Philosophies.rules(&"tiki_taka").tackle_stun, "Bruisers tackle hardest, Tiki-Taka softest")
	var whole := true
	for id in Philosophies.FIRST:
		var p := Philosophies.find(id)
		whole = whole and p.bars.size() == Philosophies.BARS.size() and p.crew.size() == 3 and Relics.of_style(id).size() == 2
	check(whole, "Every style has five bars, three figures and two relics")

	# unlocking
	var hidden := true
	for sd in 200:
		hidden = hidden and not Relics.offer(sd, SQUAD, [], &"rare").any(func(id): return Relics.locked(id))
	check(hidden, "A locked relic is never on offer")
	check(Unlocks.beat(&"bruisers", 1) == &"battering_ram" and Unlocks.beat(&"bruisers", 1) == &"", "Beat the boss of act 1: the style's first relic, once")
	check(Unlocks.beat(&"bruisers", 2) == &"air_horn" and Unlocks.beat(&"tiki_taka", 2) == &"springy_laces", "Act 2: the second one, or the first if you still miss it")
	Relics.opened = []
	Unlocks.load_relics()
	check(Relics.opened == [&"battering_ram", &"air_horn", &"springy_laces"], "They are still open next time")
	Unlocks.load_relics([{"end": "champions", "style": "counter_punch"}, {"end": "lost", "style": "sunday_league"}])
	check(&"race_flag" in Relics.opened and not &"paper_pads" in Relics.opened, "Seasons won before count too")
	var found := false
	for sd in 200:
		found = found or &"battering_ram" in Relics.offer(sd, SQUAD, [])
	check(found, "An open one turns up")
	var r = Run.new(5, SQUAD)
	r.match_no = 5
	r.fresh = &"battering_ram"
	var three: Array = r.relic_offer().map(func(c): return c.relic)
	check(three.size() == 3 and &"battering_ram" in three and three.map(func(id): return Relics.rarity(id)).has(&"boss"), "The one you just unlocked is among the next three")
	check(not Unlocks.taught(), "The lesson waits")
	Unlocks.teach()
	check(Unlocks.taught() and Relics.opened.size() == 5, "...until it is done")

	# what they do
	var m = game([&"battering_ram"])
	m.p[6] = m.p[0] + Vector2(0, -1.6)
	m.v[0] = Vector2(0, -11)
	m.hooks.contact(m, 0, 6)
	check(m.stun[6] == 0, "Battering Ram: not from the first second")
	m.hooks.tick(m, 12.0)
	m.hooks.contact(m, 0, 6)
	check(m.stun[6] > 0 and m.owner == 0, "Battering Ram: the one you run into falls")
	m.stun[6] = 0
	m.hooks.contact(m, 0, 6)
	check(m.stun[6] == 0, "...then it needs a rest")
	m = game([&"air_horn"])
	m.finish = "header"
	check(m.hooks.shot_power(m, 0) > 1.3, "Air Horn: harder headers")
	m.finish = ""
	check(m.hooks.shot_power(m, 0) == 1.0, "...and nothing for a plain shot")
	m = game([&"boxing_glove"])
	m.step(DT, {})
	check(m.charge == 0, "Boxing Glove: nothing while you just have the ball")
	m.claim(6)
	m.step(DT, {})
	m.claim(0)
	m.step(DT, {})
	check(m.charge == 1.0, "...but win it and the shot is charged")
	m.step(DT, {"shoot": true})
	m.step(DT, {"release": true})
	check(m.event == "shoot" and m.timing == "shot", "A tap is a perfect shot")
	m = game([&"boxing_glove"])
	m.claim(6)
	m.step(DT, {})
	m.claim(0)
	for k in 60 * 5:
		m.p[0] = Vector2(0, 5)
		m.shield = 1
		m.step(DT, {})
	check(m.charge == 0 and m.owner == 0, "...for four seconds")
	m = game([&"race_flag"])
	m.claim(4)
	m.step(DT, {})
	check(m.team_pace[0] > 1.15 and m.team_pace[1] == 1.0, "Race Flag: off you go when the keeper has it")
	m = game([&"springy_laces"])
	m.launch(0, {"target": 1}, false, false)
	check(m.burst[0] == 2.0 and m.burst_k[0] == 1.4, "Springy Laces: pass and go")
	m = game([&"disco_ball"])
	for k in 3:
		m.hooks.after_pass(m, k % 2, (k + 1) % 2)
	m.claim(0)
	m.launch(0, {}, true, false)
	check(m.stun[9] > 1, "Disco Ball: three passes and their keeper is down")
	m = game([&"disco_ball"])
	m.hooks.after_pass(m, 0, 1)
	m.launch(0, {}, true, false)
	check(m.stun[9] == 0, "...not after one")
	m = game([&"paper_pads"])
	m.stun[2] = 1.0
	m.stun[7] = 1.0
	for k in 30:
		m.step(DT, {})
	check(m.stun[2] < .05 and m.stun[7] > .4, "Newspaper Pads: up twice as fast, only yours")
	m = game([&"lucky_socks"])
	var worth := []
	for k in 2:
		worth.append(m.hooks.goal_value(m, 0))
		m.hooks.after_goal(m, 0)
	check(worth == [2, 1] and m.hooks.goal_value(m, 1) == 1, "Lucky Socks: only your first goal counts double")
	Relics.opened = []

	# the cards and the lesson
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	check(not g.lesson.on, "No lesson by itself in a test")
	g.setup.open(g.look, 42)
	var reel = g.setup.reel
	check(reel.visible and reel.id == &"sunday_league", "The style you are on plays behind the words")
	for id in reel.REEL:
		reel.play(id)
		var loops := [0]
		var count := func(): loops[0] += 1
		reel.ended.connect(count)
		var inside := true
		for k in int(reel.REEL[id].len * 60) + 5:
			reel.step(1 / 60.0)
			for f in reel.figures[id]:
				inside = inside and f.position.is_finite()
		reel.ended.disconnect(count)
		check(loops[0] == 1 and inside and reel.t < 1, "%s: the film runs to the end and starts again" % id)
	g.setup.handle("right")
	check(reel.id == &"bruisers", "Another style, another film")
	g.setup.handle("left")
	g.setup.handle("ok")
	check(reel.visible and reel.id == &"who_gull", "On the captain step it is the player you are on")
	check(g.setup.style == &"sunday_league", "Sunday League picked")
	g.setup.handle("ok")
	check(g.setup.rerolls == 1, "...and it brings a reroll")
	g.setup.close()
	g.from_title("learn")
	var l = g.lesson
	var full: float = l.pace
	check(l.on and g.state == "count" and g.m.rules[1].pace < full, "Learn to play: a match with the lesson on, against a slower team")
	g.state = "play"
	g.m.shield = 0
	var before: float = g.seconds
	g._physics_process(DT)
	check(g.seconds == before, "The clock stands still")
	for id in ["move", "sprint", "pass", "shoot", "run", "tackle"]:
		l.tip = l.TIPS.find_custom(func(t): return t.id == id)
		l.tick(id)
		for k in 80:
			l.watch(g.m, -1, false, DT)
	check(l.on and l.TIPS[l.tip].id == "skill", "One thing left to learn")
	l.tick("skill")
	for k in 80:
		l.watch(g.m, -1, false, DT)
	check(not l.on and g.m.rules[1].pace == full, "All done: the lesson ends and they run at full speed")
	g.state = "over"
	for voice in g.sfx.get_children():
		voice.stop()
	g.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Heat.path))
	print("Failures: %d" % failed)
	quit(failed)
