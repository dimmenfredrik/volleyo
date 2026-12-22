extends Node2D
## The place behind a stop on the season map: the physio's room, the mystery tent, the treasure
## chest, the village square and the tough team coming out of the tunnel. It lies under the cards
## of upgrade.gd and plays what happens with your own figures. Nothing here changes the run.
## phase: "arrive" (you walk in), "wait" (for you), "act" (it happens), "after" (it has happened).
signal sound(cue: String)

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Figure = preload("res://figure.gd")
const Gear = preload("res://looks/gear.gd")
const Roster = preload("res://characters/roster.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const INK := Color("17121c")
const RED := Color("f0574f")
const ARRIVE := {"physio": 1.1, "tent": 2.3, "chest": 1.0, "village": .7, "gate": 1.5}
const ACT := {"physio": 2.6, "tent": 1.3, "chest": .9, "village": 0.0, "gate": 0.0}
const KEEPER := {&"training": &"hound", &"coach": &"troll", &"lab": &"chameleon", &"market": &"platypus", &"mystery": &"moth"}
const STALL := Vector2(320, 358) # drawn size of a stall
const DOOR := Vector2(640, 520)
const BALL := Vector2(545, 440)
const BENCH := Vector2(450, 470) # the middle of the bench, at the top of its cushion

var kind := ""
var phase := ""
var live := false # the real game takes its time; a test goes straight to what comes of it
var look := Looks.CHOSEN
var run
var event := {} # the card the place is about: what the tent did, who the physio treats
var stalls: Array = [] # the village: the name of each stall
var pick := 0
var t := 0.0 # seconds in this phase
var clock := 0.0
var beats := 0 # blows, knocks or steps already heard in this phase
var shake := 0.0
var world := Node2D.new()
var back := Node2D.new()
var behind := Node2D.new() # figures behind the furniture
var mid := Node2D.new()
var crowd := Node2D.new() # figures in front of it
var front := Node2D.new()
var host = null # the one who works here
var star = null # the one it happens to
var others := []
var bits := [] # [where, speed, colour, size, seconds left]
static var pictures := {}

func _ready():
	add_child(world)
	for layer in [back, behind, mid, crowd, front]:
		world.add_child(layer)
	back.draw.connect(func(): call("back_" + kind))
	mid.draw.connect(func(): call("mid_" + kind))
	front.draw.connect(paint_front)
	visible = false

static func art(name: String) -> Texture2D:
	if not pictures.has(name):
		var file := "res://places/%s.svg" % name
		pictures[name] = load(file) as Texture2D if ResourceLoader.exists(file) else null
	return pictures[name]

## A prop with the middle of its foot at a spot.
func prop(c: CanvasItem, name: String, foot: Vector2, wide: float, col := Color.WHITE, turn := 0.0):
	var tex := art(name)
	if tex == null:
		return
	var size := Vector2(wide, wide * tex.get_height() / tex.get_width())
	c.draw_set_transform(foot, turn)
	c.draw_texture_rect(tex, Rect2(-size.x / 2, -size.y, size.x, size.y), false, col)
	c.draw_set_transform(Vector2.ZERO)

func open(what: String, new_run, to_look: int, about := {}):
	kind = what
	run = new_run
	look = to_look
	event = about
	pick = 0
	clock = 0
	shake = 0
	bits.clear()
	for f in behind.get_children() + crowd.get_children():
		f.free()
	host = null
	star = null
	others.clear()
	world.position = Vector2.ZERO
	world.scale = Vector2.ONE
	call("cast_" + kind)
	visible = true
	go("arrive" if live else "after")
	stage(0)

func close():
	visible = false
	kind = ""

func on() -> bool:
	return kind != ""

func go(to: String):
	phase = to
	t = 0
	beats = 0
	if to == "after" and kind == "physio":
		cured()
	if kind == "tent" and to != "arrive" and star == null: # also when there is no walk to the tent
		reveal()

## A press while something is still moving: straight to the end of it.
func hurry():
	match phase:
		"arrive": go("act" if kind == "tent" else "wait")
		"act": go("after")

func act():
	go("act" if live else "after")

func busy() -> bool:
	return phase in ["arrive", "act"]

## One figure. layer: behind or in front of the furniture. clothes: a set in looks/gear.gd.
func figure(id: StringName, layer: Node2D, at: Vector2, size: float, mood := "", side := 1, team := 0, clothes := &""):
	var f = Figure.new()
	layer.add_child(f)
	f.setup(Looks.NAMES.find(Roster.find(id).art), team, look, clothes)
	f.side = side
	f.position = at
	f.scale = Vector2.ONE * size
	f.mood(mood)
	f.advance(randf() * .3)
	return f

## Somebody for the job who is not in your squad already.
func free_one(first: Array) -> StringName:
	for id in first:
		if not id in run.squad:
			return id
	return first[0]

func burst(at: Vector2, cols: Array, count: int, speed: float, size := 7.0):
	for k in count:
		bits.append([at, Vector2.from_angle(randf() * TAU) * speed * randf_range(.4, 1.0) - Vector2(0, speed * .4), cols[k % cols.size()], size * randf_range(.6, 1.2), randf_range(.5, 1.0)])

func _process(dt):
	if visible and kind != "":
		stage(dt)

func stage(dt: float):
	t += dt
	clock += dt
	shake = move_toward(shake, 0, dt * 26)
	if phase == "arrive" and t >= ARRIVE[kind]:
		go("act" if kind == "tent" else "wait")
	elif phase == "act" and t >= ACT[kind]:
		go("after")
	call("move_" + kind, dt)
	for f in behind.get_children() + crowd.get_children():
		f.advance(dt)
	if kind == "physio" and phase != "after" and event.get("kind", "") == "treat":
		star.face = 3 # it hurts
	for b in bits:
		b[1].y += 620 * dt
		b[0] += b[1] * dt
		b[4] -= dt
	bits = bits.filter(func(b): return b[4] > 0)
	if kind != "tent":
		world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	for layer in [back, mid, front]:
		layer.queue_redraw()

## A figure walks there this frame; true when it has arrived.
func walk(f, to: Vector2, speed: float, dt: float) -> bool:
	var left: Vector2 = to - f.position
	if left.length() <= speed * dt or dt <= 0:
		if dt > 0:
			f.position = to
		f.pose(Vector2.ZERO, f.stride, 0, 0)
		return left.length() < 1
	f.position += left.normalized() * speed * dt
	f.pose(left.normalized() * 6.5, f.stride + speed * dt / (Figure.CYCLE * f.scale.x) * TAU, 0, 0)
	return false

func jog(f, dt: float):
	f.pose(Vector2(7 * f.side, 0), f.stride + dt * 13, 0, 0)

func shade_under(c: CanvasItem, f, wide := 40.0):
	c.draw_set_transform(Vector2(f.position.x, f.position.y), 0, Vector2(1, .26))
	c.draw_circle(Vector2.ZERO, wide * f.scale.x, Color(0, 0, 0, .3), true, -1, true)
	c.draw_set_transform(Vector2.ZERO)

func wall(top: Color, low: Color, floor_top: Color, floor_low: Color, y: float):
	back.draw_polygon(PackedVector2Array([Vector2(-60, -60), Vector2(1340, -60), Vector2(1340, y), Vector2(-60, y)]), PackedColorArray([top, top, low, low]))
	back.draw_polygon(PackedVector2Array([Vector2(-60, y), Vector2(1340, y), Vector2(1340, 780), Vector2(-60, 780)]), PackedColorArray([floor_top, floor_top, floor_low, floor_low]))

func rays(c: CanvasItem, at: Vector2, col: Color, strength: float, reach := 900.0):
	for k in 14:
		var a := k * TAU / 14 + clock * .25
		c.draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a) * reach, at + Vector2.from_angle(a + .2) * reach]), PackedColorArray([Color(col, strength), Color(col, 0), Color(col, 0)]))

