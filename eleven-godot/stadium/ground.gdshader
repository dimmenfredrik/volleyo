shader_type spatial;
render_mode unshaded, cull_disabled;
// Grass, pitch lines, the ground around it and, past the edge of the hill, the sky.
uniform int look = 0;
uniform vec2 pitch = vec2(23,35);
uniform float kx = 1.28;
uniform float quay = 0.0; // 1 on the final's quay: concrete slabs for grass, wet cobbles outside
// The living pitch, set from the weather by stadium.gd: cloud shadows, wind in the grass and
// slow strokes of light.
// The other grounds (stadium/worlds.gd): 1 sand, 2 lava rock, 3 court, 4 moon, 5 ice, 6 bog.
uniform int world = 0;
uniform float stars = 1.0;
uniform float air = 1.0;
uniform float lamps = 1.0;
uniform vec4 spots[6]; // centre and radii of the ovals with a rule, see run/venues.gd
uniform float clouds = .5;
uniform float gusts = .35;
uniform float shine = 1.0;
uniform vec3 grass_a : source_color;
uniform vec3 grass_b : source_color;
uniform vec3 apron : source_color;
uniform vec3 outer : source_color;
uniform vec3 chalk : source_color;
uniform vec3 ink : source_color;
uniform vec3 sky_a : source_color;
uniform vec3 sky_b : source_color;
uniform vec3 sky_c : source_color;
varying vec3 at;

float hash(vec2 p) {
	p = fract(p*vec2(.1031,.1030));
	p += dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x*7.13);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float box(vec2 p,vec2 b) {
	vec2 d = abs(p)-b;
	return length(max(d,0.0))+min(max(d.x,d.y),0.0);
}
float seg(vec2 p,vec2 a,vec2 b) {
	vec2 u = p-a, v = b-a;
	return length(u-v*clamp(dot(u,v)/dot(v,v),0.0,1.0));
}

// Distance to the nearest pitch line, in metres.
float lines(vec2 q) {
	vec2 a = abs(q);
	float inside = box(q,pitch);
	float d = abs(inside);
	d = min(d,max(a.y,a.x-pitch.x));
	d = min(d,abs(length(q)-5.4*kx));
	d = min(d,length(q)-.2);
	vec2 spot = vec2(q.x,a.y-(pitch.y-7.0));
	d = min(d,length(spot)-.2);
	if (spot.y < 0.0 && abs(atan(spot.x,-spot.y)) < .79) { d = min(d,abs(length(spot)-4.3)); }
	if (inside < 0.0) {
		d = min(d,abs(length(a-pitch)-1.1));
		vec2 e = vec2(q.x,a.y-pitch.y);
		d = min(d,abs(box(e,vec2(11.0,10.0))));
		d = min(d,abs(box(e,vec2(7.0,3.9))));
	}
	return d;
}

// Small v shaped blades. Returns coverage, and which kind in .y.
vec2 tufts(vec2 p,float cell,float odds,float size) {
	vec2 i = floor(p/cell);
	float h = hash(i);
	if (h > odds) { return vec2(0); }
	vec2 c = (i+vec2(.3+.4*hash(i+7.0),.35+.3*hash(i+3.0)))*cell;
	vec2 l = (p-c)/size;
	float d = min(seg(l,vec2(0,.3),vec2(-.34,-.4)),min(seg(l,vec2(0,.3),vec2(.04,-.62)),seg(l,vec2(0,.3),vec2(.4,-.3))));
	float aa = fwidth(p.y)/size;
	return vec2(1.0-smoothstep(.08-aa*.4,.08+aa,d),step(.5,hash(i+11.0)));
}

// How far outside the nearest spot this is, in shares of its radius. Below 0 is inside.
float spot(vec2 p) {
	float d = 9.0;
	for (int i = 0; i < 6; i++) { d = min(d,length((p-spots[i].xy)/max(spots[i].zw,vec2(.01)))-1.0); }
	return d;
}

