# Run from the project directory with godot --headless -s tests/test_opponents.gd
# The opponent pools: real characters and styles, and no team twice in one run.
extends SceneTree
const Opponents = preload("res://run/opponents.gd")
const Philosophies = preload("res://run/philosophies.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _init():
	var Roster = load("res://characters/roster.gd")
	var all_teams: Array = everyone()
	var sound := true
	for team in all_teams:
		for id in team.squad:
			sound = sound and Roster.find(id) != null
		sound = sound and team.squad.size() == 5 and Roster.find(team.squad[4]).tags.has(&"keeper")
		sound = sound and (team.style == &"" or Philosophies.TABLE.has(team.style))
		sound = sound and team.has("short") and team.short.length() <= 8
	check(sound, "Every team has five real characters, a keeper last, a real style and a short name")
	check(Opponents.GROUNDS.has_all(Opponents.Venues.TABLE.keys()) and Opponents.GROUNDS.values().all(func(g): return g.teams.size() == 6), "Every ground has six teams of its own")

	var repeats := 0
	var belong := true
	var led := true
	var seen := {}
	for seed in 300:
		# Every team a run can show you: the planned road, and the tough matches on the map.
		var names := {}
		for n in range(1, 13):
			var team := Opponents.pick(seed, n)
			names[team.name] = true
			var g: Dictionary = Opponents.GROUNDS[Opponents.Venues.act_ground(seed, (n - 1) / 4)]
			if n % 4 == 0:
				led = led and Roster.find(team.leader) != null and team.leader in team.squad and team.tricks.size() >= 3
				led = led and team.name == g.boss.name and team.beat != ""
			else:
				belong = belong and g.teams.any(func(t): return t.name == team.name)
				names[Opponents.back_road(seed, n).name] = true
		names[Opponents.pick(seed, 13).name] = true
		if names.size() != 22:
			repeats += 1
		seen.merge(names)
	check(repeats == 0, "Nobody turns up twice in a run, tough matches included (%d of 300 runs repeat)" % repeats)
	check(belong, "The teams of an act belong on its ground")
	check(led, "Every act ends with the boss of its ground, who leads a team and can be beaten")
	check(seen.size() == all_teams.size(), "Every team turns up now and then (%d of %d)" % [seen.size(), all_teams.size()])
	check(Opponents.back_road(9, 2) == Opponents.back_road(9, 2) and Opponents.pick(9, 4) == Opponents.pick(9, 4), "Same seed, same teams")
	plans()
	print("Failures: %d" % failed)
	quit(failed)

func everyone() -> Array:
	var out: Array = Opponents.BOSSES.duplicate()
	for g in Opponents.GROUNDS.values():
		out += g.teams
		if g.has("boss"):
			out.append(g.boss)
	return out

func plans() -> void:
	var told := true
	for team in everyone():
		var plan := Opponents.plan(team)
		told = told and plan.get("name", "") != "" and plan.get("line", "") != "" and plan.get("beat", "") != "" and not plan.cpu.is_empty()
	check(told, "Every team from match 2 on has a plan, and you are told how to beat it")
	check(range(50).all(func(sd): return Opponents.plan(Opponents.pick(sd, 1)).is_empty()), "The warm-up team has none")
	var hunters: Dictionary = Opponents.GROUNDS[&"lava"].teams[0]
	check(Opponents.plan_cpu(hunters, 2).cpu_press < Opponents.plan_cpu(hunters, 4).cpu_press and Opponents.plan_cpu(hunters, 4).cpu_press < Opponents.plan_cpu(hunters, 7).cpu_press, "A plan grows from match to match")
	var Run = load("res://run/run.gd")
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	var calm = Run.new(5, squad)
	calm.match_no = Run.LENGTH
	var final = Run.new(5, squad, &"sunday_league", 1, 0, Run.Heat.TOP)
	final.match_no = Run.LENGTH
	check(calm.teams()[1].rules.get("cpu_watch", 1.0) < 1.6, "Without heat the final plays only a part of its plan")
	check(final.teams()[1].rules.get("cpu_watch", 1.0) == 2.0 and not final.teams()[0].rules.has("cpu_watch"), "In the final their keeper watches you, and yours does not change")
	var baby = Run.new(5, squad, &"sunday_league", 0)
	baby.match_no = Run.LENGTH
	check(not baby.teams()[1].rules.has("cpu_watch"), "Baby Mode meets the plain teams")

	var m = load("res://match.gd").new()
	m.reset(0)
	m.p[0] = Vector2(0, -15)
	m.ball = m.p[0]
	for k in 4:
		m.controlled = 0
		m.claim(0)
		m.launch(0, {"move": Vector2(1, 0)}, true, false)
	check(m.habit > .7, "Four shots to the right are remembered (%.2f)" % m.habit)
	m.claim(0)
	var brain = load("res://brain.gd").new()
	m.p[9] = Vector2(0, 2.2 - 35.0)
	var plain: float = brain._keeper(m, 9, 1.0).move.x
	m.rules[1] = m.rules[1].duplicate()
	m.rules[1]["cpu_watch"] = 2.0
	check(plain == 0.0 and brain._keeper(m, 9, 1.0).move.x > .5, "...and a keeper who watches leans that way")
	m.new_match()
	check(m.habit == 0.0, "A new match starts with a clean slate")
	# Hunters
	m.rules[1]["cpu_press"] = 2.0
	m.p[5] = m.p[0] + Vector2(3, 0)
	m.p[6] = m.p[0] + Vector2(-5, 0)
	m.p[7] = Vector2(18, 20)
	m.p[8] = Vector2(-18, 20)
	check(brain._second(m, 5, 5) == 6, "Hunters: a second one goes for the ball")
	m.rules[1].erase("cpu_press")
	check(brain._second(m, 5, 5) == -1, "...and only for them")
