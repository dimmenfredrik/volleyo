extends Node2D
## The team photo you pick from: the whole cast in a dark arena, the chosen one steps forward.
signal done()

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Figure = preload("res://figure.gd")
const Match = preload("res://match.gd")
const Roster = preload("res://characters/roster.gd")
const Handling = preload("res://characters/handling.gd")
const Keys = preload("res://controls.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
# SPEED and COOLDOWN are read from the character definitions in characters/roster.gd. "move" is what the special does there, "peak" its number.
# tests/test_select.gd plays every special in the match model and checks these. The last bar is a joke.
const CAST = [
	{"role":"STRIKER","joke":"Never offside. Never sorry. Never far from your chips.","move":"DASH","does":"Bursts past defenders.","stat":"BURST","peak":19.0,"unit":"m/s","fact":"CHIPS STOLEN","count":94},
	{"role":"DEFENDER","joke":"Came for the peace and quiet. Stayed in the way.","move":"CHARGE","does":"Flattens anyone in the way.","stat":"CHARGE","peak":17.0,"unit":"m/s","fact":"MOSS","count":88},
	{"role":"LEFT WING","joke":"Eight arms, and an alibi for every one of them.","move":"SNATCH","does":"Steals the ball from afar.","stat":"REACH","peak":4.7,"unit":"m","fact":"INNOCENCE","count":8},
	{"role":"RIGHT WING","joke":"Crowned by a vote of one.","move":"LEAP","does":"Jumps clean over tackles.","stat":"LEAP","peak":14.0,"unit":"m/s","fact":"HUMILITY","count":2},
	{"role":"KEEPER","joke":"Used to hold soup. Now holds clean sheets.","move":"GLOVES","does":"Guards the goal alone.","stat":"CATCHES UP TO","peak":3.25,"unit":"m","fact":"SOUP LEFT","count":11},
	{"role":"STRIKER","joke":"No lungs, no excuses.","move":"BONE","does":"Drops a bone. Whoever steps on it slips.","stat":"LIES FOR","peak":12.0,"unit":"s","fact":"BODY FAT","count":0},
	{"role":"DEFENDER","joke":"Will bring the ball back. Not to you.","move":"FETCH","does":"Kicks ahead and chases. Or calls the ball.","stat":"HEARD FROM","peak":12.0,"unit":"m","fact":"BALLS BURIED","count":41},
	{"role":"LEFT WING","joke":"Scared of the crowd. In love with the floodlights.","move":"DUST","does":"A cloud that slows them. No tackles in it.","stat":"HANGS FOR","peak":4.0,"unit":"s","fact":"LAMPS HUGGED","count":63},
	{"role":"RIGHT WING","joke":"Booked twice during the anthem.","move":"BLAST","does":"Knocks down all around.","stat":"REACH","peak":2.6,"unit":"m","fact":"ANGER","count":99},
	{"role":"KEEPER","joke":"Blurry in every team photo.","move":"GLOVES","does":"Guards the goal alone.","stat":"CATCHES UP TO","peak":3.25,"unit":"m","fact":"SHARPNESS","count":3}]
## Characters beyond the line-up, met in the draft and the transfer window.
const MORE = {
	&"chameleon": {"role":"WINGER","joke":"Pulls rabbits out of hats. Pulls balls off feet.","move":"TONGUE","does":"Grabs the ball, or flies to a friend.","stat":"REACH","peak":6.0,"unit":"m","fact":"CARDS UP SLEEVE","count":52},
	&"platypus": {"role":"WINGER","joke":"Licensed to dribble. Nobody has seen his real face.","move":"DECOY","does":"Leaves a cardboard copy. Press again to swap.","stat":"FOOLS FOR","peak":3.0,"unit":"s","fact":"FAKE MOUSTACHES","count":12},
	# From the club (run/club.gd), once you have beaten them and signed them.
	&"spike": {"role":"KEEPER","joke":"Hugs are available. Nobody has asked twice.","does":"The ball sticks to him: no rebounds.","stat":"CATCHES UP TO","peak":3.25,"unit":"m"},
	&"rocket": {"role":"DEFENDER","joke":"Fast for a snail. Fast for anyone.","does":"Lights the fuse and flattens all in the way.","stat":"CHARGE","peak":22.0,"unit":"m/s"},
	&"cinder": {"role":"STRIKER","joke":"Fine. Totally fine. Stop asking.","does":"Hits harder the longer he has the ball. Then he boils over.","stat":"REACH","peak":3.2,"unit":"m"},
	&"wally": {"role":"DEFENDER","joke":"Brakes are for smaller animals.","does":"Slides on his belly through everyone. Slow to get up.","stat":"SLIDE","peak":19.0,"unit":"m/s"},
	&"docker": {"role":"STRIKER","joke":"Works nights. Heads crates for fun.","does":"A crate from the crane lands on them, and stays in the way. Wins the high balls too.","stat":"CRANE REACHES","peak":10.0,"unit":"m"},
	&"bandit": {"role":"LEFT WING","joke":"It was in the bin. So it was his.","does":"Takes the ball without a tackle.","stat":"REACH","peak":3.8,"unit":"m"},
	&"zorb": {"role":"RIGHT WING","joke":"Came in peace. Stayed for the football.","does":"Floats the ball over everyone to a free teammate.","stat":"","peak":0,"unit":""},
	&"blorg": {"role":"STRIKER","joke":"Big brain. Still can not explain offside.","does":"Vanishes, and is back seven metres on. The ball comes along.","stat":"WARPS","peak":7.0,"unit":"m"},
	&"grim": {"role":"DEFENDER","joke":"Six hundred years on a roof. Loves it down here.","does":"Turns to stone. Nobody takes the ball, and whoever bumps into him falls.","stat":"STONE FOR","peak":0.9,"unit":"s"}}
const FULL = {"m/s":20.0,"m":5.0,"s":4.0}
const FORWARD = Vector2(0,32)
const CARD = Rect2(34,184,500,354)
const START = Rect2(1010,668,250,44)

var look := Looks.CHOSEN
var pick := 0
var pad := false
var since := 0.0
var fresh := 0.0
var refuse := 0.0
var leave := -1.0
var frame := Vector2.ONE
var spots := []
var at := []
var grow := []
var glance := []
var figures := []
var portrait = Figure.new()
var hall := Node2D.new()
var lights := Node2D.new()
var crowd := Node2D.new()
var card := Node2D.new()
var booth := Control.new()
var front := Node2D.new()
var rng := RandomNumberGenerator.new()

func _ready():
	rng.seed = 11
	for i in 10:
		var near := i < 5
		spots.append(Vector2(622+i*137,616+[0,-12,6,-4,-8][i]) if near else Vector2(690+(i-5)*127,520+[6,-10,-2,4,-14][i-5]))
		at.append(spots[i]+Vector2(0,420))
		grow.append(1.0)
		glance.append(rng.randf_range(.5,4))
	for layer in [hall,lights,crowd,card,booth,front]:
		add_child(layer)
	hall.draw.connect(paint_hall)
	lights.draw.connect(paint_lights)
	card.draw.connect(paint_card)
	front.draw.connect(paint_front)
	for i in 10:
		var f = Figure.new()
		crowd.add_child(f)
		f.setup(i,i/5,look)
		f.advance(rng.randf()*5)
		figures.append(f)
	booth.clip_contents = true
	booth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	booth.position = Vector2(0,84)
	booth.size = Vector2(342,462)
	booth.add_child(portrait)
	visible = false

func open(to_look: int):
	look = to_look
	since = 0
	leave = -1
	visible = true
	position = Vector2.ZERO
	for i in 10:
		figures[i].set_look(look)
		at[i] = spots[i]+Vector2(0,420)
		grow[i] = 1.0
	hall.queue_redraw()
	choose(pick)
	step(0)

func close():
	if visible and leave < 0:
		leave = 0

func choose(i: int):
	pick = i
	fresh = 0
	refuse = 0
	for j in 10:
		figures[j].mood("present" if j == pick else "")
	portrait.setup(pick,int(pick/5.0),look)
	portrait.side = 1
	portrait.mood("present")
	portrait.advance(0)
	fit()

## Scale and sole height that put the head of the chosen one in the card, whatever the body looks like.
func fit():
	var who: String = Looks.NAMES[pick]
	var legs: float = Looks.joint(look,who,"knee").y+Looks.joint(look,who,"sole")-48
	var neck: float = legs+180-Looks.joint(look,who,"neck").y
	var unit := Looks.unit(look,who)
	var big := clampf(272/((Looks.tall(look,who)-neck)*unit),3,6)
	frame = Vector2(big,424+neck*unit*big)

func leads() -> bool:
	return pick < 4

func handle(action: String) -> bool:
	if not visible or leave >= 0:
		return false
	match action:
		"left", "right":
			choose(wrapi(pick+(1 if action == "right" else -1),0,10))
		"up", "down":
			choose((pick+5)%10)
		"ok":
			if not leads():
				refuse = 1.8
				return false
			done.emit()
		_:
			return false
	return true

func click(pt: Vector2) -> bool:
	if START.has_point(pt):
		return handle("ok")
	var best := -1
	var gap := 1.0
	for i in 10:
		var d: Vector2 = (pt-at[i]+Vector2(0,140*grow[i]))/(Vector2(72,140)*grow[i])
		if d.length() < gap:
			best = i
			gap = d.length()
	if best < 0:
		return false
	if best == pick:
		return handle("ok")
	choose(best)
	return true

func _process(dt):
	if visible:
		step(dt)

func step(dt: float):
	since += dt
	fresh += dt
	refuse = maxf(0,refuse-dt)
	if leave >= 0:
		leave += dt
		position.x = -1760*ease(minf(1,leave/.42),2.4)
		if leave > .42:
			visible = false
	var ease_in := 1-exp(-13*dt)
	for i in 10:
		var f = figures[i]
		var chosen: bool = i == pick
		var goal: Vector2 = spots[i]
		if since < .06*i:
			goal.y += 420
		elif chosen:
			goal += FORWARD if i < 5 else FORWARD+Vector2(0,96)
			goal.x = minf(goal.x,1150)
		else: # neighbours make room
			var off: float = goal.x-spots[pick].x
			if absf(off) < 190 and (i < 5 or pick >= 5):
				goal.x += (1 if off > 0 else -1)*(190-absf(off))*.3
		at[i] = at[i].lerp(goal,ease_in)
		grow[i] = lerpf(grow[i],1.2 if chosen else 1.0,ease_in)
		glance[i] -= dt
		if glance[i] < -1.3:
			glance[i] = rng.randf_range(1.2,6)
		var home := 1 if i < 5 else -1
		f.side = 1 if chosen else home
		if glance[i] < 0 and not chosen and absf(at[i].x-at[pick].x) > 20:
			f.side = 1 if at[pick].x > at[i].x else -1
		var squash := -maxf(0,1-fresh/.22)*.12 if chosen else 0.0
		var base: float = (2.55 if i < 5 else 2.5)*grow[i]
		f.position = at[i]-Vector2(0,maxf(0,sin(minf(1,fresh/.26)*PI))*26 if chosen else 0.0)
		f.scale = Vector2(base*(1+squash),base*(1-squash))
		f.z_index = 30 if chosen else (20 if i < 5 else 10)
		f.modulate = Color.WHITE if chosen else (Color(.86,.87,.95) if i < 5 else Color(.60,.61,.76))
		f.pose(Vector2.ZERO,0,0,0)
		f.advance(dt)
	var enter := 1-pow(1-minf(1,fresh/.3),3)
	var pop := sin(minf(1,fresh/.34)*PI)*.05
	portrait.side = 1
	portrait.position = Vector2(lerpf(-30,180,enter),lerpf(50,0,enter)+frame.y)
	portrait.scale = Vector2(frame.x*(1+pop),frame.x*(1-pop*.6))
	portrait.pose(Vector2.ZERO,0,0,0)
	portrait.advance(dt)
	for layer in [lights,card,front]:
		layer.queue_redraw()

func team(key := "") -> Color:
	return Kit.tint(look,("home" if pick < 5 else "away")+key)

func paint_hall():
	var s := Kit.style(look)
	var dark: Color = s.deep
	hall.draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1500,0),Vector2(1340,720),Vector2(0,720)]),PackedColorArray([dark.darkened(.45),dark.darkened(.45),s.panel,s.panel]))
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for row in 5: # a full house, nothing but outlines and a few open eyes
		var y := 250+row*38
		var tone := dark.darkened(.4).lerp(s.panel,.3+row*.13)
		for n in 40:
			var p := Vector2(n*33+row%2*16+dice.randf_range(-5,5),y+dice.randf_range(-6,6))
			var r := dice.randf_range(12,18)
			hall.draw_circle(p,r,tone)
			hall.draw_rect(Rect2(p.x-r*1.1,p.y+r*.7,r*2.2,60),tone)
			if dice.randf() < .13:
				for e in [-5,5]:
					hall.draw_circle(p+Vector2(e,-2),3.1,Color(s.glow,.38))
					hall.draw_circle(p+Vector2(e+1,-2),1.3,dark)
	hall.draw_rect(Rect2(0,436,1390,34),dark.darkened(.3))
	hall.draw_rect(Rect2(0,436,1390,4),Color(s.edge,.8))
	hall.draw_polygon(PackedVector2Array([Vector2(0,470),Vector2(1395,470),Vector2(1340,720),Vector2(0,720)]),PackedColorArray([dark,dark,s.panel.lightened(.04),s.panel.lightened(.04)]))
	for n in 9:
		hall.draw_colored_polygon(PackedVector2Array([Vector2(640+(n-4)*190,470),Vector2(640+(n-3.5)*190,470),Vector2(640+(n-3.5)*330,720),Vector2(640+(n-4)*330,720)]),Color(s.edge,.07))
	for y in [0,26]: # rafters
		hall.draw_line(Vector2(0,104+y),Vector2(1480,104+y),dark.lightened(.1),5)
	for n in 30:
		hall.draw_line(Vector2(n*50,104),Vector2(n*50+25,130),dark.lightened(.08),3)
		hall.draw_line(Vector2(n*50+25,130),Vector2(n*50+50,104),dark.lightened(.08),3)

