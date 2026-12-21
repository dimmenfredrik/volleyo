extends Node2D
## The season map of a solo run (run/map.gd), between every two stops, like the map in Slay
## the Spire. An old sheet of paper with the final at the top and the warm-up at the bottom.
## Tricks borrowed from Slay the Spire:
## - dotted ink paths drawn by hand; the ones you can take next pulse; where you went is inked solid
## - hover or focus a node and every route on from it darkens, the rest fades
## - masks (map_mask.gdshader): an ink wash hides the floors far ahead and lifts as you get
##   near; the map opens with a round ink wipe, and every new step is inked with one too
## - it opens at the top on the first visit, so you see the boss, then glides down to you
## Left and right pick a node you can reach, up and down look ahead, Enter goes. Mouse too.
signal chosen(id: int)

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Roster = preload("res://characters/roster.gd")
const Tint = preload("res://run/tint.gd")
const Weather = preload("res://run/weather.gd")
const Philosophies = preload("res://run/philosophies.gd")
const Opponents = preload("res://run/opponents.gd")
const Map = preload("res://run/map.gd")
const Heat = preload("res://run/heat.gd")
const Keys = preload("res://controls.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const INK := Color("2a1c12")
const SHEET := Color("ecdcb4")
const STAIN := Color("b99a64")
const RED_INK := Color("a3291b")
const TOP := 96.0 # the map shows between the header and the footer
const BOTTOM := 660.0
const ROW_H := 100.0
const HEAD := 205.0 # room above the final for the crest
const FOOT := 110.0
const MID_X := 580.0
const COL_W := 110.0
const PAPER_X := Vector2(128, 978) # left and right edge of the sheet
const GO := Rect2(1010, 668, 250, 44)
const OPEN_TIME := .95
const STEP_TIME := .6
const NAMES := {&"match": "Match", &"elite": "Tough match", &"village": "Village", &"tent": "Mystery tent",
	&"physio": "Physio", &"chest": "Treasure chest", &"derby": "The derby", &"final": "The final"}

var look := Looks.CHOSEN
var pad := false
var run
var sfx # sound.gd, to play the map's cues
var table := Node2D.new() # the dark table under the sheet
var sheet := Node2D.new() # the paper, its paths and nodes: scrolls, fog and the opening wipe
var ink := Node2D.new() # the step being inked right now: a wipe of its own
var chrome := Node2D.new() # header, legend, footer, the note on a node: never fogged
var scroll := 0.0
var scroll_to := 0.0
var focus := 0 # which of the reachable nodes is picked
var hover := -1 # the node under the mouse
var since := 0.0
var opening := 1.0 # the ink wipe when the map opens, 0 -> 1
var step_t := -1.0 # 0 -> 1 while a new step is inked, else -1
var going := -1 # the node being walked to
var lives_seen := 0 # to shake a heart that was just lost
var shake := 0.0

func _ready():
	add_child(table)
	add_child(sheet)
	sheet.add_child(ink)
	add_child(chrome)
	table.draw.connect(paint_table)
	sheet.draw.connect(paint_sheet)
	ink.draw.connect(paint_ink)
	chrome.draw.connect(paint_chrome)
	var mask := load("res://map_mask.gdshader")
	for layer in [sheet, ink]:
		var mat := ShaderMaterial.new()
		mat.shader = mask
		layer.material = mat
	sheet.material.set_shader_parameter("fog", true)
	ink.material.set_shader_parameter("edge", 26.0)
	visible = false

func open(new_run, to_look: int):
	run = new_run
	look = to_look
	since = 0
	opening = 0
	step_t = -1
	going = -1
	hover = -1
	focus = 0
	var ids: Array = run.reachable()
	scroll_to = target_scroll()
	# The first time, start at the top: the final and who waits there, then glide down to you.
	scroll = 0.0 if run.route.is_empty() else clampf(scroll_to - ROW_H, 0, max_scroll())
	if ids.size() > 1:
		focus = clampi(ids.size() / 2, 0, ids.size() - 1)
	shake = 1.0 if lives_seen > run.lives() and lives_seen > 0 else 0.0
	lives_seen = run.lives()
	visible = true
	if sfx:
		sfx.play("map_open")
	place()

func close():
	visible = false

## Done at once, for tests and the bot: the step being inked arrives now.
func settle():
	if going >= 0:
		var id := going
		going = -1
		step_t = -1
		visible = false
		chosen.emit(id)

func height() -> float:
	return HEAD + (run.map().plan.size() - 1) * ROW_H + FOOT

func max_scroll() -> float:
	return maxf(0, height() - (BOTTOM - TOP))

## Where node id sits on the sheet (map coordinates, y down from the top of the paper).
func spot(id: int) -> Vector2:
	var n: Dictionary = run.node(id)
	var rows: int = run.map().plan.size()
	var at := Vector2(MID_X + (n.col - Map.COLS / 2) * COL_W, HEAD + (rows - 1 - n.row) * ROW_H)
	if n.kind in [&"derby", &"final"]:
		return at
	return at + n.get("nudge", Vector2.ZERO)

## Where you stand: your node, or the start under the first floor.
func here() -> Vector2:
	return spot(run.at) if run.at >= 0 else Vector2(MID_X, height() - FOOT * .45)

func to_screen(p: Vector2) -> Vector2:
	return p + Vector2(0, TOP - scroll)

func target_scroll() -> float:
	var y := here().y - ROW_H * .55
	return clampf(y - (BOTTOM - TOP) * .7, 0, max_scroll())

func choices() -> Array:
	var ids: Array = run.reachable()
	ids.sort_custom(func(a, b): return spot(a).x < spot(b).x)
	return ids

func picked() -> int:
	var ids := choices()
	return ids[clampi(focus, 0, ids.size() - 1)] if not ids.is_empty() else -1

## The node a note is shown for: the one under the mouse, else the picked one.
func shown() -> int:
	return hover if hover >= 0 else picked()

func handle(action: String) -> bool:
	if not visible or going >= 0:
		return false
	var ids := choices()
	match action:
		"left", "right":
			if ids.size() < 2:
				return false
			focus = wrapi(focus + (1 if action == "right" else -1), 0, ids.size())
			hover = -1
			scroll_to = clampf(spot(picked()).y - (BOTTOM - TOP) * .62, 0, max_scroll())
			if sfx:
				sfx.play("map_hover")
			return true
		"up", "down":
			scroll_to = clampf(scroll_to + (-ROW_H * 1.6 if action == "up" else ROW_H * 1.6), 0, max_scroll())
			return true
		"ok":
			if ids.is_empty():
				return false
			go(picked())
			return true
	return false

func go(id: int):
	going = id
	step_t = 0
	scroll_to = clampf(spot(id).y - (BOTTOM - TOP) * .6, 0, max_scroll())
	if sfx:
		sfx.play("map_step")

func node_at(pt: Vector2) -> int:
	if pt.y < TOP or pt.y > BOTTOM:
		return -1
	var best := -1
	var near := 30.0
	for n in run.map().nodes:
		var r := 30.0 if n.kind in [&"derby", &"final"] else 26.0
		var d := to_screen(spot(n.id)).distance_to(pt)
		if d < maxf(near, r) and (best < 0 or d < near):
			best = n.id
			near = d
	return best

func click(pt: Vector2) -> bool:
	if not visible or going >= 0:
		return false
	if GO.has_point(pt):
		return handle("ok")
	var id := node_at(pt)
	var ids := choices()
	if id >= 0 and id in ids:
		focus = ids.find(id)
		go(id)
		return true
	return false

func _input(e):
	if not visible or run == null:
		return
	if e is InputEventMouseMotion:
		var id := node_at(e.position)
		if id != hover:
			hover = id
			var ids := choices()
			if id in ids:
				focus = ids.find(id)
				if sfx:
					sfx.play("map_hover")
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll_to = clampf(scroll_to + (-70.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 70.0), 0, max_scroll())

func _process(dt):
	if not visible or run == null:
		return
	since += dt
	opening = minf(1, opening + dt / OPEN_TIME)
	shake = maxf(0, shake - dt * 1.2)
	scroll = lerpf(scroll, scroll_to, 1 - exp(-(2.4 if run.route.is_empty() else 5.0) * dt))
	if going >= 0:
		step_t += dt / STEP_TIME
		if step_t >= 1.35: # a beat to see the ink dry
			settle()
			return
	place()

## Moves the sheet to the scroll and feeds the masks where everything is now.
func place():
	sheet.position.y = TOP - scroll
	var mat: ShaderMaterial = sheet.material
	var from := to_screen(here())
	mat.set_shader_parameter("reveal", ease(opening, .6) if opening < 1 else 1.0)
	mat.set_shader_parameter("centre", from)
	mat.set_shader_parameter("reach", 1500.0)
	mat.set_shader_parameter("clock", since)
	# Clear up to three floors past the ones you can reach; washed out from five on.
	var row: int = run.node().row if run.at >= 0 else -1
	var rows: int = run.map().plan.size()
	var clear_row := mini(row + 4, rows - 1)
	var y_clear := HEAD + (rows - 1 - clear_row) * ROW_H - ROW_H * .3
	mat.set_shader_parameter("fog_clear", TOP - scroll + y_clear)
	mat.set_shader_parameter("fog_full", TOP - scroll + y_clear - ROW_H * 1.7)
	mat.set_shader_parameter("fog_lift", TOP - scroll + HEAD + 28)
	var im: ShaderMaterial = ink.material
	if going >= 0:
		var to := to_screen(spot(going))
		im.set_shader_parameter("centre", from)
		im.set_shader_parameter("reach", from.distance_to(to) + 40)
		im.set_shader_parameter("reveal", clampf(step_t, 0, 1))
	table.queue_redraw()
	sheet.queue_redraw()
	ink.queue_redraw()
	chrome.queue_redraw()

func ink_col() -> Color:
	return Kit.tint(look, "ink")

# --- drawing helpers, also used for the legend ---

## A hand-drawn line from a to b: a slight curve, the bend fixed by `key`.
static func curve(a: Vector2, b: Vector2, key: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	var side := (b - a).orthogonal().normalized() * rng.randf_range(-11, 11)
	var mid := (a + b) * .5 + side
	var out := PackedVector2Array()
	for k in 17:
		var t := k / 16.0
		out.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	return out

## Dots along a line, leaving room round both ends.
static func dots(c: CanvasItem, pts: PackedVector2Array, col: Color, r: float, gap: float, keep: float):
	var total := 0.0
	for k in range(1, pts.size()):
		total += pts[k].distance_to(pts[k - 1])
	var walked := 0.0
	var next := keep
	for k in range(1, pts.size()):
		var seg := pts[k].distance_to(pts[k - 1])
		while next <= walked + seg and next <= total - keep:
			var p := pts[k - 1].lerp(pts[k], (next - walked) / maxf(seg, .001))
			c.draw_circle(p, r * (.85 + .3 * absf(sin(next * 1.7))), col, true, -1, true)
			next += gap
		walked += seg

## A circle drawn twice by a shaky hand.
static func scribble(c: CanvasItem, at: Vector2, r: float, col: Color, w: float, key: int):
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	var pts := PackedVector2Array()
	var start := rng.randf() * TAU
	for k in 34:
		var a := start + k / 30.0 * TAU
		pts.append(at + Vector2(cos(a), sin(a)) * r * (1.0 + rng.randf_range(-.05, .05) + k * .003))
	c.draw_polyline(pts, col, w, true)

static func flame(c: CanvasItem, at: Vector2, size: float, t: float):
	for layer in 3:
		var k := 1.0 - layer * .28
		var col: Color = [Color("e2491d"), Color("ff9a2e"), Color("ffe27a")][layer]
		var pts := PackedVector2Array()
		for i in 21:
			var a := i / 20.0 * TAU
			var up := maxf(0, -sin(a))
			var wob := sin(t * 9.0 + i * 1.3 + layer) * .08
			var r := size * k * (.55 + up * (.55 + wob + .25 * absf(sin(a * 3 + t * 6))))
			pts.append(at + Vector2(cos(a) * r * .8, sin(a) * r * (.75 if sin(a) > 0 else 1.25)) + Vector2(0, size * .15 * layer))
		c.draw_colored_polygon(pts, col)

## The little picture for a kind of node, in ink, centred on at, about 2r across.
static func icon(c: CanvasItem, kind: StringName, at: Vector2, r: float, col: Color, extra := {}):
	var w := maxf(1.6, r * .13)
	match kind:
		&"match", &"elite", &"derby":
			var ball := RED_INK if kind == &"elite" else col
			if kind == &"elite": # horns
				for s in [-1, 1]:
					c.draw_colored_polygon(PackedVector2Array([at + Vector2(s * r * .45, -r * .6), at + Vector2(s * r * .95, -r * 1.25), at + Vector2(s * r * .85, -r * .25)]), ball)
			c.draw_circle(at, r * .82, SHEET.lightened(.25), true, -1, true)
			c.draw_arc(at, r * .82, 0, TAU, 28, ball, w, true)
			var pent := PackedVector2Array()
			for k in 5:
				var a := -PI / 2 + k * TAU / 5
				pent.append(at + Vector2(cos(a), sin(a)) * r * .3)
				c.draw_line(at + Vector2(cos(a), sin(a)) * r * .3, at + Vector2(cos(a), sin(a)) * r * .8, ball, w * .8, true)
			c.draw_colored_polygon(pent, ball)
			if kind == &"elite": # cross brows
				c.draw_line(at + Vector2(-r * .55, -r * .5), at + Vector2(-r * .12, -r * .32), ball, w * 1.3, true)
				c.draw_line(at + Vector2(r * .55, -r * .5), at + Vector2(r * .12, -r * .32), ball, w * 1.3, true)
		&"village":
			var body := Rect2(at + Vector2(-r * .62, -r * .1), Vector2(r * 1.24, r * .78))
			c.draw_rect(body, SHEET.lightened(.25))
			c.draw_rect(body, col, false, w)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * .85, -r * .05), at + Vector2(0, -r * .82), at + Vector2(r * .85, -r * .05)]), col)
			c.draw_rect(Rect2(at + Vector2(-r * .16, r * .22), Vector2(r * .32, r * .46)), col)
			c.draw_rect(Rect2(at + Vector2(r * .3, -r * .62), Vector2(r * .16, r * .34)), col)
		&"tent":
			var pts := PackedVector2Array([at + Vector2(0, -r * .85), at + Vector2(r * .9, r * .65), at + Vector2(-r * .9, r * .65)])
			c.draw_colored_polygon(pts, Color("6a3f8f"))
			for s in [-.45, .45]:
				c.draw_line(at + Vector2(0, -r * .85), at + Vector2(r * s, r * .65), Color("e8c66a"), w, true)
			pts.append(pts[0])
			c.draw_polyline(pts, col, w, true)
			Kit.text(c, "?", at + Vector2(1, r * .2), roundi(r * 1.15), Color("fff3c4"), 0, .05, 2, col)
		&"physio":
			c.draw_circle(at, r * .8, SHEET.lightened(.25), true, -1, true)
			c.draw_arc(at, r * .8, 0, TAU, 28, col, w, true)
			c.draw_rect(Rect2(at - Vector2(r * .17, r * .55), Vector2(r * .34, r * 1.1)), RED_INK)
			c.draw_rect(Rect2(at - Vector2(r * .55, r * .17), Vector2(r * 1.1, r * .34)), RED_INK)
		&"chest":
			var body := Rect2(at + Vector2(-r * .8, -r * .1), Vector2(r * 1.6, r * .75))
			c.draw_rect(body, Color("8a5526"))
			c.draw_rect(body, col, false, w)
			var lid := PackedVector2Array()
			for k in 13:
				var a := PI + k / 12.0 * PI
				lid.append(at + Vector2(cos(a) * r * .8, -r * .1 + sin(a) * r * .5))
			c.draw_colored_polygon(lid, Color("a86a32"))
			c.draw_polyline(lid, col, w, true)
			c.draw_line(at + Vector2(-r * .8, -r * .1), at + Vector2(r * .8, -r * .1), col, w, true)
			c.draw_rect(Rect2(at + Vector2(-r * .16, -r * .25), Vector2(r * .32, r * .36)), GOLD)
			c.draw_rect(Rect2(at + Vector2(-r * .16, -r * .25), Vector2(r * .32, r * .36)), col, false, w * .7)
		&"final":
			var shield := PackedVector2Array([at + Vector2(-r, -r * .9), at + Vector2(r, -r * .9), at + Vector2(r * .92, r * .2), at + Vector2(0, r * 1.1), at + Vector2(-r * .92, r * .2)])
			c.draw_colored_polygon(shield, Color("1f3550"))
			var rim := shield.duplicate()
			rim.append(shield[0])
			c.draw_polyline(rim, GOLD, w * 1.2, true)
			# an anchor: the harbour
			var a := Color("e9e1c8")
			c.draw_arc(at + Vector2(0, -r * .5), r * .16, 0, TAU, 16, a, w, true)
			c.draw_line(at + Vector2(0, -r * .34), at + Vector2(0, r * .62), a, w * 1.2, true)
			c.draw_line(at + Vector2(-r * .32, -r * .15), at + Vector2(r * .32, -r * .15), a, w, true)
			c.draw_arc(at + Vector2(0, r * .1), r * .52, PI * .15, PI * .85, 14, a, w * 1.2, true)

