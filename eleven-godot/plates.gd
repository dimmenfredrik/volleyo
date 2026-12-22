extends RefCounted
## The plate to the left of a film on the pick screens, and the small tiles to pick with under it.
## setup.gd uses them for the captain and the signings, upgrade.gd for relics and upgrades.
const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Tint = preload("res://run/tint.gd")
const Roster = preload("res://characters/roster.gd")
const Handling = preload("res://characters/handling.gd")
const Select = preload("res://select.gd")
const Shows = preload("res://shows.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const NIGHT := Color(.03, .04, .1)
const LEFT := 54.0 # where the words on the plate start

static func head(id: StringName, look: int) -> Texture2D:
	return Tint.picture(Looks.texture(look, Roster.find(id).art, "head"), 0)

## Text wrapped to a width, one line under the other. Gives the y under it.
static func para(c: CanvasItem, s: String, at: Vector2, width: float, size: int, col: Color) -> float:
	var line := ""
	var y := at.y
	for word in s.split(" "):
		var next := word if line == "" else line + " " + word
		if Kit.measure(next, size) > width and line != "":
			Kit.text(c, line, Vector2(at.x, y), size, col, -1, .08)
			y += size + 8
			line = word
		else:
			line = next
	if line != "":
		Kit.text(c, line, Vector2(at.x, y), size, col, -1, .08)
	return y + size + 8

## Dark at the top and the bottom, so the words there can be read over any film.
static func shade(c: CanvasItem):
	c.draw_polygon(PackedVector2Array([Vector2(-30, -30), Vector2(1310, -30), Vector2(1310, 120), Vector2(-30, 120)]), PackedColorArray([Color(NIGHT, .85), Color(NIGHT, .85), Color(NIGHT, 0), Color(NIGHT, 0)]))
	c.draw_polygon(PackedVector2Array([Vector2(-30, 500), Vector2(1310, 500), Vector2(1310, 662), Vector2(-30, 662)]), PackedColorArray([Color(NIGHT, 0), Color(NIGHT, 0), Color(NIGHT, .92), Color(NIGHT, .92)]))

## The plate itself. Gives how far in it has come, to put the words at.
static func board(c: CanvasItem, tone: Color, top: float, end: float, fresh: float) -> float:
	var come := 1 - pow(1 - minf(1, fresh / .3), 3)
	var x := lerpf(LEFT - 114, LEFT, come)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x - 26, top), Vector2(x + 432, top), Vector2(x + 432 - (end - top) * .062, end), Vector2(x - 26, end)]), Color(.04, .05, .13, .82 * come))
	c.draw_line(Vector2(x - 26, top), Vector2(x - 26, end), tone, 8)
	return x

static func title(c: CanvasItem, s: String, at: Vector2, tone: Color, look: int, fresh: float, wide := 390.0, tall := 46.0):
	Kit.cut(c, s, at, minf(tall, tall * wide / Kit.cut_width(s, tall, Kit.style(look).cut)), tone, -1, look, Kit.tint(look, "ink"), maxf(0, 1 - fresh / .4) * .3)

static func chip(c: CanvasItem, at: Vector2, label: String, col: Color, text_col: Color) -> float:
	var w := Kit.measure(label, 13) + 18
	c.draw_rect(Rect2(at, Vector2(w, 24)), col)
	Kit.text(c, label, at + Vector2(w / 2, 12), 13, text_col, 0, 0)
	return w + 7

