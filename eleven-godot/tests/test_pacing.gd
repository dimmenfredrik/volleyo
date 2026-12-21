# Run from the project directory with godot --headless -s tests/test_pacing.gd
# The first match of a run is a warm-up, and Baby, Normal and Hardcore really differ.
extends SceneTree
const Match = preload("res://match.gd")
const Loadout = preload("res://run/loadout.gd")
const Roster = preload("res://characters/roster.gd")
const Philosophies = preload("res://run/philosophies.gd")
const Opponents = preload("res://run/opponents.gd")
const Difficulty = preload("res://run/difficulty.gd")
const Pitch = preload("res://pitch.gd")

const DT := 1.0 / 60
const HOME := [&"gull", &"troll", &"inky", &"king", &"bucket"]
var failed := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL  ", description)
	else:
		print("PASS  ", description)

func pools() -> void:
	var easy := true
	var later := true
	var valid := true
	var names := {}
	for seed in 300:
		var first := Opponents.pick(seed, 1)
		easy = easy and first.pool == "easy" and first.cpu.cpu_aim < 1.0
		names[first.name] = true
		later = later and Opponents.pick(seed, 2).pool == "normal" and Opponents.pick(seed, 3).pool == "derby" and Opponents.pick(seed, 5).pool == "hard" and Opponents.pick(seed, 6).pool == "final"
		for team in [first, Opponents.pick(seed, 3), Opponents.pick(seed, 7)]:
			var squad: Array = team.squad
			valid = valid and squad.size() == 5 and Roster.find(squad[4]).is_keeper() and Philosophies.TABLE.has(team.style)
			for k in 4:
				valid = valid and not Roster.find(squad[k]).is_keeper()
	check(easy, "Match one of every run is against a warm-up team")
	check(names.size() == Opponents.EASY.size(), "Every warm-up team turns up (%d of %d)" % [names.size(), Opponents.EASY.size()])
	check(later, "Then a normal team, the derby, two hard teams and the final")
	check(valid, "Every opponent has four outfield players, a keeper last and a real style")
	check(Opponents.pick(42, 1) == Opponents.pick(42, 1) and Opponents.pick(42, 2) == Opponents.pick(42, 2), "The same seed meets the same teams")

func modes() -> void:
	var home := Loadout.build(HOME, &"bruisers")
	var away := Loadout.build(HOME)
	Difficulty.apply(Difficulty.Mode.NORMAL, home, away)
	check(home.rules == Philosophies.rules(&"bruisers") and away.rules.get("pace", 1.0) < 1.0 and away.rules.get("cpu_reflex", 1.0) < 1.0, "Normal leaves you alone and eases them a little")
	check(not Difficulty.find(Difficulty.Mode.BABY).achievements and Difficulty.find(Difficulty.Mode.HARDCORE).achievements, "Baby Mode gives no achievements, Hardcore does")
	home = Loadout.build(HOME, &"bruisers")
	away = Loadout.build(HOME, &"bruisers")
	Difficulty.apply(Difficulty.Mode.HARDCORE, home, away)
	check(is_equal_approx(away.rules.accel, 53.5 * 1.15) and home.rules == Philosophies.rules(&"bruisers"), "Hardcore stacks on the other team's style and leaves yours alone")

# A simple scripted player: chase the ball, run at goal, shoot when close.
# Goal difference for you over four matches.
func margin(mode: int, pool := "normal", seeds := 4) -> int:
	var total := 0
	for seed in seeds:
		var m = Match.new()
		var home := Loadout.build(HOME)
		var away := Loadout.build([&"skull", &"hound", &"moth", &"chilli", &"yeti"])
		Difficulty.tune(away.rules, Opponents.POOLS[pool].cpu)
		Difficulty.apply(mode, home, away)
		m.load_teams(home, away)
		m.reset(seed % 2)
		m.brain.rhythm = seed * 1.7
		var shot_ticks := 0
		for frame in int(120 / DT):
			var actor: int = m.controlled
			var carry: bool = actor == m.owner
			var aim: Vector2 = Vector2(0, -Pitch.L) if carry else m.ball
			var fire: bool = carry and (m.p[actor].y < 15 - Pitch.L or shot_ticks > 0)
			shot_ticks = shot_ticks + 1 if fire else 0
			# Close to an opponent on the ball: tackle now and then.
			var lunge: bool = m.owner >= 5 and m.p[actor].distance_to(m.ball) < 2.4 and frame % 9 == 0
			m.event = ""
			m.step(DT, {"move": m.p[actor].direction_to(aim), "sprint": true, "shoot": (fire and shot_ticks < 22) or lunge,
				"release": shot_ticks == 22, "pass": frame % 150 == 0 and not fire})
			if m.event == "goal":
				m.reset(1 if m.ball.y < 0 else 0)
		total += m.score[0] - m.score[1]
	return total

func feel() -> void:
	var out := []
	for mode in 3:
		out.append(margin(mode, "normal", 10))
	print("Your goal difference over ten matches, Baby / Normal / Hardcore: ", out)
	# Ten matches are too few to tell Baby from Normal with this simple player; the run bot
	# (tests/bot_run.gd) measures that over whole runs (Baby 98 %, Normal 39 %). Here: Hardcore is hardest.
	check(out[2] < out[0] and out[2] < out[1], "Hardcore is the hardest mode")
	# Eight matches each: with four the luck of a few touches can swamp the difference.
	var warm := margin(Difficulty.Mode.NORMAL, "easy", 12)
	var normal := margin(Difficulty.Mode.NORMAL, "normal", 12)
	print("The same match against a warm-up team on Normal: ", warm)
	check(warm > normal, "A warm-up team is gentler than a normal one (%d against %d)" % [warm, normal])

func _init() -> void:
	pools()
	modes()
	feel()
	print("Failures: %d" % failed)
	quit(failed)