func paint_front():
	if kind == "":
		return
	call("front_" + kind)
	for b in bits:
		front.draw_circle(b[0], b[3] + 2.5, INK, true, -1, true)
		front.draw_circle(b[0], b[3], b[2], true, -1, true)

# --- The physio: one of yours on the bench, and someone who hits where it hurts ---
func cast_physio():
	host = figure(free_one([&"inky", &"yeti", &"hound", &"moth"]), behind, BENCH + Vector2(120, 78), 2.5, "", 1, 0, &"physio")
	var who: StringName = event.get("who", run.squad[0])
	star = figure(who, crowd, BENCH, 2.1)
	var x := 70.0
	for id in run.squad:
		if id != who and others.size() < 2:
			others.append(figure(id, crowd, Vector2(x, 640), 1.75, "sulk" if event.get("kind", "") == "treat" else "lazy"))
			x += 110.0
	lie()

func lie():
	star.rotation = -PI / 2
	star.position = BENCH + Vector2(42, -36)
	star.side = 1

func cured():
	star.rotation = 0
	star.position = Vector2(BENCH.x + 260, 630)
	star.scale = Vector2.ONE * 2.2
	star.mood("cheer")
	host.mood("cheer")
	for f in others:
		f.mood("cheer")
	burst(star.position - Vector2(0, 120), [Color("8ee870"), GOLD, PAPER], 26, 420)
	if live:
		sound.emit("sponge")
		sound.emit("relic_pick")

