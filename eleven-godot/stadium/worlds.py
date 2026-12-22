"""Draws the props and boards of the six other grounds with the oddball pen: python worlds.py (needs Pillow).
Writes worlds.png and worlds_atlas.gd next to this file. See run/venues.gd for the grounds."""
import sys
sys.dont_write_bytecode = True
from art import *
from art import Pad as Pen

def dark(c,k=.35): return '#%02x%02x%02x'%rgb(c,-k)[:3]
def pad(w,h,seed,ground=None):
	p = Pen(w,h,1,seed)
	if ground: p.ground(*ground)
	return p
def flat(im,h): # cut the foot of a hill level
	ImageDraw.Draw(im).rectangle((0,h,im.width,im.height),fill=(0,0,0,0)); return im
def face(p,x,y,r,gap,lid,seed=1,lips=None):
	p.lid = lid; eyes(p,x,y,r,gap,0,seed)
	if lips: p.line([(x-lips,y+r*1.9),(x+lips,y+r*1.7)],4)

# --- dunes ---
def dune():
	p = pad(480,170,8)
	p.shape([(8,168),(60,110),(150,74),(230,30),(300,64),(390,104),(472,168)],'#d9924c')
	p.shape([(232,34),(300,66),(388,106),(466,164),(300,164),(250,100)],'#b9703c',lw=0)
	for x,y in ((90,130),(150,108),(190,140),(120,150)): p.line([(x-22,y+3),(x,y-3),(x+24,y+2)],3,'#b9703c')
	return flat(p.done(),160)
def pyramid():
	p = pad(300,230,3,(150,218,136,9))
	p.shape([(14,218),(150,18),(286,218)],'#e0b160',False); p.shape([(150,20),(284,217),(188,217)],'#b98243',False,lw=0)
	for y in (66,112,160): p.line([(150-(y-18)*.62,y),(150+(y-18)*.16,y+2)],3.2,'#b98243',False)
	p.shape([(108,218),(110,186),(138,184),(140,218)],'#3a2740',False); face(p,128,120,11,15,'#c99a50',2,14); return p.done()
def cactus(n):
	p = pad(170,250,30+n,(86,240,44,8)); g = ['#4f9a56','#3f8a5c'][n]
	for q in ([[(80,170),(36,164),(34,112)],[(90,140),(132,136),(136,84)]],[[(84,190),(128,186),(130,140)]])[n]: p.limb(q,20,g)
	p.limb([(84,240),(86,160),(84,44)],34,g)
	for x in (76,92): p.line([(x,40),(x+2,140),(x,232)],2.8,dark(g))
	for x,y in ((70,90),(98,120),(72,170),(98,200)): p.line([(x-5,y-5),(x,y),(x+5,y-5)],2.6)
	if n==0: face(p,86,72,10,12,'#3f7d48',4,10)
	else:
		for k in range(5): p.shape(ell(86+15*cos(k*1.257),26+13*sin(k*1.257),9),'#f0a13c',lw=3)
		p.shape(ell(86,26,7),'#ffe27a',lw=2.6)
	return p.done()
def camel():
	p = pad(230,200,7,(116,190,84,8)); c = '#d3a262'
	for x in (70,92,146,166): p.limb([(x,130),(x-2,188)],9,c)
	p.shape([(46,120),(66,82),(96,52),(122,84),(146,50),(178,88),(188,126),(150,146),(80,146)],c); p.limb([(56,116),(34,110),(36,60)],20,c)
	p.shape(ell(34,48,30,19,-8),c); face(p,38,42,8,10,'#b98a4e',1); p.line([(10,54),(26,58)],3.4)
	p.shape([(86,74),(156,70),(160,104),(84,106)],'#b0484c',False); p.line([(84,90),(158,88)],4,'#ffd75a',False); return p.done()
