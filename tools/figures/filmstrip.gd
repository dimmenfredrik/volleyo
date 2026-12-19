extends SceneTree
## Film strips of the figure animations, one row each. It opens a window for a moment.
## Needs an imported copy of eleven-godot. LOOK is 0-2, WHO is a name, ROWS is all or a list.
##   godot --path eleven-godot -s ../tools/figures/filmstrip.gd -- LOOK WHO OUT.png [ROWS] [SIZE]
## Same action for the whole cast: WHO is "cast", and ROWS names the action.
const COLS := 12
const ROWS := {
	"idle": 3.6, "run": .34, "sprint": .3, "up": .34, "down": .34, "stop": .4, "turn": .3,
	"shoot": .66, "pass": .48, "cross": .64, "tackle": .76, "skill": .72, "save": 1.1,
	"stun": .78, "stun_fwd": .78, "cheer": .62, "sulk": 3.4, "present": 5.2, "power": .4, "kick_run": .6}
const MOVES := {"run": Vector2(8.6, 0), "sprint": Vector2(11.6, 0), "up": Vector2(.2, -8.6), "down": Vector2(.2, 8.6), "turn": Vector2(8.6, 0), "stop": Vector2(8.6, 0), "power": Vector2(14, 0), "kick_run": Vector2(8.6, 0)}

func _initialize() -> void:
	make.call_deferred()

func make() -> void:
	var a := OS.get_cmdline_user_args()
	var looks: Script = load("res://looks/looks.gd")
	var rows: Array = ROWS.keys() if a.size() < 4 or a[3] == "all" else Array(a[3].split(","))
	var size: float = float(a[4]) if a.size() > 4 else 1.0
	var who: Array = looks.NAMES if a[1] == "cast" else [a[1]]
	var cell := Vector2(150, 165) * size
	var view := SubViewport.new()
	view.size = Vector2i(Vector2(COLS * cell.x, rows.size() * who.size() * cell.y))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var grass := ColorRect.new()
	grass.color = Color("4f9d57")
	grass.size = view.size
	view.add_child(grass)
	var y := 0
	for name in rows:
		for n in who:
			y += 1
			var line := ColorRect.new()
			line.color = Color(0, 0, 0, .18)
			line.position = Vector2(0, (y - .13) * cell.y)
			line.size = Vector2(view.size.x, 1)
			view.add_child(line)
			var label := Label.new()
			label.text = "%s %s" % [n, name]
			label.position = Vector2(4, (y - 1) * cell.y)
			view.add_child(label)
			for x in COLS:
				var f: Node2D = load("res://figure.gd").new()
				view.add_child(f)
				f.setup(looks.NAMES.find(n), int(looks.NAMES.find(n) / 5.0), int(a[0]))
				f.side = 1
				f.facing = 1
				f.position = Vector2((x + .5) * cell.x, (y - .13) * cell.y)
				f.scale = Vector2.ONE * size
				play(f, name, ROWS[name] * x / (COLS - 1))
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var err := view.get_texture().get_image().save_png(a[2])
	print("wrote ", a[2], " ", view.size, " ", error_string(err))
	quit()

## Runs the figure up to the start of the action and then time seconds into it.
func play(f: Node2D, name: String, time: float) -> void:
	var dt := 1 / 120.0
	var phase := 0.0
	var v: Vector2 = MOVES.get(name, Vector2.ZERO)
	var warm := 60
	var now := 0
	var end := warm + roundi(time * 120)
	if name in ["cheer", "sulk", "present"]:
		f.mood(name)
	while now <= end:
		var t := (now - warm) * dt
		var motion := v
		var stun := 0.0
		if t >= 0 and name == "turn":
			motion = -v
		if t >= 0 and name == "stop":
			motion = Vector2.ZERO
		if t >= 0 and name.begins_with("stun"):
			stun = maxf(0, .56 - t)
			motion = Vector2(9 if name == "stun_fwd" else -9, 0) * maxf(0, 1 - t * 3) if stun > 0 else Vector2.ZERO
		if now == warm:
			if name == "kick_run":
				f.act("shoot")
			elif f.ACTS.has(name):
				f.act(name)
		phase += motion.length() * dt * 1.85
		f.pose(motion, phase, .3 if name == "power" and t >= 0 else 0.0, stun)
		f.advance(dt)
		now += 1
