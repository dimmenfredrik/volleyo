extends Node2D
## Draws the final's pitch from run/harbour.gd: puddles and warning rings on the ground,
## bollards and crates as things the players can stand behind. The static functions draw one
## thing anywhere, so the intro screen can show them too.
const Harbour = preload("res://run/harbour.gd")
const Pitch = preload("res://pitch.gd")
const INK = Color("1b1830")
const RING = Color("ffd23c")
const DROP := 13.0 # m, where a crate comes into view
const FALL := .55 # s of the warning in which it falls

const EXTRA := 6 # room for the crates Docker orders (match.gd, yard)

var host # main.gd, for the camera
var props := [] # one node each: the bollards, then the crates
var since := 0.0

func _init(main):
	host = main

func _ready():
	for i in Harbour.BOLLARD_Y.size() * 2 + Harbour.CAP + EXTRA:
		var node := Node2D.new()
		node.draw.connect(paint_prop.bind(node, i))
		add_child(node)
		props.append(node)

func _process(dt):
	since += dt
	var quay = host.m.boss
	var loads := cargo()
	visible = quay != null or not loads.is_empty()
	if not visible:
		return
	for i in props.size():
		var at := Vector2.INF
		if i < Harbour.BOLLARD_Y.size() * 2:
			at = bollard_at(i) if quay else Vector2.INF
		elif i - Harbour.BOLLARD_Y.size() * 2 < loads.size():
			at = loads[i - Harbour.BOLLARD_Y.size() * 2][0]
		props[i].visible = at != Vector2.INF
		if props[i].visible:
			props[i].z_index = 110 + int(at.y * 3) # sorted among the players
			props[i].queue_redraw()

static func bollard_at(i: int) -> Vector2:
	var n := Harbour.BOLLARD_Y.size()
	return Vector2(-Pitch.W if i < n else Pitch.W, Harbour.BOLLARD_Y[i % n])

## The crates of the quay and the ones Docker ordered.
func cargo() -> Array:
	return (boxes(host.m.boss) if host.m.boss else []) + boxes(host.m.yard)

## [where, height, cracked] of every crate that can be seen, falling ones last.
func boxes(quay) -> Array:
	var list := []
	for c in quay.crates:
		list.append([c[0], 0.0, c[1] < Harbour.HITS])
	for f in quay.falling:
		if f[1] < FALL:
			list.append([f[0], DROP * pow(f[1] / FALL, .8), false])
	return list

func paint_prop(node: Node2D, i: int):
	var n := Harbour.BOLLARD_Y.size() * 2
	if i < n:
		var at := bollard_at(i)
		bollard(node, host.screen(at), host.factor(at))
		return
	var loads := cargo()
	if i - n >= loads.size():
		return
	var c: Array = loads[i - n]
	var pt: Vector2 = host.screen(c[0], c[1])
	var f: float = host.factor(c[0])
	if c[1] > 0: # the crane's cable and hook
		var top := pt - Vector2(0, 62 * f)
		node.draw_line(top, Vector2(top.x, -40), INK, 5 * f, true)
		for side in [-1, 1]:
			node.draw_line(top, pt + Vector2(side * 30, -42) * f, INK, 4 * f, true)
	else:
		oval_fill(node, pt, Vector2(42, 17) * f, Color(0, .02, .1, .4))
	crate(node, pt, f, c[2])

## Puddles and warning rings. Called from main's ground layer, under the players.
func paint_ground(c: CanvasItem, quay):
	if quay.rise > 0:
		for puddle in Harbour.PUDDLES:
			var grow: float = ease(quay.rise, .5)
			var pts := PackedVector2Array()
			for k in 40:
				var a := TAU * k / 40
				var wob := 1 + .04 * sin(a * 3 + puddle[0].x) + .03 * sin(a * 5 + 1)
				pts.append(host.screen(puddle[0] + Vector2(cos(a), sin(a)) * puddle[1] * wob * grow))
			water(c, pts, quay.rise)
			var mid: Vector2 = host.screen(puddle[0])
			gleam(c, mid, Vector2(pts[0].x - mid.x, absf(pts[10].y - mid.y)), since)
	for f in quay.falling:
		var size: Vector2 = Vector2(46, 46 * .46) * host.factor(f[0])
		target(c, host.screen(f[0]), size, 1 - f[1] / Harbour.WARNING, since)