const BLOWS := [.25, .6, .9, 1.15, 1.35, 1.5, 1.65, 2.1]

func move_physio(dt: float):
	match phase:
		"arrive":
			host.position.x = lerpf(BENCH.x + 520, BENCH.x + 120, smoothstep(0, 1, minf(1, t / .9)))
			host.side = -1
			host.pose(Vector2(-6, 0) if t < .85 else Vector2.ZERO, t * 9, 0, 0)
		"wait":
			host.position.x = BENCH.x + 120
			host.pose(Vector2.ZERO, 0, 0, 0)
			host.mood("")
		"act":
			host.mood("ready")
			host.position.x = BENCH.x + 105 + 45 * sin(t * 5)
			if beats < BLOWS.size() and t >= BLOWS[beats]:
				beats += 1
				star.jolt(9)
				shake = 5.0 if beats < BLOWS.size() else 12.0
				sound.emit("hit")
				burst(knock_at(), [PAPER, GOLD], 7, 300, 5)
	if phase != "after":
		lie()
		if phase == "act":
			star.position.y -= 10 * absf(sin(t * 16)) * (1 if beats > 0 else 0)
	else: # up from the bench in one jump
		var k := minf(1, t / .45) if live else 1.0
		star.rotation = lerpf(-PI / 2, 0, k)
		star.position = (BENCH + Vector2(42, -36)).lerp(Vector2(BENCH.x + 260, 630), k) - Vector2(0, 150 * sin(PI * k))

func knock_at() -> Vector2:
	return BENCH + [Vector2(0, -70), Vector2(-90, -76), Vector2(30, -60), Vector2(-40, -80)][maxi(0, beats - 1) % 4]

func back_physio():
	wall(Color("2b6f78"), Color("3f9a97"), Color("c9d8d4"), Color("7f9fa3"), 500)
	for k in 14: # tiles
		back.draw_line(Vector2(k * 100 - 20, 330), Vector2(k * 100 - 20, 500), Color(1, 1, 1, .12), 3)
	for y in [330, 387, 444]:
		back.draw_line(Vector2(-60, y), Vector2(1340, y), Color(1, 1, 1, .16 if y > 330 else .4), 3 if y > 330 else 8)
	for k in 9: # the floor runs away from you
		back.draw_line(Vector2(640 + (k - 4) * 150, 500), Vector2(640 + (k - 4) * 330, 780), Color(0, .1, .15, .1), 3)
	back.draw_line(Vector2(-60, 500), Vector2(1340, 500), INK, 7)
	prop(back, "poster", Vector2(116, 356), 170)
	prop(back, "shelf", Vector2(690, 392), 240)
	back.draw_set_transform(Vector2(BENCH.x, 640), 0, Vector2(1, .2))
	back.draw_circle(Vector2.ZERO, 330, Color(0, 0, 0, .22), true, -1, true)
	back.draw_set_transform(Vector2.ZERO)
	for f in others:
		shade_under(back, f)
	if phase == "after":
		shade_under(back, star)

func mid_physio():
	prop(mid, "bench", Vector2(BENCH.x, 640), 560)

