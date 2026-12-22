extends Node2D
## Starting a run, one step at a time: a style, a captain, three signings and a keeper.
## A test screen for the run design (PROGRESSION_DESIGN.md, sketch A). The choices come from
## run/draft.gd and run/philosophies.gd, so this file only shows them and remembers the picks.
signal done()
signal back()

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Roster = preload("res://characters/roster.gd")
const Handling = preload("res://characters/handling.gd")
const Draft = preload("res://run/draft.gd")
const Philosophies = preload("res://run/philosophies.gd")
const Tint = preload("res://run/tint.gd")
const Select = preload("res://select.gd")
const Run = preload("res://run/run.gd")
const Opponents = preload("res://run/opponents.gd")
const Difficulty = preload("res://run/difficulty.gd")
const Heat = preload("res://run/heat.gd")
const Relics = preload("res://run/relics.gd")
const Keys = preload("res://controls.gd")
const Figure = preload("res://figure.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const STEPS := ["Style", "Captain", "Sign 1", "Sign 2", "Sign 3", "Keeper", "Ready"]
const METHODS := ["YOUR FAVOURITE", "SCOUT'S CHOICE", "FEELING LUCKY"]
const METHOD_GIFT := ["Full control", "+1 reroll in the draft", "4 offers at your first village stop"]
const GO := Rect2(1010, 668, 250, 44)

var look := Looks.CHOSEN
var pad := false
var seed := 0
var step := 0
var pick := 0
var method := 0
var revealed := false
var style := &"sunday_league"
var captain := &""
var signed: Array = []
var keeper := &""
var rerolls := 0
var rerolled := false
var away_style := &"sunday_league"
var opponent := {} # see run/opponents.gd
static var mode: int = Difficulty.Mode.NORMAL # kept from run to run
static var format := 0 # Run.FORMATS, kept from run to run
static var heat := 0 # run/heat.gd, kept from run to run
## The first run anyone plays, alone, is this seed, picked by hand so it shows the best of
## the game: Gull among the captains, three calm matches to learn in, a village
## and the mystery tent, rain and wind later on, six different teams and the final on the quay.
## Multiplayer seasons never use it: everyone in a lobby must play the same season.
const FIRST_SEED := 150
var curated := false
var row := 0 # on the Ready step: 0 match format, 1 difficulty, 2 heat (once one is won)
var cards: Array = [] # what the current step offers
var since := 0.0
var fresh := 0.0
var back_layer := Node2D.new()
var front := Node2D.new()
var crews := {} # style -> the figures on its card
## The backdrop of each style card: wall, floor and light.
const SCENE := {
	&"sunday_league": [Color("7cc4e8"), Color("5aa545"), Color("ffe9a0")],
	&"bruisers": [Color("8e2130"), Color("4a2030"), Color("ff7a3d")],
	&"counter_punch": [Color("1f5fae"), Color("173a72"), Color("8fd6ff")],
	&"tiki_taka": [Color("6a2a9a"), Color("c23a86"), Color("ffd34a")],
}
const SCENE_TALL := 186.0

func _ready():
	add_child(back_layer)
	add_child(front)
	back_layer.draw.connect(paint_back)
	front.draw.connect(paint_front)
	for id in Philosophies.FIRST:
		var crew := []
		var who: Array = Philosophies.find(id).crew
		for k in range(who.size() - 1, -1, -1): # the one in front last
			var f = Figure.new()
			front.add_child(f)
			f.setup(Looks.NAMES.find(Roster.find(who[k]).art), 0, look)
			f.advance(k * .37)
			f.visible = false
			crew.push_front(f)
		crews[id] = crew
	visible = false

## A new run. The seed decides every offer, so the same seed replays the same run.
## first: the player's very first run, alone. It gets a hand-picked seed (see FIRST_SEED).
func open(to_look: int, new_seed := -1, first := false):
	look = to_look
	curated = first and new_seed < 0
	seed = FIRST_SEED if curated else (new_seed if new_seed >= 0 else randi())
	opponent = Opponents.pick(seed, 1)
	away_style = opponent.style
	style = &"sunday_league"
	captain = &""
	signed = []
	keeper = &""
	rerolls = 0
	method = 0
	since = 0
	visible = true
	for id in crews:
		for f in crews[id]:
			f.set_look(look)
	go_to(0)

func close():
	visible = false

## Both teams for the first match, after the opponent's pool and the difficulty.
func teams() -> Array:
	return make_run().teams()

## The run these picks start.
func make_run():
	return Run.new(seed, squad(), style, mode, format, mini(heat, Heat.unlocked(style)))

## The squad as the match wants it: captain first, keeper last.
func squad() -> Array:
	return Draft.squad(captain, signed, keeper)

func go_to(to: int):
	step = to
	pick = 0
	fresh = 0
	rerolled = false
	revealed = false
	deal()

func deal():
	match step:
		0:
			cards = Philosophies.FIRST.duplicate()
			pick = maxi(0, cards.find(style))
		1:
			match method:
				0: cards = Draft.outfield()
				1: cards = Draft.scout(seed, 0)
				2: cards = [Draft.lucky(seed, 0)]
		2, 3, 4:
			cards = Draft.offer(seed, 0, step - 2, [captain] + signed, style, rerolled)
		5:
			cards = Draft.keeper_offer(seed)
		6:
			cards = []
	pick = clampi(pick, 0, maxi(0, cards.size() - 1))
	queue_paint()

func handle(action: String) -> bool:
	if not visible:
		return false
	match action:
		"left", "right":
			if step == 6:
				var d := 1 if action == "right" else -1
				if row == 0:
					format = clampi(format + d, 0, Run.FORMATS.size() - 1)
				elif row == 1:
					mode = clampi(mode + d, 0, Difficulty.TABLE.size() - 1)
				else:
					heat = clampi(heat + d, 0, Heat.unlocked(style))
				fresh = 0
			elif cards.size() < 2:
				return false
			else:
				pick = wrapi(pick + (1 if action == "right" else -1), 0, cards.size())
				fresh = 0
		"up", "down":
			if step == 1:
				method = wrapi(method + (1 if action == "down" else -1), 0, METHODS.size())
				pick = 0
				revealed = false
				deal()
				fresh = 0
			elif step == 6:
				row = clampi(row + (1 if action == "down" else -1), 0, rows() - 1)
				fresh = 0
			else:
				return false
		"ok":
			confirm()
		"back":
			if step == 0:
				back.emit()
			else:
				undo()
		"reroll":
			if step in [2, 3, 4] and rerolls > 0 and not rerolled:
				rerolls -= 1
				rerolled = true
				pick = 0
				deal()
			else:
				return false
		_:
			return false
	queue_paint()
	return true

func confirm():
	match step:
		0:
			style = cards[pick]
			go_to(1)
		1:
			if method == 2 and not revealed:
				revealed = true
				fresh = 0
				return
			captain = cards[pick]
			rerolls = Draft.REWARD[method].get("rerolls", 0) + (1 if style == &"sunday_league" else 0)
			go_to(2)
		2, 3, 4:
			signed.append(cards[pick])
			go_to(step + 1)
		5:
			keeper = cards[pick]
			go_to(6)
		6:
			done.emit()

func undo():
	match step:
		1: go_to(0)
		2: go_to(1)
		3, 4, 5:
			signed.pop_back()
			go_to(step - 1)
		6: go_to(5)

func click(pt: Vector2) -> bool:
	if GO.has_point(pt):
		return handle("ok")
	if step == 6:
		for r in rows():
			var chips := chip_rects(r)
			for i in chips.size():
				if chips[i].has_point(pt):
					row = r
					if r == 0:
						format = i
					elif r == 1:
						mode = i
					else:
						heat = wrapi(heat + 1, 0, Heat.unlocked(style) + 1) # a click steps up, round to no heat
					fresh = 0
					queue_paint()
					return true
	var rects := card_rects()
	for i in rects.size():
		if rects[i].has_point(pt):
			if i == pick:
				return handle("ok")
			pick = i
			fresh = 0
			queue_paint()
			return true
	return false

func _process(dt):
	if visible:
		since += dt
		fresh += dt
		stage(dt)
		queue_paint()

## The figures on the style cards. The card you are on is wide awake, the others take it slower.
func stage(dt: float):
	var rects := card_rects() if step == 0 else []
	for i in Philosophies.FIRST.size():
		var id: StringName = Philosophies.FIRST[i]
		var on := step == 0 and i == pick
		for k in crews[id].size():
			var f = crews[id][k]
			f.visible = step == 0
			if step != 0:
				continue
			var r: Rect2 = rects[i]
			var size: float = [1.8, 1.35, 1.35][k] * (1.08 if on else 1.0)
			f.side = -1 if k == 2 else 1
			f.position = r.position + Vector2(r.size.x * .5 + [26.0, -48.0, 98.0][k], SCENE_TALL - [8.0, 26.0, 26.0][k] - (14.0 * minf(1, fresh / .12) if on else 0.0))
			f.scale = Vector2(size, size)
			f.modulate = Color.WHITE if on else Color(.72, .72, .82)
			f.mood(Philosophies.find(id).mood)
			f.pose(Vector2.ZERO, 0, 0, 0)
			f.advance(dt if on else dt * .45)

func queue_paint():
	back_layer.queue_redraw()
	front.queue_redraw()

func ink() -> Color:
	return Kit.tint(look, "ink")

func home() -> Color:
	return Kit.tint(look, "home")

## Where the cards of this step go.
func card_rects() -> Array:
	var out := []
	var n := cards.size()
	if n == 0:
		return out
	if step == 1 and method == 0:
		var cols := 4 if n <= 8 else ceili(n / 2.0)
		var gap := 32.0 if cols <= 5 else 14.0 # room for the ones from your club
		var cw := 236.0 if cols == 4 else minf(204.0, (1210.0 + gap) / cols - gap)
		var left := 640 - (cols * (cw + gap) - gap) / 2
		for i in n:
			out.append(Rect2(left + (i % cols) * (cw + gap), 200 + (i / cols) * 190, cw, 172))
		return out
	var top := 206.0 if step == 1 else (112.0 if step == 0 else 176.0)
	var w := 250.0
	var gap := 26.0
	var left := 640 - (n * w + (n - 1) * gap) / 2
	for i in n:
		out.append(Rect2(left + i * (w + gap), top, w, (578 if step == 0 else 556) - top))
	return out

func head(id: StringName) -> Texture2D:
	var c = Roster.find(id)
	return Tint.picture(Looks.texture(look, c.art, "head"), 0)

## What the line-up card says about a character: the special and its number.
func blurb(id: StringName) -> Dictionary:
	var at := Roster.DEFAULT_LINEUP.find(id)
	return Select.CAST[at] if at >= 0 else Select.MORE.get(id, {"does": "", "stat": "", "peak": 0, "unit": ""})

func liked(id: StringName) -> bool:
	if step < 2 or step > 4:
		return false
	var likes: Array = Philosophies.find(style).likes
	for tag in Roster.find(id).tags:
		if tag in likes:
			return true
	return false

func paint_back():
	var s := Kit.style(look)
	var dark: Color = s.deep
	back_layer.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), s.panel, s.panel]))
	for n in 9: # floodlight beams
		var x := 80.0 + n * 150
		var sway := sin(since * .6 + n) * 30
		back_layer.draw_colored_polygon(PackedVector2Array([Vector2(x - 10, 96), Vector2(x + 10, 96), Vector2(x + 90 + sway, 720), Vector2(x - 90 + sway, 720)]), Color(1, 1, .9, .035))
	back_layer.draw_rect(Rect2(0, 92, 1280, 4), s.edge.darkened(.3))

