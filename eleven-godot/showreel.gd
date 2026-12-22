extends Node2D
## A little film of a style of play, drawn live and looped: the team does what the style is about.
## It fills the screen behind the style step of a new run (setup.gd) and the main menu (title.gd).
## Every scene is a script in REEL. Times are seconds, places are screen pixels (soles), and a
## bigger y is nearer to you, so bigger. Nothing here touches the match.
## shows.gd has more scripts, for the players, the cards, the tunnel and the bosses. They may also
## have: place (arenas.gd), goal (x), zoom, weather, board (a sign), face (1 or -1) and once.
signal ended() # a loop is over

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Figure = preload("res://figure.gd")
const Tint = preload("res://run/tint.gd")
const Arenas = preload("res://arenas.gd")
const PAPER := Color("fff7e2")
const INK := Color("0d1020")
const WIPE := .38 # s the sweep between two scenes takes
const STRIDE := 29.2 # px a figure at scale 1 covers for one m/s
const FAR := 400.0 # sole height where a figure is SMALL, and where it is BIG
const NEAR := 545.0
const SMALL := 1.9
const BIG := 2.75

## cast: who and which team. path: for each of them [t, x, y]. ball: ["hold", t, who] or
## ["fly", t, seconds, to (who or place), height]. do: [t, what, ...], see happen().
const REEL := {
	&"sunday_league": {"len": 9.6, "tone": Color("ffe9a0"), "cast": [["platypus", 0], ["skull", 0], ["moth", 0]],
		"path": [
			[[0, 660, 535]],
			[[0, 905, 470], [6.9, 905, 470], [7.5, 890, 470]],
			[[0, 1130, 530]]],
		"ball": [["hold", 0, 0], ["fly", .9, 1.1, 1, 210], ["fly", 2.0, 1.1, 2, 230], ["fly", 3.1, 1.3, 0, 260], ["fly", 4.4, 1.2, 1, 250], ["fly", 5.6, .7, Vector2(1010, 500), 90], ["fly", 6.3, .5, Vector2(1060, 520), 30], ["hold", 6.8, 2]],
		"do": [[0, "mood", 0, "lazy"], [0, "mood", 1, "lazy"], [0, "mood", 2, "lazy"],
			[.8, "act", 0, "pass"], [1.95, "act", 1, "header"], [3.0, "act", 2, "pass"], [4.3, "act", 0, "shoot"],
			[5.6, "stun", 1, 2.6], [5.6, "say", 1, "BONK!"], [5.6, "shake", 8], [6.2, "mood", 0, "cheer"], [6.5, "mood", 2, "cheer"], [8.4, "mood", 1, "sulk"]]},
	&"bruisers": {"len": 8.0, "tone": Color("ff7a3d"), "cast": [["troll", 0], ["yeti", 0], ["chilli", 0], ["gull", 1], ["king", 1]],
		"path": [
			[[0, 520, 540], [1.2, 520, 540], [2.0, 860, 530], [2.6, 780, 535]],
			[[0, 1150, 425], [3.6, 1150, 425], [4.5, 1080, 430]],
			[[0, 640, 420], [4.7, 640, 420], [5.5, 940, 480], [5.8, 920, 480]],
			[[0, 1390, 520], [.5, 1330, 525], [2.0, 915, 530], [2.35, 1000, 545]],
			[[0, 1400, 470], [4.4, 1380, 470], [5.5, 1040, 482], [5.9, 1200, 505]]],
		"ball": [["hold", 0, 3], ["fly", 2.0, .4, Vector2(850, 545), 60], ["hold", 2.5, 0], ["fly", 3.5, 1.0, 1, 330], ["fly", 4.5, .55, Vector2(1480, 300), 60]],
		"do": [[0, "mood", 0, "angry"], [0, "mood", 1, "angry"], [0, "mood", 2, "angry"], [1.2, "mood", 0, ""], [1.35, "act", 0, "charge"],
			[2.0, "stun", 3, 9.0], [2.0, "say", 3, "CRUNCH!"], [2.0, "shake", 20], [2.0, "dust", 3], [3.4, "act", 0, "cross"], [3.5, "shake", 6], [3.5, "dust", 0],
			[4.3, "act", 1, "header"], [4.5, "say", 1, "THUMP!"], [4.5, "shake", 12], [4.7, "mood", 2, ""],
			[5.5, "stun", 4, 9.0], [5.5, "say", 4, "BONK!"], [5.5, "shake", 16], [5.5, "dust", 4], [6.0, "mood", 0, "angry"], [6.0, "mood", 1, "angry"], [6.2, "mood", 2, "angry"]]},
	&"counter_punch": {"len": 8.2, "tone": Color("8fd6ff"), "cast": [["hound", 0], ["gull", 0], ["skull", 0], ["inky", 1], ["bucket", 1]],
		"cam": [[0, 0], [2.0, 0], [2.6, 260], [5.2, 2300], [5.9, 2560], [8.2, 2560]],
		"path": [
			[[0, 560, 500], [1.2, 560, 500], [1.75, 880, 505], [2.1, 960, 505], [5.4, 3300, 500], [5.9, 3420, 500]],
			[[0, 760, 425], [1.8, 760, 425], [2.1, 860, 428], [3.0, 1768, 432], [5.2, 3320, 440], [5.7, 3420, 440]],
			[[0, 520, 545], [1.8, 520, 545], [2.2, 640, 545], [5.4, 3060, 545], [5.8, 3150, 545]],
			[[0, 1240, 495], [1.75, 960, 500], [2.6, 930, 500]],
			[[0, 3690, 470], [4.9, 3690, 470], [5.4, 3660, 500]]],
		"ball": [["hold", 0, 3], ["hold", 1.75, 0], ["fly", 3.2, .55, 1, 60], ["hold", 3.75, 1], ["fly", 5.15, .42, Vector2(3730, 400), 60]],
		"do": [[0, "mood", 0, "ready"], [0, "mood", 1, "ready"], [0, "mood", 2, "ready"], [1.2, "mood", 0, ""], [1.75, "say", 0, "MINE!"], [1.75, "stun", 3, 2.0], [1.75, "shake", 8],
			[1.8, "mood", 1, ""], [1.8, "mood", 2, ""], [2.2, "rush", 3.3], [3.15, "act", 0, "pass"], [5.05, "act", 1, "shoot"], [5.2, "act", 4, "save"],
			[5.57, "goal"], [5.57, "shake", 14], [5.57, "say", 1, "GOAL!"], [5.95, "mood", 0, "cheer"], [5.8, "mood", 1, "cheer"], [6.0, "mood", 2, "cheer"], [6.2, "mood", 4, "sulk"]]},
	&"tiki_taka": {"len": 9.6, "tone": Color("ffd34a"), "cast": [["king", 0], ["inky", 0], ["chameleon", 0], ["chilli", 1], ["hound", 1]],
		"path": [
			[[0, 640, 520]],
			[[0, 920, 415]],
			[[0, 1190, 525]],
			[[0, 780, 480], [.8, 780, 480], [1.5, 880, 440], [2.4, 1090, 490], [3.1, 760, 495], [3.7, 880, 445], [4.2, 1070, 480], [4.7, 780, 490], [5.1, 890, 450], [5.5, 1040, 480], [5.9, 800, 490], [6.2, 830, 485]],
			[[0, 1050, 505], [1.2, 1050, 505], [2.0, 950, 465], [2.9, 1080, 515], [3.6, 800, 520], [4.1, 930, 470], [4.6, 1070, 515], [5.0, 820, 520], [5.4, 940, 475], [5.9, 1060, 515], [6.3, 1020, 520]]],
		"ball": [["hold", 0, 0], ["fly", .7, .7, 1, 14], ["hold", 1.4, 1], ["fly", 1.6, .6, 2, 14], ["hold", 2.2, 2], ["fly", 2.35, .65, 0, 14], ["hold", 3.0, 0], ["fly", 3.1, .45, 1, 14], ["hold", 3.55, 1], ["fly", 3.62, .4, 2, 14], ["hold", 4.02, 2],
			["fly", 4.08, .42, 0, 14], ["hold", 4.5, 0], ["fly", 4.55, .32, 1, 14], ["fly", 4.9, .3, 2, 14], ["fly", 5.22, .34, 0, 14], ["fly", 5.58, .28, 1, 14], ["fly", 5.88, .28, 2, 14], ["hold", 6.16, 2]],
		"do": [[.65, "act", 0, "pass"], [1.55, "act", 1, "pass"], [2.3, "act", 2, "pass"], [3.05, "act", 0, "pass"], [3.57, "act", 1, "pass"], [4.03, "act", 2, "pass"], [4.5, "act", 0, "pass"], [4.87, "act", 1, "pass"], [5.2, "act", 2, "pass"], [5.55, "act", 0, "pass"], [5.86, "act", 1, "pass"],
			[1.4, "count", 1], [2.2, "count", 2], [3.0, "count", 3], [3.55, "count", 4], [4.02, "count", 5], [4.5, "count", 6], [4.87, "count", 7], [5.2, "count", 8], [5.56, "count", 9], [5.86, "count", 10],
			[6.2, "stun", 3, 9.0], [6.3, "stun", 4, 9.0], [6.25, "say", 3, "PUFF..."], [6.4, "mood", 0, "dance"], [6.4, "mood", 1, "dance"], [6.4, "mood", 2, "dance"]]},
}

