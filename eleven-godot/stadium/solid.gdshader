shader_type spatial;
render_mode unshaded, cull_back;
// Flat cartoon light in bands. Vertex alpha 0 marks ink, which takes no light.
uniform vec3 shade : source_color = vec3(0.1,0.1,0.25);
uniform float depth = 0.45;
uniform float gloss = 0.0;
varying vec3 n;

void vertex() {
	n = NORMAL;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (COLOR.a > .5) {
		vec3 m = normalize(n);
		float l = dot(m,normalize(vec3(-.38,.85,.42)));
		float band = smoothstep(.5,.54,l)*.6+smoothstep(.02,.06,l)*.4;
		c = mix(mix(c,shade,depth),c,band);
		float spot = smoothstep(.945,.955,dot(m,normalize(vec3(-.3,.85,.3))));
		c = mix(c,vec3(1),spot*gloss);
	}
	ALBEDO = c;
}
