extends Node3D
const Pitch = preload("res://pitch.gd")
const Looks = preload("res://looks/looks.gd")
var m = preload("res://match.gd").new()
var cam := Camera3D.new()
var sfx = preload("res://sound.gd").new()
var hud = preload("res://hud.gd").new()
var select = preload("res://select.gd").new()
const Controls = preload("res://controls.gd")
var controls_screen = preload("res://controls_screen.gd").new()
var history_screen = preload("res://history_screen.gd").new()
const Run = preload("res://run/run.gd")
const Heat = preload("res://run/heat.gd")
const History = preload("res://run/history.gd")
var setup = preload("res://setup.gd").new()
var upgrade = preload("res://upgrade.gd").new()
var map_screen = preload("res://map_screen.gd").new()
var intro = preload("res://intro.gd").new()
var title = preload("res://title.gd").new()
var quay = preload("res://harbour_view.gd").new(self)
var run = null # run/run.gd while a run is on
var verdict := "" # what the last run match meant: "next", "life", "lost" or "champions"
const Loadout = preload("res://run/loadout.gd")
const Roster = preload("res://characters/roster.gd")
const Relics = preload("res://run/relics.gd")
const Hooks = preload("res://run/relic_hooks.gd")
const MagicSponge = Hooks.MagicSponge
var marks := [[],[],[],[],[]] # relics shown under each of your players right now, see Relics.marks
var mark_age := {} # "slot:id" -> seconds since that icon turned up, so it jumps in
var running := false # playing a squad from the run setup instead of the classic line-up
var stadium = preload("res://stadium.gd").new()
var look := Looks.CHOSEN
var roar := 0.0
var hype := 0.0 # seconds left of the ultras singing
const HYPE := {"kick_off": 19.0, "half": 9.0, "goal": 7.0, "golden": 14.0}
var away := false # another window is in front: the music steps back
const ATTACK_AT := 24.0 # m from the centre: an attack here brings the crowd into the music
var steer := ""
var steer_wait := 0.0
var field := Node2D.new()
var actors := []
var strides := []
var lifts := []
var state := "ready"
var half := 1
var golden := false # time is up with the score level: the next goal wins
const COUNT := 3.0 # seconds of 3-2-1 before every kick-off
var count := 0.0
var seconds := 90.0
var clock := 0.0
var focus := Vector2.ZERO
var zoom := 0.0
var impact := 0.0
var thud := 0.0
var puffs := []
var freeze := 0.0
var view = preload("res://ball_view.gd").new(self)
var sky = preload("res://sky.gd").new()
var sparks := []
## Tricks on the pitch (run/tricks.gd): what fired, drawn and heard. See trick_fx().
var pops := [] # [player, line, family, seconds old, trick]: the name of a trick over the player
var rings := [] # [where, seconds old, size]: dust rings of Chaos knockdowns
var trail := [] # the ball's last positions [where, height], for the flame and the pass streak
var flame := 0.0 # seconds left of the Cannon flame on the ball
var streak := 0.0 # seconds left of the green Tiki-taka streak
const Tricks = preload("res://run/tricks.gd")
const POP_TIME := 1.3
const Save = preload("res://run/save.gd")
const Club = preload("res://run/club.gd")
const Unlocks = preload("res://run/unlocks.gd")
var lesson = preload("res://lesson.gd").new()
var learning := false # the next match is the practice match from the start screen
const Baby := preload("res://run/difficulty.gd").Mode.BABY
var victory = preload("res://victory.gd").new()
var cups := 1
var invasion = preload("res://invasion.gd").new()
const Opponents = preload("res://run/opponents.gd")
var device := 0
var tab_down := false
const INK = Color("131b37")
const GOLD = Color("ffce32")
const MINE = Color("3d9bff")
const THEIRS = Color("ff4a4a")
const DEADZONE = .2

func _ready():
	add_child(stadium)
	add_child(cam)
	add_child(sfx)
	cam.fov = 48
	m.reset(0)
	add_child(field)
	field.draw.connect(paint)
	for i in 10:
		var a = preload("res://figure.gd").new()
		a.setup(Looks.NAMES.find(m.who[i].art), int(i/5.0))
		actors.append(a)
		strides.append(0.0)
		lifts.append(0.0)
		field.add_child(a)
	hud.m = m
	hud.z_index = 1000
	add_child(hud)
	field.add_child(quay)
	lesson.z_index = 1001
	lesson.visible = false
	lesson.over.connect(taught)
	add_child(lesson)
	var front = Node2D.new()
	front.z_index = 500
	front.draw.connect(paint_front.bind(front))
	field.add_child(front)
	field.draw.connect(front.queue_redraw)
	sky.z_index = 900
	add_child(sky)
	select.z_index = 2000
	add_child(select)
	select.done.connect(begin)
	setup.z_index = 2100
	add_child(setup)
	setup.done.connect(start_run)
	setup.back.connect(leave_run)
	upgrade.z_index = 2100
	add_child(upgrade)
	upgrade.done.connect(left_room)
	upgrade.place.live = saves() # tests go straight through the stops
	map_screen.z_index = 2100
	map_screen.sfx = sfx
	add_child(map_screen)
	map_screen.chosen.connect(enter_node)
	upgrade.sound.connect(sfx.play)
	intro.z_index = 2100
	add_child(intro)
	intro.done.connect(play_run)
	intro.live = saves()
	intro.sound.connect(sfx.play)
	victory.z_index = 2100
	victory.sound.connect(sfx.play)
	victory.done.connect(crowned)
	add_child(victory)
	invasion.host = self
	invasion.z_index = 2050
	invasion.done.connect(to_upgrade)
	add_child(invasion)
	victory.keeps = saves()
	if saves():
		Club.load_members()
		var seasons: Array = History.all()
		Heat.share_out(seasons, preload("res://run/philosophies.gd").FIRST)
		Unlocks.load_relics(seasons)
	title.z_index = 2150
	add_child(title)
	title.chosen.connect(from_title)
	Controls.setup()
	controls_screen.z_index = 2600 # above everything on the start screen, its squad included
	add_child(controls_screen)
	history_screen.z_index = 2600
	add_child(history_screen)
	Input.joy_connection_changed.connect(pad_changed)
	if not Input.get_connected_joypads().is_empty():
		pad_changed(Input.get_connected_joypads()[0],true)
	set_look(look)
	line_up()
	select.visible = false
	open_title()
	update_view(1.0)

