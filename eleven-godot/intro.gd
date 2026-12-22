extends Node2D
## "Who are they?": shown once before a boss. Who leads them and their tricks. For the boss of
## an act: the ground, how to beat them and what you win. For the final: the three phases of
## the quay, so nothing there comes as a surprise.
signal done()
signal sound(cue: String)

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Reel = preload("res://showreel.gd")
const Shows = preload("res://shows.gd")
const Roster = preload("res://characters/roster.gd")
const Harbour = preload("res://run/harbour.gd")
const MapScreen = preload("res://map_screen.gd")
const Quay = preload("res://harbour_view.gd")
const Venues = preload("res://run/venues.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const TALK := 3.9 # when the words come
const GO := Rect2(960, 668, 300, 44)
const ART := [Color("8a94a3"), Color("3f9be0"), Color("e0941c")]

var look := Looks.CHOSEN
var pad := false
var run
var since := 0.0
var layer := Node2D.new()
var reel = Reel.new()
var crew := []
var live := false # the real game shows them come on; a test goes straight to the words
var told := 0.0 # 0 while they come on, then to 1 as the words slide in
var landed := false

func _ready():
	add_child(reel)
	layer.z_index = 27
	add_child(layer)
	layer.draw.connect(paint)
	visible = false

func open(new_run, to_look: int):
	run = new_run
	look = to_look
	since = 0
	landed = false
	told = 0.0
	var squad: Array = run.opponent().squad.duplicate()
	squad.erase(run.leader()) # whoever leads comes first
	squad.push_front(run.leader())
	reel.set_look(look)
	reel.play(&"entrance", Shows.entrance(squad, &"quay" if run.boss() else run.venue()))
	crew = reel.figures[&"entrance"]
	if not live:
		skip()
	visible = true
	layer.queue_redraw()

func close():
	visible = false
	reel.stop()

## They are still on their way.
func coming() -> bool:
	return since < TALK

func skip():
	since = TALK
	landed = true
	while reel.t < reel.film.len:
		reel.step(.1)

func handle(action: String) -> bool:
	if not visible or action != "ok":
		return false
	if coming():
		skip()
		return true
	visible = false
	reel.stop()
	done.emit()
	return true

func click(pt: Vector2) -> bool:
	return GO.has_point(pt) and handle("ok")

func _process(dt):
	if visible:
		since += dt
		if not landed and since >= Shows.ON:
			landed = true
			sound.emit("crate")
		if not coming():
			told = minf(1, told + dt / .45)
		layer.queue_redraw()

## The line under the team name, as in "The final · 2 x 60 seconds".
func format() -> String:
	return ("The final · " if run.boss() else "The boss of act %d · " % (run.act() + 1)) + "2 x %d seconds" % int(run.HALF)

## When a phase begins.
func starts(phase: int) -> String:
	if phase == 0:
		return "FROM KICK-OFF"
	var s := int(Harbour.TIME) * phase
	return "FROM %d:%02d" % [s / 60, s % 60]

func phase_rect(i: int) -> Rect2:
	return Rect2(40 + i * 404, 462, 384, 176)

func paint():
	var s := Kit.style(look)
	var ink := Kit.tint(look, "ink")
	var foe: Dictionary = run.opponent()
	if coming():
		paint_name(foe, ink)
		return
	var come := 1 - pow(1 - told, 3)
	var night := Color(.03, .04, .1)
	layer.draw_polygon(PackedVector2Array([Vector2(430, -30), Vector2(640, -30), Vector2(640, 750), Vector2(430, 750)]), PackedColorArray([Color(night, 0), Color(night, .72 * come), Color(night, .72 * come), Color(night, 0)]))
	layer.draw_rect(Rect2(640, -30, 670, 780), Color(night, .72 * come))
	layer.draw_polygon(PackedVector2Array([Vector2(-30, -30), Vector2(640, -30), Vector2(640, 120), Vector2(-30, 120)]), PackedColorArray([Color(night, .8 * come), Color(night, .8 * come), Color(night, 0), Color(night, 0)]))
	layer.draw_set_transform(Vector2(760 * (1 - come), 0)) # the words slide in from the right
	Kit.cut(layer, "WHO ARE THEY?", Vector2(34, 52), 46, PAPER, -1, look, ink)
	Kit.plate(layer, Rect2(570, 122, 660, 78), Kit.tint(look, "away").darkened(.15), look, 4, PAPER)
	Kit.cut(layer, foe.name.to_upper(), Vector2(905, 161), 38, PAPER, 0, look, ink)
	Kit.text(layer, format(), Vector2(584, 232), 20, GOLD, -1, .1, 2)
	for i in foe.tricks.size():
		Kit.text(layer, foe.tricks[i], Vector2(584, 274 + i * 42), 22, PAPER, -1, .1, 2)
	layer.draw_set_transform(Vector2(0, 300 * (1 - come)))
	for i in 3:
		if run.boss():
			paint_phase(i, phase_rect(i), s)
		else:
			paint_fact(i, phase_rect(i), s)
	layer.draw_set_transform(Vector2.ZERO)
	layer.draw_rect(Rect2(0, 660, 1340, 60), s.deep)
	layer.draw_rect(Rect2(0, 660, 1340, 3), s.edge)
	var key := "A" if pad else "Enter"
	var label := "Play the final" if run.boss() else "Play the match"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(label, 17) + 40
	Kit.plate(layer, Rect2(1250 - w, GO.position.y + 2, w, 40), Kit.tint(look, "home").darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(layer, Vector2(1250 - w + 18, 691), key, label, look)

## The name lands as the boss does.
func paint_name(foe: Dictionary, ink: Color):
	var late := since - Shows.ON
	var tone: Color = reel.film.tone
	if late > 0:
		var pop := maxf(0, 1 - late / .22)
		var gone := clampf((TALK - since) / .25, 0, 1)
		var tall: float = minf(84, 84 * 1080 / Kit.cut_width(foe.name.to_upper(), 84, Kit.style(look).cut)) * (1 + pop * 1.4)
		Kit.text(layer, ("The final" if run.boss() else "The boss of act %d" % (run.act() + 1)).to_upper(), Vector2(640, 96), 24, Color(PAPER, gone), 0, .1, 4)
		Kit.cut(layer, foe.name.to_upper(), Vector2(640, 170), tall, Color(tone, gone), 0, look, Color(ink, gone), pop * .5)
		if late < .14:
			layer.draw_rect(Rect2(-30, -30, 1340, 780), Color(1, 1, 1, .8 * (1 - late / .14)))
	var key := "A" if pad else "Enter"
	Kit.hint(layer, Vector2(1250 - Kit.measure("Skip", 17) - Kit.measure(key, 15) - 46, 691), key, "Skip", look)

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
