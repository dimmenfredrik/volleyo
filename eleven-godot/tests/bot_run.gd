# Run from the project directory:
#   godot --headless -s tests/bot_run.gd                 (8 runs, seeds 1 to 8)
#   godot --headless -s tests/bot_run.gd -- 40 1000      (40 runs from seed 1000)
#   options: mode=0|1|2 (Baby, Normal, Hardcore), heat=0..5,
#            route=safe|greedy|random (how it walks the season map, default random, seeded),
#            road=main|back|random (the old name: main is route=safe, back is route=greedy),
#            relic=<id>|none (only that relic for the whole run, no pick after the derby; free,
#            nothing paid). Active relics are used as a player would: the Magic Sponge when two
#            or more of yours are down, the Captain's Armband when behind or in the last 20 s,
#            the Spare Kit on the first hard team.
#   tiki_pass=<odds>: how often it passes each frame with a Tiki-taka trick (default .015, else .006)
#   gold=<0..1>: how often it holds a shot into the gold on the gauge (default 0: half charged)
#   tricks=none: never take a trick card (to measure the game without them)
#   style=<id>: this style in every run (run/philosophies.gd)
#   add "history" to write every run, in the Run History format, to user://history_bot.json
# The run bot, like the Autoslayer in Slay the Spire 2: it plays whole runs on its own.
# It drafts through the real setup screen, walks the season map (run/map.gd) by its route
# option, and picks upgrades and rooms through the real upgrade, window, village, chest,
# tent and physio screens with random presses, then plays every match with a simple
# scripted player. Trick cards (run/tricks.gd) it takes when they fit its families, and it plays
# a little to its tricks, as a player would: more passes with Tiki-taka, a quick one-two, long
# shots with Long Range, Skull's Dash at whoever has the ball with Bone-rattle. A loss costs a life and the run goes on until none are left. Each run is fixed by its seed, so a failure can be played again.
# It checks that every run ends properly and nothing breaks on the way.
extends SceneTree
const Match = preload("res://match.gd")
const Run = preload("res://run/run.gd")
const Roster = preload("res://characters/roster.gd")
const Pitch = preload("res://pitch.gd")
const History = preload("res://run/history.gd")
const Opponents = preload("res://run/opponents.gd")
const Sponge = preload("res://run/relic_hooks.gd").MagicSponge
const Tricks = preload("res://run/tricks.gd")

