# Run from the project directory with godot --headless -s tests/test_tricks.gd
# Tricks (run/tricks.gd): upgrade cards that change a rule. Each trick's rule in the match
# (run/relic_hooks.gd), Trick II, the seeded offers with their family pull, the upgrade screen,
# and that the other side never gets any, also in a multiplayer season.
extends SceneTree
const Run = preload("res://run/run.gd")
const Tricks = preload("res://run/tricks.gd")
const Loadout = preload("res://run/loadout.gd")
const Roster = preload("res://characters/roster.gd")
const Pitch = preload("res://pitch.gd")
const Match = preload("res://match.gd")

const SQUAD: Array = [&"gull", &"troll", &"inky", &"king", &"bucket"]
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

## A match with these tricks on your side (id -> level). squad: your five, keeper last.
func with_tricks(tricks: Dictionary, squad: Array = SQUAD):
	var home := Loadout.build(squad)
	if not tricks.is_empty():
		home.rules["tricks"] = tricks
		home.rules["target"] = 0
	var m = Match.new()
	m.load_teams(home, Loadout.build(Roster.DEFAULT_LINEUP.slice(5)))
	m.new_match()
	m.reset(0)
	return m

## Player i has the ball where he stands, nobody shielded.
func give(m, i: int) -> void:
	m.claim(i)
	m.shield = 0.0

func go():
	offers()
	stacking()
	chaos()
	tiki()
	cannon()
	loners()
	only_yours()
	screen()
	print("Failures: %d" % failed)
	quit(failed)

func offers() -> void:
	var always := true
	var same := true
	var fits := true
	for seed in 200:
		for round in range(1, 6):
			var r := Run.new(seed, SQUAD)
			r.match_no = round
			var cards: Array = r.offer()
			always = always and cards.size() == 3 and cards[2].get("kind", "") == "trick" and cards[2].level == 1
			same = same and cards == Run.new(seed, SQUAD).offer() if round == 1 else same
			fits = fits and Tricks.fits(cards[2].trick, SQUAD) and not cards[2].trick in [&"bone_rattle", &"tongue_shot"]
	check(always, "Fewer than four tricks: every offer has one, on the last card")
	check(same, "Same seed, same offer")
	check(fits, "A trick for one character only turns up when they are in the squad")
	var skull := [&"skull", &"troll", &"inky", &"chameleon", &"bucket"]
	var seen := {}
	for seed in 300:
		seen[Tricks.offer(seed, 1, skull, {}).trick] = true
	check(seen.has(&"bone_rattle") and seen.has(&"tongue_shot") and seen.has(&"sweeper"), "With Skull and Zazzo their tricks turn up too (%d kinds)" % seen.size())
	check(seen.size() == Tricks.TABLE.size(), "Every trick can be offered")
	# Synergy: a family you own weighs more.
	var base := 0
	var pulled := 0
	var have := {&"bulldozer": 1, &"pile_on": 1}
	for seed in 400:
		base += 1 if Tricks.family(Tricks.offer(seed, 2, SQUAD, {}).trick) == &"chaos" else 0
		pulled += 1 if Tricks.family(Tricks.offer(seed, 2, SQUAD, have).trick) == &"chaos" else 0
	check(pulled > base * 1.6 and pulled > 220, "Own two Chaos tricks: Chaos is offered far more often (%d vs %d of 400)" % [pulled, base])
	var full := {&"bulldozer": 2, &"pile_on": 1, &"one_two": 1, &"curler": 1}
	var shown := 0
	var never_max := true
	for seed in 400:
		var t := Tricks.offer(seed, 3, SQUAD, full)
		if not t.is_empty():
			shown += 1
			never_max = never_max and t.trick != &"bulldozer"
	check(shown > 100 and shown < 230, "Four tricks or more: only sometimes a trick (%d of 400)" % shown)
	check(never_max, "A trick at II is never offered again")
	var strong := true
	for seed in 100:
		var t := Tricks.offer(seed, 4, SQUAD, {&"curler": 1}, true)
		strong = strong and t.level == 2
	check(strong, "A won tough match: the trick comes as Trick II")
	var r := Run.new(195, SQUAD)
	r.match_no = 2
	r.elites[2] = "elite"
	r.finish([3, 1])
	check(r.offer()[2].level == 2, "...in the run's own offer too")

