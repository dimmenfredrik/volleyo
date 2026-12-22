extends Node2D
## The season map of a solo run (run/map.gd), between every two stops, like the map in Slay
## the Spire. An old sheet of paper for the act you are in: its boss at the top, big, from the
## first look, and paper, colours and drawings from the ground it is played on (THEMES).
## The next act is not shown until you get there.
## Tricks borrowed from Slay the Spire:
## - dotted ink paths drawn by hand; the ones you can take next pulse; where you went is inked solid
## - hover or focus a node and every route on from it darkens, the rest fades
## - masks (map_mask.gdshader): an ink wash hides the floors far ahead and lifts as you get
##   near; the map opens with a round ink wipe, and every new step is inked with one too
## - it opens at the top on the first visit of an act, so you see the boss, then glides down to you
## Left and right pick a node you can reach, up and down look ahead, Enter goes. Mouse too.
signal chosen(id: int)

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Roster = preload("res://characters/roster.gd")
const Tint = preload("res://run/tint.gd")
const Weather = preload("res://run/weather.gd")
const Venues = preload("res://run/venues.gd")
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
const HEAD := 318.0 # the top floor: room above it for the boss and the name
const RAISED := 52.0 # px the boss stands above its floor
const FOOT := 110.0
const MID_X := 580.0
const COL_W := 110.0
const PAPER_X := Vector2(128, 978) # left and right edge of the sheet
const GO := Rect2(1010, 668, 250, 44)
const OPEN_TIME := .95
const STEP_TIME := .6
const Atlas := preload("res://stadium/worlds_atlas.gd")
const THINGS := preload("res://stadium/worlds.png")
const BOSS_R := 78.0 # the round picture of an act's boss
## An act's sheet: the paper, its burnt edge, two big drawings beside the boss and small ones
## between the paths (names in stadium/worlds_atlas.gd).
const THEMES := {
	&"dunes": {"sheet": Color("f2d798"), "edge": Color("a3602a"), "big": ["pyramid", "camel"], "small": ["cactus0", "cactus1", "bones", "pot", "dry"]},
	&"bog": {"sheet": Color("cfd39c"), "edge": Color("4d5a2c"), "big": ["hut", "shroom1"], "small": ["shroom0", "shroom2", "frog", "reed"]},
	&"lava": {"sheet": Color("e0b797"), "edge": Color("6b1f1a"), "big": ["volcano", "spire0"], "small": ["spire1", "spire0", "coal", "coal"]},
	&"ice": {"sheet": Color("dbe6e6"), "edge": Color("4b7391"), "big": ["berg0", "igloo"], "small": ["penguin", "snowman", "snowpine", "berg1"]},
	&"city": {"sheet": Color("dccfbd"), "edge": Color("4a4358"), "big": ["tower0", "tower2"], "small": ["pigeon", "vent", "bin", "tower3"]},
	&"moon": {"sheet": Color("cfcbe0"), "edge": Color("3b3568"), "big": ["earth", "lander"], "small": ["spacesheep", "dome", "pebble", "lander"]},
}
const NAMES := {&"match": "Match", &"elite": "Tough match", &"village": "Village", &"tent": "Mystery tent",
	&"physio": "Physio", &"chest": "Treasure chest", &"boss": "The boss", &"final": "The final"}

var look := Looks.CHOSEN
var pad := false
var run
var sfx # sound.gd, to play the map's cues
var table := Node2D.new() # the dark table under the sheet
var sheet := Node2D.new() # holds the paper, the marks and the ink: scrolls with the map
var paper := Node2D.new() # the parchment (map/paper.gdshader): fog and the opening wipe too
var marks := Node2D.new() # paths, nodes, labels and the final: fog and the opening wipe
var ink := Node2D.new() # the step being inked right now: a wipe of its own
var motes := Node2D.new() # dust and a gull's feather drifting over the sheet: never fogged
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
var things := [] # [drawing, where, size] of the small drawings on this act's sheet
static var textures := {}

func _ready():
	add_child(table)
	add_child(sheet)
	sheet.add_child(paper)
	sheet.add_child(marks)
	sheet.add_child(ink)
	add_child(motes)
	add_child(chrome)
	# The node icons are big SVGs drawn small: mipmaps keep them crisp.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	table.draw.connect(paint_table)
	paper.draw.connect(paint_paper)
	marks.draw.connect(paint_marks)
	ink.draw.connect(paint_ink)
	motes.draw.connect(paint_motes)
	chrome.draw.connect(paint_chrome)
	var mask := load("res://map_mask.gdshader")
	for layer in [marks, ink]:
		var mat := ShaderMaterial.new()
		mat.shader = mask
		layer.material = mat
	var pm := ShaderMaterial.new()
	pm.shader = load("res://map/paper.gdshader")
	paper.material = pm
	for layer in [paper, marks]:
		layer.material.set_shader_parameter("fog", true)
	ink.material.set_shader_parameter("edge", 26.0)
	pm.set_shader_parameter("edges", PAPER_X)
	pm.set_shader_parameter("view", Vector2(TOP, BOTTOM))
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
	# The first time in an act, start at the top: the boss, then glide down to you.
	scroll = 0.0 if at_start() else clampf(scroll_to - ROW_H, 0, max_scroll())
	if ids.size() > 1:
		focus = clampi(ids.size() / 2, 0, ids.size() - 1)
	shake = 1.0 if lives_seen > run.lives() and lives_seen > 0 else 0.0
	lives_seen = run.lives()
	visible = true
	if sfx:
		sfx.play("map_open")
	stain()
	scatter()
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