var look := Looks.CHOSEN
var id := &""
var film := {}
var hops := {} # who -> [age, seconds, height]
var fasts := {} # who -> seconds left with streaks
var sizes := {} # who -> how big, 1 is normal
var comes := {} # who -> ["rise" or "drop", when he is there]
var props := [] # [kind, where, seconds, extra, age]
var hot := 0.0
var banner := ["", 0.0, 9.0] # text, seconds, age
var t := 0.0
var clock := 0.0
var swept := 9.0 # seconds since the scene came on
var figures := {} # scene -> its figures
var was := [] # where they stood a moment ago
var phase := []
var stun := []
var words := [] # [who, text, age]
var dust := [] # [place, age]
var shake := 0.0
var rushing := 0.0
var count := 0
var counted := 9.0
var scored := -1.0
var trail := []
var spin := 0.0
var back := Node2D.new()
var crowd := Node2D.new()
var over := Node2D.new()

func _ready():
	for layer in [back, crowd, over]:
		add_child(layer)
	back.draw.connect(paint_back)
	over.draw.connect(paint_over)
	over.z_index = 26
	visible = false

## Starts the film of a style, from the top.
func play(style: StringName, script := {}):
	if script.is_empty() and not REEL.has(style):
		style = &"sunday_league"
	if id != &"" and figures.has(id):
		for f in figures[id]:
			f.visible = false
		if not REEL.has(id): # there are many of these: only the four styles are kept
			for f in figures[id]:
				f.queue_free()
			figures.erase(id)
	id = style
	film = script if not script.is_empty() else REEL[style]
	if not figures.has(id):
		figures[id] = []
		for who in film.cast:
			var f = Figure.new()
			crowd.add_child(f)
			f.setup(Looks.NAMES.find(who[0]), who[1], look, who[2] if who.size() > 2 else &"")
			figures[id].append(f)
	visible = true
	swept = 0.0
	rewind()
	step(0)

