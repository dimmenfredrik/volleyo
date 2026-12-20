# Run from the project directory with godot --headless -s tests/test_roster.gd
# Characters are data: any character can play in any slot, for either team, more than once.
extends SceneTree
const Match = preload("res://match.gd")
const Roster = preload("res://characters/roster.gd")

const DT := 1.0 / 60
var failed := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL  ", description)
	else:
		print("PASS  ", description)

func idle(m, frames: int, input := {}) -> void:
	for f in frames:
		m.event = ""
		m.step(DT, input)

func alone(ids: Array, i: int):
	var m = Match.new()
	m.line_up(ids)
	m.reset(0)
	for j in 10:
		m.p[j] = Vector2(-20 + j * .1, 28 if j < 5 else -28)
	m.p[i] = Vector2.ZERO
	m.owner = -1
	m.ball = Vector2(20, 0)
	m.controlled = i if i < 4 else 0
	return m

func defaults() -> void:
	var speed := [9.0,7.6,8.4,8.6,8.5,8.8,8.2,8.6,8.5,8.5]
	var cool := [5.0,7.0,6.0,5.0,0.0,5.0,6.0,5.0,7.0,0.0]
	var m = Match.new()
	var good: bool = m.who.size() == 10
	for i in 10:
		good = good and m.speed(i) == speed[i] and m.cooldown(i) == cool[i]
	check(good, "The default line-up keeps the old speeds and cooldowns")
	var keepers := true
	for id in Roster.ids():
		var c = Roster.find(id)
		keepers = keepers and c.is_keeper() == (id in [&"bucket", &"yeti"])
		keepers = keepers and c.art == String(id) and c.display_name != ""
	check(keepers, "Every character has a name and drawings, and only Bucket and Yeti keep goal")

func troll_away() -> void:
	var ids := ["gull","inky","king","skull","bucket","troll","hound","moth","chilli","yeti"]
	var m = alone(ids, 5)
	m.facing[5] = Vector2.DOWN
	m.p[1] = Vector2(0, 2.5)
	m.activate(5)
	var hit := false
	for f in 30:
		idle(m, 1)
		hit = hit or m.stun[1] > 0
	check(hit, "The Troll charges people over for the away team too")

func chilli_home() -> void:
	var ids := ["chilli","troll","inky","king","bucket","skull","hound","moth","gull","yeti"]
	var m = alone(ids, 0)
	m.p[6] = Vector2(1.5, 0)
	m.p[1] = Vector2(-1.5, 0)
	m.activate(0)
	check(m.stun[6] > 0 and m.stun[1] == 0, "Chilli blasts the other team and spares its own, on either side")

func mirror() -> void:
	var ids := ["gull","gull","troll","troll","yeti","gull","gull","troll","troll","bucket"]
	var m = Match.new()
	m.line_up(ids)
	m.reset(0)
	var used := [false, false]
	var sane := true
	for f in 60 * 120:
		idle(m, 1, {"move": Vector2(sin(f * .01), -1), "skill": f % 90 == 0, "shoot": f % 200 < 20, "release": f % 200 == 20})
		if m.event == "skill":
			used[0 if m.skill_by < 5 else 1] = true
		if m.event == "goal":
			m.reset(1 if m.ball.y < 0 else 0)
		for i in 10:
			sane = sane and is_finite(m.p[i].x) and is_finite(m.p[i].y)
	check(used[0] and used[1] and sane, "Two Gulls and two Trolls a side play a whole match, both teams use specials")

func _initialize() -> void:
	defaults()
	troll_away()
	chilli_home()
	mirror()
	if failed == 0:
		print("ALL PASSED")
	quit(failed)
