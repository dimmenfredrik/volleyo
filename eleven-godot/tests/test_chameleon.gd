# Run from the project directory with godot --headless -s tests/test_chameleon.gd
# Zazzo the chameleon and his tongue: aim it at the ball to take it, at a teammate to fly to them.
extends SceneTree

const Roster = preload("res://characters/roster.gd")
const Looks = preload("res://looks/looks.gd")
const DT := 1.0 / 60
const LINE := [&"gull", &"chameleon", &"inky", &"king", &"bucket", &"skull", &"hound", &"moth", &"chilli", &"yeti"]
var failed := 0
var m

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

## Zazzo (slot 1) at the centre spot looking up the pitch, everyone else far away.
func fresh() -> void:
	m = load("res://match.gd").new()
	m.line_up(LINE)
	m.reset(0)
	for i in 10:
		m.p[i] = Vector2(-18 + i * 4, 20 if i < 5 else -20)
		m.v[i] = Vector2.ZERO
	m.p[1] = Vector2.ZERO
	m.facing[1] = Vector2.UP
	m.owner = -1
	m.height = 0
	m.bv = Vector2.ZERO
	m.shield = 0

func data():
	var c = Roster.find(&"chameleon")
	check(c.display_name == "Zazzo" and c.special == &"tongue" and c.reach == 6.0 and not c.is_keeper(), "Zazzo is in the roster with the tongue")
	var missing := []
	for part in ["head", "blink", "yell", "hurt", "torso", "arm", "hand", "thigh", "foot", "back"]:
		if Looks.texture(Looks.CHOSEN, "chameleon", part) == null:
			missing.append(part)
	check(missing.is_empty(), "Every Oddballs drawing of Zazzo exists %s" % [missing])
	check(Looks.NAMES.find("chameleon") == 10, "The look knows him")
	var u := Looks.unit(Looks.CHOSEN, "chameleon")
	check(u > 0 and is_finite(u), "He gets a size")

func loose_ball():
	fresh()
	m.ball = Vector2(0.3, -5)
	m.activate(1)
	check(m.owner == 1 and m.cd[1] > 0 and m.licks.has(1), "A loose ball 5 m ahead is pulled in")
	fresh()
	m.ball = Vector2(2.5, -4)
	m.activate(1)
	check(m.owner == -1 and m.cd[1] > 0, "Aim beside the ball and it is wasted")
	fresh()
	m.ball = Vector2(0, -7)
	m.activate(1)
	check(m.owner == -1, "Too far: 7 m is out of reach")
	fresh()
	m.ball = Vector2(0, 4)
	m.activate(1)
	check(m.owner == -1, "Nothing behind him")
	fresh()
	m.ball = Vector2(0, -4)
	m.height = 3
	m.activate(1)
	check(m.owner == -1, "Not a ball high in the air")

func steal():
	fresh()
	m.p[6] = Vector2(.4, -4.5)
	m.claim(6)
	m.shield = 0
	m.activate(1)
	check(m.owner == 1 and m.stun[6] > 0, "Steals from an opponent in line and knocks them down")
	fresh()
	m.p[9] = Vector2(0, -4)
	m.claim(9)
	m.activate(1)
	check(m.owner == 9, "The keeper keeps it")
	fresh()
	m.p[6] = Vector2(0, -4)
	m.claim(6)
	m.facing[1] = Vector2.RIGHT
	m.activate(1)
	check(m.owner == 6, "Aiming the wrong way does nothing")

func zip():
	fresh()
	m.p[3] = Vector2(0, -5.5)
	m.ball = Vector2(-15, 10)
	m.activate(1)
	check(m.owner == -1 and m.zip[1] > 0 and m.zip_to[1] == 3, "A teammate in line: the tongue grabs them")
	var start: float = m.p[1].distance_to(m.p[3])
	var input := {"move": Vector2.ZERO, "sprint": false, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false}
	m.controlled = 0
	for t in 20:
		m.step(DT, input)
	check(m.p[1].distance_to(m.p[3]) < 2.0 and start > 5, "Zazzo flies across to them in a third of a second")
	check(m.zip[1] == 0, "And lands")
	check(m.licks.is_empty(), "The tongue is back in")
	fresh()
	m.p[3] = Vector2(0, -3)
	m.ball = Vector2(0.2, -5)
	m.activate(1)
	check(m.owner == 1 and m.zip[1] == 0, "Ball and teammate in line: the ball wins")

func cpu():
	fresh()
	m.controlled = 0
	m.p[6] = Vector2(0, -4.4)
	m.claim(6)
	m.held = 1.0
	m.cd[1] = 0
	var used := false
	var input := {"move": Vector2.ZERO, "sprint": false, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false}
	for t in 60:
		m.auto_switch = 99 # keep the player on Gull, so the computer runs Zazzo
		m.step(DT, input)
		used = used or m.cd[1] > 0
	check(used, "The computer uses the tongue when it presses")

func _initialize():
	data()
	loose_ball()
	steal()
	zip()
	cpu()
	print("Failures: %d" % failed)
	quit(failed)
