extends SceneTree
# Run from the project directory with godot --headless --path . --script res://tests/test_venues.gd
# The grounds of a season (run/venues.gd): which match is where, what each rule does, and
# that every ground can be built and torn down.
const Venues = preload("res://run/venues.gd")
const Weather = preload("res://run/weather.gd")
const Run = preload("res://run/run.gd")
const Match = preload("res://match.gd")
const Pitch = preload("res://pitch.gd")
const Loadout = preload("res://run/loadout.gd")
var failures := 0
func check(ok: bool, what: String):
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1

func game(kind: StringName):
	var m = Match.new()
	m.load_teams(Loadout.build([&"gull", &"troll", &"inky", &"king", &"bucket"]), Loadout.build([&"skull", &"hound", &"moth", &"chilli", &"yeti"]))
	m.reset(0)
	m.set_venue(kind)
	return m

## A loose ball with everyone out of the way: how far it goes and how long it is in the air.
func roll(kind: StringName, at: Vector2, speed: Vector2, up := 0.0) -> Array:
	var m = game(kind)
	m.owner = -1
	m.ball = at
	m.bv = speed
	m.vz = up
	for i in 10:
		m.p[i] = Vector2(-22, 34)
	var air := 0.0
	for f in 240:
		m.flight(1.0 / 60)
		if m.height > 0 and f == roundi(air * 60):
			air += 1.0 / 60
	return [m.ball.distance_to(at), air]

func _initialize():
	go.call_deferred()

func go():
	var fine := true
	var seen := {}
	for sd in 300:
		var s := Venues.season(sd, Run.LENGTH)
		fine = fine and s.size() == Run.LENGTH and s[0] == Venues.HOME and s[-1] == Venues.HOME
		var away := s.slice(1, -1)
		for k in away:
			fine = fine and k != Venues.HOME and away.count(k) == 1
			seen[k] = true
	check(fine, "Match 1 is at home, the final on the quay, and no ground twice between them")
	check(seen.size() == Venues.TABLE.size(), "Every ground turns up")
	check(Venues.season(7, 6) == Venues.season(7, 6), "Same seed, same grounds")
	var wet := 0
	var fits := true
	var told := true
	for sd in 200:
		var r = Run.new(sd)
		for n in range(1, Run.LENGTH + 1):
			var w: StringName = r.weather(n)
			wet += 1 if w != &"" else 0
			var v: StringName = r.venue(n)
			fits = fits and (v == Venues.HOME or w == &"" or w in Venues.find(v).sky)
		r.match_no = 2 + sd % 4
		told = told and r.teams()[0].rules.venue == r.venue()
	check(fits, "Only weather that fits the ground, and none on the moon")
	check(wet > 200, "There is still weather in a season (%.1f matches)" % (wet / 200.0))
	check(told, "The match is told which ground it is on")

	var home := roll(&"", Vector2.ZERO, Vector2(16, 0))
	check(roll(&"dunes", Vector2.ZERO, Vector2(16, 0))[0] < home[0] * .7, "Sand stops the ball sooner")
	check(roll(&"ice", Vector2.ZERO, Vector2(14, 0))[0] > roll(&"", Vector2.ZERO, Vector2(14, 0))[0] * 1.3, "Ice does not")
	check(roll(&"moon", Vector2.ZERO, Vector2(6, 0), 10)[1] > roll(&"", Vector2.ZERO, Vector2(6, 0), 10)[1] * 1.7, "A high ball hangs in the air on the moon")
	var hole: Array = Venues.TABLE.bog.spots[0]
	check(roll(&"bog", hole[0], Vector2(8, 0))[0] < roll(&"", hole[0], Vector2(8, 0))[0] * .6, "Mud holds the ball")
	check(is_equal_approx(roll(&"bog", Vector2.ZERO, Vector2(8, 0))[0], roll(&"", Vector2.ZERO, Vector2(8, 0))[0]), "Beside the mud it rolls as at home")
	var back := {}
	for kind in [&"", &"city"]:
		var m = game(kind)
		m.owner = -1
		m.ball = Vector2(22.5, 0)
		m.bv = Vector2(20, 0)
		for i in 10:
			m.p[i] = Vector2(-22, 34)
		for f in 6:
			m.flight(1.0 / 60)
		back[kind] = -m.bv.x
	check(back[&"city"] > back[&""] * 1.25, "The cage gives the ball back (%.1f against %.1f m/s)" % [back[&"city"], back[&""]])

	# Running: a sprint over a spot, and turning on ice.
	var far := {}
	for kind in [&"", &"lava", &"bog", &"ice"]:
		var m = game(kind)
		for i in 10:
			m.p[i] = Vector2(-20 + i, 33)
		var a: int = m.controlled
		var from: Vector2 = Venues.TABLE.get(kind, Venues.TABLE.bog).get("spots", hole.slice(0, 0))[0][0] if kind in [&"lava", &"bog"] else Vector2.ZERO
		m.owner = -1
		m.ball = Vector2(20, 30)
		m.p[a] = from
		m.v[a] = Vector2.ZERO
		for f in 24:
			m.controlled = a
			m.step(1.0 / 60, {"move": Vector2(1, 0), "sprint": false})
		far[kind] = m.p[a].distance_to(from)
	check(far[&"lava"] > far[&""] * 1.05, "Hot cracks make you faster (%.2f against %.2f m)" % [far[&"lava"], far[&""]])
	check(far[&"bog"] < far[&""] * .9, "Mud makes you slower (%.2f m)" % far[&"bog"])
	check(far[&"ice"] < far[&""] * .95, "It takes longer to get going on ice (%.2f m)" % far[&"ice"])

	var even := true
	for kind in Venues.TABLE:
		var spots: Array = Venues.find(kind).get("spots", [])
		for s in spots:
			even = even and spots.any(func(o): return o[0] == -s[0] and o[1] == s[1])
			even = even and absf(s[0].y) + s[1].y < Pitch.L - 7 # the keepers stand clear
	check(even, "Spots lie the same way for both teams, clear of the goals")

	var ground = load("res://stadium.gd").new()
	root.add_child(ground)
	await process_frame
	var built := true
	for kind in Venues.TABLE.keys() + [&""]:
		ground.set_venue(kind)
		built = built and ground.sets[ground.place].visible and ground.boards[ground.place].walls.size() > 20 and ground.corners[ground.place].size() == 4
		built = built and ground.sets.values().filter(func(x): return x.visible).size() == 1
	check(built, "Every ground stands, with boards and corner flags, and only one is shown")
	ground.set_venue(&"city")
	check(ground.ram(Vector2(Pitch.W, 0), Vector2(45, 0), .5) == "break" and ground.knock_flag(Vector2(Pitch.W, Pitch.L), Vector2(10, 0)), "Boards and flags break there too")
	ground.set_venue(&"")
	ground.mend()
	check(ground.boards[&"city"].harm.max() == 0, "And are mended")
	ground.queue_free()
	print("FAILED: %d" % failures if failures else "All venue checks passed")
	quit(1 if failures else 0)