func paint_front():
	var s := Kit.style(look)
	var titles := ["PICK A STYLE", "WHO LEADS?", "SIGN A PLAYER", "SIGN A PLAYER", "SIGN A PLAYER", "PICK A KEEPER", "READY?"]
	Kit.cut(front, titles[step], Vector2(34, 52), 46, PAPER, -1, look, ink(), maxf(0, 1 - fresh / .5) * .4)
	paint_steps(s)
	if step == 0:
		paint_finds(s)
	elif curated and step < 6:
		Kit.text(front, "Your first run is hand-picked to show you the best of the game.", Vector2(1246, 646), 15, GOLD, 1, .1)
	if step == 1:
		paint_methods(s)
	if step == 6:
		paint_ready(s)
	else:
		var rects := card_rects()
		for i in cards.size():
			paint_card(i, rects[i], s)
	paint_squad(s)
	paint_footer(s)

func paint_steps(s: Dictionary):
	var x := 1250.0
	for i in range(STEPS.size() - 1, -1, -1):
		var label: String = ("✓ " if i < step else "") + STEPS[i]
		var w := Kit.measure(label, 14) + 26
		x -= w
		var col: Color = GOLD if i == step else (s.panel if i < step else s.deep)
		Kit.plate(front, Rect2(x, 30, w - 6, 30), col, look, 2)
		Kit.text(front, label, Vector2(x + (w - 6) / 2 + 3, 45), 14, ink() if i == step else (PAPER if i < step else s.edge), 0, s.slant)
		x -= 4

