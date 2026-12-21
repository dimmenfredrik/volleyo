shader_type canvas_item;
// The start screen sky. A painted look from layered noise that drifts slowly,
// in the spirit of painted backgrounds brought to life by a shader.
// mode 0: night hill, 1: harbour at sunset (with the sea), 2: floodlit stadium.
uniform int mode = 0;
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
	vec3 col;
	if (mode == 0) {
		vec3 deep = vec3(0.09, 0.11, 0.38), light = vec3(0.22, 0.29, 0.66);
		col = mix(deep, light, smoothstep(0.55, 1.15, blot));
		// moon glow behind the ball moon
		float d = distance(px, vec2(1170.0, 105.0));
		col += vec3(0.45, 0.48, 0.75) * smoothstep(170.0, 60.0, d) * 0.55;
		// twinkling stars
		vec2 cell = floor(px / 46.0);
		float star = hash(cell);
		vec2 at = (cell + vec2(hash(cell + 3.1), hash(cell + 7.7))) * 46.0;
		float tw = 0.5 + 0.5 * sin(time * (1.5 + star * 3.0) + star * 40.0);
		if (star > 0.86 && px.y < 470.0) col += vec3(0.6, 0.65, 1.0) * smoothstep(3.5, 1.0, distance(px, at)) * tw;
	} else if (mode == 1) {
		float t = px.y / 430.0;
		vec3 top = vec3(0.23, 0.16, 0.42), mid = vec3(0.89, 0.33, 0.48), low = vec3(1.0, 0.7, 0.29);
		col = t < 0.5 ? mix(top, mid, t * 2.0) : mix(mid, low, (t - 0.5) * 2.0);
		col = mix(col, vec3(1.0, 0.95, 0.88), smoothstep(0.85, 1.25, blot) * 0.45 * step(px.y, 330.0));
		vec2 sun = vec2(760.0, 400.0);
		float d = distance(px, sun);
		col = mix(col, vec3(1.0, 0.84, 0.42), smoothstep(124.0, 120.0, d));
		col += vec3(1.0, 0.6, 0.3) * smoothstep(260.0, 110.0, d) * 0.3;
		if (px.y > 400.0) { // the sea, with the sun's path glittering on it
			float s = (px.y - 400.0) / 120.0;
			col = mix(vec3(0.94, 0.54, 0.35), vec3(0.17, 0.25, 0.47), s);
			float wave = sin(px.x * 0.05 + time * 1.7 + sin(px.y * 0.3) * 3.0) * sin(px.y * 0.6 - time * 2.0);
			float path = smoothstep(150.0, 20.0, abs(px.x - sun.x) * (1.0 + s * 0.4));
			col += vec3(1.0, 0.92, 0.66) * step(0.55, wave) * path * 0.8;
			col += vec3(0.08, 0.1, 0.2) * step(0.8, wave) * (1.0 - path);
		}
	} else {
		float t = px.y / 470.0;
		col = mix(vec3(0.02, 0.03, 0.1), vec3(0.1, 0.14, 0.3), t);
		col += vec3(0.25, 0.27, 0.4) * smoothstep(0.75, 1.3, blot) * 0.35; // haze lit by the lights
	}
	// faint paper grain over everything
	col *= 0.96 + 0.08 * hash(floor(px / 2.0));
	COLOR = vec4(col, 1.0);
}