static func oval(at: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40
		pts.append(at + Vector2(cos(a), sin(a)) * r * (1 + .03 * sin(a * 3)))
	return pts

static func oval_fill(c: CanvasItem, at: Vector2, r: Vector2, col: Color):
	c.draw_colored_polygon(oval(at, r), col)

static func water(c: CanvasItem, pts: PackedVector2Array, full: float):
	c.draw_colored_polygon(pts, Color("2f8fd8", .8 * full))
	var edge := pts.duplicate()
	edge.append(pts[0])
	c.draw_polyline(edge, Color(INK, full), 8, true)
	c.draw_polyline(edge, Color("bfeaff", full), 4, true)

## Light moving on the water.
static func gleam(c: CanvasItem, at: Vector2, r: Vector2, t: float):
	for k in 3:
		var y: float = (k - 1) * .42 * r.y
		var x: float = ([-.3, .25, -.1][k] + .06 * sin(t * 1.6 + k * 2)) * r.x
		c.draw_line(at + Vector2(x - r.x * .2, y), at + Vector2(x + r.x * .2, y), Color("e6f8ff", .75), 3, true)

## The warning: a yellow ring that is there from the start, and a shadow growing to fill it.
static func target(c: CanvasItem, at: Vector2, r: Vector2, part: float, t: float):
	oval_fill(c, at, r * maxf(.1, part), Color(0, .02, .1, .62))
	var loop := oval(at, r * (1.08 + .05 * sin(t * 9)))
	loop.append(loop[0])
	c.draw_polyline(loop, INK, 10, true)
	c.draw_polyline(loop, RING, 5, true)

static func bollard(c: CanvasItem, at: Vector2, f: float):
	oval_fill(c, at, Vector2(24, 10) * f, Color(0, .02, .1, .4))
	for step in [[INK, 4.0], [Color("3d4558"), 0.0]]:
		var g: float = step[1]
		var col: Color = step[0]
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(-13 - g, g) * f, at + Vector2(-10 - g, -32) * f, at + Vector2(10 + g, -32) * f, at + Vector2(13 + g, g) * f]), col)
		oval_fill(c, at + Vector2(0, -36) * f, Vector2(20 + g, 10 + g) * f, col)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-12, -10) * f, at + Vector2(-11, -19) * f, at + Vector2(11, -19) * f, at + Vector2(12, -10) * f]), RING)
	oval_fill(c, at + Vector2(-3, -39) * f, Vector2(12, 4) * f, Color("75809a"))

static func crate(c: CanvasItem, at: Vector2, f: float, cracked: bool):
	var front := Rect2(at + Vector2(-34, -44) * f, Vector2(68, 50) * f)
	var lid := PackedVector2Array([at + Vector2(-34, -44) * f, at + Vector2(-27, -64) * f, at + Vector2(27, -64) * f, at + Vector2(34, -44) * f])
	c.draw_rect(front.grow(4 * f), INK)
	var rim := lid.duplicate()
	rim.append(lid[0])
	c.draw_polyline(rim, INK, 9 * f, true)
	c.draw_colored_polygon(lid, Color("f0bd72"))
	c.draw_rect(front, Color("cf8f45"))
	for k in [1, 2]:
		var y: float = front.position.y + front.size.y * k / 3
		c.draw_line(Vector2(front.position.x, y), Vector2(front.end.x, y), Color("8a5526"), 3 * f)
	for x in [front.position.x, front.end.x - 11 * f]:
		c.draw_rect(Rect2(x, front.position.y, 11 * f, front.size.y), Color("e5a95c"))
	if cracked:
		c.draw_polyline(PackedVector2Array([at + Vector2(-8, -44) * f, at + Vector2(4, -30) * f, at + Vector2(-7, -18) * f, at + Vector2(6, 4) * f]), INK, 5 * f, true)