func stop():
	visible = false

func set_look(to: int):
	look = to
	for scene in figures:
		for f in figures[scene]:
			f.set_look(to)

func rewind():
	t = 0.0
	was = []
	phase = []
	stun = []
	words = []
	dust = []
	trail = []
	shake = 0.0
	rushing = 0.0
	count = 0
	hops = {}
	fasts = {}
	sizes = {}
	comes = {}
	props = []
	hot = 0.0
	banner = ["", 0.0, 9.0]
	scored = -1.0
	for i in figures[id].size():
		var f = figures[id][i]
		f.visible = true
		f.mood("")
		f.acting = ""
		f.side = film.get("face", 1 if film.cast[i][1] == 0 else -1)
		was.append(spot(i, 0))
		phase.append(0.0)
		stun.append(0.0)
	happen(-1, 0)

## The figure in place i of this scene.
func actor(i: int):
	return figures[id][i]

static func along(rows: Array, at: float) -> Array:
	var n := rows.size()
	if at <= rows[0][0]:
		return rows[0].slice(1)
	for i in range(1, n):
		if at < rows[i][0]:
			var a: Array = rows[i - 1]
			var b: Array = rows[i]
			var k: float = (at - a[0]) / (b[0] - a[0])
			var out := []
			for c in range(1, a.size()):
				out.append(lerpf(a[c], b[c], k))
			return out
	return rows[n - 1].slice(1)

## Where he stands in the scene, before the camera has moved.
func spot(i: int, at: float) -> Vector2:
	var p := along(film.path[i], at)
	return Vector2(p[0], p[1])

func cam(at: float) -> float:
	return along(film.cam, at)[0] if film.has("cam") else 0.0

func size_at(y: float) -> float:
	return lerpf(SMALL, BIG, (y - FAR) / (NEAR - FAR)) * float(film.get("zoom", 1.0))

## How far off the ground he is.
func height(i: int) -> float:
	if hops.has(i):
		var k: float = hops[i][0] / hops[i][1]
		return hops[i][2] * 4 * k * (1 - k)
	if comes.has(i) and comes[i][0] == "drop":
		return 760 * maxf(0, minf(1, (comes[i][1] - t) / .45))
	return 0.0

## Where a prop is: a place, or whoever it belongs to.
func spot_of(where) -> Vector2:
	return actor(where).position if where is int else where - Vector2(cam(t), 0)

func feet(i: int, at: float) -> Vector2:
	var p := spot(i, at)
	return p + Vector2(actor(i).side * 27 * size_at(p.y) * float(sizes.get(i, 1.0)), 6 - (height(i) if at == t else 0.0))

## [place on the ground, height over it, is it flying]
func ball_at(at: float) -> Array:
	var list: Array = film.ball
	var now := 0
	if list.is_empty():
		return [Vector2(-900, 500), 0.0, false]
	for k in list.size():
		if list[k][1] <= at:
			now = k
	var e: Array = list[now]
	if e[0] == "hold":
		return [feet(e[2], at), 0.0, false]
	var from := Vector2.ZERO
	if now == 0: # it lies there from the start
		from = e[3] if not e[3] is int else feet(e[3], at)
		return [from, 0.0, false]
	var before: Array = list[now - 1]
	from = feet(before[2], e[1]) if before[0] == "hold" else (feet(before[3], e[1]) if before[3] is int else before[3])
	var to: Vector2 = feet(e[3], e[1] + e[2]) if e[3] is int else e[3]
	var k := minf(1, (at - e[1]) / e[2])
	var bend: float = e[5] if e.size() > 5 else 0.0
	return [from.lerp(to, k) + Vector2(0, bend * 4 * k * (1 - k)), e[4] * 4 * k * (1 - k), k < 1]

## Everything in the script between two moments.
func happen(from: float, to: float):
	for e in film.do:
		if e[0] <= from or e[0] > to:
			continue
		match e[1]:
			"act": actor(e[2]).act(e[3])
			"mood": actor(e[2]).mood(e[3])
			"stun": stun[e[2]] = e[3]
			"say": words.append([e[2], e[3], 0.0])
			"shake": shake = maxf(shake, e[2])
			"dust": dust.append([spot(e[2], e[0]), 0.0])
			"rush": rushing = e[2]
			"count":
				count = e[2]
				counted = 0.0
			"goal": scored = 0.0
			"hop": hops[e[2]] = [0.0, e[3], e[4]]
			"fast": fasts[e[2]] = e[3]
			"size": sizes[e[2]] = e[3]
			"rise", "drop": comes[e[2]] = [e[1], e[3]]
			"prop": props.append([e[2], e[3], e[4], e[5], 0.0])
			"hot": hot = e[2]
			"big": banner = [e[2], e[3], 0.0]

