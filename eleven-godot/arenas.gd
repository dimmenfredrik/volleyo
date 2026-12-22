extends RefCounted
## The places the short films happen in, seen from the side, and the things in them (props).
## paint() fills the screen behind the figures of a showreel; the ground starts at y 350.
## prop() draws one prop in front of them: [kind, where, seconds, extra, age].
const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Tint = preload("res://run/tint.gd")
const Tricks = preload("res://run/tricks.gd")
const PAPER := Color("fff7e2")
const INK := Color("0d1020")
const CARD := Color("d9a866")

static func poly(c: CanvasItem, pts: Array, col: Color):
	c.draw_colored_polygon(PackedVector2Array(pts), col)

static func dot(c: CanvasItem, at: Vector2, r: float, col: Color):
	c.draw_circle(at, r, col, true, -1, true)

static func bands(c: CanvasItem, top: Color, low: Color, from := -30.0, to := 350.0, n := 7):
	for k in n:
		c.draw_rect(Rect2(-30, from + (to - from) * k / n, 1340, (to - from) / n + 1), top.lerp(low, float(k) / (n - 1)))

static func floor_of(c: CanvasItem, col: Color, stripe: Color, line := INK):
	c.draw_rect(Rect2(-30, 350, 1340, 400), col)
	for k in range(-1, 9):
		if k % 2 == 0:
			var l := k * 190.0
			poly(c, [Vector2(l + 80, 350), Vector2(l + 236, 350), Vector2(l + 210, 750), Vector2(l - 50, 750)], stripe)
	c.draw_line(Vector2(-30, 352), Vector2(1310, 352), line, 6)

## Flat ovals on the ground, always in the same places.
static func patches(c: CanvasItem, n: int, r: float, col: Color, rim := Color.TRANSPARENT):
	for k in n:
		c.draw_set_transform(Vector2(70 + fposmod(k * 397.0, 1240), 400 + (k * 137) % 290), 0, Vector2(1, .3))
		if rim.a > 0:
			dot(c, Vector2.ZERO, r + 10 + k % 3 * r * .3, rim)
		dot(c, Vector2.ZERO, r + k % 3 * r * .3, col)
	c.draw_set_transform(Vector2.ZERO)

static func lamp(c: CanvasItem, at: Vector2, beam := Color(1, .97, .8, .08)):
	c.draw_line(at, at + Vector2(0, 290), INK, 12)
	poly(c, [at + Vector2(-44, 0), at + Vector2(44, 0), at + Vector2(260, 500), at + Vector2(-260, 500)], beam)
	c.draw_rect(Rect2(at - Vector2(60, 26), Vector2(120, 52)), INK)
	for n in 8:
		dot(c, at + Vector2(-42 + n % 4 * 28, -12 + n / 4 * 24), 9, Color("fffbe0"))

static func people(c: CanvasItem, y: float, rows: int, cols: Array, t: float, dark := .35):
	for r in rows:
		for k in 32:
			var at := Vector2(k * 42 + (r % 2) * 21, y + r * 32 - absf(sin(t * 5 + k * 1.7 + r)) * 9)
			var tone: Color = cols[(k + r) % cols.size()].darkened(dark - r * .08)
			c.draw_rect(Rect2(at + Vector2(-15, 10), Vector2(30, 30)), tone.darkened(.25))
			dot(c, at, 13, tone)

static func paint(reel, c: CanvasItem, place: String):
	var t: float = reel.clock
	match place:
		"ground": ground(c, t, reel.film.tone)
		"tunnel": tunnel(c, t)
		"dunes": dunes(c, t)
		"bog": bog(c, t)
		"lava": lava(c, t)
		"ice": ice(c, t)
		"city": city(c, t)
		"moon": moon(c, t)
		"quay": quay(c, t)
		_: ground(c, t, reel.film.tone)

## The training ground: a small stand and two lamps in the colour of whoever is on.
static func ground(c: CanvasItem, t: float, tone: Color):
	var night := Color("141a3c")
	bands(c, night, night.lerp(tone, .55))
	for k in 6: # light fans out from behind the stand
		var a := -PI / 2 + (k - 2.5) * .34 + sin(t * .3 + k) * .05
		poly(c, [Vector2(880, 380), Vector2(880, 380) + Vector2.from_angle(a - .07) * 900, Vector2(880, 380) + Vector2.from_angle(a + .07) * 900], Color(tone, .1))
	lamp(c, Vector2(560, 92), Color(tone.lerp(PAPER, .6), .09))
	lamp(c, Vector2(1236, 92), Color(tone.lerp(PAPER, .6), .09))
	c.draw_rect(Rect2(-30, 226, 1340, 90), night.darkened(.2))
	people(c, 232, 2, [tone, PAPER, night.lightened(.3), tone.darkened(.2)], t)
	c.draw_rect(Rect2(-30, 298, 1340, 54), INK)
	for k in 6:
		var l := k * 230.0 - 60
		c.draw_rect(Rect2(l + 4, 303, 222, 43), night.lerp(tone, .8 if k % 2 else .25))
		dot(c, Vector2(l + 115, 324), 12, PAPER if k % 2 else tone)
	var grass := Color("3f9a50").lerp(tone, .1)
	floor_of(c, grass, grass.darkened(.1))
	c.draw_line(Vector2(-30, 386), Vector2(1310, 386), Color(PAPER, .75), 5)
	c.draw_set_transform(Vector2(880, 480), 0, Vector2(1, .3))
	c.draw_arc(Vector2.ZERO, 300, 0, TAU, 64, Color(PAPER, .45), 9, true)
	c.draw_set_transform(Vector2.ZERO)