func paint_methods(s: Dictionary):
	var x := 120.0
	for i in METHODS.size():
		var on := i == method
		var w := 330.0
		Kit.plate(front, Rect2(x, 112, w, 56), GOLD if on else s.deep, look, 3, PAPER if on else s.edge)
		Kit.text(front, METHODS[i], Vector2(x + 18, 131), 18, ink() if on else PAPER, -1, s.slant)
		Kit.text(front, METHOD_GIFT[i], Vector2(x + 18, 153), 13, ink() if on else s.glow, -1, .1)
		x += w + 26

func paint_card(i: int, r: Rect2, s: Dictionary):
	var chosen := i == pick
	var id = cards[i]
	var lift := -14.0 * minf(1, fresh / .12) if chosen else 0.0
	r = Rect2(r.position + Vector2(0, lift), r.size)
	var red := Kit.tint(look, "away")
	var fav := step != 0 and liked(id)
	Kit.plate(front, r, s.panel, look, 4, GOLD if chosen else (red if fav else s.edge))
	if chosen:
		Kit.ring(front, Kit.quad(r.grow(7), look), GOLD, 5)
	if step == 0:
		paint_style(id, r, s)
		return
	if step == 1 and method == 2 and not revealed:
		Kit.cut(front, "?", r.get_center() + Vector2(-20, 10), 120, GOLD, 0, look, ink())
		Kit.text(front, "Press to find out", r.get_center() + Vector2(0, 120), 15, PAPER, 0, .1)
		return
	var c = Roster.find(id)
	var compact := step == 1 and method == 0
	var size := 118.0 if compact else 210.0
	var face := head(id)
	if face:
		front.draw_set_transform(Vector2.ZERO)
		front.draw_texture_rect(face, Rect2(r.position.x + r.size.x / 2 - size / 2 + (0 if compact else 6), r.position.y + (2 if compact else 6), size, size), false)
	var y := r.position.y + (size + 12 if compact else size + 34)
	var tall := 22.0 if compact else 30.0
	tall = minf(tall, tall * (r.size.x - 22) / Kit.cut_width(c.display_name.to_upper(), tall, s.cut))
	Kit.cut(front, c.display_name.to_upper(), Vector2(r.position.x + r.size.x / 2 + 6, y), tall, PAPER, 0, look, ink())
	if compact:
		var line: String = c.special_name.to_upper() + (" · " + Handling.LABEL[c.style].to_upper() if c.style != &"" and r.size.x > 190 else "")
		Kit.text(front, line, Vector2(r.position.x + r.size.x / 2 + 4, y + 26), 13, GOLD, 0, s.slant)
		return
	var b := blurb(id)
	var x := r.position.x + 20
	var detail: String = c.special_name.to_upper()
	if b.stat != "" and c.special != &"":
		detail += " · %s %s" % [str(b.peak).trim_suffix(".0"), b.unit]
	elif c.is_keeper():
		detail = "KEEPER · %s %s m" % [b.stat, str(b.peak)]
	Kit.text(front, detail, Vector2(x, y + 38), 16, GOLD, -1, s.slant, 2)
	Kit.text(front, b.does, Vector2(x, y + 62), 14, PAPER, -1, .1)
	var tx := x
	if c.style != &"":
		var feel: String = Handling.LABEL[c.style].to_upper()
		var fw := Kit.measure(feel, 11) + 14
		front.draw_rect(Rect2(tx, y + 80, fw, 20), GOLD)
		Kit.text(front, feel, Vector2(tx + fw / 2, y + 90), 11, ink(), 0, 0)
		tx += fw + 6
	for tag in c.tags:
		var label := String(tag).to_upper()
		var w := Kit.measure(label, 11) + 14
		front.draw_rect(Rect2(tx, y + 80, w, 20), ink())
		Kit.text(front, label, Vector2(tx + w / 2, y + 90), 11, Color("8ee8d0"), 0, 0)
		tx += w + 6
	if fav:
		var label := "%s LIKE THIS ONE" % Philosophies.find(style).name.to_upper()
		var w := Kit.measure(label, 13) + 24
		Kit.plate(front, Rect2(r.get_center().x - w / 2, r.position.y - 16, w, 28), red, look, 2)
		Kit.text(front, label, Vector2(r.get_center().x + 4, r.position.y - 2), 13, PAPER, 0, .1)