## Only the real game keeps history and unlocks: a test runs with a script of its own as the
## main loop, and must not write over what the player has won.
func saves() -> bool:
	return get_tree().get_script() == null

## Keeps the season for later. stage: see run/save.gd.
func keep(stage: String):
	if run and (saves() or Save.testing):
		Save.write(run, stage)

func drop_save():
	if saves() or Save.testing:
		Save.clear()

## The start screen, with Continue on top when a season is waiting.
func open_title():
	title.pad = hud.pad
	var saved: Dictionary = Save.read() if saves() or Save.testing else {}
	title.offer("" if saved.is_empty() else Save.line(saved.run))
	title.open(look)

## Back into the season where you left it.
func go_on_season():
	var saved: Dictionary = Save.read()
	if saved.is_empty():
		open_title()
		return
	title.close()
	select.visible = false
	run = saved.run
	upgrade.pad = hud.pad
	match saved.stage:
		"upgrade":
			upgrade.open(run,look)
		"life":
			run.skip()
			after_upgrade()
		"room":
			open_room(run.node().kind)
		_:
			after_upgrade()

## What the start screen's menu leads to.
func from_title(item: String):
	match item:
		"continue":
			go_on_season()
		"run":
			title.close()
			open_run()
		"quick":
			title.close()
			select.open(look)
		"learn":
			title.close()
			learning = true
			begin()
		"controls":
			controls_screen.open(look, hud.pad)
		"history":
			history_screen.open(look, hud.pad)
		"quit":
			get_tree().quit()

## Straight to the line-up, as the game opened before the start screen. For tests.
func skip_title():
	title.visible = false
	select.open(look)

## Back from the line-up to the start screen.
func to_title():
	select.close()
	open_title()

func set_look(to: int):
	look = to
	hud.look = look
	stadium.set_look(look)
	for a in actors:
		a.set_look(look)

func line_up():
	upgrade.close()
	map_screen.close()
	intro.close()
	victory.close()
	invasion.close()
	run = null
	verdict = ""
	lesson.on = false
	lesson.visible = false
	hud.found = &""
	hud.run_end = ""
	hud.run_line = ""
	hud.lives = -1
	if running:
		running = false
		m.load_teams(Loadout.build(Roster.DEFAULT_LINEUP.slice(0,5)),Loadout.build(Roster.DEFAULT_LINEUP.slice(5)))
		recast()
		hud.away_name = "HEAT"
		hud.plan = {}
		stadium.set_quay(false)
		stadium.set_venue(&"")
		hud.venue = {}
	setup.close()
	state = "ready"
	show_match(false)
	view.clear()
	sparks.clear()
	puffs.clear()
	clear_tricks()
	feel("")
	select.open(look)

## Dresses the figures as whoever is in each slot now, in their team's colour.
## "boss" has dressed the other team (looks/gear.gd).
func recast(boss := &""):
	for i in 10:
		var c = m.who[i]
		var team := int(i/5.0)
		var gang := boss if team == 1 else &""
		if actors[i].kind != Looks.NAMES.find(c.art) or actors[i].team != team or actors[i].gang != gang:
			actors[i].setup(Looks.NAMES.find(c.art),team,look,gang)

## From the line-up to the run setup and back.
func open_run():
	title.close()
	select.visible = false
	setup.pad = hud.pad
	setup.open(look, -1, saves() and History.empty())

## The cup is on the shelf: back to the start screen.
func crowned():
	line_up()
	to_title()

## The lesson is over, played or skipped: it does not come back by itself.
func taught():
	sfx.play("relic_pick")
	if saves():
		Unlocks.teach()

func leave_run():
	setup.close()
	open_title()

func start_run():
	run = setup.make_run()
	keep("next")
	if run.map_due():
		open_map()
	else:
		play_run()

## After the upgrade: a relic owed by a tough match, a boss's relic and the transfer window,
## then (solo) the season map, else the next match.
func after_upgrade():
	keep("next")
	if run.extra_due(): # Rusty Trophy: one more card after a win
		upgrade.open_extra(run,look)
	elif run.reward_due():
		upgrade.open_reward(run,look)
	elif run.relic_due():
		upgrade.open_relics(run,look)
	elif run.window_due():
		upgrade.open_window(run,look)
	elif run.map_due():
		open_map()
	elif run.leader() != &"":
		intro.pad = hud.pad
		intro.open(run,look)
	else:
		play_run()

## The season map: pick where to go next (solo only, see map_screen.gd).
func open_map():
	setup.close()
	upgrade.close()
	show_match(false)
	state = "ready"
	if run.node(run.reachable()[0]).kind == &"final": # there is nothing to choose, and it is not on the map
		enter_node(run.reachable()[0])
		return
	map_screen.pad = hud.pad
	map_screen.open(run,look)

## You walked to a node on the map: play the match there, or open its room.
func enter_node(id: int):
	var kind: StringName = run.enter(id)
	map_screen.close()
	keep("room" if kind in [&"village",&"tent",&"chest",&"physio"] else "next")
	open_room(kind)

func open_room(kind: StringName):
	upgrade.pad = hud.pad
	match kind:
		&"village":
			upgrade.open_village(run,look)
		&"tent":
			sfx.play("tent")
			upgrade.open_tent(run,look,run.tent_event())
		&"chest":
			sfx.play("chest")
			upgrade.open_chest(run,look)
		&"physio":
			upgrade.open_physio(run,look)
		_:
			if kind == &"elite" or run.elites.has(run.match_no):
				sfx.play("elite")
			if run.leader() != &"":
				intro.pad = hud.pad
				intro.open(run,look)
			elif upgrade.place.live and run.elites.has(run.match_no):
				upgrade.open_gate(run,look)
			else:
				play_run()

