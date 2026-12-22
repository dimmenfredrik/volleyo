# Run from the project directory with godot --headless -s tests/test_final.gd
# The final nobody tells you about: the boss of act 3, the gulls, Docker. And the three newest specials.
extends SceneTree
const Run = preload("res://run/run.gd")
const Match = preload("res://match.gd")
const Loadout = preload("res://run/loadout.gd")
const Save = preload("res://run/save.gd")
const SQUAD := [&"gull", &"troll", &"inky", &"king", &"bucket"]
const DT := 1.0 / 60
var failed := 0

func check(ok: bool, what: String):
	print("PASS  " if ok else "FAIL  ", what)
	failed += 0 if ok else 1

func _initialize():
	go.call_deferred()

func alone(id: StringName):
	var m = Match.new()
	m.load_teams(Loadout.build([id, &"troll", &"inky", &"king", &"bucket"]), Loadout.build([&"skull", &"hound", &"moth", &"chilli", &"yeti"]))
	m.reset(0)
	for i in 10:
		m.p[i] = Vector2(-18 + i * 4, 30 if i < 5 else -30)
		m.v[i] = Vector2.ZERO
	m.owner = -1
	m.ball = Vector2(0, 25)
	return m

func go():
	specials()
	rules()
	await scene()
	print("Failures: %d" % failed)
	quit(failed)

func specials():
	var m = alone(&"docker")
	m.p[0] = Vector2.ZERO
	m.p[5] = Vector2(5, 0)
	m.p[1] = Vector2(5.8, .5)
	m.claim(5)
	m.activate(0)
	var at: Vector2 = m.yard.falling[0][0]
	m.unload(.5)
	check(m.stun[5] == 0 and m.yard.falling.size() == 1, "Docker: a crate is on its way, and you have time to see it")
	m.unload(.3)
	check(m.stun[5] > .5 and m.owner != 5 and m.stun[1] == 0 and m.yard.crates.size() == 1, "...it lands on the opponent, who loses the ball. Teammates stay up")
	m.owner = -1
	m.ball = at + Vector2(-1.6, 0)
	m.bv = Vector2(14, 0)
	m.unload(DT)
	m.ball = at + Vector2(-1.0, 0)
	m.unload(DT)
	check(m.bv.x < 0, "...then it lies there, and the ball bounces off it")
	for k in int(m.CRATE_TIME / DT) + 2:
		m.unload(DT)
	check(m.yard.crates.is_empty(), "...for a few seconds")
	m = alone(&"docker")
	m.p[0] = Vector2(0, -30)
	m.facing[0] = Vector2.UP
	m.activate(0)
	check(m.yard.falling[0][0].y >= 7 - m.Pitch.L, "No crate in front of a goal")

	m = alone(&"blorg")
	m.p[0] = Vector2.ZERO
	m.facing[0] = Vector2.UP
	m.claim(0)
	m.activate(0)
	check(m.owner == 0 and is_equal_approx(m.p[0].y, -7) and m.ball.distance_to(m.p[0]) < 2, "Blorg warps seven metres on, and the ball comes along")
	m = alone(&"blorg")
	m.p[0] = Vector2(0, 4)
	m.p[5] = Vector2.ZERO
	m.facing[5] = Vector2(0, -1)
	m.claim(5)
	m.activate(0)
	check(m.p[0].y < -1, "...or in the way of whoever has it")
	m = alone(&"blorg")
	m.p[0] = Vector2(20, -34)
	m.facing[0] = Vector2(1, -1).normalized()
	m.claim(0)
	m.activate(0)
	check(absf(m.p[0].x) < m.Pitch.W and m.p[0].y > -m.Pitch.L, "...never off the pitch")

	m = alone(&"grim")
	m.p[0] = Vector2.ZERO
	m.p[5] = Vector2(1.8, 0)
	m.claim(0)
	m.shield = 0
	m.activate(0)
	for k in 20:
		m.step(DT, {"move": Vector2.UP, "steered": true})
	check(m.owner == 0 and m.stun[5] > 0 and m.p[0].length() < 1, "Grim is stone: he stands still, keeps the ball, and who bumps into him falls")
	var stopped := []
	for stone in [false, true]:
		m = alone(&"grim")
		m.p[0] = Vector2(1.2, 0)
		m.power[0] = 1.0 if stone else 0.0
		m.owner = -1
		m.last_touch = 5
		m.shooting = true
		m.free_time = .3
		m.ball = Vector2(0, -3)
		m.bv = Vector2(0, 30)
		m.height = .5
		m.vz = 0
		for k in 12:
			m.flight(DT)
		stopped.append(m.owner == 0)
	check(stopped == [false, true], "...and a shot stops at him %s" % [stopped])