## A small weather sign next to a match node.
static func sky(c: CanvasItem, kind: StringName, at: Vector2, r: float, col: Color):
	if kind == &"":
		return
	c.draw_circle(at, r, SHEET.lightened(.3), true, -1, true)
	c.draw_arc(at, r, 0, TAU, 20, col, 1.4, true)
	var w := maxf(1.4, r * .16)
	match kind:
		&"rain":
			c.draw_circle(at + Vector2(-r * .25, -r * .15), r * .32, Color("6c7f96"), true, -1, true)
			c.draw_circle(at + Vector2(r * .2, -r * .2), r * .38, Color("6c7f96"), true, -1, true)
			for k in 3:
				var x := (k - 1) * r * .38
				c.draw_line(at + Vector2(x, r * .25), at + Vector2(x - r * .12, r * .6), Color("3d78c2"), w, true)
		&"wind":
			for k in 3:
				var y := (k - 1) * r * .35
				c.draw_arc(at + Vector2(r * .1, y - r * .12), r * .14, -PI * .9, PI * .5, 8, col, w, true)
				c.draw_line(at + Vector2(-r * .65, y), at + Vector2(r * .12, y), col, w, true)
		&"heat":
			c.draw_circle(at, r * .36, Color("ef9d22"), true, -1, true)
			for k in 8:
				var a := k * TAU / 8
				c.draw_line(at + Vector2(cos(a), sin(a)) * r * .5, at + Vector2(cos(a), sin(a)) * r * .78, Color("d9711a"), w, true)
		&"snow":
			for k in 3:
				var a := k * PI / 3
				c.draw_line(at - Vector2(cos(a), sin(a)) * r * .65, at + Vector2(cos(a), sin(a)) * r * .65, Color("4f8fc9"), w, true)

