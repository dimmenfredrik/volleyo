extends SceneTree
## Timing: the gold on the shot gauge, shots held too long, and tackles that are perfect, a poke
## or a miss. Only the player you control has it: the computer plays as before.
const Match = preload("res://match.gd")
const DT := 1.0 / 60
var failures := 0

func check(ok: bool, what: String):
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += 0 if ok else 1

func input(over := {}) -> Dictionary:
	var a := {"move": Vector2.ZERO, "sprint": false, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false}
	a.merge(over, true)
	return a

## Your striker with the ball 14 m out, everyone else far away.
func alone():
	var m = Match.new()
	m.reset(0)
	m.shield = 9.0
	for i in 10:
		if i != 0:
			m.p[i] = Vector2(20 if i % 2 else -20, 20 + i)
	m.p[0] = Vector2(0, 14 - Match.Pitch.L)
	m.ball = m.p[0]
	return m

## Holds shoot for this long, lets go, and follows the ball.
func shoot(hold: float, move := Vector2.ZERO) -> Dictionary:
	var m = alone()
	for k in roundi(hold / DT):
		m.p[0] = Vector2(0, 14 - Match.Pitch.L)
		m.v[0] = Vector2.ZERO
		m.ball = m.p[0]
		m.shield = 9.0
		m.step(DT, input({"shoot": true, "move": move}))
	m.step(DT, input({"release": true, "move": move}))
	var out := {"timing": m.timing, "power": m.bv.length(), "goal": false}
	for k in 90:
		m.p[9] = Vector2(20, -20) # nobody in goal
		m.step(DT, input())
		if m.event == "goal":
			out.goal = true
			break
		if not m.shooting: # off the boards: the rebound does not count
			break
	return out

## You (player 0) tackle an opponent this far straight ahead who has the ball.
func tackle(gap: float, slide := false):
	var m = Match.new()
	m.reset(0)
	for i in 10:
		if i not in [0, 6]:
			m.p[i] = Vector2(20 if i % 2 else -20, 25)
	m.p[0] = Vector2.ZERO
	m.p[6] = Vector2(0, -gap)
	m.facing[0] = Vector2.UP
	m.facing[6] = Vector2.UP # running away from you
	m.claim(6)
	m.controlled = 0
	m.ball = m.p[6] + Vector2(0, -.8)
	m.shield = 0
	m.timing = ""
	m.tackle(0, slide)
	return m

func _initialize():
	var soft := shoot(.3)
	var gold := shoot(.55)
	var late := shoot(.66)
	var bit := shoot(.82)
	var wild := shoot(1.4, Vector2.RIGHT)
	check(soft.timing == "" and soft.goal, "Let go early: a softer shot, still on target")
	check(gold.timing == "shot" and gold.goal and gold.power > soft.power * 1.15, "Let go in the gold: PERFECT, and harder (%.0f against %.0f m/s)" % [gold.power, soft.power])
	check(late.timing == "shot", "The gold lasts a moment after the gauge is full")
	check(bit.goal, "A touch too long still finds the net")
	check(wild.timing == "wild" and not wild.goal, "Far too long: it misses")
	var g: Vector2 = Match.gold()
	check(g.x > .3 and g.y < .8 and (g.y - g.x) * (Match.FILL + Match.GOLD_LATE + Match.WILD) > .2, "The gold is about a quarter of a second wide")

	var m = tackle(1.5)
	check(m.timing == "tackle" and m.owner == 0 and m.burst[0] > 0 and m.shield >= .45, "Close in, then tackle: PERFECT, away with the ball and a burst")
	m = tackle(2.2)
	check(m.timing == "" and m.owner == 0 and m.burst[0] <= 0, "A little further off: the ball is yours, no more")
	m = tackle(2.8)
	check(m.timing == "poke" and m.owner == -1 and m.trip[0] <= 0, "At full stretch: a toe on it, the ball is loose")
	m = tackle(4.5)
	check(m.timing == "early" and m.owner == 6 and m.trip[0] > .4, "Too early: a miss, and you are off balance")
	m.tackle_cd[0] = 0
	m.p[6] = m.p[0] + Vector2(0, -1.5)
	m.tackle(0, false)
	check(m.owner == 6, "...and cannot tackle again until you are back on your feet")
	m = tackle(1.5)
	m.claim(6)
	m.controlled = 0
	m.tackle_cd[0] = 0
	m.tackle(0, false)
	check(m.owner == 6 and m.trip[0] <= 0, "The moment he gets the ball he is safe, but it costs you nothing")
	m = tackle(3.0, true)
	check(m.owner == 0, "A slide reaches further")
	m = tackle(6.0, true)
	check(m.trip[0] > Match.TRIP, "...and missing one costs more")

	# Range
	check(alone().far(Vector2(0, -18), Vector2(0, -35)) == 0.0, "Shots from up to 19 m keep all their power")
	var close = alone()
	close.charge = 1.0
	close.launch(0, {"move": Vector2.ZERO}, true, false)
	var away = alone()
	away.p[0].y = 0
	away.ball = away.p[0]
	away.charge = 1.0
	away.launch(0, {"move": Vector2.ZERO}, true, false)
	check(away.bv.length() < close.bv.length() * .7 and away.reflex_cut == 1.0 and close.reflex_cut < 1.0, "From halfway a perfect shot is tired, and the keeper sees it coming")

	# The computer: no gold, no poke, no trip
	m = Match.new()
	m.reset(0)
	m.p[5] = m.p[0] + Vector2(0, -2.8)
	m.shield = 0
	m.timing = ""
	m.tackle(5, false)
	check(m.owner == 0 and m.trip[5] == 0 and m.timing == "", "The computer's misses are as before")

	print("Failures: %d" % failures)
	quit(1 if failures else 0)
