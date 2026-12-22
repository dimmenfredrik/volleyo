# Run from the project directory with godot --headless -s tests/test_places.gd
# The stops on the season map: each plays its scene, a press moves it on, and what you get is
# exactly what the rules say, once.
extends SceneTree
const Run = preload("res://run/run.gd")
const Places = preload("res://places.gd")
const SQUAD := [&"gull", &"king", &"skull", &"hound", &"bucket"]
var failed := 0
var game
var u
var left := 0

func check(ok: bool, what: String):
	print("PASS  " if ok else "FAIL  ", what)
	failed += 0 if ok else 1

func _initialize():
	go.call_deferred()

## Lets the scene play for a while.
func play(seconds: float):
	for i in int(seconds * 30):
		u._process(1.0 / 30)
		u.place._process(1.0 / 30)

func fresh():
	var r = Run.new(21, SQUAD, &"tiki_taka", 1)
	game.run = r
	r.enter(r.reachable()[0])
	return r

func go():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.title.visible = false
	game.select.visible = false
	u = game.upgrade
	check(not u.place.live, "A test goes straight through the stops")
	u.place.live = true
	u.done.disconnect(game.left_room)
	u.done.connect(func(): left += 1)
	var missing := []
	for name in ["bench", "lamp", "shelf", "poster", "tent", "ball", "cloth", "boots", "chest_shut", "chest_open", "village"]:
		if Places.art(name) == null:
			missing.append(name)
	for stall in Run.STALLS:
		for part in ["back", "front"]:
			if Places.art("stall_%s_%s" % [stall, part]) == null:
				missing.append(stall)
	check(missing.is_empty() and Run.STALLS.keys().all(func(k): return Places.KEEPER.has(k)), "Every prop is drawn, and every stall has a keeper %s" % [missing])
	physio()
	chest()
	village()
	await tents()
	gate()
	u.place.live = false # and the short way, as the tests and the bot go
	await tents(true)
	for voice in game.sfx.get_children():
		voice.stop()
	game.queue_free()
	await process_frame
	print("Failures: %d" % failed)
	quit(failed)

func physio():
	var r = fresh()
	r.add(&"king", &"speed", &"rare", -1)
	u.open_physio(r, game.look)
	u.handle("ok")
	check(u.place.phase == "arrive", "The press that brought you there does not skip the scene")
	play(1.3)
	check(u.place.phase == "wait" and r.injuries.size() == 1 and absf(u.place.star.rotation) > 1.5, "The injured one lies on the bench and waits for you")
	check(not u.place.host.gang == &"" and not Looks_name(u.place.host) in SQUAD.map(func(id): return String(id)), "The physio is nobody from your squad")
	u.handle("ok")
	check(u.place.phase == "act" and r.injuries.is_empty() and u.visible, "OK: the treatment starts")
	play(1.0)
	u.handle("ok")
	check(u.place.phase == "after" and u.visible, "OK again skips to the end of it")
	play(1.0)
	check(u.place.star.rotation == 0 and u.place.star.feeling == "cheer", "Up again, and happy")
	u.handle("ok")
	check(not u.visible and left == 1 and r.bonus(&"king", &"speed") == 0.0, "Then back to the map, treated once")
	r = fresh()
	u.open_physio(r, game.look)
	play(1.3)
	u.handle("ok")
	play(3.0)
	u.handle("ok")
	check(left == 2 and is_equal_approx(r.bonus(&"king", &"speed"), run_step()), "Nobody hurt: a massage, once")

func run_step() -> float:
	var r = Run.new(21, SQUAD, &"tiki_taka", 1)
	r.add(&"king", &"speed", &"common")
	return r.bonus(&"king", &"speed")

func Looks_name(f) -> String:
	return Places.Looks.NAMES[f.kind]

func chest():
	var r = fresh()
	var had: int = r.relics.size()
	u.open_chest(r, game.look)
	play(1.2)
	u.handle("right")
	check(u.place.phase == "wait" and u.pick == 0 and u.scene_only(), "The chest is shut: nothing to browse yet")
	u.handle("ok")
	play(1.0)
	check(u.place.phase == "after" and r.relics.size() == had and not u.scene_only(), "It bursts open, and the relics are there to choose from")
	u.handle("right")
	var want: StringName = u.card().relic
	u.handle("ok")
	check(want in r.relics and r.relics.size() == had + 1 and not u.visible, "The one you point at is yours")

func village():
	for sd in range(1, 9): # every kind of stall is painted
		var r = Run.new(sd, SQUAD, &"tiki_taka", 1)
		r.match_no = 2
		u.open_village(r, game.look)
		for k in 3:
			play(.2)
			u.handle("right")
	u.handle("right")
	play(.8)
	check(u.pick == 1 and u.place.pick == 1 and absf(u.place.star.position.x - u.place.stall_x(1)) < 140, "Your captain walks to the stall you point at")
	check(u.click(u.place.stall_rect(2).get_center()) and u.pick == 2 and u.place.pick == 2, "A click on a stall goes there")
	u.close()

func tents(quick := false):
	for ev in Run.TENT:
		var r = fresh()
		var e: Dictionary = ev.duplicate()
		e.merge({"kind": "tent", "who": &"king", "stat": &"speed", "relic": &"disco_ball"})
		u.open_tent(r, game.look, e)
		play(1.0)
		var hidden: bool = u.place.inside() == quick and (not quick or u.place.star != null)
		play(1.6)
		await process_frame # paints it
		play(1.5)
		await process_frame
		var before := left
		u.handle("ok")
		check(hidden and left == before + 1 and not u.visible, "The tent plays \"%s\" and lets you go%s" % [ev.title, " at once" if quick else ""])

func gate():
	var r = fresh()
	r.elites[r.match_no] = "elite"
	u.open_gate(r, game.look)
	check(u.place.others.size() == 5 and u.place.others.all(func(f): return f.team == 1), "A tough match: all five of them come out first")
	play(1.8)
	var before := left
	u.handle("ok")
	check(left == before + 1 and u.room == "gate", "Then kick-off")
	game.left_room()
	check(game.running and game.state == "count", "...against them")