# --- the layers ---

func paint_table():
	var s := Kit.style(look)
	var dark: Color = s.deep
	table.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), s.panel, s.panel]))

func paint_sheet():
	var mp: Dictionary = run.map()
	var h := height()
	var top := maxf(0, scroll - 40)
	var bottom := minf(h, scroll + (BOTTOM - TOP) + 40)
	# The paper, with a ragged edge and old stains.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.seed, "paper"])
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var y := -40.0
	while y <= h + 40:
		left.append(Vector2(PAPER_X.x + rng.randf_range(-6, 6), y))
		right.append(Vector2(PAPER_X.y + rng.randf_range(-6, 6), y))
		y += 36
	right.reverse()
	var shape := left + right
	var drop := PackedVector2Array()
	for p in shape:
		drop.append(p + Vector2(7, 8))
	sheet.draw_colored_polygon(drop, Color(0, 0, 0, .35))
	sheet.draw_colored_polygon(shape, SHEET)
	for k in 70:
		var at := Vector2(rng.randf_range(PAPER_X.x + 20, PAPER_X.y - 20), rng.randf_range(0, h))
		var r := rng.randf_range(18, 95)
		if at.y + r < top or at.y - r > bottom:
			continue
		sheet.draw_circle(at, r, Color(STAIN, rng.randf_range(.05, .13)), true, -1, true)
	for side in [left, right]: # the edges are browner, as if burnt
		sheet.draw_polyline(side, Color(STAIN.darkened(.3), .5), 14, true)
		sheet.draw_polyline(side, Color(INK, .55), 2.5, true)
	# A compass rose in the corner, and the floor labels down the left.
	compass(Vector2(PAPER_X.x + 62, h - 44))
	var numbers := Map.match_rows(mp.plan)
	var rows: int = mp.plan.size()
	for r in rows:
		var ly := HEAD + (rows - 1 - r) * ROW_H
		if ly < top or ly > bottom:
			continue
		var label := ""
		match mp.plan[r]:
			&"match": label = "MATCH %d" % numbers[r]
			&"derby": label = "DERBY"
			&"final": label = "FINAL"
		if label != "":
			Kit.text(sheet, label, Vector2(PAPER_X.x + 20, ly), 12, Color(INK, .7), -1, .12)
			var w: StringName = run.weather(numbers[r])
			if w != &"" and mp.plan[r] != &"final":
				Kit.text(sheet, Weather.label(w).to_lower(), Vector2(PAPER_X.x + 20, ly + 16), 11, Color(INK, .5), -1, .12)
	paint_paths(mp, top, bottom)
	paint_nodes(mp, top, bottom)
	paint_boss()