func paint_style(id: StringName, r: Rect2, s: Dictionary):
	var p := Philosophies.find(id)
	paint_scene(id, r)
	var mid := r.get_center().x + 14
	var x := r.position.x + 28
	var y := r.position.y + SCENE_TALL
	var name: String = p.name.to_upper()
	var size := minf(28, 28 * (r.size.x - 40) / Kit.cut_width(name, 28, s.cut))
	Kit.cut(front, name, Vector2(mid + 4, y + 26), size, PAPER, 0, look, ink())
	y = para(p.pitch, Vector2(x, y + 58), r.size.x - 40, 14, PAPER)
	para(p.cost, Vector2(x, maxf(y, r.position.y + SCENE_TALL + 102)), r.size.x - 40, 14, Color("ffb3ad"))
	for k in Philosophies.BARS.size():
		var by := r.end.y - 112 + k * 17
		var n: int = p.bars[k]
		Kit.text(front, Philosophies.BARS[k], Vector2(x, by), 13, s.glow, -1, 0)
		for b in 5:
			var col: Color = s.deep if b >= n else (Color("7fe08a") if n >= 4 else (Color("ff8a7a") if n <= 2 else GOLD))
			front.draw_rect(Rect2(x + 92 + b * 23, by - 5, 20, 10), col)
	var level := Heat.unlocked(id)
	Kit.text(front, "HEAT", Vector2(x, r.end.y - 18), 13, s.glow, -1, 0)
	Kit.text(front, "%d of %d" % [level, Heat.TOP] if level > 0 else "Win a season to open it", Vector2(x + 92 if level > 0 else x + 46, r.end.y - 18), 13, GOLD if level > 0 else s.edge.lightened(.3), -1, 0)

