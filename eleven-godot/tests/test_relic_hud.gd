# Run from the project directory with godot --headless -s tests/test_relic_hud.gd
# Relic icons in a match: the row under the scoreboard and the small icons under your players.
extends SceneTree
const Run = preload("res://run/run.gd")
const Relics = preload("res://run/relics.gd")
const Roster = preload("res://characters/roster.gd")
const Hud = preload("res://hud.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

## Presses and lets go of Q during play.
func press_relic(game):
	game.state = "play"
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_Q
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		game._physics_process(.016)
		await process_frame

func go():
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	var who := Roster.lineup(squad)
	var all := [&"gull", &"bucket", &"inky", &"var_screen", &"orange", &"grandma_scarf"]

	# 1. The row: every relic for the whole team, none that only touch some players.
	check(Relics.row(all) == [&"gull", &"var_screen", &"orange", &"grandma_scarf"], "The row lists the team-wide relics, in the order you got them")
	check(Relics.row([]).is_empty(), "No relics, no row")

	# 2. Under the players: only the players a relic changes, only while it applies.
	var first := Relics.marks(all, who, &"", false)
	check(first.size() == 5 and first[4] == [&"bucket"], "Lucky Bucket sits under the keeper")
	check(first[2] == [&"inky"] and first[0].is_empty() and first[1].is_empty() and first[3].is_empty(), "Ink Pot only under the player with a reach special (Inky), nobody else has anything")
	var second := Relics.marks(all, who, &"", true)
	check(range(5).all(func(i): return &"orange" in second[i]) and not range(5).any(func(i): return &"orange" in first[i]), "Half-time Orange: under every player, but only after half-time")
	var wet := Relics.marks(all, who, &"rain", false)
	var snowy := Relics.marks(all, who, &"snow", false)
	var windy := Relics.marks(all, who, &"wind", false)
	check(range(5).all(func(i): return &"grandma_scarf" in wet[i] and &"grandma_scarf" in snowy[i]), "Grandma's Scarf under everyone in rain and snow")
	check(not range(5).any(func(i): return &"grandma_scarf" in windy[i] or &"grandma_scarf" in first[i]), "...and not in wind or clear skies")
	check(not range(5).any(func(i): return &"gull" in second[i] or &"var_screen" in second[i]), "Team-wide relics never sit under a player")

	# 3. A jump when a relic fires or turns up.
	check(Hud.pop(Hud.POP * .5) > 1.2 and Hud.pop(Hud.POP) == 1.0 and Hud.pop(5.0) == 1.0 and Hud.pop(-1.0) == 1.0, "An icon jumps for a moment, then rests")
	check(Hud.icon(&"no_such_relic") == null, "No drawing: the HUD draws a coin instead")

	# 4. In the game: a run match with relics.
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.skip_title()
	game.begin() # a quick match first
	game._physics_process(game.COUNT)
	game.update_view(.016)
	check(game.hud.relics.is_empty() and game.marks.all(func(a): return a.is_empty()), "Quick match: no relics anywhere")
	await process_frame
	var r = Run.new(4, squad, &"sunday_league", 1, 2) # timed, so it has a half-time
	r.match_no = 1
	r.relics = [&"bucket", &"var_screen", &"orange"]
	game.state = "ready"
	game.run = r
	game.play_run()
	game._physics_process(game.COUNT)
	game.update_view(.016)
	check(game.hud.relics == r.relics, "Run match: the HUD has the relics")
	check(game.marks[4] == [&"bucket"] and range(4).all(func(i): return game.marks[i].is_empty()), "First half: only the keeper has an icon")
	# VAR calls their goal off: its icon flashes.
	game.m.reset(0)
	game.m.owner = -1
	game.m.last_touch = 8
	game.m.ball = Vector2(0, game.Pitch.L - .1)
	game.m.bv = Vector2(0, 30)
	game.m.height = 0.0
	game.m.flight(1.0 / 60)
	game.update_view(.1)
	check(game.m.score == [0, 0] and game.hud.fired == &"var_screen" and game.hud.news != "", "VAR fires: the HUD knows which icon to flash")
	check(Hud.pop(game.hud.fire_age) > 1.0, "...and it is jumping right now")
	await process_frame # draws the row with a firing relic
	game.update_view(3.0)
	check(game.hud.fired == &"" and game.hud.news == "", "...and it stops after a while")
	# Half-time: the orange comes out under every player and jumps in.
	game.seconds = .01
	game._physics_process(.016)
	check(game.state == "half", "Half-time")
	game.begin()
	game.update_view(.016)
	check(range(5).all(func(i): return &"orange" in game.marks[i]) and game.marks[4] == [&"bucket", &"orange"], "Second half: an orange under every player, the bucket stays with the keeper")
	game.update_view(.1)
	check(game.hud.fired == &"orange" and Hud.pop(game.mark_age["0:orange"]) > 1.0, "The orange flashes in the row and jumps in under the players")
	game.update_view(1.0)
	check(Hud.pop(game.mark_age["0:orange"]) == 1.0, "...then rests")
	await process_frame
	game.line_up()
	game.update_view(.016)
	check(game.hud.relics.is_empty(), "Back to the line-up: no relics")

	check(game.hud.active == &"", "No active relic in a quick match")

	# 5. An active relic: the gold slot, the relic button, used once a match.
	r = Run.new(4, squad, &"sunday_league", 1, 0)
	r.match_no = 2
	r.relics = [&"gull", &"magic_sponge"]
	game.state = "ready"
	game.run = r
	game.play_run()
	game._physics_process(game.COUNT)
	game.update_view(.016)
	check(game.hud.active == &"magic_sponge" and game.hud.charged and game.hud.relic_key == "Q", "Run match: the sponge sits in its slot, ready, with Q")
	check(Relics.row(game.hud.relics).has(&"magic_sponge") and game.hud.relics.has(&"gull"), "The row still has the others")
	await process_frame # draws the ready slot
	game.m.stun[1] = 4.0
	game.m.stun[3] = 4.0
	game.update_view(.016)
	check(game.hud.down == 2, "The HUD counts two of yours down")
	await press_relic(game)
	check(game.m.stun[1] == 0.0 and game.m.stun[3] == 0.0, "Q: they are all up")
	game.update_view(.016)
	check(not game.hud.charged and game.hud.fired == &"magic_sponge", "Used: the slot goes grey, the icon flashes")
	await process_frame # draws the used slot
	game.m.stun[1] = 4.0
	await press_relic(game)
	check(game.m.stun[1] > 0, "Once a match: Q does nothing now")
	game.m.new_match()
	game.update_view(.016)
	check(game.hud.charged, "Ready again next match")
	r.solo = false
	game.update_view(.016)
	check(game.hud.active == &"" and not game.relic_button(), "Only in a solo run")
	r.solo = true
	game.line_up()

	game.queue_free()
	await process_frame
	print("Failures: %d" % failed)
	quit(failed)
