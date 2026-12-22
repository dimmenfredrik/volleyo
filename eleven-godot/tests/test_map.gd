# Run from the project directory with godot --headless -s tests/test_map.gd
# The season map of a solo run (run/map.gd), lives, and the rooms on the map.
extends SceneTree
const Run = preload("res://run/run.gd")
const Map = preload("res://run/map.gd")
const Opponents = preload("res://run/opponents.gd")
const History = preload("res://run/history.gd")
const SQUAD := [&"gull", &"troll", &"inky", &"king", &"bucket"]
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func make(seed: int, heat := 0) -> Dictionary:
	return Map.make(seed, heat, Run.LENGTH, Run.ACT)

func go():
	maps()
	lives()
	rooms()
	await screens()
	print("Failures: %d" % failed)
	quit(failed)

## Walks up the map at random, a few dozen times: there are too many routes to try them all.
func some_routes(mp: Dictionary, sd: int) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = sd
	var out := []
	for k in 40:
		var ids: Array = mp.rows[0]
		var route := []
		while not ids.is_empty():
			route.append(ids[dice.randi() % ids.size()])
			ids = mp.nodes[route[-1]].next
		out.append(route)
	return out

func maps():
	var same := true
	for sd in 30:
		same = same and var_to_str(make(sd)) == var_to_str(make(sd))
	check(same, "Same seed, same map")
	check(var_to_str(make(1)) != var_to_str(make(2)), "Another seed, another map")
	var counts := true
	var in_order := true
	var choice := true
	var crossing := 0
	var fixed := true
	var linked := true
	var floors := true
	for sd in 60:
		var mp := make(sd, sd % 6)
		floors = floors and mp.plan.size() == 25
		var routes: Array = some_routes(mp, sd)
		var ways := {}
		for route in routes:
			ways[route] = true
		choice = choice and ways.size() >= 4
		for route in routes:
			var numbers: Array = route.filter(func(id): return Map.is_match(mp.nodes[id].kind)).map(func(id): return mp.nodes[id].match)
			counts = counts and numbers.size() == Run.LENGTH
			in_order = in_order and numbers == range(1, Run.LENGTH + 1)
		for r in mp.plan.size() - 1:
			var edges := []
			for id in mp.rows[r]:
				for k in mp.nodes[id].next:
					edges.append([mp.nodes[id].col, mp.nodes[k].col])
			for i in edges.size():
				for j in range(i + 1, edges.size()):
					if Map.crosses(edges[i], edges[j]):
						crossing += 1
		var plan: Array = mp.plan
		fixed = fixed and mp.rows[0].all(func(id): return mp.nodes[id].kind == &"match")
		for a in 3:
			var top := a * 8 + 7
			fixed = fixed and mp.rows[top - 1].all(func(id): return mp.nodes[id].kind == (&"chest" if a < 2 else &"physio"))
			fixed = fixed and plan[top] == &"boss" and mp.rows[top].size() == 1 and mp.nodes[mp.rows[top][0]].match == Run.ACT * (a + 1)
		fixed = fixed and mp.nodes[mp.rows[-2][0]].next == [mp.rows[-1][0]]
		fixed = fixed and mp.rows[-1].size() == 1 and mp.nodes[mp.rows[-1][0]].kind == &"final"
		fixed = fixed and Opponents.pick(sd, mp.nodes[mp.rows[-1][0]].match).has("boss")
		for n in mp.nodes:
			linked = linked and (n.row == mp.plan.size() - 1 or not n.next.is_empty()) and (n.row == 0 or not n.prev.is_empty())
			linked = linked and n.next.all(func(k): return mp.nodes[k].row == n.row + 1)
	check(floors, "Eight floors in every act, warm-up at the bottom, and the final above them all")
	check(counts, "Every route plays exactly %d matches" % Run.LENGTH)
	check(in_order, "Every route plays match 1, 2, 3 ... in order")
	check(choice, "Paths split and merge: at least four routes on every map")
	check(crossing == 0, "No two paths cross (%d crossings in 60 maps)" % crossing)
	check(fixed, "Fixed floors: a warm-up match first, a chest before the bosses of act 1 and 2, a physio before the last, and then the final")
	check(linked, "Every node leads up one floor, and every node but the first floor has a way in")
	# Heat
	var more := true
	var sum := [0, 0]
	var burn := true
	var shape := true
	for sd in 60:
		var cold := make(sd, 0)
		var hot := make(sd, 5)
		var a: int = cold.nodes.filter(func(n): return n.kind == &"elite").size()
		var b: int = hot.nodes.filter(func(n): return n.kind == &"elite").size()
		sum[0] += a
		sum[1] += b
		more = more and b >= a and a >= 1
		shape = shape and cold.rows == hot.rows
		burn = burn and make(sd, 2).nodes.all(func(n): return not n.burning) and make(sd, 3).nodes.filter(func(n): return n.burning).size() == 1
		burn = burn and make(sd, 3).nodes.all(func(n): return not n.burning or n.kind == &"elite")
		for r in hot.plan.size():
			if hot.plan[r] == &"match":
				more = more and hot.rows[r].any(func(id): return hot.nodes[id].kind == &"match")
	check(shape, "Heat keeps the same paths")
	check(more and sum[1] > sum[0] * 1.4, "Heat turns matches into tough ones (%d at Heat 0, %d at Heat 5 in 60 maps), always one plain match a floor" % sum)
	check(burn, "From Heat 3 exactly one tough match is burning")
	var elite_row := true
	for sd in 60:
		var mp := make(sd, 5)
		elite_row = elite_row and mp.rows[0].all(func(id): return mp.nodes[id].kind == &"match")
	check(elite_row, "The warm-up is never a tough match")