## Out of a stop on the map, or done picking: a tough match kicks off, else on with the season.
func left_room():
	if upgrade.room == "gate":
		play_run()
	else:
		after_upgrade()

## The next match of the run, with every upgrade so far.
func play_run():
	var teams: Array = run.teams()
	m.load_teams(teams[0],teams[1])
	hud.away_name = run.opponent().short
	hud.plan = Opponents.plan(run.opponent()) if run.mode != 0 else {}
	hud.venue = m.Venues.find(m.venue)
	hud.run_end = ""
	hud.run_line = ""
	hud.lives = run.lives() if run.solo else -1
	hud.lives_max = run.lives_max()
	verdict = ""
	recast(run.leader())
	stadium.set_quay(m.boss != null)
	stadium.set_venue(m.venue)
	clear_tricks()
	running = true
	m.starter = 0
	setup.close()
	upgrade.close()
	state = "ready"
	begin()

func full_time():
	state = "over"
	lesson.stop(m)
	sfx.play("whistle")
	if run:
		var played: int = run.match_no
		verdict = run.finish(m.score)
		if verdict == "lost" and run.second_chance(): # Lucky Rabbit's Foot
			verdict = "replay"
			sfx.play("rabbit")
		if verdict in ["lost","champions"]:
			drop_save()
		else:
			keep({"next":"upgrade","life":"life"}.get(verdict,"next"))
		hud.run_end = verdict
		hud.run_line = Run.tally(played)
		if verdict == "replay":
			hud.run_line = "Lucky Rabbit's Foot: play match %d again" % played
		if run.solo:
			hud.lives = run.lives()
		if verdict == "life":
			hud.run_line = ("A life lost. %d left. They still have to be beaten." if run.last_boss() else "A life lost. %d left. On to the next floor.") % run.lives()
			sfx.play("life_lost")
		elif verdict == "lost" and run.solo:
			sfx.play("life_lost")
		if run.solo and saves() and run.leader() != &"" and m.score[0] > m.score[1] and run.mode != Baby:
			run.fresh = Unlocks.beat(run.style, run.act() + 1)
			if run.fresh != &"":
				hud.found = run.fresh
				sfx.play("relic_rare")
				keep({"next":"upgrade"}.get(verdict,"next"))
		if verdict in ["lost","champions"] and saves():
			History.record(run, verdict)
		if verdict == "champions" and saves():
			var opened: int = Heat.won(run.heat, run.mode, run.style)
			cups = Club.lift()
			if opened > 0:
				hud.run_line = "%s: heat %d unlocked, %s" % [preload("res://run/philosophies.gd").find(run.style).name, opened, Heat.find(opened).name]
	if m.score[0] != m.score[1]:
		feel("cheer" if m.score[0] > m.score[1] else "sulk","sulk" if m.score[0] > m.score[1] else "cheer")
		roar = 1

## After the final whistle of a run match: an upgrade, or back to the line-up when it is over.
func go_on():
	if verdict == "replay":
		play_run()
	elif verdict == "life": # no upgrade after a loss: straight on
		run.skip()
		state = "ready"
		show_match(false)
		after_upgrade()
	elif verdict == "next" and run.last_boss(): # you think you have won
		state = "show"
		invasion.pad = hud.pad
		invasion.open(run,look)
	elif verdict == "next":
		to_upgrade()
	elif verdict == "champions":
		state = "ready"
		show_match(false)
		victory.pad = hud.pad
		var line: String = hud.run_line if "unlocked" in hud.run_line else ""
		victory.open(run,look,cups,line,run.mode != Baby)
	else:
		line_up()



func to_upgrade():
	state = "ready"
	show_match(false)
	upgrade.pad = hud.pad
	upgrade.open(run,look)

func show_match(on: bool):
	for node in [field,hud,stadium,sky]:
		node.visible = on

func feel(mine: String, theirs := mine):
	for i in 10:
		actors[i].mood(mine if i < 5 else theirs)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_B, KEY_T]: # TEST
		if e.keycode == KEY_B:
			m.Ways.boxes = not m.Ways.boxes
		else:
			m.Ways.way = 10
			ways_label()
	if e is InputEventKey and e.pressed and e.keycode >= KEY_0 and e.keycode <= KEY_9: # TEST
		m.Ways.way = e.keycode - KEY_0
		ways_label()
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .35):
		device = e.device
		hud.pad = true
	elif e is InputEventKey:
		hud.pad = false
	if state == "show" and e is InputEventMouseButton and e.pressed:
		invasion.handle("ok")
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and state in ["ready","paused","half","over"]:
		if state == "over" and run:
			go_on()
		elif state != "ready":
			begin()
		elif controls_screen.visible:
			if controls_screen.click(e.position):
				sfx.play("click")
		elif history_screen.visible:
			if history_screen.click(e.position):
				sfx.play("click")
		elif menu().click(e.position) and menu() != map_screen:
			sfx.play("click")

var ways_text: Label
func ways_label():
	if ways_text == null:
		ways_text = Label.new(); ways_text.z_index = 3000; ways_text.position = Vector2(16, 150)
		ways_text.add_theme_font_size_override("font_size", 22); ways_text.add_theme_color_override("font_outline_color", INK); ways_text.add_theme_constant_override("outline_size", 8)
		add_child(ways_text)
	ways_text.text = "Ball %d: %s   (bytt med 0-9, T = Egen ting, B = hitbokser)" % [m.Ways.way, m.Ways.NAMES[m.Ways.way]]

func pad_changed(id:int,connected:bool):
	if connected:
		device = id
		hud.pad = true
	elif id == device:
		var left := Input.get_connected_joypads()
		left.erase(id)
		hud.pad = not left.is_empty()
		if hud.pad:
			device = left[0]
		if state == "play":
			state = "paused"

