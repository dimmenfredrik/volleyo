# Run from the project directory with godot --headless -s tests/test_run.gd
# Philosophies change the match the way their cards say, and the draft is fair and repeatable.
extends SceneTree
const Match = preload("res://match.gd")
const Loadout = preload("res://run/loadout.gd")
const Draft = preload("res://run/draft.gd")
const Roster = preload("res://characters/roster.gd")
const Philosophies = preload("res://run/philosophies.gd")

const DT := 1.0 / 60
const HOME := [&"gull", &"troll", &"inky", &"king", &"bucket"]
const AWAY := [&"skull", &"hound", &"moth", &"chilli", &"yeti"]
var failed := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL  ", description)
	else:
		print("PASS  ", description)

func game(home := &"sunday_league", away := &"sunday_league"):
	var m = Match.new()
	m.load_teams(Loadout.build(HOME, home), Loadout.build(AWAY, away))
	m.reset(0)
	return m

func tick(m, input := {}) -> void:
	m.event = ""
	m.step(DT, input)

# One home player on the ball, everyone else far away.
func duel(home: StringName):
	var m = game(home)
	for j in 10:
		m.p[j] = Vector2(-20 + j * .1, 28 if j < 5 else -28)
	m.p[0] = Vector2.ZERO
	m.p[6] = Vector2(0, -1.5)
	m.claim(6)
	m.shield = 0
	m.controlled = 0
	return m

func loadouts() -> void:
	var plain = Loadout.build(HOME)
	var gadget = Loadout.build(HOME, &"gadget_fc")
	check(plain.who[0] == Roster.find(&"gull"), "Without modifiers a loadout uses the characters as they are")
	check(is_equal_approx(gadget.who[0].cooldown, 3.75) and is_equal_approx(gadget.who[0].speed, 8.55),
		"Gadget FC shortens cooldowns and slows everyone in its own copy")
	check(Roster.find(&"gull").cooldown == 5.0 and Roster.find(&"gull").speed == 9.0, "The original Gull is untouched")
	var tagged = Loadout.build(HOME, &"sunday_league", [{"to": {"tag": "heavy"}, "stat": "speed", "add": 1.0}])
	check(tagged.who[1].speed == 8.6 and tagged.who[0].speed == 9.0, "A modifier for a tag reaches only characters with it")
	var both = Loadout.build([&"gull", &"gull", &"inky", &"king", &"bucket"], &"sunday_league", [{"to": {"id": "gull"}, "stat": "cooldown", "mul": .5}])
	check(both.who[0].cooldown == 2.5 and both.who[1].cooldown == 2.5 and both.who[2].cooldown == 6.0, "Two Gulls in one squad both get a Gull modifier")

func bruisers() -> void:
	var stun := []
	var start := []
	for style in [&"sunday_league", &"bruisers"]:
		var m = duel(style)
		m.facing[0] = Vector2.UP
		m.p[6] = Vector2(0, -1.2)
		m.tackle(0, false)
		stun.append(m.stun[6])
		var r = game(style)
		r.p[2] = Vector2.ZERO
		r.v[2] = Vector2.ZERO
		r.owner = -1
		r.ball = Vector2(20, 20)
		r.controlled = 2
		for f in 6:
			tick(r, {"move": Vector2.RIGHT})
		start.append(r.v[2].length())
	check(is_equal_approx(stun[0], .32) and is_equal_approx(stun[1], .52), "Bruisers' tackles knock down for 0.52 s instead of 0.32 s")
	check(start[1] < start[0] * .94, "Bruisers are slower off the mark (%.2f against %.2f m/s after 0.1 s)" % [start[1], start[0]])

func counter() -> void:
	var m = duel(&"counter_punch")
	m.facing[0] = Vector2.UP
	m.p[6] = Vector2(0, -1.2)
	m.tackle(0, false)
	check(m.owner == 0 and m.boost[0] == 3.0, "Counter Punch: winning the ball starts a 3 s boost")
	var plain = duel(&"sunday_league")
	plain.facing[0] = Vector2.UP
	plain.p[6] = Vector2(0, -1.2)
	plain.tackle(0, false)
	for d in [m, plain]:
		d.p[6] = Vector2(25, 30) # out of the way, so only the clock matters
	for f in 60:
		tick(m, {"move": Vector2.RIGHT})
		tick(plain, {"move": Vector2.RIGHT})
	check(m.v[0].length() > plain.v[0].length() * 1.05, "...and the team runs faster while it lasts")
	for f in 60 * 3:
		for j in range(5, 10):
			m.stun[j] = 1.0 # nobody wins it back meanwhile
		tick(m, {"move": Vector2.ZERO})
	check(m.boost[0] == 0 and m.pace(0) == .97, "...and it wears off, and they are a step slower")
	m.spell[0] = 7.0
	check(is_equal_approx(m.rhythm(0), .85), "Passes slow down after 6 s on the ball")

