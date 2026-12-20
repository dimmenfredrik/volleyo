# Run from the project directory with godot --headless -s tests/test_agent_bill.gd
# Agent Bill the spy platypus and his decoy: drop a cardboard copy, press again to swap places.
extends SceneTree

const Roster = preload("res://characters/roster.gd")
const Looks = preload("res://looks/looks.gd")
const DT := 1.0 / 60
const LINE := [&"gull", &"platypus", &"inky", &"king", &"bucket", &"skull", &"hound", &"moth", &"chilli", &"yeti"]
var failed := 0
var m

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

## Bill (slot 1) at the centre spot with the ball, everyone else far away.
func fresh() -> void:
	m = load("res://match.gd").new()
	m.line_up(LINE)
	m.reset(0)
	for i in 10:
		m.p[i] = Vector2(-18 + i * 4, 20 if i < 5 else -20)
		m.v[i] = Vector2.ZERO
	m.p[1] = Vector2.ZERO
	m.facing[1] = Vector2.UP
	m.ball = Vector2(0, -.5)
	m.claim(1)
	m.shield = 0
	m.controlled = 1
	m.auto_switch = 99

func tick(actions := {}) -> void:
	var input := {"move": Vector2.ZERO, "sprint": false, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false}
	input.merge(actions, true)
	m.auto_switch = 99
	m.controlled = 1
	m.step(DT, input)

func data():
	var c = Roster.find(&"platypus")
	check(c.display_name == "Agent Bill" and c.special == &"decoy" and c.style == &"glider" and not c.is_keeper(), "Agent Bill is in the roster with the decoy, and he is a glider")
	var missing := []
	for part in ["head", "blink", "yell", "hurt", "torso", "arm", "hand", "thigh", "foot", "back"]:
		if Looks.texture(Looks.CHOSEN, "platypus", part) == null:
			missing.append(part)
	check(missing.is_empty(), "Every Oddballs drawing of Bill exists %s" % [missing])
	check(Looks.NAMES.find("platypus") == 11, "The look knows him")
	check(not (&"platypus" in Roster.DEFAULT_LINEUP), "He comes from the draft, not the default line-up")

func decoy():
	fresh()
	m.activate(1)
	check(m.decoys.has(1) and m.decoys[1][2] and m.cd[1] > 0, "Pressing drops a copy holding a fake ball")
	for t in 40:
		tick({"move": Vector2.RIGHT, "sprint": true})
	var copy: Vector2 = m.decoys[1][0]
	check(copy == Vector2.ZERO and m.p[1].x > 4, "The copy stays put while Bill runs off")
	var was: Vector2 = m.p[1]
	m.activate(1)
	check(m.p[1] == copy and not m.decoys.has(1) and m.event == "swap", "Pressing again swaps him onto the copy")
	check(m.owner == 1 and m.ball.distance_to(m.p[1]) < 1.0, "The ball comes with him")
	check(m.cd[1] > 0, "The swap does not reset the cooldown")
	fresh()
	m.activate(1)
	for t in int(m.DECOY_TIME / DT) + 2:
		tick()
	check(not m.decoys.has(1), "The copy folds after three seconds")

func fooled():
	fresh()
	m.activate(1)
	for t in 30:
		tick({"move": Vector2.RIGHT, "sprint": true})
	m.p[6] = Vector2(0, -8)
	check(m.seen_ball(6) == m.decoys[1][0], "A defender far away goes for the copy")
	m.p[6] = m.p[1] + Vector2(0, -2)
	check(m.seen_ball(6) == m.ball, "Close up he can tell it is cardboard")
	check(m.seen_ball(2) == m.ball, "Teammates are never fooled")
	fresh()
	m.activate(1)
	for t in 30:
		tick({"move": Vector2.RIGHT, "sprint": true})
	m.p[6] = m.decoys[1][0] + Vector2(0, -.5)
	tick({"move": Vector2.RIGHT})
	check(not m.decoys.has(1) and m.stun[6] > 0 and m.event == "pop", "Tackling the copy pops it and leaves the defender dazed")
	check(m.owner == 1, "...and Bill still has the real ball")
	fresh()
	m.owner = -1
	m.activate(1)
	check(m.decoys.has(1) and not m.decoys[1][2], "Without the ball the copy has no fake ball and fools nobody")

func cpu():
	# The computer chases the copy when it is fooled.
	fresh()
	m.activate(1)
	for t in 40:
		tick({"move": Vector2.RIGHT, "sprint": true})
	m.p[6] = Vector2(-1, -9)
	m.p[5] = Vector2(-30, -30)
	m.p[7] = Vector2(-30, -30)
	m.p[8] = Vector2(-30, -30)
	var start: float = m.p[6].distance_to(m.decoys[1][0])
	for t in 20:
		tick()
	check(m.p[6].distance_to(Vector2.ZERO) < start - 2, "A fooled defender runs at the cardboard")

func _initialize():
	data()
	decoy()
	fooled()
	cpu()
	print("Failures: %d" % failed)
	quit(failed)