func begin():
	if state in ["ready","over"]:
		if state == "ready" and not running and select.leads():
			m.starter = select.pick
		half = 1
		seconds = Run.HALF
		golden = false
		m.new_match()
		stadium.mend()
		hype = HYPE.kick_off
		m.reset(0)
		show_match(true)
		if relic_button():
			sfx.play("relic_ready")
		select.close()
		hud.found = &""
		lesson.on = false
		if learning or (run and run.solo and run.match_no == 1 and saves() and not Unlocks.taught()):
			lesson.look = look
			lesson.start(m)
		learning = false
	elif state == "half":
		half = 2
		seconds = Run.HALF
		m.reset(1)
		m.half_time()
		hype = HYPE.half
		m.wind = -m.wind # the wind turns at half-time
	if state == "paused":
		sfx.play("click")
		state = "play"
		return
	feel("")
	kick_off()

## 3, 2, 1 and the whistle: everyone gets ready before the ball rolls.
func kick_off():
	state = "count"
	count = COUNT
	sfx.play("click")

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]:
		away = what == NOTIFICATION_APPLICATION_FOCUS_OUT
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play":
		state = "paused"

func controls():
	var move := Input.get_vector("move_left","move_right","move_up","move_down")
	var stick := Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
	if stick.length() > DEADZONE:
		# Speed grows from zero at the edge of the dead zone, so there is no jerk.
		move = stick.normalized()*minf(1,(stick.length()-DEADZONE)/(.95-DEADZONE))
	return {"move":move,"sprint":Input.is_action_pressed("dash") or Input.get_joy_axis(device,JOY_AXIS_TRIGGER_RIGHT)>.35,"pass":Input.is_action_just_pressed("pass"),"shoot":Input.is_action_pressed("shoot") or Input.is_action_just_pressed("shoot"),"release":Input.is_action_just_released("shoot"),"cross":Input.is_action_just_pressed("cross"),"cross_hold":Input.is_action_pressed("cross"),"steered":true,"skill":Input.is_action_just_pressed("skill")}

## The menu screen that has the controls.
func menu():
	for screen in [title,intro,victory,upgrade,map_screen,setup]:
		if screen.visible and not (screen == title and title.leave >= 0):
			return screen
	return select

func browse(dt):
	if controls_screen.busy() or history_screen.busy():
		steer = ""
		return
	if menu() == select and (Input.is_action_just_pressed("skill") or Input.is_key_pressed(KEY_TAB) and not tab_down):
		tab_down = true
		controls_screen.open(look, hud.pad)
		sfx.play("click")
		return
	var screen = menu()
	tab_down = Input.is_key_pressed(KEY_TAB)
	title.pad = hud.pad
	intro.pad = hud.pad
	setup.pad = hud.pad
	upgrade.pad = hud.pad
	map_screen.pad = hud.pad
	if Input.is_action_just_pressed("start") or Input.is_action_just_pressed("pass") or (hud.pad and Input.is_action_just_pressed("menu")):
		if screen != select and screen != map_screen: # the map has sounds of its own
			sfx.play("click")
		screen.handle("ok")
		return
	if screen == upgrade and Input.is_action_just_pressed("relic"):
		upgrade.handle("relic") # the Spare Kit; upgrade.gd plays its own sound
		return
	if screen == select and Input.is_action_just_pressed("shoot"):
		to_title()
		sfx.play("click")
		return
	if screen != select and Input.is_action_just_pressed("shoot"):
		if screen.handle("back"):
			sfx.play("click")
		return
	if Input.is_action_just_pressed("cross") and screen in [setup,select]:
		if not setup.visible:
			open_run()
			sfx.play("click")
		elif setup.handle("reroll"):
			sfx.play("click")
		return
	var move: Vector2 = controls().move
	var to := ""
	if move.length() > .5:
		to = ("right" if move.x > 0 else "left") if absf(move.x) >= absf(move.y) else ("down" if move.y > 0 else "up")
	steer_wait -= dt
	if to != steer or (to != "" and steer_wait <= 0):
		steer_wait = .36 if to != steer else .14
		steer = to
		if to != "" and screen.handle(to) and screen != map_screen:
			sfx.play("click")

