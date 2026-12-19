"""Draws the crowd, props and boards of the three looks: python art.py (needs Pillow).
Writes brawl.png, oddball.png, rowdy.png and atlas.gd next to this file."""
from pathlib import Path
from math import sin,cos,pi,hypot,radians
import random,sys
from PIL import Image,ImageDraw,ImageChops
S = 3
HERE = Path(__file__).parent

def rgb(c,k=0.0):
	"""k < 0 darkens toward blue ink, k > 0 lightens."""
	c = c.lstrip('#'); v = [int(c[i:i+2],16) for i in (0,2,4)]
	t = (255,252,235) if k>0 else (22,16,48)
	return tuple(round(a+(b-a)*abs(k)) for a,b in zip(v,t))+(255,)

def curve(pts,closed=True,n=9):
	out = []; m = len(pts)
	for i in range(m if closed else m-1):
		g = (lambda j:pts[j%m]) if closed else (lambda j:pts[max(0,min(m-1,j))])
		a,b,c,d = g(i-1),g(i),g(i+1),g(i+2)
		for k in range(n):
			t = k/n
			out.append(tuple(.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t**3) for q in (0,1)))
	if not closed: out.append(tuple(pts[-1]))
	return out

def ell(x,y,rx,ry=None,rot=0,n=14,lo=0,hi=360):
	ry = ry or rx; r = radians(rot); full = hi-lo>=360
	out = []
	for i in range(n if full else n+1):
		a = radians(lo+(hi-lo)*i/n)
		u,v = cos(a)*rx,sin(a)*ry
		out.append((x+u*cos(r)-v*sin(r),y+u*sin(r)+v*cos(r)))
	return out

def box(x,y,w,h): return [(x,y),(x+w,y),(x+w,y+h),(x,y+h)]

class Pad:
	def __init__(s,w,h,look=0,seed=1):
		s.w,s.h,s.look = w,h,look
		s.im = Image.new('RGBA',(w*S,h*S),(0,0,0,0))
		s.rng = random.Random(seed)
		s.lw = [5.4,4.2,4.6][look]; s.ink = ['#0d0f1c','#15122b','#3a1d4d'][look]
		s.shade = [.34,.0,.2][look]; s.wob = [.6,1.7,0][look]
		s.tf = lambda x,y:(x,y)
	def lean(s,deg,cx,cy,sx=1,sy=1):
		r = radians(deg)
		def f(x,y):
			u,v = (x-cx)*sx,(y-cy)*sy
			return cx+u*cos(r)-v*sin(r),cy+u*sin(r)+v*cos(r)
		s.tf = f
	def pts(s,pts,smooth,closed=True):
		xs,ys = [a for a,_ in pts],[b for _,b in pts]
		j = min(s.wob,.06*max(max(xs)-min(xs),max(ys)-min(ys)))
		p = [s.tf(x+s.rng.uniform(-j,j),y+s.rng.uniform(-j,j)) for x,y in pts]
		p = curve(p,closed) if smooth else p
		return [(x*S,y*S) for x,y in p]
	def shape(s,pts,fill,smooth=True,lw=None,shade=None,k=None,gloss=False):
		p = s.pts(pts,smooth)
		m = Image.new('L',s.im.size,0); ImageDraw.Draw(m).polygon(p,fill=255)
		s.im.paste(rgb(fill),(0,0),m)
		xs,ys = [a for a,_ in p],[b for _,b in p]
		size = max(max(xs)-min(xs),max(ys)-min(ys))
		sh = s.shade if shade is None else shade
		if sh:
			d = round((k or .13)*size)
			cut = ImageChops.subtract(m,ImageChops.offset(m,-d,-round(d*.8)))
			s.im.paste(rgb(fill,-sh),(0,0),cut)
			d = round(.05*size)
			if s.look==0 and d>2:
				rim = ImageChops.subtract(m,ImageChops.offset(m,round(d*.8),d))
				s.im.paste(rgb(fill,.28),(0,0),rim)
		if gloss:
			x,y,w,h = min(xs),min(ys),max(xs)-min(xs),max(ys)-min(ys)
			g = Image.new('L',s.im.size,0)
			ImageDraw.Draw(g).polygon([(a*S,b*S) for a,b in ell((x+w*.3)/S,(y+h*.22)/S,w*.17/S,h*.1/S,-24)],fill=255)
			s.im.paste(rgb(fill,.65),(0,0),ImageChops.multiply(g,m))
		s.path(p,s.lw if lw is None else lw,s.ink,True)
	def path(s,p,lw,col,closed=False,taper=0.0):
		if not lw: return
		d = ImageDraw.Draw(s.im); c = rgb(col)
		cx,cy = sum(a for a,_ in p)/len(p),sum(b for _,b in p)/len(p)
		span = max(1,max(hypot(a-cx,b-cy) for a,b in p))
		q = p+[p[0]] if closed else p
		n = max(1,len(q)-1)
		for i in range(len(q)-1):
			(x0,y0),(x1,y1) = q[i],q[i+1]
			m = max(1,int(hypot(x1-x0,y1-y0)/2.2))
			for t in range(m+1):
				x,y = x0+(x1-x0)*t/m,y0+(y1-y0)*t/m
				r = lw*S*.5
				if closed and s.look!=2: r *= 1+.33*((x-cx)+(y-cy))/span/1.4
				if taper: r *= 1-taper*abs((i+t/m)/n*2-1)
				d.ellipse((x-r,y-r,x+r,y+r),fill=c)
	def line(s,pts,lw=None,col=None,smooth=True,taper=0.0):
		s.path(s.pts(pts,smooth,False),lw or s.lw,col or s.ink,False,taper)
	def limb(s,pts,w,col):
		p = s.pts(pts,True,False)
		s.path(p,w+s.lw*1.7,s.ink); s.path(p,w,col)
	def ground(s,x,y,rx,ry):
		m = Image.new('L',s.im.size,0); ImageDraw.Draw(m).ellipse([q*S for q in (x-rx,y-ry,x+rx,y+ry)],fill=95)
		s.im.paste(rgb(s.ink)[:3]+(95,),(0,0),m)
	def done(s): return s.im.resize((s.w,s.h),Image.LANCZOS)