def bones():
	p = pad(200,150,9,(100,138,80,8)); b = '#efe6cf'
	for k in range(4): p.limb([(76+k*26,138),(66+k*28,84),(92+k*27,50+k*8)],7,b)
	p.shape([(12,96),(30,60),(66,60),(78,90),(66,116),(26,122)],b); p.shape(ell(34,86,8,10),p.ink,lw=0); p.shape(ell(56,84,8,10),p.ink,lw=0)
	for x in (30,42,54): p.line([(x,108),(x+1,120)],3)
	p.limb([(28,64),(8,46),(8,24)],7,b); p.limb([(62,62),(78,42),(76,20)],7,b); return p.done()
def dry():
	p = pad(120,100,10)
	for x0,x1,y in ((52,18,40),(56,44,14),(62,76,20),(66,104,46)): p.line([(60,92),(x0,66),(x1,y)],5,'#a8743c')
	return p.done()

# --- lava ---
def volcano():
	p = pad(480,300,12); r = '#5b4664'
	p.shape([(8,298),(90,200),(150,96),(196,40),(290,40),(336,100),(396,200),(472,298)],r); p.shape([(286,46),(334,102),(392,202),(464,294),(330,294),(300,160)],'#443350',lw=0)
	p.shape([(188,44),(240,30),(298,44),(306,84),(290,92),(280,70),(268,130),(252,134),(246,82),(230,72),(222,166),(206,168),(202,96),(190,80)],'#ff8a2e'); p.shape(ell(242,42,44,9),'#ffd65c',lw=0)
	face(p,240,206,19,27,'#4a3856',3,30); return flat(p.done(),288)
def spire(n):
	p = pad(170,250,14+n,(86,240,60,9)); c = ['#5b4664','#4d3d5c'][n]
	p.shape([[(22,240),(38,150),(58,96),(76,20),(98,72),(118,130),(150,240)],[(20,240),(30,170),(70,128),(84,66),(106,60),(124,150),(148,186),(152,240)]][n],c,False)
	for q in ([(80,60),(74,110),(88,150)],[(112,140),(104,190)]): p.line(q,3.4,dark(c))
	p.line([(54,240),(66,208),(58,184),(72,160)],5.5,'#ff8a2e'); 
	if n: face(p,90,112,10,13,dark(c,.2),5,10)
	return p.done()
def pot():
	p = pad(200,190,17,(100,178,70,9))
	for x,c in ((60,'#ff8a2e'),(100,'#ffd65c'),(140,'#ff8a2e')): p.shape([(x-18,176),(x-14,152),(x,128),(x+15,154),(x+18,176)],c)
	p.shape([(34,78),(166,78),(156,140),(100,158),(44,140)],'#3b3c58'); p.shape(ell(100,76,70,16),'#e0503c'); p.shape(ell(74,56,20,22),'#93b35c'); face(p,74,52,8,10,'#7c994c',2,7)
	p.limb([(128,70),(152,22)],6,'#a8794c'); return p.done()
def smoke():
	p = pad(300,150,18); p.shape([(18,120),(24,84),(62,74),(84,38),(134,30),(172,50),(222,42),(254,78),(284,104),(270,132),(150,140)],'#8d7d9c'); p.line([(80,98),(110,88),(140,98)],4,'#6b5c7e'); p.line([(176,92),(206,82),(232,94)],4,'#6b5c7e'); return p.done()
def coal():
	p = pad(120,100,19); p.shape([(16,92),(26,58),(56,40),(90,56),(106,92)],'#4a3a58',False); p.line([(40,90),(52,70),(48,56)],5,'#ff8a2e'); p.line([(76,90),(72,72),(86,64)],5,'#ff8a2e'); return p.done()

# --- city ---
def tower(n):
	p = pad(230,290,20+n); c = ['#7a5a9a','#a35d73','#4f6fa0','#c08a55'][n]; h = [40,96,14,120][n]
	p.shape([(26,288),(24,h),(204,h+[10,-6,4,8][n]),(202,288)],c,False); p.shape([(158,h+4),(204,h+6),(202,286),(160,286)],dark(c,.25),False,lw=0)
	if n==0: p.shape([(70,h),(72,h-26),(120,h-26),(122,h)],dark(c,.3),False)
	if n==2: p.limb([(112,h),(112,2)],4,'#5d6784')
	if n==1:
		p.shape([(60,h-6),(64,h-66),(118,h-66),(122,h-6)],'#a8794c',False); p.shape([(54,h-64),(90,h-92),(128,h-64)],'#6b4a44',False); p.line([(62,h-36),(120,h-36)],3)
	r = p.rng
	for y in range(h+22,262,38):
		for x in (42,82,122,162):
			lit = r.random()
			p.shape([(x,y),(x+20,y-1),(x+21,y+22),(x,y+23)],'#ffd75a' if lit<.5 else '#2e3157' if lit<.9 else '#8fd8e8',False,lw=3.4)
	return p.done()