func _process(dt):
	if visible:
		step(minf(dt, .05))

func step(dt: float):
	clock += dt
	swept += dt
	counted += dt
	shake = maxf(0, shake - dt * 42)
	rushing = maxf(0, rushing - dt)
	if scored >= 0:
		scored += dt
	var before := t
	t += dt
	if film.get("once", false):
		t = minf(t, film.len)
	elif t >= film.len:
		ended.emit()
		if t >= film.len: # nobody put on another one
			swept = 0.0
			rewind()
			before = 0.0
	happen(before, t)
	for w in words:
		w[2] += dt
	words = words.filter(func(w): return w[2] < 1.1)
	for d in dust:
		d[1] += dt
	dust = dust.filter(func(d): return d[1] < .7)
	for p in props:
		p[4] += dt
	props = props.filter(func(p): return p[4] < p[2])
	for i in hops.keys():
		hops[i][0] += dt
		if hops[i][0] >= hops[i][1]:
			hops.erase(i)
	for i in fasts.keys():
		fasts[i] -= dt
		if fasts[i] <= 0:
			fasts.erase(i)
	hot = maxf(0, hot - dt)
	banner[2] += dt
	var holder := -1
	for e in film.ball:
		if e[1] <= t:
			holder = e[2] if e[0] == "hold" else -1
	var x := cam(t)
	for i in figures[id].size():
		var f = actor(i)
		var p := spot(i, t)
		var s := size_at(p.y) * float(sizes.get(i, 1.0))
		var v: Vector2 = (p - was[i]) / maxf(dt, .001) / (STRIDE * s) if dt > 0 else Vector2.ZERO
		v = v.limit_length(22)
		was[i] = p
		stun[i] = maxf(0, stun[i] - dt)
		if v.length() > .3:
			phase[i] += v.length() * 1.714 * dt
		elif f.feeling == "" and stun[i] <= 0 and not film.ball.is_empty(): # eyes on the ball
			var off: float = ball_at(t)[0].x - p.x
			if absf(off) > 60:
				f.side = 1 if off > 0 else -1
		f.held = holder == i
		f.pose(v, phase[i], 0, stun[i])
		f.advance(dt)
		if not film.ball.is_empty() and v.x and absf(v.x) > .5:
			f.side = 1 if v.x > 0 else -1
		f.position = p - Vector2(x, height(i))
		if comes.has(i) and comes[i][0] == "rise": # out of the ground, or out of a crate
			f.visible = t > comes[i][1] - .55
			s *= clampf((t - comes[i][1] + .55) / .5, .05, 1)
		f.scale = Vector2(s, s)
		f.z_index = clampi(int((p.y - FAR) / 6), 0, 25)
	var b := ball_at(t)
	spin += dt * (14 if b[2] else 3)
	trail.push_front([b[0], b[1]])
	if trail.size() > 9 + count:
		trail.pop_back()
	position = Vector2(sin(clock * 71), cos(clock * 83)) * shake
	back.queue_redraw()
	over.queue_redraw()

# ---------------------------------------------------------------- the places

func shape(pts: Array, col: Color):
	back.draw_colored_polygon(PackedVector2Array(pts), col)

func bands(top: Color, low: Color, from: float, to: float, n := 7): # flat bands, as if painted
	for k in n:
		back.draw_rect(Rect2(-30, from + (to - from) * k / n, 1340, (to - from) / n + 1), top.lerp(low, float(k) / (n - 1)))

func paint_back():
	if id == &"":
		return
	if film.has("place"):
		Arenas.paint(self, back, film.place)
		if film.has("goal"):
			goal(film.goal)
	match id:
		&"sunday_league": village()
		&"bruisers": yard()
		&"counter_punch": floodlit()
		&"tiki_taka": club()
	for i in figures[id].size():
		var f = actor(i)
		if not f.visible:
			continue
		back.draw_set_transform(f.position + Vector2(0, 2 + height(i)), 0, Vector2(1, .26))
		back.draw_circle(Vector2.ZERO, 36 * f.scale.x, Color(INK, .34), true, -1, true)
	back.draw_set_transform(Vector2.ZERO)

