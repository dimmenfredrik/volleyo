extends Node2D
## Score, clock and menus. Also owns the drawing kit the selection screen shares.
const Looks = preload("res://looks/looks.gd")
const Keys = preload("res://controls.gd")

var plan := {} # what the other team is good at (PLANS in run/opponents.gd), told at the first kick-off
var away_name := "HEAT" # the other team on the scoreboard
var run_end := "" # in a run, after the final whistle: "next", "life", "lost" or "champions"
var lives := -1 # lives left in a solo run, -1 when there are none to show (see Run.lives)
var lives_max := 0
var target := 0 # first to this many goals, 0 for a timed match
var golden := false # level when time ran out: next goal wins
var count := 0.0 # time left of the 3-2-1 before kick-off
var venue := {} # the ground of this match (run/venues.gd), told at the first kick-off
var weather := "" # shown under the clock: "Rain", "Wind" ...
var found := &"" # a relic the match just unlocked, shown after the final whistle
var lesson := false # the lesson is on (lesson.gd): the pause says how to skip it
var run_line := "" # match number, shown after the final whistle
var news := "" # what an event relic just did, e.g. "VAR: NO GOAL!" (see run/relic_hooks.gd)
var relics: Array = [] # a run's relics, see run/relics.gd; [] in a quick match
var fired := &"" # the relic that just did something: its icon jumps (see run/relic_hooks.gd)
var fire_age := 0.0 # seconds since it did
var active := &"" # the relic you use with the relic button, &"" when none (run/relic_hooks.gd)
var charged := false # ...and it is still unused this match
var relic_key := "Q" # the relic button's label
var down := 0 # your players on the grass right now, for the Magic Sponge's label
var clock := 0.0 # for the glow of a ready active relic
var combo := -1 # Metronome (a trick): passes in a row right now; -1 when you do not have it
var combo_per := 0.0 # ...and the shot power each one adds
var combo_age := 9.0 # seconds since the chain last grew, so the counter jumps
var m
var state := "ready"
var seconds := 90.0
var half := 1
var pad := false
var muted := false
var scorer := 0
var look := 0

const PAPER := Color("fff7e2")
const GOLD := Color("ffce38")
const SHADOW := Color(0.02,0.03,0.08,0.55)
# One frame style per look: panel colours, slant of bars and type, and how crooked the scissors cut.
const STYLE := [
	{"panel":Color("1b2836"),"deep":Color("0c131c"),"edge":Color("4d6b82"),"glow":Color("8fd0ff"),"slant":.24,"cut":.10},
	{"panel":Color("33265e"),"deep":Color("170f33"),"edge":Color("7b63c4"),"glow":Color("d6f59a"),"slant":.07,"cut":.42},
	{"panel":Color("4a1a2c"),"deep":Color("220a15"),"edge":Color("b34a3c"),"glow":Color("ffc46b"),"slant":.16,"cut":.24}]
# Scissor-cut letters on a 10 by 10 grid, two digits a corner. First the body, then "+" for more body, else a hole.
const CUT := {
	"A":["0920507959473729","354245"],"B":["005062547669 09","22424323","26464727"],"C":["106063333666 69190702"],
	"D":["00407376 4909","2343554626"],"E":["006062222454562627676909"],"F":["006062323454563639 09"],
	"G":["1060623336464474791907 02"],"H":["00202353507079595626 2909"],"I":["00303909"],"J":["30606749190636"],
	"K":["0020234070547949262909"],"L":["003036666909"],"M":["09103054608099796558483529"],"N":["00205550707959242909"],
	"O":["2050727759290702","33434636"],"P":["005072745636 3909","32525434"],"Q":["20507276892907 02","33434636"],
	"R":["0050726579493626 2909","22424424"],"S":["106062323364685909073736 0501"],"T":["007073535929 2303"],
	"U":["003036464070775929 07"],"V":["003045507059 29"],"W":["002035415165709089595646 4919"],
	"X":["003043507054794936290924"],"Y":["0030435070555929 25"],"Z":["006063376769 09063202"],
	"0":["1050626859190802","33434636"],"1":["02204049191303"],"2":["011050626437676909063303"],
	"3":["00606354666859090737351513333202"],"4":["002024444060694946 06"],"5":["006062323364685909073736 05"],
	"6":["1050523233646859190702","35454737"],"7":["006063491933 03"],"8":["1050625466685919080614 02","22424323","26464727"],
	"9":["591917373605011050 6267","34242232"],"!":["00302616","+07373909"],"?":["01105062544546262433 3203","+27474929"],
	"'":["00201303"],"-":["04343606"],"/":["50702909"],":":["02222404","+06262808"],".":["07272909"],",":["07271909"]}