func stacking() -> void:
	var r := Run.new(5, SQUAD)
	r.take({"kind": "trick", "trick": &"curler", "level": 1}, &"")
	check(r.tricks == {&"curler": 1} and r.match_no == 2 and r.taken.is_empty(), "A trick card: learned, on to the next match, no stat changed")
	r.take({"kind": "trick", "trick": &"curler", "level": 2}, &"")
	r.learn({"kind": "trick", "trick": &"curler", "level": 1})
	check(r.tricks[&"curler"] == 2, "The same trick again makes it Trick II, and never more")
	check(Tricks.title(&"curler", 2) == "Curler II" and Tricks.rule(&"curler", 2) != Tricks.rule(&"curler", 1), "Trick II has its own name and rule line")
	var t: Array = r.teams()
	check(t[0].rules.tricks == {&"curler": 2} and not t[1].rules.has("tricks"), "Your team takes its tricks into the match, the other side none")

func chaos() -> void:
	# Bulldozer
	var m = with_tricks({&"bulldozer": 1})
	m.p[5] = m.p[0] + Vector2(0, -1.5)
	give(m, 5)
	m.tackle(0, false)
	check(m.owner == 0 and m.shield >= 1.0 and m.burst[0] > 0 and m.burst_k[0] > 1, "Bulldozer: win the ball in a tackle, untouchable and faster for a moment")
	check(m.hooks.fires.get(&"bulldozer", 0) == 1 and m.hooks.fx[0].kind == "ring", "...and it says so: a pop and a dust ring")
	var plain = with_tricks({})
	plain.p[5] = plain.p[0] + Vector2(0, -1.5)
	give(plain, 5)
	plain.tackle(0, false)
	check(plain.owner == 0 and plain.shield < .5, "Without it the tackle wins the ball but no more")
	# Pile-on
	m = with_tricks({&"pile_on": 1})
	m.knock(0, 6, .5)
	m.knock(1, 7, .5)
	m.hooks.tick(m, DT)
	check(is_equal_approx(m.team_pace[0], 1.2) and is_equal_approx(m.pace(2), m.rules[0].get("pace", 1.0) * 1.2), "Pile-on: two knockdowns, the team runs 20 %% faster")
	for k in 3:
		m.knock(2, 8, .5)
	m.hooks.tick(m, DT)
	check(is_equal_approx(m.team_pace[0], 1.3), "...three at most")
	m.knock(6, 0, .5)
	m.hooks.tick(m, 2.6)
	check(is_equal_approx(m.team_pace[0], 1.0) and is_equal_approx(m.team_pace[1], 1.0), "...gone after 2.5 s, and their knockdowns never count")
	var two = with_tricks({&"pile_on": 2})
	two.knock(0, 6, .5)
	two.hooks.tick(two, 3.5)
	check(two.team_pace[0] > 1.05, "Pile-on II lasts 3.75 s")
	# Shockwave
	m = with_tricks({&"shockwave": 1})
	m.p[5] = m.p[0] + Vector2(0, -2.5)
	m.p[6] = m.p[5] + Vector2(1.5, 0)
	m.p[7] = m.p[5] + Vector2(6, 0)
	give(m, 5)
	m.tackle(0, true)
	check(m.owner == 0 and m.stun[6] > 0 and m.stun[7] <= 0, "Shockwave: a slide that hits also floors the opponent next to him, not one further off")
	m = with_tricks({&"shockwave": 1})
	m.p[5] = m.p[0] + Vector2(0, -1.5)
	m.p[6] = m.p[5] + Vector2(1.5, 0)
	give(m, 5)
	m.tackle(0, false)
	check(m.stun[6] <= 0, "...a standing tackle does not")
	m = with_tricks({&"shockwave": 2})
	m.p[5] = m.p[0] + Vector2(0, -2.5)
	m.p[6] = m.p[5] + Vector2(2.6, 0)
	give(m, 5)
	m.tackle(0, true)
	check(m.stun[6] > 0, "Shockwave II reaches 3 m")

