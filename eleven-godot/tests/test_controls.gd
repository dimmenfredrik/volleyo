# Run from the project directory with godot --headless -s tests/test_controls.gd
extends SceneTree

const Controls = preload("res://controls.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func has_key(action: String, k: int) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == k:
			return true
	return false

func has_button(action: String, b: int) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and e.button_index == b:
			return true
	return false

func press(node, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	node._input(e)

func button(node, b: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	node._input(e)

func defaults():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Controls.path))
	Controls.setup()
	check(has_key("shoot", KEY_J) and has_key("pass", KEY_SPACE) and has_key("skill", KEY_L), "Standard keys: Space pass, J shoot, L special")
	check(has_key("move_up", KEY_W) and has_key("move_up", KEY_UP), "W and the up arrow both move up")
	check(has_button("shoot", JOY_BUTTON_B) and has_button("move_left", JOY_BUTTON_DPAD_LEFT), "Standard buttons: B shoots, D-pad moves")
	check(has_key("start", KEY_ENTER) and has_key("menu", KEY_ESCAPE) and has_key("mute", KEY_M), "Menu keys are there")
	check(Controls.key("move") == "WASD" and Controls.key("shoot") == "J" and Controls.pad("skill") == "Y", "Labels for hints")
	check(has_key("relic", KEY_Q) and has_button("relic", JOY_BUTTON_LEFT_SHOULDER) and Controls.pad("relic") == "LB", "The relic button: Q, or LB on a pad")

func binding():
	check(Controls.bind_key("shoot", KEY_I) == "", "Shoot moves to a free key")
	check(has_key("shoot", KEY_I) and not has_key("shoot", KEY_J), "The old key is gone")
	check(Controls.bind_key("pass", KEY_I) == "shoot", "Taking a used key swaps")
	check(has_key("pass", KEY_I) and has_key("shoot", KEY_SPACE), "Pass on I, shoot on Space")
	check(Controls.bind_key("pass", KEY_ESCAPE) == "" and has_key("pass", KEY_I), "Menu keys can't be taken")
	check(Controls.bind_key("move_up", KEY_I) == "pass" and has_key("move_up", KEY_UP), "Movement can swap too, the arrows stay")
	check(Controls.key("move") != "WASD", "Changed movement shows its own label")
	check(Controls.bind_button("skill", JOY_BUTTON_LEFT_STICK) == "" and has_button("skill", JOY_BUTTON_LEFT_STICK), "Special on LS click")
	check(Controls.bind_button("pass", JOY_BUTTON_LEFT_STICK) == "skill" and has_button("skill", JOY_BUTTON_A), "Buttons swap")
	check(Controls.bind_button("pass", JOY_BUTTON_START) == "", "Start stays the menu button")
	check(has_button("start", JOY_BUTTON_A), "A still confirms in menus")
	var keys: Array = Controls.keys.values()
	check(keys.size() == Controls.ACTIONS.size() and keys.all(func(k): return keys.count(k) == 1), "Never two actions on one key")

func saving():
	var keep: Dictionary = Controls.keys.duplicate()
	var pads: Dictionary = Controls.buttons.duplicate()
	Controls.keys = Controls.KEYS.duplicate()
	Controls.setup()
	check(Controls.keys == keep and Controls.buttons == pads, "Choices come back after a restart")
	var cfg := ConfigFile.new()
	cfg.set_value("keys", "pass", KEY_J)
	cfg.set_value("keys", "shoot", KEY_J)
	cfg.set_value("keys", "cross", KEY_ENTER)
	cfg.save(Controls.path)
	Controls.setup()
	var keys: Array = Controls.keys.values()
	check(keys.all(func(k): return keys.count(k) == 1 and Controls.free_key(k)), "A broken file can't double up keys or take menu keys")
	Controls.reset()
	check(Controls.keys == Controls.KEYS and Controls.buttons == Controls.BUTTONS and has_key("shoot", KEY_J), "Reset brings the standard back")

func screen():
	var s = load("res://controls_screen.gd").new()
	root.add_child(s)
	s.open(1)
	check(s.visible and s.busy(), "The screen opens")
	press(s, KEY_DOWN)
	press(s, KEY_DOWN)
	press(s, KEY_DOWN)
	press(s, KEY_DOWN)
	press(s, KEY_DOWN)
	press(s, KEY_DOWN)
	check(s.action() == "shoot", "Arrows walk down to Shoot")
	press(s, KEY_ENTER)
	check(s.waiting, "Enter waits for a key")
	press(s, KEY_M)
	check(s.waiting and s.note != "", "A menu key is refused and it keeps waiting")
	press(s, KEY_U)
	check(not s.waiting and has_key("shoot", KEY_U), "The next key is taken")
	press(s, KEY_ENTER)
	press(s, KEY_ESCAPE)
	check(not s.waiting and s.visible and has_key("shoot", KEY_U), "Esc cancels the wait")
	press(s, KEY_RIGHT)
	button(s, JOY_BUTTON_A)
	button(s, JOY_BUTTON_X)
	check(has_button("shoot", JOY_BUTTON_X) and has_button("cross", JOY_BUTTON_B), "A controller button swaps with Cross")
	s.row = 0
	s.column = 1
	s.handle("ok")
	check(not s.waiting, "Moving on a controller stays on the stick")
	s.row = s.rows() - 1
	s.handle("ok")
	check(has_key("shoot", KEY_J) and has_button("shoot", JOY_BUTTON_B), "The Reset row resets")
	check(s.click(s.cell(5, 0).get_center()) and s.waiting and s.action() == "pass", "Click a cell to change it")
	press(s, KEY_ESCAPE)
	press(s, KEY_ESCAPE)
	check(not s.visible and s.busy(), "Esc closes, and the key does nothing else this frame")
	s.queue_free()

func game():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.select.set_process(false)
	await process_frame
	g.skip_title()
	var e := InputEventKey.new()
	e.physical_keycode = KEY_L
	for down in [true, false]:
		e = e.duplicate()
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		g._physics_process(.016)
		await process_frame
	check(g.controls_screen.visible, "L on the line-up opens Controls")
	g.controls_screen.close()
	for voice in g.sfx.get_children():
		voice.stop()
	g.queue_free()
	await process_frame

func _initialize():
	Controls.path = "user://controls_test.cfg"
	defaults()
	binding()
	saving()
	screen()
	await game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Controls.path))
	print("Failures: %d" % failed)
	quit(failed)
