extends SceneTree
## The bosses on the season map: only the ink lines of their head drawing, in one colour.
##   cd eleven-godot; godot --headless --path . --script ../tools/map/boss_strokes.gd
## Writes map/icons/boss_<id>.png for everyone who leads a boss team.
const Opponents = preload("res://run/opponents.gd")
const Roster = preload("res://characters/roster.gd")
const COLOUR := Color("33231a")
const SIZE := 720

func _initialize():
	var ids := {}
	for sd in 60:
		for n in [4, 8, 12, 13]:
			ids[Opponents.pick(sd, n).leader] = true
	for id in ids:
		draw(id)
		print("drew ", id)
	quit()

func draw(id: StringName):
	var head := Image.new()
	head.load_svg_from_string(FileAccess.get_file_as_string("res://looks/oddball/%s_head.svg" % Roster.find(id).art), 3.0)
	for y in head.get_height():
		for x in head.get_width():
			var c := head.get_pixel(x, y)
			var ink := c.a > .5 and c.get_luminance() < .2 and maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) < .16
			head.set_pixel(x, y, Color(COLOUR, 1.0 if ink else 0.0))
	head = head.get_region(head.get_used_rect())
	var k := float(SIZE) / maxi(head.get_width(), head.get_height())
	head.resize(roundi(head.get_width() * k), roundi(head.get_height() * k), Image.INTERPOLATE_LANCZOS)
	var out := Image.create_empty(SIZE, SIZE, false, head.get_format())
	out.fill(Color(COLOUR, 0))
	out.blit_rect(head, Rect2i(Vector2i.ZERO, head.get_size()), (Vector2i(SIZE, SIZE) - head.get_size()) / 2)
	out.save_png("res://map/icons/boss_%s.png" % id)