## Under the stand, with the lights of the pitch at the end.
static func tunnel(c: CanvasItem, t: float):
	c.draw_rect(Rect2(-30, -30, 1340, 780), Color("2a2740"))
	var far := Rect2(490, 170, 300, 180)
	poly(c, [Vector2(-30, -30), Vector2(1310, -30), Vector2(far.end.x, far.position.y), Vector2(far.position.x, far.position.y)], Color("1d1b30"))
	poly(c, [Vector2(-30, 750), Vector2(1310, 750), far.end, Vector2(far.position.x, far.end.y)], Color("4a4560"))
	poly(c, [Vector2(260, 750), Vector2(1020, 750), Vector2(720, 350), Vector2(560, 350)], Color("2f7a4a")) # a green runner
	for side in 2: # the walls in the colour of each team
		var tone: Color = [Color("2f6fe0"), Color("e0433c")][side]
		var x := func(v: float) -> float: return v if side == 0 else 1280 - v
		poly(c, [Vector2(x.call(-30), 330), Vector2(x.call(490), 262), Vector2(x.call(490), 300), Vector2(x.call(-30), 470)], tone.darkened(.35))
		for k in 4: # the bricks' lines
			c.draw_line(Vector2(x.call(-30), 60 + k * 175), Vector2(x.call(490), 186 + k * 42), Color(INK, .5), 4)
		for k in 5:
			var q := pow(k / 5.0, .7)
			var px: float = x.call(lerpf(20, 490, q))
			c.draw_line(Vector2(px, lerpf(0, 170, q)), Vector2(px, lerpf(690, 350, q)), Color(INK, .45), 5 - k * .6)
	# the pitch outside
	c.draw_rect(far.grow(9), INK)
	c.draw_rect(far, Color("9fd8ff"))
	c.draw_rect(Rect2(far.position.x, 268, far.size.x, 82), Color("57b04f"))
	for k in 16:
		dot(c, Vector2(far.position.x + 10 + k * 18.6, 256 - absf(sin(t * 6 + k * 1.3)) * 6), 9, [Color("ffce32"), Color("e8443c"), PAPER, Color("4a90e8")][k % 4])
	for k in 3:
		poly(c, [Vector2(far.position.x + 20, 350), Vector2(far.end.x - 20, 350), Vector2(900 + k * 90, 750), Vector2(380 - k * 90, 750)], Color(1, .97, .8, .07))
	for k in 4: # lamps in the ceiling
		var q := k / 4.0
		var y := lerpf(20, 160, sqrt(q))
		var w := lerpf(150, 34, sqrt(q))
		var on := .75 + .25 * sin(t * 23 + k * 2) if k == 1 and fposmod(t, 3.4) < .35 else 1.0
		poly(c, [Vector2(640 - w, y), Vector2(640 + w, y), Vector2(640 + w * .8, y + 12 * (1 - q * .6)), Vector2(640 - w * .8, y + 12 * (1 - q * .6))], Color(1, .96, .78, on))

