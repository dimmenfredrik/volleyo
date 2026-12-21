extends Node2D
## The start screen: Press Start, then the main menu, over a living background with the whole squad.
## Three backgrounds to choose from while we test: night hill, harbour at sunset, floodlit stadium.
signal chosen(item: String)

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Figure = preload("res://figure.gd")
const Keys = preload("res://controls.gd")
const ITEMS := [["run","PLAY RUN","Ten matches. One cup. No second chances."],["quick","QUICK MATCH","Pick a leader and kick off."],["controls","CONTROLS","See and change every button."],["quit","QUIT","Back to real life."]]
const SCENES := ["NIGHT HILL","HARBOUR","FLOODLIGHTS"]
const PAPER := Color("fff7e2")
const GOLD := Color("ffce32")
const INK := Color("0d1020")
# Where the squad stands: [who, x, sole y, scale], back to front. Thirteen, like the poster.
const CROWD := [
	["yeti",1190,470,2.1],["docker",700,462,1.8],["moth",850,466,1.9],["troll",560,476,2.2],["hound",1030,472,2.0],
	["chameleon",630,585,2.4],["king",1120,590,2.4],["skull",800,582,2.4],["chilli",960,588,2.4],
	["inky",540,725,2.9],["platypus",1215,722,2.7],["bucket",730,730,2.9],["gull",920,735,3.0]]

var look := Looks.CHOSEN
var scene := 0
var pad := false
var stage := "press" # "press", then "menu"
var pick := 0
var since := 0.0
var fresh := 0.0
var leave := -1.0
var shift := -150.0 # the squad slides right when the menu comes in
var figures := []
var cheer := []
var sky := ColorRect.new()
var back := Node2D.new()
var crowd := Node2D.new()
var front := Node2D.new()
var rng := RandomNumberGenerator.new()

func _ready():
	rng.seed = 21
	sky.size = Vector2(1280,720)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.material = ShaderMaterial.new()
	sky.material.shader = preload("res://title_sky.gdshader")
	add_child(sky)
	for layer in [back,crowd,front]:
		add_child(layer)
	front.z_index = 2000 # above the squad, whose z follows where they stand
	back.draw.connect(paint_back)
	front.draw.connect(paint_front)
	for spot in CROWD:
		var f = Figure.new()
		crowd.add_child(f)
		f.setup(Looks.NAMES.find(spot[0]),0,look)
		f.advance(rng.randf()*5)
		figures.append(f)
		cheer.append(rng.randf_range(1,6))
	set_scene(0)
	visible = false

func open(to_look := look):
	look = to_look
	stage = "press"
	pick = 0
	since = 0
	fresh = 0
	leave = -1
	position = Vector2.ZERO
	visible = true
	for f in figures:
		f.set_look(look)
	step(0)

func close():
	if visible and leave < 0:
		leave = 0

func set_scene(i: int):
	scene = posmod(i,SCENES.size())
	sky.material.set_shader_parameter("mode",scene)
	back.queue_redraw()

func item() -> String:
	return ITEMS[pick][0]

func handle(action: String) -> bool:
	if not visible or leave >= 0:
		return false
	if stage == "press":
		if action == "ok":
			stage = "menu"
			fresh = 0
			return true
		if action == "next":
			set_scene(scene+1)
			return true
		return false
	match action:
		"up", "down":
			pick = wrapi(pick+(1 if action == "down" else -1),0,ITEMS.size())
			fresh = 0
		"ok":
			chosen.emit(item())
		"back":
			stage = "press"
			fresh = 0
		"next":
			set_scene(scene+1)
		_:
			return false
	return true

## Row of each menu item, for the mouse.
func row(i: int) -> Rect2:
	return Rect2(40,268+i*76,420,64)

func click(pt: Vector2) -> bool:
	if stage == "press":
		return handle("ok")
	for i in ITEMS.size():
		if row(i).has_point(pt):
			if i == pick:
				return handle("ok")
			pick = i
			fresh = 0
			return true
	return false

func _process(dt):
	if visible:
		step(dt)

func step(dt: float):
	since += dt
	fresh += dt
	if leave >= 0:
		leave += dt
		modulate.a = 1-minf(1,leave/.3)
		if leave > .3:
			visible = false
			modulate.a = 1
	sky.material.set_shader_parameter("time",since)
	shift = lerpf(shift,0.0 if stage == "menu" else -150.0,1-exp(-6*dt))
	for i in figures.size():
		var f = figures[i]
		var spot: Array = CROWD[i]
		cheer[i] -= dt
		if cheer[i] < 0:
			f.mood("cheer" if f.feeling != "cheer" else "present")
			cheer[i] = rng.randf_range(2.5,7) if f.feeling == "cheer" else rng.randf_range(1.2,2.4)
		f.side = 1 if spot[1] < 860 else -1
		var hop := 0.0
		if stage == "menu" and fresh < .5:
			hop = sin(minf(1,fresh/.5)*PI)*14*(1 if i % 2 == 0 else .6)
		f.position = Vector2(spot[1]+shift,spot[2]-hop)
		f.scale = Vector2(spot[3],spot[3])
		f.z_index = int(spot[2])
		var depth: float = clampf((spot[2]-500)/300.0,0,1)
		f.modulate = [Color(.72,.74,.92),Color(1,.86,.8),Color(.78,.84,1)][scene].lerp(Color.WHITE,.35+depth*.65)
		f.pose(Vector2.ZERO,0,0,0)
		f.advance(dt)
	back.queue_redraw()
	front.queue_redraw()

