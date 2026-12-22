# Run from the project directory with godot --headless -s tests/test_club.gd
# Winning a season: the cup, then one of the leaders you beat joins your club for good.
extends SceneTree
const Run = preload("res://run/run.gd")
const Club = preload("res://run/club.gd")
const Heat = preload("res://run/heat.gd")
const History = preload("res://run/history.gd")
const Roster = preload("res://characters/roster.gd")
const Draft = preload("res://run/draft.gd")
const Select = preload("res://select.gd")
const Match = preload("res://match.gd")
const Loadout = preload("res://run/loadout.gd")
const Relics = preload("res://run/relics.gd")
const SQUAD := [&"gull", &"troll", &"inky", &"king", &"bucket"]
var failed := 0

func check(ok: bool, what: String):
	print("PASS  " if ok else "FAIL  ", what)
	failed += 0 if ok else 1

func _initialize():
	go.call_deferred()

func go():
	# files of its own: what the player has won is never touched
	Heat.path = "user://club_test.cfg"
	History.path = "user://club_test.json"
	for f in [Heat.path, History.path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Roster.signed = []
	var fine := true
	for sd in 40:
		var list: Array = Club.beaten(Run.new(sd, SQUAD)).map(func(b): return b[0])
		fine = fine and list.size() == 5 and list[4] == &"docker" and [list[2], list[3]] in [[&"bandit", &"grim"], [&"zorb", &"blorg"]]
		fine = fine and list.all(func(id): return Select.MORE.has(id))
	check(fine, "Every season has five leaders to sign from: three bosses, the local of act 3 and Docker")
	check(Club.cups() == 0 and Club.lift() == 1 and Club.lift() == 2 and Club.cups() == 2, "Cups are counted and kept")
	var before: int = Draft.outfield().size()
	Club.sign_up(&"bandit")
	Club.sign_up(&"spike")
	Club.sign_up(&"spike")
	Roster.signed = []
	Club.load_members()
	check(Roster.signed == [&"bandit", &"spike"] and Draft.outfield().size() == before + 1 and &"spike" in Draft.keepers(), "The ones you signed are still there next time, in the draft")
	check(Heat.unlocked(&"bruisers") == 0, "The heat in the same file is left alone")
	Heat.won(0, 1, &"bruisers")
	check(Heat.unlocked(&"bruisers") == 1 and Club.cups() == 2, "...and the other way round")
	var met := false
	for sd in 30:
		for r in 3:
			met = met or &"bandit" in Draft.offer(sd, 0, r, [&"gull"])
	check(met, "Bandit turns up among the signings")
	var run = Run.new(5, [&"bandit", &"troll", &"inky", &"king", &"spike"])
	check(run.relics.size() == 1 and Relics.rarity(run.relics[0]) == &"common", "Lead with one from the club and you still bring a relic")
	var all := true
	for id in Roster.BOSSES: # everyone can play for you, a whole while
		var keeper: bool = Roster.find(id).is_keeper()
		var m = Match.new()
		m.load_teams(Loadout.build([&"gull", &"troll", &"inky", &"king", id] if keeper else [id, &"troll", &"inky", &"king", &"bucket"]), Loadout.build(SQUAD))
		m.reset(0)
		for k in 60 * 20:
			m.step(1.0 / 60, {"steered": true, "move": Vector2(sin(k * .02), -1), "skill": k % 80 == 0, "shoot": k % 200 < 20, "release": k % 200 == 20})
			if m.event == "goal":
				m.reset(0)
			all = all and m.ball.is_finite()
	check(all, "Every one of them can play for your team")

	# the screens
	Roster.signed = []
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.skip_title()
	game.set_physics_process(false)
	await process_frame
	var v = game.victory
	v.set_process(false)
	run = Run.new(3, SQUAD)
	for k in Run.LENGTH:
		run.results.append([3, 1])
	game.run = run
	game.verdict = "champions"
	game.go_on()
	check(v.visible and game.menu() == v and v.stage == "cup" and v.crew.size() == 5, "The final won: the cup, with your own five")
	check(not v.handle("ok"), "A press from the match does not skip it")
	v._process(1.0)
	v.handle("ok")
	check(v.stage == "sign" and v.cards.size() == 5, "Then five to pick from")
	v._process(1.0)
	v.handle("right")
	var who: StringName = v.cards[1][0]
	v.handle("ok")
	check(v.stage == "joined" and Roster.signed == [who] and Draft.outfield().size() + Draft.keepers().size() == 13, "The one you pick joins the club")
	v._process(1.0)
	v.handle("ok")
	check(not v.visible and game.title.visible, "And back to the start screen")
	Roster.signed.assign(Roster.BOSSES.keys())
	v.open(run, game.look, 9)
	v._process(1.0)
	v.handle("ok")
	check(not v.visible, "With everyone signed there is only the cup")
	game.setup.open(game.look, 3)
	game.setup.handle("ok")
	var rects: Array = game.setup.card_rects()
	check(rects.size() == 18 and rects.all(func(r): return r.position.x >= 20 and r.end.x <= 1262 and r.end.y <= 652), "All eighteen captains fit on the screen")
	Roster.signed = []
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
	for f in [Heat.path, History.path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("Failures: %d" % failed)
	quit(failed)