func rules():
	var r := Run.new(4, SQUAD)
	r.match_no = Run.LENGTH - 1
	r.at = r.map().rows[-2][0]
	check(r.leader() in [&"blorg", &"grim"] and not r.boss() and Save.line(r).begins_with("Match 12 of 12"), "Act 3 ends with a boss of its own ground, and it looks like the last match")
	check(r.finish([0, 3]) == "life", "Losing to the boss of act 3 costs a life")
	r.skip()
	check(r.match_no == Run.LENGTH - 1 and r.match_pending(), "...and you play them again: they have to be beaten")
	check(r.finish([3, 0]) == "next" and r.lives() == r.lives_max(), "Beat them: not champions yet")
	r.take(r.offer()[0], &"gull")
	check(r.boss() and r.relic_due() and not r.window_due() and Run.tally(r.match_no) == "The final", "Then it is the final, with a boss relic first and no transfer window")
	check(r.finish([3, 0]) == "champions", "And that is the cup")

func scene():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.skip_title()
	game.set_physics_process(false)
	await process_frame
	game.select.visible = false
	var run := Run.new(3, SQUAD)
	run.match_no = Run.LENGTH - 1
	run.at = run.map().rows[-3][0]
	game.run = run
	var ms = game.map_screen
	ms.open(run, game.look)
	check(ms.act() == 2 and run.node(ms.top_node()).kind == &"boss" and not ms.on_sheet(run.map().rows[-1][0]), "The final is not on the map")
	ms.close()
	run.at = run.map().rows[-2][0]
	game.play_run()
	check(not game.stadium.quay and game.m.boss == null, "The boss of act 3 is met on the ground of the act")
	game.m.score = [3, 1]
	game.full_time()
	game.go_on()
	var v = game.invasion
	check(game.state == "show" and v.visible and not game.stadium.quay, "Win, and it looks like you are champions")
	check(not v.handle("ok"), "A press from the match does not skip it")
	v.set_process(false)
	while v.since < v.SWAP + .1:
		v._process(DT)
	check(game.stadium.quay and game.stadium.venue == &"" and game.m.boss != null and game.m.who[5].id == &"docker", "The gulls have been: it is their quay now")
	while v.since < v.READY + .1:
		v._process(DT)
	check(game.actors.all(func(a): return a.visible) and game.m.boss.crates.size() == v.CRATES.size(), "Docker and his crew have landed, crates and all")
	v.handle("ok")
	check(not v.visible and game.upgrade.visible and run.match_no == Run.LENGTH - 1, "Then the upgrade for the boss you beat")
	game.upgrade.close()
	run.take(run.offer()[0], &"gull")
	run.relic_at = run.match_no
	game.after_upgrade()
	check(game.intro.visible and not ms.visible and run.boss(), "And straight to the final, not to the map")
	game.intro.handle("ok")
	check(game.state == "count" and game.hud.away_name == "HARBOUR" and game.hud.visible, "The final kicks off")
	game.verdict = "next"
	run.match_no = Run.LENGTH - 1
	game.go_on()
	v.since = 1.5
	v.handle("ok")
	check(v.swapped and v.since == v.DOCKER, "In a hurry: one press jumps to Docker")
	game.line_up()
	check(not v.visible and game.m.boss == null and not game.stadium.quay, "Leaving puts the grass back")
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
