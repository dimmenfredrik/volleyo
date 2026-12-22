extends SceneTree
## Every short film behind the pick screens: each character, relic, trick and upgrade has one that
## runs from end to end, the tunnel and the bosses come on, and the screens show the right one.
const Shows = preload("res://shows.gd")
const Reel = preload("res://showreel.gd")
const Roster = preload("res://characters/roster.gd")
const Relics = preload("res://run/relics.gd")
const Tricks = preload("res://run/tricks.gd")
const Upgrades = preload("res://run/upgrades.gd")
const Opponents = preload("res://run/opponents.gd")
const Run = preload("res://run/run.gd")
var failed := 0
var reel

func check(ok: bool, what: String):
	if ok:
		print("PASS  ", what)
	else:
		failed += 1
		printerr("FAIL  ", what)

func _initialize():
	run.call_deferred()

## Plays it once. True when it ends, everyone keeps his place and the script names only who is there.
func runs(key: String, film: Dictionary) -> bool:
	if film.cast.size() != film.path.size():
		return false
	for e in film.do: # nobody is told to do something who is not in it
		if e[1] in ["act", "mood", "stun", "say", "dust", "hop", "fast", "size", "rise", "drop"] and e[2] >= film.cast.size():
			return false
	for p in film.path:
		for k in range(1, p.size()):
			if p[k][0] < p[k - 1][0]:
				return false
	reel.play(StringName(key), film)
	var ends := [0]
	var count := func(): ends[0] += 1
	reel.ended.connect(count)
	for k in int(film.len * 30) + 4:
		reel.step(1 / 30.0)
		for f in reel.figures[reel.id]:
			if not f.position.is_finite():
				return false
	reel.ended.disconnect(count)
	return ends[0] == (0 if film.get("once", false) else 1)

func run():
	reel = Reel.new()
	root.add_child(reel)
	reel.set_process(false)
	var bad := []
	for id in Roster.TABLE.keys() + Roster.BOSSES.keys():
		if not Shows.TONE.has(id) or not runs("who_%s" % id, Shows.who(id)):
			bad.append(id)
	check(bad.is_empty(), "Every character has a film of the special %s" % [bad])
	bad = []
	for id in Relics.TABLE:
		if not runs("relic_%s" % id, Shows.pick({"relic": id})):
			bad.append(id)
	check(bad.is_empty(), "Every relic has a film %s" % [bad])
	bad = []
	for id in Tricks.TABLE:
		if not runs("trick_%s" % id, Shows.pick({"trick": id, "level": 1})):
			bad.append(id)
	for stat in Upgrades.OFFERED:
		if not runs("stat_%s" % stat, Shows.pick({"stat": stat, "rarity": &"rare"})):
			bad.append(stat)
	check(bad.is_empty(), "Every trick and every upgrade has one %s" % [bad])
	check(reel.figures.size() == 1, "Only the film that plays keeps its figures")

	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.title.visible = false
	bad = []
	for no in [4, 8, 12]:
		for seed in 12:
			var r = Run.new(seed, [&"gull", &"troll", &"inky", &"king", &"bucket"])
			r.match_no = no
			if r.leader() == &"":
				continue
			g.intro.live = true
			g.intro.open(r, g.look)
			if not g.intro.coming() or g.intro.crew.size() != 5:
				bad.append([no, seed])
			g.intro.handle("ok")
			if g.intro.coming() or not g.intro.visible: # the first press only skips the entrance
				bad.append([no, seed])
			if absf(g.intro.crew[0].position.x - 300) > 1:
				bad.append([no, seed, "place"])
			g.intro.close()
	check(bad.is_empty(), "A boss comes on, a press skips to the words %s" % [bad])

	var u = g.upgrade
	var r = Run.new(7, [&"gull", &"troll", &"inky", &"king", &"bucket"])
	u.open(r, g.look)
	u.film()
	var first: StringName = u.reel.id
	check(u.reel.visible and String(first).begins_with("card_"), "The card you are on plays behind the cards")
	u.handle("right")
	u.film()
	check(u.reel.id != first, "The next card, another film")
	u.close()
	check(not u.reel.visible, "It stops with the screen")
	u.open_village(r, g.look)
	u.film()
	check(not u.reel.visible, "The village square stays a square")
	u.close()

	g.setup.open(g.look, 42)
	while g.setup.step < 6:
		g.setup.handle("ok")
	check(String(g.setup.reel.id).begins_with("tunnel") and g.setup.reel.figures[g.setup.reel.id].size() == 10, "Ten players in the tunnel before the run")
	for voice in g.sfx.get_children():
		voice.stop()
	g.queue_free()
	reel.queue_free()
	await process_frame
	print("Failures: %d" % failed)
	quit(failed)
