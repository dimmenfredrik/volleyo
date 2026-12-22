# Run from the project directory with godot --headless -s tests/test_wreck.gd
# The boards and corner flags that break (stadium.gd), and that a new match mends them.
extends SceneTree
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func go():
	var s = load("res://stadium.gd").new()
	root.add_child(s)
	await process_frame
	for look in 3:
		s.set_look(look)
		var b: Dictionary = s.boards[look]
		check(b.walls.size() * 6 == b.whole.size() and s.corners[look].size() == 4, "Look %d: every board and all four flags can break" % look)
		var at := Vector2(10, -35)
		check(s.ram(at, Vector2(0, -15), .5) == "" and s.ram(at, Vector2(0, -50), 3.0) == "", "A soft ball does nothing, and a high one flies over")
		check(s.ram(at, Vector2(0, -28), .5) == "crack" and b.now != b.whole, "A hard ball knocks a board askew")
		check(s.ram(at, Vector2(0, -28), .5) == "break" and s.bits.size() == 2, "The next one breaks it in two")
		check(s.ram(at, Vector2(0, -50), .5) == "", "There is nothing left to break there")
		check(s.ram(Vector2(-23, 0), Vector2(-45, 0), .5) == "break", "A very hard ball breaks one at once")
		check(not s.knock_flag(Vector2(0, 0), Vector2(20, 0)) and s.knock_flag(Vector2(23, -34.5), Vector2(20, 0)) and not s.knock_flag(Vector2(23, -34.5), Vector2(20, 0)), "A corner flag goes over once")
		for k in 240:
			s._tumble(1 / 60.0)
		check(s.bits.all(func(q): return q[3]) and s.corners[look].all(func(c): return c.v == Vector3.ZERO), "Everything comes to rest")
		s.mend()
		check(b.now == b.whole and s.bits.is_empty() and s.corners[look].all(func(c): return not c.loose), "A new match mends it all")
	var m = load("res://match.gd").new()
	m.reset(0)
	m.owner = -1
	m.ball = Vector2(22.9, 0)
	m.bv = Vector2(30, 0)
	m.step(1 / 60.0, {"move": Vector2.ZERO})
	check(m.walls.size() == 1 and m.walls[0][1].x > 25, "The match says where the ball hit, and how hard")
	m.step(1 / 60.0, {"move": Vector2.ZERO})
	check(m.walls.is_empty(), "...only once")
	print("Failures: %d" % failed)
	quit(failed)