func _physics_process(dt):
	if Input.is_action_just_pressed("mute"):
		hud.muted = not hud.muted
		AudioServer.set_bus_mute(0,hud.muted)
	if Input.is_action_just_pressed("full"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_WINDOWED else DisplayServer.WINDOW_MODE_WINDOWED)
	if state == "ready":
		browse(dt)
		return
	if state == "show":
		if Input.is_action_just_pressed("start") or Input.is_action_just_pressed("pass"):
			invasion.handle("ok")
		return
	if state in ["play","count"] and Input.is_action_just_pressed("menu"):
		state = "paused"
		return
	if state == "goal":
		freeze -= dt
		if freeze <= 0 and golden:
			full_time()
		elif freeze <= 0:
			m.reset(1-hud.scorer)
			view.clear()
			feel("")
			kick_off()
		return
	if state == "count":
		if m.boss:
			m.boss.tick(dt)
			quay_events()
		var before := ceili(count)
		count -= dt
		if count <= 0:
			state = "play"
			sfx.play("whistle")
		elif ceili(count) < before:
			sfx.play("click")
		return
	if state != "play":
		if Input.is_action_just_pressed("start") or Input.is_action_just_pressed("menu"):
			if state == "over" and run:
				go_on()
			else:
				begin()
		elif state in ["paused","over"] and Input.is_action_just_pressed("skill"):
			var season: bool = run != null and state == "paused"
			line_up()
			if season: # it is saved: Continue on the start screen
				to_title()
			sfx.play("click")
		elif state == "paused" and lesson.on and Input.is_action_just_pressed("shoot"):
			lesson.stop(m)
			begin()
		return
	if not lesson.on: # time stands still while you learn
		seconds = maxf(0,seconds-dt*m.clock_rate())
	m.left = seconds
	if seconds <= 0 and not golden:
		# Level at the end: overtime, and the first goal wins.
		if m.score[0] == m.score[1] and half == 2:
			golden = true
			hype = HYPE.golden
			sfx.play("whistle")
			m.reset(0)
			view.clear()
			kick_off()
			return
		elif half == 1:
			state = "half"
			sfx.play("whistle")
			return
		else:
			full_time()
			return
	if relic_button() and Input.is_action_just_pressed("relic"):
		var used: StringName = m.use_relic()
		if used != &"":
			sfx.play({&"magic_sponge":"sponge",&"captain_armband":"armband"}.get(used,"relic_pick"))
	m.event = ""
	var old = m.ball
	var old_height: float = m.height
	var kicker: int = m.owner
	var rest: Array = m.cd.duplicate()
	var lunge: Array = m.tackle_cd.duplicate()
	var tackler: int = m.controlled # before a won ball or a pass moves you to someone else
	var pressed: Dictionary = controls()
	m.step(dt,pressed)
	lesson.pad = hud.pad
	lesson.watch(m,kicker,pressed.sprint,dt)
	view.step(m,old,old_height,kicker,dt)
	if m.touched >= 0 and m.Ways.way > 0:
		actors[m.touched].kick(m.cut)
		if m.v[m.touched].length() > 9:
			puffs.append([m.ball,.45])
	react(kicker,rest,lunge)
	timing_fx(tackler)
	trick_fx()
	simmer()
	wreck()
	quay_events()
	for i in 10:
		strides[i] += m.v[i].length()*dt*1.85
	if m.event != "":
		sfx.play(String(m.who[m.skill_by].sound) if m.event=="skill" else ("hit" if m.event in ["boil","slip"] else m.event))
		if m.event == "slip":
			for k in 8:
				sparks.append([screen(m.slip_at,.4),Vector2(randf_range(-160,160),randf_range(-300,-60)),randf_range(.25,.6),Color("f3ead2")])
		if m.event == "boil":
			pops.append([m.last_touch, "BOILED OVER", &"plain", 0.0, &"boil"])
			for k in 26:
				sparks.append([screen(m.p[m.last_touch],2.2),Vector2(randf_range(-200,200),randf_range(-420,-60)),randf_range(.4,1.0),LAVA.pick_random()])
		if m.event == "goal":
			state = "goal"
			freeze = 1.65
			if m.ball.y < 0: # yours: the end behind the goal goes off
				hype = maxf(hype, HYPE.goal)
			hud.scorer = 0 if m.ball.y < 0 else 1
			feel("cheer" if hud.scorer == 0 else "sulk","sulk" if hud.scorer == 0 else "cheer")
		if m.event in ["hit","shoot","save","goal"]:
			impact = .24 if m.event=="goal" else .09
			for k in (60 if state=="goal" else 9):
				sparks.append([screen(m.ball,m.height),Vector2(randf_range(-270,270),randf_range(-470,40)),randf_range(.25,1.3) if state=="goal" else .24,[GOLD,Color.WHITE,Color("ff6539")].pick_random()])

## Cinder with the ball: the hotter, the more sparks fly out of the top.
const LAVA := [Color("ffb52e"),Color("f2541b"),Color("fff2a8"),Color("eeeaf5")]
func simmer():
	if m.owner >= 0 and randf() < m.heat(m.owner) * .55:
		sparks.append([screen(m.p[m.owner],2.4),Vector2(randf_range(-70,70),randf_range(-260,-120)),randf_range(.25,.55),LAVA.pick_random()])

func react(kicker: int, rest: Array, lunge: Array):
	for i in 10:
		if m.cd[i] > rest[i]:
			actors[i].act("skill")
			view.special(m.p[i],MINE if i < 5 else THEIRS)
		elif m.tackle_cd[i] > lunge[i]:
			actors[i].act("tackle")
	match m.event:
		"shoot":
			actors[m.last_touch].act("header" if m.finish == "header" else "shoot")
		"pass":
			actors[kicker].act("cross" if m.vz > 1 else "pass")
		"save":
			actors[m.last_touch].act("save")
	roar = maxf(roar,{"goal":1.0,"save":.6,"shoot":.4,"hit":.25}.get(m.event,0.0))

## How good your timing was: "PERFECT!" with a chime, or what went wrong, over the player.
const TIMING := {"shot": "PERFECT!", "tackle": "PERFECT!", "volley": "PERFECT!", "header": "PERFECT!",
	"poke": "LOOSE BALL", "early": "MISSED", "wild": "HELD TOO LONG"}
func timing_fx(tackler: int):
	if m.timing == "":
		return
	var good: bool = TIMING[m.timing] == "PERFECT!"
	var i: int = m.last_touch if m.timing in ["shot","volley","header","wild"] else tackler
	pops = pops.filter(func(q): return q[4] != &"timing")
	pops.append([i, TIMING[m.timing], &"perfect" if good else &"plain", 0.0, &"timing"])
	if good:
		sfx.play("perfect")
		impact = maxf(impact, .12)
		for k in 14:
			sparks.append([screen(m.p[i], 1.0), Vector2.from_angle(TAU * k / 14.0) * 230 + Vector2(0, -120), .4, GOLD])

## What your tricks did this step (run/relic_hooks.gd fills m.hooks.fx): the trick's name pops
## up over the player, its family's sound plays and the pitch shows it: Chaos a dust ring and a
## shake, Tiki-taka a green streak along the pass, Cannon a flame behind the ball.
func trick_fx():
	if not m.hooks:
		return
	for e in m.hooks.fx:
		var fam: StringName = e.family
		var line: String = e.line
		if e.id == &"metronome":
			line = "%d IN A ROW" % e.n if e.n >= 2 else ""
		elif e.id == &"pile_on":
			line = "PILE-ON %d" % e.n
		if line != "":
			pops = pops.filter(func(q): return q[0] != e.who or q[4] != e.id) # the same trick again: only the newest
			pops.append([e.who, line, fam, 0.0, e.id])
		match fam:
			&"chaos": sfx.play("trick_chaos")
			&"cannon": sfx.play("trick_cannon")
			&"tiki": sfx.play("trick_tiki", pow(2.0, mini(e.n, 12) * 2 / 12.0) if e.n > 0 else 1.0)
		match e.kind:
			"ring":
				rings.append([e.at, 0.0, 1.0 + .35 * e.n])
				puffs.append([e.at, 1.0])
				impact = maxf(impact, .13)
				thud = maxf(thud, .1)
			"streak":
				streak = .8
			"flame":
				flame = 1.6