func front_physio():
	var hot: bool = event.get("kind", "") == "treat"
	if phase in ["arrive", "wait"] and hot: # where it hurts
		var at := BENCH + Vector2(22, -46)
		for k in 3:
			var part := fposmod(clock * .8 + k / 3.0, 1.0)
			front.draw_arc(at, 12 + 46 * part, 0, TAU, 30, Color(RED, 1 - part), 6, true)
	if phase == "act" and beats > 0:
		var age: float = t - BLOWS[beats - 1]
		if age < .3:
			bang(knock_at(), 74 * Kit.pop(age), "CRACK!" if beats == BLOWS.size() else ["POW", "KNEAD", "OUCH", "TWIST"][beats % 4])
	prop(front, "lamp", Vector2(BENCH.x + 60, 250), 190, Color.WHITE, 0.0)
	front.draw_polygon(PackedVector2Array([Vector2(BENCH.x - 10, 226), Vector2(BENCH.x + 128, 226), Vector2(BENCH.x + 330, 640), Vector2(BENCH.x - 250, 640)]), PackedColorArray([Color(1, .95, .6, .3), Color(1, .95, .6, .3), Color(1, .95, .6, .02), Color(1, .95, .6, .02)]))

## A jagged star with a word in it.
func bang(at: Vector2, size: float, word: String):
	for coat in 2:
		var pts := PackedVector2Array()
		for k in 20:
			pts.append(at + Vector2.from_angle(k * TAU / 20 + .1) * (size if k % 2 == 0 else size * .66) * (1.12 if coat == 0 else 1.0) * Vector2(1.35, 1))
		front.draw_colored_polygon(pts, INK if coat == 0 else GOLD)
	Kit.cut(front, word, at, size * .5, PAPER, 0, look, INK)

# --- The mystery tent: outside in the dark, then inside, then whatever it was ---
func cast_tent():
	for i in run.squad.size():
		others.append(figure(run.squad[i], crowd, Vector2(-80 - i * 100, 650 - (i % 2) * 22), 1.7))

func inside() -> bool:
	return phase != "arrive"

func reveal():
	for f in crowd.get_children():
		f.free()
	others.clear()
	host = figure(free_one([&"moth", &"chameleon", &"inky", &"hound"]), behind, Vector2(370, 530), 2.25, "", 1, 1, &"seer")
	star = figure(event.who, crowd, Vector2(900, 618), 2.5, "", -1)
	match event.event:
		"coach":
			star.free()
			for i in run.squad.size() - 1:
				others.append(figure(run.squad[i], crowd, Vector2(720 + i * 140, 600 + (i % 2) * 28), 1.9))
			star = others[0]
		"ambush":
			var foes: Array = run.opponent_for(run.match_no).squad
			for i in 4:
				others.append(figure(foes[i], crowd, Vector2([150, 330, 1010, 1160][i], [600, 632, 600, 632][i]), 2.2, "angry", 1 if i < 2 else -1, 1))
			star.position = Vector2(680, 632)
			star.scale = Vector2.ONE * 2.0

func opened() -> bool:
	return phase == "after" or (phase == "act" and t > .75)

func move_tent(dt: float):
	if not inside():
		for i in others.size():
			var f = others[i]
			if walk(f, Vector2(560 - i * 105, 650 - (i % 2) * 22), 420, dt):
				f.mood("")
		var zoom := smoothstep(1.35, 2.3, t)
		world.scale = Vector2.ONE * lerpf(1, 5.5, zoom * zoom)
		world.position = Vector2(640, 380).lerp(DOOR, 1 - zoom) - DOOR * world.scale
		return
	world.scale = Vector2.ONE
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	var good: bool = event.event in ["gift", "coach", "relic"]
	if opened() and beats == 0:
		beats = 1
		if live:
			sound.emit({"trap": "hit", "ambush": "elite", "relic": "relic_rare"}.get(event.event, "relic_pick"))
		burst(BALL, [Color("b9a6ff"), GOLD if good else RED, PAPER], 24, 460)
		shake = 4.0 if good else 13.0
		match event.event:
			"gift", "relic": star.mood("cheer")
			"ambush": star.mood("sulk")
			"coach": # the table is gone, and there he is
				host.free()
				host = figure(free_one([&"troll", &"yeti", &"hound"]), crowd, Vector2(330, 622), 2.6, "angry", 1, 1, &"coach")
			"trap": star.mood("cheer") # arms in the air, on the way down
	if event.event == "coach" and opened():
		for f in others:
			f.side = -1
			jog(f, dt)
	if event.event == "trap" and opened():
		var k := minf(1, t / .3) if phase == "act" else 1.0
		star.position.y = 618 + 96 * k * k + (4 * sin(clock * 9) if k >= 1 else 0.0)

