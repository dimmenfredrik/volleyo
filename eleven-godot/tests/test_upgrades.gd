# Run from the project directory with godot --headless -s tests/test_upgrades.gd
# The run goes on after the match: three upgrade cards, you pick who gets one, the next match
# is harder and the upgrade is really in it. Five matches, two lives.
extends SceneTree
const Match = preload("res://match.gd")
const Loadout = preload("res://run/loadout.gd")
const Roster = preload("res://characters/roster.gd")
const Stats = preload("res://run/stats.gd")
const Upgrades = preload("res://run/upgrades.gd")
const Run = preload("res://run/run.gd")

const SQUAD: Array = [&"gull", &"troll", &"inky", &"king", &"bucket"]
var failed := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL  ", description)
	else:
		print("PASS  ", description)

func cards() -> void:
	var same := true
	var fair := true
	var usable := true
	var rarities := {}
	for seed in 200:
		var a := Upgrades.offer(seed, 1, SQUAD)
		same = same and a == Upgrades.offer(seed, 1, SQUAD) and a.size() == 3
		var b := Upgrades.offer(seed, 1, SQUAD, 1)
		for k in 3:
			fair = fair and a[k].rarity == b[k].rarity
			rarities[a[k].rarity] = true
			var anyone := false
			for id in SQUAD:
				anyone = anyone or Stats.eligible(a[k].stat, Roster.find(id))
			usable = usable and a[k].stat in Upgrades.OFFERED and anyone
		same = same and (a[0].stat != a[1].stat and a[1].stat != a[2].stat and a[0].stat != a[2].stat)
	check(same, "Three different cards, the same for the same seed and round")
	check(fair, "Everyone in a lobby gets the same rarities")
	check(usable and rarities.size() >= 4, "Every card fits someone in the squad, and rarities vary (%d kinds)" % rarities.size())

func applied() -> void:
	var r := Run.new(7, SQUAD)
	r.take({"stat": &"speed", "rarity": &"rare"}, &"gull")
	r.take({"stat": &"cooldown", "rarity": &"common"}, &"troll")
	r.take({"stat": &"shot_power", "rarity": &"epic"}, &"king")
	var t: Array = r.teams()
	var who: Array = t[0].who
	check(is_equal_approx(who[0].speed, Stats.value(&"speed", 9.0, .1)) and Roster.find(&"gull").speed == 9.0,
		"A Rare speed card makes this Gull faster, the original stays as it was")
	check(is_equal_approx(who[1].cooldown, Stats.value(&"cooldown", 7.0, .1)) and who[2].speed == 8.4, "Cooldown shrinks for the Troll and nobody else changes")
	check(r.match_no == 4 and r.opponent().pool == "normal", "Each upgrade moves the run on to the next, harder match")
	var kick := []
	for team in [Loadout.build(SQUAD), t[0]]:
		var m = Match.new()
		m.load_teams(team, Loadout.build([&"skull", &"hound", &"moth", &"chilli", &"yeti"]))
		m.reset(0)
		m.claim(3)
		m.shield = 0
		m.launch(3, {"placement": 0.0}, true, false)
		kick.append(m.bv.length())
	check(kick[1] > kick[0] * 1.1, "The shot upgrade really hits harder in the match (%.1f -> %.1f m/s)" % kick)

func endings() -> void:
	var r := Run.new(1, SQUAD)
	check(r.finish([2, 1]) == "next" and r.lives == 2, "A win goes on with both lives")
	check(r.finish([0, 0]) == "next" and r.lives == 2, "A draw costs nothing")
	check(r.finish([0, 1]) == "next" and r.lives == 1, "The first loss costs a life")
	check(r.finish([1, 3]) == "lost", "The second loss ends the run")
	var w := Run.new(1, SQUAD)
	var ends := []
	for k in Run.LENGTH:
		ends.append(w.finish([1, 0]))
		if ends[-1] == "next":
			w.take(w.offer()[0], &"bucket" if w.offer()[0].stat == &"keeping" else &"gull")
	check(ends.count("next") == Run.LENGTH - 1 and ends[-1] == "champions", "Win all five and you are champions")

func flow() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.open_run()
	var s = game.setup
	s.open(game.look, 42)
	s.captain = &"gull"
	s.signed = [&"troll", &"inky", &"king"]
	s.keeper = &"bucket"
	s.go_to(6)
	s.handle("ok")
	await process_frame
	check(game.running and game.run.match_no == 1 and game.state == "play", "Kick off match one of the run")
	game.m.score = [2, 0]
	game.half = 2
	game.seconds = 0.01
	for f in 3:
		await physics_frame
	check(game.state == "over" and game.verdict == "next" and game.hud.run_end == "next", "After the final whistle the run goes on")
	game.go_on()
	var u = game.upgrade
	check(u.visible and u.cards.size() == 3 and u.step == 0, "Three upgrade cards")
	u.handle("ok")
	var taker: StringName = game.run.squad[u.who]
	check(u.step == 1 and u.can_take(u.who), "Then you pick who gets it, someone who can use it")
	var stat: StringName = u.card().stat
	u.handle("ok")
	await process_frame
	var name := Upgrades.key(taker, stat)
	check(not u.visible and game.state == "play" and game.run.match_no == 2 and game.run.raw.has(name), "The card is given and match two starts")
	check(game.hud.away_name == game.run.opponent().short and game.run.opponent().pool == "normal", "Match two is against a normal team")
	game.m.score = [0, 1]
	game.half = 2
	game.seconds = 0.01
	for f in 3:
		await physics_frame
	game.go_on()
	game.upgrade.handle("ok")
	game.upgrade.handle("ok")
	await process_frame
	game.m.score = [0, 1]
	game.half = 2
	game.seconds = 0.01
	for f in 3:
		await physics_frame
	check(game.verdict == "lost" and game.hud.run_end == "lost", "Two losses and the run is over")
	game.go_on()
	check(game.select.visible and not game.running and game.run == null, "Then back to the line-up")
	game.queue_free()
	await process_frame

func _initialize() -> void:
	go.call_deferred()

func go() -> void:
	cards()
	applied()
	endings()
	await flow()
	print("Failures: %d" % failed)
	quit(failed)
