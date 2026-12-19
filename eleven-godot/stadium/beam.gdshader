shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_add;
// Floodlight cone: UV.y runs from the lamp to the grass, UV.x across.
uniform vec3 tint : source_color = vec3(0.75,0.85,1.0);
uniform float power = 0.3;

void fragment() {
	// COLOR.r is the half width here, which undoes the perspective of a trapezoid.
	float x = abs(UV.x/COLOR.r);
	float edge = (1.0-smoothstep(.93,1.0,x))*.6+(1.0-smoothstep(.46,.52,x))*.4;
	float fade = smoothstep(0.0,.75,1.0-UV.y)*mix(.75,1.0,1.0-UV.y);
	ALBEDO = tint*edge*fade*power;
}