## Who this is and what they can do. extra: a line in red, such as who likes them.
static func player(c: CanvasItem, id: StringName, look: int, top: float, end: float, fresh: float, extra := ""):
	var d = Roster.find(id)
	var tone: Color = Shows.TONE.get(id, GOLD)
	var x := board(c, tone, top, end, fresh)
	var slot := Roster.DEFAULT_LINEUP.find(id)
	var say: Dictionary = Select.CAST[slot] if slot >= 0 else Select.MORE.get(id, {"does": "", "stat": "", "peak": 0, "unit": ""})
	var y := top + 40
	title(c, d.display_name.to_upper(), Vector2(x, y), tone, look, fresh)
	y = para(c, say.get("joke", ""), Vector2(x, y + 44), 380, 14, Color(PAPER, .75)) + 8
	Kit.text(c, ("KEEPER" if d.is_keeper() else "SPECIAL"), Vector2(x, y), 13, Color(PAPER, .6), -1, 0)
	Kit.text(c, d.special_name.to_upper() if not d.is_keeper() else "GUARDS THE GOAL", Vector2(x, y + 26), 24, GOLD, -1, .1, 2)
	y = para(c, say.does, Vector2(x, y + 56), 380, 17, PAPER) + 8
	var facts := [["Pace", "%.1f m/s" % d.speed, (d.speed - 6) / 3.4]]
	if say.stat != "":
		facts.append([String(say.stat).capitalize(), "%s %s" % [str(say.peak).trim_suffix(".0"), say.unit], -1.0])
	if not d.is_keeper():
		facts.append(["Ready again after", "%s s" % str(d.cooldown).trim_suffix(".0"), -1.0])
	for f in facts:
		Kit.text(c, f[0], Vector2(x, y), 15, PAPER, -1, 0)
		Kit.text(c, f[1], Vector2(x + 372, y), 15, GOLD, 1, 0)
		c.draw_line(Vector2(x, y + 13), Vector2(x + 372, y + 13), Color(1, 1, 1, .16), 2)
		if f[2] >= 0:
			c.draw_line(Vector2(x, y + 13), Vector2(x + 372 * clampf(f[2], .05, 1) * minf(1, fresh / .4), y + 13), tone, 4)
		y += 27
	y += 4
	var at := Vector2(x, y)
	var chips := []
	if d.style != &"":
		chips.append([Handling.LABEL[d.style].to_upper(), GOLD, Color("17121c")])
	for tag in d.tags:
		chips.append([String(tag).to_upper(), Color(1, 1, 1, .14), Color("8ee8d0")])
	for p in chips:
		if at.x + Kit.measure(p[0], 13) + 18 > x + 390:
			break
		at.x += chip(c, at, p[0], p[1], p[2])
	if extra != "":
		var w := Kit.measure(extra, 14) + 28
		Kit.plate(c, Rect2(x + 392 - w, top - 14, w, 30), Kit.tint(look, "away"), look, 2)
		Kit.text(c, extra, Vector2(x + 392 - w / 2, top + 1), 14, PAPER, 0, .1)

## One face to pick. label may be empty when there is no room.
static func tile(c: CanvasItem, r: Rect2, id: StringName, on: bool, s: Dictionary, look: int, fresh: float, liked := false):
	var tone: Color = Shows.TONE.get(id, GOLD)
	if on:
		r.position.y -= 7 * minf(1, fresh / .12)
	Kit.plate(c, r, tone if on else s.deep, look, 3, PAPER if on else (Kit.tint(look, "away") if liked else s.edge))
	var u := minf(r.size.y * 1.12, r.size.x * 1.15)
	var wide := r.size.x > 150
	var face := head(id, look)
	if face:
		c.draw_texture_rect(face, Rect2((r.position.x + 6 if wide else r.get_center().x - u / 2 + 2), r.end.y - u - 1, u, u), false, Color.WHITE if on else Color(.68, .7, .82))
	if wide:
		var name: String = Roster.find(id).display_name.to_upper()
		Kit.text(c, name, Vector2(r.position.x + u + 10, r.get_center().y - 9), minf(18, 18 * (r.size.x - u - 22) / Kit.measure(name, 18)), PAPER, -1, .1, 4)
		var what: String = Roster.find(id).special_name
		Kit.text(c, what, Vector2(r.position.x + u + 10, r.get_center().y + 13), minf(13, 13 * (r.size.x - u - 22) / Kit.measure(what, 13)), PAPER if on else GOLD, -1, .1, 3)
