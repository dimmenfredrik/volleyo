extends Node2D
## "Who are they?": shown once before a boss. Who leads them and their tricks. For the boss of
## an act: the ground, how to beat them and what you win. For the final: the three phases of
## the quay, so nothing there comes as a surprise.
signal done()

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Figure = preload("res://figure.gd")
const Roster = preload("res://characters/roster.gd")
const Harbour = preload("res://run/harbour.gd")
const MapScreen = preload("res://map_screen.gd")
const Quay = preload("res://harbour_view.gd")
const Venues = preload("res://run/venues.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const GO := Rect2(960, 668, 300, 44)
const ART := [Color("8a94a3"), Color("3f9be0"), Color("e0941c")]

var look := Looks.CHOSEN
var pad := false
var run
var since := 0.0
var layer := Node2D.new()
var crew := []

func _ready():
	add_child(layer)
	layer.draw.connect(paint)
	visible = false

func open(new_run, to_look: int):
	run = new_run
	look = to_look
	since = 0
	for f in crew:
		f.free()
	crew.clear()
	var squad: Array = run.opponent().squad.duplicate()
	squad.erase(run.leader()) # whoever leads stands in front
	squad.push_front(run.leader())
	for i in squad.size():
		var f = Figure.new()
		add_child(f)
		f.setup(Looks.NAMES.find(Roster.find(squad[i]).art), 1, look, run.leader())
		f.side = 1
		f.advance(i * .7)
		f.mood("present" if i == 0 else "")
		f.scale = Vector2.ONE * (2.0 if i == 0 else 1.5)
		f.position = Vector2([300, 130, 455, 215, 390][i], [432, 428, 428, 400, 400][i])
		f.z_index = 2 if i == 0 else (0 if i > 2 else 1)
		crew.append(f)
	visible = true
	layer.queue_redraw()

func close():
	visible = false

func handle(action: String) -> bool:
	if not visible or action != "ok":
		return false
	visible = false
	done.emit()
	return true

func click(pt: Vector2) -> bool:
	return GO.has_point(pt) and handle("ok")

func _process(dt):
	if visible:
		since += dt
		for f in crew:
			f.advance(dt)
		layer.queue_redraw()

## The line under the team name, as in "The final · First to 3".
func format() -> String:
	return ("The final · " if run.boss() else "The boss of act %d · " % (run.act() + 1)) + ("2 x 90 seconds" if run.target() == 0 else "First to %d" % run.target())

## When a phase begins, in the words of the chosen format.
func starts(phase: int) -> String:
	if phase == 0:
		return "FROM KICK-OFF"
	if run.target() == 0:
		var s := int(Harbour.TIME) * phase
		return "FROM %d:%02d" % [s / 60, s % 60]
	return "AFTER %d GOALS" % (Harbour.GOALS * phase)

func phase_rect(i: int) -> Rect2:
	return Rect2(40 + i * 404, 462, 384, 176)

func paint():
	var s := Kit.style(look)
	var ink := Kit.tint(look, "ink")
	var dark: Color = s.deep
	layer.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), s.panel, s.panel]))
	layer.draw_rect(Rect2(0, 92, 1280, 4), s.edge.darkened(.3))
	Kit.cut(layer, "WHO ARE THEY?", Vector2(34, 52), 46, PAPER, -1, look, ink, maxf(0, 1 - since / .5) * .4)
	for i in crew.size():
		layer.draw_set_transform(crew[i].position, 0, Vector2(1, .3))
		layer.draw_circle(Vector2.ZERO, 34 * crew[i].scale.x, Color(0, 0, 0, .35))
	layer.draw_set_transform(Vector2.ZERO)
	var foe: Dictionary = run.opponent()
	Kit.plate(layer, Rect2(570, 122, 660, 78), Kit.tint(look, "away").darkened(.15), look, 4, PAPER)
	Kit.cut(layer, foe.name.to_upper(), Vector2(905, 161), 38, PAPER, 0, look, ink)
	Kit.text(layer, format(), Vector2(584, 232), 20, GOLD, -1, .1, 2)
	for i in foe.tricks.size():
		Kit.text(layer, foe.tricks[i], Vector2(584, 274 + i * 42), 22, PAPER, -1, .1, 2)
	for i in 3:
		if run.boss():
			paint_phase(i, phase_rect(i), s)
		else:
			paint_fact(i, phase_rect(i), s)
	layer.draw_rect(Rect2(0, 660, 1340, 60), s.deep)
	layer.draw_rect(Rect2(0, 660, 1340, 3), s.edge)
	var key := "A" if pad else "Enter"
	var label := "Play the final" if run.boss() else "Play the match"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(label, 17) + 40
	Kit.plate(layer, Rect2(1250 - w, GO.position.y + 2, w, 40), Kit.tint(look, "home").darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(layer, Vector2(1250 - w + 18, 691), key, label, look)

## What to know before the boss of an act.
func paint_fact(i: int, r: Rect2, s: Dictionary):
	var ground: Dictionary = Venues.find(run.venue())
	var fact: Array = [
		["THE GROUND", ground.name, ground.pitch],
		["HOW TO BEAT THEM", "Your chance", run.opponent().beat],
		["WHAT IT IS WORTH", "The cup", "Beat them and the season is won. Lose a life and you play them again."] if run.last_boss() else ["WHAT IT IS WORTH", "A life and a relic", "Win and a lost life comes back. Win or draw and you pick a relic. Then the transfer window opens."],
	][i]
	Kit.plate(layer, r, s.panel.lightened(.04), look, 3, [ART[0], GOLD, ART[1]][i])
	Kit.text(layer, fact[0], r.position + Vector2(30, 26), 14, s.glow, -1, .1)
	Kit.cut(layer, fact[1].to_upper(), r.position + Vector2(30, 60), 27, PAPER, -1, look, Kit.tint(look, "ink"))
	var y := r.position.y + 98
	for line in MapScreen.wrapped(fact[2], r.size.x - 56, 16):
		Kit.text(layer, line, Vector2(r.position.x + 28, y), 16, PAPER, -1, .05, 2)
		y += 24

func paint_phase(i: int, r: Rect2, s: Dictionary):
	var phase: Dictionary = Harbour.PHASES[i]
	Kit.plate(layer, r, s.panel.lightened(.04), look, 3, ART[i])
	Kit.text(layer, starts(i), r.position + Vector2(30, 26), 14, s.glow, -1, .1)
	Kit.cut(layer, phase.name, r.position + Vector2(30, 60), 27, PAPER, -1, look, Kit.tint(look, "ink"))
	Kit.text(layer, phase.line, r.position + Vector2(20, 156), 14, PAPER, -1, .05, 2)
	var at := r.position + Vector2(192, 112)
	match i:
		0:
			for k in 3:
				Quay.bollard(layer, at + Vector2((k - 1) * 84, 14), .8)
		1:
			Quay.water(layer, Quay.oval(at, Vector2(76, 20)), 1.0)
			Quay.gleam(layer, at, Vector2(76, 20), since)
		2:
			Quay.target(layer, at + Vector2(-70, 10), Vector2(44, 17), fposmod(since / Harbour.WARNING, 1.0), since)
			Quay.crate(layer, at + Vector2(128, 18), .8, false)
