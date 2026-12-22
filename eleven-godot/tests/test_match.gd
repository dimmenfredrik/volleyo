# Run from the project directory with godot --headless -s tests/test_match.gd
extends SceneTree
const Pitch = preload("res://pitch.gd")

const DT := 1.0 / 60
var failed := 0
var model
var m

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL  ", description)
	else:
		print("PASS  ", description)

func fresh(team: int = 0) -> void:
	m = model.new()
	m.reset(team)

func tick(actions := {}) -> void:
	var input := {
		"move": Vector2.ZERO, "sprint": false, "pass": false, "shoot": false,
		"release": false, "cross": false, "skill": false
	}
	input.merge(actions, true)
	m.event = ""
	m.step(DT, input)

func controls() -> void:
	fresh()
	check(m.p.size() == 10 and m.owner == m.controlled and m.owner == 0, "Gull kicks off in a 5v5")
	var start: Vector2 = m.p[0]
	for t in 15:
		tick({"move": Vector2.UP, "sprint": true})
	check(m.p[0].y < start.y - 0.5 and m.owner == 0, "Carry toward the far goal")
	tick({"skill": true, "move": Vector2.UP})
	var cooldown: float = m.cd[0]
	check(cooldown > 0 and m.power[0] > 0, "Dash starts and consumes skill")
	tick({"skill": true, "move": Vector2.UP})
	check(m.cd[0] < cooldown, "Cannot spam skill during cooldown")

	fresh()
	tick({"pass": true})
	check(m.event == "pass" and m.owner != 0, "Ground pass releases ball")
	for t in 90:
		if m.owner != -1:
			break
		tick()
	check(m.owner > 0 and m.owner < 4 and m.owner == m.controlled, "Receiver gets control")

	fresh()
	tick({"cross": true})
	for t in 5:
		tick()
	check(m.height > 0 and m.owner == -1, "Cross goes airborne")

	fresh()
	for t in 15:
		tick({"shoot": true})
	check(m.charge > 0 and m.owner == 0, "Hold to charge shot")
	tick({"release": true})
	check(m.owner == -1 and m.bv.y < 0 and m.event == "shoot", "Release to shoot upfield")

	fresh(1)
	var old: int = m.controlled
	tick({"pass": true})
	check(m.controlled != old and m.controlled in range(4), "Switch outfield player on defense")

func sprint() -> void:
	# The fastest CPU outfielder starts right behind Gull. Gull must get clear.
	fresh()
	m.p[0] = Vector2(0, 10)
	m.p[5] = Vector2(0, 12.5)
	for j in [6, 7, 8]:
		m.p[j] = Vector2(20, 30)
	m.ball = m.p[0]
	for t in 120:
		tick({"move": Vector2.UP, "sprint": true})
	check(m.owner == 0 and m.p[0].distance_to(m.p[5]) > 5.5, "Sprint pulls away from a chasing opponent")

func duels() -> void:
	fresh(1)
	m.p[0] = Vector2(0, 1)
	m.shield = 0
	tick({"move": Vector2.UP, "shoot": true})
	check(m.owner == 0 and m.stun[5] > 0, "Timed standing tackle wins possession")
	tick({"release": true})
	check(m.owner == 0, "Releasing a tackle does not shoot the recovered ball")

	fresh(1)
	m.p[0] = Vector2(0, 2)
	m.shield = 0
	tick({"move": Vector2.UP, "cross": true})
	check(m.owner == 0 and m.stun[5] > 0, "Slide tackle reaches farther than a standing tackle")

	fresh(1)
	m.p[2] = Vector2(0, 3.2)
	m.controlled = 2
	m.shield = 0
	tick({"skill": true})
	check(m.owner == 2 and m.cd[2] > 0, "Inky steals from outside slide range")

	fresh()
	m.owner = -1
	m.shooting = true
	m.ball = Vector2(Pitch.W - 0.01, 0)
	m.bv = Vector2(20, 0)
	m.p[1] = Vector2(Pitch.W - 1.6, 0)
	for t in 8:
		tick()
	check(m.owner == 1, "A teammate can play a rebound off the boards")

