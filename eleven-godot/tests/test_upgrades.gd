# Run from the project directory with godot --headless -s tests/test_upgrades.gd
# The run goes on after the match: three upgrade cards, you pick who gets one, the next match
# is harder and the upgrade is really in it. Six matches with the transfer window after three;
# solo, one loss ends the run.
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
	var sd := 7
	while Run.new(sd, SQUAD).weather(4) != &"": # clear skies, so only the cards count
		sd += 1
	var r := Run.new(sd, SQUAD)
	r.relics = [] # only the cards count here, not the captain's relic
	r.take({"stat": &"speed", "rarity": &"rare"}, &"gull")
	r.take({"stat": &"cooldown", "rarity": &"common"}, &"troll")
	r.take({"stat": &"shot_power", "rarity": &"epic"}, &"king")
	var t: Array = r.teams()
	var who: Array = t[0].who
	check(is_equal_approx(who[0].speed, Stats.value(&"speed", 9.0, .1)) and Roster.find(&"gull").speed == 9.0,
		"A Rare speed card makes this Gull faster, the original stays as it was")
	check(is_equal_approx(who[1].cooldown, Stats.value(&"cooldown", 7.0, .1)) and who[2].speed == 8.4, "Cooldown shrinks for the Troll and nobody else changes")
	check(r.match_no == 4 and r.opponent().pool == "hard", "Each upgrade moves the run on to the next, harder match")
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
	check(r.finish([2, 1]) == "next" and r.finish([0, 0]) == "next", "A win or a draw goes on")
	check(r.finish([0, 1]) == "life" and r.finish([0, 1]) == "lost", "Solo on Normal: the first loss costs a life, the second ends the run")
	var season := Run.new(1, SQUAD)
	season.solo = false
	var ends := []
	for score in [[0, 2], [1, 1], [3, 0], [0, 1], [2, 2], [1, 0]]:
		ends.append(season.finish(score))
		season.match_no += 1
	check(ends == ["next", "next", "next", "next", "next", "champions"] and season.points == 8, "In a season losses go on, and points count (%d)" % season.points)
	var w := Run.new(1, SQUAD)
	ends = []
	for k in Run.LENGTH:
		ends.append(w.finish([1, 0]))
		if ends[-1] == "next":
			w.take(w.offer()[0], &"bucket" if w.offer()[0].stat == &"keeping" else &"gull")
	check(ends.count("next") == Run.LENGTH - 1 and ends[-1] == "champions", "Win all six and you are champions")

func window() -> void:
	var r := Run.new(5, SQUAD)
	check(not r.window_due(), "No transfer window at the start")
	r.match_no = Run.BREAK + 1
	var offers := r.window_offer()
	check(r.window_due() and offers.map(func(o): return o.kind) == ["transfer", "star", "camp"], "After match three the window offers a transfer, a star card and a camp")
	var fresh := true
	for id in offers[0].players:
		fresh = fresh and not id in SQUAD and not Roster.find(id).is_keeper()
	check(fresh and offers[0].players.size() == 3 and offers[1].rarity in [&"epic", &"legendary"], "Three new outfield players, and the star card is Epic or better")
	r.raw[Upgrades.key(&"troll", &"speed")] = .2
	r.transfer(offers[0].players[0], 1)
	check(r.squad[1] == offers[0].players[0] and not r.raw.has(Upgrades.key(&"troll", &"speed")) and not r.window_due() and SQUAD[1] == &"troll",
		"A transfer swaps the player, their upgrades leave with them")
	var c := Run.new(5, SQUAD)
	c.match_no = Run.BREAK + 1
	c.camp(c.window_offer()[2])
	check(c.bonus(&"gull", &"speed") > 0 and c.bonus(&"king", &"speed") > 0 and c.bonus(&"bucket", &"speed") == 0 and c.match_no == Run.BREAK + 1, "Training camp makes every outfield player faster")

## Past the 3-2-1, so the match is on.
## Takes the first stall that is not the market.
func village_pick(u) -> void:
	for i in u.cards.size():
		if u.cards[i].kind != "transfer":
			u.pick = i
			break
	u.handle("ok")
	if u.visible and u.step == 1:
		u.handle("ok")
	if u.visible and u.step == 4:
		u.handle("ok")