## The floors of the act on the sheet: the one the next step is in. [first, how many]
func floors() -> Vector2i:
	var ids: Array = run.reachable() if going < 0 else [going]
	var row: int = run.node(ids[0]).row if not ids.is_empty() else run.node().row
	var all: int = run.map().plan.size()
	var per: int = all * run.ACT / run.LENGTH
	return Vector2i(row / per * per, per)

func act() -> int:
	return floors().x / floors().y

func ground() -> StringName:
	return Venues.act_ground(run.seed, act())

func theme() -> Dictionary:
	return THEMES[ground()]

func on_sheet(id: int) -> bool:
	var f := floors()
	return run.node(id).row >= f.x and run.node(id).row < f.x + f.y

## Nothing walked in this act yet: you stand below its first floor.
func at_start() -> bool:
	return run.at < 0 or not on_sheet(run.at)

## The boss at the top of the sheet.
func top_node() -> int:
	return run.map().rows[floors().x + floors().y - 1][0]

func height() -> float:
	return HEAD + (floors().y - 1) * ROW_H + FOOT

func max_scroll() -> float:
	return maxf(0, height() - (BOTTOM - TOP))

## Where node id sits on the sheet (map coordinates, y down from the top of the paper).
func spot(id: int) -> Vector2:
	var n: Dictionary = run.node(id)
	var f := floors()
	var at := Vector2(MID_X + (n.col - Map.COLS / 2) * COL_W, HEAD + (f.x + f.y - 1 - n.row) * ROW_H)
	if n.kind in [&"boss", &"final"]:
		return at - Vector2(0, RAISED)
	return at + n.get("nudge", Vector2.ZERO)

## Where you stand: your node, or the start under the first floor.
func here() -> Vector2:
	return spot(run.at) if not at_start() else Vector2(MID_X, height() - FOOT * .45)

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
		if not on_sheet(n.id):
			continue
		var r: float = {&"boss": BOSS_R, &"final": 52.0}.get(n.kind, NODE_R)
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
	scroll = lerpf(scroll, scroll_to, 1 - exp(-(2.4 if at_start() else 5.0) * dt))
	if going >= 0:
		step_t += dt / STEP_TIME
		if step_t >= 1.35: # a beat to see the ink dry
			settle()
			return
	place()

## Moves the sheet to the scroll and feeds the masks where everything is now.
func place():
	sheet.position.y = TOP - scroll
	var from := to_screen(here())
	# Clear up to three floors past the ones you can reach; washed out from five on.
	var rows: int = floors().y
	var row: int = run.node().row - floors().x if not at_start() else -1
	var clear_row := mini(row + 4, rows - 1)
	var y_clear := HEAD + (rows - 1 - clear_row) * ROW_H - ROW_H * .3
	for layer in [paper, marks]:
		var mat: ShaderMaterial = layer.material
		mat.set_shader_parameter("reveal", ease(opening, .6) if opening < 1 else 1.0)
		mat.set_shader_parameter("centre", from)
		mat.set_shader_parameter("reach", 1500.0)
		mat.set_shader_parameter("clock", since)
		mat.set_shader_parameter("fog_clear", TOP - scroll + y_clear)
		mat.set_shader_parameter("fog_full", TOP - scroll + y_clear - ROW_H * 1.7)
		mat.set_shader_parameter("fog_lift", TOP - scroll + HEAD - RAISED + 28)
	var im: ShaderMaterial = ink.material
	if going >= 0:
		var to := to_screen(spot(going))
		im.set_shader_parameter("centre", from)
		im.set_shader_parameter("reach", from.distance_to(to) + 40)
		im.set_shader_parameter("reveal", clampf(step_t, 0, 1))
	table.queue_redraw()
	paper.queue_redraw()
	marks.queue_redraw()
	ink.queue_redraw()
	motes.queue_redraw()
	chrome.queue_redraw()