func tiki() -> void:
	var m = game(&"tiki_taka")
	for j in range(5, 10):
		m.p[j] = Vector2(-20 + j * .1, -28)
	var speeds := []
	for n in 3:
		var from: int = m.owner
		var to := 2 if from != 2 else 3
		m.p[from] = Vector2(0, 0)
		m.p[to] = Vector2(10, 0)
		m.ball = m.p[from]
		m.launch(from, {"target": to}, false, false)
		speeds.append(m.bv.length())
		for f in 120:
			tick(m)
			if m.owner >= 0:
				break
	check(m.chain[0] == 3, "Tiki-Taka counts passes in a row (%d)" % m.chain[0])
	check(speeds[1] > speeds[0] and speeds[2] > speeds[1] and is_equal_approx(m.rhythm(0), 1.12), "...and each pass in the chain is quicker")
	m.claim(6)
	check(m.chain[0] == 0, "...and the chain breaks when the other team wins the ball")
	var near := []
	for style in [&"sunday_league", &"tiki_taka"]:
		for y in [-25.0, 0.0]:
			var g = game(style)
			g.p[0] = Vector2(0, y)
			g.ball = g.p[0]
			g.charge = 1
			g.launch(0, {"move": Vector2.ZERO}, true, false)
			near.append(g.bv.length())
	check(near[0] == near[2] and is_equal_approx(near[3], near[1] * .75), "Tiki-Taka shots from over 20 m lose a quarter, close ones do not")

func fair_draft() -> void:
	var same := true
	for round in 3:
		same = same and Draft.offer(77, 0, round, []) == Draft.offer(77, 1, round, [])
	check(same, "Everyone in a lobby sees the same shared cards")
	check(Draft.offer(77, 0, 0, []) == Draft.offer(77, 0, 0, []) and Draft.offer(77, 0, 0, []) != Draft.offer(78, 0, 0, []),
		"The same seed gives the same draft, another seed another one")
	var never := true
	var sizes := true
	for seed in 200:
		var captain := Draft.lucky(seed, 0)
		var taken := [captain]
		for round in 3:
			var cards := Draft.offer(seed, 0, round, taken, &"bruisers")
			sizes = sizes and cards.size() >= 3 and cards.size() <= 4
			for id in cards:
				never = never and not id in taken and not Roster.find(id).is_keeper()
			taken.append(cards[seed % cards.size()])
	check(never and sizes, "Captains, earlier picks and keepers are never offered, and there are always 3-4 cards")
	var hits := 0
	for seed in 100:
		var cards := Draft.offer(seed, 0, 0, [], &"bruisers")
		if cards.size() == 4:
			for tag in Roster.find(cards[3]).tags:
				hits += 1 if tag in Philosophies.find(&"bruisers").likes else 0
	check(hits >= 90, "The philosophy card fits the philosophy (%d of 100)" % hits)
	var scout := Draft.scout(5, 0)
	check(scout.size() == 3 and Draft.lucky(5, 0) == scout[0] and Draft.scout(5, 1) != scout or Draft.scout(6, 1) != scout,
		"Scout's Choice offers three captains, Feeling Lucky takes the first")
	var squad := Draft.squad(&"troll", [&"gull", &"moth", &"chilli"], Draft.keeper_offer(5)[0])
	var m = Match.new()
	m.load_teams(Loadout.build(squad, &"bruisers"), Loadout.build(AWAY))
	m.reset(0)
	for f in 600:
		tick(m, {"move": Vector2(sin(f * .02), -1), "skill": f % 100 == 0})
	check(m.who[0].id == &"troll" and m.who[4].is_keeper(), "A drafted squad with its captain first plays a match")

func _initialize() -> void:
	loadouts()
	bruisers()
	counter()
	tiki()
	fair_draft()
	if failed == 0:
		print("ALL PASSED")
	quit(failed)