func compass(at: Vector2):
	var col := Color(INK, .45)
	for k in 4:
		var a := k * PI / 2 - PI / 2
		var tip := at + Vector2(cos(a), sin(a)) * 34
		var side := Vector2(cos(a + PI / 2), sin(a + PI / 2)) * 7
		sheet.draw_colored_polygon(PackedVector2Array([at + side, tip, at - side]), col if k != 0 else Color(RED_INK, .6))
	sheet.draw_arc(at, 22, 0, TAU, 32, col, 1.5, true)
	Kit.text(sheet, "N", at + Vector2(0, -46), 13, col, 0, .1)

func walked() -> Dictionary:
	var out := {}
	var route: Array = run.route
	for k in range(1, route.size()):
		out[Vector2i(route[k - 1], route[k])] = true
	return out

func paint_paths(mp: Dictionary, top: float, bottom: float):
	var done := walked()
	var lit := {}
	var focus_id := shown()
	if focus_id >= 0:
		lit = Map.ahead(mp, focus_id)
	var from: int = run.at
	var pulse := .55 + .45 * sin(since * 5.0)
	for n in mp.nodes:
		var a := spot(n.id)
		for k in n.next:
			var b := spot(k)
			if maxf(a.y, b.y) < top - 20 or minf(a.y, b.y) > bottom + 20:
				continue
			var pts := curve(a, b, hash([run.seed, n.id, k]))
			if done.has(Vector2i(n.id, k)):
				sheet.draw_polyline(pts, INK, 4.5, true)
				continue
			var col := Color(INK, .5)
			var r := 2.1
			if not lit.is_empty():
				if lit.has(n.id) and lit.has(k):
					col = Color(INK, .95)
					r = 2.8
				else:
					col = Color(INK, .22)
			if n.id == from and going < 0:
				col = Color(INK, .45 + .5 * pulse)
				r = 2.6
			dots(sheet, pts, col, r, 10.5, 27)
	# Where the map starts: lines from the start to every first-floor node.
	var start := Vector2(MID_X, height() - FOOT * .45)
	for k in mp.rows[0]:
		var b := spot(k)
		var pts := curve(start, b, hash([run.seed, "start", k]))
		if not run.route.is_empty() and run.route[0] == k:
			sheet.draw_polyline(pts, INK, 4.5, true)
		elif run.at < 0:
			dots(sheet, pts, Color(INK, (.45 + .5 * pulse) if going < 0 else .4), 2.4, 10.5, 24)
		else:
			dots(sheet, pts, Color(INK, .22), 2.0, 10.5, 24)
	if start.y > top and start.y < bottom + 40:
		Kit.text(sheet, "START", start + Vector2(0, 26), 13, Color(INK, .75), 0, .12)