def billboard():
	p = pad(300,220,25)
	for x in (80,220): p.limb([(x,216),(x,130)],9,'#5d6784')
	p.shape([(14,20),(286,14),(288,138),(12,142)],'#241f45',False); p.shape([(26,32),(274,26),(276,126),(24,130)],'#ff7f9d',False,lw=3)
	letter(p,'NOODLES',150,42,30,'#fff3df',None,6); p.shape([(96,92),(204,90),(190,120),(110,122)],'#f6f0da'); 
	for x in (120,142,164): p.line([(x,94),(x+8,84),(x-4,76)],4.4,'#ffd75a')
	return p.done()
def pigeon():
	p = pad(160,150,26,(80,140,46,7)); c = '#8d93ad'
	for x in (70,92): p.line([(x,116),(x-2,138),(x-12,140)],5,'#e58a4e',False)
	p.shape([(30,92),(52,58),(92,60),(126,84),(152,92),(120,116),(70,122)],c); p.shape(ell(52,48,24,27),'#6d7aa6'); face(p,50,42,8,10,'#59648c',1); p.shape([(26,48),(10,54),(28,60)],'#f0a13c',False,lw=3.4)
	p.line([(80,84),(104,96),(126,92)],4); return p.done()
def vent():
	p = pad(170,140,27,(86,130,70,7)); p.shape([(18,130),(20,46),(150,42),(152,130)],'#a9adc2',False); p.shape(ell(70,88,33),'#4a4f6c'); 
	for k in range(4): a = k*pi/2+.4; p.line([(70,88),(70+27*cos(a),88+27*sin(a))],8,'#8d93ad',False)
	for y in (66,82,98): p.line([(116,y),(140,y)],4,smooth=False)
	return p.done()
def bin_():
	p = pad(120,130,28,(60,122,42,6)); p.shape([(24,122),(18,44),(102,42),(96,122)],'#7f8aa0',False); p.shape([(12,46),(20,30),(100,28),(108,44)],'#a9b2c6',False)
	for x in (40,60,80): p.line([(x,58),(x+1,110)],3.4,smooth=False)
	p.lid = '#5b5470'; p.shape(ell(60,30,22,14,0,12,180,360),'#5b5470'); eyes(p,60,28,6,8,0,2); return p.done()

# --- moon ---
def earth():
	p = pad(190,190,30); p.shape(ell(95,95,80),'#4d8fd0')
	p.shape([(34,66),(66,34),(104,40),(98,72),(72,80),(62,108),(40,96)],'#5fae62',lw=3); p.shape([(116,112),(152,92),(164,112),(140,150),(112,146)],'#5fae62',lw=3); face(p,98,88,13,18,'#3f78b4',1,14); return p.done()
def ridge():
	p = pad(480,170,31); p.shape([(8,168),(46,104),(120,84),(160,48),(216,60),(268,38),(330,66),(400,82),(472,168)],'#8a86b0')
	for x,y,r in ((130,120,22),(250,92,28),(356,124,20),(210,140,14)): p.shape(ell(x,y,r,r*.5),'#6c6894',lw=3.4)
	return flat(p.done(),160)