## Hard balls break the advertising boards, and whoever comes past a corner flag knocks it away.
const RUSH := 7.5 # m/s, a player this fast takes the flag with him
func wreck():
	for w in m.walls:
		var what: String = stadium.ram(w[0],w[1],w[2])
		if what != "":
			sfx.play("crate")
			impact = maxf(impact,.14 if what == "break" else .08)
			roar = maxf(roar,.7 if what == "break" else .35)
			for k in (22 if what == "break" else 7):
				sparks.append([screen(w[0]+w[1].normalized()*2.6,1.0),Vector2(randf_range(-240,240),randf_range(-380,-40)),randf_range(.3,.8),[Color("cf8f45"),Color("f0bd72"),Color("fff3d6")].pick_random()])
		if w[1].length() > 9 and w[2] < 2.2 and stadium.knock_flag(w[0],w[1]):
			sfx.play("hit")
	for i in 10:
		if absf(m.p[i].x) > Pitch.W - 1.7 and absf(m.p[i].y) > Pitch.L - 1.7 and m.v[i].length() > RUSH and stadium.knock_flag(m.p[i],m.v[i]):
			sfx.play("hit")

func clear_tricks():
	pops.clear()
	rings.clear()
	trail.clear()
	flame = 0.0
	streak = 0.0

## What happened on the quay since the last frame. Low, soft sounds only.
func quay_events():
	for e in m.yard.events + (m.boss.events if m.boss else []):
		match e[0]:
			"turn":
				sfx.play("horn")
			"land":
				sfx.play("crate")
				puffs.append([e[1],1.0])
				thud = maxf(thud,.08)
			"hit","smash":
				sfx.play("crate")
				for k in (16 if e[0] == "smash" else 4):
					sparks.append([screen(e[1],.8),Vector2(randf_range(-190,190),randf_range(-330,0)),randf_range(.25,.6),[Color("cf8f45"),Color("f0bd72"),Color("8a5526")].pick_random()])
	m.yard.events.clear()
	if m.boss:
		m.boss.events.clear()

func screen(pt:Vector2,h:float=0)->Vector2:
	return cam.unproject_position(Vector3(pt.x,h,pt.y))

func update_view(dt):
	var aim:Vector2 = m.ball*.83 + m.p[m.controlled]*.17 + m.bv.limit_length(20)*.13
	aim.x = clampf(aim.x*.64,7-Pitch.W,Pitch.W-7)
	aim.y = clampf(aim.y-3,6-Pitch.L,Pitch.L-8)
	focus = focus.lerp(aim,1-exp(-6*dt))
	zoom = lerpf(zoom,clampf(absf(m.ball.y)/Pitch.L - m.bv.length()*.019,-.3,1),1-exp(-3*dt))
	var dist := 36.5-zoom*3
	impact = maxf(0,impact-dt)
	thud = move_toward(thud,0,dt*.4)
	var center := Vector3(focus.x+sin(clock*106)*impact,0,focus.y+sin(clock*85)*thud)
	cam.position = center+Vector3(0,.767,.642)*dist
	cam.look_at(center)
	for i in 10:
		var a = actors[i]
		var size = factor(m.p[i])
		lifts[i] = move_toward(lifts[i],30.0 if m.airborne(i) else 0.0,190*dt)
		a.position = screen(m.p[i])-Vector2(0,lifts[i]*size)
		a.z_index = 110+int(m.p[i].y*3)
		var beyond: bool = m.owner == i and m.Ways.real() and m.ball.y < m.p[i].y - .25 # further up the pitch than he is
		if beyond or a.trap > .4: # his boot is on top of the ball
			a.z_index = 501
		a.scale = Vector2.ONE * .88 * size * m.rules[m.side(i)].get("size",1.0) # Boil Wash, Giant Porridge
		if state == "play" and i in range(5,9) and (m.dance > 0) != (a.feeling == "dance"):
			a.mood("dance" if m.dance > 0 else "") # Jukebox
		a.modulate = Color(.66,.74,.84) if m.stoned(i) else Color.WHITE
		a.held = m.owner == i
		a.on_ball = a.held and m.Ways.way > 0 and m.height < .3 and state in ["play","paused"]
		if a.on_ball: # where the ball is drawn, so the boot can go to it
			a.ball_at = (view.ball_spot(m) - a.position) / a.scale
			a.meet = m.meet
			a.tool = m.Ways.tool(m.who[i])
			a.sole = m.trapped if m.Ways.real() else false
			if m.Ways.way == 6:
				a.other = not m.far_boot
			a.manner = m.who[i].style if m.Ways.way in [4, 5, 9] or (m.Ways.way == 10 and m.v[i].length() <= 10) else (&"train" if m.Ways.way == 7 or (m.Ways.way == 10 and m.v[i].length() > 10 and m.who[i].style in [&"train", &"heavy"]) else (&"dancer" if m.Ways.way == 6 else &"electric"))
		a.pose(m.v[i] if state in ["play","paused"] else Vector2.ZERO,strides[i],m.power[i],m.stun[i])
	select.pad = hud.pad
	hud.state = state
	hud.seconds = seconds
	hud.half = half
	sky.set_kind(m.weather)
	stadium.set_weather(m.weather)
	sky.wind = m.wind
	sky.venue = stadium.venue
	hud.weather = m.Weather.label(m.weather) if m.weather != &"" else ""
	hud.golden = golden
	hud.count = count
	hud.clock = clock
	hud.lesson = lesson.on
	lesson.visible = lesson.on and state == "play"
	if m.hooks: # what a relic just did, see run/relic_hooks.gd
		m.hooks.news_time = maxf(0,m.hooks.news_time-dt)
		hud.news = m.hooks.news if m.hooks.news_time > 0 else ""
		hud.fired = m.hooks.fired if m.hooks.news_time > 0 else &""
		hud.fire_age = Hooks.SAY_TIME-m.hooks.news_time
	else:
		hud.news = ""
		hud.fired = &""
	update_marks(dt)
	var per := 0.0 # Metronome: the pass counter in the HUD
	if m.hooks and m.hooks.has_trick(&"metronome"):
		per = Hooks.Metronome.PER * (1.5 if m.hooks.tricks[&"metronome"] >= 2 else 1.0)
	var chain: int = m.chain[0] if per > 0 else -1
	hud.combo_age = 0.0 if chain > hud.combo else hud.combo_age + dt
	hud.combo = chain
	hud.combo_per = per
	hud.active = m.hooks.active() if relic_button() else &""
	hud.charged = hud.active != &"" and m.hooks.charged()
	hud.relic_key = Controls.label("relic",hud.pad)
	hud.down = MagicSponge.down(m) if m.stun.size() >= 5 else 0
	hud.queue_redraw()
	field.queue_redraw()

