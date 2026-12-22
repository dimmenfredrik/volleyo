# Run from the project directory with godot --headless -s tests/test_relics.gd
# Relics: a keepsake per character. The captain brings one; pick another after a boss.
extends SceneTree
const Run = preload("res://run/run.gd")
const Relics = preload("res://run/relics.gd")
const Roster = preload("res://characters/roster.gd")
const Opponents = preload("res://run/opponents.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize():
	go.call_deferred()

func speed(team: Dictionary, i: int) -> float:
	return team.who[i].speed

func go():
	var all_known := true
	var keepsakes := 0
	for id in Relics.TABLE:
		if Relics.TABLE[id].get("generic", false):
			continue # see tests/test_relic_hooks.gd
		keepsakes += 1
		all_known = all_known and Roster.find(id) != null and Relics.TABLE[id].has("name") and Relics.TABLE[id].has("pitch")
	check(all_known and keepsakes == 12, "Twelve keepsakes, one for each character you can draft")
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	var r = Run.new(4, squad)
	check(r.relics == [&"gull"], "The captain brings their own relic")
	var plain = Run.new(4, squad)
	plain.relics = []
	r.match_no = 2
	plain.match_no = 2
	var a: Array = r.teams()
	var b: Array = plain.teams()
	check(is_equal_approx(speed(a[0], 1), speed(b[0], 1)) and a[0].rules.get("relics") == [&"gull"], "Gull's Feather works in the match, not on the numbers")
	var heat := Relics.mods([&"chilli"], &"heat")
	check(heat.size() == 2 and Relics.mods([&"chilli"], &"").size() == 1, "In the heat the Hot Sauce gives more")
	var troll = Run.new(4, [&"troll", &"gull", &"inky", &"king", &"bucket"])
	troll.match_no = 2
	var t: Array = troll.teams()
	troll.relics = []
	var t0: Array = troll.teams()
	check(t[0].rules.get("tackle_stun", 1.0) > t0[0].rules.get("tackle_stun", 1.0) and t[1].rules == t0[1].rules, "Mossy Boulder makes your tackles count, and only yours")
	var spy := Relics.rules([&"platypus"])
	check(spy[1].get("cpu_aim", 1.0) < 1.0 and spy[0].is_empty(), "Spy Shades work on them, not you")
	r.match_no = Run.ACT + 1
	check(r.relic_due() and r.window_due(), "After a boss a relic comes before the transfer window")
	var offer: Array = r.relic_offer()
	var fine := offer.size() == 3
	for c in offer:
		fine = fine and c.kind == "relic" and not c.relic in r.relics
	check(fine, "Three relics you do not have yet")
	var twin = Run.new(4, squad)
	twin.match_no = r.match_no
	check(offer == twin.relic_offer(), "The same three for the same seed")
	r.take_relic(offer[0].relic)
	check(not r.relic_due() and r.relics.size() == 2 and r.window_due(), "Take one, then the window opens")
	# The screen, as main.gd opens it
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	var run = Run.new(9, squad)
	run.match_no = Run.ACT + 1
	game.run = run
	game.after_upgrade()
	var u = game.upgrade
	check(u.visible and u.relic and u.cards.size() == 3, "After a boss the relic screen opens")
	u.handle("right")
	var want: StringName = u.card().relic
	u.handle("ok")
	check(want in run.relics and run.relic_at == run.match_no, "Right and A take the relic")
	check(u.visible and u.window and not u.relic, "Then the transfer window")
	game.upgrade.close()
	await tiers(game)
	print("Failures: %d" % failed)
	quit(failed)

## Rare and boss relics: the offer, what they cost and what they do between matches.
func tiers(game):
	var squad := [&"gull", &"troll", &"inky", &"king", &"bucket"]
	check(Relics.tier(&"rare").size() == 8 and Relics.tier(&"boss").size() == 6, "Eight rare relics and six boss relics from the start")
	check(Relics.rarity(&"skull") == &"common" and Relics.rarity(&"magic_sponge") == &"rare" and Relics.rarity(&"golden_boot") == &"boss", "Every relic has a rarity, common by default")
	var all_three := true
	for seed in 20:
		var o: Array = Relics.offer(seed, squad, [&"gull"])
		all_three = all_three and o.size() == 3 and Relics.rarity(o[0]) == &"common" and Relics.rarity(o[1]) == &"rare" and Relics.rarity(o[2]) == &"boss"
	check(all_three, "After a boss: one common, one rare, one boss relic")
	var rares: Array = Relics.offer(5, squad, [&"gull", &"rabbit_foot"], &"rare")
	check(rares.size() == 3 and rares.all(func(id): return Relics.rarity(id) == &"rare" and id != &"rabbit_foot"), "A rare-only offer: three rares you do not have")
	var short: Array = Relics.offer(5, squad, Relics.tier(&"rare").slice(2), &"rare")
	check(short.size() == 3 and Relics.rarity(short[2]) == &"common", "Too few rares left: topped up with a common")
	var r = Run.new(4, squad)
	r.match_no = 4
	var reward: Array = r.rare_reward()
	check(reward.size() == 3 and reward.all(func(c): return c.kind == "relic" and Relics.rarity(c.relic) == &"rare"), "Run.rare_reward(): three rare relic cards")
	var again = Run.new(4, squad)
	again.match_no = 4
	check(reward == again.rare_reward(), "Same seed and match, same three")

	# Costs.
	check(r.cost(&"skull").kind == "free" and r.cost(&"skull").text == "Free", "A common relic is free")
	check(r.cost(&"magic_sponge").kind == "free", "A rare relic is free when you have no upgrades")
	r.take({"stat": &"speed", "rarity": &"common"}, &"gull")
	r.star({"stat": &"shot_power", "rarity": &"epic"}, &"troll")
	var price: Dictionary = r.cost(&"magic_sponge")
	check(price.kind == "upgrade" and price.text == "Give up: Troll's Shot Power upgrade", "A rare relic costs the last upgrade you took, by name")
	var before: float = r.bonus(&"gull", &"speed")
	r.take_relic(&"magic_sponge")
	check(&"magic_sponge" in r.relics and r.bonus(&"troll", &"shot_power") == 0.0 and r.bonus(&"gull", &"speed") == before, "Paid: that upgrade is gone, the others stay")
	check(r.cost(&"rabbit_foot").text == "Give up: Gull's Movement Speed upgrade", "Then the one before it is next")
	var boss: Dictionary = r.cost(&"golden_boot")
	var leaving: StringName = r.squad[boss.out]
	check(boss.kind == "swap" and boss.out in [1, 2, 3] and not boss.in in r.squad and Roster.find(leaving).display_name in boss.text, "A boss relic costs one of your five, named on the card")
	r.take_relic(&"golden_boot")
	check(not leaving in r.squad and boss.in in r.squad and r.squad[0] == &"gull" and r.squad[4] == &"bucket" and r.squad.size() == 5, "Paid: they leave, a new player joins; captain and keeper stay")

	# Golden Boot: harder shots, wilder passes.
	var plain = Run.new(4, squad)
	plain.match_no = 2
	var gold = Run.new(4, squad)
	gold.match_no = 2
	gold.relics = [&"golden_boot"]
	var a: Array = plain.teams()
	var b: Array = gold.teams()
	check(is_equal_approx(b[0].who[1].shot, a[0].who[1].shot * 1.25) and b[0].rules.get("pass_wild", 0.0) > 0 and not a[0].rules.has("pass_wild"), "Golden Boot: shots 25 % harder, passes wild")
	var straight := pass_miss(a)
	var wild := pass_miss(b)
	check(straight < .01 and wild > .5, "Passes really go astray with the boot (%.2f m against %.2f m)" % [wild, straight])
	check(pass_miss(b) == wild, "...and the same way every time")

	# Lucky Rabbit's Foot.
	var foot = Run.new(4, squad, &"sunday_league", 2) # Hardcore: one life, so a loss ends the run
	foot.relics = [&"rabbit_foot"]
	foot.match_no = 2
	var foe: String = foot.opponent().name
	var sky: StringName = foot.weather()
	check(foot.finish([1, 3]) == "lost" and foot.replay_due(), "Lost with the foot: a replay is due")
	check(foot.second_chance() and foot.match_no == 2 and foot.results.is_empty() and foot.opponent().name == foe and foot.weather() == sky, "The same match again: same team, same weather, the loss is gone")
	check(foot.finish([1, 2]) == "lost" and not foot.second_chance(), "Only once per run")
	var both = Run.new(4, squad)
	both.relics = [&"rabbit_foot", &"rusty_trophy"]
	both.finish([0, 1])
	check(both.no_second_chance() and not both.replay_due() and not both.second_chance(), "Rusty Trophy: no second chance, not even the foot")
	var team = Run.new(4, squad)
	team.solo = false
	team.relics = [&"rusty_trophy"]
	check(team.finish([0, 1]) == "lost", "...and in a season with friends a loss ends it too")

	# Rusty Trophy: an extra upgrade after a win.
	var cup = Run.new(4, squad)
	cup.relics = [&"rusty_trophy"]
	check(cup.finish([3, 1]) == "next" and cup.extra_due(), "A win with the trophy: an extra upgrade is due")
	var extra: Array = cup.extra_offer()
	check(extra.size() == 3 and extra != cup.offer(), "Three other cards")
	cup.take(cup.offer()[0], &"gull")
	cup.take_extra(extra[0], &"troll" if extra[0].stat != &"keeping" else &"bucket")
	check(not cup.extra_due() and cup.match_no == 2 and cup.taken.size() == 2, "Taken: one extra card, still match 2")
	cup.finish([1, 1])
	check(not cup.extra_due(), "A draw gives nothing extra")

	# Photocopier: every upgrade and every injury counts double.
	var copy = Run.new(4, squad)
	copy.add(&"troll", &"speed", &"common")
	copy.add(&"inky", &"speed", &"common", -1)
	var once: Array = copy.teams()
	copy.relics = [&"photocopier"]
	var more: Array = copy.teams()
	check(speed(more[0], 1) > speed(once[0], 1) and speed(more[0], 2) < speed(once[0], 2) and is_equal_approx(copy.bonus(&"troll", &"speed"), Run.Stats.step_of(&"speed", &"common")), "Photocopier: upgrades and injuries both count for more, the cards stay the same")
	check(more[1].rules.cpu_shot > once[1].rules.get("cpu_shot", 1.0), "...and their shots are harder")

	# Chewed Die: three new cards, once after every match.
	var die = Run.new(4, squad)
	check(not die.roll(), "No die, no roll")
	die.relics = [&"chewed_die"]
	var cards: Array = die.offer()
	check(die.roll() and die.offer() != cards and die.offer() == die.offer() and not die.roll(), "Chewed Die: three other cards, once")
	die.take(die.offer()[0], &"gull" if die.offer()[0].stat != &"keeping" else &"bucket")
	check(die.die_ready(), "...and again after the next match")

	# First-aid Tin: every injury at once, and a double massage.
	var tin = Run.new(4, squad)
	tin.relics = [&"first_aid"]
	tin.add(&"troll", &"speed", &"rare", -1)
	tin.add(&"inky", &"shot_power", &"rare", -1)
	tin.treat(tin.physio_offer()[0])
	check(tin.injuries.is_empty() and is_zero_approx(tin.bonus(&"troll", &"speed")) and is_zero_approx(tin.bonus(&"inky", &"shot_power")), "First-aid Tin: both injuries mended in one visit")
	tin.treat(tin.physio_offer()[0])
	check(is_equal_approx(tin.bonus(&"troll", &"speed"), 2 * Run.Stats.step_of(&"speed", &"common")), "...and a massage counts double")

	# Spare Kit.
	var kit = Run.new(4, squad)
	kit.relics = [&"spare_kit"]
	kit.match_no = 5
	var planned: Dictionary = kit.opponent()
	check(kit.kit_ready(5) and kit.use_kit(5), "The Spare Kit swaps the next team")
	var now: Dictionary = kit.opponent()
	check(now.name != planned.name and now.pool == planned.pool and Opponents.locals(4, 5).any(func(t): return t.name == now.name), "Another team of the same pool")
	check(not kit.kit_ready(6) and not kit.use_kit(6), "Once per run")
	check(not Run.new(4, squad).kit_ready(5), "Without the kit, nothing to swap")
	var final = Run.new(4, squad)
	final.relics = [&"spare_kit"]
	check(not final.kit_ready(Run.LENGTH), "The final has only one team: no swap")

	# On the screens: rarity sounds, pay and take, the Spare Kit key.
	var heard := []
	var u = game.upgrade
	var listen := func(cue): heard.append(cue)
	u.sound.connect(listen)
	var run = Run.new(9, squad)
	run.match_no = Run.ACT + 1
	run.take({"stat": &"speed", "rarity": &"common"}, &"gull")
	run.match_no = Run.ACT + 1
	u.open_relics(run, game.look)
	check(heard == ["relic_boss"], "A boss card on show: the boss sound when the screen opens")
	heard.clear()
	u.handle("right")
	check(heard == ["relic_rare"], "Browsing to the rare card: the rare sound")
	heard.clear()
	var want: StringName = u.card().relic
	u.handle("ok")
	check(want in run.relics and heard == ["pay", "relic_pick"] and run.bonus(&"gull", &"speed") == 0.0, "Pay and take it: the upgrade is paid, with sounds")
	u.close()
	var spare = Run.new(9, squad)
	spare.relics = [&"spare_kit"]
	spare.match_no = Run.ACT
	u.open(spare, game.look)
	var was: String = spare.opponent_for(Run.ACT + 1).name
	check(u.handle("relic") and spare.opponent_for(Run.ACT + 1).name != was, "On the upgrade screen the relic key swaps the next team")
	check(not u.handle("relic"), "...once")
	u.close()
	spare.relics = [&"chewed_die", &"spare_kit"]
	u.open(spare, game.look)
	var three: Array = u.cards.duplicate()
	check(u.handle("relic") and u.cards != three and not u.can_roll(), "With the die it rolls new cards first")
	u.close()
	u.sound.disconnect(listen)
	game.queue_free()
	await process_frame

## How far off target a pass from slot 1 to slot 2 lands, on average over a few spots.
func pass_miss(teams: Array) -> float:
	var Match = load("res://match.gd")
	var miss := 0.0
	for k in 8:
		var m = Match.new()
		m.load_teams(teams[0], teams[1])
		m.new_match()
		m.reset(0)
		m.p[1] = Vector2(-6 + k, 10)
		m.p[2] = Vector2(6, -2 + k * .5)
		m.v[2] = Vector2.ZERO
		m.ball = m.p[1]
		m.owner = 1
		m.launch(1, {"target": 2}, false, false)
		var to: Vector2 = m.p[2] - m.ball
		miss += absf(to.normalized().angle_to(m.bv.normalized())) * to.length()
	return miss / 8