## The little stage the figures stand on, one for each style.
func paint_scene(id: StringName, r: Rect2):
	var c: Array = SCENE.get(id, SCENE[&"sunday_league"])
	var box := Rect2(r.position + Vector2(36, 10), Vector2(r.size.x - 24, SCENE_TALL - 14)) # the card leans to the right
	var floor_y := box.end.y - 42
	var mid := box.get_center()
	front.draw_rect(box, c[0])
	match id:
		&"tiki_taka": # disco lights, and a floor that blinks
			for k in 5:
				var a := PI * .5 + sin(since * 1.3 + k * 1.25) * .75
				var tip := Vector2(mid.x, box.position.y) + Vector2.from_angle(a) * 125
				front.draw_colored_polygon(PackedVector2Array([Vector2(mid.x, box.position.y), tip + Vector2(-15, 0), tip + Vector2(15, 0)]), Color([c[2], Color("5ce0ff"), Color("ff7ac0")][k % 3], .28))
		&"bruisers": # a red wall with cracks in it
			for k in 4:
				var at := Vector2(box.position.x + 24 + k * 60, box.position.y + 26 + (k % 2) * 34)
				front.draw_polyline(PackedVector2Array([at, at + Vector2(9, 15), at + Vector2(1, 27), at + Vector2(13, 44)]), c[0].darkened(.4), 4)
				front.draw_line(at + Vector2(9, 15), at + Vector2(23, 21), c[0].darkened(.4), 3)
		&"counter_punch": # speed lines
			for k in 9:
				var at := fposmod(k * 71.0 - since * 420.0, box.size.x + 90) - 90
				var from := maxf(box.position.x, box.position.x + at)
				var to := minf(box.end.x, box.position.x + at + 80)
				if to > from:
					front.draw_line(Vector2(from, box.position.y + 12 + k * 14), Vector2(to, box.position.y + 12 + k * 14), Color(c[2], .45), 4)
		_: # a sunny morning
			front.draw_circle(box.position + Vector2(200, 30), 19, c[2])
			for k in 2:
				var at := Vector2(box.position.x + 40 + fposmod(since * 7 + k * 95, 150), box.position.y + 28 + k * 24)
				for puff in [Vector2(-14, 3), Vector2(0, -3), Vector2(14, 3)]:
					front.draw_circle(at + puff, 11, Color(1, 1, 1, .85))
	front.draw_rect(Rect2(box.position.x, floor_y, box.size.x, box.end.y - floor_y), c[1])
	if id == &"tiki_taka":
		for k in 12:
			if (k + int(since * 3.8)) % 3 == 0:
				front.draw_rect(Rect2(box.position.x + (k % 6) * box.size.x / 6, floor_y + (k / 6) * 21, box.size.x / 6, 21), Color(c[2], .75))
	front.draw_rect(box, ink(), false, 4)

