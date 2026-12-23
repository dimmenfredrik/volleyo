extends RefCounted
## How the ball and Zazzo's tongue are drawn. Nothing here changes the match, it only reads it.
## The ball rolls as a real sphere, stretches when it flies fast, squashes on every kick and bounce,
## leaves a ribbon behind it (gold for shots, white for passes) and keeps a shadow on the grass
## that shrinks as it rises, so you can read how high it is. Kicks, bounces and specials leave
## a ring on the ground.

const Looks = preload("res://looks/looks.gd")
const Tint = preload("res://run/tint.gd")
const INK := Color("131b37")
const CARD := Color("c8a06a")
const CARD_DARK := Color("9a7a44")
const GOLD := Color("ffce32")
const HOT := Color("ff6539")
const PINK := Color("f2768b")
const PINK_LIGHT := Color("ffb3c1")
const SIZE := 12.5 # ball radius in pixels at the middle of the pitch
const ROLL := .22 # metres, how big the ball is when it rolls
const TRAIL := 9

var host # main.gd: screen(), factor(), cam, actors
var rot := Basis()
var squash := 0.0
var squash_dir := Vector2.UP
var rings := [] # [where, age 0..1, colour, metres]
var trail := [] # [where, height]
var hot := false
var panels := []

func _init(main):
	host = main
	var g := (1.0 + sqrt(5.0)) / 2 # the corners of an icosahedron are the middles of the black panels
	for a in [-1, 1]:
		for b in [-g, g]:
			panels.append(Vector3(0, a, b).normalized())
			panels.append(Vector3(a, b, 0).normalized())
			panels.append(Vector3(b, 0, a).normalized())

func clear():
	rings.clear()
	trail.clear()
	squash = 0

## After every step of the match.
func step(m, old_ball: Vector2, old_height: float, old_owner: int, dt: float):
	var d: Vector2 = m.ball - old_ball
	if d.length() > .0001 and d.length() < 5:
		rot = Basis(Vector3(d.y, 0, -d.x).normalized(), d.length() / (ROLL if m.Ways.way == 0 else SIZE * host.factor(m.ball) / maxf(1, host.screen(m.ball).distance_to(host.screen(m.ball + Vector2.RIGHT)))) ) * rot
		rot = rot.orthonormalized()
	squash = maxf(0, squash - dt * 6)
	for r in rings:
		r[1] += dt * 2.6
	rings = rings.filter(func(r): return r[1] < 1)
	match m.event:
		"shoot":
			kick(m, 1.0, GOLD, 1.7)
			hot = true
		"pass":
			kick(m, .7, Color.WHITE, 1.1)
			hot = false
		"save", "hit":
			kick(m, .8, Color.WHITE, 1.2)
		"swap":
			rings.append([m.p[m.skill_by], 0.0, GOLD, 2.2])
		"pop":
			rings.append([m.pop_at, 0.0, CARD, 1.8])
	if old_height > .08 and m.height <= 0 and m.owner < 0:
		squash = maxf(squash, clampf(-m.vz, .5, 1)) # a bounce: flat for a moment
		squash_dir = Vector2.UP
		rings.append([m.ball, 0.0, Color(.93, .95, .78), .8])
	for b in m.bumps:
		squash = maxf(squash, clampf(b[1] * .06, .3, 1))
		squash_dir = (host.screen(m.ball) - host.screen(b[0])).normalized()
		rings.append([b[0], 0.0, Color.WHITE, .9])
	if m.touched >= 0:
		# A dribble touch: a small squash along the run, harder for the heavy touches.
		squash = maxf(squash, clampf(.18 + m.who[m.touched].push * .6, .18, .5))
		var along: Vector2 = host.screen(m.ball + m.dv.normalized(), 0) - host.screen(m.ball, 0)
		squash_dir = along.normalized() if along.length() > .1 else Vector2.UP
	if old_owner != m.owner and m.owner >= 0 and m.event == "":
		squash = maxf(squash, .45) # caught by a foot
		squash_dir = Vector2.UP
	if m.owner < 0 and m.bv.length() > 12:
		trail.push_front([m.ball, m.height])
		if trail.size() > TRAIL:
			trail.pop_back()
	elif not trail.is_empty():
		trail.pop_back()

