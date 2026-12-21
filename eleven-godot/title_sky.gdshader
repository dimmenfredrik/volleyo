shader_type canvas_item;
// The start screen sky. A painted look from layered noise that drifts slowly,
// in the spirit of painted backgrounds brought to life by a shader.
// A night sky over a floodlit stadium, with haze lit by the lights.
uniform float time = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int k = 0; k < 4; k++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}
// Flat bands instead of smooth gradients, so it reads as paint rather than airbrush.
float steps(float v, float n) { return floor(v * n + 0.5) / n; }

void fragment() {
	vec2 px = UV * vec2(1280.0, 720.0);
	vec2 p = px / 180.0;
	float clouds = fbm(p + vec2(time * 0.03, 0.0)) + 0.5 * fbm(p * 2.1 - vec2(time * 0.05, time * 0.01));
	float blot = steps(clouds, 5.0);
	float t = px.y / 470.0;
	vec3 col = mix(vec3(0.02, 0.03, 0.1), vec3(0.1, 0.14, 0.3), t);
	col += vec3(0.25, 0.27, 0.4) * smoothstep(0.75, 1.3, blot) * 0.35; // haze lit by the floodlights
	// faint paper grain over everything
	col *= 0.96 + 0.08 * hash(floor(px / 2.0));
	COLOR = vec4(col, 1.0);
}