def lander():
	p = pad(230,240,32,(116,228,86,9))
	for a,b in (((82,150),(34,226)),((150,150),(200,226)),((116,156),(116,226))): p.limb([a,b],7,'#c9a24e')
	p.shape([(52,102),(180,100),(192,150),(150,170),(82,170),(42,150)],'#d9a441',False); p.shape([(70,104),(76,44),(116,22),(158,44),(164,102)],'#e8e6f0'); p.shape(ell(116,70,24),'#8fd8e8'); face(p,116,68,8,10,'#6cb3c4',2)
	p.line([(150,40),(176,8)],5); p.shape(ell(178,8,6),'#d95d4e',lw=3); return p.done()
def dome():
	p = pad(300,190,33,(150,178,130,8)); p.shape(ell(150,176,122,150,0,14,180,360),'#a9d8e6'); 
	p.shape([(84,176),(88,122),(130,118),(134,176)],'#b9655f',False); p.shape([(76,124),(108,92),(144,122)],'#8c3b4b',False); p.limb([(196,176),(196,128)],9,'#6b4a44'); p.shape(ell(196,112,30,28),'#2f7d4c')
	p.line([(60,120),(84,72),(120,44)],7,'#f4fbff'); p.shape(box(16,168,268,16),'#c9c6dc',False); return p.done()
def spacesheep():
	p = pad(190,180,34,(100,168,58,9))
	for x in (66,84,118,134): p.limb([(x,132),(x,166)],6,'#2c2745')
	p.shape([(100+cos(a*pi/9)*(54+(5 if a%2 else -5)),100+sin(a*pi/9)*(38+(5 if a%2 else -5))) for a in range(18)],'#efe6cf'); p.shape(ell(46,80,32),'#bfe6f2'); p.shape(ell(46,84,18,21,12),'#544a6b',lw=3.4); p.lid = '#443b59'; eyes(p,45,80,6,8,0,1); p.line([(26,72),(30,62),(40,54)],4,'#ffffff'); return p.done()
def pebble():
	p = pad(120,100,35); p.shape([(14,92),(24,62),(54,46),(92,58),(108,92)],'#8a86b0'); p.shape(ell(58,72,13,7),'#6c6894',lw=2.8); return p.done()

# --- ice ---
def berg(n):
	p = pad(300,260,40+n); c = '#cfe9f5'
	p.shape([[(12,258),(60,150),(96,120),(128,24),(168,70),(196,140),(250,170),(288,258)],[(12,258),(40,180),(84,100),(120,116),(176,20),(226,110),(262,190),(288,258)]][n],c,False)
	p.shape([[(130,28),(166,72),(194,142),(248,172),(284,254),(180,254),(150,150)],[(178,24),(224,112),(260,192),(284,254),(200,254),(190,120)]][n],'#8fb9d8',False,lw=0)
	if n: face(p,130,176,13,18,'#a9d0e4',4,18)
	return flat(p.done(),250)
def igloo():
	p = pad(270,190,43,(134,178,120,8)); p.shape(ell(134,178,112,140,0,14,180,360),'#e8f5fb')
	for y,w in ((140,104),(100,88),(66,58)): p.line([(134-w,y),(134,y-5),(134+w,y)],3.2,'#7fa9c9')
	for x,y in ((80,140),(180,140),(110,100),(160,100),(134,64)): p.line([(x,y),(x+2,y+34)],3.2,'#7fa9c9',False)
	p.shape([(100,180),(102,138),(134,120),(166,138),(168,180)],'#2b4a78'); p.lid = '#3b6296'; eyes(p,134,154,8,11,0,2); return p.done()
def snowman():
	p = pad(170,220,44,(86,210,52,8)); p.shape(ell(86,162,48,46),'#f4f8fb'); p.shape(ell(86,90,35,33),'#f4f8fb')
	p.limb([(46,146),(12,116)],5,'#6b4a44'); p.limb([(126,146),(160,120)],5,'#6b4a44'); face(p,86,82,9,12,'#c9dbe8',1); p.shape([(88,94),(124,100),(88,106)],'#f0873c',False,lw=3.4)
	p.shape([(56,118),(116,116),(120,132),(56,134)],'#d95d4e'); p.shape([(106,126),(122,124),(126,164),(110,166)],'#d95d4e',False)
	p.shape([(58,26),(64,2),(110,0),(114,24)],'#5a4a78',False)if 0 else p.shape([(54,66),(56,40),(86,26),(118,40),(118,64),(86,56)],'#8d93ad'); return p.done()