func lives():
	var want := [3, 2, 1]
	var ok := true
	for mode in 3:
		ok = ok and Run.new(1, SQUAD, &"sunday_league", mode).lives() == want[mode]
	check(ok, "Lives: Baby 3, Normal 2, Hardcore 1")
	var r := Run.new(7, SQUAD, &"sunday_league", 1)
	check(r.map_due() and r.reachable() == r.map().rows[0], "A solo run starts on the map, at the first floor")
	var first: int = r.reachable()[0]
	check(r.enter(first) == &"match" and r.match_pending() and not r.map_due(), "Walk to a match: it waits to be played")
	check(r.finish([0, 2]) == "life" and r.lives() == 1, "A loss with a life left goes on, one life less")
	r.skip()
	check(r.match_no == 2 and r.map_due() and r.reachable() == r.node().next, "Then on to the next floor, no upgrade")
	r.enter(r.reachable()[0])
	r.enter(r.reachable()[0]) # the match after the stop
	check(r.finish([1, 1]) == "next" and r.lives() == 1, "A draw costs nothing")
	r.match_no += 1
	r.enter(r.reachable()[0])
	r.enter(r.reachable()[0]) # match three
	r.finish([1, 1])
	r.match_no += 1
	r.enter(r.reachable()[0])
	r.enter(r.reachable()[0]) # the chest
	r.enter(r.reachable()[0]) # the boss
	check(r.node().kind == &"boss" and r.finish([0, 1]) == "lost", "The last life gone: the run is over")
	var hard := Run.new(7, SQUAD, &"sunday_league", 2)
	hard.enter(hard.reachable()[0])
	check(hard.finish([0, 1]) == "lost", "Hardcore: one loss and the run is over")
	var rusty := Run.new(7, SQUAD, &"sunday_league", 0)
	rusty.relics.append(&"rusty_trophy")
	rusty.enter(rusty.reachable()[0])
	check(rusty.finish([0, 1]) == "lost" and not rusty.second_chance(), "Rusty Trophy: one loss ends the run, lives or not")
	var foot := Run.new(7, SQUAD, &"sunday_league", 2)
	foot.relics.append(&"rabbit_foot")
	foot.enter(foot.reachable()[0])
	check(foot.finish([0, 1]) == "lost" and foot.second_chance() and foot.lives() == 1 and foot.match_pending(), "Lucky Rabbit's Foot: the last life comes back and the match is played again")
	var lobby := Run.new(7, SQUAD)
	lobby.solo = false
	check(not lobby.map_due() and lobby.finish([0, 3]) == "next", "Multiplayer has no map and no lives")
	var entry: Dictionary = History.entry(r, "lost")
	check(entry.lives == 0 and entry.lives_max == 2 and entry.route.size() == r.route.size() and entry.route[0] == "match", "The history keeps the lives and the route")

