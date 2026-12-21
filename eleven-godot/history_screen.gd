extends Node2D
## Run history, opened from the start screen: every finished run, newest first, on the left,
## and the one you are on in full on the right. Up and down browse, B or Esc goes back.
## Reads raw input itself, like the Controls screen, so it works over any other screen.
signal closed()

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Roster = preload("res://characters/roster.gd")
const Tint = preload("res://run/tint.gd")
const History = preload("res://run/history.gd")
const Relics = preload("res://run/relics.gd")
const Philosophies = preload("res://run/philosophies.gd")
const Difficulty = preload("res://run/difficulty.gd")
const Run = preload("res://run/run.gd")
const Keys = preload("res://controls.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const SHOWN := 10
const BACK := Rect2(1010, 668, 250, 44)

var look := Looks.CHOSEN
var pad := false
var runs: Array = []
var pick := 0
var top := 0 # the first line shown
var since := 0.0
var fresh := 0.0
var closed_frame := -10
var layer := Node2D.new()

func _ready():
	add_child(layer)
	layer.draw.connect(paint)
	visible = false

func open(to_look: int, on_pad := false):
	look = to_look
	pad = on_pad
	runs = History.all()
	pick = 0
	top = 0
	since = 0
	fresh = 0
	visible = true
	layer.queue_redraw()

func close():
	visible = false
	closed_frame = Engine.get_process_frames()
	closed.emit()

## True while open, and for a frame after, so the key that closed it does nothing else.
func busy() -> bool:
	return visible or Engine.get_process_frames() - closed_frame < 2

func _input(e):
	if not visible:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		pad = false
		eat()
		match e.physical_keycode:
			KEY_UP, KEY_W: handle("up")
			KEY_DOWN, KEY_S: handle("down")
			KEY_ESCAPE, KEY_BACKSPACE, KEY_ENTER, KEY_KP_ENTER: handle("back")
	elif e is InputEventJoypadButton and e.pressed:
		pad = true
		eat()
		match e.button_index:
			JOY_BUTTON_DPAD_UP: handle("up")
			JOY_BUTTON_DPAD_DOWN: handle("down")
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START: handle("back")
	elif e is InputEventJoypadMotion and absf(e.axis_value) > .6 and e.axis == JOY_AXIS_LEFT_Y:
		eat()
		if fresh > .22:
			handle("down" if e.axis_value > 0 else "up")

func eat():
	if is_inside_tree():
		get_viewport().set_input_as_handled()

func handle(what: String) -> bool:
	match what:
		"up", "down":
			if runs.is_empty():
				return false
			pick = wrapi(pick + (1 if what == "down" else -1), 0, runs.size())
			top = clampi(top, pick - SHOWN + 1, pick)
			fresh = 0
		"back":
			close()
			return true
		_:
			return false
	layer.queue_redraw()
	return true

func line_rect(i: int) -> Rect2:
	return Rect2(40, 118 + (i - top) * 52, 480, 46)

func click(pt: Vector2) -> bool:
	if BACK.has_point(pt):
		return handle("back")
	for i in range(top, mini(runs.size(), top + SHOWN)):
		if line_rect(i).has_point(pt):
			pick = i
			fresh = 0
			layer.queue_redraw()
			return true
	return false

func _process(dt):
	if visible:
		since += dt
		fresh += dt
		layer.queue_redraw()

func head(id: StringName) -> Texture2D:
	return Tint.picture(Looks.texture(look, Roster.find(id).art, "head"), 0)

## "CHAMPIONS" or "OUT IN MATCH 3".
static func ending(r: Dictionary) -> String:
	if r.end == "champions":
		return "CHAMPIONS"
	return "OUT IN MATCH %d" % r.results.size()

func paint():
	var s := Kit.style(look)
	var ink := Kit.tint(look, "ink")
	var dark: Color = s.deep
	layer.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), s.panel, s.panel]))
	layer.draw_rect(Rect2(0, 92, 1280, 4), s.edge.darkened(.3))
	Kit.cut(layer, "RUN HISTORY", Vector2(34, 52), 46, PAPER, -1, look, ink)
	if runs.is_empty():
		Kit.text(layer, "No runs yet. Play one to the end and it shows up here.", Vector2(640, 360), 22, PAPER, 0, .1)
	else:
		var won := runs.filter(func(r): return r.end == "champions").size()
		Kit.text(layer, "%d runs · %d won" % [runs.size(), won], Vector2(1246, 40), 18, GOLD, 1, s.slant, 2)
		for i in range(top, mini(runs.size(), top + SHOWN)):
			paint_line(i, s, ink)
		paint_detail(runs[pick], s, ink)
	var hx := 30.0
	for h in [[Keys.pair("move_up", "move_down", pad), "Browse"], ["B" if pad else "Esc", "Back"]]:
		hx += Kit.hint(layer, Vector2(hx, 691), h[0], h[1], look) + 24

