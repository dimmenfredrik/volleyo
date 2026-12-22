extends Node2D
## You won the season. First the cup, with your own five and what it took. Then you sign one of
## the leaders you beat for your club (run/club.gd), and they jump in with the team.
signal done()
signal sound(cue: String)

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Figure = preload("res://figure.gd")
const Roster = preload("res://characters/roster.gd")
const Select = preload("res://select.gd")
const Tint = preload("res://run/tint.gd")
const Club = preload("res://run/club.gd")
const MapScreen = preload("res://map_screen.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const GO := Rect2(960, 668, 300, 44)
const SPOTS := [[640, 560, 2.3], [430, 552, 1.9], [850, 552, 1.9], [250, 540, 1.7], [1030, 540, 1.7]]
const PAPERS := [Color("ffd23c"), Color("f24a52"), Color("3d9bff"), Color("8ee8d0"), Color("fff6e6")]

var look := Looks.CHOSEN
var pad := false
var run
var stage := "cup" # "cup", "sign", "joined"
var cups := 1
var news := "" # a heat that opened
var keeps := true # false in tests: nothing is written
var cards := [] # [id, match number]
var pick := 0
var since := 0.0
var back := Node2D.new()
var crowd := Node2D.new()
var front := Node2D.new()
var crew := []
var bits := [] # [where, speed, colour, turn]

func _ready():
	for layer in [back, crowd, front]:
		add_child(layer)
	back.draw.connect(paint_back)
	front.draw.connect(paint_front)
	visible = false

func open(new_run, to_look: int, cup: int, line := "", may_sign := true):
	run = new_run
	look = to_look
	cups = cup
	news = line
	cards = Club.beaten(run) if may_sign else []
	pick = 0
	cast(run.squad)
	bits.clear()
	for k in 170:
		bits.append([Vector2(randf_range(0, 1280), randf_range(-900, 0)), Vector2(randf_range(-30, 30), randf_range(110, 230)), PAPERS[k % PAPERS.size()], randf() * TAU])
	visible = true
	go("cup")
	sound.emit("cup")

func close():
	visible = false

## The five on the stage, the first one in the middle.
func cast(squad: Array):
	for f in crew:
		f.free()
	crew.clear()
	for i in squad.size():
		var f = Figure.new()
		crowd.add_child(f)
		f.setup(Looks.NAMES.find(Roster.find(squad[i]).art), 0, look)
		f.side = 1 if SPOTS[i][0] <= 640 else -1
		f.advance(i * .37)
		f.mood("cheer")
		f.position = Vector2(SPOTS[i][0], SPOTS[i][1])
		f.scale = Vector2.ONE * SPOTS[i][2]
		f.z_index = 2 if i == 0 else 1
		crew.append(f)

func go(to: String):
	stage = to
	since = 0
	crowd.visible = to != "sign"

func handle(action: String) -> bool:
	if not visible:
		return false
	if stage == "sign" and action in ["left", "right"] and cards.size() > 1:
		pick = wrapi(pick + (1 if action == "right" else -1), 0, cards.size())
		return true
	if action != "ok" or since < .6: # a press from the match does not skip the cup
		return false
	match stage:
		"cup":
			if cards.is_empty():
				finish()
			else:
				go("sign")
		"sign":
			var id: StringName = cards[pick][0]
			Club.sign_up(id, keeps)
			cast([id] + run.squad.slice(0, 4))
			go("joined")
			sound.emit("relic_rare")
			sound.emit("goal")
		"joined":
			finish()
	return true

func finish():
	visible = false
	done.emit()

func click(pt: Vector2) -> bool:
	if stage == "sign":
		for i in cards.size():
			if card_rect(i).has_point(pt):
				if i == pick:
					return handle("ok")
				pick = i
				return true
	return GO.has_point(pt) and handle("ok")

func _process(dt):
	if not visible:
		return
	since += dt
	for f in crew:
		f.advance(dt)
	for b in bits:
		b[0] += b[1] * dt + Vector2(sin(since * 3 + b[3]) * 30 * dt, 0)
		b[3] += dt * 3
		if b[0].y > 730:
			b[0] = Vector2(randf_range(0, 1280), -20)
	back.queue_redraw()
	front.queue_redraw()

func card_rect(i: int) -> Rect2:
	var gap := 22.0 if cards.size() < 5 else 12.0
	var w := minf(282.0, (1236.0 + gap) / maxi(1, cards.size()) - gap)
	var left := 640 - (cards.size() * w + (cards.size() - 1) * gap) / 2
	return Rect2(left + i * (w + gap), 166 - (12 if i == pick else 0), w, 452)

func paint_back():
	var s := Kit.style(look)
	var dark: Color = s.deep
	back.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.4), dark.darkened(.4), s.panel, s.panel]))
	for k in 16: # rays of gold turning behind the cup
		var a := k * TAU / 16 + since * .12
		back.draw_colored_polygon(PackedVector2Array([Vector2(640, 330), Vector2(640, 330) + Vector2.from_angle(a) * 1000, Vector2(640, 330) + Vector2.from_angle(a + .2) * 1000]), Color(GOLD, .1 if stage != "sign" else .035))
	if stage != "sign":
		for f in crew:
			back.draw_set_transform(f.position, 0, Vector2(1, .3))
			back.draw_circle(Vector2.ZERO, 36 * f.scale.x, Color(0, 0, 0, .35))
		back.draw_set_transform(Vector2.ZERO)