## Walks a run to the first node of this kind it can reach, playing every match as a win.
func walk_to(r, kind: StringName) -> bool:
	for step in 30:
		var ids: Array = r.reachable()
		if ids.is_empty():
			return false
		var want: Array = ids.filter(func(id): return r.node(id).kind == kind)
		var id: int = want[0] if not want.is_empty() else ids[0]
		r.enter(id)
		if r.node().kind == kind:
			return true
		if r.match_pending():
			r.finish([3, 0])
			r.pending = ""
			r.match_no += 1
	return false

func rooms():
	# A tough match: a hard team, and a rare relic when you win.
	var found := false
	for sd in 40:
		var r := Run.new(sd, SQUAD, &"sunday_league", 1, 0, 5)
		if not walk_to(r, &"elite"):
			continue
		found = true
		var foe: Dictionary = r.opponent()
		check(foe.pool == "back" and Opponents.GROUNDS[r.venue()].teams.any(func(t): return t.name == foe.name), "A tough match is against a team that belongs on the ground")
		check(r.finish([2, 1]) == "next" and r.reward_due(), "Win it and a relic is owed")
		var cards: Array = r.rare_reward()
		r.take_relic(cards[0].relic)
		r.pending = ""
		check(cards.size() == 3 and cards[0].relic in r.relics and not r.reward_due(), "Three rare relics to pick from, and the one you take is yours")
		break
	check(found, "Some map has a tough match you can walk to")
	var burned := false
	for sd in 80:
		var mp := make(sd, 3)
		var hot: Array = mp.nodes.filter(func(n): return n.burning)
		if hot.is_empty():
			continue
		var r := Run.new(sd, SQUAD, &"sunday_league", 1, 0, 3)
		var team: Dictionary = r.foe_at(hot[0].id)
		var plain: Dictionary = r.tough(hot[0].match)
		burned = team.get("burning", false) and team.cpu.pace > plain.cpu.pace and team.cpu.cpu_reflex > plain.cpu.cpu_reflex
		break
	check(burned, "A burning tough match is sharper than a plain one")
	# The final is the same however you got there, and sharper than its team on paper
	var aims := []
	for won in 3:
		var f := Run.new(7, SQUAD, &"sunday_league", 1)
		f.match_no = Run.LENGTH
		f.tough_won = won
		aims.append(f.teams()[1].rules.get("cpu_aim", 1.0))
	var paper := Run.new(7, SQUAD, &"sunday_league", 1)
	paper.match_no = Run.LENGTH
	paper.solo = false
	check(aims[0] == aims[1] and aims[1] == aims[2] and aims[0] > paper.teams()[1].rules.get("cpu_aim", 1.0), "The final does not change with your route, and it is the sharpest team")
	var w := Run.new(7, SQUAD, &"sunday_league", 1)
	w.match_no = 2
	w.elites[2] = "elite"
	w.finish([3, 1])
	check(w.tough_won == 1, "A won tough match counts for the final")
	# The physio
	var p := Run.new(3, SQUAD, &"sunday_league", 1)
	check(p.physio_offer().size() == 1 and p.physio_offer()[0].kind == "camp", "Nothing to mend: the physio gives a massage")
	p.hurt = 1
	p.add(&"troll", &"speed", &"rare", -1)
	var offer: Array = p.physio_offer()
	check(offer.map(func(c): return c.kind) == ["treat"], "Hurt and injured: the physio treats, it never gives a life back")
	p.treat(offer[0])
	check(p.bonus(&"troll", &"speed") == 0.0 and p.injuries.is_empty() and p.lives() == 1, "Treatment takes the curse away, the life stays lost")
	check(p.physio_offer()[0].kind == "camp", "Hurt but not injured: just a massage")
	# The tent
	var kinds := {}
	var same := true
	for sd in 120:
		var t := Run.new(sd, SQUAD)
		t.enter(t.reachable()[0])
		t.finish([2, 0])
		t.match_no = 2
		t.enter(t.reachable()[0])
		var ev: Dictionary = t.tent_event()
		same = same and ev == t.tent_event()
		kinds[ev.event] = true
		var before: Dictionary = t.raw.duplicate()
		t.tent(ev)
		match ev.event:
			"gift": same = same and t.bonus(ev.who, ev.stat) > before.get("%s|%s" % [ev.who, ev.stat], 0.0)
			"trap": same = same and t.injuries.size() == 1
			"ambush": same = same and t.ambush
			"relic": same = same and ev.relic in t.relics
	check(same, "A tent does the same for the same seed, and does what its card says")
	check(kinds.size() == 5, "All five tent events turn up (%s)" % ", ".join(kinds.keys()))
	var amb := Run.new(5, SQUAD)
	amb.enter(amb.reachable()[0])
	amb.finish([1, 0])
	amb.match_no = 2
	amb.enter(amb.reachable()[0])
	amb.tent({"event": "ambush"})
	var next_match: int = amb.reachable()[0]
	amb.enter(next_match)
	check(amb.opponent().pool == "back" and not amb.ambush, "An ambush makes the next match a tough one")
	# The chest
	var c := Run.new(11, SQUAD)
	walk_to(c, &"chest")
	var chest: Array = c.chest_offer()
	check(c.node().kind == &"chest" and chest.size() == 3 and chest.all(func(o): return o.kind == "relic" and not o.relic in c.relics), "A chest before the boss offers three relics you do not have")

