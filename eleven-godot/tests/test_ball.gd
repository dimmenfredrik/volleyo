# Run from the project directory with godot --headless -s tests/test_ball.gd
# The ball is a thing of its own: it has a size, it bounces off bodies, and whoever is nearest has it.
extends SceneTree
const Match = preload("res://match.gd")
const Loadout = preload("res://run/loadout.gd")
const Roster = preload("res://characters/roster.gd")
const DT := 1.0 / 60
var failed := 0
var m

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func fresh(who := &"gull", mate := &"troll"):
	m = Match.new()
	m.load_teams(Loadout.build([who, mate, &"inky", &"king", &"bucket"]), Loadout.build([&"gull", &"skull", &"hound", &"moth", &"yeti"]))
	m.reset(0)
	m.controlled = 0

## Everyone but these stands far away and does nothing.
func park(but: Array):
	m.auto_switch = 99
	for i in 10:
		if not i in but:
			m.p[i] = Vector2(-20 + i * 4, 34 if i > 4 else -34)
			m.v[i] = Vector2.ZERO
			m.stun[i] = 9

func ready_(at: Vector2, dir: Vector2):
	m.p[0] = at
	m.facing[0] = dir
	m.ball = at + dir * .8
	m.claim(0)

func _initialize():
	bodies()
	loose()
	passes()
	specials()
	print("Failed: %d" % failed)
	quit(failed)

func bodies():
	# Your own ball against someone on the ground, and against a teammate.
	for i in [6, 1]:
		fresh(&"skull")
		ready_(Vector2(-9, 6), Vector2.RIGHT)
		var hit := false
		var inside := false
		for n in 150:
			park([0, i])
			m.p[i] = Vector2(4, 6.1)
			m.v[i] = Vector2.ZERO
			m.stun[i] = 1.0 if i == 6 else 0.0
			m.step(DT, {"move": Vector2.RIGHT, "sprint": true})
			hit = hit or not m.bumps.is_empty()
			inside = inside or (m.ball.distance_to(m.p[i]) < .7 and not m.trapped)
		check(hit and not inside, "The ball bounces off %s in the way, never through" % ("an opponent on the ground" if i == 6 else "a teammate"))
	# A shot against a defender is a loose ball, and it comes back out.
	fresh()
	ready_(Vector2(0, 5), Vector2.UP)
	m.launch(0, {"placement": 0.0}, true, false)
	m.vz = 0
	var back := false
	for n in 30:
		park([0, 6])
		m.p[6] = Vector2(0, -2)
		m.stun[6] = 0
		m.step(DT, {"move": Vector2.ZERO})
		back = back or (not m.bumps.is_empty() and m.owner < 0 and m.bv.y > 0)
	check(back, "A shot bounces off a defender and is loose")

func loose():
	fresh()
	ready_(Vector2.ZERO, Vector2.RIGHT)
	m.shield = 0
	park([0, 5])
	m.stun[5] = 0
	m.ball = Vector2(2.2, 0)
	m.p[5] = Vector2(3.0, .2)
	m.step(DT, {"move": Vector2.RIGHT, "sprint": true})
	check(m.owner == 5, "Whoever gets to a knocked ball first has it")
	fresh()
	ready_(Vector2.ZERO, Vector2.RIGHT)
	m.shield = 0
	park([0, 5])
	m.stun[5] = 0
	m.ball = Vector2(.8, 0)
	m.p[5] = Vector2(1.55, .75)
	m.tackle_cd[5] = 9
	m.step(DT, {"move": Vector2.RIGHT})
	check(m.owner == 0, "Nearest to your own boot it is yours: he has to tackle")

func passes():
	# You hold a direction the whole time and the pass still finds him.
	var got := 0
	var all := 0
	for gap in [9.0, 15.0, 21.0]:
		for side in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
			for hold in [Vector2.ZERO, Vector2.UP, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
				fresh(&"king")
				ready_(Vector2(-4, 4), Vector2.RIGHT)
				m.p[1] = m.p[0] + side * gap
				park([0, 1])
				m.launch(0, {"move": side, "target": 1}, false, false)
				all += 1
				var since := -1
				for n in 150:
					park([0, 1])
					m.stun[0] = 9
					m.step(DT, {"move": hold, "sprint": true})
					if m.owner == 1 and since < 0:
						since = n
						if hold != Vector2.ZERO and m.dv.normalized().dot(hold) < .9:
							break # the first touch goes the way you hold
					if since >= 0 and (m.owner != 1 or n > since + 30):
						got += 1 if m.owner == 1 else 0
						break
	check(got == all, "A pass is met and kept whichever way you hold the stick (%d of %d)" % [got, all])

func specials():
	# What carries him takes the ball along, straight through two of them.
	for id in Roster.TABLE.keys() + Roster.BOSSES.keys():
		var d = Roster.find(id)
		if d.special == &"" or (d.rush <= 0 and d.lift < 0 and d.special != &"stone"):
			continue
		var kept := true
		for k in 8:
			fresh(id)
			var a := Vector2.from_angle(k * TAU / 8)
			ready_(-a * 10, a)
			var from := Vector2.ZERO
			for n in 130:
				var go := n == 50 + k
				if go:
					from = m.p[0]
				park([0, 5] if n >= 50 + k else [0])
				if n >= 50 + k:
					m.p[5] = from + a * 4.5 + a.orthogonal() * (.7 if k % 2 else -.4)
					m.stun[5] = 0
					m.tackle_cd[5] = 9
				m.step(DT, {"move": a, "sprint": true, "skill": go})
				kept = kept and m.owner == 0
				if n > 56 + k and m.power[0] <= 0:
					break
		check(kept, "%s: %s takes the ball along" % [d.display_name, d.special_name])