static func dunes(c: CanvasItem, t: float):
	bands(c, Color("f08a3c"), Color("ffe6a0"))
	dot(c, Vector2(980, 170), 96, Color(1, .95, .7, .35))
	dot(c, Vector2(980, 170), 74, Color("fff3c0"))
	for p in [[230, 170, 210], [470, 230, 130], [1150, 215, 160]]:
		poly(c, [Vector2(p[0], p[1]), Vector2(p[0] - p[2], 352), Vector2(p[0] + p[2], 352)], Color("b8713a"))
		poly(c, [Vector2(p[0], p[1]), Vector2(p[0] + p[2] * .25, 352), Vector2(p[0] + p[2], 352)], Color("8f5330"))
	for k in 5:
		c.draw_set_transform(Vector2(k * 310 - 10, 372), 0, Vector2(1, .34))
		dot(c, Vector2.ZERO, 230, Color("e6a44e") if k % 2 else Color("d8913f"))
	c.draw_set_transform(Vector2.ZERO)
	floor_of(c, Color("eebd68"), Color("e4ae58"), Color("a8692f"))
	for k in 12: # ripples
		var at := Vector2((k * 263) % 1240, 392 + (k * 71) % 290)
		c.draw_polyline(PackedVector2Array([at, at + Vector2(26, -6), at + Vector2(54, 0), at + Vector2(82, -6), at + Vector2(108, 0)]), Color("c98f42"), 4, true)
	for p in [[70, 1.15], [1216, 1.3], [760, .7]]: # cacti
		var at := Vector2(p[0], 372)
		var u: float = p[1] * 100
		for w in [[9, INK], [0, Color("4f9a50")]]:
			c.draw_line(at, at + Vector2(0, -u * 1.5), w[1], u * .34 + w[0], true)
			dot(c, at + Vector2(0, -u * 1.5), u * .17 + w[0] * .5, w[1])
			for s in [-1, 1]:
				var e := at + Vector2(s * u * .42, -u * (.7 if s < 0 else .9))
				c.draw_line(at + Vector2(0, e.y - at.y), e, w[1], u * .2 + w[0], true)
				c.draw_line(e, e + Vector2(0, -u * .4), w[1], u * .2 + w[0], true)
				dot(c, e, u * .1 + w[0] * .5, w[1])
				dot(c, e + Vector2(0, -u * .4), u * .1 + w[0] * .5, w[1])
	for k in 14: # sand on the wind
		var x := fposmod(k * 157.0 + t * (240 + k % 4 * 60), 1500) - 110
		c.draw_line(Vector2(x, 200 + (k * 67) % 420), Vector2(x + 90, 196 + (k * 67) % 420), Color(1, .93, .7, .5), 3)

static func bog(c: CanvasItem, t: float):
	bands(c, Color("22383c"), Color("a7b468"))
	dot(c, Vector2(940, 130), 58, Color("f3f0b8"))
	for k in 7: # bare trees
		var at := Vector2([40, 200, 390, 760, 1060, 1180, 1270][k], 356)
		var h := 190.0 + (k * 53) % 90
		var sway := sin(t * .7 + k) * 5
		c.draw_line(at, at + Vector2(sway, -h), Color("1b2a2a"), 24 - k % 3 * 5, true)
		for b in 4:
			var from := at + Vector2(sway * (.4 + b * .2), -h * (.45 + b * .16))
			var s := 1 if (b + k) % 2 else -1
			c.draw_polyline(PackedVector2Array([from, from + Vector2(s * 40, -24), from + Vector2(s * 58, -62)]), Color("1b2a2a"), 9 - b, true)
	floor_of(c, Color("5f7d3c"), Color("557236"))
	patches(c, 8, 62, Color("4b3a2a"), Color("35281f"))
	for k in 10: # bubbles in the mud
		var q := fposmod(t * .5 + k * .31, 1.0)
		dot(c, Vector2(70 + fposmod((k % 8) * 397.0, 1240) + k * 5 - 20, 400 + ((k % 8) * 137) % 290 - 6), q * 11, Color(.55, .44, .3, 1 - q))
	for k in 7: # toadstools
		var at := Vector2([120, 170, 520, 700, 990, 1110, 1240][k], 376 + k % 2 * 14)
		var u := 20.0 + k % 3 * 9
		c.draw_rect(Rect2(at + Vector2(-u * .3 - 3, -u), Vector2(u * .6 + 6, u + 3)), INK)
		c.draw_rect(Rect2(at + Vector2(-u * .3, -u), Vector2(u * .6, u)), PAPER)
		var cap := PackedVector2Array()
		for a in 13:
			cap.append(at + Vector2(-cos(a * PI / 12) * u, -u - sin(a * PI / 12) * u))
		c.draw_colored_polygon(cap, Color("d9483c") if k % 2 else Color("9a5fc0"))
		cap.append(cap[0])
		c.draw_polyline(cap, INK, 5, true)
		dot(c, at + Vector2(-u * .3, -u * 1.45), u * .17, PAPER)
		dot(c, at + Vector2(u * .4, -u * 1.3), u * .13, PAPER)
	for k in 6: # mist
		c.draw_set_transform(Vector2(fposmod(k * 260.0 + t * 22, 1700) - 200, 338 + k % 3 * 16), 0, Vector2(1, .16))
		dot(c, Vector2.ZERO, 220, Color(.9, .96, .8, .22))
	c.draw_set_transform(Vector2.ZERO)