func screens():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	game.select.visible = false
	game.run = Run.new(21, SQUAD, &"sunday_league", 1)
	game.open_map()
	var ms = game.map_screen
	check(ms.visible and game.menu() == ms, "The map opens as the screen with the controls")
	var before: int = ms.picked()
	var many: bool = ms.choices().size() > 1
	ms.handle("right")
	check(not many or ms.picked() != before, "Right picks another node you can reach")
	var id: int = ms.picked()
	ms.handle("ok")
	check(ms.going == id and ms.visible, "Enter inks the step first")
	ms.settle()
	check(not ms.visible and game.run.at == id and game.state == "count", "Then the match on that node starts")
	check(game.hud.lives == 2 and game.hud.lives_max == 2, "The scoreboard shows the lives")
	game.m.score = [0, 1]
	game.full_time()
	check(game.verdict == "life" and game.hud.run_end == "life" and game.run.lives() == 1, "A loss with a life left: LIFE LOST, the run goes on")
	game.go_on()
	check(ms.visible and game.run.match_no == 2 and not game.upgrade.visible, "No upgrade after a loss: back to the map")
	ms.handle("ok")
	ms.settle()
	var kind: StringName = game.run.node().kind
	check(game.upgrade.visible and game.upgrade.room in ["", "physio", "tent"] and kind in [&"village", &"tent", &"physio"], "A stop opens its room (%s)" % kind)
	for k in 6:
		if not game.upgrade.visible:
			break
		game.upgrade.handle("ok")
	check(ms.visible and not game.upgrade.visible, "Done there: back to the map")
	ms.handle("ok")
	ms.settle()
	check(game.state == "count" and game.run.match_pending() and game.run.match_no == 2, "Then match two")
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
