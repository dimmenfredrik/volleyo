# Run from the project directory with godot --headless -s tests/test_siege.gd
# An opponent alone in front of your keeper: the first save may bounce back to him, the next one
# the keeper holds, and nobody can stand in the way of his throw.
extends SceneTree
const Match = preload("res://match.gd")
const DT := 1.0 / 60
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

## The keeper stands at the ball with a hard shot from player 5 on its way, just off his body.
func shot(m) -> void:
	m.p[4] = Vector2(0, 32.8)
	m.p[5] = Vector2(0, 26)
	m.owner = -1
	m.last_touch = 5
	m.shooting = true
	m.thrown = false
	m.free_time = .3
	m.height = .3
	m.vz = 0
	m.ball = Vector2(.95, 32.0)
	m.bv = Vector2(0, 40)
	m.event = ""
	m.flight(DT)

func _initialize():
	var m = Match.new()
	m.reset(1)
	shot(m)
	check(m.event == "save" and m.owner == -1 and m.saves[0] == 1, "The first hard shot bounces off the keeper")
	shot(m)
	check(m.event == "save" and m.owner == 4 and m.saves[0] == 2, "The second one he holds")
	# An opponent right in front of him when he throws.
	m.p[5] = m.p[4] + Vector2(0, -1.6)
	m.p[2] = Vector2(-10, 14)
	m.launch(4, {"target": 2, "move": Vector2.UP}, false, false)
	var taken := false
	for k in 18:
		m.flight(DT)
		taken = taken or m.owner == 5
	check(not taken, "Nobody in front of the keeper takes his throw")
	m.saves = [2, 0]
	m.siege = [.1, 0.0]
	for k in 10:
		m.step(DT, {"move": Vector2.ZERO})
	check(m.saves[0] == 0, "After a quiet spell the next shot is a first shot again")
	m.saves = [3, 3]
	m.reset(0)
	check(m.saves == [0, 0], "A kick-off starts afresh")
	print("Failures: %d" % failed)
	quit(failed)