func back_tent():
	if not inside():
		wall(Color("15102e"), Color("4a2f72"), Color("2f4a3c"), Color("16261f"), 560)
		for k in 60:
			var at := Vector2(fposmod(k * 197.3, 1280), fposmod(k * 83.7, 420))
			back.draw_circle(at, 1.6 + (k % 3), Color(1, .95, .8, .35 + .3 * sin(clock * 2 + k)))
		back.draw_circle(Vector2(1060, 150), 54, Color("fff0c2"), true, -1, true)
		back.draw_circle(Vector2(1036, 138), 48, Color("211844"), true, -1, true)
		prop(back, "tent", Vector2(640, 640), 760)
		for k in 6: # light from inside
			back.draw_circle(DOOR + Vector2(0, 30), 16 + k * 10 + 4 * sin(clock * 5), Color(1, .7, .3, .06), true, -1, true)
		for f in others:
			shade_under(back, f)
		return
	wall(Color("2a1248"), Color("4d2380"), Color("6b3b4e"), Color("35182f"), 520)
	for k in 9: # the cloth hangs in folds
		var x := -40.0 + k * 170
		back.draw_colored_polygon(PackedVector2Array([Vector2(640 + (x - 640) * .3, -60), Vector2(640 + (x - 555) * .3, -60), Vector2(x + 85, 520), Vector2(x, 520)]), Color(1, .8, .3, .1))
	for k in 16: # a string of lights
		var at := Vector2(k * 88 - 20, 118 + 26 * absf(sin(k * .8)))
		back.draw_circle(at, 15, Color(1, .8, .4, .16), true, -1, true)
		back.draw_circle(at, 6, GOLD if (k + int(clock * 3)) % 3 else Color("ff9a5a"), true, -1, true)
	back.draw_line(Vector2(-60, 520), Vector2(1340, 520), INK, 6)
	back.draw_set_transform(Vector2(640, 640), 0, Vector2(1, .16)) # a rug
	back.draw_circle(Vector2.ZERO, 610, INK, true, -1, true)
	back.draw_circle(Vector2.ZERO, 600, Color("b0405a"), true, -1, true)
	back.draw_circle(Vector2.ZERO, 520, Color("e0a040"), true, -1, true)
	back.draw_circle(Vector2.ZERO, 490, Color("8a2f55"), true, -1, true)
	back.draw_set_transform(Vector2.ZERO)
	if opened() and event.event in ["gift", "coach", "relic"]:
		rays(back, star.position - Vector2(0, 150) if event.event != "coach" else Vector2(930, 460), GOLD, .4)
	if event.event == "trap" and opened():
		hole(false)
	for f in crowd.get_children():
		if not (event.event == "trap" and opened()):
			shade_under(back, f)

## The pothole: the dark first, then the near edge over whoever is in it.
func hole(near: bool):
	var pts := PackedVector2Array()
	for k in 25:
		pts.append(Vector2(900, 622) + Vector2(cos(k * PI / 24) * 122, sin(k * PI / 24) * 30))
	if near:
		var cover := pts.duplicate()
		cover.append_array(PackedVector2Array([Vector2(700, 622), Vector2(700, 780), Vector2(1100, 780), Vector2(1100, 622)]))
		mid_hole(cover, pts)
		return
	back.draw_set_transform(Vector2(900, 622), 0, Vector2(1, .25))
	back.draw_circle(Vector2.ZERO, 128, INK, true, -1, true)
	back.draw_circle(Vector2(0, 14), 116, Color("1c0a18"), true, -1, true)
	back.draw_set_transform(Vector2.ZERO)

func mid_hole(cover: PackedVector2Array, rim: PackedVector2Array):
	front.draw_colored_polygon(cover, Color("8a2f55"))
	front.draw_polyline(rim, INK, 8, true)