## What the style you are on lets you find: its two relics, open or still locked.
func paint_finds(s: Dictionary):
	var ids: Array = Relics.of_style(cards[pick])
	Kit.text(front, "RELICS TO UNLOCK", Vector2(104, 602), 13, s.glow, -1, .1)
	Kit.text(front, "They turn up in every style.", Vector2(104, 628), 13, s.edge.lightened(.3), -1, 0)
	for k in ids.size():
		var info: Dictionary = Relics.find(ids[k])
		var shut := Relics.locked(ids[k])
		var x := 330.0 + k * 440
		Kit.plate(front, Rect2(x, 588, 426, 62), s.deep, look, 3, s.edge if shut else GOLD)
		var art: Texture2D = Kit.icon(ids[k])
		if art:
			front.draw_texture_rect(art, Rect2(x + 14, 593, 52, 52), false, Color(.02, .02, .06, .75) if shut else Color.WHITE)
		if shut:
			Kit.cut(front, "?", Vector2(x + 40, 619), 26, s.edge.lightened(.3), 0, look, ink())
		Kit.text(front, "Beat the boss of act %d with %s" % [info.boss, Philosophies.find(cards[pick]).name] if shut else String(info.name).to_upper(), Vector2(x + 78, 602 if not shut else 619), 14, PAPER if shut else GOLD, -1, 0)
		if not shut:
			para(info.pitch, Vector2(x + 78, 619), 334, 12, PAPER)

func para(s: String, at: Vector2, width: float, size: int, col: Color) -> float:
	var line := ""
	var y := at.y
	for word in s.split(" "):
		var next := word if line == "" else line + " " + word
		if Kit.measure(next, size) > width and line != "":
			Kit.text(front, line, Vector2(at.x, y), size, col, -1, .08)
			y += size + 8
			line = word
		else:
			line = next
	if line != "":
		Kit.text(front, line, Vector2(at.x, y), size, col, -1, .08)
	return y + size + 8

