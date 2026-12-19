shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// UV is in metres, so the mesh size is the same on every side of the goal.
uniform vec3 cord : source_color = vec3(1);
uniform vec3 ink : source_color = vec3(0.05,0.06,0.15);
uniform bool diamond = false;
uniform float strength = 0.9;

float grid(vec2 p,float w) {
	vec2 d = abs(fract(p/.5)-.5)*.5;
	d = .25-d;
	vec2 aa = fwidth(p);
	vec2 m = 1.0-smoothstep(w-aa*.7,w+aa*.7,d);
	return max(m.x,m.y);
}

void fragment() {
	vec2 p = UV;
	if (diamond) { p = vec2(p.x+p.y,p.x-p.y)*.7071; }
	float a = grid(p,.032);
	float b = grid(p-vec2(.03,-.03),.06);
	ALBEDO = mix(ink,cord,a);
	ALPHA = max(a,b*.5)*strength*COLOR.a;
}
