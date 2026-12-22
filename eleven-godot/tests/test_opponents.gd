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
	var all_teams: Array = Opponents.EASY + Opponents.NORMAL + Opponents.HARD + Opponents.BOSSES
	var sound := true
	for team in all_teams:
		for id in team.squad:
			sound = sound and Roster.find(id) != null
		sound = sound and team.squad.size() == 5 and Roster.find(team.squad[4]).tags.has(&"keeper")
		sound = sound and (team.style == &"" or Philosophies.TABLE.has(team.style))
		sound = sound and team.has("short") and team.short.length() <= 8
	check(sound, "Every team has five real characters, a keeper last, a real style and a short name")
	check(Opponents.HARD.size() >= 5, "The hard pool has a team for every hard slot (%d teams)" % Opponents.HARD.size())

	var main_repeats := 0
	var offer_repeats := 0
	var seen_hard := {}
	for seed in 300:
		var names := {}
		for n in range(1, 7):
			names[Opponents.pick(seed, n).name] = true
		if names.size() != 6:
			main_repeats += 1
		# Every hard team a run can show you: matches 4 and 5, and the tough matches on the map at 2, 4 and 5.
		var hard := {}
		for team in [Opponents.pick(seed, 4), Opponents.pick(seed, 5), Opponents.back_road(seed, 2), Opponents.back_road(seed, 4), Opponents.back_road(seed, 5)]:
			hard[team.name] = true
			seen_hard[team.name] = true
		if hard.size() != 5:
			offer_repeats += 1
	check(main_repeats == 0, "On the main road nobody turns up twice (%d of 300 runs repeat)" % main_repeats)
	check(offer_repeats == 0, "Tough matches and hard matches never show the same team twice (%d of 300 runs repeat)" % offer_repeats)
	check(seen_hard.size() == Opponents.HARD.size(), "Every hard team turns up now and then")
	check(Opponents.back_road(9, 3) == Opponents.back_road(9, 3) and Opponents.pick(9, 4) == Opponents.pick(9, 4), "Same seed, same teams")
	plans()
	print("Failures: %d" % failed)
	quit(failed)

func plans() -> void:
	var told := true
	for team in Opponents.NORMAL + Opponents.HARD + Opponents.BOSSES:
		var plan := Opponents.plan(team)
		told = told and plan.get("name", "") != "" and plan.get("line", "") != "" and plan.get("beat", "") != "" and not plan.cpu.is_empty()
	check(told, "Every team from match 2 on has a plan, and you are told how to beat it")
	check(Opponents.EASY.all(func(team): return Opponents.plan(team).is_empty()), "The warm-up teams have none")
	var hunters: Dictionary = Opponents.HARD[0]
	check(Opponents.plan_cpu(hunters, 2).cpu_press < Opponents.plan_cpu(hunters, 4).cpu_press and Opponents.plan_cpu(hunters, 4).cpu_press < Opponents.plan_cpu(hunters, 5).cpu_press, "A plan grows from match to match")
	var Run = load("res://run/run.gd")
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	var calm = Run.new(5, squad)
	calm.match_no = 6
	var final = Run.new(5, squad, &"sunday_league", 1, 0, Run.Heat.TOP)
	final.match_no = 6
	check(calm.teams()[1].rules.get("cpu_watch", 1.0) < 1.6, "Without heat the final plays only a part of its plan")
	check(final.teams()[1].rules.get("cpu_watch", 1.0) == 2.0 and not final.teams()[0].rules.has("cpu_watch"), "In the final their keeper watches you, and yours does not change")
	var baby = Run.new(5, squad, &"sunday_league", 0)
	baby.match_no = 6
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