## Coffee rings and ink blots on this run's sheet, for the paper shader.
func stain():
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.seed, "stains"])
	var h := height()
	var out := []
	for k in 7:
		var blot := k >= 4
		var r := rng.randf_range(7, 15) if blot else rng.randf_range(34, 70)
		# somewhere clear of every node, so they never hide one
		var x := 0.0
		var y := 0.0
		for tries in 40:
			x = rng.randf_range(PAPER_X.x + 40, PAPER_X.y - 40)
			y = rng.randf_range(HEAD * .3, h - 30)
			if run.map().nodes.all(func(n): return not on_sheet(n.id) or spot(n.id).distance_to(Vector2(x, y)) > r + 52):
				break
		out.append(Vector4(x, y, -r if blot else r, rng.randf_range(.6, 1.0)))
	paper.material.set_shader_parameter("stains", out)
	paper.material.set_shader_parameter("burnt", theme().edge)
	for layer in [paper, marks]: # the fog, in the colours of the sheet
		layer.material.set_shader_parameter("wash", theme().sheet.lerp(theme().edge, .6))
		layer.material.set_shader_parameter("wash_light", theme().sheet.darkened(.14))

## Finds room for the small drawings: clear of every node, path and label on the sheet.
func scatter():
	things = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.seed, "things", act()])
	var busy := PackedVector2Array([Vector2(PAPER_X.x + 66, height() - 50), Vector2(MID_X, height() - FOOT * .45)])
	for n in run.map().nodes:
		if not on_sheet(n.id):
			continue
		busy.append(spot(n.id))
		if n.row == floors().x:
			for t in 7:
				busy.append(spot(n.id).lerp(Vector2(MID_X, height() - FOOT * .45), t / 7.0))
		for k in n.next:
			if on_sheet(k):
				for t in 7:
					busy.append(spot(n.id).lerp(spot(k), t / 7.0))
	var names: Array = theme().small
	for tries in 900:
		if things.size() >= 14:
			break
		var size := rng.randf_range(58, 100) * (1.0 - tries / 2200.0)
		var at := Vector2(rng.randf_range(PAPER_X.x + 48, PAPER_X.y - 48), rng.randf_range(HEAD + 20, height() - 60))
		var beside := at.x < PAPER_X.x + 150 and fposmod(at.y - HEAD + size * .5, ROW_H) < size + 46 # a floor's label
		if beside or Array(busy).any(func(p): return p.distance_to(at) < size * .5 + 30) \
				or things.any(func(o): return o[1].distance_to(at) < (o[2] + size) * .5 + 40):
			continue
		things.append([names[things.size() % names.size()], at, size])

## A drawing from the ground itself, `size` px at its longest, faded a little into the paper.
func thing(id: String, at: Vector2, size: float, alpha := .8):
	var from: Rect2 = Atlas.RECT[id]
	var wh := from.size * size / maxf(from.size.x, from.size.y)
	marks.draw_set_transform(at + Vector2(2, wh.y * .46), 0, Vector2(1, .22))
	marks.draw_circle(Vector2.ZERO, wh.x * .46, Color(INK, .16), true, -1, true)
	marks.draw_set_transform_matrix(Transform2D.IDENTITY)
	marks.draw_texture_rect_region(THINGS, Rect2(at - wh * .5, wh), from, Color(theme().sheet.lightened(.25), alpha))

## The drawing for a kind of node: res://map/icons/<id>.svg.
static func texture(id: StringName) -> Texture2D:
	if not textures.has(id):
		var path := "res://map/icons/%s.svg" % id
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path)
		elif FileAccess.file_exists(path): # drawn but not imported yet
			var img := Image.new()
			if img.load_svg_from_string(FileAccess.get_file_as_string(path), .5) == OK:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
		textures[id] = tex
	return textures[id]

## The icon of a node of this kind, `size` px across, centred on at. Gives back false when
## there is no drawing, so the caller can fall back to the ink one.
static func picture(c: CanvasItem, id: StringName, at: Vector2, size: float, tint := Color.WHITE, turn := 0.0) -> bool:
	var tex := texture(id)
	if tex == null:
		return false
	var k := size / maxf(tex.get_width(), tex.get_height())
	var wh := Vector2(tex.get_width(), tex.get_height()) * k
	if turn != 0.0:
		c.draw_set_transform(at, turn)
		c.draw_texture_rect(tex, Rect2(-wh * .5, wh), false, tint)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		c.draw_texture_rect(tex, Rect2(at - wh * .5, wh), false, tint)
	return true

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

## The point at length s along a line; acc holds the length up to each point.
static func along(pts: PackedVector2Array, acc: PackedFloat32Array, s: float) -> Vector2:
	var k := 1
	while k < pts.size() - 1 and acc[k] < s:
		k += 1
	return pts[k - 1].lerp(pts[k], clampf((s - acc[k - 1]) / maxf(acc[k] - acc[k - 1], .001), 0, 1))

static func lengths(pts: PackedVector2Array) -> PackedFloat32Array:
	var acc := PackedFloat32Array([0.0])
	for k in range(1, pts.size()):
		acc.append(acc[-1] + pts[k].distance_to(pts[k - 1]))
	return acc