# ---------------------------------------------------------------- background

func paint_back():
	match scene:
		0: night_hill()
		1: harbour()
		2: floodlights()

func ball(c: CanvasItem, at: Vector2, r: float, spin: float, white := PAPER, ink := INK):
	c.draw_circle(at,r+3,ink)
	c.draw_circle(at,r,white)
	var mid := PackedVector2Array()
	for k in 5:
		var a := spin+k*TAU/5
		mid.append(at+Vector2.from_angle(a)*r*.42)
		c.draw_line(at+Vector2.from_angle(a)*r*.42,at+Vector2.from_angle(a)*r,ink,maxf(2,r*.08))
	c.draw_colored_polygon(mid,ink)

func wobble(pts: PackedVector2Array, amount: float, seed_no: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var p := pts[i]
		out.append(p+Vector2(sin(i*1.7+seed_no),cos(i*2.3+seed_no))*amount)
	return out

func hill(top: float, peak: float, col: Color, edge: Color, blades: Color):
	var pts := PackedVector2Array()
	for x in range(-20,1320,16):
		var t := x/1280.0
		pts.append(Vector2(x,top-peak*sin(PI*clampf(t*1.05,0,1))+sin(x*.37)*4))
	var fill := pts.duplicate()
	fill.append(Vector2(1300,740))
	fill.append(Vector2(-20,740))
	back.draw_colored_polygon(fill,col)
	back.draw_polyline(pts,edge,6,true)
	var wind := sin(since*1.6)
	for i in 160:
		var x := float((i*97)%1300)
		var y := top-peak*sin(PI*clampf(x/1280*1.05,0,1))+20+float((i*53)%220)
		var sway := wind*4+sin(since*3+i)*1.5
		back.draw_line(Vector2(x,y),Vector2(x+sway,y-10-(i%3)*3),blades,2.5)

func night_hill():
	var moon := Vector2(1170,105)
	ball(back,moon,62,since*.15,Color("dfe2f7"),Color("1f2350"))
	hill(560,170,Color("206e22"),Color("123c14"),Color("2e8c30"))

func harbour():
	var sea_top := 430.0
	back.draw_rect(Rect2(0,520,1280,200),Color("8b8fa6"))
	# crane with a box on the hook, swinging
	var ink := Color("131b37")
	var crane := Color("2a2147")
	back.draw_rect(Rect2(988,150,26,370),crane)
	back.draw_rect(Rect2(880,150,340,22),crane)
	back.draw_line(Vector2(1000,150),Vector2(930,92),crane,8)
	back.draw_line(Vector2(1000,150),Vector2(1120,98),crane,8)
	var swing := sin(since*.9)*10
	back.draw_line(Vector2(1180,172),Vector2(1180+swing,262),ink,3)
	back.draw_rect(Rect2(1160+swing,262,42,32),Color("e8322f"))
	back.draw_rect(Rect2(1160+swing,262,42,32),ink,false,4)
	# stacked containers
	for box in [[Rect2(420,430,130,90),Color("2d8cf0")],[Rect2(560,455,110,65),Color("e8322f")],[Rect2(470,365,120,65),Color("29b24a")]]:
		back.draw_rect(box[0],box[1])
		back.draw_rect(box[0],ink,false,5)
		for k in range(1,5):
			back.draw_line(box[0].position+Vector2(box[0].size.x*k/5,6),box[0].position+Vector2(box[0].size.x*k/5,box[0].size.y-6),box[1].darkened(.25),3)
	# quay edge and slabs
	back.draw_rect(Rect2(0,516,1280,22),GOLD)
	back.draw_rect(Rect2(0,516,1280,22),ink,false,5)
	for x in [180,520,860,1200]:
		back.draw_line(Vector2(x,538),Vector2(x,720),Color("6f7390"),4)
	back.draw_line(Vector2(0,620),Vector2(1280,620),Color("6f7390"),4)
	# bollards
	for x in [330,1240]:
		back.draw_rect(Rect2(x-22,500,44,30),Color("3c3f57"))
		back.draw_rect(Rect2(x-22,500,44,30),ink,false,4)
	# a ball rolling along the quay edge
	ball(back,Vector2(560+fposmod(since*60,860),500),18,since*3.3)
	sea_top = sea_top # the sea itself is in the sky shader

func floodlights():
	var ink := Color("0b1028")
	# stand
	var stand := PackedVector2Array([Vector2(-20,360),Vector2(1300,360),Vector2(1300,470),Vector2(-20,470)])
	back.draw_colored_polygon(stand,Color("1d2440"))
	for i in 220:
		var x := float((i*61)%1290)
		var y := 372+float((i*37)%90)
		var c: Color = [Color("ffce32"),Color("2d8cf0"),Color("fff7e2"),Color("e8322f")][i%4].darkened(.35)
		var bob := sin(since*6+i*.7)*2 if (i+int(since*2))%7 == 0 else 0.0
		back.draw_circle(Vector2(x,y+bob),5,c)
	# camera flashes
	for k in 3:
		var t := fposmod(since*1.3+k*.37,1.0)
		if t < .08:
			var at := Vector2(fposmod(k*421+floor(since*1.3)*313,1280),380+k*25)
			back.draw_circle(at,14*(1-t/.08),Color(1,1,1,.9))
	# pitch with mowed stripes
	back.draw_rect(Rect2(0,470,1280,250),Color("2f8f35"))
	for k in 8:
		if k % 2 == 0:
			back.draw_colored_polygon(PackedVector2Array([Vector2(k*170-40,470),Vector2(k*170+130,470),Vector2(k*200+180,720),Vector2(k*200-30,720)]),Color("38a03d"))
	back.draw_line(Vector2(0,470),Vector2(1280,470),PAPER,5)
	back.draw_arc(Vector2(840,600),170,PI,TAU,48,Color(PAPER,.8),5)
	# goal on the left, net shimmering
	back.draw_rect(Rect2(380,400,180,80),Color(PAPER,.15))
	for k in 10:
		back.draw_line(Vector2(380+k*18,400),Vector2(380+k*18,480),Color(PAPER,.35),1.5)
	back.draw_rect(Rect2(380,400,180,80),PAPER,false,6)
	# floodlight towers and sweeping beams
	for side in [-1,1]:
		var base := Vector2(640+side*560,340)
		back.draw_line(base,base+Vector2(0,-260),ink,10)
		var head := base+Vector2(0,-270)
		back.draw_rect(Rect2(head-Vector2(46,18),Vector2(92,36)),Color("fffbe6"))
		back.draw_rect(Rect2(head-Vector2(46,18),Vector2(92,36)),ink,false,4)
		var aim := Vector2(640-side*120+sin(since*.7*side)*260,640)
		var dir := (aim-head).normalized()
		var wide := dir.orthogonal()*110
		back.draw_colored_polygon(PackedVector2Array([head-dir.orthogonal()*20,head+dir.orthogonal()*20,aim+wide,aim-wide]),Color(1,.98,.85,.2))
	ink = ink

# ---------------------------------------------------------------- foreground

func paint_front():
	var dim := 1.0
	if stage == "menu":
		front.draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(560,0),Vector2(430,720),Vector2(0,720)]),Color(.05,.07,.18,.55))
		dim = .9
	# logo, cut out of paper like the rest of the game
	var lift := sin(since*1.4)*4
	var at := Vector2(250,92+lift) if stage == "menu" else Vector2(640,120+lift)
	var size := 58.0 if stage == "menu" else 74.0
	var pop := maxf(0,1-since/.8)
	Kit.cut(front,"VOLLEYO",at,size,PAPER,0,look,INK,pop)
	Kit.cut(front,"ELEVEN",at+Vector2(10,size*1.15),size*.9,GOLD,0,look,INK,pop)
	if stage == "press":
		var blink := .55+.45*sin(since*4.2)
		var line := "PRESS START" if pad else "PRESS ENTER"
		Kit.plate(front,Rect2(450,600,380,64),INK,look,3,GOLD)
		Kit.cut(front,line,Vector2(640,632),30,GOLD.lerp(PAPER,1-blink),0,look,INK,maxf(0,sin(since*4.2)))
		Kit.hint(front,Vector2(32,691),"Y" if pad else "Tab","Background: %s (test)" % SCENES[scene],look)
		return
	for i in ITEMS.size():
		var r := row(i)
		var on := i == pick
		var slide := minf(1,fresh/.18) if on else 1.0
		var x := r.position.x+(18 if on else 0)*slide
		if on:
			Kit.plate(front,Rect2(x-12,r.position.y+4,r.size.x*.86,r.size.y-6),GOLD,look,3)
			ball(front,Vector2(x+r.size.x*.86-6,r.position.y+r.size.y*.5+1),15,since*4)
		Kit.cut(front,ITEMS[i][1],Vector2(x+6,r.position.y+r.size.y*.5+2),30 if on else 26,PAPER if on else Color(PAPER,dim*.85),-1,look,INK)
	Kit.text(front,ITEMS[pick][2],Vector2(46,592),18,PAPER,-1,.12,2)
	var hx := 32.0
	for h in [[Keys.label("move",pad),"Browse"],["A" if pad else "Enter","Choose"],["B" if pad else Keys.label("shoot",false),"Back"],["Y" if pad else "Tab","Background (test)"]]:
		hx += Kit.hint(front,Vector2(hx,691),h[0],h[1],look)+24
