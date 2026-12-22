# Run from the project directory with godot --headless -s tests/test_heat.gd
# Heat: harder levels unlocked by winning, one new rule each, every rule below kept.
extends SceneTree
const Heat = preload("res://run/heat.gd")
const Run = preload("res://run/run.gd")
const Difficulty = preload("res://run/difficulty.gd")
const GULLS := &"sunday_league"
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func go():
	Heat.path = "user://progress_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Heat.path))
	check(Heat.unlocked(GULLS) == 0, "A new player has no heat")
	check(Heat.won(0, Difficulty.Mode.BABY, GULLS) == -1 and Heat.unlocked(GULLS) == 0, "Winning in Baby Mode unlocks nothing")
	check(Heat.won(0, Difficulty.Mode.NORMAL, GULLS) == 1 and Heat.unlocked(GULLS) == 1, "Winning a run opens heat 1")
	check(Heat.won(0, Difficulty.Mode.NORMAL, GULLS) == -1 and Heat.unlocked(GULLS) == 1, "Winning below your highest heat opens nothing more")
	for k in range(1, Heat.TOP):
		Heat.won(k, Difficulty.Mode.HARDCORE, GULLS)
	check(Heat.unlocked(GULLS) == Heat.TOP and Heat.won(Heat.TOP, Difficulty.Mode.NORMAL, GULLS) == -1, "Heat stops at %d" % Heat.TOP)
	check(Heat.unlocked(&"tiki_taka") == 0 and Heat.won(0, 1, &"tiki_taka") == 1 and Heat.unlocked(GULLS) == Heat.TOP, "Every style has a heat of its own")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Heat.path))
	var old := ConfigFile.new()
	old.set_value("heat", "unlocked", 3)
	old.save(Heat.path)
	Heat.share_out([{"end": "champions", "style": "tiki_taka"}, {"end": "lost", "style": "bruisers"}], [GULLS, &"bruisers", &"tiki_taka"])
	check(Heat.unlocked(&"tiki_taka") == 3 and Heat.unlocked(&"bruisers") == 0, "The old shared heat goes to the style you won with")
	old.set_value("heat", "unlocked", Heat.TOP)
	old.save(Heat.path)
	Heat.share_out([], [GULLS, &"bruisers"])
	check(Heat.unlocked(GULLS) == Heat.TOP and Heat.unlocked(&"bruisers") == Heat.TOP, "...or to all of them when nobody knows which")
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	# Match 2: the warm-up in match 1 has no heat at all.
	var runs := [Run.new(3, squad), Run.new(3, squad, &"sunday_league", 1, 0, 1), Run.new(3, squad, &"sunday_league", 1, 0, Heat.TOP)]
	for r in runs:
		r.match_no = 2
		r.relics = []
	var cold: Array = runs[0].teams()
	var warm: Array = runs[1].teams()
	var hot: Array = runs[2].teams()
	var first = Run.new(3, squad, &"sunday_league", 1, 0, Heat.TOP)
	first.relics = []
	runs[0].match_no = 1
	check(first.teams()[1].rules == runs[0].teams()[1].rules, "The warm-up in match 1 has no heat")
	runs[0].match_no = 2
	check(warm[1].rules.get("tackle_stun", 1.0) > cold[1].rules.get("tackle_stun", 1.0) and warm[0].rules == cold[0].rules, "Heat 1 only makes their tackles harder")
	check(hot[1].rules.get("tackle_stun", 1.0) == warm[1].rules.get("tackle_stun", 1.0) and hot[1].rules.get("cpu_reflex", 1.0) > cold[1].rules.get("cpu_reflex", 1.0) and hot[0].rules.get("pace", 1.0) < cold[0].rules.get("pace", 1.0), "The top heat keeps every rule below it")
	var last := Heat.TOP
	check(Heat.part(0, "plan") < Heat.part(2, "plan") and Heat.part(2, "plan") < Heat.part(last, "plan") and Heat.part(last, "plan") == 1.0, "Their plans grow with the heat")
	check(Heat.part(0, "boss") < 1.0 and Heat.part(5, "boss") == 1.0, "The final holds back until heat 5")
	check(runs[0].lives_max() == 2 and runs[2].lives_max() == 1, "The top heat costs a life")
	check(Run.new(3, squad, &"sunday_league", 2, 0, last).lives_max() == 1, "But never the last one")
	# The Ready step: a heat row once one is won, and the run takes the heat.
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var highest: int = game.title.z_index + game.title.front.z_index
	for f in game.title.figures:
		highest = maxi(highest, game.title.z_index + f.z_index)
	check(game.history_screen.z_index > highest and game.controls_screen.z_index > highest, "Run History and Controls lie above the squad of the start screen")
	var s = game.setup
	s.open(game.look, 9)
	s.captain = &"gull"
	s.signed = [&"troll", &"inky", &"king"]
	s.keeper = &"bucket"
	s.step = 6
	check(s.rows() == 3, "The Ready step shows a heat row once a heat is won")
	s.row = 0
	s.handle("down")
	s.handle("down")
	s.handle("down")
	check(s.row == 2, "Down reaches the heat row and stops there")
	s.heat = 0
	s.handle("right")
	s.handle("right")
	check(s.heat == 2 and s.make_run().heat == 2, "Right turns the heat up, and the run plays at it")
	for k in 14:
		s.handle("right")
	check(s.heat == Heat.TOP, "Never past the highest unlocked heat")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Heat.path))
	check(s.rows() == 2 and s.make_run().heat == 0, "Without a won heat there is no heat row and no heat")
	s.heat = 0
	print("Failures: %d" % failed)
	quit(failed)
