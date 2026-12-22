extends RefCounted
## Team colours. The drawings keep each character's own colours and paint only shirts,
## shorts and accessories in one key pink (tools/figures/oddball_lib.py KEY). Here that pink
## becomes the colour of the team: blue for you, red for them. Later each player in a lobby
## can get a hue of their own the same way. Outlines, eyes and bodies are never touched.
const KEY := .865 # hue of the key pink
const BAND := .055 # how far from it still counts as key
const SATURATED := .2 # greys and whites stay as drawn
const BLUE := .6
const RED := .99

const CODE := """
shader_type canvas_item;
uniform float key;
uniform float to_hue;
uniform float band;
uniform float saturated;
uniform vec2 cloth = vec2(1.0);
uniform vec4 dark : source_color = vec4(0.0);
uniform vec4 light : source_color = vec4(1.0);
uniform float wash = 0.0;
uniform vec2 spared = vec2(0.0);
varying float worn;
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
void vertex() {
	worn = step(0.9, COLOR.a) * step(COLOR.a, 0.98);
	COLOR.a = mix(COLOR.a, 1.0, worn);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec3 h = hsv(c.rgb);
	float off = fract(h.x - key + 0.5) - 0.5;
	if (abs(off) < band && h.y > saturated) {
		h.x = fract(to_hue + off * 0.5);
		h.yz *= cloth;
		c.rgb = rgb(h);
	} else if (wash > 0.0 && worn < 0.5) {
		float lum = dot(c.rgb, vec3(0.3, 0.55, 0.15));
		float near = 1.0 - smoothstep(spared.y, spared.y + 0.02, abs(fract(h.x - spared.x + 0.5) - 0.5));
		float keep = max(near * smoothstep(0.5, 0.7, h.y) * smoothstep(0.4, 0.6, h.z), 1.0 - smoothstep(0.02, 0.12, h.z));
		c.rgb = mix(c.rgb, mix(dark.rgb, light.rgb, smoothstep(0.0, 0.95, lum)), wash * (1.0 - keep));
	}
	COLOR = c;
}
"""

static var _shader: Shader
static var _materials := {}
static var _pictures := {}

## A team dressed by its boss (looks/gear.gd) has a shirt colour of its own, and bodies washed in
## another: stone, soot, frost. What it wears is drawn with a little less than full alpha, which
## tells the shader to leave that alone.
const WORN := Color(1, 1, 1, .96)

static func hue(team: int) -> float:
	return BLUE if team == 0 else RED

## The material every figure of this team wears. "set" is a row of looks/gear.gd, and the boss is
## in the team's colours but never washed.
static func material(team: int, set := {}, boss := false) -> Material:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var id := "%d:%s:%s" % [team, set.get("id", ""), boss]
	if not _materials.has(id):
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("key", KEY)
		m.set_shader_parameter("to_hue", set.get("hue", hue(team)))
		m.set_shader_parameter("band", BAND)
		m.set_shader_parameter("saturated", SATURATED)
		if set:
			m.set_shader_parameter("cloth", set.cloth)
			if set.has("wash") and not boss:
				m.set_shader_parameter("dark", set.wash[0])
				m.set_shader_parameter("light", set.wash[1])
				m.set_shader_parameter("wash", set.wash[2])
				m.set_shader_parameter("spared", set.get("spared", Vector2.ZERO))
		_materials[id] = m
	return _materials[id]

## True for a colour the game paints in the team colour.
static func is_key(c: Color) -> bool:
	return c.s > SATURATED and absf(fposmod(c.h - KEY + .5, 1.0) - .5) < BAND

## The same recolouring done once on a picture, for menus and the HUD.
static func picture(tex: Texture2D, team: int) -> Texture2D:
	if tex == null:
		return tex
	var id := "%d:%d" % [tex.get_rid().get_id(), team]
	if _pictures.has(id):
		return _pictures[id]
	var img: Image = tex.get_image().duplicate() # get_image() can hand out the texture's own copy
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var to := hue(team)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and is_key(c):
				var off := fposmod(c.h - KEY + .5, 1.0) - .5
				img.set_pixel(x, y, Color.from_hsv(fposmod(to + off * .5, 1.0), c.s, c.v, c.a))
	img.generate_mipmaps()
	var out := ImageTexture.create_from_image(img)
	_pictures[id] = out
	return out