func kick(m, amount: float, col: Color, size: float):
	squash = maxf(squash, amount)
	var dir: Vector2 = host.screen(m.ball + m.bv.normalized(), m.height) - host.screen(m.ball, m.height)
	squash_dir = dir.normalized() if dir.length() > .1 else Vector2.UP
	rings.append([m.ball, 0.0, col, size])

const BEAM := Color("b79bff")

## A special was used: a ring in the team colour under the player.
func special(where: Vector2, col: Color):
	rings.append([where, 0.0, col, 2.4])

## On the grass, under everyone.
func paint_ground(c: CanvasItem, m):
	for r in rings:
		var f: float = host.factor(r[0])
		var radius: float = (14 + r[3] * 26 * r[1]) * f
		ring_oval(c, host.screen(r[0]), radius, Color(r[2], .75 * (1 - r[1])), 5 * f * (1 - r[1]) + 1)
	var h: float = minf(m.height, 7.0)
	var f: float = host.factor(m.ball)
	var at: Vector2 = host.screen(m.ball)
	c.draw_set_transform(at, 0, Vector2(1, .46))
	c.draw_circle(Vector2.ZERO, SIZE * f * (1 - h * .07), Color(0, .04, .14, .55 - h * .05), true, -1, true)
	c.draw_set_transform(Vector2.ZERO)

## The hitboxes, for looking at: the ball and every body it can hit.
func paint_boxes(c: CanvasItem, m):
	for i in 10:
		var at: Vector2 = m.p[i]
		var r: float = m.Ways.BODY
		var pts := PackedVector2Array()
		for k in 33:
			pts.append(host.screen(at + Vector2.from_angle(TAU * k / 32) * r))
		var col := Color("57e0ff") if i < 5 else Color("ff7a7a")
		c.draw_colored_polygon(pts.slice(0, 32), Color(col, .4))
		c.draw_polyline(pts, INK, 4.5, true)
		c.draw_polyline(pts, col, 2.5, true)
	var b: Vector2 = ball_spot(m)
	var wide: float = host.screen(m.ball).distance_to(host.screen(m.ball + Vector2.RIGHT * m.Ways.BALL)) + 2.5
	c.draw_arc(b, wide, 0, TAU, 40, INK, 5.5, true)
	c.draw_arc(b, wide, 0, TAU, 40, GOLD, 3, true)

func ring_oval(c: CanvasItem, at: Vector2, r: float, col: Color, w: float):
	c.draw_set_transform(at, 0, Vector2(1, .46))
	c.draw_arc(Vector2.ZERO, r, 0, TAU, 40, col, w / .46 * .6, true)
	c.draw_set_transform(Vector2.ZERO)

## Where the ball is drawn: at the foot of whoever has it, at the tip of a tongue pulling it in.
func ball_spot(m) -> Vector2:
	for k in m.licks:
		var l: Array = m.licks[k]
		if l[2] == "ball" and m.owner == k:
			return tongue_tip(m, k)
	var b: Vector2 = host.screen(m.ball, m.height + .48)
	if m.owner >= 0 and m.Ways.way == 4 and m.v[m.owner].length() > 9: # a hard boot makes it jump a little, twice
		var s: float = m.touch_t / (m.touch_len * .8)
		var top: float = {&"train": .75, &"heavy": .5, &"electric": .16}.get(m.who[m.owner].style, 0.0)
		if s < 1:
			b.y -= top * 26 * host.factor(m.ball) * (sin(PI * s / .62) if s < .62 else .35 * sin(PI * (s - .62) / .38))
	if m.owner >= 0:
		var foot: Vector2 = host.screen(m.p[m.owner])
		var f: float = host.factor(m.ball)
		if m.Ways.real():
			return b
		if m.Ways.way > 0: # in front of him is in front of him, also up the pitch. A little to the side, so his back does not hide it
			var up := clampf((foot.y - b.y) / (16.0 * f), 0, 1) * clampf(1 - absf(b.x - foot.x) / (30.0 * f), 0, 1)
			b.x += host.actors[m.owner].side * 36 * f * up
			return b
		if absf(b.x - foot.x) < 14 and b.y < foot.y:
			b.x = foot.x + host.actors[m.owner].side * 19 * f
		b.y = maxf(b.y, foot.y - 12 * f)
	return b

