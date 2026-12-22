# Run from the project directory with godot --headless -s tests/test_weather.gd
extends SceneTree

const Weather = preload("res://run/weather.gd")
const Run = preload("res://run/run.gd")
const Roster = preload("res://characters/roster.gd")
const Loadout = preload("res://run/loadout.gd")
const SQUAD: Array = [&"gull", &"troll", &"inky", &"king", &"bucket"]
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func season():
	var wet := 0
	var total := 0
	var repeats := 0
	var kinds := {}
	for sd in 400:
		var s := Weather.season(sd, Run.LENGTH)
		check(s.size() == Run.LENGTH and s[0] == &"", "Seed %d: nine matches, the warm-up is clear" % sd) if sd < 2 else null
		if s[0] != &"":
			repeats += 1000
		for n in range(1, s.size()):
			total += 1
			if s[n] != &"":
				wet += 1
				kinds[s[n]] = true
				if s[n] == s[n - 1]:
					repeats += 1
	var share := wet / float(total)
	check(share > .33 and share < .47, "About 40 %% of matches have weather (%.0f %%)" % (share * 100))
	check(repeats == 0, "Never the same weather twice in a row, never in the warm-up")
	check(kinds.size() == 4, "Rain, wind, heat and snow all turn up")
	check(Weather.season(9, 6) == Weather.season(9, 6), "Same seed, same weather for the whole lobby")

func team_for(kind: StringName) -> Dictionary:
	var t := Loadout.build([&"inky", &"king", &"chilli", &"gull", &"yeti"])
	Weather.apply(kind, t)
	return t

func synergies():
	var rain := team_for(&"rain")
	check(is_equal_approx(rain.who[0].speed, Roster.find(&"inky").speed * 1.06) and is_equal_approx(rain.who[1].speed, Roster.find(&"king").speed * 1.06), "Rain: slimy Inky and hopping King run 6 % faster")
	check(rain.who[2].reach < Roster.find(&"chilli").reach and rain.rules.weather == &"rain", "Rain: Chilli's blast is shorter")
	check(Roster.find(&"inky").speed == 8.4, "The original characters are untouched")
	var wind := team_for(&"wind")
	check(wind.who[3].duration > Roster.find(&"gull").duration and wind.who[3].speed < Roster.find(&"gull").speed, "Wind: Gull's dash lasts longer, but the lightweight is slower")
	var heat := team_for(&"heat")
	check(heat.who[3].cooldown > Roster.find(&"gull").cooldown and heat.who[2].reach > Roster.find(&"chilli").reach, "Heat: specials recharge slower, Chilli's blast reaches further")
	check(heat.who[4].keeper_reflex < Roster.find(&"yeti").keeper_reflex, "Heat: Yeti in goal is slower to react")
	var snow := team_for(&"snow")
	check(snow.who[4].speed > Roster.find(&"yeti").speed, "Snow: Yeti likes it")
	var most := 0.0
	for kind in Weather.KINDS:
		var t := team_for(kind)
		for k in 5:
			var base = Roster.find(t.who[k].id)
			for stat in ["speed", "reach", "duration", "cooldown", "keeper_reflex"]:
				var b: float = base.get(stat)
				if b > 0:
					most = maxf(most, absf(t.who[k].get(stat) / b - 1))
	check(most <= .2001, "No single number moves more than the table says (%.2f)" % most)

func roll_distance(kind: StringName) -> float:
	var m = load("res://match.gd").new()
	m.set_weather(kind)
	m.reset(0)
	for i in 10:
		m.p[i] = Vector2(30, 30)
	m.owner = -1
	m.ball = Vector2(0, 10)
	m.height = 0
	m.vz = 0
	m.bv = Vector2(0, -12)
	m.intended = -1
	for t in 120:
		m.flight(1.0 / 60)
	return 10 - m.ball.y

func physics():
	check(roll_distance(&"rain") > roll_distance(&"") * 1.05, "Rain: a pass on the grass rolls further")
	check(roll_distance(&"snow") < roll_distance(&""), "Snow: it stops sooner")
	var m = load("res://match.gd").new()
	m.set_weather(&"wind")
	m.reset(0)
	m.owner = -1
	m.ball = Vector2(0, 0)
	m.bv = Vector2(0, -15)
	m.vz = 10
	m.height = .1
	for t in 30:
		m.flight(1.0 / 60)
	check(m.ball.x > .4, "Wind: a ball in the air drifts sideways (%.2f m)" % m.ball.x)
	var r := Run.new(3, SQUAD)
	var found := false
	for n in range(2, 7):
		r.match_no = n
		if r.weather() != &"":
			var teams: Array = r.teams()
			found = teams[0].rules.get("weather") == r.weather() and teams[1].rules.get("weather") == r.weather()
			var mm = load("res://match.gd").new()
			mm.load_teams(teams[0], teams[1])
			found = found and mm.weather == r.weather()
			break
	check(found, "A run puts the weather on both teams and into the match")

func _initialize():
	season()
	synergies()
	physics()
	print("Failures: %d" % failed)
	quit(failed)