static func lava(c: CanvasItem, t: float):
	bands(c, Color("1c0a18"), Color("c23b22"))
	var top := Vector2(900, 120)
	for k in 14: # it never stops
		var q := fposmod(t * .55 + k * .137, 1.0)
		var way := sin(k * 5.3) * 190
		dot(c, top + Vector2(way * q, -170 * 4 * q * (1 - q) * (.6 + k % 3 * .25) + q * 90), 12 - k % 3 * 3, Color("ffb03a") if k % 2 else Color("ff6a2a"))
	for k in 6:
		var q := fposmod(t * .13 + k / 6.0, 1.0)
		dot(c, top + Vector2(sin(k * 2.0) * 40 - q * 160, -30 - q * 190), 26 + q * 80, Color(.16, .07, .12, .6 * (1 - q)))
	poly(c, [Vector2(520, 356), Vector2(836, 116), Vector2(964, 116), Vector2(1290, 356)], INK)
	poly(c, [Vector2(536, 356), Vector2(842, 123), Vector2(958, 123), Vector2(1274, 356)], Color("4a2430"))
	poly(c, [Vector2(842, 123), Vector2(958, 123), Vector2(930, 180), Vector2(944, 262), Vector2(906, 216), Vector2(888, 312), Vector2(872, 196)], Color("ff7a2a"))
	poly(c, [Vector2(862, 123), Vector2(938, 123), Vector2(914, 166), Vector2(898, 236), Vector2(884, 170)], Color("ffd34a"))
	for p in [[-20, 210, 200], [250, 250, 160], [420, 285, 110]]:
		poly(c, [Vector2(p[0], p[1]), Vector2(p[0] - p[2], 356), Vector2(p[0] + p[2], 356)], Color("2b1420"))
	floor_of(c, Color("3c2732"), Color("35212c"))
	for k in 7: # glowing cracks
		var at := Vector2(40 + (k * 337) % 1180, 388 + (k * 97) % 280)
		var line := PackedVector2Array([at, at + Vector2(46, 16), at + Vector2(88, 4), at + Vector2(140, 26), at + Vector2(190, 14)])
		var glow := .6 + .4 * sin(t * 3 + k)
		c.draw_polyline(line, Color(1, .35, .1, .35 * glow), 24, true)
		c.draw_polyline(line, Color("ff7a2a"), 10, true)
		c.draw_polyline(line, Color("ffd860"), 4, true)
	for k in 18: # embers
		var q := fposmod(t * .22 + k * .173, 1.0)
		dot(c, Vector2((k * 211) % 1280 + sin(t * 2 + k) * 22, 700 - q * 700), 4 * (1 - q) + 1, Color(1, .7, .3, 1 - q))

static func ice(c: CanvasItem, t: float):
	bands(c, Color("0f1f4a"), Color("8fd0ea"))
	for n in 3: # northern lights
		var pts := PackedVector2Array()
		var low := PackedVector2Array()
		for k in 27:
			var x := k * 52.0 - 30
			var y := 70 + n * 34 + sin(k * .5 + t * .6 + n * 2) * 26
			pts.append(Vector2(x, y))
			low.append(Vector2(x, y + 62 + 20 * sin(k * .9 + t)))
		low.reverse()
		c.draw_colored_polygon(pts + low, Color([Color("6affc0"), Color("8ab8ff"), Color("d08aff")][n], .2))
	for p in [[120, 130, 200], [380, 190, 170], [700, 150, 210], [1010, 180, 190], [1240, 120, 180]]:
		poly(c, [Vector2(p[0], p[1]), Vector2(p[0] - p[2], 354), Vector2(p[0] + p[2], 354)], Color("5f9cc8"))
		poly(c, [Vector2(p[0], p[1]), Vector2(p[0] + 20, 354), Vector2(p[0] + p[2], 354)], Color("477fb0"))
		poly(c, [Vector2(p[0], p[1]), Vector2(p[0] - p[2] * .32, p[1] + (354 - p[1]) * .32), Vector2(p[0] - 14, p[1] + 48), Vector2(p[0] + 14, p[1] + 70), Vector2(p[0] + p[2] * .32, p[1] + (354 - p[1]) * .32)], PAPER)
	floor_of(c, Color("c3e8f4"), Color("b2dcee"), Color("3a6f98"))
	for k in 9: # skate marks and shine
		var at := Vector2((k * 283) % 1200, 396 + (k * 89) % 290)
		c.draw_line(at, at + Vector2(130, 18), Color(1, 1, 1, .8), 4, true)
		c.draw_line(at + Vector2(24, 14), at + Vector2(110, 26), Color("8fc4de"), 3, true)
	for k in 5: # blocks
		var at := Vector2([40, 128, 1130, 1212, 1262][k], 372 + k % 2 * 8)
		var u := 60.0 + k % 2 * 22
		c.draw_rect(Rect2(at + Vector2(-u / 2 - 5, -u - 5), Vector2(u + 10, u + 10)), INK)
		c.draw_rect(Rect2(at + Vector2(-u / 2, -u), Vector2(u, u)), Color("9fdcf0"))
		c.draw_line(at + Vector2(-u * .3, -u * .3), at + Vector2(u * .1, -u * .8), PAPER, 6, true)
	for k in 40:
		var q := fposmod(t * (.1 + k % 4 * .03) + k * .173, 1.0)
		dot(c, Vector2(fposmod(k * 173.0 + sin(t + k) * 30, 1290), q * 720), 2.5 + k % 3, Color(1, 1, 1, .9))