func paint_nodes(mp: Dictionary, top: float, bottom: float):
	var reach: Array = run.reachable() if going < 0 else []
	var visited := {}
	for id in run.route:
		visited[id] = true
	var focus_id := shown()
	var lit := Map.ahead(mp, focus_id) if focus_id >= 0 else {}
	for n in mp.nodes:
		if n.kind == &"final":
			continue
		var at := spot(n.id)
		if at.y < top - 40 or at.y > bottom + 40:
			continue
		var big: bool = n.kind == &"derby"
		var r := 27.0 if big else 19.0
		var can: bool = n.id in reach
		var faded: bool = not lit.is_empty() and not lit.has(n.id) and not visited.has(n.id)
		var col := Color(INK, .35 if faded else 1.0)
		if can:
			var p := .5 + .5 * sin(since * 5.0 + n.col)
			r *= 1.0 + .12 * p
			sheet.draw_circle(at, r + 9, Color(GOLD, .25 + .25 * p), true, -1, true)
		if n.burning:
			flame(sheet, at + Vector2(0, -6), r * 1.25, since)
		if big:
			sheet.draw_circle(at, r + 4, Kit.tint(look, "home"), true, -1, true)
			sheet.draw_arc(at, r + 4, PI * .5, PI * 1.5, 20, Kit.tint(look, "away"), 8, true)
			sheet.draw_arc(at, r + 8, 0, TAU, 36, col, 2, true)
		icon(sheet, n.kind, at, r, col)
		if n.id == focus_id and can:
			scribble(sheet, at, r + 12, INK, 2.6, n.id * 7 + int(since * 6) % 3)
		if visited.has(n.id):
			scribble(sheet, at, r + 9, INK, 3.0, n.id)
		if n.kind in [&"match", &"elite", &"derby"]:
			var w: StringName = run.weather(n.match)
			if w != &"":
				sky(sheet, w, at + Vector2(r + 6, r * .35), 9.5, col)
			if run.ambush and n.kind == &"match" and n.row > (run.node().row if run.at >= 0 else -1):
				Kit.text(sheet, "!", at + Vector2(-r - 6, -r), 22, RED_INK, 0, .1, 1, SHEET)
		if big:
			Kit.cut(sheet, "DERBY", at + Vector2(0, r + 24), 15, PAPER, 0, look, INK)
	# You: the captain's face over where you stand.
	var me := here()
	var face := Tint.picture(Looks.texture(look, Roster.find(run.squad[0]).art, "head"), 0)
	var bob := sin(since * 3.0) * 3
	if face:
		sheet.draw_circle(me + Vector2(0, -38 + bob), 22, Color(INK, .25), true, -1, true)
		sheet.draw_texture_rect(face, Rect2(me + Vector2(-30, -70 + bob), Vector2(60, 60)), false)