## The relic button works: player 1 in a solo run, with an active relic (see run/relic_hooks.gd).
func relic_button() -> bool:
	return run != null and running and run.solo and m.hooks != null and m.hooks.active() != &""

## Which relics sit under which of your players (run matches only), and how long each has been there.
func update_marks(dt):
	var have: Array = run.relics if run and running else []
	marks = Relics.marks(have,m.who.slice(0,5),m.weather,m.second_half)
	hud.relics = have
	var now := {}
	for i in 5:
		for id in marks[i]:
			var key := "%d:%s" % [i,id]
			now[key] = mark_age.get(key,-dt)+dt
	mark_age = now

func factor(pt:Vector2):
	return clampf(35.0 / maxf(10, -cam.to_local(Vector3(pt.x,0,pt.y)).z),.67,1.46)

## How exciting the match is right now, 0 to 1, for the music: goals, saves and shots, and a
## little for an attack close to either goal. Tackles do not count: they happen all the time.
func thrill() -> float:
	if state == "goal":
		return 1.0
	if state != "play":
		return 0.0
	return maxf(roar if roar > 0.35 else 0.0, 0.35 if m.owner >= 0 and m.owner % 5 != 4 and absf(m.ball.y) > ATTACK_AT and m.ball.y * (1 if m.owner >= 5 else -1) > 0 else 0.0)

func _process(dt):
	sfx.music("match" if state in ["play","count","goal","half","paused","show"] else "menu", state == "paused" or away, thrill(), hype > 0 and state in ["play","count","goal"])
	if state in ["play","count","goal"]:
		hype = maxf(0, hype - dt)
	clock += dt
	roar = maxf(0,roar-dt*(.3 if state in ["goal","over"] else .9))
	stadium.cheer(roar)
	if state not in ["ready","paused"]:
		for i in 10:
			if not (m.stoned(i) and m.power[i] < m.who[i].duration - .12): # a statue stands still
				actors[i].advance(dt)
	if state == "play":
		stomps()
	for s in puffs:
		s[1] -= dt*2.6
	puffs = puffs.filter(func(s):return s[1]>0)
	for s in sparks:
		s[0] += s[1]*dt
		s[1].y += 680*dt
		s[2] -= dt
	sparks = sparks.filter(func(s):return s[2]>0)
	age_tricks(dt)
	update_view(dt)

func age_tricks(dt):
	for q in pops:
		q[3] += dt
	pops = pops.filter(func(q): return q[3] < POP_TIME)
	for r in rings:
		r[1] += dt
	rings = rings.filter(func(r): return r[1] < .7)
	if state == "play":
		trail.append([m.ball, m.height])
		if trail.size() > 16:
			trail.pop_front()
	flame = maxf(0, flame - dt) if m.owner < 0 else 0.0
	streak = maxf(0, streak - dt)

## The heavy ones shake the ground: dust, a small bump of the camera, and a wobble in whoever is close.
func stomps():
	for i in 10:
		if not actors[i].stomped:
			continue
		puffs.append([m.p[i],1.0])
		if m.p[i].distance_to(m.ball) < 16:
			thud = maxf(thud,m.who[i].shake)
		for j in 10:
			if j != i and m.p[i].distance_to(m.p[j]) < 4.5:
				actors[j].jolt(1.1)

func oval(pt,r,c):
	field.draw_set_transform(pt,0,Vector2(1,.46))
	field.draw_circle(Vector2.ZERO,r,c,true,-1,true)
	field.draw_set_transform(Vector2.ZERO)

func paint():
	if m.boss:
		quay.paint_ground(field,m.boss)
	quay.paint_ground(field,m.yard)
	for s in puffs:
		oval(screen(s[0]),(44-22*s[1])*factor(s[0]),Color(.93,.95,.78,.34*s[1]))
	for r in rings: # Chaos: a ring of dust thrown out from the knockdown
		var k: float = r[1] / .7
		var at: Vector2 = screen(r[0])
		var size: float = factor(r[0]) * r[2]
		field.draw_set_transform(at,0,Vector2(1,.46))
		field.draw_arc(Vector2.ZERO,(30+110*sqrt(k))*size,0,TAU,40,Color(Tricks.FAMILIES.chaos.color,.75*(1-k)),(14-9*k)*size,true)
		field.draw_arc(Vector2.ZERO,(20+80*sqrt(k))*size,0,TAU,40,Color(.95,.9,.75,.45*(1-k)),6*size,true)
		field.draw_set_transform(Vector2.ZERO)
	for i in 10:
		var pos = screen(m.p[i])
		var size = factor(m.p[i])
		oval(pos,28*size,MINE if i < 5 else THEIRS)
		oval(pos,23*size,Color(0.02,.08,.13,.45))
		if i == m.controlled:
			oval(pos,34*size,INK)
			oval(pos,31*size,GOLD)
			oval(pos,25*size,MINE)
		if i == (m.runner if m.runner >= 0 else m.aimed): # who the pass goes to
			field.draw_set_transform(pos,0,Vector2(1,.46))
			for k in 6: # white and broken, so it is not taken for the ring of the one you steer
				var turn := clock * 1.2 + k * TAU / 6
				field.draw_arc(Vector2.ZERO,38*size,turn - .06,turn + .76,10,INK,11*size,true)
				field.draw_arc(Vector2.ZERO,38*size,turn,turn + .7,10,Color.WHITE,6*size,true)
			field.draw_set_transform(Vector2.ZERO)
		if m.power[i]>0:
			field.draw_line(pos,pos-m.v[i]*size*3,Color(1,.94,.6,.65),8)
	paint_run()
	view.paint_ground(field,m)
	view.paint_bones(field,m)