## Quill dashes along a line: each pressed down at its start and lifted at its end, their
## length and weight varying like a hand's. Leaves room round both ends.
static func dashes(c: CanvasItem, pts: PackedVector2Array, col: Color, w: float, keep0: float, keep1: float, key: int):
	var acc := lengths(pts)
	var total: float = acc[-1]
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	var s := keep0 + rng.randf_range(0, 4)
	while s < total - keep1 - 2:
		var e := minf(s + rng.randf_range(6.5, 11.5), total - keep1)
		var ww := w * rng.randf_range(.7, 1.3)
		var p0 := along(pts, acc, s)
		var p1 := along(pts, acc, e)
		var mid := p0.lerp(p1, .45)
		c.draw_circle(p0, ww * .62, col, true, -1, true)
		c.draw_line(p0, mid, col, ww, true)
		c.draw_line(mid, p1, col, ww * .55, true)
		s = e + rng.randf_range(5.5, 9.0)

## A solid ink line whose weight swells and thins along the way, like a quill.
static func stroke(c: CanvasItem, pts: PackedVector2Array, col: Color, w: float, key: int, keep0 := 0.0, keep1 := 0.0):
	var acc := lengths(pts)
	var total: float = acc[-1]
	var n := maxi(8, int((total - keep0 - keep1) / 7))
	var prev := along(pts, acc, keep0)
	for k in range(1, n + 1):
		var t := float(k) / n
		var p := along(pts, acc, lerpf(keep0, total - keep1, t))
		var ww := w * (.8 + .3 * sin(t * 7.0 + key % 13) + .15 * sin(t * 23.0 + key % 7)) * minf(1, (1 - t) * 6 + .35)
		c.draw_line(prev, p, col, ww, true)
		c.draw_circle(p, ww * .5, col, true, -1, true)
		prev = p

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
		&"match", &"elite", &"boss":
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

const NODE_R := 27.0 # the paper disc under a node
const NODE_PX := 50.0 # its icon
const FINAL_PX := 112.0

## The paper: its drop shadow and the sheet itself (the shader does the rest).
func paint_paper():
	var h := height()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.seed, "paper"])
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var y := -40.0
	while y <= h + 40:
		left.append(Vector2(PAPER_X.x + rng.randf_range(-6, 6), y))
		right.append(Vector2(PAPER_X.y + rng.randf_range(-6, 6), y))
		y += 24
	right.reverse()
	var shape := left + right
	for k in 3: # a soft shadow, from wide and faint to close and dark
		var drop := PackedVector2Array()
		for p in shape:
			drop.append(p + Vector2(4 + k * 3, 6 + k * 3) + Vector2(signf(p.x - MID_X) * (6 - k * 2), 0))
		paper.draw_colored_polygon(drop, Color(0, 0, 0, .14))
	paper.draw_colored_polygon(shape, theme().sheet)
	for side in [left, right]:
		paper.draw_polyline(side, Color(INK, .7), 2.2, true)

func paint_marks():
	var mp: Dictionary = run.map()
	var h := height()
	var top := maxf(0, scroll - 40)
	var bottom := minf(h, scroll + (BOTTOM - TOP) + 40)
	# A compass rose in the corner, and the floor labels down the left.
	compass(Vector2(PAPER_X.x + 66, h - 50))
	for t in things:
		thing(t[0], t[1], t[2])
	var numbers := Map.match_rows(mp.plan)
	var f := floors()
	for r in range(f.x, f.x + f.y):
		var ly := HEAD + (f.x + f.y - 1 - r) * ROW_H
		if ly < top or ly > bottom:
			continue
		var label := ""
		match mp.plan[r]:
			&"match": label = "MATCH %d" % numbers[r]
		if label != "":
			Kit.text(marks, label, Vector2(PAPER_X.x + 14, ly), 12, Color(INK, .72), -1, .12)
			var w: StringName = run.weather(numbers[r])
			if w != &"":
				Kit.text(marks, Weather.label(w).to_lower(), Vector2(PAPER_X.x + 14, ly + 16), 11, Color(INK, .52), -1, .12)
	paint_paths(mp, top, bottom)
	paint_nodes(mp, top, bottom)
	paint_boss()

func compass(at: Vector2):
	var col := Color(INK, .5)
	marks.draw_arc(at, 25, 0, TAU, 40, col, 1.6, true)
	marks.draw_arc(at, 20, 0, TAU, 40, Color(INK, .3), 1.0, true)
	for k in 8:
		var a := k * PI / 4 - PI / 2
		var long := 38.0 if k % 2 == 0 else 20.0
		var tip := at + Vector2(cos(a), sin(a)) * long
		var side := Vector2(cos(a + PI / 2), sin(a + PI / 2)) * (6.5 if k % 2 == 0 else 4.0)
		var fill := Color(RED_INK, .75) if k == 0 else (col if k % 2 == 0 else Color(INK, .3))
		marks.draw_colored_polygon(PackedVector2Array([at + side, tip, at]), fill)
		marks.draw_colored_polygon(PackedVector2Array([at, tip, at - side]), Color(fill, fill.a * .55))
	marks.draw_circle(at, 3.5, Color(INK, .7), true, -1, true)
	Kit.text(marks, "N", at + Vector2(0, -50), 14, Color(INK, .65), 0, .1)

