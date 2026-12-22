extends SceneTree
## Hammers every pick screen with random presses, as a player mashing a controller would,
## and checks that no screen ever gives more than it should. Slay the Spire 2 had a bug where
## arrow keys picked more cards than allowed; this guards against the same kind of thing.
const Run = preload("res://run/run.gd")
const Roster = preload("res://characters/roster.gd")
const Stats = preload("res://run/stats.gd")
const PRESSES := ["left","right","up","down","ok","ok","ok","back"]
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	upgrades(game, rng)
	setup(game, rng)
	title(game, rng)
	print("Failures: %d" % failed)
	quit(failed)

func upgrades(game, rng: RandomNumberGenerator):
	var u = game.upgrade
	for c in u.done.get_connections():
		u.done.disconnect(c.callable)
	var dones := [0]
	u.done.connect(func(): dones[0] += 1)
	var once := true
	var fair := true
	var whole := true
	var ends := true
	for k in 300:
		var r = Run.new(k, [&"gull", &"troll", &"inky", &"king", &"bucket"])
		r.match_no = 1 + k % 12
		var before: Dictionary = r.raw.duplicate()
		dones[0] = 0
		match k % 5:
			0: u.open(r, game.look)
			1: u.open_window(r, game.look)
			2: u.open_village(r, game.look)
			3: u.open_physio(r, game.look)
			4: u.open_relics(r, game.look)
		for p in 60:
			u.handle(PRESSES[rng.randi() % PRESSES.size()])
		once = once and dones[0] <= 1
		# whoever got something must be allowed to have it
		for key in r.raw:
			if r.raw[key] != before.get(key, 0.0):
				var parts: PackedStringArray = key.split("|")
				var def = Roster.find(StringName(parts[0]))
				if r.raw[key] > before.get(key, 0.0) and not Stats.eligible(StringName(parts[1]), def):
					fair = false
		var seen := {}
		for id in r.squad:
			seen[id] = true
		whole = whole and r.squad.size() == 5 and seen.size() == 5 and r.squad[0] == &"gull" and r.squad[4] == &"bucket"
		ends = ends and r.match_no <= 2 + k % 12
	check(once, "300 upgrade, window, village, physio and relic screens mashed: each finishes at most once")
	check(fair, "No card ever lands on someone who may not have it (keepers keep keeper cards only)")
	check(whole, "The squad stays five different players, with the captain and keeper in place")
	check(ends, "No screen moves the season on by more than one match")
	# Even if the cursor were forced onto someone who may not have the card, nothing is given.
	var r = Run.new(1, [&"gull", &"troll", &"inky", &"king", &"bucket"])
	u.open(r, game.look)
	u.cards = [{"stat": &"speed", "rarity": &"common"}]
	u.pick = 0
	u.handle("ok")
	u.who = 4 # the keeper
	var raw: Dictionary = r.raw.duplicate()
	u.handle("ok")
	check(u.visible and u.step == 1 and r.raw == raw, "OK on someone who may not have the card does nothing")

func setup(game, rng: RandomNumberGenerator):
	var s = game.setup
	for c in s.done.get_connections():
		s.done.disconnect(c.callable)
	for c in s.back.get_connections():
		s.back.disconnect(c.callable)
	var dones := [0]
	s.done.connect(func(): dones[0] += 1)
	var clean := true
	var finished := 0
	for k in 60:
		dones[0] = 0
		s.open(game.look, 100 + k)
		for p in 200:
			if dones[0] > 0:
				break
			s.handle(PRESSES[rng.randi() % PRESSES.size()] if rng.randf() < .9 else "reroll")
		if dones[0] > 0:
			finished += 1
			var squad: Array = [s.captain] + s.signed + [s.keeper]
			var seen := {}
			for id in squad:
				seen[id] = true
			clean = clean and s.signed.size() == 3 and seen.size() == 5 and Roster.find(s.keeper).is_keeper() and not Roster.find(s.captain).is_keeper()
		clean = clean and s.rerolls >= 0 and s.signed.size() <= 3
		s.close()
	check(finished > 20, "Random presses get through the run setup (%d of 60)" % finished)
	check(clean, "The setup always ends with one captain, three different signings and a keeper")

func title(game, rng: RandomNumberGenerator):
	var t = game.title
	for c in t.chosen.get_connections():
		t.chosen.disconnect(c.callable)
	var picks := [0]
	t.chosen.connect(func(item): if item != "controls": picks[0] += 1; t.close())
	var once := true
	for k in 50:
		picks[0] = 0
		t.open(game.look)
		for p in 30:
			t.handle(PRESSES[rng.randi() % PRESSES.size()])
		once = once and picks[0] <= 1
	check(once, "Mashing the start screen never starts two things at once")