func live(game) -> void:
	await process_frame
	if game.state == "count":
		game.count = .001
		for f in 2:
			await physics_frame

## On the season map: walk to the first reachable node of this kind (else the first one).
func walk(game, kinds: Array) -> void:
	var ms = game.map_screen
	var ids: Array = ms.choices()
	for i in ids.size():
		if game.run.node(ids[i]).kind in kinds:
			ms.focus = i
			break
	ms.handle("ok")
	ms.settle()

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
	check(game.map_screen.visible and game.run.at == -1, "Alone, the run opens on the season map")
	walk(game, [&"match"])
	await live(game)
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
	check(game.map_screen.visible and not u.visible, "Then the map")
	var stops: Array = game.run.map().rows[1]
	var with_village: Array = stops.filter(func(id): return game.run.node(id).kind == &"village")
	if not with_village.is_empty():
		game.run.at = game.run.node(with_village[0]).prev[0]
	game.map_screen.open(game.run, game.look)
	walk(game, [&"village"])
	check(u.visible and u.village and u.cards.size() == 3 and u.step == 0, "A village on the map: three open stalls")
	var before: Dictionary = game.run.raw.duplicate()
	village_pick(u)
	await process_frame
	check(game.run.raw != before and game.run.village_at == 2, "One thing from the village")
	check(game.map_screen.visible and not u.visible, "Then back to the map")
	walk(game, [&"match"])
	await live(game)
	var name := Upgrades.key(taker, stat)
	check(not u.visible and game.state == "play" and game.run.match_no == 2 and game.run.raw.has(name), "The card is given and match two starts")
	check(game.hud.away_name == game.run.opponent().short and game.run.opponent().pool == "normal", "Match two is against a normal team")
	game.m.score = [0, 1]
	game.half = 2
	game.seconds = 0.01
	for f in 3:
		await physics_frame
	check(game.verdict == "life" and game.hud.run_end == "life" and game.run.lives() == 1, "Solo on Normal, a loss costs one of two lives")
	game.go_on()
	check(game.map_screen.visible and game.run.match_no == 3 and not u.visible, "No upgrade after a loss: on to the map")
	game.line_up()
	check(game.select.visible and not game.running and game.run == null and not game.map_screen.visible, "Leave the run: back to the line-up")
	# First to 3, a golden goal, and the window after match three.
	game.open_run()
	s.open(game.look, 42)
	s.captain = &"gull"
	s.signed = [&"troll", &"inky", &"king"]
	s.keeper = &"bucket"
	s.format = 0
	s.go_to(6)
	s.handle("ok")
	walk(game, [&"match"])
	await live(game)
	check(game.target == 3 and game.seconds > 179 and game.half == 2, "First to 3 is one period with a 3 minute cap")
	game.m.score = [1, 1]
	game.seconds = 0.01
	for f in 3:
		await physics_frame
	check(game.state == "count" and game.golden and game.m.score == [1, 1], "Level when time runs out: 3-2-1, then next goal wins")
	await live(game)
	game.m.score = [2, 1]
	game.hud.scorer = 0
	game.state = "goal"
	game.freeze = 0.01
	for f in 3:
		await physics_frame
	check(game.state == "over" and game.verdict == "next", "The golden goal ends the match")
	game.run.match_no = Run.BREAK
	var derby: int = game.run.map().rows[game.run.map().plan.find(&"derby")][0]
	game.run.at = derby
	game.verdict = "next"
	game.go_on()
	game.upgrade.handle("ok")
	game.upgrade.handle("ok")
	await live(game)
	check(game.upgrade.visible and game.upgrade.relic and game.state == "ready", "After the upgrade comes a relic")
	game.upgrade.handle("ok")
	await live(game)
	check(game.upgrade.visible and game.upgrade.window and not game.upgrade.relic, "Then the transfer window")
	game.upgrade.handle("ok")
	game.upgrade.handle("right")
	game.upgrade.handle("ok")
	var signing: StringName = game.upgrade.card().players[1]
	game.upgrade.handle("right")
	game.upgrade.handle("ok")
	check(game.map_screen.visible, "Then the map")
	game.run.at = game.run.node(derby).next[0] # past the stop after the derby
	game.map_screen.open(game.run, game.look)
	walk(game, [&"match"])
	await live(game)
	check(game.run.squad[2] == signing and game.state == "play" and game.run.match_no == Run.BREAK + 1, "Sign a player for the third slot, then the second half starts")
	check(game.run.opponent().pool == "hard", "The second half is harder")
	game.target = 0
	game.half = 2
	game.m.score = [2, 2]
	game.seconds = 0.01
	for f in 3:
		await physics_frame
	check(game.golden and game.state == "count", "A timed solo match never ends level: overtime, first goal wins")
	game.queue_free()
	await process_frame

