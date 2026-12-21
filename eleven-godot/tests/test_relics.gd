# Run from the project directory with godot --headless -s tests/test_relics.gd
# Relics: a keepsake per character. The captain brings one; pick another after the derby.
extends SceneTree
const Run = preload("res://run/run.gd")
const Relics = preload("res://run/relics.gd")
const Roster = preload("res://characters/roster.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func speed(team: Dictionary, i: int) -> float:
	return team.who[i].speed

func go():
	var all_known := true
	var keepsakes := 0
	for id in Relics.TABLE:
		if Relics.TABLE[id].get("generic", false):
			continue # see tests/test_relic_hooks.gd
		keepsakes += 1
		all_known = all_known and Roster.find(id) != null and Relics.TABLE[id].has("name") and Relics.TABLE[id].has("pitch")
	check(all_known and keepsakes == 12, "Twelve keepsakes, one for each character you can draft")
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	var r = Run.new(4, squad)
	check(r.relics == [&"gull"], "The captain brings their own relic")
	var plain = Run.new(4, squad)
	plain.relics = []
	r.match_no = 2
	plain.match_no = 2
	var a: Array = r.teams()
	var b: Array = plain.teams()
	check(is_equal_approx(speed(a[0], 1), speed(b[0], 1) * 1.01), "Gull's Feather: everyone 1 % faster")
	var windy := Relics.mods([&"gull"], &"wind")
	var calm := Relics.mods([&"gull"], &"")
	check(windy.size() == 2 and calm.size() == 1, "In the wind the feather gives twice as much")
	var troll = Run.new(4, [&"troll", &"gull", &"inky", &"king", &"bucket"])
	troll.match_no = 2
	var t: Array = troll.teams()
	troll.relics = []
	var t0: Array = troll.teams()
	check(t[0].rules.get("tackle_stun", 1.0) > t0[0].rules.get("tackle_stun", 1.0) and t[1].rules == t0[1].rules, "Mossy Boulder makes your tackles count, and only yours")
	var spy := Relics.rules([&"platypus"])
	check(spy[1].get("cpu_aim", 1.0) < 1.0 and spy[0].is_empty(), "Spy Shades work on them, not you")
	r.match_no = Run.BREAK + 1
	check(r.relic_due() and r.window_due(), "After the derby a relic comes before the winter window")
	var offer: Array = r.relic_offer()
	var fine := offer.size() == 3
	for c in offer:
		fine = fine and c.kind == "relic" and not c.relic in r.relics
	check(fine, "Three relics you do not have yet")
	check(offer == Run.new(4, squad).relic_offer(), "The same three for the same seed")
	r.take_relic(offer[0].relic)
	check(not r.relic_due() and r.relics.size() == 2 and r.window_due(), "Take one, then the window opens")
	# The screen, as main.gd opens it
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	var run = Run.new(9, squad)
	run.match_no = Run.BREAK + 1
	game.run = run
	game.after_upgrade()
	var u = game.upgrade
	check(u.visible and u.relic and u.cards.size() == 3, "After the derby the relic screen opens")
	u.handle("right")
	var want: StringName = u.card().relic
	u.handle("ok")
	check(want in run.relics and run.relic_done, "Right and A take the relic")
	check(u.visible and u.window and not u.relic, "Then the winter window")
	print("Failures: %d" % failed)
	quit(failed)