func edges() -> void:
	for team in 2:
		fresh()
		m.owner = -1
		m.ball = Vector2(3.5, 0.05 - Pitch.L if team == 0 else Pitch.L - 0.05)
		m.bv = Vector2(0, -25 if team == 0 else 25)
		tick()
		check(m.event == "goal" and m.score[team] == 1 and m.score[1-team] == 0, "Goal credited to team %d" % team)
		m.reset(1-team)
		check(m.score[team] == 1 and m.owner / 5 == 1-team, "Conceding team restarts without losing score")
	fresh()
	m.owner = -1
	m.ball = Vector2(Pitch.W - 0.05, 0)
	m.bv = Vector2(20, 0)
	tick()
	check(m.bv.x < 0 and m.score == [0, 0], "Ball rebounds off side wall")
	m.ball = Vector2(10, 0.05 - Pitch.L)
	m.bv = Vector2(0, -20)
	tick()
	check(m.bv.y > 0 and m.score == [0, 0], "Wide shot rebounds without scoring")

	fresh()
	m.owner = -1
	m.ball = Vector2(0, 0.05 - Pitch.L)
	m.height = 4.4
	m.bv = Vector2(0, -20)
	tick()
	check(m.bv.y > 0 and m.score == [0, 0], "Shots over the bar do not count")

	fresh()
	m.owner = -1
	m.shooting = true
	m.ball = Vector2(0, 3.7 - Pitch.L)
	m.bv = Vector2(0, -30)
	m.free_time = .4 # on its way for a while: he had time to spread himself
	tick()
	check(m.owner == 9 and m.event == "save", "Keeper catches a direct shot")
	for t in 100:
		tick()
		if m.owner != 9:
			break
	check(m.owner != 9, "Keeper releases the ball automatically")

func simulate() -> void:
	fresh()
	var events := {}
	var goals := [0, 0]
	var valid := true
	var possession := [0, 0, 0]
	var shot_ticks := 0
	for frame in 180 * 60:
		var actor: int = m.controlled
		var carry: bool = actor == m.owner
		var aim: Vector2 = Vector2(0, -Pitch.L) if carry else m.ball
		var moving: Vector2 = m.p[actor].direction_to(aim)
		var fire: bool = carry and (m.p[actor].y < 15 - Pitch.L or shot_ticks > 0)
		shot_ticks = shot_ticks + 1 if fire else 0
		tick({
			"move": moving, "sprint": true, "shoot": fire and shot_ticks < 22,
			"release": shot_ticks == 22, "skill": frame % 210 == 0,
			"pass": frame % 150 == 0 and not fire
		})
		if m.event != "":
			events[m.event] = events.get(m.event, 0) + 1
		if m.event == "goal":
			var scorer := 1 if m.ball.y > 0 else 0
			goals[scorer] += 1
			m.reset(1 - scorer)
		possession[2 if m.owner < 0 else m.owner / 5] += 1
		if not m.ball.is_finite() or not is_finite(m.height) or m.owner < -1 or m.owner >= 10 or m.controlled not in range(4):
			valid = false
			break
		for point in m.p:
			if not point.is_finite() or abs(point.x) > Pitch.W + 1 or abs(point.y) > Pitch.L + 3:
				valid = false
	print("180 simulated seconds • score ", m.score, " • events ", events, " • possession frames [user, CPU, loose] ", possession)
	check(m.score == goals, "Every goal counted exactly once")
	check(valid, "Movement, height and control remain valid")
	check(possession[0] > 60 and possession[1] > 60 and events.has("shoot"), "Both sides play and produce shooting chances")

func _initialize() -> void:
	seed(1234)
	model = load("res://match.gd")
	if not model or not model.can_instantiate():
		quit(1)
		return
	controls()
	sprint()
	edges()
	duels()
	simulate()
	print("Failures: ", failed)
	quit(1 if failed else 0)