// Distance to the edges between uneven stones, and the stone's own number in .y.
vec2 stones(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = 9.0, b = 9.0, id = 0.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x),float(y));
		float h = hash(i+g+3.0);
		float d = length(g+vec2(h,hash(i+g+17.0))*.8+.1-f);
		if (d < a) { b = a; a = d; id = h; } else { b = min(b,d); }
	} }
	return vec2(b-a,id);
}

// Round craters: shade in the hole, light on the rim.
float craters(vec2 p,float cell,float odds) {
	vec2 i = floor(p/cell);
	if (hash(i+5.0) > odds) { return 0.0; }
	float r = .16+.2*hash(i+9.0);
	vec2 l = p/cell-i-.5;
	float d = length(l)/r, e = length(l-vec2(-.03,-.04))/r;
	float aa = fwidth(p.y)/cell/r;
	return (1.0-smoothstep(1.12-aa,1.12+aa,d))*smoothstep(1.0-aa,1.0+aa,d)*.6-(1.0-smoothstep(.98-aa,.98+aa,e))*(1.0-smoothstep(1.0-aa,1.0+aa,d));
}

// What the grass is made of on the other grounds.
vec3 floor_of(vec3 c,vec2 p,float aa,float blot,bool inside) {
	if (world == 1) {
		float r = sin(p.y*2.6+sin(p.x*.33)*2.2+noise(p*.3)*5.0);
		c *= 1.0-.09*smoothstep(.55,.8,r)*smoothstep(.45,.6,noise(p*.22+9.0));
	} else if (world == 2) {
		vec2 s = stones(p*(inside ? .27 : .4));
		c *= .93+.14*s.y;
		c = mix(c,c*.62,1.0-smoothstep(.03,.05+aa*.3,s.x));
		if (inside) {
			// The hot cracks: the stones themselves glow at the seams.
			float d = spot(p)+(noise(p*1.4)-.5)*.3;
			vec2 q = stones(p*.75);
			float beat = .85+.15*sin(TIME*2.0+p.x*.3);
			float on = 1.0-smoothstep(-.05,.02,d);
			c = mix(c,vec3(.36,.13,.14),on*.8);
			c = mix(c,vec3(1.0,.42,.12)*beat,on*(1.0-smoothstep(.16,.2+aa,q.x)));
			c = mix(c,vec3(1.0,.8,.32),on*(1.0-smoothstep(.05,.08+aa,q.x)));
		} else {
			float s2 = stones(p*.17+4.0).x;
			c = mix(c,vec3(1.0,.5,.16),1.0-smoothstep(.025,.035+aa*.2,s2));
		}
	} else if (world == 3) {
		if (inside) {
			vec2 e = vec2(p.x,abs(p.y)-pitch.y);
			c = mix(c,apron,(1.0-smoothstep(-aa,aa,box(e,vec2(11.0,10.0))))*step(e.y,0.0));
			c *= 1.0+.05*(noise(p*3.0)-.5);
		} else {
			vec2 t = p/vec2(3.4,3.4);
			vec2 g = (.5-abs(fract(t)-.5))*3.4;
			c *= .95+.1*hash(floor(t));
			c = mix(c,c*.72,1.0-smoothstep(.05,.07+aa,min(g.x,g.y)));
		}
	} else if (world == 4) {
		float k = craters(p,6.5,.42)+.8*craters(p+31.0,2.6,.3);
		c *= 1.0+.17*k*(inside ? .75 : 1.3);
	} else if (world == 5) {
		float n = noise(p*vec2(.12,.5)+3.0);
		c = mix(c,vec3(.93,.98,1.0),smoothstep(.6,.64,n)*.45);
		// Skate marks: long thin arcs.
		vec2 a = p-vec2(-31.0,9.0), b = p-vec2(37.0,-22.0);
		float s = min(abs(fract(length(a)*.21)-.5)/.21,abs(fract(length(b)*.17)-.5)/.17);
		c = mix(c,vec3(1.0),(1.0-smoothstep(.03,.05+aa,s))*step(.52,noise(p*.13+2.0))*.7);
	} else if (world == 6 && inside) {
		float d = spot(p)+(noise(p*.9)-.5)*.22;
		c = mix(c,c*.72,1.0-smoothstep(.08,.1+aa*.2,d));
		c = mix(c,ink,1.0-smoothstep(.02,.035+aa*.2,d));
		c = mix(c,vec3(.36,.27,.17),1.0-smoothstep(-.03,-.015+aa*.2,d));
		float w = noise(p*vec2(.7,2.4)+vec2(TIME*.12,0));
		c = mix(c,vec3(.47,.38,.24),(1.0-smoothstep(-.18,-.16+aa*.2,d))*smoothstep(.55,.58,w));
		c = mix(c,vec3(.72,.7,.5),(1.0-smoothstep(-.25,-.22,d))*smoothstep(.83,.85,w));
	}
	return c;
}