# --- lettering, drawn from strokes on a 4 x 6 grid ---
G = {k:[[tuple(map(float,q.split(','))) for q in l.split()] for l in v.split('|')] for k,v in {
'A':'0,6 1.7,0 2.3,0 4,6|.8,4 3.2,4','B':'0,3 0,0 2.8,0 3.7,.8 3.7,2.2 2.8,3 0,3 0,6 3,6 4,5.2 4,3.8 2.8,3','C':'4,1.2 3,0 1,0 0,1 0,5 1,6 3,6 4,4.8',
'D':'0,0 0,6 2.7,6 4,4.7 4,1.3 2.7,0 0,0','E':'4,0 0,0 0,6 4,6|0,3 3.2,3','F':'4,0 0,0 0,6|0,3 3.2,3','G':'4,1.2 3,0 1,0 0,1 0,5 1,6 3,6 4,5 4,3.3 2.4,3.3',
'H':'0,0 0,6|4,0 4,6|0,3 4,3','I':'1,0 1,6','J':'3.6,0 3.6,5 2.7,6 1,6 0,4.8','K':'0,0 0,6|4,0 0,3.3|1.2,2.5 4,6','L':'0,0 0,6 3.7,6',
'M':'0,6 0,0 2.2,3.4 4.4,0 4.4,6','N':'0,6 0,0 4,6 4,0','O':'1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0','P':'0,6 0,0 3,0 4,1 4,2.6 3,3.5 0,3.5',
'Q':'1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0|2.5,4.2 4.2,6.4','R':'0,6 0,0 3,0 4,1 4,2.3 3,3.2 0,3.2|2,3.2 4,6','S':'4,1.1 3,0 1,0 0,1 0,2 1,2.9 3,3.2 4,4 4,5 3,6 1,6 0,4.9',
'T':'0,0 4.2,0|2.1,0 2.1,6','U':'0,0 0,5 1,6 3,6 4,5 4,0','V':'0,0 2,6 4,0','W':'0,0 1,6 2.4,2 3.8,6 4.8,0','X':'0,0 4,6|4,0 0,6','Y':'0,0 2,3 4,0|2,3 2,6',
'Z':'0,0 4,0 0,6 4,6','&':'4,6 .8,1.6 1,.4 2,0 2.8,.8 2.6,1.8 .2,3.8 .2,5.2 1.4,6 2.6,5.6 4,3.4',"'":'.8,0 .5,1.4','!':'.8,0 .8,3.8|.8,5.8 .8,6','?':'0,1 1,0 3,0 4,1 4,2.2 2,3.4 2,4|2,5.8 2,6',
'-':'.4,3 2.8,3','.':'.6,5.9 .6,6','0':'1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0','1':'.4,1 1.6,0 1.6,6','2':'0,1 1,0 3,0 4,1 4,2.2 0,6 4,6','%':'1,.4 1,1.4|3.2,4.6 3.2,5.6|4,0 0,6'}.items()}
def adv(ch): return 2.2 if ch==' ' else max(x for l in G[ch] for x,_ in l)+(0 if ch in "I'!." else 0)+1.75
def width(t,u): return (sum(map(adv,t))-1.75)*u
def letter(p,t,x,y,h,col,edge=None,w=None,ew=None,slant=0):
	"""Text centred on x, with its top at y and its height h."""
	u = h/6; w = w or u*1.25; r = p.rng; x -= width(t,u)/2
	runs = []
	for ch in t:
		if ch!=' ':
			dy = r.uniform(-1,1)*h*[0,.09,.05][p.look]; a = r.uniform(-1,1)*[0,.1,.05][p.look]; sc = 1+r.uniform(-1,1)*[0,.1,0][p.look]
			for l in G[ch]:
				runs.append([(x+(q*cos(a)-v*sin(a))*u*sc+slant*(h-v*u),y+dy+(v*cos(a)+q*sin(a))*u*sc) for q,v in l])
		x += adv(ch)*u
	for width_,c in ([(w+(ew or p.lw)*2,edge)] if edge else [])+[(w,col)]:
		for l in runs: p.path([(a*S,b*S) for a,b in l],width_,c)

# --- fans ---
TEAM = [dict(shirt='#f2b21a',trim='#1f2c5c',soft='#ffd95a'),dict(shirt='#dd3340',trim='#fff3df',soft='#ff7468')]
KINDS = ['cyclops','crow','goat','fish','mushroom','rabbit','slug','turnip','croc','shag']
SKIN = [['#8d6bc4','#39476e','#cdbb98','#3f9c9a','#e6cfa6','#b3a2a8','#7fae48','#c25a8c','#4f9a55','#a4693c'],
	['#9b86c9','#34406b','#d9cba2','#5fa8a0','#ead8a8','#c9b3ac','#93b35c','#b8638f','#5f9c62','#b08550'],
	['#b48cf0','#5b7de0','#fff0cf','#45d0cf','#ffe6c4','#ffb7cf','#9be05c','#f77fb5','#55cf7e','#f09a55']]

