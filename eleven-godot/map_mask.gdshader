// Masks for the season map (map_screen.gd), the way Slay the Spire uses them:
// - fog: an ink wash over the floors far ahead, with a noisy edge that drifts. It lifts as
//   you get closer (fog_clear and fog_full move up the screen).
// - reveal: a circle of ink that wipes the map in, with a ragged noise edge and a dark rim.
//   reveal goes 0 -> 1. Used when the map opens and when a new step is inked.
// Positions are screen pixels. Everything drawn with this material is masked.
shader_type canvas_item;

uniform float reveal = 1.0;
uniform vec2 centre = vec2(640.0, 380.0);
uniform float reach = 900.0;
uniform float edge = 90.0; // how ragged the wipe is, in px
uniform bool fog = false;
uniform float fog_clear = -1000.0; // screen y: clear below this
uniform float fog_full = -2000.0; // screen y: full wash above this
uniform float fog_lift = -3000.0; // screen y: clear again above this, so the final shows from the start
uniform vec4 wash : source_color = vec4(0.42, 0.34, 0.24, 1.0);
uniform vec4 wash_light : source_color = vec4(0.78, 0.69, 0.52, 1.0);
uniform vec4 rim : source_color = vec4(0.13, 0.09, 0.06, 1.0);
uniform float clock = 0.0;

varying vec2 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(3.1, 1.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = COLOR;
	if (fog) {
		float n = fbm(world / 95.0 + vec2(clock * 0.035, clock * 0.012));
		float y = world.y + (n - 0.5) * 140.0;
		float f = 1.0 - smoothstep(fog_full, fog_clear, y);
		f *= smoothstep(fog_lift - 40.0, fog_lift + 60.0, y);
		vec3 tone = mix(wash.rgb, wash_light.rgb, fbm(world / 38.0 - vec2(clock * 0.02, 0.0)));
		c.rgb = mix(c.rgb, tone, f * 0.9);
	}
	if (reveal < 1.0) {
		float d = distance(world, centre) + (fbm(world / 34.0) - 0.5) * 2.0 * edge;
		float r = reach * reveal;
		if (d > r) {
			c.a = 0.0;
		} else if (d > r - 12.0) {
			c.rgb = mix(c.rgb, rim.rgb, 0.85);
		}
	}
	COLOR = c;
}