func walked() -> Dictionary:
	var out := {}
	var route: Array = run.route
	for k in range(1, route.size()):
		out[Vector2i(route[k - 1], route[k])] = true
	return out

## How much room a path leaves round a node.
func keep(id: int) -> float:
	match run.node(id).kind:
		&"final": return 58.0
		&"boss": return BOSS_R + 8
	return NODE_R + 5

func paint_paths(mp: Dictionary, top: float, bottom: float):
	var done := walked()
	var lit := {}
	var focus_id := shown()
	if focus_id >= 0:
		lit = Map.ahead(mp, focus_id)
	var from: int = run.at
	var pulse := .55 + .45 * sin(since * 5.0)
	for n in mp.nodes:
		if not on_sheet(n.id):
			continue
		var a := spot(n.id)
		for k in n.next:
			if not on_sheet(k):
				continue
			var b := spot(k)
			if maxf(a.y, b.y) < top - 20 or minf(a.y, b.y) > bottom + 20:
				continue
			var key := hash([run.seed, n.id, k])
			var pts := curve(a, b, key)
			if done.has(Vector2i(n.id, k)):
				stroke(marks, pts, INK, 4.6, key, keep(n.id) - 4, keep(k) - 4)
				continue
			var col := Color(INK, .55)
			var w := 3.4
			if not lit.is_empty():
				if lit.has(n.id) and lit.has(k):
					col = Color(INK, .95)
					w = 4.2
				else:
					col = Color(INK, .3)
			if n.id == from and going < 0:
				col = Color(INK, .5 + .45 * pulse)
				w = 4.2
			dashes(marks, pts, col, w, keep(n.id), keep(k), key)
	# Where the map starts: lines from the start to every first-floor node.
	var start := Vector2(MID_X, height() - FOOT * .45)
	for k in mp.rows[floors().x]:
		var b := spot(k)
		var key := hash([run.seed, "start", k])
		var pts := curve(start, b, key)
		if k in run.route:
			stroke(marks, pts, INK, 4.6, key, 8, keep(k) - 4)
		elif at_start():
			dashes(marks, pts, Color(INK, (.5 + .45 * pulse) if going < 0 else .45), 4.0, 12, keep(k), key)
		else:
			dashes(marks, pts, Color(INK, .3), 3.2, 12, keep(k), key)
	if start.y > top and start.y < bottom + 40:
		marks.draw_circle(start, 6, INK, true, -1, true)
		Kit.text(marks, "START", start + Vector2(0, 24), 13, Color(INK, .8), 0, .12)

## The paper disc a node stands on, with its shadow on the sheet. lift raises the disc off it.
func plate(at: Vector2, r: float, alpha: float, lift: float):
	marks.draw_set_transform(at + Vector2(3, r * .72), 0, Vector2(1, .34))
	marks.draw_circle(Vector2.ZERO, r * (1.0 - lift * .012), Color(INK, .26 * alpha), true, -1, true)
	marks.draw_circle(Vector2.ZERO, r * .7, Color(INK, .14 * alpha), true, -1, true)
	marks.draw_set_transform_matrix(Transform2D.IDENTITY)
	var c := at - Vector2(0, lift)
	marks.draw_circle(c, r, Color(SHEET.lightened(.42), .95 * alpha), true, -1, true)
	marks.draw_arc(c + Vector2(1, 1.5), r - 3, PI * -.1, PI * .75, 16, Color(STAIN, .45 * alpha), 3, true)
	marks.draw_arc(c, r, 0, TAU, 44, Color(INK, .65 * alpha), 2.2, true)

func node_icon(kind: StringName, burning: bool) -> StringName:
	if kind == &"elite" and burning:
		return &"burning"
	return kind

