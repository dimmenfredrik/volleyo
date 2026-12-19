extends Node2D
## Local sprite space: soles at (0,0), facing right. Animation follows distance travelled.
const INK = Color("18182f")
const PAPER = Color("fffaf0")
const GOLD = Color("ffbd29")
const ORANGE = Color("ed7030")
const SKY = Color("95bfd9")
const MINT = Color("73edbb")
const NAVY = Color("26305e")
const RED = Color("ff4549")
const PINK = Color("ff99a0")
const VIOLET = Color("71549b")
const GRASS = Color("5ec65e")

var kind := 0
var side := 1
var kit := GOLD
var trim := NAVY
var velocity := Vector2.ZERO
var stride := 0.0
var active := 0.0
var down := 0.0
var wave := 0.0
var beat := 0.0
var tone := PAPER

func setup(id: int, team: int):
	kind = id
	side = 1 if team == 0 else -1
	kit = Color("ffcf26") if team == 0 else Color("ff4846")
	trim = NAVY if team == 0 else PAPER
	tone = [PAPER, Color("839391"), Color("fc5c47"), GRASS, Color("84a8ba"), PAPER, Color("be6539"), VIOLET, Color("e7323a"), Color("ddf7ff")][id]
	queue_redraw()

func pose(motion: Vector2, phase: float, power: float, stun: float):
	velocity = motion
	if abs(motion.x) > 0.8:
		side = 1 if motion.x > 0 else -1
	stride = phase
	active = power
	down = stun
	queue_redraw()

func oval(x, y, w, h, col, rim = 0.0):
	var v = PackedVector2Array()
	for i in 18:
		var angle = TAU * i / 18.0
		v.append(Vector2(x + cos(angle)*w, y + sin(angle)*h))
	draw_colored_polygon(v, col)
	if rim > 0:
		v.append(v[0])
		draw_polyline(v, INK, rim, true)

func dot(x,y,r,c):
	draw_circle(Vector2(x,y), r, c, true, -1, true)

func shape(a, col, rim = 0.0):
	var v = PackedVector2Array()
	for i in range(0,a.size(),2):
		v.append(Vector2(a[i],a[i+1]))
	draw_colored_polygon(v,col)
	if rim > 0:
		v.append(v[0])
		draw_polyline(v,INK,rim,true)

func line(a, col = INK, w = 2.5):
	var v = PackedVector2Array()
	for i in range(0,a.size(),2):
		v.append(Vector2(a[i],a[i+1]))
	draw_polyline(v,col,w,true)

func limb(a,c,w):
	line(a,INK,w+5)
	for i in range(0,a.size(),2):
		dot(a[i],a[i+1],w/2.0+2.5,INK)
	line(a,c,w)
	for i in range(0,a.size(),2):
		dot(a[i],a[i+1],w/2.0,c)

func eye(x,y,r = 7, mad = true):
	oval(x,y,r*0.9,r,PAPER,2.1)
	dot(x+1.8,y, r*0.49,INK)
	dot(x+2.7,y-1,r*0.16,PAPER)
	if mad:
		line([x-r-1,y-r-1,x+r,y-r*0.38],INK,3.5)

func shoe(x,y):
	oval(x+2,y-5,11,6,INK)
	oval(x+3,y-6,8,3.5,NAVY)
	line([x-6,y-2,x+11,y-3],PAPER,1.7)
	line([x,y-9,x+3,y-5],kit,2.5)

func leg(i,bob):
	var x = i*(10+wave*16)
	var y = -max(0.0,i*cos(stride))*beat*10
	var knee = x * 0.6 + 7 * beat
	var thick = 10 if kind in [1,9] else 6
	var skin = ORANGE if kind == 0 else tone
	limb([i*8,-32+bob,knee,-19+bob+y*0.5,x,y-7],skin,thick)
	line([knee,-18+bob+y*0.5,x,y-7],kit,thick)
	line([knee,-18+bob+y*0.5,knee,-15+bob+y*0.5],trim,thick)
	shoe(x,y)

func hand(i):
	var x = i*(25+wave*10)
	var y = -35 + i*beat*4
	if active>0: y -= 15
	if kind == 0:
		var f = y+wave*6*i
		var mid = (f-45)*.5
		shape([i*10,-53,i*22,mid-6,i*36,f-5,i*33,f+4,i*26,mid+4,i*23,mid+8,i*10,-38],SKY,3)
		shape([i*12,-51,i*22,mid-4,i*32,f-2,i*30,f+1,i*24,mid+1,i*22,mid+4,i*12,-41],PAPER)
		return
	if kind in [4,9]:
		limb([i*12,-47,i*23,-33,i*29,-40],tone,8)
		oval(i*29,-41,10,12,MINT,3)
		oval(i*25,-39,5,6,MINT,2)
		line([i*29,-47,i*34,-46],PAPER,2)
		return
	var w = 13 if kind==1 else 6
	limb([i*10,-47,i*24,-36,x,y-6],tone,w)
	oval(x,y-6,5+w*0.34,4+w*0.36,tone,2.5)
	if kind == 2:
		dot(x,y-4,2.8,PINK)
	oval(i*15,-46,7,7,kit,2)