static var type: FontVariation
static var letters := {}
static var icons := {} # relic id -> Texture2D, or null when it has no drawing yet

const ROW_ICON := 34.0 # px, relic icons in the row under the scoreboard
const MARK_ICON := 18.0 # px, relic icons under a player
const POP := .45 # s an icon jumps when its relic fires or turns up

## How much bigger an icon is this long after its relic fired or turned up: 1 after POP.
static func pop(age: float) -> float:
	if age < 0 or age >= POP:
		return 1.0
	return 1.0 + .45 * sin(age / POP * PI) * (1.0 - age / POP)

## The drawing of a relic: res://relics/icons/<id>.svg, or null when there is none yet.
static func icon(id: StringName) -> Texture2D:
	if not icons.has(id):
		var path := "res://relics/icons/%s.svg" % id
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path)
		elif FileAccess.file_exists(path): # drawn but not imported yet
			var img := Image.new()
			if img.load_svg_from_string(FileAccess.get_file_as_string(path), 1.0) == OK:
				img.resize(96, roundi(96.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
				tex = ImageTexture.create_from_image(img)
		icons[id] = tex
	return icons[id]

## A relic icon centred on `at`, `size` px across. Without a drawing: a gold coin with its initials.
static func relic(c: CanvasItem, id: StringName, at: Vector2, size: float, l: int, glow := 0.0) -> void:
	var ink := tint(l, "ink")
	if glow > 0:
		c.draw_circle(at, size * (.62 + .12 * glow), Color(GOLD, .55 * glow), true, -1, true)
	var tex := icon(id)
	if tex:
		if size < 26: # small on the grass: a dark coin behind it, so it reads
			c.draw_circle(at, size * .56, Color(ink, .7), true, -1, true)
		var k := size / maxf(tex.get_width(), tex.get_height())
		var wh := Vector2(tex.get_width(), tex.get_height()) * k
		c.draw_texture_rect(tex, Rect2(at - wh * .5, wh), false)
		return
	var r := size * .5
	c.draw_circle(at + Vector2(0, r * .14), r, SHADOW, true, -1, true)
	c.draw_circle(at, r, ink, true, -1, true)
	c.draw_circle(at, r - maxf(1.5, size * .07), GOLD, true, -1, true)
	c.draw_circle(at - Vector2(r, r) * .22, r * .38, Color(1, 1, 1, .35), true, -1, true)
	var name: String = preload("res://run/relics.gd").find(id).get("name", String(id))
	var short := ""
	for word in name.split(" ", false):
		if short.length() < 2 and word[0] == word[0].to_upper():
			short += word[0]
	text(c, short, at + Vector2(size * .03, 0), maxi(7, roundi(size * .42)), ink, 0, .1)

static func style(l: int) -> Dictionary:
	return STYLE[l % STYLE.size()]

static func tint(l: int, key: String) -> Color:
	return Looks.LIST[l].colors[key]

static func face() -> FontVariation:
	if type == null:
		type = FontVariation.new()
		type.base_font = ThemeDB.fallback_font
		type.variation_embolden = .9
	return type

static func measure(s: String, size: int) -> float:
	return face().get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

## Bold slanted type. `at` is the middle of the line; align -1 starts there, 1 ends there.
static func text(c: CanvasItem, s: String, at: Vector2, size: int, col: Color, align := 0, slant := .17, rim := 0, ink := Color("0d1020")) -> void:
	var f := face()
	var pos := Vector2([0.0,-.5,-1.0][align+1] * measure(s,size),(f.get_ascent(size)-f.get_descent(size))*.5)
	c.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-slant,1),at.round()))
	if rim > 0:
		c.draw_string_outline(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,rim*2,ink)
	c.draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func letter(ch: String, n: int, wild: float) -> Dictionary:
	var key := "%s%d/%.2f" % [ch,n % 7,wild]
	if not letters.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var one := {"solid":[],"ink":[],"hole":[],"wide":0.0,"turn":rng.randf_range(-.16,.16)*wild,"lift":rng.randf_range(-1.0,1.0)*wild,"size":1.0+rng.randf_range(-.2,.2)*wild}
		for code in CUT.get(ch,[]):
			var raw: String = code.replace(" ","").trim_prefix("+")
			var pts := PackedVector2Array()
			for i in range(0,raw.length(),2):
				var at := Vector2(raw[i].to_int(),raw[i+1].to_int())
				one.wide = maxf(one.wide,at.x)
				pts.append(at+Vector2(rng.randf_range(-.6,.6),rng.randf_range(-.6,.6))*wild)
			if code != CUT[ch][0] and not code.begins_with("+"):
				one.hole.append(pts)
			else:
				one.solid.append(pts)
				one.ink.append_array(Geometry2D.offset_polygon(pts,1.0,Geometry2D.JOIN_ROUND))
		letters[key] = one
	return letters[key]