def eyes(p,x,y,r,gap,pose,seed):
	k = p.look
	for i,t in enumerate([-1,1] if gap else [0]):
		ex = x+t*gap
		if k==0:
			p.shape(ell(ex,y,r,r*.95),'#fff8e6',lw=3.2,shade=0)
			p.shape(ell(ex+r*.2,y+r*.15,r*.28),p.ink,lw=0,shade=0)
			if pose==0 or t==0: p.line([(ex-r*1.25,y-r*(.75 if t<0 else .3 if t else .6)),(ex+r*1.25,y-r*(.3 if t<0 else .75 if t else .6))],5.2,smooth=False)
			else: p.line([(ex-r,y-r*1.5),(ex,y-r*1.9),(ex+r,y-r*1.5)],4.4)
		elif k==1:
			q = r*(1.18 if (i+seed)%2 else .86)
			p.shape(ell(ex,y,q),'#f6f0da',lw=2.8)
			p.shape(ell(ex+q*.28,y+q*.22,q*.22),p.ink,lw=0)
			if seed%3: p.shape([(ex-q*1.05,y-q*.05),(ex-q*.8,y-q*.85),(ex,y-q*1.12),(ex+q*.8,y-q*.85),(ex+q*1.05,y-q*.05)],p.lid,False,lw=2.6)
		else:
			if pose and t and seed%2:
				p.line([(ex-r*.8,y+r*.3),(ex,y-r*.6),(ex+r*.8,y+r*.3)],4.4)
			else:
				p.shape(ell(ex,y,r*.72,r*.98),'#33204a',lw=0,shade=0)
				p.shape(ell(ex-r*.2,y-r*.4,r*.28),'#ffffff',lw=0,shade=0)
				p.shape(ell(ex+r*.2,y+r*.42,r*.14),'#ffffff',lw=0,shade=0)

def mouth(p,x,y,w,pose,seed):
	k = p.look
	if k==1:
		if pose and seed%2: p.shape(ell(x,y+2,w*.26,w*.34),'#5b1f38',lw=3)
		elif seed%3==0: p.line([(x-w*.6,y),(x+w*.5,y+2)],3.2,smooth=False); p.shape(box(x-w*.1,y+1,w*.22,w*.26),'#f6f0da',False,lw=2)
		else: p.line([(x-w*.6,y+1),(x+w*.6,y-1)],3.4,smooth=False)
	elif pose:
		d = w*(1.0 if k==0 else .95)
		p.shape([(x-w*.8,y-2),(x,y+(0 if k else -3)),(x+w*.8,y-2),(x+w*.62,y+d*.7),(x,y+d),(x-w*.62,y+d*.7)],'#6d1226',lw=3.6,shade=0)
		p.shape(ell(x+1,y+d*.72,w*.36,w*.2),'#f0616e',lw=0,shade=0)
		p.shape([(x-w*.62,y+1),(x+w*.62,y+1),(x+w*.52,y+w*.24),(x-w*.52,y+w*.24)],'#fff8e6',False,lw=0,shade=0)
	elif k==0:
		if seed%2:
			p.shape([(x-w*.6,y+5),(x-w*.4,y-3),(x+w*.4,y-3),(x+w*.6,y+5),(x,y+6)],'#fff8e6',lw=3.2,shade=0)
			for q in (-.25,0,.25): p.line([(x+q*w,y-2),(x+q*w,y+6)],1.6,smooth=False)
		else: p.line([(x-w*.6,y+5),(x-w*.2,y),(x+w*.6,y+3)],4)
	else: p.line([(x-w*.6,y-2),(x,y+w*.36),(x+w*.6,y-2)],4.2)