func torso():
	var size_x = 1.22 if kind in [1,9] else 1.0
	var l = -16*size_x
	var r = -l
	shape([l,-35,r,-35,r+1,-24,3,-24,0,-27,-3,-24,l-1,-24],trim,3)
	shape([l,-49,-9,-55,9,-55,r,-49,r+1,-32,l-1,-32],kit,3)
	shape([l,-48,l+6,-42,l+5,-35,r,-36,r,-33,l,-33],kit.darkened(0.23))
	shape([l,-37,7,-53,r,-49,l+8,-33,l,-33],trim)
	line([l+3,-47,l+8,-47],PAPER,2)

func gull():
	shape([-16,-51,-23,-62,-16,-64,-26,-74,-18,-76,-23,-85,-9,-81,-11,-90,3,-85,13,-85,22,-78,22,-66,15,-52,4,-49],SKY,3)
	shape([-15,-62,-20,-72,-12,-73,-19,-81,-6,-78,-8,-86,2,-82,13,-83,20,-77,18,-66,11,-55,4,-54,-6,-57],PAPER)
	oval(19,-74,6,7,PAPER,2)
	dot(21,-75,3,INK)
	shape([4,-70,26,-74,37,-67,39,-60,31,-64,18,-58,9,-61],GOLD,3)
	shape([10,-64,30,-66,18,-60],ORANGE)
	line([10,-66,31,-66],INK,2)
	shape([23,-65,28,-66,39,-53,34,-51],GOLD,2)
	line([29,-61,35,-54],PAPER,1.3)
	eye(7,-75,8)
	line([-7,-84,3,-81,16,-79],INK,3)
	line([-10,-68,-4,-70],SKY,2)

func troll():
	shape([-27,-54,-31,-74,-20,-84,8,-85,23,-78,26,-69,32,-61,29,-50,14,-46,-13,-47],tone,3)
	shape([-26,-54,-29,-73,-16,-80,-19,-64,-8,-52,23,-51,14,-48,-10,-49],Color("586267"))
	shape([-30,-73,-23,-83,-4,-87,17,-84,21,-76,3,-80,-6,-74,-12,-77,-18,-69],GRASS,2)
	line([-13,-81,-13,-94],INK,4)
	shape([-23,-85,-17,-91,-20,-91,-13,-101,-6,-92,-9,-92,-3,-85],Color("258755"),2)
	eye(16,-69,6,false)
	eye(-3,-69,6)
	line([11,-71,22,-77],INK,3)
	oval(9,-64,10,6,Color("acb19d"),2.5)
	dot(13,-63,2,INK)
	shape([-11,-60,3,-56,19,-58,24,-62,21,-52,3,-52,-8,-55],INK)
	shape([-8,-54,-11,-65,-2,-55],PAPER,1.6)
	shape([18,-54,24,-63,23,-54],PAPER,1.6)

func inky():
	oval(-5,-74,23,20,tone,3)
	oval(-12,-84,9,3.5,PINK)
	dot(-20,-77,2,PINK)
	oval(5,-64,18,14,tone,2.5)
	eye(16,-68,7,false)
	eye(0,-67,9)
	line([10,-72,23,-78],INK,3)
	oval(9,-56,6,5,INK)
	dot(10,-55,2,PINK)

func frog():
	oval(0,-65,24,15,tone,3)
	oval(4,-60,19,9,Color("d2ed76"))
	for x in [-10,13]:
		oval(x,-75,10,10,tone,2.5)
		eye(x,-74,7,false)
		line([x-7,-77,x+6,-79],INK,3)
	line([-11,-64,-6,-60,10,-60,18,-63],INK,2.5)
	shape([-14,-83,-22,-96,-10,-91,-8,-102,0,-92,8,-99,6,-85],GOLD,2.8)
	dot(-6,-90,3,RED)

func bucket():
	line([-11,-84,-11,-96,0,-96,0,-87],INK,4)
	shape([-25,-54,-20,-86,-11,-89,13,-89,21,-86,25,-54],tone,3)
	shape([-23,-55,-18,-84,-8,-86,-11,-55],Color("587791"))
	line([12,-85,15,-77],PAPER,4)
	shape([-13,-72,21,-72,22,-60,-13,-60],INK,3)
	oval(0,-66,3,5,GOLD)
	oval(14,-66,3,5,GOLD)
	limb([-24,-54,25,-54],tone,3)
	dot(-16,-78,3,ORANGE)
	dot(-12,-81,2,ORANGE)

