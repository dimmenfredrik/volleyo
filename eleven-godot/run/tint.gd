extends RefCounted
## The drawings carry their team colour: the home cast is drawn blue, the away cast red.
## A character drafted to the other side is recoloured, so you can always tell the teams apart.
## Only strong colours near the team hue move. Outlines, eyes, beaks and gold stay as drawn.
const BLUE := .6
const RED := .99
const BAND := .075
const SATURATED := .45

const CODE := """
shader_type canvas_item;
uniform float from_hue;
uniform float to_hue;
uniform float band;
uniform float saturated;
vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec3 h = hsv(c.rgb);
	float off = fract(h.x - from_hue + 0.5) - 0.5;
	if (abs(off) < band && h.y > saturated) {
		h.x = fract(to_hue + off);
		c.rgb = rgb(h);
	}
	COLOR = c;
}
"""

static var _shader: Shader
static var _materials := {}
static var _heads := {}

static func hue(team: int) -> float:
	return BLUE if team == 0 else RED

## A material for a figure drawn for art_team that plays for team. null when nothing changes.
static func material(art_team: int, team: int) -> Material:
	if art_team == team:
		return null
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	if not _materials.has(team):
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("from_hue", hue(1 - team))
		m.set_shader_parameter("to_hue", hue(team))
		m.set_shader_parameter("band", BAND)
		m.set_shader_parameter("saturated", SATURATED)
		_materials[team] = m
	return _materials[team]

## The same recolouring done once on a picture, for menus and the HUD.
static func picture(tex: Texture2D, art_team: int, team: int) -> Texture2D:
	if tex == null or art_team == team:
		return tex
	var key := [tex.get_rid(), team]
	if _heads.has(key):
		return _heads[key]
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var from := hue(1 - team)
	var to := hue(team)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0 or c.s <= SATURATED:
				continue
			var off := fposmod(c.h - from + .5, 1.0) - .5
			if absf(off) < BAND:
				img.set_pixel(x, y, Color.from_hsv(fposmod(to + off, 1.0), c.s, c.v, c.a))
	img.generate_mipmaps()
	var out := ImageTexture.create_from_image(img)
	_heads[key] = out
	return out