func mid_tent():
	if not inside():
		return
	var k := minf(1, t / .75) if phase == "act" else 1.0
	if event.event == "coach" and opened():
		return
	prop(mid, "cloth", Vector2(440, 640), 480)
	var buzz := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (6.0 * k if not opened() else 0.0)
	mid.draw_circle(BALL, 90 + 50 * k + 6 * sin(clock * 6), Color("b9a6ff", .18), true, -1, true)
	prop(mid, "ball", BALL + Vector2(0, 72) + buzz, 134)

func front_tent():
	if not inside():
		front.draw_rect(Rect2(-200, -200, 1700, 1200), Color(.04, .01, .08, smoothstep(1.7, 2.25, t)))
		return
	var since := t - .75 if phase == "act" else 9.0
	var up := smoothstep(0, .4, since)
	if opened():
		match event.event:
			"gift":
				prop(front, "boots", BALL.lerp(Vector2(720, 636), up) - Vector2(0, 160 * sin(PI * up)), 150)
			"relic":
				var icon: Texture2D = Kit.icon(event.relic)
				if icon:
					var at := BALL.lerp(Vector2(690, 380 + 8 * sin(clock * 3)), up)
					front.draw_circle(at, 90, Color(GOLD, .25), true, -1, true)
					front.draw_texture_rect(icon, Rect2(at - Vector2(80, 80) * up, Vector2(160, 160) * up), false)
			"trap":
				hole(true)
				for k in 5: # seeing stars
					var a := clock * 4 + k * TAU / 5
					var at: Vector2 = star.position + Vector2(cos(a) * 74, -230 + sin(a) * 18)
					front.draw_circle(at, 9, INK, true, -1, true)
					front.draw_circle(at, 6, GOLD, true, -1, true)
			"ambush":
				if since < .5:
					bang(Vector2(640, 400), 110 * Kit.pop(since), "!")
	elif event.event == "ambush": # eyes in the dark
		front.draw_rect(Rect2(-60, -60, 1400, 840), Color(.03, 0, .05, .93))
		for f in others:
			var at: Vector2 = f.position - Vector2(0, 150)
			for dx in [-20, 20]:
				front.draw_circle(at + Vector2(dx, 0), 13, Color("ffe04a"), true, -1, true)
				front.draw_circle(at + Vector2(dx + 4 * f.side, 1), 5, INK, true, -1, true)
	if phase == "act" and t < .3:
		front.draw_rect(Rect2(-60, -60, 1400, 840), Color(.04, .01, .08, 1 - t / .3))

# --- The treasure chest: it wants to be opened ---
func cast_chest():
	star = figure(run.squad[0], crowd, Vector2(260, 640), 2.4)
	others.append(figure(run.squad[1], crowd, Vector2(1040, 640), 2.1, "", -1))

func move_chest(dt: float):
	match phase:
		"arrive":
			star.position.x = lerpf(-120, 260, smoothstep(0, 1, minf(1, t / .9)))
			others[0].position.x = lerpf(1400, 1040, smoothstep(0, 1, minf(1, t / .9)))
			for f in [star, others[0]]:
				f.pose(Vector2(7 * f.side, 0) if t < .85 else Vector2.ZERO, t * 10, 0, 0)
		"wait":
			star.pose(Vector2.ZERO, 0, 0, 0)
			others[0].pose(Vector2.ZERO, 0, 0, 0)
		"act":
			if beats == 0:
				beats = 1
				star.act("shoot")
				star.position.x = 330
			if beats == 1 and t > .22:
				beats = 2
				shake = 16
				sound.emit("hit")
				sound.emit("chest")
				burst(Vector2(640, 470), [GOLD, Color("fff0a8"), Color("f0b51e")], 44, 640, 8)
				star.mood("cheer")
				others[0].mood("cheer")
		"after":
			star.mood("cheer")
			others[0].mood("cheer")

func sprung() -> bool:
	return phase == "after" or (phase == "act" and t > .22)