static func city(c: CanvasItem, t: float):
	bands(c, Color("150f38"), Color("e0686a"))
	dot(c, Vector2(1030, 120), 60, Color("fff0c8"))
	dot(c, Vector2(1052, 108), 52, Color("453064"))
	for k in 15: # the skyline
		var x := k * 94.0 - 40
		var h := 90.0 + (k * 71) % 150
		c.draw_rect(Rect2(x, 352 - h, 86, h), Color("241a48") if k % 2 else Color("2e2258"))
		for w in 12:
			if (k * 7 + w * 5 + int(t * .3 + w)) % 3:
				var y := 352 - h + 14 + w / 3 * 26
				if y < 336:
					c.draw_rect(Rect2(x + 14 + w % 3 * 22, y, 13, 15), Color("ffd66a") if (k + w) % 4 else Color("7fd8ff"))
	for k in 2: # a water tank each side
		var at := Vector2([110, 1190][k], 352)
		for l in [-34, 34]:
			c.draw_line(at + Vector2(l, 0), at + Vector2(l * .8, -70), INK, 9)
		c.draw_rect(Rect2(at + Vector2(-52, -160), Vector2(104, 96)), INK)
		c.draw_rect(Rect2(at + Vector2(-45, -153), Vector2(90, 82)), Color("8a5a48"))
		poly(c, [at + Vector2(-62, -154), at + Vector2(0, -204), at + Vector2(62, -154)], INK)
	c.draw_rect(Rect2(-30, 350, 1340, 400), Color("5a5670"))
	for k in 9:
		c.draw_line(Vector2(640 + (k - 4) * 150, 350), Vector2(640 + (k - 4) * 330, 750), Color("4c4862"), 5)
	for k in 5:
		c.draw_line(Vector2(-30, 372 + k * k * 16 + k * 14), Vector2(1310, 372 + k * k * 16 + k * 14), Color("4c4862"), 4)
	for k in 50: # the springy fence
		c.draw_line(Vector2(k * 34 - 200, 352), Vector2(k * 34 - 90, 242), Color(.86, .88, 1, .3), 2, true)
		c.draw_line(Vector2(k * 34 - 200, 242), Vector2(k * 34 - 90, 352), Color(.86, .88, 1, .3), 2, true)
	for k in 8:
		c.draw_line(Vector2(k * 186 - 10, 240), Vector2(k * 186 - 10, 356), INK, 9)
	c.draw_line(Vector2(-30, 241), Vector2(1310, 241), INK, 9)
	c.draw_line(Vector2(-30, 353), Vector2(1310, 353), INK, 9)
	c.draw_line(Vector2(-30, 392), Vector2(1310, 392), Color(PAPER, .8), 5)

static func moon(c: CanvasItem, t: float):
	bands(c, Color("070816"), Color("2a2352"))
	for k in 70:
		dot(c, Vector2((k * 191) % 1280, (k * 83) % 330), 1.2 + k % 3 * .8, Color(1, 1, .9, .5 + .5 * sin(t * 2 + k * 1.7)))
	dot(c, Vector2(250, 140), 86, INK)
	dot(c, Vector2(250, 140), 80, Color("3f86d8"))
	for p in [[-30, -26, 30], [16, 22, 34], [-46, 24, 16], [40, -34, 18]]:
		dot(c, Vector2(250 + p[0], 140 + p[1]), p[2], Color("5fbf6a"))
	var at := Vector2(880 + sin(t * .7) * 26, 128 + sin(t * 1.3) * 10) # the mothership
	for s in 2:
		c.draw_set_transform(at, sin(t * .7) * .04, Vector2(1, .3))
		dot(c, Vector2.ZERO, 206 - s * 7, [INK, Color("8a80c8")][s])
	c.draw_set_transform(at + Vector2(0, -12), 0, Vector2(1, .3))
	dot(c, Vector2.ZERO, 150, Color("a79ee0"))
	c.draw_set_transform(at + Vector2(0, -30), 0, Vector2(1, .8))
	dot(c, Vector2.ZERO, 70, INK)
	dot(c, Vector2.ZERO, 63, Color("8dffb0"))
	dot(c, Vector2(-20, -22), 15, Color(1, 1, 1, .7))
	c.draw_set_transform(Vector2.ZERO)
	for k in 7:
		var a := lerpf(.12, .88, k / 6.0) * PI
		dot(c, at + Vector2(-cos(a) * 176, 20 + sin(a) * 28), 10, Color("ffe14a") if int(t * 5) % 7 == k else Color("5a4fa0"))
	for k in 6: # hills
		c.draw_set_transform(Vector2(k * 260 - 10, 368), 0, Vector2(1, .4))
		dot(c, Vector2.ZERO, 190, Color("7f7a9a") if k % 2 else Color("6d6888"))
	c.draw_set_transform(Vector2.ZERO)
	floor_of(c, Color("aaa6be"), Color("a19db6"), Color("4a4668"))
	patches(c, 9, 48, Color("8a86a2"), Color("c9c5da"))