def fan(look,kind,team,pose):
	i = KINDS.index(kind); p = Pad(160,200,look,i*7+team*3+look*50+pose); r = random.Random(i*31+look*7+team)
	T = TEAM[team]; skin = SKIN[look][i]; p.lid = '#%02x%02x%02x'%rgb(skin,-.18)[:3]
	shirt,trim = T['shirt'],T['trim']
	tall = [1,[1.08,.92,1.15,.9,1.02,.95,1.0,1.02,.9,1.1][i],.96][look]; wide = [1.04,[.85,1.1,.8,1.2,.95,.85,1,.8,1.15,1.05][i],1.12][look]
	lean = [r.uniform(-3,3),r.uniform(-8,8),r.uniform(-3,3)][look]
	bw = [33,24,34][look]; hy = [76,72,78][look]
	p.lean(lean,80,190)
	# legs
	for t in (-1,1):
		p.limb([(80+t*13,160),(80+t*14,186)],[11,7,13][look],['#2b3050','#3a3358','#5966b8'][look] if team else ['#252c52','#35406b','#4b62b5'][look])
		p.shape(ell(80+t*17,189,12,6.5),p.ink,lw=2,shade=0)
	up = [(80-bw-17,94,80-bw-14,40),(80+bw+17,94,80+bw+14,44)]
	if look==1 and pose: up = [(80-bw-15,104,80-bw-26,60),(80+bw+18,98,80+bw+12,34)] if i%2 else [(80-bw-19,118,80-bw-30,118),(80+bw+19,118,80+bw+30,118)]
	def arms():
		for n,t in enumerate((-1,1)):
			sh = (80+t*(bw-7),118)
			if pose:
				ex,ey,hx,hh = up[n]
				p.limb([sh,(ex,ey+6),(hx,hh)],[14,9,15][look],shirt); end = (hx,hh-5)
			else:
				end = (80+t*(bw+9),156+(t*i)%5) if look!=2 else (80+t*(bw+13),144)
				p.limb([sh,(80+t*(bw+10),134),end],[14,9,15][look],shirt)
			p.shape(ell(*end,[10,7.5,10.5][look]),skin,lw=3.6)
			if pose and look==0: p.line([(end[0]-5,end[1]+1),(end[0]+5,end[1]+1)],2.2)
	if kind=='shag': pass
	if not pose: arms()
	# torso
	b = bw
	p.shape([(80-b*.62,108),(80,104),(80+b*.62,108),(80+b*.98,126),(80+b*(.9 if look!=2 else 1.1),164),(80,170),(80-b*(.9 if look!=2 else 1.1),164),(80-b*.98,126)],shirt,k=.2,gloss=look==2)
	mark = (i+team)%3
	if mark==0: p.line([(80-b*.8,146),(80,150),(80+b*.8,146)],9,trim)
	elif mark==1: p.shape(ell(80,142,9),trim,lw=2.6,shade=0)
	else:
		for q in (-.45,0,.45): p.line([(80+b*q,122),(80+b*q*1.1,163)],5,trim)
	p.lean(lean*1.6,80,110,wide,tall)
	h = hy+6
	R = 33
	if kind=='cyclops':
		p.shape([(72,h-30),(78,h-58),(90,h-30)],'#f3e3bd',False)
		p.shape(ell(80,h,R,R*.98),skin,gloss=look==2); eyes(p,80,h-5,16,0,pose,i); mouth(p,80,h+17,20,pose,i+team)
	elif kind=='crow':
		for a in (-14,0,13): p.shape([(80+a-6,h-24),(80+a*1.7,h-50+abs(a)*.5),(80+a+6,h-24)],skin,False)
		p.shape(ell(80,h,R*.96,R),skin,gloss=look==2); eyes(p,80,h-8,11,14,pose,i)
		o = 12 if pose and look!=1 else 3
		p.shape([(66,h+8),(80,h+o+14),(94,h+8)],'#c65a1c',False,lw=3.4); p.shape([(62,h+5),(80,h-2),(98,h+5),(82,h+17)],'#f3952c',False,lw=3.6)
	elif kind=='goat':
		for t in (-1,1): p.shape([(80+t*8,h-24),(80+t*18,h-46),(80+t*40,h-46),(80+t*46,h-24),(80+t*36,h-16),(80+t*33,h-31),(80+t*22,h-30),(80+t*20,h-18)],'#8c765e',lw=3.8); p.shape(ell(80+t*36,h-2,13,6,t*18),skin,lw=3.6)
		p.shape([(70,h+26),(80,h+50),(90,h+26)],'#f5ecd6',False,lw=3.6)
		p.shape([(54,h-22),(80,h-32),(106,h-22),(102,h+12),(94,h+32),(80,h+36),(66,h+32),(58,h+12)],skin,gloss=look==2); eyes(p,80,h-8,10,14,pose,i); mouth(p,80,h+17,15,pose,i)
	elif kind=='fish':
		p.shape([(62,h-24),(80,h-54),(96,h-42),(100,h-22)],'#f08a3c',k=.2)
		for t in (-1,1): p.shape([(80+t*30,h+4),(80+t*54,h-12),(80+t*50,h+6),(80+t*54,h+20),(80+t*30,h+14)],'#f08a3c',False,lw=3.6)
		p.shape(ell(80,h,R*1.05,R*.95),skin,gloss=look==2); eyes(p,80,h-9,12,18,pose,i)
		if pose and look!=1: mouth(p,80,h+10,18,pose,i)
		else: p.shape([(62,h+13),(72,h+7),(80,h+10),(88,h+7),(98,h+13),(80,h+24)],'#e9697d',lw=3.4); p.line([(66,h+14),(80,h+16),(94,h+14)],2.6)
	elif kind=='mushroom':
		p.shape([(58,h-12),(102,h-12),(104,h+20),(80,h+32),(56,h+20)],skin); cap = trim if team==0 else shirt
		p.shape([(34,h-8),(38,h-34),(62,h-54),(98,h-54),(122,h-34),(126,h-8),(80,h-14)],cap,k=.1,gloss=look==2)
		for x,y,q in ((56,h-30,7),(82,h-40,9),(106,h-26,6)): p.shape(ell(x,y,q,q*.85),'#fff5dc',lw=2.6,shade=0)
		eyes(p,80,h+1,9.5,12,pose,i); mouth(p,80,h+16,14,pose,i+team)
	elif kind=='rabbit':
		for t in (-1,1):
			bend = 24 if t>0 and look!=2 else 6
			p.shape([(80+t*7,h-22),(80+t*10,h-62),(80+t*(18+bend*.3),h-74+bend*.3),(80+t*(24+bend),h-56+bend*.6),(80+t*24,h-20)],skin); p.line([(80+t*16,h-26),(80+t*17,h-52)],5,'#e58c9c')
		p.shape(ell(80,h,R*.95,R*.95),skin,gloss=look==2); eyes(p,80,h-6,11,14,pose,i); p.shape(ell(80,h+7,5,3.6),'#d9566f',lw=2.4,shade=0); mouth(p,80,h+15,14,pose,i)
		if not pose: p.shape(box(75,h+16,10,9),'#fff8e6',False,lw=2.4,shade=0)
	elif kind=='slug':
		for t in (-1,1): p.limb([(80+t*10,h-14),(80+t*17,h-44)],9,skin)
		p.shape(ell(80,h+4,R*.95,R*.82),skin,gloss=look==2); eyes(p,80,h-46,11.5,18,pose,i); mouth(p,80,h+6,22,pose,i+1)
		for x,y in ((60,h+12),(101,h+10),(97,h+19)): p.shape(ell(x,y,3),'#5c7d36',lw=0,shade=0)
	elif kind=='turnip':
		for a in (-20,0,20): p.shape([(80,h-26),(80+a-7,h-48),(80+a*1.5,h-66+abs(a)*.4),(80+a+9,h-46)],'#58a845',lw=3.6)
		p.shape([(80,h-33),(108,h-22),(112,h+2),(97,h+26),(80,h+38),(63,h+26),(48,h+2),(52,h-22)],skin,gloss=look==2)
		eyes(p,80,h-6,11,14,pose,i); mouth(p,80,h+12,17,pose,i+team)
	elif kind=='croc':
		for t in (-1,1): p.shape(ell(80+t*17,h-25,13),skin)
		p.shape([(46,h-6),(58,h-26),(102,h-26),(114,h-6),(120,h+18),(80,h+30),(40,h+18)],skin,gloss=look==2)
		eyes(p,80,h-26,9.5,17,pose,i)
		if pose and look!=1: mouth(p,80,h+3,32,pose,i)
		else:
			p.line([(48,h+10),(80,h+14),(112,h+10)],3.6)
			for x in (54,66,80,94,106): p.shape([(x-4.5,h+11),(x+4.5,h+11),(x,h+20)],'#fff8e6',False,lw=2.2,shade=0)
		for t in (-1,1): p.shape(ell(80+t*8,h-5,2.4),p.ink,lw=0,shade=0)
	else:
		n = 17; p.shape([(80+cos(a*pi/n)*(R*1.02+(8 if a%2 else -2)),h+sin(a*pi/n)*(R+(8 if a%2 else -2))) for a in range(2*n)],skin,look==2,gloss=look==2)
		p.shape(ell(80,h+3,21,20),'#e6c79a',lw=3.2); eyes(p,80,h-4,9.5,10,pose,i); p.shape(ell(80,h+5,5,4),p.ink,lw=0,shade=0); mouth(p,80,h+13,12,pose,i)
	if look==2:
		for t in (-1,1): p.shape(ell(80+t*23,h+9,5.5,3.6),'#ff8fa6',lw=0,shade=0)
	# team hats and scarves
	if kind in ('cyclops','shag','croc') and (team+look)%2==0 and kind!='croc' and kind!='cyclops':
		p.shape([(50,h-18),(54,h-44),(80,h-54),(106,h-44),(110,h-18),(80,h-24)],shirt,k=.16); p.line([(50,h-18),(80,h-24),(110,h-18)],9,trim); p.shape(ell(80,h-56,8),trim,lw=3.4)
	p.lean(lean,80,190)
	if (i+look)%2==0 and kind!='goat':
		p.limb([(80-b*.55,111),(80,118),(80+b*.55,111)],10,trim)
		p.limb([(80+10,118),(80+14,140)],9,trim); p.line([(80+9,130),(80+18,129)],4,shirt)
	if pose: arms()
	return p.done()