vec3 sky(vec2 s) {
	vec3 c;
	if (look == 1) {
		float n = noise(s*vec2(5,8))+.5*noise(s*vec2(13,19)+4.0);
		c = mix(sky_a,sky_b,smoothstep(.62,.66,n));
		c = mix(c,sky_c,smoothstep(1.02,1.06,n));
		vec2 g = s*13.0, i = floor(g);
		vec2 o = vec2(hash(i),hash(i+5.0))*.6+.2;
		float r = .05+.1*hash(i+9.0);
		vec2 l = (g-i-o)*vec2(1.25,1.0);
		float twinkle = .85+.15*sin(TIME*2.0+hash(i)*40.0);
		float star = 1.0-smoothstep(r*twinkle,r*twinkle+.03,length(l)+.012*sin(atan(l.y,l.x)*3.0+hash(i)*9.0));
		c = mix(c,vec3(.93,.94,1.0),star*step(1.0-.6*stars,hash(i+21.0))*step(.01,stars));
	} else {
		c = mix(sky_b,sky_a,smoothstep(0.0,.7,s.y));
		float n = noise(s*vec2(3.0,6.0)+vec2(TIME*.02,0))+.4*noise(s*vec2(9,14));
		c = mix(c,sky_c,smoothstep(.86,.9,n));
	}
	return c;
}

void vertex() { at = VERTEX; }