static func quay(c: CanvasItem, t: float):
	bands(c, Color("26406a"), Color("f0b48a"))
	dot(c, Vector2(640, 262), 74, Color("ffe6a8"))
	c.draw_rect(Rect2(-30, 262, 1340, 90), Color("2f6f94"))
	for k in 14:
		var x := fposmod(k * 113.0 + t * 14, 1380) - 60
		c.draw_line(Vector2(x, 276 + (k * 17) % 66), Vector2(x + 56, 276 + (k * 17) % 66), Color("8fd0e0"), 4, true)
	var boat := Vector2(420, 262 + sin(t * 1.2) * 4)
	poly(c, [boat + Vector2(-130, -26), boat + Vector2(150, -26), boat + Vector2(116, 24), boat + Vector2(-104, 24)], INK)
	poly(c, [boat + Vector2(-120, -20), boat + Vector2(138, -20), boat + Vector2(110, 18), boat + Vector2(-98, 18)], Color("c8453c"))
	c.draw_rect(Rect2(boat + Vector2(-70, -70), Vector2(70, 46)), PAPER)
	c.draw_rect(Rect2(boat + Vector2(20, -92), Vector2(30, 68)), INK)
	for k in 2: # cranes
		var at := Vector2([800, 1120][k], 352)
		var s := 1.0 + k * .2
		for l in [-40, 40]:
			c.draw_line(at + Vector2(l * s, 0), at + Vector2(l * .5 * s, -200 * s), Color("1c2440"), 13)
		c.draw_line(at + Vector2(-40, 0) * s, at + Vector2(20, -200) * s, Color("1c2440"), 6)
		c.draw_line(at + Vector2(80, -210) * s, at + Vector2(-190, -250) * s, Color("1c2440"), 15)
		var hook := at + Vector2(-150 + sin(t * .6 + k) * 12, -140) * s
		c.draw_line(at + Vector2(-150, -244) * s, hook, INK, 4)
		c.draw_rect(Rect2(hook + Vector2(-32, 0), Vector2(64, 42)), INK)
		c.draw_rect(Rect2(hook + Vector2(-27, 5), Vector2(54, 32)), Color("e0a03c"))
	for k in 8: # containers
		var at := Vector2([-20, 100, 20, 1090, 1200, 1140, 220, 980][k], [352, 352, 296, 352, 352, 296, 352, 352][k])
		var tone: Color = [Color("c8453c"), Color("3f7fc0"), Color("e0a03c"), Color("3f9a70"), Color("c8453c"), Color("3f7fc0"), Color("3f9a70"), Color("e0a03c")][k]
		c.draw_rect(Rect2(at + Vector2(-58, -56), Vector2(116, 56)), INK)
		c.draw_rect(Rect2(at + Vector2(-53, -51), Vector2(106, 47)), tone)
		for l in 6:
			c.draw_line(at + Vector2(-42 + l * 17, -46), at + Vector2(-42 + l * 17, -8), tone.darkened(.25), 5)
	c.draw_rect(Rect2(-30, 350, 1340, 400), Color("a0713f"))
	for k in 7: # planks
		c.draw_line(Vector2(-30, 366 + k * k * 7 + k * 12), Vector2(1310, 366 + k * k * 7 + k * 12), Color("7a522c"), 5)
	c.draw_line(Vector2(-30, 352), Vector2(1310, 352), INK, 8)
	for k in 6: # gulls
		var g := Vector2(fposmod(k * 260.0 + t * (40 + k * 6), 1400) - 60, 70 + (k * 47) % 110)
		var w := sin(t * 7 + k) * 9
		c.draw_polyline(PackedVector2Array([g + Vector2(-20, -w), g, g + Vector2(20, -w)]), PAPER, 5, true)

# ---------------------------------------------------------------- props