# --- props ---
def flag(look,team):
	p = Pad(150,230,look,team+5); T = TEAM[team]; a,b = T['shirt'],T['trim']
	p.limb([(16,224),(16 if look!=1 else 24,10)],6,['#707a94','#a8794c','#ffffff'][look])
	w = [(20,14),(60,22),(100,12),(142,22),(136,56),(142,92),(100,84),(60,94),(20,86)]
	p.shape(w,a,smooth=look!=0,k=.12)
	if look==0: p.line([(26,80),(134,26)],15,b)
	elif look==1: p.shape(ell(80,53,20),b,lw=3); p.shape(ell(80,53,5),a,lw=0)
	else:
		for x in (56,104): p.line([(x,22),(x,84)],13,b)
	p.shape(ell(16 if look!=1 else 24,9,7),b)
	return p.done()

def lamp():
	p = Pad(220,200,0,3)
	p.limb([(110,196),(110,110)],15,'#5d6784')
	p.shape([(14,18),(206,18),(198,122),(22,122)],'#333b55',False)
	for y in (44,94):
		for x in (48,90,132,174): p.shape(ell(x,y,18),'#fff6c9',lw=4,shade=.12)
		for x in (48,90,132,174): p.shape(ell(x-4,y-5,7),'#ffffff',lw=0,shade=0)
	return p.done()

def drum():
	p = Pad(150,110,0,3)
	p.shape(box(16,34,118,56),'#dd3340',False); p.shape(ell(75,90,59,14),'#b3222f',lw=0,shade=0); p.line(ell(75,90,59,14,0,10,0,180),5)
	for x in (32,60,90,118): p.line([(x,46),(x+12,96)],3.4,'#f2c93c',False)
	p.shape(ell(75,34,59,16),'#f6edd5'); p.line([(60,30),(104,8)],5,'#8a5a30',False); p.line([(88,32),(130,14)],5,'#8a5a30',False)
	return p.done()

def speaker():
	p = Pad(120,150,0,9)
	p.shape(box(14,12,92,130),'#5a6588',False); p.shape(ell(60,96,32),'#222a40'); p.shape(ell(60,96,13),'#7d88a6',lw=3); p.shape(ell(60,40,18),'#222a40'); p.shape(ell(60,40,6),'#7d88a6',lw=3)
	return p.done()

def seat():
	p = Pad(110,130,0,4)
	p.limb([(55,100),(55,124)],9,'#5d6784')
	p.shape([(22,20),(55,8),(88,20),(90,72),(55,82),(20,72)],'#a3283a'); p.shape([(16,76),(55,70),(94,76),(98,98),(55,108),(12,98)],'#c93546')
	return p.done()