void fragment() {
	vec2 p = at.xz;
	vec2 aa2 = fwidth(p);
	float aa = max(aa2.x,aa2.y);
	vec2 q = p;
	if (look == 1) { q += vec2(sin(p.y*.42+1.0)+.5*sin(p.y*1.13),sin(p.x*.47)+.5*sin(p.x*1.31+2.0))*.11; }
	float edge = box(p,pitch+vec2(1.5,1.6));
	// Mowing stripes, with an edge that shows the blades.
	float len = pitch.y*2.0/16.0;
	float jag = look == 0 ? (hash(vec2(floor(p.x*4.5),3.0))-.5)*.3*abs(fract(p.x*4.5)*2.0-1.0) : (look == 1 ? sin(p.x*.8)*.22+sin(p.x*2.7)*.09 : 0.0);
	float k = (p.y+pitch.y+jag)/len;
	float side = (abs(fract(k*.5)-.5)-.25)*2.0*len;
	float stripe = smoothstep(-aa*.6,aa*.6,side);
	if (look == 2) {
		float m = (abs(fract((p.x+pitch.x)/(pitch.x*2.0/10.0)*.5)-.5)-.25)*2.0*pitch.x*2.0/10.0;
		float v = smoothstep(-aa*.6,aa*.6,m);
		stripe = stripe*.6+v*.4;
	}
	vec3 c = mix(grass_a,grass_b,stripe);
	float blot = noise(p*.33)+.4*noise(p*1.1);
	if (look == 1 && (world == 0 || world == 6)) { c = mix(c,grass_a*.86,smoothstep(1.02,1.05,blot)*.6); }
	if (look == 0) { c *= 1.0-.07*smoothstep(.93,.97,blot); }
	if (world > 0) { c = floor_of(c,p,aa,blot,true); }
	vec2 t = world > 0 && world != 6 ? vec2(0) : tufts(p,look == 1 ? 1.9 : 1.6,look == 2 ? .16 : .3,look == 1 ? .42 : .3);
	c = mix(c,c*(t.y > .5 ? 1.28 : .72),t.x*(look == 2 ? .5 : .75));
	if (look == 1 && (world == 0 || world == 6)) {
		// Bare earth where the keepers stand around.
		float worn = length((vec2(p.x,abs(p.y)-pitch.y+1.2))*vec2(.5,1.0))+blot*.8;
		c = mix(c,apron,(1.0-smoothstep(1.75,1.82,worn))*.75);
	}
	if (quay > .5) {
		vec2 slab = q/vec2(5.75,4.375);
		c = mix(vec3(.27,.31,.35),vec3(.305,.345,.385),hash(floor(slab)+3.0));
		c *= 1.0-.1*smoothstep(.95,1.0,blot);
		vec2 joint = (.5-abs(fract(slab)-.5))*vec2(5.75,4.375);
		c = mix(c,c*.62,1.0-smoothstep(.04,.06+aa,min(joint.x,joint.y)));
	}
	// Outside the lines.
	vec3 o = apron;
	vec2 a = abs(p);
	if (look == 0) {
		o *= 1.0-.12*smoothstep(.95,1.0,blot);
		float kerb = box(p,pitch+vec2(2.5,2.4));
		o = mix(o,outer*(1.0+.25*step(.5,fract(p.y*.125))),smoothstep(-aa,aa,kerb));
		float tape = smoothstep(-aa,aa,(abs(fract((p.x+p.y)*.6)-.5)-.25)/.6);
		o = mix(o,mix(ink,vec3(.93,.72,.16),tape),1.0-smoothstep(.2-aa*.5,.2+aa*.5,abs(kerb+.2)));
		c = mix(c,o,smoothstep(-aa,aa,edge));
		c = mix(c,ink,1.0-smoothstep(.07-aa*.5,.07+aa*.5,abs(edge)));
	} else if (look == 1) {
		vec3 wild = mix(outer,outer*.84,smoothstep(.8,.83,blot));
		if (world > 0) { wild = floor_of(outer,p,aa,blot,false); }
		vec2 u = world > 0 && world != 6 ? vec2(0) : tufts(p,1.7,.4,.55);
		wild = mix(wild,wild*(u.y > .5 ? 1.35 : .65),u.x*.8);
		if (quay > .5) {
			vec2 cob = vec2(p.x+floor(p.y/1.1)*.8,p.y)/vec2(1.6,1.1);
			vec2 gap = (.5-abs(fract(cob)-.5))*vec2(1.6,1.1);
			wild = mix(vec3(.075,.1,.155),vec3(.1,.13,.19),hash(floor(cob)));
			wild = mix(wild,wild*.55,1.0-smoothstep(.06,.08+aa,min(gap.x,gap.y)));
		}
		c = mix(c,wild,smoothstep(-aa,aa,box(p,pitch+vec2(2.3,2.6))+sin(p.x*1.3+p.y)*.12));
	} else {
		float tile = step(.5,fract((p.x+p.y)*.25));
		o = mix(apron,apron*.93,tile);
		vec3 lawn = mix(outer,outer*1.12,smoothstep(.78,.8,blot));
		vec2 u = tufts(p,2.3,.4,.4);
		lawn = mix(lawn,vec3(1.0,.9,.95),u.x*.6);
		o = mix(o,lawn,smoothstep(-aa,aa,box(p,pitch+vec2(5.0,5.4))));
		c = mix(c,o,smoothstep(-aa,aa,edge));
		c = mix(c,ink,(1.0-smoothstep(.06-aa*.5,.06+aa*.5,abs(edge))));
	}
	if (look == 1) {
		// Warm light under the lanterns, which stand by the fence every 18 metres.
		float z = p.y+3.0;
		z -= round(z/18.0)*18.0;
		float glow = length(vec2(a.x-pitch.x-3.4,z*1.1))+(noise(p*1.7)-.5)*.5;
		float lit = (1.0-smoothstep(3.6,3.75,glow))*.5+(1.0-smoothstep(6.2,6.35,glow))*.5;
		c *= mix(vec3(.93,.95,1.02),vec3(1.42,1.22,.86),lit*lamps*step(abs(p.y),pitch.y+3.0));
	}
	// Floodlight pools in steps.
	if (look == 0) {
		float l = 0.0;
		for (int s = -1; s <= 1; s += 2) {
			float z = p.y+7.0;
			z -= round(z/19.0)*19.0;
			l += max(0.0,1.0-length(vec2((p.x-float(s)*9.5)/12.0,z/8.4)));
		}
		l += (noise(p*2.2)-.5)*.035;
		float lit = smoothstep(.04,.08,l)*.4+smoothstep(.3,.34,l)*.35+smoothstep(.58,.62,l)*.25;
		c *= mix(vec3(.68,.74,.92),vec3(1.14,1.12,1.02),lit);
	}
	// Shade under the boards and inside the goals.
	float near = a.y < pitch.y+3.4 || p.y > 0.0 ? pitch.x+2.65-a.x : 9.0;
	c = mix(c,ink,(1.0-smoothstep(.35,.4,abs(near-.2)))*(look == 2 ? .22 : .42));
	c = mix(c,ink,(1.0-smoothstep(-.02,.06,box(vec2(p.x-.25,a.y-pitch.y-1.1),vec2(5.0,1.05))))*(look == 2 ? .22 : .4));
	// Cloud shadows drift over the ground, cut in two flat steps like a painted cel.
	// More cloud, more of the ground in shade; the wind moves them faster.
	float n = noise(p*.045+vec2(TIME*(.2+.3*gusts),TIME*.12))+.5*noise(p*.11-vec2(TIME*.2,0));
	float t0 = 1.2-.5*clouds;
	c *= 1.0-air*step(.01,clouds)*(.14*smoothstep(t0,t0+.04,n)+.08*smoothstep(t0+.16,t0+.2,n));
	// Wind combs the grass: lighter streaks that run with the gusts.
	float comb = noise(vec2(p.x*.09+p.y*.05-TIME*(.4+.8*gusts),p.y*.7-p.x*.2));
	c *= 1.0+.07*air*gusts*smoothstep(.72,.75,comb);
	// Brushed light: broad strokes of paint that slowly slide, so the lit pitch shimmers.
	float stroke = noise(p*vec2(.35,1.9)+vec2(TIME*.06,TIME*.02));
	c *= 1.0+shine*.1*(floor(stroke*4.0)/3.0-.5);
	// Chalk with a faint dark rim, so it reads on every green.
	float d = lines(q);
	float w = look == 1 ? .125+.035*noise(p*3.0) : .12;
	float rim = 1.0-smoothstep(w+.06,w+.1+aa*.6,d);
	float line = 1.0-smoothstep(w-aa*.5,w+aa*.5,d);
	if (look == 1) { line *= .78+.22*step(.28,noise(p*7.0)); }
	c = mix(c,ink,rim*(look == 2 || world == 5 ? .16 : .3));
	c = mix(c,chalk,line);
	if (look > 0) {
		// The ground is the top of a round hill.
		vec2 r = (p-vec2(0,2.0))/(pitch+(look == 1 ? vec2(17.5,20.0) : vec2(22.0,21.0)));
		float lump = world == 3 ? 0.0 : (noise(p*.16)-.5)*(look == 1 ? .07 : .05)+(look == 1 ? noise(p*2.3)*.016 : abs(sin(p.x*.55+p.y*.55))*.022);
		float e = pow(pow(abs(r.x),4.0)+pow(abs(r.y),4.0),.25)+lump-1.0;
		float ae = fwidth(e);
		vec2 s = SCREEN_UV; s.y = 1.0-s.y;
		s = vec2(s.x*1.778,s.y)+CAMERA_POSITION_WORLD.xz*vec2(.0035,-.0035);
		vec3 far = sky(s);
		c = mix(c,c*.72,smoothstep(-.035-ae,-.035+ae,e));
		c = mix(c,far,smoothstep(0.0,ae*1.5,e));
		c = mix(c,ink,1.0-smoothstep(.0045,.0045+ae,abs(e)));
	}
	ALBEDO = c;
}