static func prop(reel, c: CanvasItem, p: Array):
	var at: Vector2 = reel.spot_of(p[1])
	var age: float = p[4]
	var q: float = age / p[2] # 0..1
	var left: float = p[2] - age
	var tone: Color = reel.film.tone
	match p[0]:
		"icon": # what this is about, up in the air
			if p[3] == &"":
				return
			var u := 104.0 * minf(1, age * 6) * minf(1, left * 6)
			var mid := Vector2(at.x, 196 + sin(age * 2.4) * 7)
			if u < 6:
				return
			for k in 8:
				var a := age * .6 + k * TAU / 8
				poly(c, [mid, mid + Vector2.from_angle(a) * u, mid + Vector2.from_angle(a + .3) * u], Color(tone, .22))
			dot(c, mid, u * .62, INK)
			dot(c, mid, u * .57, tone.lerp(PAPER, .55) if Tricks.family(p[3]) == &"" else tone.darkened(.5))
			var fam: StringName = Tricks.family(p[3])
			var art: Texture2D = Kit.icon(p[3]) if fam == &"" else null
			if fam != &"":
				Kit.glyph(c, fam, mid, u * .86, tone, INK)
			elif art:
				c.draw_texture_rect(art, Rect2(mid - Vector2(u, u) * .46, Vector2(u, u) * .92), false)
		"arm": # Inky's long arm, there and back
			var from := at + Vector2(reel.actor(p[1]).side * 26, -96)
			var goal: Vector2 = reel.spot_of(p[3]) + Vector2(-50, -20)
			rope(c, from, from.lerp(goal, sin(minf(1, q) * PI)), Color("e8604a"), 17, age)
		"tongue":
			var f = reel.actor(p[1])
			var ball: Array = reel.ball_at(reel.t)
			var mouth := at + Vector2(f.side * 40, -50 * f.scale.y)
			var goal: Vector2 = ball[0] - Vector2(reel.cam(reel.t), ball[1] + 16)
			rope(c, mouth, mouth.lerp(goal, minf(1, q * 3)), Color("ff7f9d"), 15, age)
		"beam":
			var ball: Array = reel.ball_at(reel.t)
			var goal: Vector2 = ball[0] - Vector2(reel.cam(reel.t), ball[1] + 16)
			var from := at + Vector2(0, -230)
			var side := (goal - from).orthogonal().normalized()
			for k in 3:
				var w := 54.0 - k * 15 + sin(age * 20 + k) * 4
				poly(c, [from + side * 9, goal + side * w, goal - side * w, from - side * 9], Color(.72, 1, .42, .22))
			for k in 4:
				var z := from.lerp(goal, 1 - fposmod(age * 1.4 + k * .25, 1.0))
				c.draw_line(z + side * 34, z - side * 34, Color(.9, 1, .7, .8), 4, true)
		"light": # the mothership's beam
			var w := 150 * minf(1, age * 4) * minf(1, left * 4)
			for k in 3:
				poly(c, [Vector2(850, 130), Vector2(910, 130), at + Vector2(w - k * 34, 6), at + Vector2(-w + k * 34, 6)], Color(.6, 1, .72, .17))
		"warp":
			for e in 2:
				var foot: Vector2 = at if e == 0 else reel.spot_of(p[3])
				var k := 1 - q
				var w: float = 150 * k if e == 0 else 190 - 90 * k
				poly(c, [foot + Vector2(-w, 0), foot + Vector2(w, 0), foot + Vector2(w * .5, -330 * k), foot + Vector2(-w * .5, -330 * k)], Color(.55, 1, .7, .4 * k))
				c.draw_set_transform(foot, 0, Vector2(1, .3))
				c.draw_arc(Vector2.ZERO, w, 0, TAU, 40, Color(.55, 1, .7, k), 12, true)
				c.draw_set_transform(Vector2.ZERO)
		"bone":
			c.draw_set_transform(at, -.3, Vector2(1.7, 1.5) * minf(1, age * 8))
			for coat in [[INK, 4.0], [Color("f7f0d6"), 0.0]]:
				c.draw_line(Vector2(-15, 0), Vector2(15, 0), coat[0], 8 + coat[1] * 2, true)
				for e in [-1, 1]:
					for u in [-1, 1]:
						dot(c, Vector2(17 * e, 6 * u), 7 + coat[1], coat[0])
			c.draw_set_transform(Vector2.ZERO)
		"cloud":
			var show := minf(1, age * 4) * minf(1, left * 2)
			for k in 26:
				var a := k * 2.4 + age * (.35 if k % 2 else -.25)
				var r := sqrt((k + .5) / 26.0) * 230 * minf(1, .25 + age * 2.6)
				dot(c, at + Vector2(cos(a) * r, sin(a) * r * .5 - 60), 62 + 16 * sin(k * 5.1), Color(.79, .69, .96, .2 * show))
			for k in 22:
				var a := k * 1.7 - age * .6
				var glow := .5 + .5 * sin(age * 7 + k * 2.1)
				dot(c, at + Vector2(cos(a) * 240 * fposmod(k * .37, 1.0), -fposmod(age * 60 + k * 41, 230) + 20), 3 + 4 * glow, Color(1, .96, .7, glow * show))
		"boom":
			var r := 340 * sqrt(q)
			var mid := at - Vector2(0, 90)
			c.draw_set_transform(at, 0, Vector2(1, .34))
			c.draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(PAPER, 1 - q), 34 * (1 - q) + 2, true)
			c.draw_set_transform(Vector2.ZERO)
			for k in 14:
				var a := k * TAU / 14 + k % 3 * .1
				var d := Vector2.from_angle(a)
				dot(c, mid + d * r * .8 * Vector2(1, .7), 46 * (1 - q), [Color("ff5a2a"), Color("ffb03a"), Color("ffe58a")][k % 3])
		"crate": # falls, lands and breaks
			var land := .72
			if q < land:
				var up := 640 * (1 - pow(q / land, 2))
				crate(c, at - Vector2(0, up), 150)
			else:
				var b := (q - land) / (1 - land)
				for k in 8:
					var a := -PI * (k + .5) / 8
					c.draw_set_transform(at + Vector2(cos(a) * 240 * b, sin(a) * 200 * b + 90 * b * b - 40), k + b * 5)
					c.draw_rect(Rect2(-37, -12, 74, 24), INK)
					c.draw_rect(Rect2(-32, -7, 64, 14), CARD)
				c.draw_set_transform(Vector2.ZERO)
		"decoy": # a cardboard copy of whoever it is
			var sway := sin(age * 7) * 4
			var grow := minf(1, age * 7)
			var top := at + Vector2(sway, -262 * grow)
			c.draw_line(at, top + Vector2(0, 160 * grow), INK, 12, true)
			var board := PackedVector2Array([top + Vector2(-72, 0), top + Vector2(72, -7), top + Vector2(76, 170 * grow), top + Vector2(-70, 174 * grow)])
			c.draw_colored_polygon(board, CARD)
			board.append(board[0])
			c.draw_polyline(board, INK, 8, true)
			var face: Texture2D = Tint.picture(Looks.texture(reel.look, p[3], "head"), 0)
			if face:
				c.draw_texture_rect(face, Rect2(top + Vector2(-70, 4), Vector2(140, 164 * grow)), false, Color(1, 1, 1, .92))
		"zzz":
			for k in 3:
				var z := fposmod(age * .5 + k / 3.0, 1.0)
				Kit.cut(c, "Z", at + Vector2(30 + z * 70 + sin(z * 9) * 12, -70 - z * 130), 18 + z * 24, Color(tone, 1 - z * .6), 0, reel.look, INK)
		"notes":
			for k in 5:
				var z := fposmod(age * .55 + k * .2, 1.0)
				var n := at + Vector2(sin(k * 2.2 + age * 2) * 120, -120 - z * 170)
				var col := Color([Color("ffd34a"), Color("5ce0ff"), Color("ff7ac0")][k % 3], 1 - z)
				for w in [[INK, 5.0], [col, 0.0]]:
					dot(c, n, 12 + w[1], Color(w[0], 1 - z))
					c.draw_line(n + Vector2(10, 0), n + Vector2(10, -44), Color(w[0], 1 - z), 5 + w[1] * 1.6)
					c.draw_line(n + Vector2(10, -44), n + Vector2(30, -34), Color(w[0], 1 - z), 7 + w[1] * 1.6)
		"clock": # the hand goes round fast
			var mid := at + (Vector2(0, -300) if p[1] is int else Vector2(0, 40))
			var u := 46.0 * minf(1, age * 8) * minf(1, left * 8)
			dot(c, mid, u + 7, INK)
			dot(c, mid, u, PAPER)
			var part := PackedVector2Array([mid])
			for k in 17:
				part.append(mid + Vector2.from_angle(-PI / 2 + TAU * fposmod(q * (1 if p[1] is int else 5), 1.0) * k / 16) * u * .86)
			if q > .04 and u > 10 and fposmod(q * (1 if p[1] is int else 5), 1.0) > .05:
				c.draw_colored_polygon(part, tone)
			c.draw_line(mid, mid + Vector2.from_angle(-PI / 2 + TAU * q * (1 if p[1] is int else 5)) * u * .8, INK, 6, true)
		"cards": # three new ones, turned over
			for k in 3:
				var turn := clampf((age - k * .16) * 3.5, 0, 1)
				var w := 92 * absf(cos(turn * PI))
				var mid := at + Vector2((k - 1) * 122, 6 - sin(turn * PI) * 34)
				c.draw_rect(Rect2(mid - Vector2(w / 2 + 6, 62), Vector2(w + 12, 124)), INK)
				c.draw_rect(Rect2(mid - Vector2(w / 2, 56), Vector2(w, 112)), Color("5b3fa8") if turn < .5 else [Color("4da3ff"), Color("ffb43a"), Color("5fd08a")][k])
				if w > 60:
					Kit.cut(c, "?" if turn < .5 else "+", mid, 34, PAPER, 0, reel.look, INK)

