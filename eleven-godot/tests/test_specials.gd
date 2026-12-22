# Run from the project directory with godot --headless -s tests/test_specials.gd
# No two characters you can draft share a special, and the three newest ones do what the cards say.
extends SceneTree
const Match = preload("res://match.gd")
const Loadout = preload("res://run/loadout.gd")
const Roster = preload("res://characters/roster.gd")
const DT := 1.0 / 60
var failed := 0

func check(ok: bool, what: String):
	print("PASS  " if ok else "FAIL  ", what)
	failed += 0 if ok else 1

## Your captain in the middle of an empty pitch, everyone else in the corners.
func alone(who: StringName):
	var m = Match.new()
	m.load_teams(Loadout.build([who, &"troll", &"inky", &"king", &"bucket"]), Loadout.build([&"gull", &"troll", &"inky", &"king", &"yeti"]))
	m.reset(0)
	for i in 10:
		m.p[i] = Vector2(-20 + i * .2, 30 if i < 5 else -30)
	m.p[0] = Vector2.ZERO
	m.controlled = 0
	return m

func _init():
	var seen := {}
	for id in Roster.TABLE:
		if not Roster.find(id).is_keeper():
			seen[Roster.find(id).special] = id
	check(seen.size() == Roster.TABLE.size() - 2, "Ten outfield players, ten different specials")

	var m = alone(&"skull")
	for k in 3:
		m.cd[0] = 0
		m.activate(0)
	check(m.bones.size() == 2, "Skull has two bones on the grass at most")
	m.p[5] = m.bones[0][0]
	m.claim(5)
	m.p[1] = m.bones[0][0]
	m.step(DT, {})
	check(m.stun[5] > .5 and m.owner != 5 and m.stun[1] <= 0 and m.bones.size() == 1, "An opponent who steps on one slips and loses the ball, a teammate does not")

	m = alone(&"hound")
	m.claim(0)
	m.facing[0] = Vector2.UP
	m.activate(0)
	var far := 0.0
	for k in 120:
		m.step(DT, {"move": Vector2.UP, "sprint": true})
		far = maxf(far, m.p[0].distance_to(m.ball))
		if m.owner >= 0:
			break
	check(m.owner == 0 and far > 3 and m.p[0].y < -7, "Hound kicks it ahead and catches it himself (%.1f m on)" % -m.p[0].y)
	m = alone(&"hound")
	m.owner = -1
	m.ball = Vector2(9, 0)
	m.last_touch = 6
	m.activate(0)
	for k in 60:
		m.step(DT, {})
		if m.owner >= 0:
			break
	check(m.owner == 0, "A loose ball comes when he calls")
	m = alone(&"hound")
	m.p[1] = Vector2(10, 5)
	m.claim(1)
	m.controlled = 0
	m.activate(0)
	check(m.owner == -1 and m.intended == 0, "A teammate passes when he calls")

	m = alone(&"moth")
	m.claim(0)
	m.activate(0)
	m.p[5] = Vector2(2, 0)
	m.p[6] = Vector2(20, -20)
	m.shield = 0
	m.p[5] = m.ball + Vector2(.5, 0)
	m.step(DT, {})
	check(m.owner == 0 and m.dusted(5) and not m.dusted(6) and not m.dusted(0), "In Moth's dust an opponent can not take the ball")
	for k in int(m.DUST_TIME / DT) + 2:
		m.lie_about(DT)
	check(m.dust.is_empty(), "The dust settles")
	print("Failures: %d" % failed)
	quit(failed)