func paint_line(i: int, s: Dictionary, ink: Color):
	var r: Dictionary = runs[i]
	var box := line_rect(i)
	var on := i == pick
	var champ: bool = r.end == "champions"
	Kit.plate(layer, box, GOLD if on else s.deep, look, 3, PAPER if on else s.edge)
	var col: Color = ink if on else PAPER
	Kit.text(layer, ending(r), Vector2(box.position.x + 14, box.position.y + 29), 17, col if on else (GOLD if champ else PAPER), -1, s.slant)
	Kit.text(layer, Philosophies.find(StringName(r.style)).name, Vector2(box.position.x + 230, box.position.y + 29), 14, col if on else s.glow, -1, .1)
	Kit.text(layer, String(r.when).substr(0, 10), Vector2(box.end.x - 12, box.position.y + 29), 13, col if on else s.glow, 1, .1)

func paint_detail(r: Dictionary, s: Dictionary, ink: Color):
	var box := Rect2(560, 118, 680, 520)
	Kit.plate(layer, box, s.panel, look, 4, GOLD if r.end == "champions" else s.edge)
	var x := box.position.x + 24
	Kit.cut(layer, ending(r), Vector2(x, box.position.y + 44), 34, GOLD if r.end == "champions" else PAPER, -1, look, ink)
	var heat: int = int(r.get("heat", 0))
	var what := "%s · %s · %s%s" % [Philosophies.find(StringName(r.style)).name, Difficulty.find(int(r.mode)).name, Run.FORMATS[clampi(int(r.format), 0, 2)].name, " · Heat %d" % heat if heat > 0 else ""]
	if int(r.get("lives_max", -1)) > 0:
		what += " · Lives %d/%d" % [maxi(0, int(r.lives)), int(r.lives_max)]
	Kit.text(layer, what, Vector2(x, box.position.y + 84), 17, s.glow, -1, .1)
	for k in r.squad.size():
		var face := head(StringName(r.squad[k]))
		if face:
			layer.draw_texture_rect(face, Rect2(x + k * 92, box.position.y + 100, 84, 84), false)
	var y := box.position.y + 214
	Kit.text(layer, "MATCHES", Vector2(x, y), 15, GOLD, -1, s.slant, 2)
	for k in r.results.size():
		var res: Array = r.results[k]
		var foe: String = r.foes[k] if k < r.get("foes", []).size() else "Match %d" % (k + 1)
		var mark := "W" if res[0] > res[1] else ("D" if res[0] == res[1] else "L")
		Kit.text(layer, "%s  %d-%d  %s" % [mark, res[0], res[1], foe], Vector2(x, y + 28 + k * 26), 16, PAPER if mark != "L" else Color("ffb3ad"), -1, .1)
	var ux := box.position.x + 360
	Kit.text(layer, "BIGGEST UPGRADES", Vector2(ux, y), 15, GOLD, -1, s.slant, 2)
	var ups: Array = r.get("upgrades", [])
	if ups.is_empty():
		Kit.text(layer, "None", Vector2(ux, y + 28), 16, s.glow, -1, .1)
	for k in ups.size():
		Kit.text(layer, History.upgrade_text(ups[k]), Vector2(ux, y + 28 + k * 26), 16, PAPER, -1, .1)
	var kept: Array = r.get("relics", [])
	if not kept.is_empty():
		Kit.text(layer, "RELICS  " + ", ".join(kept.map(func(id): return String(Relics.find(StringName(id)).get("name", id)))), Vector2(x, box.end.y - 52), 14, GOLD, -1, .1)
	Kit.text(layer, "Seed %d · %s" % [r.seed, String(r.when).replace("T", " ").substr(0, 16)], Vector2(x, box.end.y - 22), 14, s.glow, -1, .1)