func paint_front():
	var s := Kit.style(look)
	var ink := Kit.tint(look, "ink")
	var pop := maxf(0, 1 - since / .5) * .5
	match stage:
		"cup":
			Kit.cut(front, "CHAMPIONS!", Vector2(640, 84), 92, GOLD, 0, look, ink, pop)
			var rise := 1 - pow(1 - minf(1, since / .7), 3)
			paint_cup(front, Vector2(640, 316 - 60 * rise + 60 + sin(since * 4) * 5), 1.05 * lerpf(.4, 1.0, rise), sin(since * 2.2) * .09)
			paint_tally(s)
		"sign":
			Kit.cut(front, "WHO JOINS YOUR CLUB?", Vector2(640, 60), 52, PAPER, 0, look, ink, pop)
			Kit.text(front, "You beat them. Now sign one, for every season from here on.", Vector2(640, 112), 18, GOLD, 0, .1, 2)
			for i in cards.size():
				paint_card(i, card_rect(i), s)
		"joined":
			var c = Roster.find(cards[pick][0])
			Kit.cut(front, "%s JOINS THE CLUB!" % c.display_name.to_upper(), Vector2(640, 90), 60, GOLD, 0, look, ink, pop)
			Kit.plate(front, Rect2(300, 594, 680, 48), s.deep, look, 3, s.edge)
			Kit.text(front, "Yours from now on. Lead with them, or sign them in the draft.", Vector2(640, 618), 18, PAPER, 0, .1)
	if stage != "sign":
		for b in bits:
			front.draw_set_transform(b[0], b[3], Vector2(1, .35 + .65 * absf(cos(b[3] * 1.7))))
			front.draw_rect(Rect2(-6, -4, 12, 8), b[2])
		front.draw_set_transform(Vector2.ZERO)
	front.draw_rect(Rect2(0, 660, 1280, 60), s.deep)
	front.draw_rect(Rect2(0, 660, 1280, 3), s.edge)
	if news != "" and stage == "cup":
		Kit.text(front, news, Vector2(34, 691), 18, GOLD, -1, .1, 2)
	var key := "A" if pad else "Enter"
	var label: String = {"cup": "Sign a player" if not cards.is_empty() else "Back to the start", "sign": "Sign %s" % (Roster.find(cards[pick][0]).display_name if not cards.is_empty() else ""), "joined": "Back to the start"}[stage]
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(label, 17) + 40
	Kit.plate(front, Rect2(1250 - w, GO.position.y + 2, w, 40), Kit.tint(look, "home").darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(front, Vector2(1250 - w + 18, 691), key, label, look)

## What it took, in numbers.
func paint_tally(s: Dictionary):
	var won := 0
	var drawn := 0
	var goals := [0, 0]
	for r in run.results:
		won += 1 if r[0] > r[1] else 0
		drawn += 1 if r[0] == r[1] else 0
		goals[0] += int(r[0])
		goals[1] += int(r[1])
	var facts := [[str(cups), "CUPS" if cups > 1 else "FIRST CUP"], [str(won), "WON"], [str(drawn), "DRAWN"], [str(run.results.size() - won - drawn), "LOST"], ["%d–%d" % goals, "GOALS"]]
	if run.heat > 0:
		facts.append([str(run.heat), "HEAT"])
	var w := 142.0
	var x := 640 - (facts.size() * (w + 8) - 8) / 2
	for i in facts.size():
		if since < .5 + i * .14:
			break
		var r := Rect2(x + i * (w + 8), 584, w, 66)
		Kit.plate(front, r, s.deep, look, 3, GOLD if i == 0 else s.edge)
		Kit.cut(front, facts[i][0], r.get_center() + Vector2(0, -9), 30, GOLD if i == 0 else PAPER, 0, look, Kit.tint(look, "ink"))
		Kit.text(front, facts[i][1], r.get_center() + Vector2(0, 21), 13, s.glow, 0, .1)

func paint_card(i: int, r: Rect2, s: Dictionary):
	var id: StringName = cards[i][0]
	var c = Roster.find(id)
	var b: Dictionary = Select.MORE[id]
	Kit.plate(front, r, s.panel.lightened(.05 if i == pick else 0.0), look, 4, GOLD if i == pick else s.edge)
	if i == pick:
		Kit.ring(front, Kit.quad(r.grow(7), look), GOLD, 5)
	var mid := r.get_center().x
	var face := Tint.picture(Looks.texture(look, c.art, "head"), 0)
	if face:
		front.draw_texture_rect(face, Rect2(mid - 98, r.position.y + 10, 196, 196), false)
	Kit.cut(front, c.display_name.to_upper(), Vector2(mid + 4, r.position.y + 230), 34, PAPER, 0, look, Kit.tint(look, "ink"))
	Kit.text(front, ("KEEPER" if c.is_keeper() else c.special_name.to_upper()), Vector2(mid, r.position.y + 268), 17, GOLD, 0, .1, 2)
	var y := r.position.y + 302
	for line in MapScreen.wrapped(b.does, r.size.x - 48, 16):
		Kit.text(front, line, Vector2(r.position.x + 24, y), 16, PAPER, -1, .05, 2)
		y += 23
	y = maxf(r.position.y + 384, y + 8)
	for line in MapScreen.wrapped("\"%s\"" % b.joke, r.size.x - 48, 14):
		Kit.text(front, line, Vector2(r.position.x + 24, y), 14, s.glow, -1, .05, 2)
		y += 20

## The cup: thick ink only round the outside, like the figures.
static func paint_cup(c: CanvasItem, at: Vector2, size: float, turn: float):
	var ink := Color("1b1830")
	c.draw_set_transform(at, turn, Vector2.ONE * size)
	var bowl := PackedVector2Array()
	for k in 13: # right side down, left side up
		var t := k / 12.0
		bowl.append(Vector2(50 - 38 * pow(t, 2.6), -62 + 84 * t))
	for k in 13:
		var t := 1 - k / 12.0
		bowl.append(Vector2(-50 + 38 * pow(t, 2.6), -62 + 84 * t))
	var stem := PackedVector2Array([Vector2(-9, 18), Vector2(9, 18), Vector2(12, 44), Vector2(-12, 44)])
	var base := PackedVector2Array([Vector2(-32, 42), Vector2(32, 42), Vector2(38, 68), Vector2(-38, 68)])
	for coat in 2:
		for side in [-1, 1]:
			c.draw_arc(Vector2(50 * side, -30), 23, 0, TAU, 28, ink if coat == 0 else Color("f0b51e"), 21 if coat == 0 else 9, true)
		for shape in [stem, base, bowl]:
			if coat == 0:
				var edge: PackedVector2Array = shape.duplicate()
				edge.append(shape[0])
				c.draw_polyline(edge, ink, 13, true)
				c.draw_circle(shape[0], 6.5, ink, true, -1, true)
			else:
				c.draw_colored_polygon(shape, GOLD if shape != stem else Color("f0b51e"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-32, 58), Vector2(35, 58), Vector2(38, 68), Vector2(-38, 68)]), Color("d9931a"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(22, -62), Vector2(50, -62), Vector2(45, -20), Vector2(30, 6), Vector2(14, 20), Vector2(20, -14)]), Color("f0a91c"))
	c.draw_line(Vector2(-34, -48), Vector2(-28, -14), Color("fff3b8"), 8, true)
	c.draw_circle(Vector2(-22, 2), 4, Color("fff3b8"), true, -1, true)
	var star := PackedVector2Array()
	for k in 10:
		star.append(Vector2(-1, -26) + Vector2.from_angle(-PI / 2 + k * TAU / 10) * (18 if k % 2 == 0 else 8))
	c.draw_colored_polygon(star, Color("fff6e6"))
	c.draw_set_transform(Vector2.ZERO)