func paint_ready(s: Dictionary):
	var mine := squad()
	Kit.plate(front, Rect2(90, 116, 520, 352), s.panel, look, 4, home())
	Kit.cut(front, "YOU", Vector2(130, 160), 32, PAPER, -1, look, ink())
	Kit.text(front, Philosophies.find(style).name.to_upper(), Vector2(130, 198), 20, GOLD, -1, s.slant, 2)
	for i in mine.size():
		var face := head(mine[i])
		if face:
			front.draw_texture_rect(face, Rect2(110 + i * 96, 240, 110, 110), false)
		Kit.text(front, Roster.find(mine[i]).display_name.to_upper(), Vector2(164 + i * 96, 366), 12, PAPER, 0, .1)
	Kit.text(front, "CAPTAIN", Vector2(164, 232), 11, GOLD, 0, .1)
	Kit.cut(front, "VS", Vector2(640, 296), 52, GOLD, 0, look, ink(), maxf(0, 1 - fresh / .6) * .5)
	Kit.plate(front, Rect2(680, 116, 520, 352), s.panel, look, 4, Kit.tint(look, "away"))
	Kit.cut(front, String(opponent.name).to_upper(), Vector2(720, 160), 32, PAPER, -1, look, ink())
	if opponent.pool == "easy":
		Kit.plate(front, Rect2(1060, 132, 116, 28), GOLD, look, 2)
		Kit.text(front, "WARM-UP", Vector2(1118, 146), 14, ink(), 0, .1)
	Kit.text(front, Philosophies.find(away_style).name.to_upper(), Vector2(720, 198), 20, GOLD, -1, s.slant, 2)
	for i in opponent.squad.size():
		var c = Roster.find(opponent.squad[i])
		var face := Tint.picture(Looks.texture(look, c.art, "head"), 1)
		if face:
			front.draw_texture_rect(face, Rect2(700 + i * 96, 240, 110, 110), false)
		Kit.text(front, c.display_name.to_upper(), Vector2(754 + i * 96, 366), 12, PAPER, 0, .1)
	para(Philosophies.find(style).pitch, Vector2(130, 404), 440, 14, PAPER)
	var keepsake := Relics.find(Relics.keepsake(captain, seed)) if captain != &"" else {}
	if not keepsake.is_empty():
		Kit.text(front, "RELIC  %s: %s" % [String(keepsake.name).to_upper(), keepsake.pitch], Vector2(130, 444), 13, GOLD, -1, .1)
	para(Philosophies.find(away_style).pitch, Vector2(720, 404), 440, 14, PAPER)
	paint_modes(s)

## Two rows on the Ready step, three once a heat has been won.
func rows() -> int:
	return 3 if Heat.unlocked(style) > 0 else 2

func chip_rects(r: int) -> Array:
	var out := []
	var tall := 74.0 if rows() == 2 else 42.0
	var y := 482.0 + r * (86.0 if rows() == 2 else 50.0)
	if r == 2:
		return [Rect2(250, y, 950, tall)]
	for i in 3:
		out.append(Rect2(250 + i * 322, y, 306, tall))
	return out

## Match format, difficulty and heat, under the two teams. Up and down pick the row.
func paint_modes(s: Dictionary):
	for r in rows():
		var on_row := r == row
		var rects := chip_rects(r)
		Kit.text(front, ["MATCH", "DIFFICULTY", "HEAT"][r], Vector2(96, rects[0].position.y + (37 if rows() == 2 else 27)), 18, GOLD if on_row else s.edge, -1, s.slant, 2)
		if r == 2:
			var box: Rect2 = rects[0]
			var level := mini(heat, Heat.unlocked(style))
			var on := level > 0
			Kit.plate(front, box, (GOLD if on_row else GOLD.darkened(.35)) if on else s.deep, look, 3, PAPER if on_row else s.edge)
			var arrows := ("<  " if level > 0 else "   ") + ("HEAT %d: %s" % [level, String(Heat.find(level).name).to_upper()] if on else "NO HEAT") + ("  >" if level < Heat.unlocked(style) else "")
			Kit.text(front, arrows, Vector2(box.position.x + 16, box.position.y + 27), 18, ink() if on else PAPER, -1, s.slant)
			Kit.text(front, "%s: %d of %d unlocked" % [Philosophies.find(style).name, Heat.unlocked(style), Heat.TOP], Vector2(box.end.x - 16, box.position.y + 27), 13, ink() if on else s.glow, 1, s.slant)
			continue
		for i in 3:
			var item: Dictionary = Run.FORMATS[i] if r == 0 else Difficulty.find(i)
			var on := i == (format if r == 0 else mode)
			var box: Rect2 = rects[i]
			var fill: Color = (GOLD if on_row else GOLD.darkened(.35)) if on else s.deep
			Kit.plate(front, box, fill, look, 3, PAPER if on and on_row else s.edge)
			Kit.text(front, String(item.name).to_upper(), Vector2(box.position.x + 16, box.position.y + (22 if rows() == 2 else 27)), 18, ink() if on else PAPER, -1, s.slant)
			if rows() == 2:
				para(item.pitch, Vector2(box.position.x + 16, box.position.y + 44), box.size.x - 30, 12, ink() if on else s.glow)
	if rows() == 3:
		# Three rows leave room for one line: what the chosen thing on this row does.
		var said: String = [Run.FORMATS[format].pitch, Difficulty.find(mode).pitch, Heat.find(mini(heat, Heat.unlocked(style))).pitch + (" Plus every heat below." if heat > 1 else "")][row]
		Kit.text(front, said, Vector2(250, 645), 14, PAPER, -1, .1)