func skull():
	limb([-13,-76,-24,-72,-33,-79+wave*5],RED,5)
	shape([-12,-59,-21,-67,-20,-80,-12,-89,9,-90,20,-84,24,-68,19,-61,15,-60,16,-50,-6,-50,-8,-59],PAPER,3)
	shape([-19,-79,-14,-86,19,-85,22,-80],RED,2)
	oval(-4,-70,8,8,INK)
	oval(15,-71,6,7,INK)
	dot(-1,-69,2.4,PAPER)
	dot(17,-69,2,PAPER)
	shape([4,-61,7,-66,10,-61],INK)
	line([-7,-56,16,-57],INK,2)
	for x in [-2,4,10]:
		line([x,-58,x,-51],INK,1.5)

func hound():
	oval(0,-68,19,18,tone,3)
	oval(16,-62,22,10,Color("ee9453"),2.5)
	oval(34,-68,7,6,INK)
	dot(36,-70,1.7,PAPER)
	eye(8,-72,7,false)
	shape([-5,-78,-17,-82,-33,-79+wave*6,-40,-70+wave*6,-31,-62+wave*6,-12,-65],Color("763931"),3)
	limb([10,-58,11,-48,17,-49],PINK,6)
	line([4,-62,10,-58,26,-58],INK,2.5)

func moth():
	for i in [-1,1]:
		limb([i*6,-77,i*13,-92,i*20,-95],VIOLET,3)
	oval(0,-68,21,19,Color("383364"),3)
	for x in [-7,11]:
		oval(x,-69,9,11,GOLD,2.8)
		dot(x+1,-71,4,Color("ffef82"))
		dot(x+3,-73,2,PAPER)
	oval(3,-56,3,4,INK)

func chilli():
	limb([-7,-80,-13,-93,-22,-95],GRASS,5)
	shape([-16,-62,-22,-77,-15,-85,-3,-88,14,-84,21,-74,17,-54,23,-47,8,-47,-7,-51],tone,3)
	shape([-20,-80,-12,-89,-3,-87,9,-88,16,-81,3,-83,-4,-77,-6,-83],GRASS,2)
	eye(13,-69,6,false)
	eye(-4,-69,8)
	line([9,-72,20,-78],INK,3)
	shape([-6,-57,6,-60,13,-56,2,-53],PAPER,2)
	line([-16,-75,-13,-64],PINK,2.5)

func yeti():
	shape([-22,-50,-31,-67,-24,-65,-28,-83,-18,-78,-13,-93,-7,-88,6,-98,7,-89,24,-87,22,-77,30,-78,24,-52,17,-55,8,-46,-6,-52,-10,-46],tone,3)
	oval(4,-67,18,14,SKY,2)
	eye(-2,-70,6)
	eye(13,-70,6,false)
	oval(7,-61,12,5,INK)
	for x in [0,13]:
		shape([x,-63,x+5,-63,x+2,-55],PAPER)

func _draw():
	beat = clampf(velocity.length()/6.0,0,1)
	wave = sin(stride)*beat
	var bob = -abs(wave)*4 + sin(stride)*1.3
	if down > 0:
		draw_set_transform(Vector2(0,-7),side*1.08,Vector2(side,0.73))
	else:
		draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
	leg(1,bob)
	leg(-1,bob)
	var base = Vector2(side*beat*3,bob)
	var tilt = side * beat * 0.06
	if down > 0:
		base = Vector2(0,-7)
		tilt = side*1.08
	draw_set_transform(base,tilt,Vector2(side,0.73 if down>0 else 1.0))
	if kind == 7:
		for i in [-1,1]:
			var f = -65+sin(stride*2)*9
			shape([0,-52,i*35,f,i*39,f+15,i*27,-36,i*34,-19,i*16,-20],VIOLET,3)
			oval(i*29,f+11,5,6,GOLD,2)
	if kind == 2:
		for i in [-1,1]:
			limb([i*9,-48,i*30,-55,i*34,-66+i*wave*6],tone,6)
			limb([i*8,-37,i*23,-21,i*34,-27+i*wave*5],tone,6)
			dot(i*34,-27+i*wave*5,2,PINK)
	hand(1)
	torso()
	hand(-1)
	match kind:
		0: gull()
		1: troll()
		2: inky()
		3: frog()
		4: bucket()
		5: skull()
		6: hound()
		7: moth()
		8: chilli()
		9: yeti()
	if down>0:
		for x in [-4,12]:
			line([x-4,-75,x+4,-67],INK,3)
			line([x-4,-67,x+4,-75],INK,3)