func tiki() -> void:
	# One-two
	var m = with_tricks({&"one_two": 1})
	m.p[1] = Vector2(0, -20) # near goal: a shot from far out loses power
	give(m, 1)
	m.intended = 2
	m.claim(2) # 1 passed to 2
	m.hooks.tick(m, .8)
	m.intended = 1
	m.claim(1) # and straight back
	check(m.charge == 1.0 and m.shooting_player == 1 and m.controlled == 1, "One-two: the ball comes straight back, the shot is fully charged")
	m.step(DT, {"shoot": true})
	m.step(DT, {"release": true})
	check(m.shooting and m.owner == -1 and m.bv.length() > 40, "...a tap fires it at full power (%.1f m/s)" % m.bv.length())
	m = with_tricks({&"one_two": 1})
	give(m, 1)
	m.intended = 2
	m.claim(2)
	m.hooks.tick(m, 2.5)
	m.intended = 1
	m.claim(1)
	check(m.charge == 0.0, "...not when it took longer than 2 s")
	m = with_tricks({&"one_two": 2})
	give(m, 1)
	m.intended = 2
	m.claim(2)
	m.hooks.tick(m, 2.5)
	m.intended = 1
	m.claim(1)
	check(m.charge == 1.0, "One-two II gives 3 s")
	# Metronome
	var kick := []
	for passes in [0, 5]:
		m = with_tricks({&"metronome": 1})
		give(m, 3)
		m.chain[0] = passes
		m.launch(3, {"placement": 0.0}, true, false)
		kick.append(m.bv.length())
	m = with_tricks({&"metronome": 1})
	m.chain[0] = 9
	check(is_equal_approx(m.hooks.shot_power(m, 3), 1.15), "...five passes at most count")
	check(is_equal_approx(kick[1] / kick[0], 1.15), "Metronome: five passes in a row, shots 15 %% harder (%.1f -> %.1f)" % kick)
	m = with_tricks({&"metronome": 1})
	give(m, 1)
	m.intended = 2
	m.claim(2)
	check(m.chain[0] == 1 and m.hooks.fx[-1].n == 1, "...every pass counts, and the counter goes up")
	m.claim(6)
	m.claim(2)
	check(m.chain[0] == 0, "...losing the ball resets it")
	# Through Ball
	m = with_tricks({&"through_ball": 1})
	give(m, 1)
	m.p[2] = m.p[1] + Vector2(6, -4)
	m.v[2] = Vector2(0, -8)
	m.launch(1, {"target": 2}, false, false)
	var lead: Vector2 = m.p[2] + m.v[2] * .8
	check(m.burst[2] > 0 and m.bv.normalized().dot(m.ball.direction_to(lead)) > .999, "Through Ball: the pass goes into the runner's path and he sprints")
	m = with_tricks({&"through_ball": 1})
	give(m, 1)
	m.p[2] = m.p[1] + Vector2(6, -4)
	m.v[2] = Vector2.ZERO
	m.launch(1, {"target": 2}, false, false)
	check(m.burst[2] == 0, "...a teammate standing still gets a plain pass")
	m = with_tricks({&"through_ball": 1})
	give(m, 1)
	m.p[2] = m.p[1] + Vector2(6, 4)
	m.v[2] = Vector2(0, -8)
	m.launch(1, {"target": 2}, false, false)
	check(m.burst[2] == 0, "...and so does a pass backwards")

