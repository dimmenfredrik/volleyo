# Run from the project directory with godot --headless -s tests/test_history.gd
# Run history: finished runs are kept, newest first, and the screen shows them.
extends SceneTree
const History = preload("res://run/history.gd")
const Run = preload("res://run/run.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func a_run(seed: int, wins: int, lost: bool):
	var r = Run.new(seed, [&"gull", &"troll", &"inky", &"king", &"bucket"], &"bruisers", 1, 0, 2)
	for k in wins:
		r.finish([3, 1])
		r.match_no += 1
	if lost:
		r.finish([1, 3])
	r.add(&"gull", &"speed", &"rare")
	return r

func go():
	History.path = "user://history_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(History.path))
	check(History.empty() and History.all().is_empty(), "No history before the first run")
	History.record(a_run(11, 2, true), "lost")
	History.record(a_run(22, 6, false), "champions")
	var all := History.all()
	check(all.size() == 2 and all[0].seed == 22 and all[1].seed == 11, "Runs are kept, newest first")
	var won: Dictionary = all[0]
	check(won.end == "champions" and won.results.size() == 6 and won.foes.size() == 6 and won.heat == 2 and won.style == "bruisers", "A line keeps the end, every result, who it was against, the style and the heat")
	check(all[1].squad == ["gull", "troll", "inky", "king", "bucket"] and all[1].results.size() == 3, "And the squad, and where it ended")
	check(History.upgrade_text(won.upgrades[0]).begins_with("Gull +"), "The biggest upgrade reads like \"%s\"" % History.upgrade_text(won.upgrades[0]))
	for k in History.KEEP + 5:
		History.record(a_run(100 + k, 1, true), "lost")
	check(History.all().size() == History.KEEP, "Only the last %d runs are kept" % History.KEEP)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var h = game.history_screen
	h.open(game.look)
	check(h.visible and h.runs.size() == History.KEEP and h.pick == 0, "The screen opens on the newest run")
	for k in 12:
		h.handle("down")
	check(h.pick == 12 and h.top <= 12 and h.top + h.SHOWN > 12, "Down scrolls, and the chosen run stays in view")
	h.handle("up")
	check(h.pick == 11, "Up goes back")
	check(not game.saves(), "A test never writes to the real history")
	h.handle("back")
	check(not h.visible, "Back closes it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(History.path))
	print("Failures: %d" % failed)
	quit(failed)