def moon():
	p = Pad(190,190,1,5); p.ink = '#15122b'
	p.shape(ell(95,95,78,80),'#e9e6d2'); 
	for x,y,r in ((60,60,11),(128,50,7),(134,128,13),(88,146,6)): p.shape(ell(x,y,r,r*.85),'#c9c6bd',lw=2.4)
	p.lid = '#cfccbe'; eyes(p,92,88,13,19,0,1); p.line([(78,116),(108,113)],4)
	return p.done()

def lantern():
	p = Pad(110,260,1,12); p.ground(52,250,30,7)
	p.limb([(52,250),(56,150),(50,60)],8,'#6b4a44'); p.limb([(50,64),(70,44),(84,60)],6,'#6b4a44')
	p.shape([(66,68),(102,66),(98,112),(72,114)],'#ffd75a',False); p.shape([(62,70),(84,50),(106,66)],'#3f4d78',False); p.line([(85,70),(85,112)],2.6,smooth=False)
	return p.done()

def balls(look):
	p = Pad(220,130,look,6); p.ground(110,116,96,10)
	c = [('#f6edd5','#f6edd5','#f2c230'),('#f6f0da','#d95d4e','#f6f0da'),('#ff7fa8','#ffd23f','#4cc9f0')][look]
	for (x,y,r),q in zip(((52,88,30),(168,90,28),(110,82,37)),c):
		p.shape(ell(x,y,r),q,gloss=look==2)
		if look==2:
			for a in (-1,1): p.line([(x+a*r*.1,y-r*.9),(x+a*r*.55,y),(x+a*r*.1,y+r*.9)],4)
		else:
			p.shape([(x+cos(k*2*pi/5-1.2)*r*.36,y+sin(k*2*pi/5-1.2)*r*.36) for k in range(5)],p.ink,False,lw=0,shade=0)
			for k in range(5): a = k*2*pi/5-1.2; p.line([(x+cos(a)*r*.3,y+sin(a)*r*.3),(x+cos(a)*r*.9,y+sin(a)*r*.9)],3,smooth=False)
	return p.done()

def house(n):
	p = Pad(230,290,1,n+20); p.ground(125,276,92,12)
	wall = ['#d8c9a0','#b9655f','#7f9fb5','#c9a24e'][n]; roof = ['#8c3b4b','#3f4d78','#6a4a7a','#37605e'][n]
	L = [(70,60,30,8),(50,40,-14,-6),(82,30,16,10),(46,50,-10,12)][n]
	x0,x1 = 50,180; top = 130-[16,0,22,-10][n]; s = L[2]
	if n!=2: p.shape([(150,top-10),(152,top-74),(176,top-70),(172,top+4)],'#8b6f66',False); p.shape([(146,top-70),(147,top-82),(181,top-78),(180,top-66)],roof,False,lw=3.6)
	p.shape([(x0,278),(x0-s*.4,top),(x1+s*.5,top+L[3]),(x1,280)],wall,False)
	p.shape([(x0-28,top+10),(x0+50+s,top-76-n*8),(x0+84+s,top-72-n*8),(x1+30,top+14+L[3])],roof,False)
	for k in range(3): p.line([(x0+6+k*42,top-8-(k==1)*26),(x0+22+k*42,top-4-(k==1)*26)],3,'#%02x%02x%02x'%rgb(roof,-.35)[:3],False)
	p.shape([(100,280),(98,214),(136,210),(138,280)],['#5b4a3c','#e7c25a','#b9655f','#54407a'][n],False); p.shape(ell(129,248,3.4),'#f5e6b0',lw=2)
	for wx,wy in [((68,160),(146,166)),((64,168),(150,150)),((70,130),(142,148)),((66,170),(148,176))][n]:
		p.shape([(wx,wy),(wx+24,wy-4),(wx+26,wy+25),(wx+1,wy+27)],'#ffd75a' if (n+wx)%3 else '#2e3157',False,lw=4); p.line([(wx+12,wy),(wx+13,wy+24)],2.6,smooth=False); p.line([(wx,wy+12),(wx+25,wy+11)],2.6,smooth=False)
	if n==2: p.shape(ell(106,92,14),'#ffd75a',lw=4); p.line([(92,92),(120,92)],2.6); p.line([(106,78),(106,106)],2.6)
	return p.done()

def tree(look,n):
	if look==1:
		p = Pad(170,250,1,n+40); p.ground(92,240,42,9)
		if n==0:
			p.limb([(84,244),(78,190),(90,130)],13,'#6b4a44'); p.shape(ell(88,84,62,66,0,12),'#2f7d4c')
			for x,y in ((60,60),(102,50),(120,96),(74,112),(92,82)): p.line([(x-8,y),(x,y+6),(x+8,y)],3.4,'#1d5a3b')
		elif n==1:
			p.limb([(88,244),(84,180),(80,110)],13,'#6b4a44')
			for pts in ([(84,170),(50,130),(44,84)],[(82,140),(116,104),(120,54)],[(80,112),(76,60),(90,26)],[(116,104),(146,92)],[(50,130),(22,122)]): p.limb(pts,7,'#6b4a44')
			p.shape(ell(44,78,9),'#d95d4e',lw=3.4); p.shape(ell(122,48,9),'#d95d4e',lw=3.4)
		else:
			p.limb([(84,244),(86,200)],13,'#6b4a44')
			for k,(w,y) in enumerate(((66,206),(54,156),(38,104))): p.shape([(86-w,y),(84+k*5,y-82),(86+w,y+6),(84,y+12)],['#1f6a50','#277c57','#31905c'][k],False)
		return p.done()
	p = Pad(190,230,2,n+60); p.ground(102,218,52,10); g = ['#3dbb6c','#ff9cc2','#58cfae'][n]
	p.limb([(95,222),(95,150)],20,'#b5764a')
	if n==2: p.shape([(95,10),(134,50),(150,110),(126,164),(95,172),(64,164),(40,110),(56,50)],g,k=.14,gloss=True)
	else:
		p.shape([(95+cos(a*pi/7)*(74+(8 if a%2 else -4)),88+sin(a*pi/7)*(70+(8 if a%2 else -4))) for a in range(14)],g,k=.14,gloss=True)
		for x,y in ((66,106),(116,62),(128,112),(90,132)): p.shape(ell(x,y,8),'#ffffff' if n else '#ffd84d',lw=0,shade=0)
	return p.done()