func cannon() -> void:
	# Long Range
	for case in [[Vector2(0, -12), 2], [Vector2(0, -25), 1]]:
		var m = with_tricks({&"long_range": 1})
		m.owner = -1
		m.last_touch = 1
		m.shooting = true
		m.shot_by = 1
		m.shot_from = case[0]
		m.ball = Vector2(0, -(Pitch.L - .1))
		m.bv = Vector2(0, -30)
		m.height = 0.0
		m.flight(DT)
		check(m.score[0] == case[1], "Long Range: a goal shot from y %.0f counts %d" % [case[0].y, case[1]])
	var m2 = with_tricks({&"long_range": 2})
	m2.shot_by = 1
	m2.shot_from = Vector2(0, -12)
	m2.ball = Vector2(0, -12)
	var one = with_tricks({&"long_range": 1})
	one.ball = Vector2(0, -12)
	check(m2.hooks.goal_value(m2, 0) == 2 and m2.hooks.goal_value(m2, 1) == 1, "...their goals stay single")
	check(is_equal_approx(m2.hooks.shot_power(m2, 1), 1.15) and one.hooks.shot_power(one, 1) == 1.0 and m2.hooks.shot_power(m2, 6) == 1.0, "Long Range II: shots from out there fly 15 %% harder")
	# Curler
	var m = with_tricks({&"curler": 1})
	m.p[1] = Vector2(-4, -14)
	give(m, 1)
	m.charge = .8
	m.shooting_player = 1
	m.stun[9] = 9.0 # the keeper stays out of it
	m.launch(1, {"move": Vector2(1, 0)}, true, false)
	var start_x: float = m.bv.x
	check(m.curl.x < 0 and m.reflex_cut < 1.0, "Curler: a charged shot curls, and the keeper reads it later")
	var mid_x := start_x
	for k in 120:
		if m.owner >= 0 or absf(m.ball.y) >= Pitch.L - .3 or m.event == "goal":
			break
		m.flight(DT)
		if k == 15:
			mid_x = m.bv.x
	check(mid_x < start_x - 2 and absf(m.ball.x - 4.3) < 2.0, "...it bends and still ends near where it was aimed (x %.1f, bv.x %.1f -> %.1f)" % [m.ball.x, start_x, mid_x])
	var straight = with_tricks({&"curler": 1})
	give(straight, 1)
	straight.charge = .2
	straight.shooting_player = 1
	straight.launch(1, {"move": Vector2(1, 0)}, true, false)
	check(straight.curl == Vector2.ZERO, "...a quick tap does not curl")
	# Rebound
	m = with_tricks({&"rebound": 1})
	var back := []
	for k in 2:
		m.reset(0)
		m.p[1] = Vector2(0, -20)
		give(m, 1)
		m.launch(1, {"placement": 0.0}, true, false)
		m.flight(DT)
		m.p[9] = m.ball
		m.flight(DT)
		back.append(m.intended == 1 and m.owner == -1 and m.bv.dot(m.p[1] - m.ball) > 0)
	check(back == [true, false], "Rebound: the first save bounces back to the shooter, the next one not")
	m = with_tricks({&"rebound": 2})
	back = []
	for k in 2:
		m.reset(0)
		m.p[1] = Vector2(0, -20)
		give(m, 1)
		m.launch(1, {"placement": 0.0}, true, false)
		m.flight(DT)
		m.p[9] = m.ball
		m.flight(DT)
		back.append(m.intended == 1)
	check(back == [true, true], "Rebound II: every save")

func loners() -> void:
	# Tongue Shot (Zazzo)
	var zazzo := [&"gull", &"chameleon", &"inky", &"king", &"bucket"]
	for on in [true, false]:
		var m = with_tricks({&"tongue_shot": 1} if on else {}, zazzo)
		m.owner = -1
		m.p[1] = Vector2(-6, -2)
		m.facing[1] = Vector2(-1, 0)
		m.ball = m.p[1] + Vector2(-3, 0)
		m.bv = Vector2.ZERO
		m.height = 0.0
		m.activate(1)
		if on:
			check(m.shooting and m.owner == -1 and m.bv.y < -25, "Tongue Shot: Zazzo's tongue catches the ball sideways at halfway and spits it at goal")
		else:
			check(m.owner == 1 and not m.shooting, "...without it the tongue just pulls the ball in")
	# Sweeper Keeper
	var m = with_tricks({&"sweeper": 1})
	give(m, 4)
	m.dribble(DT)
	check(m.sweeping(4) and m.height == 0.0, "Sweeper Keeper: the keeper puts the ball at his feet")
	var robbed := []
	for on in [true, false]:
		m = with_tricks({&"sweeper": 1} if on else {})
		give(m, 4)
		m.p[5] = m.ball + Vector2(.3, 0)
		m.dribble(DT)
		m.p[5] = m.ball + Vector2(.3, 0)
		m.step(DT, {})
		robbed.append(m.owner >= 5)
	check(robbed == [true, false], "...so he can be robbed out there; a plain keeper never can")
	var keep = with_tricks({&"sweeper": 1})
	give(keep, 4)
	var y0: float = keep.p[4].y
	for k in 90:
		keep.step(DT, {})
		if keep.owner != 4:
			break
	check(keep.p[4].y < y0 - 4 and keep.hooks.fires.get(&"sweeper", 0) == 1, "...and the computer carries it out of the box (%.1f m)" % (y0 - keep.p[4].y))
	# Bone-rattle (Skull)
	var skull := [&"gull", &"skull", &"inky", &"king", &"bucket"]
	m = with_tricks({&"bone_rattle": 1}, skull)
	m.p[5] = m.p[1] + Vector2(1, 0)
	give(m, 5)
	m.power[1] = .3
	m.v[1] = Vector2(19, 0)
	m.hooks.contact(m, 1, 5)
	check(m.owner == -1 and m.stun[5] <= 0 and m.bv.x > 0, "Bone-rattle: Skull's Dash knocks the ball loose")
	m = with_tricks({&"bone_rattle": 2}, skull)
	m.p[5] = m.p[1] + Vector2(1, 0)
	give(m, 5)
	m.power[1] = .3
	m.hooks.contact(m, 5, 1)
	check(m.owner == -1 and m.stun[5] > 0, "Bone-rattle II floors him too, whichever way round they touch")
	m = with_tricks({&"bone_rattle": 1}, skull)
	m.p[5] = m.p[1] + Vector2(1, 0)
	give(m, 5)
	m.hooks.contact(m, 1, 5)
	check(m.owner == 5, "...only while he dashes")