func paint_nodes(mp: Dictionary, top: float, bottom: float):
	var reach: Array = run.reachable() if going < 0 else []
	var visited := {}
	for id in run.route:
		visited[id] = true
	var focus_id := shown()
	var lit := Map.ahead(mp, focus_id) if focus_id >= 0 else {}
	var my_row: int = run.node().row if run.at >= 0 else -1
	for n in mp.nodes:
		if n.kind in [&"boss", &"final"] or not on_sheet(n.id): # the boss: see paint_boss
			continue
		var at := spot(n.id)
		if at.y < top - 50 or at.y > bottom + 50:
			continue
		var r := NODE_R
		var px := NODE_PX
		var can: bool = n.id in reach
		var been: bool = visited.has(n.id)
		var faded: bool = not lit.is_empty() and not lit.has(n.id) and not been
		var past: bool = not been and n.row <= my_row # a road not taken
		var alpha := 1.0
		if faded or past:
			alpha = .5
		elif not can and not been:
			alpha = .85
		var lift := 0.0
		if can:
			var p := .5 + .5 * sin(since * 4.0 + n.col * 1.3)
			lift = 3.0 + 4.0 * p
			# a soft gold glow, and a ring that rings out from it
			for k in 6:
				marks.draw_circle(at - Vector2(0, lift), r + 3 + k * 3.4, Color(GOLD, (.16 - k * .024) * (.6 + .4 * p)), true, -1, true)
			var ping := fmod(since * .9 + n.col * .17, 1.0)
			marks.draw_arc(at - Vector2(0, lift), r + 5 + ping * 16, 0, TAU, 48, Color(GOLD.darkened(.25), (1 - ping) * .7), 2.2, true)
		plate(at, r, alpha, lift)
		var c := at - Vector2(0, lift)
		var id := node_icon(n.kind, n.burning)
		var tint := Color(1, 1, 1, alpha)
		if been:
			tint = Color(.86, .8, .72, 1)
		var size := px
		if n.burning:
			size *= 1.12 + .035 * sin(since * 13.0 + n.id)
			embers(c, r, n.id)
		if not picture(marks, id, c - Vector2(0, 2 if not n.burning else 6), size, tint):
			icon(marks, n.kind, c, r * .7, Color(INK, alpha))
		if n.id == focus_id and can:
			scribble(marks, c, r + 11, INK, 2.8, n.id * 7 + int(since * 6) % 3)
		if been:
			scribble(marks, at, r + 6, Color(INK, .85), 2.6, n.id)
			picture(marks, &"tick", at + Vector2(r * .55, r * .3), 34, Color(1, 1, 1, .95), -.12)
		if n.kind in [&"match", &"elite"]:
			var w: StringName = run.weather(n.match)
			if w != &"":
				sky(marks, w, c + Vector2(r + 2, r * .5), 10.0, Color(INK, alpha))
			if run.ambush and n.kind == &"match" and n.row > my_row:
				Kit.text(marks, "!", c + Vector2(-r - 4, -r + 2), 24, RED_INK, 0, .1, 2, SHEET)
	# You: the captain's face over where you stand.
	var me := here()
	var face := Tint.picture(Looks.texture(look, Roster.find(run.squad[0]).art, "head"), 0)
	var bob := sin(since * 3.0) * 3
	if face:
		marks.draw_set_transform(me + Vector2(0, -16), 0, Vector2(1, .35))
		marks.draw_circle(Vector2.ZERO, 20 - bob, Color(INK, .22), true, -1, true)
		marks.draw_set_transform_matrix(Transform2D.IDENTITY)
		marks.draw_texture_rect(face, Rect2(me + Vector2(-32, -78 + bob), Vector2(64, 64)), false)

## Sparks rising off a burning node.
func embers(at: Vector2, r: float, key: int):
	for k in 7:
		var t := fmod(since * .55 + k / 7.0 + key * .13, 1.0)
		var x := sin(k * 2.7 + key) * r * .55 + sin(since * 2.3 + k) * 5 * t
		var p := at + Vector2(x, -r * .4 - t * 52)
		var col := Color("ffd25e").lerp(Color("e2491d"), t)
		marks.draw_circle(p, 2.6 * (1 - t) + .8, Color(col, (1 - t) * .95), true, -1, true)

## The face of a boss: whoever leads the team, in the other side's colours.
func boss_face(boss: Dictionary) -> Texture2D:
	return Tint.picture(Looks.texture(look, Roster.find(boss.leader).art, "head"), 1)

## The boss at the top: a big picture and the name, from the very first look. The final has the
## crest of the crew instead.
func paint_boss():
	var id := top_node()
	var at := spot(id)
	var n: Dictionary = run.node(id)
	var boss: Dictionary = Opponents.pick(run.seed, n.match)
	var last: bool = n.kind == &"final"
	var r := 50.0 if last else BOSS_R
	var big: Array = theme().big
	var aside := 325.0 if last else 262.0 # the crew has a long name
	thing(big[0], at + Vector2(-aside, -52), 195 if last else 230, .95)
	thing(big[1], at + Vector2(aside, -42), 180 if last else 190, .95)
	var can: bool = id in run.reachable() and going < 0
	var lift := 0.0
	if can:
		var p := .5 + .5 * sin(since * 4.0)
		lift = 3 + 4 * p
		for k in 7:
			marks.draw_circle(at - Vector2(0, lift), r - 4 + k * 5, Color(GOLD, (.16 - k * .02) * (.6 + .4 * p)), true, -1, true)
	marks.draw_set_transform(at + Vector2(3, r + 2), 0, Vector2(1, .3))
	marks.draw_circle(Vector2.ZERO, r, Color(INK, .24), true, -1, true)
	marks.draw_set_transform_matrix(Transform2D.IDENTITY)
	var c := at - Vector2(0, lift)
	if last:
		if not picture(marks, &"final", c + Vector2(0, 6), FINAL_PX):
			icon(marks, &"final", c, 40, INK)
	else:
		marks.draw_circle(c, r, theme().edge.lightened(.12), true, -1, true)
		marks.draw_circle(c, r - 9, theme().edge.lightened(.42), true, -1, true)
		marks.draw_arc(c, r, 0, TAU, 64, INK, 4.5, true)
		marks.draw_arc(c, r - 9, 0, TAU, 64, Color(INK, .6), 2, true)
		var face := boss_face(boss)
		if face:
			var px := r * 2.35
			marks.draw_texture_rect(face, Rect2(c - Vector2(px * .5, px * .56 + 2 * sin(since * 2.2)), Vector2(px, px)), false)
	Kit.cut(marks, String(boss.name).to_upper(), at + Vector2(0, -r - 72), 30, GOLD, 0, look, INK)
	var under: String = "THE FINAL · on their own quay" if last else "THE BOSS OF THIS ACT · led by %s" % Roster.find(boss.leader).display_name
	Kit.text(marks, under, at + Vector2(0, -r - 42), 14, INK, 0, .1)
	if n.id in run.route:
		scribble(marks, at, r + 9, INK, 3.0, id)