def hill():
	p = Pad(480,170,1,8)
	p.shape([(8,168),(40,96),(120,36),(230,14),(340,34),(430,92),(472,168)],'#226846')
	r = p.rng
	for _ in range(26):
		x = r.uniform(70,410); y = r.uniform(60,150)
		if y>36+abs(x-236)*.32: p.line([(x-6,y-7),(x-2,y),(x,y-9),(x+3,y),(x+8,y-7)],2.8,'#174d35',False)
	im = p.done(); ImageDraw.Draw(im).rectangle((0,160,480,170),fill=(0,0,0,0)); return im

def odd(n):
	p = Pad(190,170,1,n+70); n<3 and p.ground(100,158,58,9)
	if n==0: # a sheep, not impressed
		for x in (66,84,118,134): p.limb([(x,126),(x,160)],6,'#2c2745')
		p.shape([(100+cos(a*pi/9)*(54+(5 if a%2 else -5)),92+sin(a*pi/9)*(38+(5 if a%2 else -5))) for a in range(18)],'#efe6cf')
		p.shape(ell(44,84,21,25,12),'#544a6b'); p.lid = '#443b59'; eyes(p,42,80,7,9,0,1); mouth(p,42,98,11,0,1)
	elif n==1: # scarecrow with a bucket
		p.limb([(96,164),(94,60)],7,'#a8794c'); p.limb([(40,86),(150,78)],7,'#a8794c')
		p.shape([(62,76),(128,72),(134,128),(98,118),(60,132)],'#8a5f9e',False); p.shape(ell(95,48,24,26),'#e3c98a'); p.lid = '#cdb274'; eyes(p,95,44,7,10,0,2); p.line([(84,60),(106,58)],3)
		p.shape([(60,28),(130,24),(122,14),(112,12),(110,2),(82,2),(80,14),(66,18)],'#6b4a44',False)
	elif n==2: # bathtub
		p.shape([(24,70),(166,66),(150,134),(44,138)],'#e8e2d0'); p.line([(20,70),(170,66)],10,'#f6f0da')
		p.shape(ell(58,146,8),'#c9a24e'); p.shape(ell(138,144,8),'#c9a24e')
		p.shape(ell(98,44,24,27),'#93b35c'); p.lid = '#7c994c'; eyes(p,98,38,9,12,0,1); p.line([(86,56),(110,54)],3.2)
		p.shape(box(22,60,148,9),'#f6f0da',False,lw=3.4)
	else: # tuft
		p.shape([(60,160),(50,120),(76,140),(84,96),(100,138),(124,110),(124,160)],'#2a7a4e',False)
	return p.done()

def happy(n):
	if n<2:
		p = Pad(300,170,2,n+80); p.ink = '#7fb4ea'; p.lw = 5
		q = [[(20,140),(16,104),(50,84),(64,44),(112,26),(156,40),(190,28),(232,56),(244,88),(282,104),(280,142),(150,152)],[(24,130),(34,92),(80,84),(112,50),(168,52),(194,84),(250,80),(276,112),(260,138),(140,146)]][n]
		p.shape(q,'#ffffff',shade=.1,k=.08); return p.done()
	p = Pad(190,240,2,n+80)
	if n==2: # balloons
		for x,y,c in ((56,70,'#ff5d73'),(128,58,'#ffd23f'),(94,104,'#4cc9f0')): p.line([(x,y+30),(96,232)],3);
		for x,y,c in ((56,70,'#ff5d73'),(128,58,'#ffd23f'),(94,104,'#4cc9f0')): p.shape(ell(x,y,31,37),c,gloss=True); p.shape([(x-6,y+43),(x,y+35),(x+6,y+43)],c,False,lw=3.4)
	elif n==3: # ice cream stand
		p.shape(box(34,132,122,92),'#fff1d8',False); p.shape(box(34,178,122,22),'#ff9cc2',False,lw=3.4,shade=0)
		for k in range(5): p.shape([(20+k*30,84),(50+k*30,84),(50+k*30,128),(35+k*30,140),(20+k*30,128)],'#ff5d73' if k%2==0 else '#ffffff',False)
		p.shape([(72,78),(95,120),(118,78)],'#e7a75a',False); p.shape(ell(95,58,28),'#ffb7cf',gloss=True); p.shape(ell(95,28,18),'#fff1b8',gloss=True); p.shape(ell(96,8,6),'#ff5d73',lw=3)
	else: # parasol
		p.limb([(95,232),(95,90)],8,'#ffffff')
		for k,c in enumerate(('#ffd23f','#ffffff','#ff7fa8','#ffffff','#4cc9f0')): p.shape([(95,20),(10+k*34,96),(27+k*34,106),(44+k*34,96)],c,False,lw=3.8)
	return p.done()