## The final at the top: the crest of the boss team, its name, from the very first look.
func paint_boss():
	var mp: Dictionary = run.map()
	var id: int = mp.rows[-1][0]
	var at := spot(id)
	var boss: Dictionary = Opponents.pick(run.seed, mp.nodes[id].match)
	var can: bool = id in run.reachable() and going < 0
	if can:
		var p := .5 + .5 * sin(since * 5.0)
		sheet.draw_circle(at, 52 + 6 * p, Color(GOLD, .25 + .25 * p), true, -1, true)
	icon(sheet, &"final", at, 40, INK)
	Kit.cut(sheet, String(boss.name).to_upper(), at + Vector2(0, -86), 26, GOLD, 0, look, INK)
	Kit.text(sheet, "THE FINAL · on their own quay", at + Vector2(0, -56), 14, INK, 0, .1)
	if run.at == id:
		scribble(sheet, at, 52, INK, 3.0, id)

func paint_ink():
	if going < 0:
		return
	var a := here()
	var b := spot(going)
	var pts := curve(a, b, hash([run.seed, run.at, going]) if run.at >= 0 else hash([run.seed, "start", going]))
	ink.draw_polyline(pts, INK, 5, true)
	ink.draw_circle(a, 6, INK, true, -1, true)
	var r := 27.0 if run.node(going).kind == &"derby" else 19.0
	if run.node(going).kind == &"final":
		r = 50
	scribble(ink, b, r + 9, INK, 3.4, going)