func back_chest():
	wall(Color("1a1838"), Color("3a3468"), Color("8a6a48"), Color("4a3428"), 540)
	for r in 6: # an old cellar wall
		for k in 11:
			var at := Vector2(k * 132 - 90 + (r % 2) * 66, 60 + r * 80)
			back.draw_rect(Rect2(at, Vector2(124, 72)), Color(1, 1, 1, .035 + .02 * ((k * 7 + r * 5) % 3)))
	back.draw_line(Vector2(-60, 540), Vector2(1340, 540), INK, 7)
	for x in [150, 1130]: # torches
		back.draw_line(Vector2(x, 330), Vector2(x, 250), INK, 20)
		back.draw_line(Vector2(x, 326), Vector2(x, 254), Color("8a5232"), 11)
		var lick := 1 + .14 * sin(clock * 13 + x)
		back.draw_circle(Vector2(x, 220), 90 * lick, Color(1, .6, .2, .13), true, -1, true)
		for coat in [[34.0, INK], [27.0, Color("f2662a")], [16.0, GOLD]]:
			var w: float = coat[0]
			var tip := Vector2(x + 7 * sin(clock * 9 + x), 236 - w * 2.5 * lick)
			back.draw_colored_polygon(PackedVector2Array([Vector2(x - w * .8, 226), Vector2(x - w * .5, 226 - w), tip, Vector2(x + w * .5, 226 - w), Vector2(x + w * .8, 226), Vector2(x + w * .4, 226 + w * .7), Vector2(x - w * .4, 226 + w * .7)]), coat[1])
	if sprung():
		rays(back, Vector2(640, 470), GOLD, .55)
	for f in [star, others[0]]:
		shade_under(back, f)
	back.draw_set_transform(Vector2(640, 640), 0, Vector2(1, .16))
	back.draw_circle(Vector2.ZERO, 250, Color(0, 0, 0, .35), true, -1, true)
	back.draw_set_transform(Vector2.ZERO)

func mid_chest():
	if sprung():
		var k := Kit.pop(t - .22) if phase == "act" else 1.0
		prop(mid, "chest_open", Vector2(640, 650), 420 * k)
		return
	var knock := fposmod(clock, 1.5) # something in there wants out
	var rattle := sin(clock * 46) * .035 * smoothstep(.95, 1.05, knock)
	mid.draw_circle(Vector2(640, 500), 170 + 10 * sin(clock * 4), Color(GOLD, .12), true, -1, true)
	prop(mid, "chest_shut", Vector2(640, 650 - 14 * absf(sin(knock * 14)) * smoothstep(.95, 1.05, knock)), 420, Color.WHITE, rattle)

func front_chest():
	pass

# --- The village: a square in the evening, three stalls, and your captain between them ---
func cast_village():
	stalls = event.stalls
	for i in stalls.size():
		var f = figure(KEEPER[stalls[i]], behind, Vector2(stall_x(i), 405), 1.72, "", 1, 1, stalls[i] if stalls[i] != &"mystery" else &"seer")
		others.append(f)
	star = figure(run.squad[0], crowd, Vector2(stall_x(0), 474), 1.35)

func stall_x(i: int) -> float:
	return 230.0 + i * 410

func stall_rect(i: int) -> Rect2:
	return Rect2(stall_x(i) - STALL.x / 2, 96, STALL.x, STALL.y)

func move_village(dt: float):
	for i in others.size():
		var here := i == pick
		others[i].mood("cheer" if here else "lazy")
		others[i].modulate = Color.WHITE if here else Color(.62, .6, .78)
	walk(star, Vector2(stall_x(pick) - 128, 474), 900, dt)

func back_village():
	wall(Color("2a2358"), Color("e08a62"), Color("8d7a78"), Color("4b4058"), 350)
	back.draw_circle(Vector2(1010, 190), 70, Color("ffd98a", .5), true, -1, true)
	back.draw_circle(Vector2(1010, 190), 52, Color("ffe9b0"), true, -1, true)
	prop(back, "village", Vector2(640, 356), 1300, Color(.74, .68, .86))
	for r in 7: # cobbles
		for k in 14:
			var y := 368.0 + r * 34 + r * r * 3
			back.draw_set_transform(Vector2(640 + (k - 6.5 + (r % 2) * .5) * (96 + r * 13), y), 0, Vector2(1, .34))
			back.draw_circle(Vector2.ZERO, 38 + r * 5, Color(1, 1, 1, .05), true, -1, true)
	back.draw_set_transform(Vector2.ZERO)
	for i in stalls.size():
		back.draw_set_transform(Vector2(stall_x(i), 452), 0, Vector2(1, .14))
		back.draw_circle(Vector2.ZERO, 180, Color(0, 0, 0, .3), true, -1, true)
		back.draw_set_transform(Vector2.ZERO)
		prop(back, "stall_%s_back" % stalls[i], Vector2(stall_x(i), 96 + STALL.y), STALL.x, tone(i))

