extends Node2D
## You beat the boss of act 3, and the cup is on its way down. Then the gulls come: they take the
## cup, fly over the pitch until you see nothing but wings, and when they are gone you stand on
## their quay. Docker lands, and the real final is on. It plays on the match's own pitch and
## figures (main.gd in state "show"), and nothing before it gives the final away.
signal done()

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Victory = preload("res://victory.gd")
const Harbour = preload("res://run/harbour.gd")
const INK := Color("17121c")
const FLOCK := 2.7 # s, the first gulls
const SWAP := 4.2 # ...nothing but wings: the ground changes
const CLEAR := 5.2
const CREW := 5.3 # the crew comes down, one by one
const DOCKER := 6.7 # ...and Docker
const READY := 7.6 # you may go on
const FALL := .45 # s from the top of the screen to the ground
const MINE := [Vector2(0, 5), Vector2(-5, 6.5), Vector2(5, 6.5), Vector2(-9.5, 5), Vector2(9.5, 5)]
const THEIRS := [Vector2(0, -1.5), Vector2(-6, -5.5), Vector2(6, -5.5), Vector2(-11, -4), Vector2(11, -4)]
const CRATES := [Vector2(-14, -9), Vector2(13, -10), Vector2(16, 3), Vector2(-17, 4)]

var host # main.gd
var look := Looks.CHOSEN
var pad := false
var run
var since := 0.0
var swapped := false
var landed := 0
var birds := [] # [when, height, size, speed, beat]
var bits := []

func _ready():
	visible = false

func open(new_run, to_look: int):
	run = new_run
	look = to_look
	since = 0
	swapped = false
	landed = 0
	birds.clear()
	for k in 120: # few at first, then all at once
		var part := k / 119.0
		birds.append([lerpf(FLOCK, SWAP + .25, pow(part, .55)) - .35, randf_range(-20, 740), randf_range(1.0, 2.1) + part * 1.5, randf_range(1500, 2100), randf() * TAU])
	birds.sort_custom(func(a, b): return a[2] < b[2]) # the big ones in front
	bits.clear()
	for k in 120:
		bits.append([Vector2(randf_range(0, 1280), randf_range(-500, 300)), Vector2(randf_range(-30, 30), randf_range(120, 230)), Victory.PAPERS[k % 5], randf() * TAU])
	host.hud.visible = false
	host.m.reset(0)
	host.view.clear()
	host.stadium.set_quay(false)
	place(0, MINE)
	place(5, [Vector2(0, -60), Vector2(0, -60), Vector2(0, -60), Vector2(0, -60), Vector2(0, -60)]) # gone home
	host.feel("cheer")
	host.sfx.play("cup")
	visible = true

func close():
	if visible:
		visible = false
		for a in host.actors:
			a.visible = true

func place(from: int, spots: Array):
	for i in 5:
		host.m.p[from + i] = spots[i]
		host.m.v[from + i] = Vector2.ZERO
	host.m.owner = -1
	host.m.ball = Vector2(0, 60) # behind the camera
	host.focus = Vector2(0, 0)

## The other team, their ground and their quay, behind all those wings.
func swap():
	swapped = true
	var at: int = run.match_no
	run.match_no = run.LENGTH
	var teams: Array = run.teams()
	run.match_no = at
	host.m.load_teams(teams[0], teams[1])
	host.m.reset(0)
	host.recast(&"docker")
	host.m.boss.banner = 0
	for k in CRATES.size():
		host.m.boss.falling.append([CRATES[k], .9 + k * .28])
	host.stadium.set_quay(true)
	host.stadium.set_venue(&"")
	place(0, MINE)
	place(5, THEIRS)
	host.feel("sulk", "present")
	host.sfx.play("horn")

func handle(action: String) -> bool:
	if not visible or action != "ok" or since < 1.0:
		return false
	if since < DOCKER: # a press jumps to Docker, it never skips him
		if not swapped:
			swap()
		since = DOCKER
		return true
	if since < READY:
		return false
	close()
	done.emit()
	return true

func lands(i: int) -> float:
	return DOCKER if i == 5 else CREW + (i - 6) * .3

func _process(dt):
	if not visible:
		return
	var before := since
	since += dt
	if since >= SWAP and not swapped:
		swap()
	for t in [FLOCK, FLOCK + .5, SWAP - .5, SWAP + .5]:
		if before < t and since >= t:
			host.sfx.play("gull")
	for b in bits:
		b[0] += b[1] * dt
		b[3] += dt * 3
	# where the camera looks is ours now, not the ball's
	host.focus = Vector2(0, -1)
	if swapped:
		for i in range(5, 10):
			var left := lands(i) - since
			host.actors[i].visible = left < FALL
			if i == 5: # nobody is as big as Docker, not today
				host.actors[i].scale *= 1.55
			host.actors[i].position.y -= maxf(0, left / FALL) * 620
			if left <= 0 and before < lands(i):
				touch_down(i)
		for f in host.m.boss.falling.duplicate():
			f[1] -= dt
			if f[1] <= 0:
				host.m.boss.falling.erase(f)
				host.m.boss.crates.append([f[0], Harbour.HITS])
				thump(f[0], .08)
	queue_redraw()

func touch_down(i: int):
	thump(host.m.p[i], .5 if i == 5 else .06)
	if i == 5:
		host.sfx.play("horn")
		host.sfx.play("relic_boss")
		for j in 5:
			host.actors[j].jolt(2.0)