func paint_ink():
	if going < 0:
		return
	var a := here()
	var b := spot(going)
	var key: int = hash([run.seed, run.at, going]) if not at_start() else hash([run.seed, "start", going])
	var pts := curve(a, b, key)
	stroke(ink, pts, INK, 5.0, key, 0 if at_start() else keep(run.at) - 4, keep(going) - 4)
	var r := keep(going) - 5
	scribble(ink, b, r + 6, INK, 3.4, going)

## Dust in the lamplight and now and then a gull's feather, drifting over the sheet.
func paint_motes():
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var w := PAPER_X.y - PAPER_X.x
	var h := BOTTOM - TOP
	var fade := clampf(opening * 2 - 1, 0, 1)
	for k in 22:
		var base := Vector2(rng.randf_range(0, w), rng.randf_range(0, h))
		var speed := rng.randf_range(5, 13)
		var p := base + Vector2(sin(since * rng.randf_range(.2, .5) + k) * 22, -since * speed)
		p = Vector2(PAPER_X.x + fposmod(p.x, w), TOP + fposmod(p.y, h))
		var edge := minf(p.y - TOP, BOTTOM - p.y)
		var a := rng.randf_range(.18, .42) * clampf(edge / 40, 0, 1) * (.6 + .4 * sin(since * 1.7 + k * 3)) * fade
		motes.draw_circle(p, rng.randf_range(1.1, 2.4), Color(1, .97, .86, a), true, -1, true)
	# the feather: across the view once every 26 s, see-sawing down
	var t := fmod(since + 9.0, 26.0) / 26.0
	var pos := Vector2(lerpf(PAPER_X.y + 30, PAPER_X.x - 30, t), TOP + 40 + t * (h - 120) + sin(t * TAU * 3) * 26)
	var turn := sin(t * TAU * 3 + .6) * .7 - .4
	var feather := Kit.icon(&"gull")
	if feather:
		var a := clampf(minf(pos.x - PAPER_X.x, PAPER_X.y - pos.x) / 60, 0, 1) * .75 * fade
		motes.draw_set_transform(pos + Vector2(6, 12), turn, Vector2.ONE)
		motes.draw_texture_rect(feather, Rect2(-15, -15, 30, 30), false, Color(0, 0, 0, a * .25))
		motes.draw_set_transform(pos, turn, Vector2.ONE)
		motes.draw_texture_rect(feather, Rect2(-15, -15, 30, 30), false, Color(1, 1, 1, a))
		motes.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_chrome():
	var s := Kit.style(look)
	var dark: Color = s.deep
	chrome.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, TOP - 4), Vector2(0, TOP - 4)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), dark.darkened(.2), dark.darkened(.2)]))
	chrome.draw_rect(Rect2(0, TOP - 4, 1280, 4), s.edge.darkened(.3))
	var fresh := maxf(0, 1 - since / .5) * .4
	Kit.cut(chrome, "ACT %d: %s" % [act() + 1, Venues.label(ground()).to_upper()], Vector2(34, 52), 40, PAPER, -1, look, ink_col(), fresh)
	var rows: int = floors().y
	var floor_no: int = run.node().row - floors().x + 1 if not at_start() else 0
	Kit.text(chrome, "FLOOR %d OF %d" % [floor_no, rows] if floor_no > 0 else ("THE SEASON STARTS" if run.at < 0 else "A NEW ACT"), Vector2(1246, 30), 18, GOLD, 1, s.slant, 2)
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
	var items := [&"match", &"elite", &"village", &"tent", &"physio", &"chest" if act() < 2 else &"final"]
	if act() < 2:
		items.append(&"boss")
	var burning: bool = run.map().nodes.any(func(n): return n.burning and on_sheet(n.id))
	var r := Rect2(SIDE.position, Vector2(SIDE.size.x, 50 + (items.size() + (1 if burning else 0)) * 25))
	Kit.plate(chrome, r, s.panel, look, 3, s.edge)
	Kit.cut(chrome, "LEGEND", Vector2(r.position.x + 22, r.position.y + 26), 18, PAPER, -1, look, ink_col())
	var y := r.position.y + 58
	for kind in items:
		var at := Vector2(r.position.x + 34, y)
		chrome.draw_circle(at, 13, SHEET.lightened(.3), true, -1, true)
		chrome.draw_arc(at, 13, 0, TAU, 24, INK, 1.4, true)
		if kind == &"boss":
			var face := boss_face(Opponents.pick(run.seed, (act() + 1) * run.ACT))
			if face:
				chrome.draw_texture_rect(face, Rect2(at - Vector2(16, 17), Vector2(32, 32)), false)
		elif not picture(chrome, kind, at, 25 if kind != &"final" else 27):
			icon(chrome, kind, at, 9.5 if kind != &"final" else 9.0, INK)
		Kit.text(chrome, NAMES[kind], Vector2(r.position.x + 58, y), 15, PAPER, -1, .1)
		y += 25
	if burning:
		var at := Vector2(r.position.x + 34, y)
		chrome.draw_circle(at, 13, SHEET.lightened(.3), true, -1, true)
		chrome.draw_arc(at, 13, 0, TAU, 24, INK, 1.4, true)
		if not picture(chrome, &"burning", at + Vector2(0, -2), 28 + sin(since * 13.0)):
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
var note_end := 0.0 # where the note stops, for the test that it fits
func paint_note(s: Dictionary, top: float):
	var id := shown()
	if id < 0 or going >= 0:
		return
	var n: Dictionary = run.node(id)
	var lines := []
	var title: String = NAMES[n.kind].to_upper()
	var tint := GOLD
	match n.kind:
		&"match", &"elite", &"boss", &"final":
			var foe: Dictionary = run.foe_at(id) if n.kind != &"final" else Opponents.pick(run.seed, n.match)
			if n.kind == &"match":
				title = "MATCH %d" % n.match
			elif n.kind == &"elite":
				title = ("BURNING TOUGH MATCH %d" if n.burning else "TOUGH MATCH %d") % n.match
				tint = Color("ffb35c") if n.burning else Color("ffb3ad")
			lines.append([foe.name, PAPER, 16])
			if n.kind == &"boss":
				lines.append([foe.tricks[0], PAPER, 14])
				lines.append([foe.beat, GOLD, 14])
			else:
				lines.append([Philosophies.find(foe.style).name, s.glow, 14])
			var plan: Dictionary = Opponents.plan(foe)
			if not plan.is_empty() and run.mode != 0 and not foe.has("leader"): # a boss has a screen of its own
				lines.append(["%s: %s" % [plan.name, plan.line], PAPER, 14])
			if n.kind == &"match":
				lines.append([Venues.find(ground()).pitch, s.glow, 14])
			var w: StringName = run.weather(n.match)
			if n.kind == &"boss": # little room: the screen before the match has the rest
				lines.append([Weather.label(w) + "." if w != &"" else "Clear skies.", PAPER, 14])
			else:
				lines.append([("%s. %s" % [Weather.label(w), Weather.find(w).pitch]) if w != &"" else "Clear skies.", PAPER, 14])
			if n.kind == &"elite":
				lines.append(["Sharper still. Win: a rare relic and a Legendary upgrade." if n.burning else "A hard team. Win: a rare relic and an Epic upgrade.", tint, 14])
			elif n.kind == &"match" and run.elites.has(n.match):
				lines.append(["Ambushed: a hard team waits. Win: a rare relic.", Color("ffb3ad"), 14])
			elif n.kind == &"boss":
				lines.append(["Win: a relic, and a lost life back.", Color("ffb3ad"), 14])
			elif n.kind == &"final":
				lines.append(["Their own pitch, and it changes twice.", PAPER, 14])
				lines.append(["The strongest team of the season. Grow strong on the way: tough matches pay best.", Color("ffb3ad"), 14])
		&"village": lines.append(["Training, the coach, the lab or the market. Take one thing.", PAPER, 14])
		&"tent": lines.append(["Anything can happen: a gift, a trap, an ambush.", PAPER, 14])
		&"physio": lines.append(["Treat an injury, or a massage.", PAPER, 14])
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
	note_end = box.end.y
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
	var label: String = "Go: %s" % NAMES[run.node(id).kind]
	var key := "A" if pad else "Enter"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(label, 17) + 40
	Kit.plate(chrome, Rect2(1250 - w, GO.position.y + 2, w, 40), Kit.tint(look, "home").darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(chrome, Vector2(1250 - w + 18, 691), key, label, look)
