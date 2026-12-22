# Run from the project directory with godot --headless -s tests/test_gear.gd
# Every boss dresses the team: clothes for all of them, only for them, and only in that match.
extends SceneTree
const Gear = preload("res://looks/gear.gd")
const Looks = preload("res://looks/looks.gd")
const Opponents = preload("res://run/opponents.gd")
const Roster = preload("res://characters/roster.gd")
const Run = preload("res://run/run.gd")
var failed := 0

func check(ok: bool, what: String):
	print("PASS  " if ok else "FAIL  ", what)
	failed += 0 if ok else 1

func _initialize():
	go.call_deferred()

func go():
	var teams: Array = Opponents.GROUNDS.values().map(func(g): return g.boss) + Opponents.BOSSES
	var bare := []
	var hues := {}
	for team in teams:
		check(Gear.SETS.has(team.leader), "%s has clothes of its own" % team.name)
		hues[Gear.of(team.leader).get("hue", -1)] = true
		for id in team.squad:
			var who: String = Roster.find(id).art
			var on := Gear.dress(Looks.CHOSEN, who, team.leader, Vector2.ZERO, Vector2.ZERO)
			if on.has("hat") == (id == team.leader):
				bare.append([team.name, id])
	check(bare.is_empty(), "Everyone but the boss wears the hat %s" % [bare])
	check(hues.size() == teams.size(), "No two of them in the same colour")
	check(Gear.SETS.values().all(func(s): return absf(s.hue - .6) > .15), "None of them near your blue")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.skip_title()
	game.set_physics_process(false)
	await process_frame
	game.select.visible = false
	var run := Run.new(3, [&"gull", &"hound", &"moth", &"troll", &"bucket"])
	game.run = run
	run.match_no = Run.ACT
	run.at = run.map().rows[7][0]
	game.play_run()
	var boss: StringName = run.leader()
	check(boss != &"" and range(5, 10).all(func(i): return game.actors[i].gang == boss), "The team of %s comes dressed" % boss)
	check(range(5).all(func(i): return game.actors[i].gang == &"" and game.actors[i].worn.is_empty()), "Yours does not")
	run.match_no = Run.ACT + 1
	run.at = run.map().rows[8][0]
	game.play_run()
	check(game.actors.all(func(a): return a.gang == &"" and a.worn.is_empty()), "And nobody in the match after")
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
	print("Failures: %d" % failed)
	quit(failed)