func paint_chrome():
	var s := Kit.style(look)
	var dark: Color = s.deep
	chrome.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, TOP - 4), Vector2(0, TOP - 4)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), dark.darkened(.2), dark.darkened(.2)]))
	chrome.draw_rect(Rect2(0, TOP - 4, 1280, 4), s.edge.darkened(.3))
	var fresh := maxf(0, 1 - since / .5) * .4
	Kit.cut(chrome, "THE SEASON MAP", Vector2(34, 52), 40, PAPER, -1, look, ink_col(), fresh)
	var rows: int = run.map().plan.size()
	var floor_no: int = run.node().row + 1 if run.at >= 0 else 0
	Kit.text(chrome, "FLOOR %d OF %d" % [floor_no, rows] if floor_no > 0 else "THE SEASON STARTS", Vector2(1246, 30), 18, GOLD, 1, s.slant, 2)
	# Lives, in hearts, right under it. A lost one shakes when the map opens.
	var lives: int = run.lives()
	var x: float = 1246.0 - run.lives_max() * 32 + 16
	Kit.text(chrome, "LIVES", Vector2(x - 26, 64), 15, PAPER, 1, s.slant, 2)
	for k in run.lives_max():
		var alive: bool = k < lives
		var wob := Vector2(sin(since * 40) * 4 * shake, 0) if k == lives and shake > 0 else Vector2.ZERO
		Kit.heart(chrome, Vector2(x + k * 32, 64) + wob, 26, Kit.tint(look, "away") if alive else Color(s.deep, .9), ink_col() if alive else s.edge)
	if run.heat > 0:
		Kit.text(chrome, "HEAT %d" % run.heat, Vector2(x - 110, 64), 15, Color("ff9a2e"), 1, s.slant, 2)
	paint_note(s, paint_legend(s))
	paint_footer(s)

const SIDE := Rect2(994, 110, 234, 0) # the column right of the sheet: legend, then the note

## Which nodes mean what, in a small panel. Gives back where it ends.
func paint_legend(s: Dictionary) -> float:
	var items := [&"match", &"elite", &"village", &"tent", &"physio", &"chest", &"derby", &"final"]
	var burning: bool = run.map().nodes.any(func(n): return n.burning)
	var r := Rect2(SIDE.position, Vector2(SIDE.size.x, 50 + (items.size() + (1 if burning else 0)) * 27))
	Kit.plate(chrome, r, s.panel, look, 3, s.edge)
	Kit.cut(chrome, "LEGEND", Vector2(r.position.x + 22, r.position.y + 26), 18, PAPER, -1, look, ink_col())
	var y := r.position.y + 58
	for kind in items:
		var at := Vector2(r.position.x + 34, y)
		chrome.draw_circle(at, 12.5, SHEET, true, -1, true)
		if kind == &"derby":
			chrome.draw_circle(at, 11, Kit.tint(look, "home"), true, -1, true)
			chrome.draw_arc(at, 11, PI * .5, PI * 1.5, 12, Kit.tint(look, "away"), 4, true)
		icon(chrome, kind, at, 9.5 if kind != &"final" else 9.0, INK)
		Kit.text(chrome, NAMES[kind], Vector2(r.position.x + 58, y), 15, PAPER, -1, .1)
		y += 27
	if burning:
		var at := Vector2(r.position.x + 34, y)
		chrome.draw_circle(at, 12.5, SHEET, true, -1, true)
		flame(chrome, at + Vector2(0, -2), 11, since)
		icon(chrome, &"elite", at, 8.5, INK)
		Kit.text(chrome, "Burning: worth more", Vector2(r.position.x + 58, y), 15, Color("ffb35c"), -1, .1)
	return r.end.y

