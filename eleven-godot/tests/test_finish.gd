# Run from the project directory with godot --headless -s tests/test_finish.gd
# First-time finishes: press shoot just before a pass or cross arrives, no charging.
extends SceneTree

const Pitch = preload("res://pitch.gd")
const DT := 1.0 / 60
var failed := 0
var m

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func idle() -> Dictionary:
	return {"move": Vector2.ZERO, "sprint": false, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false}

## Gull (0) crosses from the left wing to King (3) at the far post, the away keeper is out of place.
func fresh(lofted: bool) -> void:
	m = load("res://match.gd").new()
	m.reset(0)
	for i in 10:
		m.p[i] = Vector2(-20 + i * 4.5, 25 if i < 5 else 10)
		m.v[i] = Vector2.ZERO
	m.p[0] = Vector2(-14, -22)
	m.p[3] = Vector2(5, -28)
	m.p[9] = Vector2(-4, -33)
	m.claim(0)
	m.shield = 0
	m.controlled = 0
	m.facing[0] = Vector2.RIGHT
	m.ball = m.p[0] + Vector2.RIGHT * .95
	m.launch(0, {"move": Vector2.RIGHT, "target": 3}, false, lofted)
	m.controlled = 3
	m.auto_switch = 99

## Runs until the ball arrives, pressing shoot `early` seconds before it would. -1 never presses.
func play(early: float) -> String:
	var pressed := false
	var shot_seen := false
	for t in 120:
		var input := idle()
		var eta: float = m.dist_to_ball_time(3)
		if early >= 0 and not pressed and m.owner < 0 and eta <= early and m.can_strike(3):
			input.shoot = true
			pressed = true
		m.auto_switch = 99
		m.step(DT, input)
		if m.event == "shoot":
			shot_seen = true
			return m.finish
		if m.owner >= 0:
			return "owner %d" % m.owner
	return "nothing"

func _initialize():
	fresh(false)
	check(play(-1) == "owner 3", "Without a press the pass is controlled as before")
	fresh(true)
	var plain := play(-1)
	check(plain == "owner 3", "And a cross is chested down (%s)" % plain)
	fresh(false)
	var out := play(.16)
	check(out == "volley", "Shoot just before a ground pass: a first-time shot (%s)" % out)
	check(m.shooting and m.bv.length() > 30 and m.bv.y < 0, "It goes towards goal, hard, without charging")
	var clean_x: float = m.bv.normalized().x
	fresh(true)
	out = play(.16)
	check(out == "header", "Shoot under a cross: a header (%s)" % out)
	check(m.vz < 0 and m.bv.y < 0, "Headed down towards goal")
	fresh(false)
	play(.16)
	var good: float = m.bv.length()
	var goal_x: float = m.ball.x + m.bv.x / -m.bv.y * (m.ball.y + Pitch.L)
	fresh(false)
	play(.45)
	var early: float = m.bv.length()
	var early_x: float = m.ball.x + m.bv.x / -m.bv.y * (m.ball.y + Pitch.L)
	check(good > early, "A well timed strike is harder than an early one (%.1f > %.1f)" % [good, early])
	check(absf(goal_x - early_x) > 1.5, "And the early one goes off line (%.1f vs %.1f)" % [goal_x, early_x])
	check(goal_x > 0, "The clean one goes to the corner the keeper left open (%.1f)" % goal_x)
	fresh(false)
	m.p[3] = Vector2(5, 20) # far away from the ball
	m.controlled = 3
	var input := idle()
	input.shoot = true
	m.step(DT, input)
	check(m.strike[3] < 0, "Too far away: no strike is armed")
	# The computer finishes too.
	var goals := 0
	var tries := 0
	for k in 6:
		fresh(k % 2 == 0)
		m.controlled = 1 # the player is somewhere else, the computer runs King
		var done := false
		for t in 120:
			m.step(DT, idle())
			if m.event == "shoot" and m.last_touch == 3:
				tries += 1
				break
			if m.owner >= 0:
				break
	check(tries >= 4, "The computer shoots crosses first time near goal (%d of 6)" % tries)
	print("Failures: %d" % failed)
	quit(failed)