func beam(from: Vector2, to: Vector2, w: float, col: Color, power: float):
	lights.draw_polygon(PackedVector2Array([from+Vector2(-9,0),from+Vector2(9,0),to+Vector2(w,0),to-Vector2(w,0)]),PackedColorArray([Color(col,power),Color(col,power),Color(col,power*.12),Color(col,power*.12)]))

func paint_lights():
	var s := Kit.style(look)
	var glow: Color = s.glow
	for n in 6:
		var lamp := Vector2(120+n*225,134)
		beam(lamp,Vector2(lamp.x+(160 if n < 3 else -160)+sin(since*.5+n*1.7)*130,600),95,glow,.15)
	var foot: Vector2 = at[pick]
	var lit := team().lerp(glow,.45)
	for w in [165,112]:
		beam(Vector2(795,134),foot,w,lit,.24)
	for r in [[176,.16],[138,.24]]:
		lights.draw_set_transform(foot,0,Vector2(1,.2))
		lights.draw_circle(Vector2.ZERO,r[0],Color(lit,r[1]),true,-1,true)
	for i in 10:
		lights.draw_set_transform(at[i],0,Vector2(1,.24))
		lights.draw_circle(Vector2.ZERO,54*grow[i],Color(0,0,0,.4),true,-1,true)
	lights.draw_set_transform(Vector2.ZERO)
	for n in 6:
		var lamp := Vector2(120+n*225,134)
		lights.draw_rect(Rect2(lamp-Vector2(17,16),Vector2(34,20)),Color(s.deep).lightened(.16))
		lights.draw_set_transform(lamp+Vector2(0,5),0,Vector2(1,.42))
		lights.draw_circle(Vector2.ZERO,18,glow,true,-1,true)
		lights.draw_circle(Vector2.ZERO,12,Color.WHITE,true,-1,true)
		lights.draw_set_transform(Vector2.ZERO)
	for n in 26: # dust in the light
		var p := Vector2(fposmod(n*173.0+since*(7+n%5*3),1280),150+fposmod(n*97.0-since*(9+n%4*4),430))
		lights.draw_circle(p,1.2+n%3*.6,Color(glow,.22+.16*sin(since*2+n)))