## A Sunday morning on the village green.
func village():
	bands(Color("5fb4e6"), Color("fbe6b4"), -30, 350)
	var sun := Vector2(1090, 105)
	for k in 12:
		var a := clock * .1 + k * TAU / 12
		shape([sun, sun + Vector2.from_angle(a) * 900, sun + Vector2.from_angle(a + .2) * 900], Color(1, .96, .72, .13))
	back.draw_circle(sun, 66, Color("fff0a8"), true, -1, true)
	back.draw_circle(sun, 50, Color("ffdc5e"), true, -1, true)
	for k in 4:
		var at := Vector2(fposmod(k * 390.0 + clock * (9 + k * 3), 1560) - 140, 80 + (k * 67) % 130)
		for p in [[-52, 8, 26], [-18, -10, 36], [24, -4, 32], [58, 10, 22]]:
			back.draw_circle(at + Vector2(p[0], p[1] + 7), p[2], Color("c9dcec"), true, -1, true)
		for p in [[-52, 8, 26], [-18, -10, 36], [24, -4, 32], [58, 10, 22]]:
			back.draw_circle(at + Vector2(p[0], p[1]), p[2], Color("fffdf4"), true, -1, true)
	for k in 7: # hills
		back.draw_circle(Vector2(k * 230 - 40, 420 + (k % 3) * 22), 168, Color("9ccb7c"), true, -1, true)
	# the clubhouse: tea at half-time
	shape([Vector2(560, 352), Vector2(560, 262), Vector2(760, 262), Vector2(760, 352)], INK)
	shape([Vector2(567, 352), Vector2(567, 268), Vector2(753, 268), Vector2(753, 352)], Color("f3e3c0"))
	shape([Vector2(536, 270), Vector2(596, 206), Vector2(724, 206), Vector2(784, 270)], INK)
	shape([Vector2(550, 263), Vector2(600, 213), Vector2(720, 213), Vector2(770, 263)], Color("d2553f"))
	back.draw_rect(Rect2(588, 288, 54, 36), INK)
	back.draw_rect(Rect2(593, 293, 44, 26), Color("8fd3ee"))
	back.draw_rect(Rect2(684, 284, 44, 68), INK)
	back.draw_rect(Rect2(690, 290, 32, 62), Color("5f8f58"))
	for k in 9: # trees
		var at := Vector2([-10, 120, 260, 420, 850, 960, 1080, 1200, 1300][k], 336 + (k % 2) * 10)
		var sway := sin(clock * .9 + k) * 4
		back.draw_line(at + Vector2(0, 24), at + Vector2(sway * .4, -30), Color("5b3d2b"), 13)
		for p in [[-30, -52, 36], [28, -54, 38], [0, -86, 40]]:
			back.draw_circle(at + Vector2(p[0] + sway, p[1]), p[2] + 5, INK, true, -1, true)
		for p in [[-30, -52, 36], [28, -54, 38], [0, -86, 40]]:
			back.draw_circle(at + Vector2(p[0] + sway, p[1]), p[2], Color("4f9a48") if k % 2 else Color("5fae4e"), true, -1, true)
		back.draw_circle(at + Vector2(10 + sway, -94), 17, Color("86cb63"), true, -1, true)
	grass(Color("69b84e"), Color("5cab46"), 0)
	for side in 2: # bunting
		var a := Vector2(-20 + side * 660, 150)
		var b := Vector2(660 + side * 660, 150)
		var last := a
		for k in range(1, 15):
			var q := k / 14.0
			var p := a.lerp(b, q) + Vector2(0, sin(q * PI) * 58 + sin(clock * 2 + k) * 3)
			back.draw_line(last, p, INK, 3)
			shape([last.lerp(p, .15), last.lerp(p, .85), last.lerp(p, .5) + Vector2(sin(clock * 3 + k) * 4, 30)], [Color("e8443c"), Color("ffce32"), Color("4a90e8"), PAPER][k % 4])
			last = p
	for k in 26: # daisies
		var at := Vector2((k * 197) % 1270, 392 + (k * 83) % 300)
		back.draw_circle(at, 5, PAPER, true, -1, true)
		back.draw_circle(at, 2.2, Color("ffce32"))

func grass(a: Color, b: Color, x: float):
	back.draw_rect(Rect2(-30, 350, 1340, 400), a)
	for k in range(-1, 9):
		var l := k * 190 - fposmod(x, 380)
		if k % 2 == 0:
			shape([Vector2(l + 80, 350), Vector2(l + 236, 350), Vector2(l + 210, 750), Vector2(l - 50, 750)], b)
	back.draw_line(Vector2(-30, 352), Vector2(1310, 352), INK, 5)
	back.draw_line(Vector2(-30, 384), Vector2(1310, 384), Color(PAPER, .75), 5)

