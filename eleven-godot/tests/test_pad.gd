# Run from the project directory with godot --headless -s tests/test_pad.gd
extends SceneTree

const PAD_ID := 3 # Not the first slot: buttons must work on any controller.
var failed := 0
var game

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func button(index: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = PAD_ID
	e.button_index = index
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func axis(index: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = PAD_ID
	e.axis = index
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	button(JOY_BUTTON_A, true)
	game._physics_process(.016)
	check(game.state == "play" and game.m.owner == 0, "A kicks off without also passing")
	check(game.hud.pad and game.device == PAD_ID, "HUD switches to controller prompts")
	button(JOY_BUTTON_A, false)
	await process_frame
	for spec in [["pass", JOY_BUTTON_A], ["shoot", JOY_BUTTON_X], ["cross", JOY_BUTTON_B], ["skill", JOY_BUTTON_Y], ["sprint", JOY_BUTTON_RIGHT_SHOULDER]]:
		check(not game.controls()[spec[0]], "%s is idle" % spec[0])
		button(spec[1], true)
		check(game.controls()[spec[0]], "%s button works" % spec[0])
		button(spec[1], false)
		await process_frame
	button(JOY_BUTTON_X, true)
	await process_frame
	button(JOY_BUTTON_X, false)
	check(game.controls().release, "Letting go of X releases the shot")
	await process_frame
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	check(game.controls().sprint, "RT sprints")
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check(not game.controls().sprint, "Releasing RT stops the sprint")
	axis(JOY_AXIS_LEFT_X, 0.15)
	check(game.controls().move == Vector2.ZERO, "Stick drift is ignored")
	axis(JOY_AXIS_LEFT_X, 0.25)
	var slow: float = game.controls().move.x
	check(slow > 0 and slow < 0.15, "Light tilt starts gently")
	axis(JOY_AXIS_LEFT_X, 1.0)
	check(game.controls().move.is_equal_approx(Vector2.RIGHT), "Full tilt gives full speed")
	axis(JOY_AXIS_LEFT_X, 0.0)
	button(JOY_BUTTON_DPAD_UP, true)
	check(game.controls().move.is_equal_approx(Vector2.UP), "D-pad moves")
	button(JOY_BUTTON_DPAD_UP, false)
	await process_frame
	button(JOY_BUTTON_START, true)
	game._physics_process(.016)
	check(game.state == "paused", "Start pauses")
	button(JOY_BUTTON_START, false)
	await process_frame
	button(JOY_BUTTON_START, true)
	game._physics_process(.016)
	check(game.state == "play", "Start resumes")
	button(JOY_BUTTON_START, false)
	Input.joy_connection_changed.emit(PAD_ID, false)
	check(game.state == "paused", "Losing the controller pauses the match")
	Input.joy_connection_changed.emit(PAD_ID, true)
	check(game.hud.pad and game.device == PAD_ID, "Reconnecting selects the controller again")
	for voice in game.sfx.get_children():
		voice.stop()
	await create_timer(.25).timeout
	print("Failures: ", failed)
	quit(1 if failed else 0)