const DT := 1.0 / 60
const PRESSES := ["left","right","up","down","ok","ok","ok","back"]
var failed := 0
var problems: Array = []
var opts := {}
var length := [0, 0, 0] # matches, matches that went to overtime, goals
var bosses := {} # leader -> [met, lost to]
var lost_in := {} # match number -> matches lost there (a life, or the run)
var margins := {} # match number -> [goal difference sum, matches]
var backs := [0, 0] # tough matches played, won
var rooms_seen := {} # map node kind -> times walked into
var lives_left := [0, 0] # lives left at the end of champion runs, runs
var relic_fires := {} # relic -> how often it said something
var replays := 0 # matches played again with the Lucky Rabbit's Foot
var extras := 0 # extra upgrades from the Rusty Trophy
var uses := {} # active relic -> times used
var trick_fires := {} # trick -> times it fired
var trick_games := {} # trick -> matches played with it
var trick_ends := {} # family of most tricks at the end of a run -> [runs, champions]

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func go():
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 8
	var first := int(args[1]) if args.size() > 1 else 1
	for a in args:
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	for s in [game.setup, game.upgrade]:
		for sig in ["done", "back"]:
			if s.has_signal(sig):
				for c in s.get_signal_connection_list(sig):
					s.disconnect(sig, c.callable)
	var ends := {"lost": 0, "champions": 0}
	var reached := 0
	var bossed := 0
	var t0 := Time.get_ticks_msec()
	if args.has("history"):
		History.path = "user://history_bot.json"
	for k in runs:
		var r := play(game, first + k)
		ends[r.end] = ends.get(r.end, 0) + 1
		reached += r.matches
		bossed += 1 if r.boss else 0
		print("Run %d (seed %d): %s after %d matches, %s, %s, %s" % [k + 1, first + k, r.end, r.matches, r.style, r.squad, r.scores])
	print("\n%d runs in %.0f s. Champions %d, lost %d, stuck %d. Average %.1f matches. Reached the final %d times." % [runs, (Time.get_ticks_msec() - t0) / 1000.0, ends.champions, ends.lost, ends.get("stuck", 0), reached / float(runs), bossed])
	var where := []
	for n in range(1, Run.LENGTH + 1):
		var m: Array = margins.get(n, [0, 0])
		where.append("%d: lost %d, margin %+.1f" % [n, lost_in.get(n, 0), m[0] / maxf(1, m[1])])
	print("Overtime in %d of %d matches, %.1f goals a match" % [length[1], length[0], length[2] / maxf(1, length[0])])
	print("Win rate %.0f %% (%s)" % [100.0 * ends.champions / runs, " ".join(opts.keys().map(func(k): return "%s=%s" % [k, opts[k]]))])
	print("By match: " + " | ".join(where))
	print("Bosses met and lost to: " + ", ".join(bosses.keys().map(func(k): return "%s %d/%d" % [k, bosses[k][1], bosses[k][0]])))
	if replays + extras + uses.size() > 0:
		print("Relics: %d replays, %d extra upgrades, used %s" % [replays, extras, uses])
	if backs[0] > 0:
		print("Tough matches: %d played, %d won (%.0f %%)" % [backs[0], backs[1], 100.0 * backs[1] / backs[0]])
	if not trick_games.is_empty():
		var lines := []
		for id in Tricks.TABLE:
			if trick_games.has(id):
				lines.append("%s %d in %d matches (%.1f a match)" % [id, trick_fires.get(id, 0), trick_games[id], trick_fires.get(id, 0) / float(trick_games[id])])
		print("Tricks fired: " + ", ".join(lines))
		print("Runs by main trick family [runs, champions]: %s" % trick_ends)
	print("Map nodes walked into: " + ", ".join(rooms_seen.keys().map(func(k): return "%s %d" % [k, rooms_seen[k]])))
	if lives_left[1] > 0:
		print("Champions finished with %.1f lives left on average" % (lives_left[0] / float(lives_left[1])))
	check(ends.get("stuck", 0) == 0, "Every run ends: champions or lost, never stuck")
	check(problems.is_empty(), "Nothing broke on the way" + ("" if problems.is_empty() else ": " + "; ".join(problems.slice(0, 5))))
	print("Failures: %d" % failed)
	print("SPILLS %d %d" % Match.spills)
	quit(failed)

func problem(seed: int, what: String):
	if problems.size() < 50:
		problems.append("seed %d: %s" % [seed, what])

