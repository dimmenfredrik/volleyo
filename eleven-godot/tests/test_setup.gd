# Run from the project directory with godot --headless -s tests/test_setup.gd
# The run setup: style, captain, three signings, keeper, and the match plays that squad.
extends SceneTree
const Roster = preload("res://characters/roster.gd")
const Draft = preload("res://run/draft.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL  ", description)
	else:
		print("PASS  ", description)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.skip_title()
	await process_frame
	var s = game.setup
	check(not s.visible and game.select.visible, "The game still opens on the line-up")
	game.open_run()
	s.open(game.look, 42)
	check(s.visible and not game.select.visible and s.step == 0 and s.cards.size() == 4, "New run opens on four styles")
	s.handle("back")
	check(not s.visible and game.title.visible, "Back from the first step returns to the start screen")
	game.open_run()
	s.open(game.look, 42)
	s.handle("right")
	s.handle("ok")
	check(s.style == &"bruisers" and s.step == 1 and s.cards.size() == 10, "A style is picked, then all ten outfielders can lead")
	s.handle("right")
	check(s.handle("down") and s.pick == 6 and s.method == 0, "Down goes to the row below, it does not change how you choose")
	check(not s.handle("down") and s.pick == 6 and s.step == 1, "...and stops at the bottom")
	s.handle("up")
	check(s.pick == 1 and not s.tabs, "Up goes back to the row above")
	s.handle("up")
	check(s.tabs and s.method == 0, "Up from the top row: the three ways to choose")
	s.handle("ok")
	check(s.step == 1 and not s.tabs and s.captain == &"", "A up there goes down to the cards, it picks nobody")
	s.handle("up")
	s.handle("right")
	check(s.method == 1 and s.cards == Draft.scout(42, 0), "Scout's Choice shows its three")
	s.click(s.method_rect(2).get_center())
	check(s.method == 2, "The mouse can press them too")
	s.handle("down")
	s.handle("ok")
	check(s.revealed and s.step == 1, "Feeling Lucky first turns the card over")
	var lucky = s.cards[0]
	s.handle("ok")
	check(s.captain == lucky and s.rerolls == 0 and s.step == 2, "...then leads with it, without a reroll")
	s.handle("back")
	s.handle("up")
	s.handle("left")
	s.handle("ok")
	s.handle("ok")
	check(s.method == 1 and s.rerolls == 1 and s.step == 2, "Scout's Choice gives one reroll")
	var before: Array = s.cards.duplicate()
	check(s.handle("reroll") and s.cards != before and s.rerolls == 0, "A reroll deals other cards")
	check(not s.handle("reroll"), "...once")
	var good := true
	for n in 3:
		var pick = s.cards[s.cards.size() - 1]
		good = good and not pick in s.signed and pick != s.captain
		s.handle("ok") if n == 0 else s.handle("left")
		if n > 0:
			s.handle("ok")
	check(good and s.signed.size() == 3 and s.step == 5, "Three signings, never the captain twice")
	s.handle("back")
	check(s.signed.size() == 2 and s.step == 4, "Back takes the last signing away")
	s.handle("ok")
	s.handle("ok")
	check(s.step == 6 and Roster.find(s.keeper).is_keeper(), "A keeper is picked")
	var squad: Array = s.squad()
	s.handle("ok")
	check(game.map_screen.visible and not s.visible, "Alone, the run opens on the season map")
	game.map_screen.handle("ok") # the first floor is always a match
	game.map_screen.settle()
	await process_frame
	var ids := []
	for i in 5:
		ids.append(game.m.who[i].id)
	check(game.running and game.state == "count" and ids == squad and game.m.owner == 0, "Kick off with the drafted squad, the captain on the ball")
	check(game.m.rules[0].tackle_stun == preload("res://run/philosophies.gd").rules(&"bruisers").tackle_stun and game.m.rules[1] == s.teams()[1].rules, "Both teams play their style")
	check(s.opponent.pool == "easy" and game.m.rules[1].cpu_aim < 1.0, "The first match of a run is against a warm-up team")
	var dressed := true
	for i in 10:
		var c = game.m.who[i]
		var team := int(i / 5.0)
		dressed = dressed and game.actors[i].kind == preload("res://looks/looks.gd").NAMES.find(c.art) and game.actors[i].material == preload("res://run/tint.gd").material(team)
	check(dressed, "Every figure looks like its character and wears its team colour")
	for f in 120:
		await physics_frame
	game.state = "over"
	game.line_up()
	var back := true
	for i in 10:
		back = back and game.m.who[i].id == Roster.DEFAULT_LINEUP[i] and game.actors[i].material == preload("res://run/tint.gd").material(int(i / 5.0))
	check(back and not game.running and game.m.rules[0].tackle_stun == .32, "The line-up brings the classic teams back")
	game.queue_free()
	await process_frame
	if failed == 0:
		print("ALL PASSED")
	quit(failed)