func thump(at: Vector2, hard: float):
	host.puffs.append([at, 1.0])
	host.thud = maxf(host.thud, hard)
	host.sfx.play("crate")

## Where the cup is: coming down to your captain, then off with the gulls, then with Docker.
func cup_at() -> Vector2:
	var over: Vector2 = host.screen(host.m.p[0], 3.6)
	if since < SWAP:
		var down := 1 - pow(1 - clampf((since - .3) / 2.4, 0, 1), 2)
		var at := Vector2(over.x, lerpf(-120, over.y - 40, down))
		var away := maxf(0, since - FLOCK - .35)
		return at + Vector2(-1500, -260) * away * away
	var fall := maxf(0, (DOCKER - since) / FALL) * 620
	return host.screen(host.m.p[5]) + Vector2(118, -92 - fall) # under his arm

func _draw():
	var ink := Kit.tint(look, "ink")
	if since < SWAP or since > DOCKER - FALL:
		Victory.paint_cup(self, cup_at(), .62, sin(since * 3) * .1)
	if since < SWAP:
		var gone := clampf((since - FLOCK) / .6, 0, 1)
		for b in bits:
			draw_set_transform(b[0], b[3], Vector2(1, .4 + .6 * absf(cos(b[3] * 1.7))))
			draw_rect(Rect2(-6, -4, 12, 8), Color(b[2], 1 - gone))
		draw_set_transform(Vector2.ZERO)
		if gone < 1:
			Kit.cut(self, "CHAMPIONS!", Vector2(640, 92), 88, Color(Kit.GOLD, 1 - gone), 0, look, Color(ink, 1 - gone), maxf(0, 1 - since / .5) * .5)
	for b in birds:
		var x: float = 1420 - (since - b[0]) * b[3]
		if x > -260 and x < 1500:
			gull(self, Vector2(x, b[1] + sin(since * 5 + b[4]) * 14), b[2], since * 17 + b[4])
	var white := 1 - clampf(absf(since - SWAP) / .32, 0, 1)
	if white > 0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(.95, .96, 1, minf(1, white * 1.6)))
	if since > DOCKER:
		var t := since - DOCKER
		Kit.cut(self, "NOT SO FAST!", Vector2(640, 84), 88, Kit.GOLD, 0, look, ink, maxf(0, 1 - t / .4) * .6)
		if t > .35:
			var s := Kit.style(look)
			Kit.plate(self, Rect2(360, 596, 560, 58), Kit.tint(look, "away").darkened(.15), look, 4, Kit.PAPER)
			Kit.cut(self, "GULL HARBOUR CREW", Vector2(640, 625), 32, Kit.PAPER, 0, look, ink)
			Kit.text(self, "Their cup. Their quay. The real final.", Vector2(640, 676), 18, Kit.GOLD, 0, .1, 4)
			if since > READY:
				var key := "A" if pad else "Enter"
				var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure("Go on", 17) + 40
				Kit.plate(self, Rect2(1250 - w, 670, w, 40), s.deep, look, 3, Kit.PAPER)
				Kit.hint(self, Vector2(1250 - w + 18, 691), key, "Go on", look)

## A gull on its way to the left, seen from the side. Thick ink only round the outside.
static func gull(c: CanvasItem, at: Vector2, size: float, beat: float):
	c.draw_set_transform(at, sin(beat) * .06, Vector2.ONE * size)
	var up := sin(beat)
	var tip := Vector2(34, -62 * up - 8)
	var far := PackedVector2Array([Vector2(-14, -6), Vector2(10, -8), tip + Vector2(-12, 6)])
	var near := PackedVector2Array([Vector2(-16, -2), Vector2(20, -4), Vector2(34, -26 * up), tip + Vector2(16, 10), Vector2(8, -34 * up)])
	var tail := PackedVector2Array([Vector2(26, -8), Vector2(54, -12), Vector2(50, 2), Vector2(28, 8)])
	var beak := PackedVector2Array([Vector2(-44, -12), Vector2(-66, -5), Vector2(-62, 1), Vector2(-44, 0)])
	var body := PackedVector2Array()
	for k in 18:
		var a := TAU * k / 18
		body.append(Vector2(2, 0) + Vector2(cos(a) * 34, sin(a) * 15))
	var head := PackedVector2Array()
	for k in 14:
		var a := TAU * k / 14
		head.append(Vector2(-34, -9) + Vector2(cos(a) * 15, sin(a) * 14))
	for shape in [far, tail, beak, body, head, near]:
		var edge: PackedVector2Array = shape.duplicate()
		edge.append(shape[0])
		c.draw_polyline(edge, INK, 7)
	for pair in [[far, Color("93a5bd")], [tail, Color("2a2733")], [beak, Color("ffb02e")], [body, Color("f4f6fb")], [head, Color("f4f6fb")]]:
		c.draw_colored_polygon(pair[0], pair[1])
	var rim := near.duplicate()
	rim.append(near[0])
	c.draw_polyline(rim, INK, 4)
	for k in range(1, near.size() - 1): # a fan, so a folded wing never breaks the drawing
		c.draw_primitive(PackedVector2Array([near[0], near[k], near[k + 1]]), PackedColorArray([Color("c9d4e2")]), PackedVector2Array())
	c.draw_circle(Vector2(-39, -11), 4.6, Color.WHITE)
	c.draw_circle(Vector2(-41, -10), 2.4, INK)
	c.draw_line(Vector2(-46, -18), Vector2(-33, -14), INK, 4)
	c.draw_set_transform(Vector2.ZERO)