## Agent Bill's cardboard copies: a standee on a stick, with a fake ball at its feet if he had the ball.
func paint_decoys(c: CanvasItem, m):
	for k in m.decoys:
		var d: Array = m.decoys[k]
		var at: Vector2 = host.screen(d[0])
		var f: float = host.factor(d[0])
		var sway := sin(d[1] * 7.0) * 2.0 * f
		var w := 30.0 * f
		var top := at + Vector2(sway, -112 * f)
		c.draw_line(at, top + Vector2(0, 70 * f), INK, 5 * f, true)
		var board := PackedVector2Array([top + Vector2(-w, 0), top + Vector2(w, -3 * f), top + Vector2(w + 2 * f, 72 * f), top + Vector2(-w + 1 * f, 74 * f)])
		var edge := board.duplicate()
		edge.append(board[0])
		c.draw_colored_polygon(board, CARD)
		c.draw_line(board[2], board[3], CARD_DARK, 6 * f, true)
		c.draw_polyline(edge, INK, 4 * f, true)
		var face: Texture2D = Tint.picture(Looks.texture(host.look, String(m.who[k].art), "head"), 0 if k < 5 else 1)
		if face:
			c.draw_texture_rect(face, Rect2(top + Vector2(-w * .95, 2 * f), Vector2(w * 1.9, 70 * f)), false, Color(1, 1, 1, .92))
		if d[2]:
			var fake := at + Vector2(16 * f, -6 * f)
			c.draw_circle(fake, SIZE * f + 2.5, INK, true, -1, true)
			c.draw_circle(fake, SIZE * f, Color.WHITE, true, -1, true)
			c.draw_circle(fake + Vector2(3, 2) * f, 4 * f, Color("d9dde8"), true, -1, true)

## Skull's bones, lying on the grass. A ring in the colour of the team that dropped them.
func paint_bones(c: CanvasItem, m):
	for b in m.bones:
		var at: Vector2 = host.screen(b[0])
		var f: float = host.factor(b[0]) * minf(1.0, (m.BONE_TIME - b[1]) * 6.0)
		var fade: float = minf(1.0, b[1])
		var col: Color = host.MINE if b[2] < 5 else host.THEIRS
		c.draw_set_transform(at, 0, Vector2(1, .46))
		c.draw_arc(Vector2.ZERO, 27 * f, 0, TAU, 32, Color(col, .8 * fade), 4 * f, true)
		c.draw_set_transform(at, -.35 + sin(b[0].x * 9) * .5, Vector2(f, f * .8))
		for coat in [[Color(INK, fade), 4.0], [Color(.97, .94, .84, fade), 0.0]]:
			c.draw_line(Vector2(-13, 0), Vector2(13, 0), coat[0], 7 + coat[1] * 2, true)
			for end in [-1, 1]:
				for up in [-1, 1]:
					c.draw_circle(Vector2(15 * end, 5 * up), 6 + coat[1], coat[0], true, -1, true)
		c.draw_set_transform(Vector2.ZERO)

## Moth's dust: soft lilac puffs that turn slowly, and glitter.
func paint_dust(c: CanvasItem, m):
	for d in m.dust:
		var age: float = m.DUST_TIME - d[1]
		var show: float = minf(1.0, age * 5.0) * minf(1.0, d[1] * 1.5)
		for k in 14:
			var a := k * 2.4 + age * (.35 if k % 2 else -.25)
			var where: Vector2 = d[0] + Vector2(cos(a), sin(a)) * d[3] * sqrt((k + .5) / 14.0) * .92 * minf(1.0, .3 + age * 4.0)
			var h: float = .4 + .35 * sin(age * 1.6 + k)
			c.draw_circle(host.screen(where, h), (30 + 9 * sin(k * 5.1)) * host.factor(where), Color(.78, .68, .95, .2 * show), true, -1, true)
		for k in 16:
			var a := k * 1.7 - age * .6
			var where: Vector2 = d[0] + Vector2(cos(a), sin(a)) * d[3] * fposmod(k * .37, 1.0)
			var glow := .5 + .5 * sin(age * 7 + k * 2.1)
			c.draw_circle(host.screen(where, .3 + fposmod(age * .4 + k * .21, 1.6)), (1.5 + 2.5 * glow) * host.factor(where), Color(1, .96, .7, glow * show), true, -1, true)