## Tricks are yours: the computer's tackles, passes and shots never set them off. And a whole
## match with every trick at II, solo and in a multiplayer season, runs without trouble.
func only_yours() -> void:
	var m = with_tricks({&"bulldozer": 2, &"pile_on": 2, &"one_two": 2, &"metronome": 2, &"rebound": 2})
	m.p[0] = m.p[5] + Vector2(0, 1.5)
	give(m, 0)
	m.facing[5] = Vector2(0, 1)
	m.tackle(5, false)
	m.hooks.tick(m, DT)
	m.intended = 7
	m.claim(7)
	m.intended = 6
	m.claim(6)
	check(m.owner == 6 and m.hooks.fires.is_empty() and m.team_pace[1] == 1.0 and m.shield < .5, "Their tackles and passes never set off your tricks")
	var all := {}
	var squad := [&"skull", &"chameleon", &"inky", &"king", &"bucket"]
	for id in Tricks.TABLE:
		all[id] = 2
	for solo in [true, false]:
		var r := Run.new(31, squad)
		r.solo = solo
		r.tricks = all.duplicate()
		var t: Array = r.teams()
		var game = Match.new()
		game.load_teams(t[0], t[1])
		game.new_match()
		game.reset(0)
		var ok: bool = not t[1].rules.has("tricks") and t[0].rules.tricks.size() == Tricks.TABLE.size()
		for k in 60 * 120:
			game.step(DT, {"move": game.p[game.controlled].direction_to(game.ball if game.owner != game.controlled else Vector2(0, -Pitch.L)), "sprint": true,
				"shoot": game.owner == game.controlled and game.p[game.controlled].y < -18, "pass": k % 97 == 0, "skill": k % 211 == 0})
			if game.event == "goal":
				game.reset(1 if game.ball.y < 0 else 0)
			ok = ok and game.ball.is_finite() and absf(game.ball.x) < Pitch.W + 6 and absf(game.ball.y) < Pitch.L + 8
		check(ok, "%s: two minutes with every trick at II, nothing breaks (%d-%d, fired %s)" % ["Solo" if solo else "Multiplayer", game.score[0], game.score[1], game.hooks.fires])

func screen() -> void:
	var u = preload("res://upgrade.gd").new()
	root.add_child(u)
	var r := Run.new(8, SQUAD)
	u.open(r, 0)
	var k := -1
	for i in u.cards.size():
		if u.cards[i].get("kind", "") == "trick":
			k = i
	check(k == 2, "The upgrade screen shows the trick card")
	var id: StringName = u.cards[k].trick
	var finished := [0]
	u.done.connect(func(): finished[0] += 1)
	u.handle("right")
	u.handle("right")
	u.handle("ok")
	check(finished[0] == 1 and r.tricks.get(id, 0) == 1 and r.match_no == 2, "Pick it: learned at once, nobody to choose")
	u.queue_free()
