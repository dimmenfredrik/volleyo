extends RefCounted
## Who presses what. The keyboard and controller buttons for every action, saved between sessions.
## Moving, sprinting, passing, shooting, crossing, the special and the relic button can be changed on the Controls screen.
## Menus keep fixed keys (Enter, Esc, P, M, F11, the arrows, Start and View),
## so a bad choice can never lock you out of the game.

const PATH := "user://controls.cfg"
static var path := PATH # tests point this somewhere else

## The actions you can change, in the order the Controls screen shows them.
const ACTIONS := ["move_up", "move_down", "move_left", "move_right", "dash", "pass", "shoot", "cross", "skill", "relic"]
const NAMES := {"move_up": "Move up", "move_down": "Move down", "move_left": "Move left", "move_right": "Move right",
	"dash": "Sprint", "pass": "Pass / switch", "shoot": "Shoot / tackle", "cross": "Cross / slide", "skill": "Special", "relic": "Use relic"}
const MOVES := ["move_up", "move_down", "move_left", "move_right"]

const KEYS := {"move_up": KEY_W, "move_down": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
	"dash": KEY_SHIFT, "pass": KEY_SPACE, "shoot": KEY_J, "cross": KEY_K, "skill": KEY_L, "relic": KEY_Q}
## On a controller you always move with the left stick and the D-pad. RT also sprints.
const BUTTONS := {"dash": JOY_BUTTON_RIGHT_SHOULDER, "pass": JOY_BUTTON_A, "shoot": JOY_BUTTON_B,
	"cross": JOY_BUTTON_X, "skill": JOY_BUTTON_Y, "relic": JOY_BUTTON_LEFT_SHOULDER}
const ARROWS := {"move_up": KEY_UP, "move_down": KEY_DOWN, "move_left": KEY_LEFT, "move_right": KEY_RIGHT}
const DPAD := {"move_up": JOY_BUTTON_DPAD_UP, "move_down": JOY_BUTTON_DPAD_DOWN,
	"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT}
## Menu actions, never changed.
const FIXED_KEYS := {"start": [KEY_ENTER, KEY_KP_ENTER], "menu": [KEY_ESCAPE, KEY_P], "mute": [KEY_M], "full": [KEY_F11]}
const FIXED_BUTTONS := {"start": [JOY_BUTTON_A], "menu": [JOY_BUTTON_START], "mute": [JOY_BUTTON_BACK]}
const RESERVED_KEYS := [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_P, KEY_M, KEY_F11, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_TAB]
const FREE_BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER,
	JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "LS click",
	JOY_BUTTON_RIGHT_STICK: "RS click", JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu"}

static var keys := KEYS.duplicate()
static var buttons := BUTTONS.duplicate()

## Register every action, read the saved choices and put them in the InputMap.
static func setup() -> void:
	load_saved()
	apply()

static func apply() -> void:
	for action in ACTIONS + FIXED_KEYS.keys():
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action)
	for action in ACTIONS:
		add_key(action, keys[action])
		if action in ARROWS:
			add_key(action, ARROWS[action])
			add_button(action, DPAD[action])
		else:
			add_button(action, buttons[action])
	for action in FIXED_KEYS:
		for k in FIXED_KEYS[action]:
			add_key(action, k)
		for b in FIXED_BUTTONS.get(action, []):
			add_button(action, b)

static func add_key(action: String, k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	InputMap.action_add_event(action, e)

static func add_button(action: String, b: int) -> void:
	var j := InputEventJoypadButton.new()
	j.device = -1 # any controller, not just the first one
	j.button_index = b
	InputMap.action_add_event(action, j)

## Can this key be used for a game action at all?
static func free_key(k: int) -> bool:
	return k > 0 and not k in RESERVED_KEYS

static func free_button(b: int) -> bool:
	return b in FREE_BUTTONS

## Put a key on an action. If another action had it, the two swap. Returns the action that swapped, or "".
static func bind_key(action: String, k: int) -> String:
	if not free_key(k) or not action in ACTIONS:
		return ""
	var other := ""
	for a in ACTIONS:
		if a != action and keys[a] == k:
			other = a
			keys[a] = keys[action]
	keys[action] = k
	apply()
	save()
	return other

static func bind_button(action: String, b: int) -> String:
	if not free_button(b) or not action in BUTTONS:
		return ""
	var other := ""
	for a in BUTTONS:
		if a != action and buttons[a] == b:
			other = a
			buttons[a] = buttons[action]
	buttons[action] = b
	apply()
	save()
	return other

static func reset() -> void:
	keys = KEYS.duplicate()
	buttons = BUTTONS.duplicate()
	apply()
	save()

static func save() -> void:
	var cfg := ConfigFile.new()
	for a in ACTIONS:
		cfg.set_value("keys", a, keys[a])
	for a in BUTTONS:
		cfg.set_value("pad", a, buttons[a])
	cfg.save(path)

static func load_saved() -> void:
	keys = KEYS.duplicate()
	buttons = BUTTONS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	var used := {}
	for a in ACTIONS:
		var k: int = cfg.get_value("keys", a, KEYS[a])
		if free_key(k) and not used.has(k):
			keys[a] = k
			used[k] = true
	# A broken file must not leave two actions on one key: anything doubled goes back to default.
	for a in ACTIONS:
		if keys.values().count(keys[a]) > 1:
			keys = KEYS.duplicate()
			break
	for a in BUTTONS:
		var b: int = cfg.get_value("pad", a, BUTTONS[a])
		if free_button(b):
			buttons[a] = b
	for a in BUTTONS:
		if buttons.values().count(buttons[a]) > 1:
			buttons = BUTTONS.duplicate()
			break

static func key_name(k: int) -> String:
	var s := OS.get_keycode_string(k)
	return {"Space": "Space", "": "?"}.get(s, s)

## The label for one action, as shown in hints: "J", "Shift", "B".
static func key(action: String) -> String:
	if action == "move":
		if MOVES.all(func(a): return keys[a] == KEYS[a]):
			return "WASD"
		var s := ""
		for a in ["move_up", "move_left", "move_down", "move_right"]:
			s += key_name(keys[a])
		return s if s.length() <= 6 else "Move keys"
	return key_name(keys[action])

static func pad(action: String) -> String:
	if action == "move" or action in MOVES:
		return "LS"
	return PAD_NAMES.get(buttons[action], "?")

## Shortcut for hints: the controller label when a pad is in use, otherwise the key.
static func label(action: String, on_pad: bool) -> String:
	return pad(action) if on_pad else key(action)

## Two movement keys as one hint, like "A/D". On a controller it is the stick.
static func pair(a: String, b: String, on_pad: bool) -> String:
	return "LS" if on_pad else "%s/%s" % [key(a), key(b)]
