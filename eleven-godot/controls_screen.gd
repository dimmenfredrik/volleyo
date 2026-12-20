extends Node2D
## The Controls screen: pick a row, press Enter (A), then press the key or button you want.
## It reads raw input itself, with fixed menu keys, so a strange choice can't lock you out.
## Arrows and the D-pad browse, Enter or A changes, Esc or B goes back.
signal closed()

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Controls = preload("res://controls.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const TOP := 128.0
const ROW := 50.0
const NAME_X := 200.0
const KEY_CELL := Rect2(560, 0, 230, 40)
const PAD_CELL := Rect2(830, 0, 230, 40)
const BACK := Rect2(1010, 668, 250, 44)

var look := Looks.CHOSEN
var pad := false
var row := 0
var column := 0 # 0 keyboard, 1 controller
var waiting := false
var note := "" # a short line under the table, like "Swapped with Shoot / tackle"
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
	column = 1 if on_pad else 0
	row = 0
	waiting = false
	note = ""
	since = 0
	fresh = 0
	visible = true
	layer.queue_redraw()

func close():
	visible = false
	waiting = false
	closed_frame = Engine.get_process_frames()
	closed.emit()

## True while open, and for a frame after, so the key that closed it does nothing else.
func busy() -> bool:
	return visible or Engine.get_process_frames() - closed_frame < 2

func rows() -> int:
	return Controls.ACTIONS.size() + 1 # the last one is Reset

func action() -> String:
	return Controls.ACTIONS[row] if row < Controls.ACTIONS.size() else ""

## Movement on a controller is always the stick and the D-pad.
func can_change(r: int, c: int) -> bool:
	if r >= Controls.ACTIONS.size():
		return true
	return c == 0 or Controls.ACTIONS[r] in Controls.BUTTONS

func _input(e):
	if not visible:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		pad = false
		eat()
		if waiting:
			take_key(e.physical_keycode)
		else:
			match e.physical_keycode:
				KEY_UP: handle("up")
				KEY_DOWN: handle("down")
				KEY_LEFT: handle("left")
				KEY_RIGHT: handle("right")
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: handle("ok")
				KEY_ESCAPE, KEY_BACKSPACE: handle("back")
	elif e is InputEventJoypadButton and e.pressed:
		pad = true
		eat()
		if waiting:
			take_button(e.button_index)
		else:
			match e.button_index:
				JOY_BUTTON_DPAD_UP: handle("up")
				JOY_BUTTON_DPAD_DOWN: handle("down")
				JOY_BUTTON_DPAD_LEFT: handle("left")
				JOY_BUTTON_DPAD_RIGHT: handle("right")
				JOY_BUTTON_A: handle("ok")
				JOY_BUTTON_B, JOY_BUTTON_START: handle("back")
	elif e is InputEventJoypadMotion and not waiting and absf(e.axis_value) > .6 and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		eat()
		if fresh > .22:
			if e.axis == JOY_AXIS_LEFT_Y:
				handle("down" if e.axis_value > 0 else "up")
			else:
				handle("right" if e.axis_value > 0 else "left")

func eat():
	if is_inside_tree():
		get_viewport().set_input_as_handled()

func handle(what: String) -> bool:
	if not visible:
		return false
	match what:
		"up", "down":
			row = wrapi(row + (1 if what == "down" else -1), 0, rows())
		"left", "right":
			column = 1 - column
		"ok":
			if row == rows() - 1:
				Controls.reset()
				note = "Back to the standard controls"
			elif can_change(row, column):
				waiting = true
				note = ""
			else:
				note = "On a controller you move with the stick or the D-pad"
		"back":
			close()
			return true
		_:
			return false
	fresh = 0
	layer.queue_redraw()
	return true

func take_key(k: int):
	if k == KEY_ESCAPE:
		waiting = false
		note = ""
	elif not Controls.free_key(k):
		note = "%s is kept for the menus. Try another key" % Controls.key_name(k)
	else:
		var other := Controls.bind_key(action(), k)
		waiting = false
		note = "Swapped with %s" % Controls.NAMES[other] if other != "" else ""
	fresh = 0
	layer.queue_redraw()

func take_button(b: int):
	if b in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
		waiting = false
		note = ""
	elif not Controls.free_button(b):
		note = "That button is kept for moving and menus"
	else:
		var other := Controls.bind_button(action(), b)
		waiting = false
		note = "Swapped with %s" % Controls.NAMES[other] if other != "" else ""
	fresh = 0
	layer.queue_redraw()

func cell(r: int, c: int) -> Rect2:
	var base := KEY_CELL if c == 0 else PAD_CELL
	return Rect2(base.position.x, TOP + r * ROW, base.size.x, base.size.y)

func click(pt: Vector2) -> bool:
	if not visible:
		return false
	if BACK.has_point(pt):
		return handle("back")
	for r in rows():
		for c in 2:
			var box := cell(r, c) if r < rows() - 1 else Rect2(KEY_CELL.position.x, TOP + r * ROW, PAD_CELL.end.x - KEY_CELL.position.x, 40)
			if box.has_point(pt):
				waiting = false
				row = r
				column = c
				return handle("ok")
	return false

func _process(dt):
	if visible:
		since += dt
		fresh += dt
		layer.queue_redraw()

func paint():
	var s := Kit.style(look)
	var ink := Kit.tint(look, "ink")
	var dark: Color = s.deep
	layer.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), s.panel, s.panel]))
	layer.draw_rect(Rect2(0, 92, 1280, 4), s.edge.darkened(.3))
	Kit.cut(layer, "CONTROLS", Vector2(34, 52), 46, PAPER, -1, look, ink)
	Kit.text(layer, "KEYBOARD", Vector2(KEY_CELL.get_center().x, 112), 15, s.glow if column == 0 else PAPER, 0, .1)
	Kit.text(layer, "CONTROLLER", Vector2(PAD_CELL.get_center().x, 112), 15, s.glow if column == 1 else PAPER, 0, .1)
	for r in Controls.ACTIONS.size():
		var a: String = Controls.ACTIONS[r]
		var y := TOP + r * ROW + 20
		Kit.text(layer, Controls.NAMES[a], Vector2(NAME_X, y), 19, GOLD if r == row else PAPER, -1, .14, 2)
		for c in 2:
			var box := cell(r, c)
			var on := r == row and c == column
			var ok := can_change(r, c)
			Kit.plate(layer, box, s.panel if ok else s.deep, look, 3, GOLD if on else s.edge)
			var label: String
			if waiting and on:
				label = "Press a key..." if c == 0 else "Press a button..."
				label = label if fmod(since, .8) < .55 else ""
			elif c == 0:
				label = Controls.key_name(Controls.keys[a])
				if a in Controls.ARROWS:
					label += "  or  " + Controls.key_name(Controls.ARROWS[a])
			else:
				label = "Stick or D-pad" if not ok else Controls.pad(a)
			Kit.text(layer, label, box.get_center(), 17, (GOLD if waiting and on else PAPER) if ok else s.edge, 0, .1)
	# Reset
	var r := rows() - 1
	var reset := Rect2(KEY_CELL.position.x, TOP + r * ROW, PAD_CELL.end.x - KEY_CELL.position.x, 40)
	Kit.plate(layer, reset, s.deep, look, 3, GOLD if row == r else s.edge)
	Kit.text(layer, "Reset to standard", reset.get_center(), 17, GOLD if row == r else PAPER, 0, .1)
	if note != "":
		Kit.text(layer, note, Vector2(640, TOP + rows() * ROW + 12), 16, s.glow, 0, .1)
	# Footer
	layer.draw_rect(Rect2(0, 660, 1340, 60), s.deep)
	layer.draw_rect(Rect2(0, 660, 1340, 3), s.edge)
	var at_x := 30.0
	var items := [["D-pad" if pad else "Arrows", "Browse"], ["A" if pad else "Enter", "Change"]]
	if waiting:
		items = [["Menu" if pad else "Esc", "Cancel"]]
	for item in items:
		at_x += Kit.hint(layer, Vector2(at_x, 691), item[0], item[1], look) + 24
	var key := "B" if pad else "Esc"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure("Done", 17) + 40
	Kit.plate(layer, Rect2(1250 - w, BACK.position.y + 2, w, 40), Kit.tint(look, "home").darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(layer, Vector2(1250 - w + 18, 691), key, "Done", look)