func village() -> void:
	var r := Run.new(5, SQUAD)
	# Villages are stops on the season map now (run/map.gd), not fixed before every match.
	var villages := 0
	for sd in 20:
		villages += Run.new(sd, SQUAD).map().nodes.filter(func(n): return n.kind == &"village").size()
	check(villages > 20, "Villages stand on the season map (%d on 20 maps)" % villages)
	r.match_no = 5
	var offer := r.village_offer()
	var stalls := {}
	for c in offer:
		stalls[c.stall] = true
	check(offer.size() == 3 and stalls.size() == 3, "Three different stalls are open")
	var a := Run.new(5, SQUAD)
	a.match_no = 5
	var b := Run.new(5, SQUAD)
	b.match_no = 5
	check(a.village_offer() == b.village_offer(), "Same seed, same stalls for everyone")
	var seen := {}
	for m in range(2, 7):
		for sd in 30:
			var x := Run.new(sd, SQUAD)
			x.match_no = m
			for c in x.village_offer():
				seen[c.stall] = true
	check(seen.size() == 5, "All five stalls turn up")
	var lab := {"kind": "lab", "stall": &"lab", "stat": &"speed", "rarity": &"epic", "curse": &"shot_power"}
	r.visit(lab, SQUAD[1])
	check(r.bonus(SQUAD[1], &"speed") > 0 and r.bonus(SQUAD[1], &"shot_power") < 0 and r.village_at == 5, "Laboratory: a big card and a curse on the same player")
	var mods: Array = Upgrades.mods(r.raw)
	var slower := false
	for md in mods:
		if md.to.id == SQUAD[1] and md.stat == "shot" and md.mul < 1:
			slower = true
	check(slower, "The curse reaches the match")
	var t := Run.new(5, SQUAD)
	t.visit({"kind": "camp", "stall": &"coach", "stat": &"shot_power", "rarity": &"common"})
	check(t.bonus(SQUAD[0], &"shot_power") > 0 and t.bonus(SQUAD[3], &"shot_power") > 0 and t.bonus(SQUAD[4], &"shot_power") == 0, "The coach: every outfield player, not the keeper")
	t.visit({"kind": "mystery", "stall": &"mystery", "stat": &"speed", "rarity": &"legendary", "gift": true}, SQUAD[2])
	check(t.bonus(SQUAD[2], &"speed") == Stats.step_of(&"speed", &"legendary"), "Mystery tent, lucky: a Legendary card")
	t.visit({"kind": "mystery", "stall": &"mystery", "stat": &"speed", "rarity": &"legendary", "gift": false}, SQUAD[3])
	check(t.bonus(SQUAD[3], &"speed") < 0, "Mystery tent, unlucky: a curse")
	var new_id: StringName = &"chameleon"
	t.visit({"kind": "transfer", "stall": &"market", "players": [new_id]}, &"", 2, new_id)
	check(t.squad[2] == new_id and not t.window_done, "The market signs a player without closing the winter window")

func _initialize() -> void:
	go.call_deferred()

func go() -> void:
	cards()
	applied()
	endings()
	window()
	village()
	await flow()
	print("Failures: %d" % failed)
	quit(failed)