func paint_card():
	var s := Kit.style(look)
	var kick := sin(minf(1,fresh/.3)*PI)*9
	var r := CARD.grow_individual(0,kick*.6,kick,0)
	Kit.plate(card,r,s.panel,look,5,s.edge)
	var inner := Rect2(r.position+Vector2(14,14),Vector2(300,r.size.y-28))
	var pts := Kit.quad(inner,0 if look == 2 else look)
	card.draw_colored_polygon(pts,s.deep)
	var heart := Vector2(184,350)
	for n in 12: # rays behind the portrait
		var a := TAU*n/12+since*.12
		var ray := PackedVector2Array([heart,heart+Vector2.from_angle(a)*420,heart+Vector2.from_angle(a+.26)*420])
		for piece in Geometry2D.intersect_polygons(ray,pts):
			card.draw_colored_polygon(piece,Color(team(),.30))

func shown(i: int) -> float:
	return 1-pow(1-clampf((fresh-.07-i*.06)/.34,0,1),3)

func paint_front():
	var s := Kit.style(look)
	var ink := Kit.tint(look,"ink")
	var who: Dictionary = CAST[pick]
	# Stats
	var x := 352.0
	var y := 224.0
	Kit.text(front,who.role,Vector2(x,y),20,team().lightened(.25),-1,s.slant,3)
	var c = Roster.find(Roster.DEFAULT_LINEUP[pick])
	var cool: float = c.cooldown
	var rows := [["SPEED",c.speed/10,"%.1f" % c.speed,"m/s"],[who.stat,who.peak/FULL[who.unit],str(who.peak).trim_suffix(".0"),who.unit]]
	if cool > 0:
		rows.append(["COOLDOWN",5/cool,str(cool).trim_suffix(".0"),"s"])
	rows.append([who.fact,who.count/100.0,str(who.count),"%"])
	for i in rows.size():
		var row: Array = rows[i]
		var joke: bool = i == rows.size()-1
		var part := shown(i)
		var line := y+36+i*52
		Kit.text(front,row[0],Vector2(x,line),14,PAPER if not joke else GOLD,-1,s.slant,2)
		Kit.text(front,"%s %s" % [row[2],row[3]],Vector2(x+172,line),16,PAPER if not joke else GOLD,1,s.slant,3)
		Kit.gauge(front,Rect2(x-2,line+12,172,12),row[1]*part,Color("3f9dff") if not joke else Color("ff9d2e"),look)
	var tail := y+40+rows.size()*52
	Kit.text(front,who.move,Vector2(x-6,tail),17,s.glow,-1,s.slant,3)
	Kit.text(front,who.does,Vector2(x-8,tail+21),13,PAPER,-1,.1,1)
	if c.style != &"":
		Kit.text(front,"%s · %s" % [Handling.LABEL[c.style].to_upper(),Handling.BLURB[c.style]],Vector2(x-8,tail+42),12,GOLD,-1,.1,1)
	# Name plate slides in over the portrait
	var slide := -520*pow(1-minf(1,fresh/.26),3)
	Kit.plate(front,Rect2(22+slide,530,430,66),team(),look,5,PAPER)
	Kit.cut(front,Roster.find(Roster.DEFAULT_LINEUP[pick]).display_name.to_upper(),Vector2(236+slide,563),40,PAPER,0,look,ink,maxf(0,1-fresh/.4)*.2)
	Kit.plate(front,Rect2(40+slide*1.4,604,476,32),s.deep,look,3)
	Kit.text(front,who.joke,Vector2(282+slide*1.4,620),16,PAPER,0,.1)
	if not leads():
		var stamp := 1+maxf(0,1-fresh/.2)*.8
		front.draw_set_transform(Vector2(116,206),-.13,Vector2.ONE*stamp)
		front.draw_rect(Rect2(-78,-17,156,34),s.deep)
		Kit.ring(front,PackedVector2Array([Vector2(-78,-17),Vector2(78,-17),Vector2(78,17),Vector2(-78,17)]),team(),3)
		front.draw_string(Kit.face(),Vector2(-70,6),"STAYS IN GOAL" if pick == 4 else "PLAYS FOR HEAT",HORIZONTAL_ALIGNMENT_CENTER,140,16,team())
		front.draw_set_transform(Vector2.ZERO)
	# Title
	Kit.cut(front,"WHO LEADS?",Vector2(34,52),46,PAPER,-1,look,ink,maxf(0,1-since/.5)*.6)
	# Hints
	front.draw_rect(Rect2(0,660,1340,60),s.deep)
	front.draw_rect(Rect2(0,660,1340,3),s.edge)
	var at_x := 30.0
	for item in [[Keys.label("move",pad),"Browse"],[Keys.label("cross",pad),"New run (test)"],[Keys.label("skill",pad),"Controls"],["View" if pad else "M","Mute"]]:
		at_x += Kit.hint(front,Vector2(at_x,691),item[0],item[1],look)+(24 if item[1] != "" else -6)
	var shake := sin(refuse*46)*maxf(0,refuse-1.4)*22
	if leads():
		Kit.plate(front,Rect2(START.position.x-4,START.position.y+2,240,40),team().darkened(.2+.1*sin(since*4)),look,3,PAPER)
		Kit.hint(front,Vector2(START.position.x+22,691),"A" if pad else "Enter","Kick off",look)
	else:
		Kit.text(front,"Pick one of Gull, Troll, Inky or The King to kick off" if refuse > 0 else ("Keepers look after themselves" if pick == 4 else "Just looking. This one plays against you"),Vector2(1246+shake,691),17,GOLD if refuse > 0 else PAPER,1,.14,2)
	if leave >= 0: # the trailing edge of the sweep
		for n in 3:
			var edge := 1330.0+n*62
			front.draw_colored_polygon(PackedVector2Array([Vector2(edge+160,0),Vector2(edge+222-n*14,0),Vector2(edge+62-n*14,720),Vector2(edge,720)]),[team(),s.edge,PAPER][n])