## The Bruisers' yard: brick, smoke and flares.
func yard():
	bands(Color("2c0d1c"), Color("b8352f"), -30, 350)
	for k in 4: # chimneys
		var x: float = [60, 330, 900, 1190][k]
		shape([Vector2(x - 24, 350), Vector2(x - 17, 60 + k % 2 * 40), Vector2(x + 17, 60 + k % 2 * 40), Vector2(x + 24, 350)], Color("22101c"))
		for n in 5:
			var q := fposmod(clock * .16 + n * .2, 1.0)
			back.draw_circle(Vector2(x + q * 110, 56 + k % 2 * 40 - q * 130), 14 + q * 44, Color(.16, .07, .12, .55 * (1 - q)), true, -1, true)
	back.draw_rect(Rect2(-30, 176, 1340, 176), INK)
	back.draw_rect(Rect2(-30, 184, 1340, 170), Color("8c2f33"))
	for r in 7:
		for c in 17:
			if (r * 7 + c * 3) % 5 != 0:
				back.draw_rect(Rect2(c * 82 - 40 + (r % 2) * 41, 188 + r * 24, 76, 19), Color("a23b3b") if (r + c * 2) % 3 else Color("7a2730"))
	for k in 4: # somebody ran through here
		var at := Vector2(150 + k * 330, 196)
		back.draw_polyline(PackedVector2Array([at, at + Vector2(22, 34), at + Vector2(4, 62), at + Vector2(30, 104), at + Vector2(18, 150)]), INK, 7)
		back.draw_line(at + Vector2(22, 34), at + Vector2(58, 50), INK, 5)
		back.draw_line(at + Vector2(4, 62), at + Vector2(-32, 82), INK, 5)
	for k in 30: # the crowd on the wall
		var x := k * 45.0
		var hop := absf(sin(clock * 5 + k * .9)) * 12
		back.draw_circle(Vector2(x, 164 - hop), 19, Color("1b0d18"), true, -1, true)
		back.draw_rect(Rect2(x - 22, 176 - hop, 44, 30 + hop), Color("1b0d18"))
		if k % 4 == 1: # arms up
			back.draw_line(Vector2(x + 14, 180 - hop), Vector2(x + 30, 130 - hop), Color("1b0d18"), 9)
	for k in 3: # flares
		var at := Vector2(256 + k * 405, 124 - absf(sin(clock * 5 + k)) * 10)
		for n in 5:
			back.draw_circle(at, 90 - n * 17 + sin(clock * 21 + k + n) * 5, Color(1, .42, .2, .14), true, -1, true)
		back.draw_circle(at, 8, Color("ffe9b0"), true, -1, true)
		for n in 5:
			var q := fposmod(clock * .5 + n * .2 + k * .3, 1.0)
			back.draw_circle(at + Vector2(sin(q * 5 + k) * 24 + q * 50, -q * 130), 12 + q * 34, Color(1, .4, .3, .26 * (1 - q)), true, -1, true)
	back.draw_rect(Rect2(-30, 350, 1340, 400), Color("6b4038"))
	for k in 6:
		back.draw_set_transform(Vector2(90 + k * 236, 420 + (k * 97) % 250), 0, Vector2(1, .3))
		back.draw_circle(Vector2.ZERO, 100 + k % 3 * 26, Color("5a342f"), true, -1, true)
	back.draw_set_transform(Vector2.ZERO)
	for k in 34:
		var at := Vector2((k * 173) % 1280, 372 + (k * 61) % 330)
		back.draw_line(at, at + Vector2(12 + k % 3 * 7, 2), Color("8a564a"), 4)
	back.draw_line(Vector2(-30, 352), Vector2(1310, 352), INK, 6)

## A stadium at night that goes past at full speed.
func floodlit():
	var x := cam(t)
	bands(Color("071538"), Color("2a64b4"), -30, 340)
	for k in range(-1, 4): # floodlights, far away
		var at := Vector2(k * 460 - fposmod(x * .12, 460) + 160, 70)
		back.draw_line(at, at + Vector2(0, 200), INK, 11)
		shape([at + Vector2(-40, 0), at + Vector2(40, 0), at + Vector2(230, 420), at + Vector2(-230, 420)], Color(.75, .92, 1, .07))
		back.draw_rect(Rect2(at - Vector2(56, 24), Vector2(112, 48)), INK)
		for n in 8:
			back.draw_circle(at + Vector2(-39 + n % 4 * 26, -11 + n / 4 * 22), 8, Color("f2fbff"), true, -1, true)
	back.draw_rect(Rect2(-30, 170, 1340, 140), Color("0e2352"))
	for r in 3: # full house
		var shift := fposmod(x * .4, 44 * 4.0)
		for k in 36:
			var at := Vector2(k * 44 - shift + (r % 2) * 22, 192 + r * 36 - absf(sin(clock * 6 + k * 1.7 + r)) * (9 if scored < 0 else 20))
			var tone: Color = [Color("ffce32"), Color("4a90e8"), Color("e8e4ff"), Color("4a90e8")][k % 4]
			back.draw_circle(at, 13, tone.darkened(.45 - r * .1), true, -1, true)
			back.draw_rect(Rect2(at + Vector2(-15, 11), Vector2(30, 30)), tone.darkened(.6 - r * .1))
	for k in 3:
		var q := fposmod(clock * 1.7 + k * .37, 1.0)
		if q < .1:
			back.draw_circle(Vector2(fposmod(k * 421 + floorf(clock * 1.7) * 313, 1280), 200 + k * 30), 18 * (1 - q * 10), Color(1, 1, 1, .9))
	back.draw_rect(Rect2(-30, 302, 1340, 50), INK)
	for k in range(-1, 6): # boards
		var l := k * 300 - fposmod(x, 600)
		back.draw_rect(Rect2(l + 4, 307, 292, 40), [Color("ffce32"), Color("e8443c"), Color("fff7e2"), Color("4a90e8")][posmod(k, 2)])
		Kit.text(back, ["GO GO GO", "NO BRAKES"][posmod(k, 2)], Vector2(l + 150, 328), 24, INK, 0, .1)
	grass(Color("237a52"), Color("1d6c49"), x)
	# the goal at the end of it
	var gx := 3720 - x
	if gx < 1500:
		goal(gx)