## Blorg's warp: a green ring closes where he was, another opens where he is, with a streak between.
func paint_warps(c: CanvasItem, m):
	for w in m.warps:
		var k: float = w[2] / m.WARP_TIME # 1 at first, 0 when it is over
		for end in 2:
			var f: float = host.factor(w[end])
			var foot: Vector2 = host.screen(w[end])
			var wide: float = (46 * k if end == 0 else 62 - 34 * k) * f
			var high := 130 * f * k
			c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-wide, 0), foot + Vector2(wide, 0), foot + Vector2(wide * .5, -high), foot + Vector2(-wide * .5, -high)]), Color(BEAM, .4 * k))
			ring_oval(c, foot, wide, Color(BEAM, k), 5 * f)
		var a: Vector2 = host.screen(w[0], 1.0)
		var b: Vector2 = host.screen(w[1], 1.0)
		for s in 7:
			var t := (s + .5) / 7.0
			c.draw_circle(a.lerp(b, t) + Vector2(0, sin(t * 9 + k * 12) * 9), 7 * k * (.4 + t), Color(.92, 1, .8, .9 * k), true, -1, true)

func paint_ball(c: CanvasItem, m):
	var b := ball_spot(m)
	var f: float = host.factor(m.ball)
	var rad := SIZE * f
	# the line down to the shadow says how high a lob is
	if m.height > 1.2 and m.owner < 0:
		var ground: Vector2 = host.screen(m.ball)
		var n := int(b.distance_to(ground) / 10)
		for j in n:
			if j % 2 == 0:
				c.draw_line(b.lerp(ground, j / float(n)), b.lerp(ground, (j + 1) / float(n)), Color(1, 1, 1, .28), 2, true)
	if m.beamed and m.owner < 0: # Zorb's beam holds it up
		var low: Vector2 = host.screen(m.ball)
		var wide := rad * 2.6
		c.draw_colored_polygon(PackedVector2Array([b + Vector2(-rad, 0), b + Vector2(rad, 0), low + Vector2(wide, 0), low + Vector2(-wide, 0)]), Color(BEAM, .28))
		c.draw_circle(b, rad * 1.9, Color(BEAM, .35), true, -1, true)
		ring_oval(c, low, wide, Color(BEAM, .9), 3 * f)
	paint_trail(c, m, rad)
	# stretch along a fast flight, squash on impact
	var vel: Vector2 = (host.screen(m.ball + m.bv * .04, m.height + m.vz * .04) - host.screen(m.ball, m.height)) / .04
	var stretch := clampf((vel.length() - 260) / 2400, 0, .28) if m.owner < 0 else 0.0
	var dir := vel.normalized() if stretch > 0 else squash_dir
	var k := squash * .38
	var scale := Vector2(1 + stretch - k, 1 - stretch * .55 + k * .8)
	c.draw_set_transform(b, dir.angle(), scale)
	c.draw_circle(Vector2.ZERO, rad + 2.2, INK, true, -1, true)
	c.draw_circle(Vector2.ZERO, rad, Color(.78, .83, .92), true, -1, true)
	c.draw_set_transform(b, dir.angle(), scale)
	c.draw_circle(Vector2(-.13, -.13).rotated(-dir.angle()) * rad, rad * .86, Color.WHITE, true, -1, true)
	var view: Basis = host.cam.global_transform.basis.inverse()
	for n in panels:
		var mid: Vector3 = view * (rot * n)
		if mid.z < .08:
			continue
		var t1: Vector3 = n.cross(Vector3.UP if absf(n.y) < .9 else Vector3.RIGHT).normalized()
		var t2: Vector3 = n.cross(t1)
		var pts := PackedVector2Array()
		for j in 5:
			var a := TAU * j / 5
			var q: Vector3 = view * (rot * (n + (t1 * cos(a) + t2 * sin(a)) * .36).normalized())
			pts.append(Vector2(q.x, -q.y).rotated(-dir.angle()) * rad * .97)
		c.draw_colored_polygon(pts, INK)
	c.draw_arc(Vector2.ZERO, rad + .6, 0, TAU, 32, INK, 2.4, true)
	c.draw_set_transform(b, dir.angle(), scale)
	c.draw_circle(Vector2(-.38, -.42).rotated(-dir.angle()) * rad, rad * .17, Color(1, 1, 1, .9), true, -1, true)
	c.draw_set_transform(Vector2.ZERO)