def penguin():
	p = pad(150,170,45,(75,160,42,7)); p.shape([(34,154),(30,90),(48,34),(76,18),(104,34),(120,90),(116,154)],'#2e3157'); p.shape([(48,152),(46,100),(74,76),(104,100),(102,152)],'#f4f0e0',lw=3.4)
	face(p,76,54,10,13,'#454a78',2); p.shape([(64,68),(76,82),(90,68)],'#f0a13c',False,lw=3.4); p.limb([(32,96),(14,126)],8,'#2e3157'); p.limb([(118,96),(138,124)],8,'#2e3157')
	for x in (56,92): p.shape(ell(x,158,16,7),'#f0a13c',lw=3.4)
	return p.done()
def snowpine():
	p = pad(170,250,46,(86,240,42,8)); p.limb([(84,244),(86,200)],13,'#6b4a44')
	for k,(w,y) in enumerate(((66,206),(54,156),(38,104))):
		p.shape([(86-w,y),(84+k*5,y-82),(86+w,y+6),(84,y+12)],['#2d6f73','#36807f','#42938c'][k],False); p.shape([(86-w*.5,y-38),(84+k*5,y-80),(86+w*.5,y-36),(100,y-44),(86,y-32),(70,y-46)],'#f4f8fb',False,lw=3)
	return p.done()
def drift():
	p = pad(120,100,47); p.shape([(10,92),(26,66),(56,52),(90,62),(112,92)],'#f4f8fb'); p.line([(40,80),(60,74),(78,80)],3,'#9fc2da'); return p.done()

# --- bog ---
def shroom(n):
	p = pad(260,290,50+n,(130,280,56,9)); c = ['#d9484a','#8a62c4','#e09a3c'][n]; t = [92,120,70][n]
	p.shape([(100,280),(108,200),(102,t+40),(158,t+40),(154,200),(164,280)],'#e8d9b8'); p.shape([(14,t+48),(36,t-14),(90,t-58),(140,t-64),(200,t-44),(238,t+2),(248,t+50),(130,t+66)],c)
	for x,y,r in ((74,t-6,16),(134,t-30,20),(190,t+4,17),(112,t+26,11),(216,t+34,10),(44,t+30,9)): p.shape(ell(x,y,r,r*.8),'#fff6e0',lw=3)
	p.lid = '#cdbb95'; eyes(p,130,t+100,11,15,0,n+1); p.line([(114,t+126),(148,t+122)],4); return p.done()
def hut():
	p = pad(250,290,54,(124,280,90,9)); 
	for x in (84,164): p.limb([(x,220),(x-6,256),(x-22,276)],9,'#e09a3c')
	p.shape([(50,226),(44,128),(196,122),(202,230)],'#8b6f66',False); p.shape([(16,138),(80,60),(150,14),(178,60),(234,128)],'#4b6b45'); p.shape([(98,228),(98,168),(142,166),(144,228)],'#54407a',False)
	for x in (60,158): p.shape(box(x,150,28,28),'#ffd75a',False,lw=4); p.line([(x+14,150),(x+14,178)],2.6,smooth=False)
	return p.done()
def mound():
	p = pad(480,170,55); p.shape([(8,168),(50,104),(110,96),(150,52),(230,40),(300,56),(350,42),(410,90),(472,168)],'#2f6b46')
	r = p.rng
	for _ in range(16): x = r.uniform(80,400); y = r.uniform(90,150); p.line([(x-6,y-7),(x-2,y),(x,y-10),(x+3,y),(x+8,y-7)],2.8,'#1f4d35',False)
	return flat(p.done(),160)
def frog():
	p = pad(190,150,56,(96,138,74,8)); p.shape(ell(96,128,78,14),'#3f8a5c'); p.shape([(40,122),(48,70),(96,54),(146,70),(152,122),(96,132)],'#7fae4a')
	for x in (66,126): p.shape(ell(x,52,19),'#7fae4a')
	p.lid = '#688f3c'; eyes(p,96,52,13,30,0,1); p.line([(56,92),(96,102),(138,90)],4.6); return p.done()