func tone(i: int) -> Color:
	return Color.WHITE if i == pick else Color(.62, .6, .78)

func mid_village():
	for i in stalls.size():
		if i == pick: # a lamp under the awning you stand at
			mid.draw_circle(Vector2(stall_x(i), 270), 128 + 4 * sin(clock * 5), Color(1, .85, .45, .16), true, -1, true)
		prop(mid, "stall_%s_front" % stalls[i], Vector2(stall_x(i), 96 + STALL.y), STALL.x, tone(i))
	shade_under(mid, star)

func front_village():
	for k in 27: # lanterns from house to house
		var at := Vector2(k * 50 - 10, 84 + 16 * absf(sin(k * PI / 9)))
		front.draw_circle(at, 12, Color(1, .8, .4, .2), true, -1, true)
		front.draw_circle(at, 5, GOLD if (k + int(clock * 2)) % 4 else RED, true, -1, true)

# --- A tough match: they come out of the tunnel, and they are not happy ---
func cast_gate():
	var foe: Dictionary = run.opponent()
	for i in [4, 3, 2, 1, 0]:
		var at: Vector2 = [Vector2(800, 600), Vector2(960, 576), Vector2(660, 566), Vector2(1100, 552), Vector2(540, 540)][i]
		others.append(figure(foe.squad[i], crowd, at, [2.5, 2.1, 2.1, 1.8, 1.8][i], "angry", -1, 1))
	star = figure(run.squad[0], crowd, Vector2(210, 606), 2.4, "ready")

func move_gate(dt: float):
	for i in others.size():
		var f = others[i]
		var home := Vector2([540, 1100, 660, 960, 800][i], f.position.y)
		if phase == "arrive":
			f.position.x = home.x + 760 * (1 - smoothstep(0, 1, minf(1, t / 1.25)))
	if phase == "arrive" and t > (beats + 1) * .24 and beats < 5:
		beats += 1
		shake = 7
		if beats % 2 == 1:
			sound.emit("elite")
		for k in 5:
			bits.append([Vector2(randf_range(520, 1150), 610), Vector2(randf_range(-60, 60), randf_range(-190, -90)), Color("8a7a8c"), randf_range(5, 10), .5])

func back_gate():
	wall(Color("12081c"), Color("5a1a30"), Color("3f5a3a"), Color("1c2c1e"), 520)
	back.draw_colored_polygon(PackedVector2Array([Vector2(1340, 110), Vector2(900, 200), Vector2(860, 520), Vector2(1340, 520)]), INK) # the tunnel
	back.draw_colored_polygon(PackedVector2Array([Vector2(1340, 136), Vector2(918, 220), Vector2(880, 520), Vector2(1340, 520)]), Color("2a0f1c"))
	for k in 70: # the crowd
		var at := Vector2(fposmod(k * 61.7, 860), 340 + (k % 5) * 38 - 8 * absf(sin(clock * 5 + k)))
		back.draw_circle(at, 17, Color("2a0f22") if k % 7 else Color("8a2f3c"), true, -1, true)
	for x in [120, 420, 720]: # floodlights
		back.draw_circle(Vector2(x, 130), 62, Color(1, .8, .7, .12), true, -1, true)
		back.draw_circle(Vector2(x, 130), 15, Color("fff0dc"), true, -1, true)
		back.draw_polygon(PackedVector2Array([Vector2(x - 14, 134), Vector2(x + 14, 134), Vector2(x + 190 + 40 * sin(clock + x), 640), Vector2(x - 40 + 40 * sin(clock + x), 640)]), PackedColorArray([Color(1, .8, .7, .2), Color(1, .8, .7, .2), Color(1, .8, .7, 0), Color(1, .8, .7, 0)]))
	back.draw_line(Vector2(-60, 520), Vector2(1340, 520), INK, 7)
	for f in others + [star]:
		shade_under(back, f)

func mid_gate():
	pass

func front_gate():
	pass