## Words wrapped to a width. Gives back the lines.
static func wrapped(words: String, width: float, size: int) -> Array:
	var out := []
	var line := ""
	for word in words.split(" "):
		var next := word if line == "" else line + " " + word
		if Kit.measure(next, size) > width and line != "":
			out.append(line)
			line = word
		else:
			line = next
	if line != "":
		out.append(line)
	return out

## A note on the node under the mouse or picked: what is there, and who. In the side column,
## so it never covers the map.
func paint_note(s: Dictionary, top: float):
	var id := shown()
	if id < 0 or going >= 0:
		return
	var n: Dictionary = run.node(id)
	var lines := []
	var title: String = NAMES[n.kind].to_upper()
	var tint := GOLD
	match n.kind:
		&"match", &"elite", &"derby", &"final":
			var foe: Dictionary = run.foe_at(id) if n.kind != &"final" else Opponents.pick(run.seed, n.match)
			if n.kind == &"match":
				title = "MATCH %d" % n.match
			elif n.kind == &"elite":
				title = ("BURNING TOUGH MATCH %d" if n.burning else "TOUGH MATCH %d") % n.match
				tint = Color("ffb35c") if n.burning else Color("ffb3ad")
			lines.append([foe.name, PAPER, 16])
			lines.append([Philosophies.find(foe.style).name, s.glow, 14])
			var w: StringName = run.weather(n.match)
			lines.append([("%s. %s" % [Weather.label(w), Weather.find(w).pitch]) if w != &"" else "Clear skies.", PAPER, 14])
			if n.kind == &"elite":
				lines.append(["Sharper still. Win: a rare relic and an Epic+ upgrade." if n.burning else "A hard team. Win: a rare relic.", tint, 14])
			elif n.kind == &"match" and run.elites.has(n.match):
				lines.append(["Ambushed: a hard team waits. Win: a rare relic.", Color("ffb3ad"), 14])
			elif n.kind == &"final":
				lines.append(["Their own pitch, and it changes twice.", PAPER, 14])
		&"village": lines.append(["Training, the coach, the lab or the market. Take one thing.", PAPER, 14])
		&"tent": lines.append(["Anything can happen: a gift, a trap, an ambush.", PAPER, 14])
		&"physio": lines.append(["Get a life back, or treat an injury.", PAPER, 14])
		&"chest": lines.append(["Free: pick one of three relics.", PAPER, 14])
	if not id in run.reachable():
		var gone: bool = run.at >= 0 and not Map.ahead(run.map(), run.at).has(id)
		lines.append(["You can't get there from here." if gone else "Further ahead.", s.edge, 13])
	var inner: float = SIDE.size.x - 34
	var rows := []
	for line in wrapped(title, inner, 16):
		rows.append([line, tint, 16, s.slant])
	for l in lines:
		for part in wrapped(l[0], inner, l[2]):
			rows.append([part, l[1], l[2], .1])
	var h := 26.0
	for row in rows:
		h += row[2] + 7
	var box := Rect2(SIDE.position.x, top + 12, SIDE.size.x, h)
	Kit.plate(chrome, box, s.deep, look, 3, s.edge)
	var y := box.position.y + 13
	for row in rows:
		y += row[2] * .5 + 3
		Kit.text(chrome, row[0], Vector2(box.position.x + 18, y), row[2], row[1], -1, row[3], 2 if row[2] == 16 else 0)
		y += row[2] * .5 + 4

func paint_footer(s: Dictionary):
	chrome.draw_rect(Rect2(0, BOTTOM, 1340, 60), s.deep)
	chrome.draw_rect(Rect2(0, BOTTOM, 1340, 3), s.edge)
	var at_x := 30.0
	for item in [[Keys.pair("move_left", "move_right", pad), "Choose"], [Keys.pair("move_up", "move_down", pad), "Look ahead"]]:
		at_x += Kit.hint(chrome, Vector2(at_x, 691), item[0], item[1], look) + 24
	var id := picked()
	if id < 0:
		return
	var label := "Go: %s" % NAMES[run.node(id).kind]
	var key := "A" if pad else "Enter"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(label, 17) + 40
	Kit.plate(chrome, Rect2(1250 - w, GO.position.y + 2, w, 40), Kit.tint(look, "home").darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(chrome, Vector2(1250 - w + 18, 691), key, label, look)
