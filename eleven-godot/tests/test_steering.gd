# Run from the project directory with godot --headless -s tests/test_steering.gd
# What you steer with the ball: your own keeper, who a pass goes to, and the run you call for by holding Cross.
extends SceneTree
const Match = preload("res://match.gd")
const Pitch = preload("res://pitch.gd")
const DT := 1.0 / 60
var failed := 0

func check(ok: bool, what: String):
	print("PASS  " if ok else "FAIL  ", what)
	failed += 0 if ok else 1

func fresh(who: int):
	var m = Match.new()
	m.reset(0)
	m.step(DT, {"steered": true})
	m.claim(who)
	m.ball = m.p[who]
	return m

func tick(m, input := {}):
	input.steered = true
	m.step(DT, input)

func _init():
	keeper()
	aiming()
	runs()
	print("Failures: %d" % failed)
	quit(failed)

func keeper():
	var m = fresh(4)
	check(m.controlled == 4, "Your keeper has the ball: you steer him")
	for k in 40:
		tick(m, {"move": Vector2.UP})
	m.p[5] = m.p[4] + Vector2(1, 0)
	tick(m, {"move": Vector2.UP})
	check(m.owner == 4 and not m.sweeping(4) and m.height > .5, "In his box it is in his hands, and nobody can take it")
	for i in range(5, 9):
		m.p[i] = Vector2(-20 + i, -30)
	var y0: float = m.p[4].y
	for k in 50:
		tick(m, {"move": Vector2.UP, "sprint": true})
	check(m.owner == 4 and m.sweeping(4) and m.height == 0.0 and m.p[4].y < y0 - 5, "Out of the box it is at his feet, and he dribbles on")
	m.shield = 0
	m.p[5] = m.ball + Vector2(.3, 0)
	tick(m, {"move": Vector2.UP})
	check(m.owner == 5 and m.controlled < 4, "Out there he can be robbed, and you get an outfielder back")
	for k in 60:
		m.owner = -1
		m.ball = Vector2(20, -30)
		tick(m)
	check(m.p[4].y > y0 - 4, "...while he runs home to his goal")
	m = fresh(4)
	for k in 20:
		tick(m, {"move": Vector2.LEFT})
	tick(m, {"move": Vector2.LEFT, "pass": true})
	check(m.owner == -1 and m.intended == 2 and m.controlled == 2, "He passes where you aim")
	m = fresh(4)
	tick(m, {"pass": true})
	check(m.owner == 4, "A press from before he caught it does nothing")
	for k in 60 * 5:
		tick(m)
		if m.owner != 4:
			break
	check(m.owner != 4, "Leave the stick alone and he throws it out himself")
	m = fresh(4)
	for k in 60 * 6 + 20:
		tick(m, {"move": Vector2(.2, 0) if k % 60 < 30 else Vector2(-.2, 0)})
	check(m.at_feet or m.owner != 4, "He can not hold it for ever: after six seconds it is at his feet")
	m = Match.new()
	m.reset(0)
	m.claim(4)
	check(m.controlled != 4, "Without a player at the controls the computer keeps him")

func aiming():
	var right := 0
	var asked := 0
	for k in 400:
		var m = fresh(0)
		seed(k)
		for i in 4:
			m.p[i] = Vector2(randf_range(-20, 20), randf_range(-30, 30))
		m.ball = m.p[0]
		var j := randi_range(1, 3)
		var way: Vector2 = m.p[0].direction_to(m.p[j])
		var alone := true
		for i in range(1, 4):
			alone = alone and (i == j or absf(way.angle_to(m.p[i] - m.p[0])) > .35)
		if not alone:
			continue
		asked += 1
		right += 1 if m.pass_target(0, way) == j else 0
	check(right == asked and asked > 100, "Aim at a teammate and the pass goes to that one, near or far (%d of %d)" % [right, asked])
	var m = fresh(0)
	tick(m, {"move": Vector2(1, .4)})
	check(m.aimed == 3, "The one you aim at is marked before you pass")

func runs():
	var m = fresh(0)
	m.shield = 9.0
	var hold := {"move": Vector2(.3, 0), "cross": true, "cross_hold": true}
	tick(m, hold.duplicate())
	var j: int = m.runner
	var from: Vector2 = m.p[j]
	check(j == 3 and m.owner == 0, "Hold Cross: you keep the ball and the one you aim at sets off")
	hold.cross = false
	for k in 40:
		tick(m, hold.duplicate())
	check(m.owner == 0 and m.p[j].distance_to(from) > 4 and m.p[j].y < from.y + 1, "He runs into space (%.1f m)" % m.p[j].distance_to(from))
	tick(m, {})
	check(m.owner == -1 and m.intended == j and m.controlled == j and m.vz > 0, "Let go: the cross goes to him")
	var spot: Vector2 = m.run_to
	for k in 100:
		tick(m)
		if m.owner >= 0:
			break
	check(m.owner == j and m.p[j].distance_to(spot) < 3.5, "...into his path, and he gets it (owner %d, %.1f m from the mark)" % [m.owner, m.p[j].distance_to(spot)])
	var got := 0
	var sent := 0
	for n in 80: # from all over, against opponents who defend
		seed(n)
		m = fresh(randi_range(0, 3))
		for i in range(5, 9):
			m.p[i] += Vector2(randf_range(-4, 4), randf_range(-6, 6))
		tick(m, {"cross": true, "cross_hold": true, "move": Vector2(randf_range(-1, 1), -.5)})
		for t in 35:
			m.shield = 1
			tick(m, {"cross_hold": true, "sprint": true, "move": Vector2(randf_range(-1, 1), -1)})
		tick(m)
		if m.run_on < 0:
			continue # robbed before the cross
		sent += 1
		for t in 110:
			tick(m)
			if m.owner >= 0:
				break
		got += 1 if m.owner >= 0 and m.owner < 4 else 0
	check(sent > 25 and got > sent * .7, "Most crosses into a run arrive (%d of %d)" % [got, sent])
	m = fresh(0)
	tick(m, {"cross": true, "cross_hold": true})
	for k in 4:
		tick(m, {"cross_hold": true})
	tick(m, {})
	check(m.owner == -1 and m.vz > 0 and m.run_on == -1, "A quick tap is a plain cross")
	m = fresh(0)
	tick(m, {"cross": true})
	check(m.owner == -1 and m.vz > 0, "A cross without the hold goes at once")