## A tapered ribbon behind a free ball: gold and orange for shots, white for passes.
func paint_trail(c: CanvasItem, m, rad: float):
	if trail.size() < 2 or m.owner >= 0:
		return
	var pts: Array = [host.screen(m.ball, m.height + .48)]
	for t in trail:
		pts.append(host.screen(t[0], t[1] + .48))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var cols := PackedColorArray()
	var n := pts.size()
	for j in n:
		var a: Vector2 = pts[maxi(0, j - 1)]
		var z: Vector2 = pts[mini(n - 1, j + 1)]
		var side := (z - a).orthogonal().normalized()
		var w := rad * .95 * (1 - j / float(n))
		left.append(pts[j] + side * w)
		right.append(pts[j] - side * w)
		var u := j / float(n - 1)
		cols.append((GOLD.lerp(HOT, u) if hot else Color.WHITE) * Color(1, 1, 1, (.75 if hot else .45) * (1 - u)))
	var poly := left.duplicate()
	var shade := cols.duplicate()
	for j in range(n - 1, -1, -1):
		poly.append(right[j])
		shade.append(cols[j])
	if Geometry2D.triangulate_polygon(poly).size() > 0:
		c.draw_polygon(poly, shade)

## --- the tongue ---

const OUT := .07 # seconds to shoot out
const HOLD := .05

## How far out the tongue is, 0..1.
func reach(m, k: int) -> float:
	var l: Array = m.licks[k]
	var e: float = m.LICK - l[1]
	if l[2] == "mate":
		return minf(1, e / OUT)
	if e < OUT:
		return 1 - pow(1 - e / OUT, 3)
	if e < OUT + HOLD:
		return 1.0 + (.06 * sin((e - OUT) / HOLD * PI) if l[2] == "miss" else 0.0)
	var back: float = (e - OUT - HOLD) / (m.LICK - OUT - HOLD)
	return 1 - back * back

func mouth(m, k: int) -> Vector2:
	var f: float = host.factor(m.p[k])
	return host.actors[k].position + Vector2(host.actors[k].side * 15 * f, -50 * f)

func tongue_tip(m, k: int) -> Vector2:
	var l: Array = m.licks[k]
	var end: Vector2 = host.screen(l[0], .5)
	if l[2] == "miss": # flops down at full stretch
		var e: float = m.LICK - l[1]
		end += Vector2(0, 26 * host.factor(l[0]) * clampf((e - OUT) / .1, 0, 1))
	return mouth(m, k).lerp(end, reach(m, k))

func paint_tongues(c: CanvasItem, m):
	for k in m.licks:
		var l: Array = m.licks[k]
		var f: float = host.factor(m.p[k])
		var from: Vector2 = mouth(m, k)
		var tip: Vector2 = tongue_tip(m, k)
		var e: float = m.LICK - l[1]
		var along := tip - from
		var side := along.orthogonal().normalized()
		var sag := (10.0 if l[2] == "miss" else 4.0) * f
		var wobble := 7.0 * f * maxf(0, 1 - e / .2)
		var pts := PackedVector2Array()
		for j in 13:
			var t := j / 12.0
			pts.append(from + along * t + side * (sin(PI * t) * sag + sin(t * 9 - e * 50) * wobble * t * (1 - t) * 4))
		var w := 8.0 * f
		c.draw_polyline(pts, INK, w + 5, true)
		c.draw_polyline(pts, PINK, w, true)
		var shine := PackedVector2Array()
		for p in pts.slice(1, 11):
			shine.append(p - side * w * .22)
		c.draw_polyline(shine, PINK_LIGHT, 2.2 * f, true)
		var bulb := w * 1.25
		if l[2] == "mate": # stuck to the teammate
			bulb *= .9
		c.draw_circle(tip, bulb + 2.6, INK, true, -1, true)
		c.draw_circle(tip, bulb, PINK, true, -1, true)
		c.draw_circle(tip - Vector2(bulb, bulb) * .35, bulb * .3, PINK_LIGHT, true, -1, true)
		if l[2] == "miss" and e > OUT and e < OUT + .12: # a little whiff where it missed
			for j in 3:
				var d := Vector2.from_angle(-PI / 2 + (j - 1) * .7)
				c.draw_line(tip + d * (bulb + 5), tip + d * (bulb + 13), Color(1, 1, 1, .8), 2.5, true)