## One whole run for this seed. Everything random comes from the seed.
func play(game, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	seed(seed) # the match itself rolls dice too
	var s = game.setup
	var drafted := [false]
	var on_done := func(): drafted[0] = true
	s.done.connect(on_done)
	s.open(game.look, seed)
	for p in 400:
		if drafted[0]:
			break
		s.handle(PRESSES[rng.randi() % PRESSES.size()] if rng.randf() < .93 else "reroll")
		if not s.visible:
			s.open(game.look, seed) # backed out of the first step: start again
	s.done.disconnect(on_done)
	var out := {"end": "stuck", "matches": 0, "style": "", "squad": [], "scores": [], "boss": false, "replays": 0}
	if not drafted[0]:
		problem(seed, "the setup never finished")
		return out
	var run = s.make_run()
	if opts.has("mode"):
		run.mode = int(opts.mode)
	if opts.has("heat"):
		run.heat = int(opts.heat)
	if opts.has("style"):
		run.style = StringName(opts.style)
	if opts.has("relic"):
		run.relics = [] if opts.relic == "none" else [StringName(opts.relic)]
		run.relic_at = 99
	s.close()
	out.style = String(run.style)
	var u = game.upgrade
	var visits := [0]
	var on_up := func(): visits[0] += 1
	u.done.connect(on_up)
	var route: String = opts.get("route", {"main": "safe", "back": "greedy"}.get(opts.get("road", "random"), "random"))
	for n in 60:
		if not valid(run, seed):
			break
		# the screens after an upgrade, as main.gd's after_upgrade opens them
		var kind := ""
		if run.reward_due():
			kind = "reward"
			u.open_reward(run, game.look)
		elif run.relic_due():
			kind = "relic"
			u.open_relics(run, game.look)
		elif run.window_due():
			kind = "window"
			u.open_window(run, game.look)
		elif run.map_due():
			var id := pick_node(run, route, rng)
			var at: StringName = run.enter(id)
			rooms_seen[String(at)] = rooms_seen.get(String(at), 0) + 1
			match at:
				&"village":
					kind = "village"
					u.open_village(run, game.look)
				&"tent":
					kind = "tent"
					u.open_tent(run, game.look, run.tent_event())
				&"chest":
					kind = "chest"
					u.open_chest(run, game.look)
				&"physio":
					kind = "physio"
					u.open_physio(run, game.look)
		if kind != "":
			if not mash(u, visits, rng):
				problem(seed, "the %s before match %d finished %d times" % [kind, run.match_no, visits[0]])
				u.close()
				break
			if opts.has("relic"): # only that relic, whatever the map hands out
				run.relics = [] if opts.relic == "none" else [StringName(opts.relic)]
			continue
		if not run.match_pending():
			problem(seed, "nothing to do before match %d" % run.match_no)
			break
		var played: int = run.match_no
		if run.kit_ready(played) and Opponents.pool(played) == "hard" and run.use_kit(played):
			uses[&"spare_kit"] = uses.get(&"spare_kit", 0) + 1
		var tough: bool = run.elites.has(played)
		out.boss = out.boss or run.boss()
		var score := match_for(run, seed, rng)
		out.scores.append("%d-%d" % score)
		out.matches += 1
		var verdict: String = run.finish(score)
		if verdict == "lost" and run.second_chance():
			replays += 1
			out.replays += 1
			continue
		var mg: Array = margins.get(played, [0, 0])
		margins[played] = [mg[0] + score[0] - score[1], mg[1] + 1]
		if tough:
			backs[0] += 1
			backs[1] += 1 if score[0] > score[1] else 0
		if run.leader() != &"":
			var b: Array = bosses.get(run.leader(), [0, 0])
			bosses[run.leader()] = [b[0] + 1, b[1] + (1 if score[0] < score[1] else 0)]
		if score[0] < score[1]:
			lost_in[played] = lost_in.get(played, 0) + 1
		if verdict == "life":
			run.skip()
			continue
		if verdict != "next":
			out.end = verdict
			if verdict == "champions":
				lives_left[0] += run.lives()
				lives_left[1] += 1
			break
		# the free upgrade after every match you do not lose
		u.open(run, game.look)
		if not take_trick(u, run, visits, rng) and not mash(u, visits, rng) or run.match_no != played + 1:
			problem(seed, "the upgrade after match %d went wrong" % played)
			break
		if run.extra_due(): # Rusty Trophy
			u.open_extra(run, game.look)
			visits[0] = 0
			for p in 300:
				if visits[0] > 0:
					break
				u.handle(PRESSES[rng.randi() % PRESSES.size()])
			extras += 1
			if visits[0] != 1 or run.extra_due():
				problem(seed, "the extra upgrade after match %d went wrong" % played)
				break
	u.done.disconnect(on_up)
	var fam := &"none"
	var most := 0
	for f in Tricks.families(run.tricks).keys():
		if Tricks.families(run.tricks)[f] > most:
			most = Tricks.families(run.tricks)[f]
			fam = f
	var te: Array = trick_ends.get(fam, [0, 0])
	trick_ends[fam] = [te[0] + 1, te[1] + (1 if out.end == "champions" else 0)]
	out.squad = run.squad.map(func(id): return String(id))
	if OS.get_cmdline_user_args().has("history") and out.end != "stuck":
		History.record(run, out.end)
	# the boss of the last act is played again until you beat them, for a life each time
	if out.matches - out.replays > Run.LENGTH + run.lives_max() - 1:
		problem(seed, "played %d matches in a season of %d" % [out.matches, Run.LENGTH])
	return out

## Random presses on a screen until it is done. True when it finished exactly once.
func mash(u, visits: Array, rng: RandomNumberGenerator) -> bool:
	visits[0] = 0
	for p in 300:
		if visits[0] > 0:
			break
		u.handle(PRESSES[rng.randi() % PRESSES.size()])
	return visits[0] == 1

## A trick card on offer: take it when it fits (a family it has, an upgrade to II, or its first
## trick), else half the time. True when it took one.
func take_trick(u, run, visits: Array, rng: RandomNumberGenerator) -> bool:
	if opts.get("tricks", "") == "none":
		return false
	for k in u.cards.size():
		var c: Dictionary = u.cards[k]
		if c.get("kind", "") != "trick":
			continue
		var own := Tricks.families(run.tricks)
		if not (run.tricks.is_empty() or run.tricks.has(c.trick) or own.has(Tricks.family(c.trick)) or rng.randf() < .5):
			return false
		visits[0] = 0
		u.pick = k
		u.handle("ok")
		return visits[0] == 1
	return false

## Where to go next on the map. safe: no tough matches, rest when hurt. greedy: tough
## matches (burning first) and chests. random: any, from the run's own dice.
func pick_node(run, route: String, rng: RandomNumberGenerator) -> int:
	var ids: Array = run.reachable()
	if route == "random":
		return ids[rng.randi() % ids.size()]
	var hurt: bool = run.hurt > 0 or not run.injuries.is_empty()
	var order: Array = [&"physio", &"village", &"chest", &"match", &"tent", &"elite"] if route == "safe" else [&"elite", &"chest", &"tent", &"village", &"match", &"physio"]
	if route == "safe" and not hurt:
		order = [&"village", &"chest", &"physio", &"match", &"tent", &"elite"]
	var best: int = ids[0]
	var rank := 99
	for id in ids:
		var n: Dictionary = run.node(id)
		var k: int = order.find(n.kind)
		if k < 0:
			k = 50
		if route == "greedy" and n.burning:
			k = -1
		if k < rank:
			rank = k
			best = id
	return best

func valid(run, seed: int) -> bool:
	var seen := {}
	for id in run.squad:
		seen[id] = true
	var ok: bool = run.squad.size() == 5 and seen.size() == 5 and Roster.find(run.squad[4]).is_keeper()
	for k in 4:
		ok = ok and not Roster.find(run.squad[k]).is_keeper()
	for key in run.raw:
		ok = ok and is_finite(run.raw[key])
	if not ok:
		problem(seed, "the squad or its upgrades went wrong before match %d" % run.match_no)
	return ok

## Plays one match with a scripted player: chase the ball, run at goal, shoot when close,
## pass now and then. Golden goal when level, as in a solo run. Gives up after ten minutes.
func match_for(run, seed: int, rng: RandomNumberGenerator) -> Array:
	var m = Match.new()
	var teams: Array = run.teams()
	m.load_teams(teams[0], teams[1])
	m.new_match()
	m.reset(0)
	m.brain.rhythm = rng.randf() * 10
	var clock := Run.HALF
	var halves := 2
	var shot_ticks := 0
	var hold := 22 # ticks the bot holds this shot
	var lazy := rng.randf_range(0, .3) # how often the bot just stands there
	var t := 0.0
	var trail := {}
	var tricks: Dictionary = run.tricks
	var tiki := Tricks.families(tricks).has(&"tiki")
	var got := [-1, -9.0] # who passed the ball to the player you have now, and when
	var had := -1
	while t < 600:
		t += DT
		clock -= DT * m.clock_rate()
		m.left = maxf(0, clock)
		if clock <= 0:
			if halves == 2:
				halves = 1
				clock = Run.HALF
				m.half_time()
				m.reset(1)
			elif m.score[0] != m.score[1]:
				break
		var actor: int = m.controlled
		var carry: bool = actor == m.owner
		if m.owner != had:
			if m.owner >= 0 and m.owner < 4 and had >= 0 and had < 4:
				got = [had, t]
			had = m.owner
		var aim: Vector2 = Vector2(rng.randf_range(-8, 8), -Pitch.L) if carry else m.ball
		var far: bool = tricks.has(&"long_range") and carry and m.p[actor].y > 15 - Pitch.L and m.p[actor].y < 26 - Pitch.L and rng.randf() < .03
		var fire: bool = carry and (m.p[actor].y < 15 - Pitch.L or shot_ticks > 0 or far)
		var pass_odds: float = float(opts.get("tiki_pass", .015)) if tiki else .006
		var target := -1
		if tricks.has(&"one_two") and carry and got[0] >= 0 and t - got[1] < 1.2 and not fire and rng.randf() < .06:
			target = got[0] # give it straight back
			got = [-1, -9.0]
		var dash := false
		if m.who[actor].special in [&"bone", &"dust"] and carry and m.cd[actor] <= 0 and rng.randf() < .02:
			dash = true # leave it behind for whoever chases
		if tricks.has(&"tongue_shot") and m.who[actor].special == &"tongue" and m.owner != actor and m.cd[actor] <= 0 and m.p[actor].distance_to(m.ball) < 5.5 and m.height < 2:
			aim = m.ball
			dash = true # lick it
		if fire and shot_ticks == 0: # half charged, or (gold=.7: 7 of 10 times) held into the gold
			hold = 35 if rng.randf() < float(opts.get("gold", 0)) else 18
		shot_ticks = shot_ticks + 1 if fire else 0
		var idle := rng.randf() < lazy
		# Close to an opponent on the ball: tap tackle now and then, as a player would.
		var lunge: bool = m.owner >= 5 and m.p[actor].distance_to(m.ball) < 2.4 and rng.randf() < .12
		var slide: bool = lunge and tricks.has(&"shockwave") and m.p[actor].distance_to(m.ball) < 3.2 # a slide, for the Shockwave
		if m.hooks and m.hooks.charged(): # an active relic, used as a player would
			var act: StringName = m.hooks.active()
			if (act == &"magic_sponge" and Sponge.down(m) >= 2) or (act == &"captain_armband" and (m.score[0] < m.score[1] or (halves == 1 and clock < 20))):
				if m.use_relic() != &"":
					uses[act] = uses.get(act, 0) + 1
		m.event = ""
		m.step(DT, {"move": Vector2.ZERO if idle else m.p[actor].direction_to(aim), "sprint": not idle,
			"shoot": (fire and shot_ticks < hold) or (lunge and not slide), "release": shot_ticks == hold, "cross": slide,
			"pass": (rng.randf() < pass_odds or target >= 0) and not fire, "target": target, "skill": dash or rng.randf() < .002})
		if m.boss:
			m.boss.events.clear()
		if not (m.ball.is_finite() and absf(m.ball.x) < Pitch.W + 6 and absf(m.ball.y) < Pitch.L + 8):
			problem(seed, "the ball left the pitch in match %d (%s)" % [run.match_no, m.ball])
			break
		if t > 570 and fmod(t, 1.0) < DT:
			trail["%.0f" % t] = "ball %s h %.1f owner %d ctl %d %s keeper %s ev %s" % [m.ball.round(), m.height, m.owner, m.controlled, m.p[m.controlled].round(), m.p[9].round(), m.event]
		if m.event == "goal":
			if clock <= 0:
				break # golden goal
			m.reset(1 if m.ball.y < 0 else 0)
	if m.hooks:
		for id in m.hooks.tricks:
			trick_games[id] = trick_games.get(id, 0) + 1
			trick_fires[id] = trick_fires.get(id, 0) + m.hooks.fires.get(id, 0)
	if m.hooks:
		for id in run.relics:
			relic_fires[id] = relic_fires.get(id, 0) + m.hooks.fires.get(id, 0)
	length[0] += 1
	length[1] += 1 if t > 2 * Run.HALF + 1 else 0
	length[2] += m.score[0] + m.score[1]
	if t >= 600:
		problem(seed, "match %d never ended (%d-%d)" % [run.match_no, m.score[0], m.score[1]])
		if OS.get_cmdline_user_args().has("trace"):
			print(trail)
	return [m.score[0], m.score[1]]
