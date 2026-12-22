# Run from the project directory with godot --headless -s tests/test_relic_hooks.gd
# Event relics (run/relic_hooks.gd), the fixed modifier order and the generic relics.
extends SceneTree
const Run = preload("res://run/run.gd")
const Relics = preload("res://run/relics.gd")
const RelicHooks = preload("res://run/relic_hooks.gd")
const Loadout = preload("res://run/loadout.gd")
const Roster = preload("res://characters/roster.gd")
const Weather = preload("res://run/weather.gd")
const Pitch = preload("res://pitch.gd")
const Match = preload("res://match.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

## A match with these event relics on your side. target 0 is a timed match.
func with_relics(relics: Array, target := 0):
	var home := Loadout.build(Roster.DEFAULT_LINEUP.slice(0, 5))
	if not relics.is_empty():
		home.rules["relics"] = relics
		home.rules["target"] = target
	var m = Match.new()
	m.load_teams(home, Loadout.build(Roster.DEFAULT_LINEUP.slice(5)))
	m.new_match()
	m.reset(0)
	return m

## The ball crosses a goal line: team 0 scores at the top (y < 0), team 1 at the bottom.
func shot_in(m, team: int) -> void:
	m.reset(0)
	m.owner = -1
	m.last_touch = 3 if team == 0 else 8
	m.height = 0.0
	m.vz = 0.0
	var dir := -1.0 if team == 0 else 1.0
	m.ball = Vector2(0, dir * (Pitch.L - .1))
	m.bv = Vector2(0, dir * 30)
	m.event = ""
	m.flight(1.0 / 60)

func go():
	# 1. Modifier order: adds, then muls, then caps. The order they were collected never matters.
	var def = Roster.find(&"gull")
	var a := [{"stat": "speed", "mul": 1.1}, {"stat": "speed", "add": .5}, {"stat": "speed", "mul": 1.2}]
	var b := [a[2], a[1], a[0]]
	var one = Loadout.modded(def, a)
	var two = Loadout.modded(def, b)
	check(is_equal_approx(one.speed, two.speed) and is_equal_approx(one.speed, (def.speed + .5) * 1.1 * 1.2), "Add first, then multiply, in any order")
	var capped = Loadout.modded(def, [{"stat": "speed", "max": def.speed + .1}, {"stat": "speed", "mul": 2.0}])
	check(is_equal_approx(capped.speed, def.speed + .1), "Caps come last, after every multiplier")
	check(Loadout.modded(def, []) == def, "No modifiers: the character itself")

	# 2. Generic relics: no character, in the after-derby offer, same for the same seed.
	var generic := Relics.generic()
	check(generic.filter(func(id): return Relics.rarity(id) == &"common").size() == 3 and generic.all(func(id): return not Roster.TABLE.has(id) and Relics.TABLE[id].has("pitch")), "Three common generic relics, and every generic one belongs to no character")
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	var always := true
	for seed in range(1, 40):
		var offer := Relics.offer(seed, squad, [&"gull"])
		always = always and offer.size() == 3 and offer.any(func(id): return id in generic) and offer == Relics.offer(seed, squad, [&"gull"])
	check(always, "Every after-derby offer has a generic relic, the same for the same seed")

	# 3. Without event relics the match has no hooks (quick matches, tests, online).
	var plain = with_relics([])
	check(plain.hooks == null, "No event relics: no hooks")
	shot_in(plain, 1)
	check(plain.score == [0, 1] and plain.event == "goal", "...and their goals count as always")
	var r = Run.new(4, squad)
	r.match_no = 2
	check(not r.teams()[0].rules.has("relics"), "A run without event relics puts nothing in the rules")
	r.relics = [&"gull", &"var_screen"]
	var rt: Array = r.teams()
	check(rt[0].rules.get("relics") == [&"var_screen"] and not rt[1].rules.has("relics"), "Event relics go to your side only")

	# 4. Fixed hook order, whatever order you found them in.
	var h1 = RelicHooks.new({"relics": [&"orange", &"var_screen"]})
	var h2 = RelicHooks.new({"relics": [&"var_screen", &"orange"]})
	check(h1.hooks.size() == 2 and h1.hooks[0] is RelicHooks.BrokenVar and h2.hooks[0] is RelicHooks.BrokenVar, "Hooks run in a fixed order, not the order collected")

	# 5. Broken VAR Screen: their first goal of every match does not count.
	var m = with_relics([&"var_screen"], 3)
	shot_in(m, 1)
	check(m.score == [0, 0] and m.event == "whistle" and m.owner == 4, "VAR: their first goal is called off, your keeper has the ball")
	check(m.hooks.news == "VAR: NO GOAL!" and m.hooks.news_time > 0, "...and the HUD is told")
	shot_in(m, 1)
	check(m.score == [0, 1] and m.event == "goal", "Their second goal counts")
	shot_in(m, 0)
	check(m.score == [1, 1], "Your goals always count")
	m.new_match()
	m.reset(0)
	shot_in(m, 1)
	check(m.score == [0, 0], "The screen breaks again in the next match")

	# 6. Half-time Orange, timed: 8 % faster after half-time, and back to normal next match.
	m = with_relics([&"orange"], 0)
	var before: float = m.pace(0)
	var theirs: float = m.pace(5)
	m.reset(1)
	m.half_time()
	check(is_equal_approx(m.pace(0), before * 1.04) and is_equal_approx(m.pace(5), theirs), "Half-time Orange: your team 4 % faster in the second half, theirs not")
	check(m.hooks.news != "", "...and the HUD says so")
	m.new_match()
	check(is_equal_approx(m.pace(0), before), "A new match starts at normal pace")
	# First to 3 has no half-time: it comes when a side has 2 goals (half of 3, rounded up).
	m = with_relics([&"orange"], 3)
	shot_in(m, 1)
	check(not m.second_half and is_equal_approx(m.pace(0), before), "First to 3: one goal is not half-time yet")
	shot_in(m, 1)
	check(m.second_half and is_equal_approx(m.pace(0), before * 1.04), "First to 3: at 2 goals the orange comes out")
	shot_in(m, 0)
	check(is_equal_approx(m.pace(0), before * 1.04), "Only once a match")
	# Both relics together: VAR first, so a called-off goal does not bring half-time.
	m = with_relics([&"orange", &"var_screen"], 1)
	shot_in(m, 1)
	check(m.score == [0, 0] and not m.second_half, "A goal VAR calls off never counts towards half-time")

	# 7. Grandma's Scarf: rain and snow never slow your team; nobody to keep warm, 5 % faster.
	var snow := [-1, -1]
	var rain := [-1, -1]
	for seed in range(1, 300):
		for n in range(2, Run.LENGTH):
			var w: StringName = Run.new(seed).weather(n) # what the ground lets through
			if w == &"snow" and snow[0] < 0:
				snow = [seed, n]
			if w == &"rain" and rain[0] < 0:
				rain = [seed, n]
	# Snow slows metal: Bucket the keeper.
	var cold = Run.new(snow[0], squad)
	cold.match_no = snow[1]
	cold.relics = []
	var bare: Array = cold.teams()
	cold.relics = [&"grandma_scarf"]
	var warm: Array = cold.teams()
	check(bare[0].who[4].speed < Roster.find(&"bucket").speed and is_equal_approx(warm[0].who[4].speed, Roster.find(&"bucket").speed), "Grandma's Scarf: the snow does not slow Bucket")
	check(is_equal_approx(warm[1].who[0].speed, bare[1].who[0].speed) and warm[0].rules.get("pace", 1.0) == bare[0].rules.get("pace", 1.0), "...only your side, and no extra pace when it had something to do")
	# Rain only hurts hot characters; this squad has none, so the scarf gives 5 % pace.
	var wet = Run.new(rain[0], squad)
	wet.match_no = rain[1]
	wet.relics = []
	var dry: Array = wet.teams()
	wet.relics = [&"grandma_scarf"]
	var cosy: Array = wet.teams()
	check(is_equal_approx(cosy[0].rules.get("pace", 1.0), dry[0].rules.get("pace", 1.0) * 1.08), "Nobody to keep warm in the rain: 8 % faster instead")
	var clear = Run.new(4, squad)
	clear.match_no = 1
	clear.relics = [&"grandma_scarf"]
	var c0: Array = clear.teams()
	clear.relics = []
	check(c0[0].rules.get("pace", 1.0) == clear.teams()[0].rules.get("pace", 1.0), "Clear skies: the scarf does nothing")

	actives()
	print("Failures: %d" % failed)
	quit(failed)

## Active relics: the relic button, once a match.
func actives():
	# 8. Magic Sponge: everyone of yours on the grass gets up.
	var m = with_relics([&"magic_sponge", &"var_screen"], 3)
	check(m.hooks.active() == &"magic_sponge" and m.hooks.charged(), "The Magic Sponge is the active relic, ready at kick-off")
	check(m.use_relic() == &"" and m.hooks.charged(), "Nobody down: pressing it does nothing and keeps it")
	m.stun[1] = 3.0
	m.stun[2] = 2.0
	m.stun[6] = 2.0
	check(RelicHooks.MagicSponge.down(m) == 2, "Two of yours are down")
	check(m.use_relic() == &"magic_sponge", "Press: the sponge fires")
	check(m.stun[1] == 0.0 and m.stun[2] == 0.0 and m.stun[6] == 2.0, "Yours are up at once, theirs stay down")
	check(m.hooks.news == "MAGIC SPONGE!" and m.hooks.fired == &"magic_sponge", "...and the HUD is told")
	m.stun[1] = 3.0
	check(m.use_relic() == &"" and m.stun[1] == 3.0 and not m.hooks.charged(), "Once a match")
	m.new_match()
	check(m.hooks.charged(), "Ready again in the next match")
	shot_in(m, 1)
	check(m.score == [0, 0], "Other event relics still work beside it")

	# 9. Captain's Armband: the whole team sprints flat out for ten seconds.
	m = with_relics([&"captain_armband"], 3)
	var pace: float = m.pace(0)
	var accel: float = m.rules[0].accel
	var theirs: float = m.pace(5)
	check(m.use_relic() == &"captain_armband", "Press: the armband fires")
	check(is_equal_approx(m.pace(0), pace * 1.25) and is_equal_approx(m.rules[0].accel, accel * 1.2) and is_equal_approx(m.pace(5), theirs), "Your team: 25 % faster, 20 % more push-off. Theirs not")
	for k in 540:
		m.step(1.0 / 60, {})
	check(is_equal_approx(m.pace(0), pace * 1.25), "Still on after nine seconds")
	for k in 70:
		m.step(1.0 / 60, {})
	check(is_equal_approx(m.pace(0), pace) and is_equal_approx(m.rules[0].accel, accel), "Back to normal after ten")
	check(m.use_relic() == &"", "Once a match")
	m.use_relic()
	m.new_match()
	check(m.use_relic() == &"captain_armband", "Ready again next match")
	m.new_match()
	check(is_equal_approx(m.pace(0), pace), "A new match in the middle of a sprint starts at normal pace")

	# 10. Only your side has relics, and no relic: no button.
	check(with_relics([&"orange"]).use_relic() == &"" and with_relics([]).use_relic() == &"", "No active relic: the button does nothing")
	var r = Run.new(4, [&"gull", &"troll", &"inky", &"king", &"bucket"])
	r.match_no = 2
	r.relics = [&"captain_armband"]
	var t: Array = r.teams()
	check(t[0].rules.get("relics") == [&"captain_armband"] and not t[1].rules.has("relics"), "Active relics go to your side only")
	check(Relics.active([&"gull", &"captain_armband"]) == &"captain_armband" and Relics.active([&"spare_kit"]) == &"", "Relics.active: the match relic, not the Spare Kit")