func goal(gx: float):
	if true:
		var bulge := 0.0 if scored < 0 else exp(-scored * 3) * cos(scored * 16) * 34 + 14
		var net := [Vector2(gx, 300), Vector2(gx + 120 + bulge, 326), Vector2(gx + 150 + bulge, 520), Vector2(gx + 40, 560)]
		shape(net, Color(1, 1, 1, .14))
		for k in 9:
			back.draw_line(net[0].lerp(net[1], k / 8.0), net[3].lerp(net[2], k / 8.0), Color(1, 1, 1, .5), 2)
			back.draw_line(net[0].lerp(net[3], k / 8.0), net[1].lerp(net[2], k / 8.0), Color(1, 1, 1, .5), 2)
		for w in [[20, INK], [11, PAPER]]:
			back.draw_polyline(PackedVector2Array([Vector2(gx - 46, 418), Vector2(gx - 46, 232), Vector2(gx + 40, 292), Vector2(gx + 40, 562)]), w[1], w[0])

## Tiki-Taka never leaves the dance floor.
func club():
	bands(Color("210a45"), Color("8a2f9e"), -30, 350)
	var beat := pow(1 - fposmod(clock * 2, 1.0), 2.0)
	for k in 32: # the music, in bars
		var h := 34 + 88 * absf(sin(clock * 2.6 + k * .8) * sin(clock * 1.7 + k * 1.9)) + beat * 22
		back.draw_rect(Rect2(k * 41 - 6, 350 - h, 33, h), Color.from_hsv(.78 + k * .006, .62, .72, .55))
	var globe := Vector2(925, 96)
	for k in 9: # light from the ball
		var a := PI * .5 + sin(clock * .55 + k * .7) * 1.25
		var dir := Vector2.from_angle(a)
		shape([globe, globe + dir.rotated(-.055) * 800, globe + dir.rotated(.055) * 800], Color([Color("ffd34a"), Color("5ce0ff"), Color("ff7ac0")][k % 3], .17))
	back.draw_line(Vector2(925, -30), globe, INK, 6)
	back.draw_circle(globe, 58, INK, true, -1, true)
	for r in range(-4, 5):
		var w := sqrt(maxf(0, 52.0 * 52 - (r * 11.5) * (r * 11.5)))
		for c in range(-4, 5):
			var u := sin((c + fposmod(clock * .8, 1.0)) / 9.0 * PI) * w
			if absf(u) < w - 4:
				back.draw_rect(Rect2(globe + Vector2(u - 5, r * 11.5 - 5), Vector2(10, 9)), Color("dfe8ff").darkened(.1 + .5 * absf(sin(c * 3.1 + r * 1.7 + floorf(clock * 6)))))
	for side in 2: # speakers
		var at := Vector2(530 + side * 740, 350)
		var push := beat * 5
		back.draw_rect(Rect2(at - Vector2(56, 190), Vector2(112, 190)), INK)
		back.draw_rect(Rect2(at - Vector2(49, 183), Vector2(98, 183)), Color("3a1d63"))
		for s in [[-136, 26], [-60, 40]]:
			back.draw_circle(at + Vector2(0, s[0]), s[1] + push, INK, true, -1, true)
			back.draw_circle(at + Vector2(0, s[0]), s[1] - 8 + push, Color("8d58c9"), true, -1, true)
			back.draw_circle(at + Vector2(0, s[0]), s[1] * .35, INK, true, -1, true)
	back.draw_rect(Rect2(-30, 350, 1340, 400), INK)
	for r in 6: # the floor
		var y0 := 354 + r * r * 7.6 + r * 24
		var y1 := 354 + (r + 1) * (r + 1) * 7.6 + (r + 1) * 24 - 4
		for c in range(-7, 8):
			var k0 := 118 + (y0 - 350) * .3
			var k1 := 118 + (y1 - 350) * .3
			var lit := posmod(c * 5 + r * 3 + int(clock * 2), 4)
			var tone: Color = [Color("c23a86"), Color("6a2a9a"), Color("3f6fd0"), Color("6a2a9a")][lit]
			shape([Vector2(850 + c * k0 + 3, y0), Vector2(850 + (c + 1) * k0 - 3, y0), Vector2(850 + (c + 1) * k1 - 3, y1), Vector2(850 + c * k1 + 3, y1)], tone.lightened(beat * .22 if lit == 0 else 0.0))
	for k in 30: # confetti once they dance
		if t > 6.4:
			var q := fposmod(clock * .22 + k * .137, 1.0)
			var at := Vector2((k * 137) % 1280 + sin(clock * 2 + k) * 24, q * 620 - 20)
			back.draw_set_transform(at, clock * 3 + k, Vector2(1, .5 + .5 * sin(clock * 5 + k)))
			back.draw_rect(Rect2(-6, -4, 12, 8), [Color("ffd34a"), Color("5ce0ff"), Color("ff7ac0"), PAPER][k % 4])
	back.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- the ball and the noise

