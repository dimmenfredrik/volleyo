// The old sheet under the season map (map_screen.gd): mottled parchment with fibres and grain,
// edges burnt brown, two folds, a few coffee rings and ink blots, and a vignette at the top
// and bottom of the view. It wears the same fog and ink wipe as the marks on it.
// Only opaque pixels are paper: the soft drop shadow (drawn with alpha) is just masked.
shader_type canvas_item;

#include "res://map/mask.gdshaderinc"

uniform vec2 edges = vec2(128.0, 978.0); // left and right edge of the sheet, local x
uniform float fold_every = 430.0; // local y between the horizontal folds
uniform vec4 stains[7]; // x, y, radius, strength (local); radius < 0 is an ink blot
uniform vec2 view = vec2(96.0, 660.0); // screen y of the top and bottom of the view
uniform vec4 burnt : source_color = vec4(0.47, 0.29, 0.13, 1.0);
uniform vec4 fibre : source_color = vec4(0.52, 0.39, 0.22, 1.0);
uniform vec4 coffee : source_color = vec4(0.55, 0.36, 0.17, 1.0);
uniform vec4 blot : source_color = vec4(0.16, 0.11, 0.08, 1.0);

varying vec2 local;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	local = VERTEX;
}

void fragment() {
	vec4 c = COLOR;
	if (c.a > 0.99) {
		vec3 col = c.rgb;
		// broad mottling, then fibres running both ways, then grain
		float m = fbm(local / 170.0);
		col *= 0.88 + 0.2 * m;
		col = mix(col, col * vec3(1.03, 1.0, 0.92), smoothstep(0.45, 0.8, fbm(local / 60.0 + 9.0)));
		float fa = noise(vec2(local.x / 2.2, local.y / 46.0) + 13.0);
		float fb = noise(vec2(local.x / 52.0, local.y / 2.6) + 7.0);
		col = mix(col, fibre.rgb, (smoothstep(0.78, 0.97, fa) + smoothstep(0.8, 0.98, fb)) * 0.13);
		col *= 0.965 + 0.05 * hash(floor(local * 0.75));
		// folds: a crease down the middle and across every fold_every px, shadow on one side
		float mid = (edges.x + edges.y) * 0.5 + (noise(vec2(0.0, local.y / 80.0)) - 0.5) * 6.0;
		float fx = local.x - mid;
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 3.0, abs(fx))) - 0.05 * smoothstep(0.0, 26.0, -fx) * (1.0 - smoothstep(26.0, 60.0, -fx));
		col *= 1.0 + 0.04 * smoothstep(0.0, 18.0, fx) * (1.0 - smoothstep(18.0, 50.0, fx));
		float fy = mod(local.y + 120.0, fold_every) - fold_every * 0.5;
		col *= 1.0 - 0.09 * (1.0 - smoothstep(0.0, 2.6, abs(fy))) - 0.04 * smoothstep(0.0, 20.0, fy) * (1.0 - smoothstep(20.0, 50.0, fy));
		// coffee rings and ink blots
		for (int i = 0; i < 7; i++) {
			vec4 s = stains[i];
			if (s.w <= 0.0) {
				continue;
			}
			float r = abs(s.z);
			float wob = (fbm((local - s.xy) / (r * 0.35) + float(i) * 5.0) - 0.5) * r * 0.28;
			float d = distance(local, s.xy) + wob;
			if (s.z > 0.0) {
				float ring = smoothstep(r - 7.0, r - 1.5, d) * (1.0 - smoothstep(r - 1.5, r + 1.5, d));
				float inside = 1.0 - smoothstep(r * 0.2, r, d);
				col = mix(col, coffee.rgb, (ring * 0.42 + inside * 0.1) * s.w);
			} else {
				float spot = 1.0 - smoothstep(r - 2.0, r, d);
				float halo = 1.0 - smoothstep(r, r * 1.6, d);
				col = mix(col, fibre.rgb, halo * 0.15 * s.w);
				col = mix(col, blot.rgb, spot * 0.75 * s.w);
			}
		}
		// the edges, burnt: a brown band with a darker lip, eaten in by noise
		float e = min(local.x - edges.x, edges.y - local.x) + (fbm(local / 26.0) - 0.5) * 34.0;
		col = mix(col, burnt.rgb, (1.0 - smoothstep(0.0, 52.0, e)) * 0.5);
		col = mix(col, burnt.rgb * 0.45, (1.0 - smoothstep(-2.0, 12.0, e)) * 0.7);
		// vignette: darker towards the top and bottom of the view and the far sides
		float vy = min(world.y - view.x, view.y - world.y);
		col *= mix(0.8, 1.0, smoothstep(0.0, 110.0, vy));
		float vx = (world.x - (edges.x + edges.y) * 0.5) / ((edges.y - edges.x) * 0.5);
		col *= 1.0 - 0.1 * vx * vx;
		c.rgb = col;
	}
	COLOR = mask(c);
}