def board(look,n):
	text,bg,fg = BOARDS[look][n]
	p = Pad(504,112,look,n+100); p.wob = 0
	p.im.paste(rgb(bg),(0,0,504*S,112*S)); d = ImageDraw.Draw(p.im)
	r = p.rng; size = min(62 if look else 64,6*440/(width(text,1)+1.2))
	if look==0:
		d.polygon([(a*S,b*S) for a,b in ((0,0),(44,0),(14,112),(0,112))],fill=rgb(fg)); d.polygon([(a*S,b*S) for a,b in ((504,112),(460,112),(490,0),(504,0))],fill=rgb(fg))
		letter(p,text,252-size*.12,56-size/2,size,fg,'#fff3df' if fg in ('#1d2140','#15162a') else '#0d0f1c',size*.21,5.5,.22)
	elif look==1:
		for k in range(1,3): p.line([(0,k*37+r.uniform(-3,3)),(250,k*37+r.uniform(-3,3)),(504,k*37+r.uniform(-3,3))],2.6,'#%02x%02x%02x'%rgb(bg,-.35)[:3])
		for x in (14,490):
			for y in (18,94): p.shape(ell(x,y,4),'#4a3b46',lw=0)
		letter(p,text,252,56-size/2,size*.96,fg,None,size*.17)
	else:
		for k in range(12): d.ellipse([q*S for q in (k*46-12,-14,k*46+12,10)],fill=rgb(bg,.4))
		letter(p,text,252,58-size/2,size*.92,fg,'#3a1d4d',size*.2,6)
	return p.done()

BOARDS = [
	[('MILD PANIC INSURANCE','#f2c230','#1d2140'),('BRICK SOUP','#b92c3a','#fff3df'),('SOGGY CHIPS','#e8e4d4','#c22f3c'),('LEFT SOCK CO.','#23305e','#ffd34a'),
	 ('USED ICE','#2c8f9c','#fff3df'),('ELBOW GREASE','#1a1c2b','#6fe0c0'),('GRAVEL SNACKS','#5a6078','#fff3df'),('DENTED VANS','#df7426','#15162a')],
	[('EGG RENTAL','#cdb98a','#8c2f45'),('QUIET TRUMPETS','#7f9fb5','#241f45'),('A SHED','#b9655f','#f6f0da'),('SECOND HAND SOUP','#d8c9a0','#2c5b4b'),
	 ('MOIST BREAD','#8aa070','#241f45'),('SORRY CAKES','#e0c15c','#5a2f63'),('ONE SHOE','#a58ab8','#241f45'),('FOG & SONS','#5f6f94','#f6f0da')],
	[('WOBBLE JELLY','#ff7fa8','#ffffff'),('NAP SODA','#4cc9f0','#ffffff'),('ALMOST PIZZA','#ffd23f','#ff5d73'),('SQUARE EGGS','#7be0a4','#ffffff'),
	 ('SOCK JAM','#b48cf0','#fff1b8'),('HUG TAXI','#ff8f4d','#ffffff'),('BUTTER PHONE','#fff1d8','#ff7fa8'),('ZOOM PEAS','#49c97a','#fff1b8')]]

def build(look):
	out = {}
	for t in (0,1):
		for k in KINDS:
			a = out[f'{k}{t}'] = Image.new('RGBA',(320,200)) # at rest, then arms up
			for q in (0,1): a.paste(fan(look,k,t,q),(q*160,0))
	for t in (0,1): out[f'flag{t}'] = flag(look,t)
	out['balls'] = balls(look)
	if look==0: out |= dict(seat=seat(),lamp=lamp(),drum=drum(),speaker=speaker())
	if look==1: out |= {f'house{n}':house(n) for n in range(4)}|{f'tree{n}':tree(1,n) for n in range(3)}|{f'odd{n}':odd(n) for n in range(4)}|dict(hill=hill(),moon=moon(),lantern=lantern())
	if look==2: out |= {f'tree{n}':tree(2,n) for n in range(3)}|{f'happy{n}':happy(n) for n in range(5)}
	for n in range(8): out[f'board{n}'] = board(look,n)
	return out

def pack(art,name):
	im = Image.new('RGBA',(2048,2048),(0,0,0,0)); rects = {}; x = y = 8; row = 0
	for k,a in sorted(art.items(),key=lambda q:-q[1].height):
		if x+a.width+8>2048: x = 8; y += row+8; row = 0
		im.paste(a,(x,y)); rects[k] = (x,y,a.width,a.height); x += (a.width+8+7)//8*8; row = max(row,(a.height+7)//8*8)
	used = (y+row+8+255)//256*256
	assert used<=1792,used; im = im.crop((0,0,2048,1792))
	im.save(HERE/f'{name}.png',optimize=True); print(name,y+row)
	return rects

if __name__=='__main__':
	todo = [int(a) for a in sys.argv[1:]] or [0,1,2]
	names = ['brawl','oddball','rowdy']
	txt = '# Written by art.py: where each drawing sits in the atlases.\nconst RECT = [\n'
	import concurrent.futures as cf
	with cf.ProcessPoolExecutor(3) as ex: arts = list(ex.map(build,range(3)))
	for i in range(3):
		r = pack(arts[i],names[i])
		txt += '\t{'+','.join(f'"{k}":Rect2({a},{b},{c},{d})' for k,(a,b,c,d) in r.items())+'},\n'
	(HERE/'atlas.gd').write_text(txt+']\n',newline='\n')
