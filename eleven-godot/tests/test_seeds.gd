# Run from the project directory with godot --headless -s tests/test_seeds.gd
# Stable seeds: a seed gives the same run today and after new content is added.
extends SceneTree
const Draft = preload("res://run/draft.gd")
const Run = preload("res://run/run.gd")
const Opponents = preload("res://run/opponents.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func order(list: Array, seed: int) -> Array:
	return Draft.shuffled(list, Draft.dice(seed, "test"))

func _init():
	var pool := Draft.outfield()
	var same := true
	var whole := true
	var kept := true
	var moved := 0
	for seed in 200:
		var a := order(pool, seed)
		same = same and a == order(pool, seed)
		var sorted_a := a.duplicate()
		sorted_a.sort()
		var sorted_pool := pool.duplicate()
		sorted_pool.sort()
		whole = whole and sorted_a == sorted_pool
		# A new character joins: everyone else keeps their order around it.
		var bigger := order(pool + [&"newcomer"], seed)
		bigger.erase(&"newcomer")
		kept = kept and bigger == a
		# And it does not matter where in the list it was added, or how the list was ordered.
		var front := order([&"newcomer"] + pool, seed)
		front.erase(&"newcomer")
		var back := pool.duplicate()
		back.reverse()
		kept = kept and front == a and order(back, seed) == a
		moved += 1 if a[0] != order(pool, seed + 1)[0] else 0
	check(same, "The same seed always shuffles the same way")
	check(whole, "A shuffle keeps every item, once")
	check(kept, "A new character leaves everyone else's order alone, wherever it is added")
	check(moved > 150, "Different seeds give different orders (%d of 200 change the first pick)" % moved)
	var firsts := {}
	for seed in 2000:
		var f = order(pool, seed)[0]
		firsts[f] = firsts.get(f, 0) + 1
	var fair := firsts.size() == pool.size()
	for id in firsts:
		fair = fair and firsts[id] > 2000 / pool.size() / 2
	check(fair, "Every character comes first now and then: the shuffle is fair")
	# Rolls after a shuffle stay in step, whatever the size of the list.
	var d1 := Draft.dice(5, "x")
	var d2 := Draft.dice(5, "x")
	Draft.shuffled(pool, d1)
	Draft.shuffled(pool + [&"newcomer", &"another"], d2)
	check(d1.randi() == d2.randi(), "A shuffle takes one roll, so the next roll on the same dice is unchanged")
	var r := Run.new(77, [&"gull", &"troll", &"inky", &"king", &"bucket"])
	check(Opponents.pick(77, 2) == Opponents.pick(77, 2) and r.window_offer() == Run.new(77, r.squad).window_offer() and r.weather(3) == Run.new(77).weather(3), "Opponents, the window and the weather follow the seed")
	print("Failures: %d" % failed)
	quit(failed)