static func patch(c: CanvasItem, p: PackedVector2Array, col: Color, w: float) -> void:
	c.draw_colored_polygon(p,col)
	ring(c,p,col,w) # only lines are smoothed

static func cut_width(s: String, size: float, wild := .3) -> float:
	var w := 0.0
	for i in s.length():
		w += 3.4 if s[i] == " " else letter(s[i],i,wild).wide+1.15
	return (w-1.15)*size/9

## Letters cut out with scissors. `at` is the middle of the line, `size` the cap height.
static func cut(c: CanvasItem, s: String, at: Vector2, size: float, col: Color, align := 0, l := 0, ink := Color("0d1020"), pop := 0.0) -> void:
	var wild: float = style(l).cut
	var slant: float = style(l).slant
	var k := size/9
	var x: float = [0.0,-.5,-1.0][align+1]*cut_width(s,size,wild)
	for pass_no in 3:
		var pen := x
		for i in s.length():
			if s[i] == " ":
				pen += 3.4*k
				continue
			var g := letter(s[i],i,wild)
			var grow: float = k*g.size*(1+pop*maxf(0,sin(pop*PI-i*.35)))
			var t := Transform2D(Vector2(grow,0).rotated(g.turn),Vector2(-slant*grow,grow).rotated(g.turn),at+Vector2(pen+g.wide*k*.5,g.lift*k+(size*.11 if pass_no == 0 else 0.0)))
			t = t.translated_local(Vector2(-g.wide*.5,-4.5))
			c.draw_set_transform_matrix(t)
			for p in (g.ink if pass_no < 2 else g.solid):
				patch(c,p,ink if pass_no < 2 else col,1.3/k)
			if pass_no == 2:
				for p in g.hole:
					patch(c,p,ink,1.3/k)
			pen += (g.wide+1.15)*k
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func quad(r: Rect2, l: int) -> PackedVector2Array:
	var lean: float = minf(r.size.y*style(l).slant,40.0)
	var pts := PackedVector2Array([r.position+Vector2(lean,0),r.position+Vector2(r.size.x+lean,0),r.end,r.position+Vector2(0,r.size.y)])
	if l == 1:
		for i in 4: # paper cut by eye
			pts[i] += Vector2(sin(r.position.x+i*2.4),cos(r.size.x+i*1.9))*minf(5,r.size.y*.07)
	elif l == 2:
		var n := minf(12,r.size.y*.26)
		pts = PackedVector2Array([pts[0],pts[1]-Vector2(n,0),pts[1]+Vector2(-n*.2,n),pts[2],pts[3]+Vector2(n,0),pts[3]+Vector2(n*.2,-n)])
	return pts