func paint_over():
	if id == &"":
		return
	var x := Vector2(cam(t), 0)
	var tone: Color = film.tone
	for d in dust:
		var q: float = d[1] / .7
		for k in 9:
			var a := k * TAU / 9
			over.draw_circle(d[0] - x + Vector2(cos(a) * 130 * sqrt(q), sin(a) * 34 * sqrt(q) - 12), 26 * (1 - q), Color(tone.lerp(PAPER, .5), .8 * (1 - q)), true, -1, true)
	# the trail gets longer and warmer with every pass
	for k in range(trail.size() - 1, 0, -1):
		var part := 1 - k / float(trail.size())
		var old: Vector2 = trail[k][0] - x - Vector2(0, trail[k][1] + 17)
		var new: Vector2 = trail[k - 1][0] - x - Vector2(0, trail[k - 1][1] + 17)
		if old.distance_to(new) > 2:
			over.draw_line(old, new, Color(tone, .55 * part), (12 + count) * part)
	for i in fasts: # streaks behind whoever is flying along
		var f = actor(i)
		for k in 7:
			var h: float = f.scale.y * (14 + k * 13)
			var l: float = (110 + k * 47 % 90) * minf(1, fasts[i] * 4)
			over.draw_line(f.position + Vector2(-f.side * (26 + k * 17 % 30), -h), f.position + Vector2(-f.side * (26 + k * 17 % 30 + l), -h), Color(1, 1, 1, .55), 3 + k % 3 * 2)
	for p in props:
		Arenas.prop(self, over, p)
	if film.has("weather"):
		for k in 70:
			var q := fposmod(clock * (.3 + k % 5 * .06) + k * .137, 1.0)
			over.draw_circle(Vector2(fposmod(k * 197.0 - q * 180 + sin(clock + k) * 20, 1300) - 10, q * 740 - 10), 3 + k % 4 * 1.6, Color(1, 1, 1, .85), true, -1, true)
	if film.has("board"):
		Kit.plate(over, Rect2(1090, 150, 140, 54), INK, look, 4, PAPER)
		Kit.text(over, film.board, Vector2(1161, 177), 30, tone, 0, .1)
	if banner[2] < banner[1]:
		var grow := minf(1, .4 + banner[2] * 5)
		var tall: float = minf(48, 48 * 640 / Kit.cut_width(banner[0], 48, Kit.style(look).cut)) * grow
		Kit.cut(over, banner[0], Vector2(880, 112), tall, tone, 0, look, INK, maxf(0, .3 - banner[2]))
	if film.ball.is_empty():
		paint_words(tone)
		return
	var b := ball_at(t)
	var g: Vector2 = b[0] - x
	var r := 7.6 * size_at(clampf(g.y, FAR, NEAR))
	over.draw_set_transform(g + Vector2(0, 2), 0, Vector2(1, .28))
	over.draw_circle(Vector2.ZERO, r * (1.1 - minf(.5, b[1] / 600)), Color(INK, .35), true, -1, true)
	over.draw_set_transform(Vector2.ZERO)
	var at := g - Vector2(0, b[1] + r)
	if count > 3 and t < 6.4:
		over.draw_circle(at, r + 6 + count * 1.4 + sin(clock * 30) * 2, Color(tone, .4), true, -1, true)
	if hot > 0:
		for k in 3:
			over.draw_circle(at, r + 20 - k * 6 + sin(clock * 40 + k) * 3, [Color(1, .35, .1, .4), Color(1, .6, .15, .6), Color(1, .88, .4, .8)][k], true, -1, true)
	over.draw_circle(at, r + 4, INK, true, -1, true)
	over.draw_circle(at, r, PAPER, true, -1, true)
	var mid := PackedVector2Array()
	for k in 5:
		var dir := Vector2.from_angle(spin + k * TAU / 5)
		mid.append(at + dir * r * .42)
		over.draw_line(at + dir * r * .42, at + dir * r, INK, 2.5, true)
	over.draw_colored_polygon(mid, INK)
	if rushing > 0: # speed lines
		var strong := minf(1, rushing * 2) * minf(1, (3.3 - rushing) * 3)
		for k in 22:
			var l := 150.0 + k * 53 % 240
			var px := fposmod(k * 239.0 - clock * (2300 + k % 5 * 400), 1280 + l) - l
			over.draw_line(Vector2(px, 60 + (k * 97) % 560), Vector2(px + l, 60 + (k * 97) % 560), Color(1, 1, 1, .34 * strong), 3 + k % 3 * 2)
	if count > 0 and t < 6.2:
		var pop := maxf(0, 1 - counted / .25)
		Kit.cut(over, "%d PASSES" % count if count > 1 else "1 PASS", Vector2(925, 206), 34 + count * 1.6, tone, 0, look, INK, pop * .5)
	paint_words(tone)

func paint_words(tone: Color):
	for w in words:
		var f = actor(w[0])
		var age: float = w[2]
		var big: float = 38 * minf(1, .5 + age * 6) * (1.0 if age < .8 else 1 - (age - .8) / .3)
		if big > 4:
			var over_him := Vector2(clampf(f.position.x, 640, 1130), maxf(120, f.position.y - 118 * f.scale.y - age * 24))
			Kit.cut(over, w[1], over_him, big, tone, 0, look, INK, maxf(0, .3 - age))
	# the sweep that hides the cut: in from the left at the end, off to the right at the start
	var ends: float = film.len - t
	if swept < WIPE:
		sweep(lerpf(-260, 1560, swept / WIPE), 1800, tone)
	elif ends < .22 and not film.get("once", false):
		sweep(-400, lerpf(1560, -260, ends / .22), tone)

func sweep(from: float, to: float, tone: Color):
	over.draw_colored_polygon(PackedVector2Array([Vector2(from, -40), Vector2(to, -40), Vector2(to - 180, 760), Vector2(from - 180, 760)]), INK)
	var e := from if to > 1700 else to
	over.draw_colored_polygon(PackedVector2Array([Vector2(e - 24, -40), Vector2(e + 24, -40), Vector2(e - 156, 760), Vector2(e - 204, 760)]), tone)
