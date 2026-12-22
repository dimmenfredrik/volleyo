# Run from the project directory with godot --headless -s tests/test_harbour.gd
# The final: Gull Harbour Crew, their intro screen and the three phases of the quay.
extends SceneTree

const Run = preload("res://run/run.gd")
const Opponents = preload("res://run/opponents.gd")
const Roster = preload("res://characters/roster.gd")
const Looks = preload("res://looks/looks.gd")
const Harbour = preload("res://run/harbour.gd")
const Pitch = preload("res://pitch.gd")
const DT := 1.0 / 60
var failed := 0
var m

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

## The final of a run, with everyone parked far from the middle.
func fresh(format := 0, seed := 5) -> void:
	var run = Run.new(seed, [&"gull", &"troll", &"inky", &"king", &"bucket"], &"sunday_league", 1, format)
	run.match_no = Run.LENGTH
	var teams: Array = run.teams()
	m = load("res://match.gd").new()
	m.load_teams(teams[0], teams[1])
	m.reset(0)
	park()

func park() -> void:
	for i in 10:
		m.p[i] = Vector2(-18 + i * 4, 33 if i < 5 else -33)
		m.v[i] = Vector2.ZERO
	m.owner = -1
	m.ball = Vector2.ZERO
	m.bv = Vector2.ZERO
	m.height = 0
	m.vz = 0

func boss_only():
	var always := true
	for seed in 40:
		var run = Run.new(seed)
		for n in range(1, Run.LENGTH + 1):
			run.match_no = n
			always = always and run.boss() == (n == Run.LENGTH)
	check(always, "The final is always against a boss, and no other match is")
	var foe := Opponents.pick(3, Run.LENGTH)
	check(foe.name == "Gull Harbour Crew" and foe.leader == &"docker" and foe.squad.count(&"docker") == 1 and foe.squad.count(&"gull") == 3 and foe.tricks.size() == 4, "The boss is Gull Harbour Crew: Docker, three gulls and a keeper")
	check(not (&"docker" in Roster.ids()), "Dockers can not be drafted or signed")
	var missing := []
	for part in ["head", "blink", "yell", "hurt", "torso", "arm", "hand", "thigh", "foot", "back"]:
		if Looks.texture(Looks.CHOSEN, "docker", part) == null:
			missing.append(part)
	check(missing.is_empty() and "docker" in Looks.NAMES, "Every drawing of the docker exists %s" % [missing])
	var clear := true
	for seed in 60:
		var run = Run.new(seed)
		run.match_no = Run.LENGTH
		clear = clear and run.weather() == &""
	check(clear, "The final is played in clear weather")
	m = load("res://match.gd").new()
	check(m.boss == null and not m.wet(Harbour.PUDDLES[0][0]), "An ordinary match has no quay")

func by_goals():
	for format in 2:
		fresh(format)
		var seen := []
		for score in [[0, 0], [1, 0], [1, 1], [2, 1], [2, 2]]:
			m.score = score
			m.reset(0)
			seen.append(m.boss.phase)
		check(seen == [0, 0, 1, 1, 2], "%s: the pitch turns after goal 2 and goal 4 %s" % [["First to 3", "First to 5"][format], seen])
	fresh(0)
	m.boss.clock = 500
	m.boss.step(m, DT)
	check(m.boss.phase == Harbour.LOW, "Time does not turn the pitch in First to 3")
	m.boss.banner = 0
	m.score = [2, 0]
	m.reset(1)
	check(m.boss.banner == Harbour.BANNER and m.boss.events == [["turn", Vector2.ZERO]], "The new phase is announced at the kick-off")
	m.score = [2, 1]
	m.boss.banner = 0
	m.reset(1)
	check(m.boss.banner == 0, "but only once")

func by_time():
	fresh(2)
	check(m.boss.timed, "The timed format is known to the quay")
	m.score = [3, 2]
	m.reset(0)
	check(m.boss.phase == Harbour.LOW, "Goals do not turn the pitch in Timed")
	var turned := []
	for i in int(130 / DT):
		var before: int = m.boss.phase
		park()
		m.boss.step(m, DT)
		if m.boss.phase != before:
			turned.append(snappedf(m.boss.clock, 1))
	check(turned == [60.0, 120.0], "Timed: the pitch turns at 1:00 and 2:00 %s" % [turned])

