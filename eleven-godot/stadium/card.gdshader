shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Drawn cards that always face the camera: fans, flags, trees, houses, clouds.
// COLOR is the atlas rectangle in pixels / 2048. INSTANCE_CUSTOM is phase, kind, flip, light.
// Kinds: 0 still, 1 fan, 2 flag, 3 sways, 4 drifts, 5 knocked loose.
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D extra : source_color, filter_linear_mipmap; // the other grounds, kinds from 10 up
uniform vec3 haze : source_color = vec3(.5);
uniform bool hazy = false; // away: light fades a card into the air, not into the dark
uniform float cheer = 0.0;
uniform int look = 0;
uniform vec3 dark : source_color = vec3(0.05,0.06,0.15);
// The living stadium, set from the weather by stadium.gd: how hard the gusts blow, whether
// the crowd wave runs, and how strong the sweeping floodlights are.
uniform float gusts = .35;
uniform float wave = 1.0;
uniform float shine = 1.0;
varying flat float light;
varying vec2 uv;
varying flat float sheet;
varying vec3 spot;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	int kind = int(INSTANCE_CUSTOM.y+.5);
	sheet = kind >= 10 ? 1.0 : 0.0;
	kind = kind >= 10 ? kind-10 : kind;
	vec4 r = COLOR*2048.0;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec2 p = VERTEX.xy; // x -.5 to .5, y 0 to 1
	float t = TIME;
	vec2 cell = vec2(INSTANCE_CUSTOM.z > 0.5 ? 1.0-UV.x : UV.x,UV.y);
	vec2 move = vec2(0);
	vec3 world = MODEL_MATRIX[3].xyz;
	spot = world;
	// A gust: one wave of wind that rolls across the whole ground, so neighbours move together.
	float gust = gusts*smoothstep(.6,1.7,sin(world.x*.11-t*(1.0+.9*gusts))+sin(world.z*.08-t*1.05+1.3));
	// The wave: a crest that runs round the stands, one lap every ten seconds.
	float crest = wave*smoothstep(.82,1.0,sin(atan(world.x,world.z+8.0)*1.0-t*.63));
	if (kind == 1) {
		r.z *= .5;
		float rate = look == 1 ? 3.0 : (look == 2 ? 7.0 : 6.0);
		float wild = clamp((cheer*1.35-fract(phase*7.31))*4.0,0.0,1.0);
		float beat = t*rate*(.85+.3*fract(phase*3.7))+phase*40.0;
		float hop = abs(sin(beat));
		float lazy = look == 2 ? .16 : .0;
		if (look == 1) { hop = step(.55,hop)*.7; }
		bool up = wild > .3 && (look == 0 || sin(beat*.5+phase*9.0) > -.75);
		// Someone always has something to shout about.
		if (fract(t*.07+phase*5.0) > .955) { up = true; }
		if (up || crest > .4) { r.x += r.z; }
		move.y = hop*max(wild*.3,lazy*.5)+crest*.32;
		float breathe = sin(t*2.1+phase*50.0)*(look == 1 ? .012 : .025);
		p.y *= 1.0+breathe-(1.0-hop)*wild*.07;
		p.x *= 1.0-breathe+(1.0-hop)*wild*.06;
		p.x += p.y*sin(t*1.3+phase*60.0)*(look == 1 ? .02 : .045);
		p.x += p.y*gust*.09;
	} else if (kind == 2) {
		float a = cell.x;
		p.y += sin(t*5.0+phase*20.0-a*6.0)*a*.045*step(.4,p.y);
		p.x += p.y*sin(t*(1.6+cheer*3.0+gust*4.0)+phase*30.0)*(.05+.12*cheer+.14*gust);
		p.y += sin(t*9.0+phase*20.0-a*8.0)*a*.05*gust*step(.4,p.y);
	} else if (kind == 3) {
		p.x += p.y*p.y*(sin(t*1.1+phase*30.0)*.035+gust*.1);
	} else if (kind == 5) { // a corner flag knocked loose: light is how far it has turned
		vec2 q = p*size;
		float a = INSTANCE_CUSTOM.w;
		p = vec2(q.x*cos(a)-q.y*sin(a),q.x*sin(a)+q.y*cos(a))/size;
	} else if (kind == 4) {
		move.x = sin(t*.16+phase*30.0)*.35;
	}
	uv = (r.xy+cell*r.zw)/vec2(2048.0,sheet > .5 ? 2048.0 : 1792.0);
	light = kind == 5 ? 1.0 : INSTANCE_CUSTOM.w;
	vec4 foot = VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0);
	foot.xy += (p+move)*size;
	POSITION = PROJECTION_MATRIX*foot;
}

void fragment() {
	vec4 c = sheet > .5 ? texture(extra,uv,-.6) : texture(atlas,uv,-.6);
	ALBEDO = hazy ? mix(haze,c.rgb,light) : mix(dark*(.35+dot(c.rgb,vec3(.5))),c.rgb,light);
	// Two floodlight beams sweep across the stands, in hard painted steps, not a soft glow.
	float s = sin(spot.x*.05-TIME*.55)+sin(spot.x*.031+TIME*.4+2.0);
	ALBEDO *= 1.0+shine*(.28*step(1.55,s)+.14*step(1.25,s));
	ALPHA = c.a;
}
