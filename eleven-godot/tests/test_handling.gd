# Run from the project directory with godot --headless -s tests/test_handling.gd
# Each dribbling style must feel different on the stick. These measure it.
extends SceneTree

const Match = preload("res://match.gd")
const Def = preload("res://characters/character_def.gd")
const Handling = preload("res://characters/handling.gd")
const Roster = preload("res://characters/roster.gd")
const Loadout = preload("res://run/loadout.gd")
const DT := 1.0 / 60
var failed := 0
var m

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func styled(style: StringName):
	var d := Def.new()
	d.id = style
	d.speed = 8.6
	d.special = &"dash"
	Handling.apply(d, style)
	return d

## Player 0 alone with the ball in midfield, everyone else far away.
func alone(style: StringName, ball := true):
	m = Match.new()
	m.reset(0)
	m.who[0] = styled(style) if style != &"" else Def.new()
	for j in range(1, 10):
		m.p[j] = Vector2(-20 + j, -40 if j < 5 else 40)
	m.p[0] = Vector2(0, 20)
	m.v[0] = Vector2.ZERO
	m.facing[0] = Vector2.UP
	m.auto_switch = 99
	if ball:
		m.ball = m.p[0] + Vector2.UP * .5
		m.claim(0)

func tick(move: Vector2, sprint := true):
	m.auto_switch = 99
	m.controlled = 0
	m.step(DT, {"move": move, "sprint": sprint, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false})

## Most the ball got ahead of the body over a straight sprint.
func lead(style: StringName) -> float:
	alone(style)
	var most := 0.0
	for t in 90:
		tick(Vector2.UP)
		if t > 30:
			most = maxf(most, m.ball.distance_to(m.p[0]))
	return most

## Seconds to swing from running up to running right.
func turn_time(style: StringName) -> float:
	alone(style, false)
	for t in 60:
		tick(Vector2.UP)
	for t in 120:
		tick(Vector2.RIGHT)
		if m.v[0].normalized().dot(Vector2.RIGHT) > .95:
			return t * DT
	return 9.0

## Metres to stop from a full sprint.
func stop_distance(style: StringName) -> float:
	alone(style, false)
	for t in 60:
		tick(Vector2.UP)
	var start: Vector2 = m.p[0]
	for t in 240:
		tick(Vector2.ZERO, false)
		if m.v[0].length() < .1:
			break
	return start.distance_to(m.p[0])

## Seconds from standing to 90 % of top sprint speed.
func burst_time(style: StringName) -> float:
	alone(style, false)
	var top: float = m.who[0].speed * Match.SPRINT_USER * .9
	for t in 120:
		tick(Vector2.UP)
		if m.v[0].length() >= top:
			return t * DT
	return 9.0

## Weave left and right at full sprint. Returns [ball still ours, furthest the ball got from the body].
func slalom(style: StringName) -> Array:
	alone(style)
	var far := 0.0
	for t in 150:
		var side := 1.0 if (t / 25) % 2 == 0 else -1.0
		tick(Vector2(side * .8, -1).normalized())
		if m.owner == 0:
			far = maxf(far, m.ball.distance_to(m.p[0]))
	return [m.owner == 0, far]

## How far a hard pass runs off the first touch when you run on with it.
func first_touch(style: StringName) -> float:
	alone(style, false)
	m.ball = m.p[0] + Vector2.UP * .4
	m.bv = Vector2.DOWN * 22
	m.wish = Vector2.UP
	m.last_touch = 1
	m.claim(0)
	var most := 0.0
	for t in 24:
		tick(Vector2.UP, false)
		most = maxf(most, m.ball.distance_to(m.p[0]))
	return most

func _initialize():
	var styles := [&"glider", &"electric", &"dancer", &"train", &"heavy"]
	for s in styles:
		check(Handling.STYLES[s].size() == 11 and Handling.LABEL.has(s) and Handling.BLURB.has(s), "%s has every number, a name and a line" % s)
	for id in Roster.ids():
		var d = Roster.find(id)
		check(d.is_keeper() == (d.style == &""), "%s: outfielders have a style, keepers keep the plain feel" % id)
	var tuned = Loadout.build([&"skull", &"gull", &"inky", &"king", &"bucket"], &"sunday_league", [{"to": {"id": "skull"}, "stat": "touch", "mul": .5}]).who[0]
	check(is_equal_approx(tuned.touch, Handling.STYLES[&"heavy"].touch * .5), "Upgrades can change a handling number")

	var leads := {}
	var turns := {}
	var stops := {}
	var bursts := {}
	var touches := {}
	for s in styles:
		leads[s] = lead(s)
		turns[s] = turn_time(s)
		stops[s] = stop_distance(s)
		bursts[s] = burst_time(s)
		touches[s] = first_touch(s)
	print("ball lead m  ", leads)
	print("turn 90 s    ", turns)
	print("stop m       ", stops)
	print("burst s      ", bursts)
	print("first touch  ", touches)
	check(maxf(leads[&"glider"], leads[&"dancer"]) < 1.6, "Gliders and dancers keep the ball close at a sprint")
	check(minf(leads[&"heavy"], leads[&"train"]) > maxf(leads[&"glider"], leads[&"dancer"]) + .3, "Heavy touches and freight trains knock the ball further ahead")
	check(turns[&"electric"] < turns[&"glider"] and turns[&"electric"] < turns[&"dancer"], "Electric turners swing round fastest")
	check(turns[&"train"] > turns[&"glider"] * 1.8, "Freight trains turn slowly")
	check(stops[&"train"] > stops[&"dancer"] * 2.5, "Freight trains carry momentum, dancers stop on a coin")
	check(bursts[&"train"] < bursts[&"heavy"] and bursts[&"train"] < bursts[&"glider"], "Freight trains are explosive in a straight line")
	check(touches[&"heavy"] > touches[&"glider"] + .2, "A heavy first touch lets a hard pass run further (%.1f m against %.1f m)" % [touches[&"heavy"], touches[&"glider"]])
	var g := slalom(&"glider")
	var h := slalom(&"heavy")
	check(g[0] and g[1] < 1.5, "A glider weaves at full sprint with the ball close (%.2f m)" % g[1])
	check(h[0] and h[1] > g[1] + .3, "Heavy touch: you chase your own ball in a slalom (%.2f m)" % h[1])
	# Turn back at full speed: the stiff ones leave the ball going the old way.
	var back := {}
	for st in [&"heavy", &"glider"]:
		alone(st)
		for t in 50:
			tick(Vector2.UP)
		var most := 0.0
		for t in 40:
			tick(Vector2.DOWN)
			most = maxf(most, m.ball.distance_to(m.p[0]))
		back[st] = [most, m.owner == 0]
	check(back[&"heavy"][0] > back[&"glider"][0] + .2, "Turning back at full speed, a heavy touch lets the ball run further (%.1f m against %.1f m)" % [back[&"heavy"][0], back[&"glider"][0]])
	check(back[&"glider"][1], "A glider turns back with it")
	check(back[&"heavy"][1], "A heavy touch turning back still keeps the ball (a drag-back), FIFA-style")
	alone(&"")
	tick(Vector2.UP)
	check(m.ball.distance_to(m.p[0] + m.facing[0] * .95) < .01, "The plain feel keeps the ball rigid at the boot as before")
	print("Failed: %d" % failed)
	quit(failed)
