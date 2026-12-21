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
	print("Failures: %d" % failed)
	quit(failed)
