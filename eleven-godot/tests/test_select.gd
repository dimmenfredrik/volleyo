# Run from the project directory with godot --headless -s tests/test_select.gd
extends SceneTree

const SAVE := "user://test_select.cfg"
const Match = preload("res://match.gd")
const DT := 1.0/60
var failed := 0
var Select

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func key(code: Key, game) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		game._physics_process(.016)
		await process_frame

func start_game():
	var game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	game.set_physics_process(false)
	game.select.set_process(false)
	return game

func drop(game) -> void:
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
	InputMap.load_from_project_settings()

# An empty pitch with one player in the middle and the ball far off.
func alone(i: int):
	var m = Match.new()
	m.reset(0)
	for j in 10:
		m.p[j] = Vector2(-20+j*.1, 28 if j < 5 else -28)
	m.p[i] = Vector2.ZERO
	m.owner = -1
	m.ball = Vector2(20, 0)
	m.controlled = i if i < 4 else 0
	return m

func rival(i: int, gap: float):
	var m = alone(i)
	var foe := 7 if i < 5 else 3
	m.p[foe] = Vector2(gap, 0)
	m.claim(foe)
	m.controlled = i if i < 4 else 0
	m.activate(i)
	return m.stun[foe] > 0

func facts() -> void:
	var cast: Array = Select.CAST
	var good := true
	for i in 10:
		var who: Dictionary = cast[i]
		var peak: float = who.peak
		if i % 5 == 4:
			for over in [false, true]:
				var m = alone(i)
				m.ball = Vector2(.1, 0)
				m.height = peak+(.1 if over else -.05)
				m.last_touch = 0
				m.free_time = 1
				m.flight(0)
				good = good and (m.owner == i) != over
		elif who.stat == "REACH":
			good = good and rival(i, peak-.05) and not rival(i, peak+.05)
		else:
			var m = alone(i)
			var top := 0.0
			m.activate(i)
			while m.power[i] > 0:
				m.step(DT, {"move": Vector2.ZERO})
				top = maxf(top, m.v[i].length())
			good = good and absf(top-peak) < .01
		if not good:
			check(false, "The numbers of figure %d are true in the match" % i)
			return
	check(true, "Every number on the cards is true in the match model")
	good = true
	for i in 4:
		var m = alone(i)
		for t in 40:
			m.step(DT, {"move": Vector2.UP})
		good = good and is_equal_approx(m.v[i].length(), Match.SPEED[i])
	check(good, "SPEED is the running speed")

func starters() -> void:
	var good := true
	for s in 4:
		var m = Match.new()
		m.starter = s
		m.reset(0)
		good = good and m.owner == s and m.controlled == s and m.p[s] == Vector2(0, 1)
		for i in 10:
			for j in i:
				good = good and m.p[i].distance_to(m.p[j]) > 2.5
		m.reset(1)
		good = good and m.owner == 5 and m.controlled == s and m.p[s] == Vector2(0, 6)
	check(good, "Any of the four outfielders can lead, kick off and be controlled")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	Select = load("res://select.gd")
	facts()
	starters()
	DirAccess.remove_absolute(SAVE)
	var game = start_game()
	var s = game.select
	check(s.visible and s.pick == 0 and s.look == 0, "Opens with Gull and the first look")
	var jokes := {}
	for i in 10:
		jokes[s.CAST[i].joke] = true
	check(s.CAST.size() == 10 and jokes.size() == 10, "Ten figures, ten jokes")

	var seen := {}
	for i in 10:
		check_quiet(s.handle("right"))
		seen[s.pick] = true
		for t in 20:
			s.step(DT)
	check(seen.size() == 10 and s.pick == 0, "Right walks through the whole cast and round")
	s.handle("left")
	check(s.pick == 9, "Left wraps around")
	s.handle("up")
	check(s.pick == 4, "Up and down change row")
	check(s.figures[4].feeling == "present" and s.figures[9].feeling == "" and s.portrait.kind == 4, "Only the chosen one presents, and fills the card")
	for t in 90:
		s.step(DT)
	check(s.grow[4] > 1.15 and s.grow[3] < 1.02 and s.at[4].y > s.spots[4].y+25, "The chosen one steps forward and grows")

	var done := [0]
	s.done.connect(func(): done[0] += 1)
	for i in [4, 5, 6, 7, 8, 9]:
		s.choose(i)
		check_quiet(not s.handle("ok"))
	check(done[0] == 0 and game.state == "ready" and s.refuse > 0, "Keeper and away figures cannot be picked")
	check(not s.handle("back") and not s.handle("nonsense"), "Unknown actions are left alone")

	s.choose(0)
	await key(KEY_E, game)
	check(s.look == 1 and game.look == 1 and s.figures[7].look == 1 and s.portrait.look == 1 and game.actors[0].look == 1, "E shows the next look on every figure")
	await key(KEY_Q, game)
	await key(KEY_Q, game)
	check(game.look == 2, "Q goes back and wraps")
	await key(KEY_D, game)
	check(s.pick == 1, "D browses")
	s.click(s.at[2]-Vector2(0, 150))
	check(s.pick == 2, "A click picks a figure")
	s.click(s.SWITCH+Vector2(400, 30))
	check(game.look == 0, "A click turns the look switch")
	await key(KEY_Q, game)

	await key(KEY_ENTER, game)
	check(game.state == "play" and game.m.owner == 2 and game.m.controlled == 2, "Enter starts the match with the chosen player on the ball")
	check(not s.handle("right") and s.pick == 2, "The closing screen takes no input")
	for t in 40:
		s.step(DT)
	check(not s.visible, "The screen slides away")
	await key(KEY_V, game)
	check(game.look == 0 and game.state == "play", "V changes the look during play")
	await key(KEY_E, game)
	check(game.look == 0, "E does nothing during play")
	await key(KEY_V, game)
	await drop(game)

	game = start_game()
	check(game.look == 1 and game.select.look == 1 and game.hud.look == 1, "The look is remembered at the next start")
	await drop(game)
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string("[look]\n\nid=\"gone\"\n")
	file.close()
	game = start_game()
	check(game.look == 0, "An unknown saved look falls back to the first")
	await drop(game)
	DirAccess.remove_absolute(SAVE)
	await create_timer(.25).timeout
	print("Failures: ", failed)
	quit(1 if failed else 0)

func check_quiet(ok: bool) -> void:
	if not ok:
		check(false, "handle() gave the wrong answer")