static func ring(c: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var loop := pts.duplicate()
	loop.append_array([pts[0],pts[1]])
	c.draw_polyline(loop,col,w,true)

## A plate in the frame style of the look.
static func plate(c: CanvasItem, r: Rect2, col: Color, l: int, rim := 3.0, edge := Color(0,0,0,0)) -> void:
	var pts := quad(r,l)
	var drop := PackedVector2Array()
	for p in pts:
		drop.append(p+(Vector2(5,6) if l == 2 else Vector2(0,5)))
	if rim > 0:
		c.draw_colored_polygon(drop,SHADOW if l != 2 else Color(tint(l,"ink"),.9))
	c.draw_colored_polygon(pts,col)
	if rim > 0:
		ring(c,pts,tint(l,"ink"),rim*2)
	if edge.a > 0:
		ring(c,pts,edge,rim)

static func gauge(c: CanvasItem, r: Rect2, part: float, col: Color, l: int) -> void:
	c.draw_colored_polygon(quad(r.grow(3),0),tint(l,"ink"))
	c.draw_colored_polygon(quad(r,0),style(l).deep)
	if part*r.size.x > 2:
		var pts := quad(Rect2(r.position,Vector2(r.size.x*part,r.size.y)),0)
		c.draw_polygon(pts,PackedColorArray([col.lightened(.35),col.lightened(.55),col.lightened(.1),col.darkened(.18)]))

## A key cap and what it does. Returns the width used.
static func hint(c: CanvasItem, at: Vector2, key: String, what: String, l: int, col := PAPER) -> float:
	var w := maxf(28,measure(key,15)+16)
	var cap := Rect2(at-Vector2(0,13),Vector2(w,26))
	var tone: Color = {"A":Color("7be26a"),"B":Color("ff6d60"),"X":Color("62b4ff"),"Y":Color("ffd84a")}.get(key,PAPER)
	plate(c,cap,tone,l,2)
	text(c,key,at+Vector2(w*.5+style(l).slant*13,0),15,tint(l,"ink"),0,0)
	if what != "":
		text(c,what,at+Vector2(w+13,0),17,col,-1,.14,2)
	return w+13+(measure(what,17) if what != "" else 0.0)

func _score() -> void:
	var s := style(look)
	var x := 20.0 if state in ["play","count"] else 427.0
	plate(self,Rect2(x,14,426,50),s.panel,look,3,s.edge)
	for team in 2:
		var kit := tint(look,"home" if team == 0 else "away")
		plate(self,Rect2(x+(7 if team == 0 else 281),20,138,38),kit,look,2)
		cut(self,"GULLS" if team == 0 else away_name,Vector2(x+(80 if team == 0 else 354),39),19,PAPER,0,look,tint(look,"ink"))
		cut(self,str(m.score[team]),Vector2(x+(179 if team == 0 else 252),39),28,PAPER,0,look,tint(look,"ink"))
	draw_rect(Rect2(x+207,36,15,5),s.glow)
	_lives(x+436)
	plate(self,Rect2(x+144,66,138,28),s.deep,look,2)
	var sec := maxi(0,ceili(seconds))
	if golden:
		text(self,"NEXT GOAL WINS",Vector2(x+213,80),14,GOLD)
		return
	text(self,"H%d" % half if target == 0 else "TO %d" % target,Vector2(x+176,80),15,s.glow)
	text(self,"%d:%02d" % [floori(sec/60.0),sec%60],Vector2(x+232,80),20,PAPER if sec > 10 or sec%2 == 0 else GOLD)
	if weather != "":
		plate(self,Rect2(x+163,98,100,24),s.deep,look,2)
		text(self,weather.to_upper(),Vector2(x+213,110),13,s.glow)

## The mark of a trick family (run/tricks.gd), drawn in code: Chaos a jagged burst, Tiki-taka
## three players joined by passes, Cannon a ball with a flame behind it. size: px across.
static func glyph(c: CanvasItem, family: StringName, at: Vector2, size: float, col: Color, ink := Color("0d1020")) -> void:
	var r := size * .5
	match family:
		&"chaos":
			for pass_no in 2:
				var pts := PackedVector2Array()
				for k in 18:
					var a := k * TAU / 18 - PI / 2
					var far: float = (1.0 if k % 2 == 0 else .52) * (1.0 if k % 4 != 2 else .8)
					pts.append(at + Vector2(cos(a), sin(a)) * r * far * (1.0 if pass_no == 1 else 1.0) + (Vector2.ZERO if pass_no == 1 else Vector2(cos(a), sin(a)) * maxf(2.0, size * .06)))
				c.draw_colored_polygon(pts, ink if pass_no == 0 else col)
			var inner := PackedVector2Array()
			for k in 10:
				var a := k * TAU / 10 - PI / 2 + .2
				inner.append(at + Vector2(cos(a), sin(a)) * r * (.36 if k % 2 == 0 else .18))
			c.draw_colored_polygon(inner, Color(1, 1, 1, .85))
		&"tiki":
			var dots := [at + Vector2(-.62, .42) * r, at + Vector2(.62, .42) * r, at + Vector2(0, -.62) * r]
			var w := maxf(2.5, size * .09)
			for k in 3:
				var a: Vector2 = dots[k]
				var b: Vector2 = dots[(k + 1) % 3]
				c.draw_line(a, b, ink, w + 4, true)
			for k in 3:
				var a: Vector2 = dots[k]
				var b: Vector2 = dots[(k + 1) % 3]
				c.draw_line(a, a.lerp(b, .78), col, w, true)
				var tip := a.lerp(b, .8)
				var d := (b - a).normalized()
				c.draw_colored_polygon(PackedVector2Array([tip + d * w * 1.6, tip + d.orthogonal() * w * 1.3, tip - d.orthogonal() * w * 1.3]), col)
			for d in dots:
				c.draw_circle(d, r * .27 + 2.5, ink, true, -1, true)
				c.draw_circle(d, r * .27, col, true, -1, true)
				c.draw_circle(d - Vector2(r, r) * .08, r * .09, Color(1, 1, 1, .7), true, -1, true)
		&"cannon":
			var ball := at + Vector2(r * .3, 0)
			for k in [0, 2, 1]: # three tongues of flame behind it, the middle one longest
				var y: float = (k - 1) * r * .36
				var long: float = r * (1.2 if k == 1 else .9)
				var wide: float = r * (.3 if k == 1 else .22)
				var tail := PackedVector2Array([ball + Vector2(-r * .1, y - wide), ball + Vector2(-long * .55, y - wide * .7), ball + Vector2(-long, y + (k - 1) * r * .12), ball + Vector2(-long * .55, y + wide * .7), ball + Vector2(-r * .1, y + wide)])
				var fat := PackedVector2Array()
				for q in tail:
					fat.append(q + (q - (ball + Vector2(-long * .5, y))).normalized() * 3)
				c.draw_colored_polygon(fat, ink)
				c.draw_colored_polygon(tail, Color("ff5a2a") if k == 1 else col)
				var core := PackedVector2Array()
				for q in tail:
					core.append(q.lerp(ball + Vector2(-long * .45, y), .45))
				c.draw_colored_polygon(core, Color("fff1b0"))
			c.draw_circle(ball, r * .56 + 3, ink, true, -1, true)
			c.draw_circle(ball, r * .56, Color("fffaf0"), true, -1, true)
			var pent := PackedVector2Array()
			for k in 5:
				var a := k * TAU / 5 - PI / 2
				pent.append(ball + Vector2(cos(a), sin(a)) * r * .2)
			c.draw_colored_polygon(pent, ink)
			for k in 5: # the seams out to the edge
				var a := k * TAU / 5 - PI / 2
				c.draw_line(ball + Vector2(cos(a), sin(a)) * r * .2, ball + Vector2(cos(a), sin(a)) * r * .5, ink, maxf(1.5, size * .03), true)
		_:
			c.draw_circle(at, r, col, true, -1, true)

## Metronome (a trick): the passes in a row and what they add to your shots, over the
## player panel. Grows each pass, gone at none.
func _combo() -> void:
	if combo <= 0:
		return
	var s := style(look)
	var green := Color("4fd36a")
	var jump := pop(combo_age)
	var r := Rect2(20, 566, 302, 56)
	plate(self, r, s.deep, look, 3, green)
	glyph(self, &"tiki", Vector2(50, 594), 36 * jump, green, tint(look, "ink"))
	cut(self, str(combo), Vector2(80, 594), 30 * jump, green, -1, look, tint(look, "ink"))
	text(self, "PASSES IN A ROW", Vector2(152, 584), 13, PAPER, -1, .1)
	text(self, "+%d %% SHOT POWER" % roundi(combo_per * mini(combo, 5) * 100), Vector2(152, 604), 15, GOLD, -1, .14, 2)

## A heart, for lives (here and on the season map).
static func heart(c: CanvasItem, at: Vector2, size: float, col: Color, rim: Color):
	var r := size * .27
	var pts := PackedVector2Array()
	for k in 25:
		var t := k / 24.0 * TAU
		pts.append(at + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * size / 34.0)
	c.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	c.draw_polyline(pts, rim, maxf(1.5, size * .09), true)
	if r > 0 and col.a > .5:
		c.draw_circle(at + Vector2(-size * .18, -size * .12), size * .08, Color(1, 1, 1, .45), true, -1, true)

## Hearts next to the scoreboard in a solo run: the lives you have left.
func _lives(x: float) -> void:
	if lives < 0 or lives_max <= 0:
		return
	var s := style(look)
	plate(self,Rect2(x,22,lives_max*30+18,38),s.deep,look,2,s.edge)
	for k in lives_max:
		var alive := k < lives
		heart(self,Vector2(x+24+k*30,41),24,tint(look,"away") if alive else s.panel,tint(look,"ink") if alive else s.edge)

func _corner() -> void:
	if muted:
		text(self,"MUTED",Vector2(1262,32),15,PAPER,1,.14,3)

func _footer() -> void:
	var s := style(look)
	draw_rect(Rect2(0,656,1280,64),s.deep)
	draw_rect(Rect2(0,656,1280,3),s.edge)
	var x := 24.0
	var items := [[Keys.label("move",pad),"Move"],[Keys.label("dash",pad),"Sprint"],[Keys.label("pass",pad),"Pass / switch"],[Keys.label("shoot",pad),"Shoot / tackle"],[Keys.label("cross",pad),"Cross / slide"],[Keys.label("skill",pad),"Special"]]
	if active != &"":
		items.append([relic_key,"Relic"])
	items.append(["View" if pad else "M","Mute"])
	for item in items:
		x += hint(self,Vector2(x,689),item[0],item[1],look)+(22 if pad else 19)

func para(line: String, at: Vector2, width: float, size: int) -> void:
	var row := ""
	for word in line.split(" "):
		if row != "" and measure(row+" "+word,size) > width:
			text(self,row,at,size,PAPER,-1,.05)
			at.y += size+7
			row = word
		else:
			row = word if row == "" else row+" "+word
	text(self,row,at,size,PAPER,-1,.05)

func _title(left: String, right: String, col: Color) -> void:
	var s := style(look)
	var wild: float = s.cut
	var lw := cut_width(left,42,wild)
	var rw := cut_width(right,42,wild)
	var w := lw+rw+100
	plate(self,Rect2(632-w/2,470,w,78),s.panel,look,4,s.edge)
	for j in 3:
		for side in [-1,1]:
			draw_colored_polygon(quad(Rect2(632+side*(w/2+20+j*17)-6,470,11,78),0),Color(tint(look,"home" if side < 0 else "away"),1-j*.28))
	cut(self,left,Vector2(640-w/2+36,509),42,PAPER,-1,look,tint(look,"ink"))
	cut(self,right,Vector2(640+w/2-36,509),42,col,1,look,tint(look,"ink"))

func _prompts(label: String, other: String) -> void:
	var items := [["A" if pad else "Enter",label]]
	if lesson:
		items.append([Keys.label("shoot",pad),"Skip the lesson"])
	if other != "":
		items.append([Keys.label("skill",pad),other])
	var w := 0.0
	for item in items:
		w += maxf(28,measure(item[0],15)+16)+13+measure(item[1],17)+34
	var x := 640-w/2+17
	plate(self,Rect2(x-30,570,w+20,48),style(look).deep,look,3,style(look).edge)
	for item in items:
		x += hint(self,Vector2(x,594),item[0],item[1],look)+34

## The name of a new phase of the boss's pitch, for a few seconds.
func _phase(y: float) -> void:
	if m.boss == null or m.boss.banner <= 0:
		return
	var phase: Dictionary = m.boss.PHASES[m.boss.phase]
	var title: String = phase.name + "!"
	var s := style(look)
	var w := maxf(cut_width(title,46,s.cut),measure(phase.line,17))+90
	plate(self,Rect2(632-w/2,y-34,w,92),s.panel,look,4,s.edge)
	cut(self,title,Vector2(640,y),46,s.glow,0,look,tint(look,"ink"))
	text(self,phase.line,Vector2(640,y+40),17,PAPER,0,.1,2)

## The relics for the whole team, in a row under the scoreboard, like Slay the Spire. Gives
## back where the row ends, for the news line; x of the scoreboard when there is no row.
func _row() -> float:
	var x := 20.0 if state in ["play","count"] else 427.0
	var ids: Array = preload("res://run/relics.gd").row(relics).filter(func(id): return id != active)
	if ids.is_empty() and active == &"":
		return -1.0
	var s := style(look)
	var step := ROW_ICON + 12
	if not ids.is_empty():
		plate(self,Rect2(x+6,ROW_Y-ROW_ICON*.5-6,ids.size()*step+14,ROW_ICON+12),s.deep,look,2,s.edge)
	for k in ids.size():
		var id: StringName = ids[k]
		var lit := id == fired and news != ""
		var at := Vector2(x+20+ROW_ICON*.5+k*step,ROW_Y)
		relic(self,id,at,ROW_ICON*(pop(fire_age) if lit else 1.0),look,clampf(1.0-fire_age/2.2,0,1) if lit else 0.0)
	if active == &"":
		return x+20+ids.size()*step+10
	return _active(Vector2(x+20+ROW_ICON*.5+ids.size()*step+10,ROW_Y))

const SLOT := 52.0 # px, the gold slot of the active relic
const ACTIVE_ICON := 42.0
const READY := Color("7be26a")
const SPENT := Color("8a8299")

## The relic you use with the relic button, apart in a gold slot like Slay the Spire's potions:
## ready, it glows, with a full charge pip, the key and what it does beside it. Used, it goes
## grey with an empty pip until the next match. Gives back where it ends, for the news line.
func _active(at: Vector2) -> float:
	var s := style(look)
	var ink := tint(look,"ink")
	var info: Dictionary = preload("res://run/relics.gd").find(active)
	var slot := Rect2(at-Vector2(SLOT,SLOT)*.5,Vector2(SLOT,SLOT))
	plate(self,slot.grow(2),s.panel if charged else s.deep,look,2,GOLD if charged else s.edge)
	var lit := active == fired and news != ""
	if charged:
		var pulse := .5+.5*sin(clock*6.0)
		draw_circle(at,SLOT*.5+3*pulse,Color(GOLD,.25),true,-1,true)
		relic(self,active,at,ACTIVE_ICON,look)
	else:
		var tex := icon(active)
		var size := ACTIVE_ICON*(pop(fire_age) if lit else 1.0)
		if tex:
			var k := size/maxf(tex.get_width(),tex.get_height())
			var wh := Vector2(tex.get_width(),tex.get_height())*k
			draw_texture_rect(tex,Rect2(at-wh*.5,wh),false,Color(.38,.36,.45,.9))
		else:
			relic(self,active,at,size,look)
	var pip := at+Vector2(20,20)
	draw_circle(pip,8,ink,true,-1,true)
	draw_circle(pip,5.5,READY if charged else Color("4a4558"),true,-1,true)
	if charged:
		draw_circle(pip-Vector2(1.5,1.5),2,Color("e6ffd8"),true,-1,true)
	var name := String(info.get("name","")).to_upper()
	var line: String = info.get("short","")
	if active == &"magic_sponge" and down > 0:
		line = "%d down: get them all up" % down
	if not charged:
		line = "Used. Back next match."
	var px := at.x+40
	var w := maxf(measure(name,15),measure(line,13))+(66 if charged else 28)
	plate(self,Rect2(px,at.y-23,w,46),s.deep,look,2,s.edge)
	var tx := px+14
	if charged:
		hint(self,Vector2(px+12,at.y),relic_key,"",look)
		tx = px+maxf(28,measure(relic_key,15)+16)+24
	text(self,name,Vector2(tx,at.y-8),15,GOLD if charged else SPENT,-1,s.slant,2)
	text(self,line,Vector2(tx,at.y+11),13,s.glow if charged else SPENT,-1,.1)
	return px+w+10

const ROW_Y := 150.0 # middle of the row of relics

## What an event relic just did: next to the row (its icon jumps there), else under the clock.
func _news(after: float) -> void:
	if news == "":
		return
	var s := style(look)
	var w := cut_width(news,22,s.cut)+44
	if after < 0:
		plate(self,Rect2(632-w/2,128,w,40),s.deep,look,3,s.edge)
		cut(self,news,Vector2(640,148),22,GOLD,0,look,tint(look,"ink"))
		return
	plate(self,Rect2(after,ROW_Y-20,w,40),s.deep,look,3,s.edge)
	cut(self,news,Vector2(after+w*.5+4,ROW_Y),22,GOLD,0,look,tint(look,"ink"))

func _live() -> void:
	var s := style(look)
	var i: int = m.controlled
	var left: float = maxf(m.cd[i],0)
	var ready := left <= 0
	plate(self,Rect2(20,634,300,68),s.panel,look,3,s.edge)
	var c = m.who[i]
	var head = preload("res://run/tint.gd").picture(Looks.texture(look,c.art,"head"),0)
	if head:
		draw_texture_rect(head,Rect2(14,596,108,108),false)
	cut(self,c.display_name.to_upper(),Vector2(126,652),19,PAPER,-1,look,tint(look,"ink"))
	if i == 4: # your keeper has no special: say how he carries the ball
		var safe: bool = not m.sweeping(4)
		text(self,"In his hands" if safe else "At his feet",Vector2(128,677),16,GOLD,-1)
		text(self,"SAFE" if safe else "CAREFUL",Vector2(306,677),15,s.glow if safe else tint(look,"away"),1)
	else:
		text(self,"%s  %s" % [Keys.label("skill",pad),c.special_name],Vector2(128,677),16,GOLD,-1)
		text(self,"READY" if ready else "%.1f s" % left,Vector2(306,677),15,s.glow if ready else PAPER,1)
	gauge(self,Rect2(124,690,180,6),1.0-left/maxf(1,c.cooldown),s.glow if ready else PAPER,look)
	var attack: bool = m.owner == i
	var items := [[Keys.label("pass",pad),"Pass" if attack else "Switch"],[Keys.label("shoot",pad),"Hold to shoot" if attack else ("Shoot first time" if m.can_strike(i) else "Tackle")],[Keys.label("cross",pad),("Let go to cross" if m.runner >= 0 else "Cross (hold: run)") if attack else "Slide"],[Keys.label("dash",pad),"Sprint"]]
	var w := 0.0
	for item in items:
		w += maxf(28,measure(item[0],15)+16)+33+measure(item[1],17)
	plate(self,Rect2(1236-w,658,w+24,44),s.deep,look,3,s.edge)
	var x := 1254-w
	for item in items:
		x += hint(self,Vector2(x,680),item[0],item[1],look)+20
	if m.charge > 0 and attack:
		plate(self,Rect2(515,612,250,32),s.deep,look,3)
		var bar := Rect2(529,621,222,14)
		var at: float = clampf(m.gauge(),0,1)
		var gold: Vector2 = m.gold()
		var col := PAPER if at < gold.x else (GOLD if at <= gold.y else tint(look,"away"))
		gauge(self,bar,at,col,look)
		# The gold: let go inside it
		draw_rect(Rect2(bar.position.x+bar.size.x*gold.x,bar.position.y-5,bar.size.x*(gold.y-gold.x),bar.size.y+10),GOLD,false,3)

func _draw() -> void:
	if m == null or state == "ready":
		return
	if state in ["paused","over","half"]:
		draw_rect(Rect2(0,0,1280,720),SHADOW)
	_score()
	var s := style(look)
	match state:
		"play":
			_live()
			_combo()
			_phase(170)
		"count":
			_live()
			var n := ceili(count)
			var t := float(n) - count # 0 when the number appears, 1 just before the next
			var size := 150.0 * (1.25 - .25 * minf(1, t * 5))
			cut(self,str(n),Vector2(640,250),size,GOLD,0,look,tint(look,"ink"),maxf(0,1-t*4)*.5)
			_phase(400)
			text(self,"OVERTIME · NEXT GOAL WINS" if golden else "GET READY",Vector2(640,330),20,PAPER,0,.1,3)
			if not plan.is_empty() and m.score == [0,0] and not golden and m.boss == null:
				plate(self,Rect2(400,366,480,96),s.deep,look,3,s.edge)
				text(self,"%s: %s" % [away_name,plan.name.to_upper()],Vector2(640,388),18,tint(look,"away").lightened(.35),0,.1)
				text(self,plan.line,Vector2(640,414),16,PAPER,0,.1)
				text(self,plan.beat,Vector2(640,440),16,GOLD,0,.1)
			if not venue.is_empty() and m.score == [0,0] and not golden:
				plate(self,Rect2(400,474,480,70),s.deep,look,3,s.edge)
				text(self,venue.name.to_upper(),Vector2(640,496),18,s.glow,0,.1)
				text(self,venue.pitch,Vector2(640,522),16,PAPER,0,.1)
		"goal":
			_title("GULLS" if scorer == 0 else away_name,"GOAL!",tint(look,"home" if scorer == 0 else "away"))
		"paused":
			plate(self,Rect2(351,128,570,226),s.panel,look,4,s.edge)
			cut(self,"GULLS SPECIALS",Vector2(640,162),24,s.glow,0,look,tint(look,"ink"))
			text(self,"Gull dashes past defenders. Troll charges through.",Vector2(640,206),18,PAPER,0,.1)
			text(self,"Inky steals nearby balls. King leaps over tackles.",Vector2(640,236),18,PAPER,0,.1)
			text(self,"Hold %s for power. Aim left or right and let go." % Keys.label("shoot",pad),Vector2(640,276),18,s.glow,0,.1)
			text(self,"Yellow attacks up the screen.",Vector2(640,316),18,PAPER,0,.1)
			_title("MATCH","PAUSED",GOLD)
			_prompts("Resume","New line-up" if run_line == "" and lives < 0 else "Save and leave")
			_footer()
		"half":
			_title("HALF","TIME",GOLD)
			_prompts("Second half","")
		"over":
			var gap: int = m.score[0]-m.score[1]
			if run_end == "replay":
				_title("PLAY IT","AGAIN!",GOLD)
			elif run_end == "lost":
				_title("RUN","OVER",tint(look,"away"))
			elif run_end == "life":
				_title("LIFE","LOST",tint(look,"away"))
			elif run_end == "champions":
				_title("CHAMPIONS","!",GOLD)
			elif gap == 0:
				_title("MATCH","DRAWN",GOLD)
			else:
				_title("GULLS" if gap > 0 else away_name,"WIN!",tint(look,"home" if gap > 0 else "away"))
			if run_line != "":
				plate(self,Rect2(440,410,400,44),s.deep,look,3,s.edge)
				text(self,run_line,Vector2(640,432),18,PAPER,0,.1)
			if found != &"":
				var info: Dictionary = preload("res://run/relics.gd").find(found)
				plate(self,Rect2(330,236,620,150),s.panel,look,4,GOLD)
				relic(self,found,Vector2(420,311),104,look,.3+.15*sin(clock*4))
				text(self,"NEW RELIC UNLOCKED",Vector2(496,266),15,s.glow,-1,.1)
				cut(self,String(info.name).to_upper(),Vector2(496,300),28,GOLD,-1,look,tint(look,"ink"))
				para(info.pitch,Vector2(496,336),420,15)
			match run_end:
				"next": _prompts("Pick an upgrade","Leave run")
				"life": _prompts("On to the map","Leave run")
				"replay": _prompts("Play it again","")
				"lost": _prompts("Line-up","")
				"champions": _prompts("Lift the cup","")
				_: _prompts("Rematch","New line-up")
	if state in ["play","count","goal","half"]:
		_news(_row())
	_corner()