## Where a teammate runs while you hold Cross, and where the ball comes down when you let go.
func paint_run():
	var j: int = m.runner if m.runner >= 0 else m.run_on
	if j < 0 or state not in ["play","paused"]:
		return
	var from: Vector2 = m.p[j]
	var way: Vector2 = m.run_to - from
	var n := int(way.length() / 1.3)
	for k in range(1,n):
		var a := screen(from + way.normalized() * 1.3 * k)
		var b := screen(from + way.normalized() * (1.3 * k + .65))
		field.draw_line(a,b,INK,8,true)
		field.draw_line(a,b,Color.WHITE,4.5,true)
	var at := screen(m.run_to)
	field.draw_set_transform(at,0,Vector2(1,.46))
	for w in [[8,INK],[4.5,Color.WHITE]]:
		field.draw_line(Vector2(-13,-13),Vector2(13,13),w[1],w[0],true)
		field.draw_line(Vector2(13,-13),Vector2(-13,13),w[1],w[0],true)
	field.draw_set_transform(Vector2.ZERO)

## Small relic icons under your players' feet, in a line, only while they apply.
func paint_marks(front):
	if state not in ["play","count","goal","half","paused"]:
		return
	for i in 5:
		var ids: Array = marks[i]
		if ids.is_empty():
			continue
		var size := clampf(factor(m.p[i]),1.0,1.25)
		var w: float = hud.MARK_ICON*size
		var at: Vector2 = screen(m.p[i])+Vector2(-(ids.size()-1)*(w+3)*.5,23*size)
		for id in ids:
			hud.relic(front,id,at,w*hud.pop(mark_age.get("%d:%s" % [i,id],1.0)),look)
			at.x += w+3

func paint_front(front):
	var i = m.controlled
	var pt = actors[i].position - Vector2(0,100*factor(m.p[i])+3*sin(clock*5))
	for r in [11,7]:
		front.draw_colored_polygon(PackedVector2Array([pt+Vector2(-r,-r),pt+Vector2(r,-r),pt+Vector2(0,r*.4)]),INK if r==11 else GOLD)
	if m.charge>0:
		var at: float = clampf(m.gauge(),0,1)
		var gold: Vector2 = m.gold()
		front.draw_rect(Rect2(pt.x-48,pt.y-33,96,19),INK)
		front.draw_rect(Rect2(pt.x-44+88*gold.x,pt.y-29,88*(gold.y-gold.x),11),Color(GOLD,.5))
		front.draw_rect(Rect2(pt.x-44,pt.y-26,88*at,5),Color.WHITE if at < gold.x else (GOLD if at <= gold.y else THEIRS))
	paint_marks(front)
	view.paint_decoys(front,m)
	view.paint_dust(front,m)
	view.paint_warps(front,m)
	view.paint_tongues(front,m)
	paint_trail(front)
	view.paint_ball(front,m)
	if m.Ways.boxes:
		view.paint_boxes(front,m)
	for s in sparks:
		front.draw_line(s[0],s[0]+s[1].normalized()*9,s[3],4,true)
	paint_pops(front)

## Behind the ball: a flame after a Cannon shot, a green streak after a Tiki-taka pass.
func paint_trail(front):
	if trail.size() < 2 or (flame <= 0 and streak <= 0):
		return
	var n := trail.size()
	if flame > 0:
		var fade := minf(1.0, flame / .4)
		for k in n:
			var t := float(k) / (n - 1) # 0 the oldest, 1 at the ball
			var at: Vector2 = screen(trail[k][0], trail[k][1] + .25)
			var size: float = factor(trail[k][0])
			var r := (5.0 + 19.0 * t) * size * (1.0 + .18 * sin(clock * 40.0 + k * 1.7))
			front.draw_circle(at, r * 1.35, Color(.9, .15, .05, .45 * t * fade), true, -1, true)
			front.draw_circle(at, r, Color(1, .45 + .4 * t, .1, .85 * t * fade), true, -1, true)
			front.draw_circle(at, r * .5, Color(1, .97, .75, .95 * t * fade), true, -1, true)
	if streak > 0:
		var pts := PackedVector2Array()
		for k in n:
			pts.append(screen(trail[k][0], trail[k][1] + .2))
		var a := minf(1.0, streak / .5)
		var green: Color = Tricks.FAMILIES.tiki.color
		front.draw_polyline(pts, Color(green, .4 * a), 26, true)
		front.draw_polyline(pts, Color(green.lightened(.45), .95 * a), 9, true)
		front.draw_circle(pts[0], 12, Color(green, .5 * a), true, -1, true)

## The name of a trick that fired, over the player, rising and fading like a relic's pop.
func paint_pops(front):
	var stack := {} # pops already drawn over each player: the newest sits lowest, older ones above
	for n in range(pops.size() - 1, -1, -1):
		var q: Array = pops[n]
		var i: int = q[0]
		var above: int = stack.get(i, 0)
		stack[i] = above + 1
		var age: float = q[3]
		var col: Color = Tricks.FAMILIES.get(q[2], {}).get("color", GOLD if q[2] == &"perfect" else Color.WHITE)
		var size: float = factor(m.p[i])
		var at: Vector2 = actors[i].position - Vector2(0, (128 + 40 * age + 38 * above) * size)
		var a := clampf((POP_TIME - age) / .4, 0, 1)
		var grow: float = hud.pop(age)
		var line: String = q[1]
		var h := 22.0 * size * grow
		var w: float = hud.cut_width(line, h, hud.style(look).cut)
		var ink := Color(INK, a)
		if Tricks.FAMILIES.has(q[2]):
			hud.glyph(front, q[2], at - Vector2(w * .5 + h * .9, 0), h * 1.5, Color(col, a), ink)
		hud.cut(front, line, at + Vector2(h * .2, 0), h, Color(col, a), 0, look, ink)