func puddles():
	fresh()
	m.score = [1, 1]
	m.reset(0)
	var at: Vector2 = Harbour.PUDDLES[0][0]
	check(not m.wet(at), "A puddle does nothing while it fills")
	for i in int(Harbour.RISE / DT) + 1:
		m.boss.tick(DT)
	check(m.wet(at) and not m.wet(Vector2.ZERO), "The puddle is slippery when the count is over, the rest of the pitch is dry")
	var area := 0.0
	for p in Harbour.PUDDLES:
		area += PI * p[1].x * p[1].y
	check(area < .04 * 4 * Pitch.W * Pitch.L, "The puddles cover less than 4 %% of the pitch (%.1f %%)" % (100 * area / (4 * Pitch.W * Pitch.L)))
	check(Harbour.PUDDLES[0][0] == -Harbour.PUDDLES[1][0], "They are fair: the same for both teams")
	var input := {"move": Vector2.ZERO, "sprint": false, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false}
	var speed := []
	var rolled := []
	for spot in [at, Vector2.ZERO]:
		park()
		m.controlled = 0
		m.auto_switch = 99
		m.p[0] = spot
		m.v[0] = Vector2(8, 0)
		m.ball = Vector2(0, 20)
		for i in 10:
			m.step(DT, input)
		speed.append(m.v[0].length())
		park()
		m.ball = spot
		m.bv = Vector2(6, 0)
		for i in 20:
			m.flight(DT)
		rolled.append(m.bv.length())
	check(speed[0] > speed[1] + 1, "A player slides on in the puddle (%.1f against %.1f m/s)" % speed)
	check(rolled[0] > rolled[1] + 1, "The ball rolls on in the puddle (%.1f against %.1f m/s)" % rolled)

## Runs the crane for a while and looks at every crate.
func crane():
	fresh()
	m.score = [2, 2]
	m.reset(0)
	m.boss.tick(Harbour.BANNER)
	var most := 0
	var early := true
	var near := true
	var clear := true
	var landed := 0
	var gaps := []
	var last := -1.0
	var born := {}
	var t := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in int(120 / DT):
		t += DT
		if i % 240 == 0:
			park()
			m.ball = Vector2(rng.randf_range(-15, 15), rng.randf_range(-20, 20))
			for k in 10:
				m.p[k] = m.ball + Vector2.from_angle(k * .63) * rng.randf_range(2, 14)
		if m.boss.crates.size() == Harbour.CAP and i % 600 == 0: # make room now and then
			m.boss.smash(m.boss.crates[0])
		var held: Vector2 = m.ball
		var count: int = m.boss.falling.size()
		m.boss.events.clear()
		m.boss.crane(m, DT)
		most = maxi(most, m.boss.falling.size() + m.boss.crates.size())
		if m.boss.falling.size() > count:
			var spot: Vector2 = m.boss.falling[-1][0]
			born[spot] = t
			near = near and spot.distance_to(held) < 8.01 and spot.distance_to(held) > 3.99 and absf(spot.x) < Pitch.W and absf(spot.y) < Pitch.L - 11
			for q in m.p:
				clear = clear and q.distance_to(spot) >= 2.5
			if last >= 0:
				gaps.append(t - last)
			last = t
		for e in m.boss.events:
			if e[0] == "land":
				landed += 1
				early = early and absf(t - born[e[1]] - Harbour.WARNING) < .05
	check(landed >= 5 and early, "Every crate is shown %.1f s before it lands (%d crates)" % [Harbour.WARNING, landed])
	check(near and clear, "Crates aim near the ball, never at a player or a goal mouth")
	check(gaps.min() >= Harbour.EVERY.x - .05, "At least six seconds between crates (shortest %.1f)" % gaps.min())
	check(most == Harbour.CAP, "Never more than %d crates at once" % Harbour.CAP)
	m.reset(0)
	check(m.boss.crates.is_empty() and m.boss.falling.is_empty(), "The quay is cleared before every kick-off")
	m.boss.phase = Harbour.LOW
	for i in int(20 / DT):
		m.boss.step(m, DT)
	check(m.boss.falling.is_empty() and m.boss.crates.is_empty(), "No crates before the third phase")