## Your team so far, small, under the cards.
func paint_squad(s: Dictionary):
	if step in [0, 6]:
		return
	var y := 596.0
	var x := 40.0
	var slots: Array = [captain] + signed + ([keeper] if keeper != &"" else [])
	for i in 5:
		var id = slots[i] if i < slots.size() and slots[i] != &"" else &""
		var r := Rect2(x + i * 74, y - 4, 62, 62)
		if id == &"":
			var pts := PackedVector2Array()
			for k in 25:
				pts.append(r.get_center() + Vector2.from_angle(TAU * k / 24) * 29)
			front.draw_set_transform(Vector2.ZERO)
			front.draw_polyline(pts, s.edge, 3, true)
			if i == 0:
				Kit.text(front, "C", r.get_center(), 16, s.edge, 0, 0)
			elif i == 4:
				Kit.text(front, "GK", r.get_center(), 14, s.edge, 0, 0)
		else:
			front.draw_circle(r.get_center(), 31, s.deep)
			var face := head(id)
			if face:
				front.draw_texture_rect(face, Rect2(r.position - Vector2(10, 14), Vector2(82, 82)), false)
	var info := x + 5 * 74 + 10
	if step >= 1:
		Kit.text(front, Philosophies.find(style).name.to_upper(), Vector2(info, y + 14), 17, Kit.tint(look, "away").lightened(.2), -1, s.slant, 2)
	if captain != &"":
		Kit.text(front, "Captain: %s" % Roster.find(captain).display_name, Vector2(info, y + 38), 14, PAPER, -1, .1)
	if rerolls > 0:
		Kit.text(front, "Rerolls: %d" % rerolls, Vector2(info + 190, y + 38), 14, GOLD, -1, .1)

func paint_footer(s: Dictionary):
	front.draw_rect(Rect2(0, 660, 1340, 60), s.deep)
	front.draw_rect(Rect2(0, 660, 1340, 3), s.edge)
	var at_x := 30.0
	var items := [[Keys.label("move",pad), "Browse"]]
	if step == 1:
		items = [[Keys.pair("move_left", "move_right", pad), "Browse"], [Keys.pair("move_up", "move_down", pad), "How to pick"]]
	if step == 6:
		items = [[Keys.pair("move_up", "move_down", pad), "Match, difficulty or heat" if rows() == 3 else "Match or difficulty"], [Keys.pair("move_left", "move_right", pad), "Change"]]
	if step in [2, 3, 4] and rerolls > 0 and not rerolled:
		items.append([Keys.label("cross",pad), "Reroll (%d)" % rerolls])
	items.append([Keys.label("shoot",pad), "Back"])
	for item in items:
		at_x += Kit.hint(front, Vector2(at_x, 691), item[0], item[1], look) + 24
	var label := "Kick off"
	match step:
		0: label = "Play %s" % Philosophies.find(cards[pick]).name
		1: label = "Flip the card" if method == 2 and not revealed else "Lead with %s" % Roster.find(cards[pick]).display_name
		2, 3, 4: label = "Sign %s" % Roster.find(cards[pick]).display_name
		5: label = "Sign %s" % Roster.find(cards[pick]).display_name
	var key := "A" if pad else "Enter"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(label, 17) + 40
	Kit.plate(front, Rect2(1250 - w, GO.position.y + 2, w, 40), home().darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(front, Vector2(1250 - w + 18, 691), key, label, look)