def reed():
	p = pad(120,130,57)
	for x,y in ((34,30),(60,10),(86,36)): p.line([(60,124),(x+4,80),(x,y+22)],5,'#4f7d3c'); p.shape(ell(x,y+16,7,17),'#7a5238',lw=3)
	return p.done()

SIGNS = {
 'dunes':[('FREE SAND','#d9a25a','#5a2f3a'),('CAMEL WASH','#e9c98a','#8c3b4b'),('WARM WATER','#a86a4a','#fff0d0'),('SUN REPAIRS','#f0bd5c','#5a2f3a')],
 'lava':[('HOT TOAST','#6a4c6a','#ffd08a'),('NO SMOKING','#4d3a58','#ff9a4a'),('ASH TRAYS','#8a5a62','#ffe8c8'),('SLOW LAVA','#c8603c','#2c1c38')],
 'city':[('LATE BUS','#3f4d78','#ffd75a'),('LOUD PIPES','#a35d73','#f6f0da'),('RENT DUE','#c9a24e','#241f45'),('PIGEON BANK','#6d7aa6','#f6f0da')],
 'moon':[('NO AIR','#8a86b0','#241f45'),('CHEESE MINE','#e0c15c','#4a3f78'),('LOST SOCKS','#6c6894','#f0ecff'),('QUIET PLOTS','#b5b1d2','#4a3f78')],
 'ice':[('USED ICE','#9cc9e0','#2b4a78'),('COLD SOUP','#e8f2f6','#c25a4c'),('SNOW TO GO','#6fa3c6','#f6fbff'),('NUMB TOES','#c4dfec','#2b4a78')],
 'bog':[('MUD PIES','#7a5a40','#f0dfae'),('FROG CHOIR','#6f8f4c','#22302a'),('DAMP BEDS','#8a7a98','#f6f0da'),('LOST BOOTS','#b98a4e','#3a2a3c')]}
def sign(where,n):
	import art
	art.BOARDS[1][0] = SIGNS[where][n]
	return board(1,0).resize((378,84),Image.LANCZOS)

if __name__=='__main__':
	art = dict(dune=dune(),pyramid=pyramid(),cactus0=cactus(0),cactus1=cactus(1),camel=camel(),bones=bones(),dry=dry(),
		volcano=volcano(),spire0=spire(0),spire1=spire(1),pot=pot(),smoke=smoke(),coal=coal(),
		billboard=billboard(),pigeon=pigeon(),vent=vent(),bin=bin_(),earth=earth(),ridge=ridge(),lander=lander(),dome=dome(),spacesheep=spacesheep(),pebble=pebble(),
		berg0=berg(0),berg1=berg(1),igloo=igloo(),snowman=snowman(),penguin=penguin(),snowpine=snowpine(),drift=drift(),
		hut=hut(),mound=mound(),frog=frog(),reed=reed())
	art |= {f'tower{n}':tower(n) for n in range(4)}|{f'shroom{n}':shroom(n) for n in range(3)}
	art |= {f'{w}{n}':sign(w,n) for w in SIGNS for n in range(4)}
	im = Image.new('RGBA',(2048,2048),(0,0,0,0)); rects = {}; x = y = 8; row = 0
	for k,a in sorted(art.items(),key=lambda q:-q[1].height):
		if x+a.width+8>2048: x = 8; y += row+8; row = 0
		im.paste(a,(x,y)); rects[k] = (x,y,a.width,a.height); x += (a.width+15)//8*8; row = max(row,(a.height+7)//8*8)
	assert y+row<=2048,y+row
	im.save(HERE/'worlds.png',optimize=True); print('worlds',y+row,len(art))
	(HERE/'worlds_atlas.gd').write_text('# Written by worlds.py: where each drawing sits in worlds.png (2048 x 2048).\nconst RECT = {'+','.join(f'"{k}":Rect2({a},{b},{c},{d})' for k,(a,b,c,d) in rects.items())+'}\n',newline='\n')