func obstacles():
	fresh()
	park()
	m.boss.crates = [[Vector2(0, -4), Harbour.HITS]]
	var hits := 0
	for shot in 2:
		m.ball = Vector2.ZERO
		m.bv = Vector2(0, -18)
		m.shooting = false
		for i in 30:
			m.ball += m.bv * DT
			m.boss.events.clear()
			m.boss.step(m, DT)
			hits += m.boss.events.size()
			if m.bv.y > 0:
				break
		check(m.bv.y > 0 and m.boss.crates.size() == 1 - shot, ["The ball bounces off a crate", "and the second hit breaks it"][shot])
	check(hits == 2, "One hit counts once")
	m.boss.crates = [[Vector2(0, -4), Harbour.HITS]]
	m.ball = Vector2(0, -4)
	m.height = 2.5
	m.bv = Vector2(0, -18)
	m.boss.step(m, DT)
	check(m.bv == Vector2(0, -18), "A high ball flies over")
	park()
	m.ball = Vector2(0, 15)
	m.p[0] = Vector2(0, -3)
	m.v[0] = Vector2(0, -8)
	m.boss.step(m, DT)
	check(m.p[0].distance_to(Vector2(0, -4)) > Harbour.CRATE and m.boss.crates.size() == 1, "A player is stopped by a crate")
	m.p[0] = Vector2(0, -3)
	m.tackle_cd[0] = 1
	m.boss.step(m, DT)
	check(m.boss.crates.is_empty(), "and breaks it with a tackle")
	park()
	m.ball = Vector2(Pitch.W - 1.2, 12)
	m.bv = Vector2(12, 0)
	for i in 20:
		m.flight(DT)
		m.boss.step(m, DT)
	check(m.bv.x < 0 and m.ball.is_finite(), "The ball bounces off a bollard")

func in_the_air():
	fresh()
	var got := []
	for slot in [0, 5]: # a gull and a docker under the same high ball
		park()
		m.p[slot] = Vector2.ZERO
		m.ball = Vector2(.6, 0)
		m.height = 2.1
		m.vz = 0
		m.flight(.001)
		got.append(m.owner == slot)
	check(got == [false, true], "A docker takes a high ball that a gull can not reach %s" % [got])
	var found := {}
	for slot in [0, 5]:
		found[slot] = m.who[slot].air
	check(found[0] == 0 and found[5] > 0, "Only Docker has the strength in the air")

func whole_match():
	# Nothing may get stuck or fly away during a long final with the CPU in charge of nine.
	var fine := true
	var goals := 0
	for format in [0, 2]:
		fresh(format, 9)
		m.score = [2, 2] if format == 0 else [0, 0]
		m.reset(0)
		seed(4)
		var input := {"move": Vector2.ZERO, "sprint": true, "pass": false, "shoot": false, "release": false, "cross": false, "skill": false}
		for i in int(150 / DT):
			if i % 30 == 0:
				input.move = Vector2.from_angle(randf() * TAU)
			m.event = ""
			m.step(DT, input)
			m.boss.events.clear()
			if m.event == "goal":
				goals += 1
				m.reset(goals % 2)
			fine = fine and m.ball.is_finite() and absf(m.ball.x) <= Pitch.W + .1
			for q in m.p:
				fine = fine and q.is_finite()
	check(fine, "Five minutes on the quay: everything stays on the pitch (%d goals)" % goals)

func screens():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	game.run = Run.new(5, squad)
	game.run.match_no = Run.LENGTH
	game.select.visible = false
	game.title.visible = false
	var mp: Dictionary = game.run.map()
	var final_id: int = mp.rows[-1][0]
	game.run.at = mp.nodes[final_id].prev[0] # at the boss of act 3
	game.enter_node(final_id)
	check(game.intro.visible and game.menu() == game.intro and game.state == "ready", "The final opens with the intro screen")
	check(game.intro.format() == "The final · First to 3" and game.intro.starts(1) == "AFTER 2 GOALS" and game.intro.starts(2) == "AFTER 4 GOALS", "It names the format and when the pitch turns")
	check(not game.intro.handle("back"), "There is no way back from it")
	game.intro.handle("ok")
	check(not game.intro.visible and game.state == "count" and game.m.boss != null and game.stadium.quay, "On OK the final kicks off on the quay")
	check(game.hud.away_name == "HARBOUR", "The scoreboard shows the crew")
	game.m.score = [1, 1]
	game.m.reset(0)
	game.kick_off()
	for i in int(game.COUNT / DT) + 2:
		game._physics_process(DT)
		game._process(DT)
	check(game.state == "play" and game.m.boss.rise == 1 and game.m.boss.banner < .1, "The tide is in and the banner gone when the ball rolls")
	game.run.format = 2
	check(game.intro.starts(1) == "FROM 1:00" and game.intro.starts(2) == "FROM 2:00", "Timed: the intro names the minutes")
	game.state = "over"
	game.line_up()
	check(game.m.boss == null and not game.stadium.quay, "Back at the line-up the grass is back")
	for voice in game.sfx.get_children():
		voice.stop()
	await create_timer(.25).timeout

func _initialize():
	run_all.call_deferred()

func run_all():
	boss_only()
	by_goals()
	by_time()
	puddles()
	crane()
	obstacles()
	in_the_air()
	whole_match()
	await screens()
	quit(1 if failed else 0)