static func crate(c: CanvasItem, foot: Vector2, u: float):
	var r := Rect2(foot - Vector2(u / 2, u), Vector2(u, u))
	c.draw_rect(r.grow(6), INK)
	c.draw_rect(r, CARD)
	for k in 3:
		c.draw_line(r.position + Vector2(0, u * (k + 1) / 4), r.position + Vector2(u, u * (k + 1) / 4), CARD.darkened(.35), 5)
	c.draw_line(r.position + Vector2(8, 8), r.end - Vector2(8, 8), INK, 26)
	c.draw_line(r.position + Vector2(8, 8), r.end - Vector2(8, 8), CARD.lightened(.15), 15)

## A tongue or an arm.
static func rope(c: CanvasItem, from: Vector2, to: Vector2, col: Color, w: float, age: float):
	var side := (to - from).orthogonal().normalized()
	var pts := PackedVector2Array()
	for k in 17:
		var q := k / 16.0
		pts.append(from.lerp(to, q) + side * sin(q * 9 - age * 30) * 13 * sin(q * PI))
	c.draw_polyline(pts, INK, w + 10, true)
	dot(c, to, w + 6, INK)
	c.draw_polyline(pts, col, w, true)
	dot(c, to, w + 1, col)
	dot(c, to - Vector2(5, 5), w * .3, col.lightened(.5))
