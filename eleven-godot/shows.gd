extends RefCounted
## The scripts of the short films behind the pick screens, played by showreel.gd (see REEL there
## for the format). who(): a character uses its special. pick(): what a relic, a trick or an
## upgrade does. tunnel(): two teams before a run. entrance(): a boss comes on to its own ground.
## They only show; every number lives where the match reads it.
const Roster = preload("res://characters/roster.gd")
const Relics = preload("res://run/relics.gd")
const Tricks = preload("res://run/tricks.gd")
const GOLD := Color("ffd34a")
const GOAL := 1150.0 # where the goal stands
const NET := Vector2(1200, 430)
const GLOVES := Vector2(1090, 470) # where their keeper waits

static func still(x: float, y: float) -> Array:
	return [[0, x, y]]

static func film(tone: Color, length: float, cast: Array, path: Array, ball: Array, do: Array, more := {}) -> Dictionary:
	var out := {"len": length, "tone": tone, "cast": cast, "path": path, "ball": ball, "do": do, "place": "ground"}
	out.merge(more, true)
	return out

# ---------------------------------------------------------------- what a character can do

const TONE := {&"gull": Color("8fd6ff"), &"troll": Color("a4d65e"), &"inky": Color("ff8a6b"), &"king": Color("7fe08a"), &"bucket": Color("b9c6d8"),
	&"skull": Color("f3e4c4"), &"hound": Color("e8a45c"), &"moth": Color("c9a6ff"), &"chilli": Color("ff5f4a"), &"yeti": Color("9fe4ff"),
	&"chameleon": Color("8be36a"), &"platypus": Color("5fd0c0"), &"docker": Color("ffb54a"), &"spike": Color("8fd06a"), &"rocket": Color("d8e06a"),
	&"cinder": Color("ff7a3d"), &"wally": Color("a9c8ff"), &"bandit": Color("c3b8d8"), &"zorb": Color("b6ff6a"), &"blorg": Color("8dffb0"), &"grim": Color("b7b0c8")}

static func who(id: StringName) -> Dictionary:
	var me := String(id)
	var tone: Color = TONE.get(id, GOLD)
	match id:
		&"gull":
			return film(tone, 4.6, [[me, 0], ["hound", 1], ["troll", 1]],
				[[[0, 600, 480], [1.3, 680, 480], [1.75, 1170, 470], [2.3, 1210, 470]], [[0, 930, 495], [1.2, 880, 490], [1.7, 760, 495]], still(1060, 425)],
				[["hold", 0, 0]], [[1.3, "act", 0, "skill"], [1.3, "fast", 0, .7], [1.35, "say", 0, "WHOOSH!"], [1.3, "act", 1, "tackle"], [2.4, "mood", 0, "cheer"], [2.6, "mood", 1, "sulk"]])
		&"troll", &"rocket":
			return film(tone, 5.0, [[me, 0], ["chilli", 1], ["gull", 1], ["king", 1]],
				[[[0, 580, 485], [1.4, 600, 485], [2.5, 1190, 485]], still(820, 490), still(970, 470), still(1100, 498)],
				[["hold", 0, 0]], [[.6, "mood", 0, "angry"], [1.3, "mood", 0, ""], [1.4, "act", 0, "charge"], [1.4, "fast", 0, 1.1], [1.4, "dust", 0],
				[1.8, "stun", 1, 5.0], [1.8, "shake", 10], [1.8, "say", 1, "BONK!"], [2.05, "stun", 2, 5.0], [2.05, "shake", 12], [2.32, "stun", 3, 5.0], [2.32, "shake", 14], [2.32, "say", 3, "CRUNCH!"], [2.9, "mood", 0, "cheer"]])
		&"inky":
			return film(tone, 4.6, [[me, 0], ["king", 1]],
				[[[0, 600, 480], [2.4, 600, 480], [4.6, 860, 480]], [[0, 1230, 470], [1.4, 1060, 470], [2.6, 1040, 470]]],
				[["hold", 0, 1], ["fly", 1.65, .4, 0, 40], ["hold", 2.05, 0]], [[1.3, "act", 0, "skill"], [1.3, "prop", "arm", 0, .8, 1], [1.7, "say", 0, "MINE NOW!"], [2.2, "mood", 1, "sulk"]])
		&"king":
			return film(tone, 4.6, [[me, 0], ["hound", 1], ["chilli", 1]],
				[[[0, 580, 480], [1.3, 720, 480], [2.0, 1070, 480], [2.6, 1170, 480]], [[0, 1050, 490], [1.3, 960, 488], [1.9, 760, 490]], [[0, 1200, 465], [1.3, 1060, 470], [1.9, 860, 470]]],
				[["hold", 0, 0]], [[1.3, "hop", 0, .75, 190], [1.3, "act", 0, "leap"], [1.35, "act", 1, "tackle"], [1.4, "act", 2, "tackle"], [1.6, "say", 0, "HOP!"], [2.05, "shake", 6], [2.05, "dust", 0], [2.7, "mood", 0, "cheer"]])
		&"skull":
			return film(tone, 5.0, [[me, 0], ["hound", 1]],
				[[[0, 640, 480], [1.2, 860, 480], [2.6, 1120, 480], [3.0, 1160, 480]], [[0, 520, 485], [.5, 540, 485], [1.95, 900, 485], [2.2, 960, 490]]],
				[["hold", 0, 0]], [[1.2, "act", 0, "skill"], [1.25, "prop", "bone", Vector2(890, 492), .72, 0], [1.95, "stun", 1, 5.0], [1.95, "say", 1, "WHOOPS!"], [1.95, "shake", 12], [1.95, "dust", 1], [3.1, "mood", 0, "cheer"]])
		&"hound":
			return film(tone, 4.8, [[me, 0], ["troll", 1]],
				[[[0, 580, 485], [1.2, 640, 485], [2.3, 1130, 480], [2.7, 1170, 480]], [[0, 900, 470], [1.5, 880, 472]]],
				[["hold", 0, 0], ["fly", 1.2, .95, Vector2(1180, 490), 150], ["hold", 2.3, 0]], [[1.15, "act", 0, "shoot"], [1.3, "say", 0, "FETCH!"], [1.4, "fast", 0, .9], [2.8, "mood", 0, "cheer"], [2.6, "mood", 1, "sulk"]])
		&"moth":
			return film(tone, 5.4, [[me, 0], ["hound", 1], ["chilli", 1]],
				[[[0, 860, 465], [1.6, 860, 465], [3.2, 1180, 460]], [[0, 540, 495], [1.3, 740, 490], [4.4, 860, 490]], [[0, 1230, 500], [1.3, 1040, 498], [4.4, 960, 498]]],
				[["hold", 0, 0]], [[1.1, "act", 0, "skill"], [1.15, "prop", "cloud", Vector2(880, 440), 4.0, 0], [1.3, "say", 0, "ACHOO!"], [2.2, "mood", 1, "lazy"], [2.2, "mood", 2, "lazy"], [3.4, "mood", 0, "cheer"]])
		&"chilli", &"cinder":
			return film(tone, 4.8, [[me, 0], ["gull", 1], ["hound", 1], ["king", 1]],
				[still(900, 480), [[0, 560, 470], [1.3, 740, 475], [1.55, 740, 475], [1.8, 620, 475]], [[0, 1260, 500], [1.3, 1050, 495], [1.55, 1050, 495], [1.8, 1180, 497]], [[0, 1100, 412], [1.3, 960, 430], [1.55, 960, 430], [1.8, 1040, 415]]],
				[["hold", 0, 0]], [[.2, "mood", 0, "angry"], [1.3, "mood", 0, ""], [1.4, "act", 0, "skill"], [1.55, "prop", "boom", 0, .6, 0], [1.55, "shake", 24], [1.55, "say", 0, "BOOM!"], [1.55, "stun", 1, 5.0], [1.55, "stun", 2, 5.0], [1.55, "stun", 3, 5.0], [2.6, "mood", 0, "cheer"]])
		&"chameleon":
			return film(tone, 4.6, [[me, 0], ["gull", 1], ["troll", 1]],
				[[[0, 640, 485], [2.4, 640, 485], [4.6, 900, 485]], still(1190, 420), [[0, 960, 495], [4.6, 900, 495]]],
				[["hold", 0, 1], ["fly", .8, .8, Vector2(960, 440), 300], ["fly", 1.6, .35, 0, 60], ["hold", 1.95, 0]], [[.75, "act", 1, "pass"], [1.2, "act", 0, "skill"], [1.3, "prop", "tongue", 0, .75, 0], [1.75, "say", 0, "SLURP!"], [2.3, "mood", 1, "sulk"]])
		&"platypus":
			return film(tone, 5.0, [[me, 0], ["hound", 1], ["skull", 1]],
				[[[0, 560, 480], [1.2, 800, 480], [2.6, 1130, 430], [3.0, 1170, 430]], [[0, 1220, 498], [1.4, 1010, 492], [1.9, 860, 488]], [[0, 540, 500], [1.2, 560, 500], [2.0, 690, 495]]],
				[["hold", 0, 0]], [[1.2, "act", 0, "skill"], [1.2, "prop", "decoy", Vector2(800, 486), 3.8, me], [1.5, "act", 1, "tackle"], [2.0, "say", 1, "GOT HIM!"], [2.9, "say", 2, "...HUH?"], [3.1, "mood", 0, "cheer"], [3.2, "mood", 1, "sulk"]])
		&"bucket", &"yeti", &"spike":
			return film(tone, 4.6, [[me, 0], ["gull", 1], ["king", 1]],
				[[[0, 1090, 470], [1.35, 1090, 470], [1.6, 1080, 452], [4.6, 1080, 460]], [[0, 580, 480], [1.1, 700, 485]], [[0, 760, 420], [1.1, 840, 425]]],
				[["hold", 0, 1], ["fly", 1.25, .4, 0, 80], ["hold", 1.65, 0]], [[0, "mood", 0, "ready"], [1.2, "act", 1, "shoot"], [1.25, "hot", .4], [1.45, "act", 0, "save"], [1.65, "shake", 8], [1.65, "say", 0, "NOPE!"], [2.2, "mood", 0, "cheer"], [2.1, "mood", 1, "sulk"], [2.3, "mood", 2, "sulk"]], {"goal": GOAL})
		&"docker":
			return film(tone, 4.8, [[me, 0], ["king", 1]],
				[[[0, 600, 480], [2.4, 600, 480], [3.6, 960, 480]], [[0, 1210, 470], [1.6, 1040, 475]]],
				[["hold", 0, 1], ["fly", 1.7, .5, Vector2(930, 490), 90]], [[1.0, "act", 0, "skill"], [1.1, "say", 0, "DELIVERY!"], [1.1, "prop", "crate", Vector2(1040, 475), .6, 0], [1.7, "shake", 20], [1.7, "stun", 1, 5.0], [1.7, "dust", 1], [3.7, "mood", 0, "cheer"]])
		&"wally":
			return film(tone, 4.8, [[me, 0], ["gull", 1], ["hound", 1]],
				[[[0, 580, 485], [1.3, 640, 485], [2.2, 1140, 485]], still(860, 490), still(1050, 475)],
				[["hold", 0, 0]], [[1.3, "act", 0, "skill"], [1.3, "fast", 0, .9], [1.4, "say", 0, "WHEEE!"], [1.65, "stun", 1, 5.0], [1.65, "shake", 10], [2.0, "stun", 2, 5.0], [2.0, "shake", 14], [3.0, "mood", 0, "cheer"]])
		&"bandit":
			return film(tone, 4.6, [[me, 0], ["king", 1]],
				[[[0, 580, 485], [1.0, 640, 485], [1.8, 1000, 490], [2.5, 1190, 485]], [[0, 1200, 465], [1.5, 960, 465], [3.0, 860, 465]]],
				[["hold", 0, 1], ["hold", 1.65, 0]], [[1.5, "act", 0, "skill"], [1.0, "fast", 0, 1.4], [1.7, "say", 0, "YOINK!"], [2.6, "mood", 0, "cheer"], [3.0, "mood", 1, "sulk"]])
		&"zorb":
			return film(tone, 4.8, [[me, 0], ["troll", 1], ["hound", 1]],
				[[[0, 640, 480], [2.6, 640, 480], [4.8, 860, 480]], still(960, 495), [[0, 1190, 470]]],
				[["fly", 0, 1.0, Vector2(1130, 490), 0], ["fly", 1.4, 1.0, 0, 210], ["hold", 2.4, 0]], [[1.2, "act", 0, "skill"], [1.3, "prop", "beam", 0, 1.1, 0], [1.5, "say", 0, "COME HERE!"], [2.5, "mood", 2, "sulk"]])
		&"blorg":
			return film(tone, 4.6, [[me, 0], ["hound", 1], ["troll", 1]],
				[[[0, 580, 480], [1.35, 700, 480], [1.37, 1130, 465], [4.6, 1180, 465]], [[0, 1000, 490], [1.3, 830, 488]], still(960, 430)],
				[["hold", 0, 0]], [[1.25, "act", 0, "skill"], [1.35, "prop", "warp", Vector2(700, 480), .6, Vector2(1130, 465)], [1.45, "say", 0, "POP!"], [1.6, "mood", 1, "sulk"], [2.2, "mood", 0, "cheer"]])
		&"grim":
			return film(tone, 4.8, [[me, 0], ["hound", 1], ["chilli", 1]],
				[still(890, 480), [[0, 1250, 492], [1.2, 1130, 490], [1.6, 960, 488], [1.9, 1090, 492]], [[0, 520, 495], [1.3, 640, 492], [1.75, 820, 490], [2.05, 690, 495]]],
				[["hold", 0, 0]], [[1.3, "act", 0, "skill"], [1.3, "say", 0, "STONE!"], [1.3, "act", 1, "tackle"], [1.6, "stun", 1, 5.0], [1.6, "shake", 9], [1.75, "stun", 2, 5.0], [1.75, "shake", 9], [1.75, "say", 2, "CLONK!"], [3.0, "mood", 0, "cheer"]])
	return film(tone, 5.0, [[me, 0]], [[[0, 640, 480], [2.0, 1000, 480]]], [["hold", 0, 0]], [[2.2, "mood", 0, "cheer"]])

# ---------------------------------------------------------------- what a card does

## Your team sprints away from one of theirs.
static func sprint(tone: Color, icon, say: String, more := {}) -> Dictionary:
	return film(tone, 4.4, [["hound", 0], ["skull", 0], ["king", 0], ["troll", 1]],
		[[[0, 560, 440], [1.2, 640, 440], [2.4, 1190, 440]], [[0, 540, 498], [1.2, 610, 498], [2.5, 1110, 498]], [[0, 640, 468], [1.2, 720, 468], [2.4, 1000, 468]], [[0, 700, 412], [4.4, 960, 412]]],
		[["hold", 0, 2]], [[.5, "prop", "icon", Vector2(900, 210), 3.6, icon], [1.2, "fast", 0, 1.3], [1.2, "fast", 1, 1.3], [1.2, "fast", 2, 1.3], [1.25, "big", say, 2.6], [2.7, "mood", 0, "cheer"], [2.8, "mood", 1, "cheer"]], more)

## Skull shoots at their goal. how: "goal", "saved", "post".
static func shot(tone: Color, icon, say: String, how := "goal", extra := [], more := {}) -> Dictionary:
	var ball := [["hold", 0, 0], ["fly", 1.3, .38, NET if how != "post" else Vector2(1104, 420), 90, 0]]
	var do := [[.3, "prop", "icon", Vector2(860, 200), 3.8, icon], [0, "mood", 1, "ready"], [1.2, "act", 0, "shoot"], [1.3, "hot", .45], [1.45, "act", 1, "save"]]
	if how == "goal":
		do += [[1.68, "goal"], [1.68, "shake", 14], [1.7, "big", say, 2.4], [2.0, "mood", 0, "cheer"], [2.1, "mood", 1, "sulk"]]
	elif how == "saved":
		ball = [["hold", 0, 0], ["fly", 1.3, .38, 1, 70, 0], ["hold", 1.68, 1]]
		do += [[1.7, "big", say, 2.4]]
	else:
		ball.append(["fly", 1.68, .7, Vector2(880, 480), 150])
		do += [[1.68, "shake", 10], [1.68, "say", 1, "PONG!"], [1.9, "big", say, 2.4]]
	var path := [[[0, 600, 470], [1.1, 690, 470]], [[0, GLOVES.x, GLOVES.y], [1.4, GLOVES.x, GLOVES.y], [1.65, GLOVES.x - 10, 452]]]
	return film(tone, 4.8, [["skull", 0], ["bucket", 1]], path, ball, do + extra, {"goal": GOAL}.merged(more, true))

## They shoot at your goal. how: "saved" or "wide" or "soft".
static func guard(tone: Color, icon, say: String, how := "saved") -> Dictionary:
	var ball := [["hold", 0, 1], ["fly", 1.3, .5, 0, 80], ["hold", 1.8, 0]]
	if how == "wide":
		ball = [["hold", 0, 1], ["fly", 1.3, .6, Vector2(1330, 330), 120]]
	elif how == "soft":
		ball = [["hold", 0, 1], ["fly", 1.3, 1.3, 0, 130], ["hold", 2.6, 0]]
	var at: float = {"saved": 1.8, "wide": 1.8, "soft": 2.6}[how]
	return film(tone, 4.8, [["bucket", 0], ["gull", 1]], [still(1090, 470), [[0, 600, 470], [1.1, 690, 470]]], ball,
		[[.3, "prop", "icon", Vector2(860, 200), 3.8, icon], [0, "mood", 0, "ready"], [1.2, "act", 1, "shoot"], [1.0 if how == "saved" else at - .2, "act", 0, "save"], [at, "big", say, 2.2], [at + .3, "mood", 0, "cheer"], [at + .3, "mood", 1, "sulk"]], {"goal": GOAL})

## Troll wins the ball with a tackle. after: what comes of it.
static func tackle(tone: Color, icon, say: String, after := [], more := {}) -> Dictionary:
	return film(tone, 4.8, [["troll", 0], ["gull", 1], ["king", 1]],
		[more.get("run", [[0, 580, 490], [1.0, 640, 490], [1.5, 900, 488]]), [[0, 1220, 480], [1.5, 930, 484]], [[0, 1230, 440], [1.5, 1080, 440]]],
		[["hold", 0, 1], ["hold", 1.5, 0]], [[.3, "prop", "icon", Vector2(860, 200), 3.8, icon], [1.1, "act", 0, "tackle"], [1.5, "stun", 1, 5.0], [1.5, "shake", 14], [1.5, "dust", 1], [1.55, "big", say, 2.6], [2.6 if after.is_empty() else 3.4, "mood", 0, "cheer"]] + after)

## A special, and there it is again. d: the pause between the two.
static func again(tone: Color, icon, say: String) -> Dictionary:
	return film(tone, 4.8, [["gull", 0], ["hound", 1], ["troll", 1]],
		[[[0, 560, 480], [.9, 600, 480], [1.3, 840, 478], [2.2, 880, 478], [2.6, 1170, 475]], [[0, 740, 498], [1.0, 720, 498]], [[0, 1020, 495], [2.0, 1000, 495]]],
		[["hold", 0, 0]], [[.2, "prop", "icon", Vector2(900, 200), 4.0, icon], [.9, "act", 0, "skill"], [.9, "fast", 0, .5], [1.35, "prop", "clock", 0, .8, 0], [2.2, "act", 0, "skill"], [2.2, "fast", 0, .5], [2.2, "big", say, 2.2], [2.9, "mood", 0, "cheer"]])

## Something comes down from above and the team likes it, or not.
static func item(tone: Color, icon, say: String, prop := "", mood := "cheer", first := "lazy") -> Dictionary:
	var do := [[.2, "prop", "icon", Vector2(890, 230), 4.4, icon], [1.3, "shake", 6], [1.3, "big", say, 3.0]]
	for i in 3:
		do += [[0, "mood", i, first], [1.4 + i * .1, "mood", i, mood]]
	if prop != "":
		do.append([1.3, "prop", prop, Vector2(890, 452), 3.2, 0])
	return film(tone, 4.8, [["hound", 0], ["king", 0], ["skull", 0]], [still(660, 470), still(890, 490), still(1120, 470)], [["hold", 0, 1]], do)

## Three passes, and a shot when shoot is true.
static func passes(tone: Color, icon, say: String, extra := []) -> Dictionary:
	return film(tone, 5.4, [["skull", 0], ["king", 0], ["bucket", 1]],
		[[[0, 600, 490], [1.0, 600, 490], [2.3, 860, 488]], [[0, 820, 415], [3.0, 900, 415]], [[0, GLOVES.x, GLOVES.y]]],
		[["hold", 0, 0], ["fly", .8, .4, 1, 14], ["hold", 1.2, 1], ["fly", 1.5, .4, 0, 14], ["hold", 1.9, 0], ["fly", 2.7, .36, NET, 80]],
		[[.2, "prop", "icon", Vector2(860, 180), 4.6, icon], [.75, "act", 0, "pass"], [1.45, "act", 1, "pass"], [2.62, "act", 0, "shoot"], [2.7, "hot", .45], [2.8, "act", 2, "save"], [3.06, "goal"], [3.06, "shake", 14], [3.1, "big", say, 2.0], [3.3, "mood", 0, "cheer"], [3.3, "mood", 1, "cheer"], [3.5, "mood", 2, "sulk"]] + extra, {"goal": GOAL})

## The film of a card: {"relic": id}, {"trick": id} or {"stat": id}.
static func pick(c: Dictionary) -> Dictionary:
	if c.has("relic"):
		return relic(c.relic)
	if c.has("trick"):
		return trick(c.trick)
	if c.has("players"):
		return who(c.players[0])
	match c.stat:
		&"speed": return sprint(Color("8fd6ff"), &"", "FASTER!")
		&"shot_power": return shot(Color("ffc23a"), &"", "HARDER SHOTS!")
		&"cooldown": return again(Color("c9a6ff"), &"", "READY SOONER!")
		&"keeping": return guard(Color("7fe08a"), &"", "READS IT EARLIER!")
	return who(&"inky").merged({"do": who(&"inky").do + [[1.7, "big", "FURTHER, LONGER!", 2.4]]}, true)

static func relic(id: StringName) -> Dictionary:
	var blue := Color("8fd6ff")
	var red := Color("ff7a5a")
	var teal := Color("3fd6c9")
	match id:
		&"gull": return film(blue, 4.6, [["gull", 0], ["hound", 1]], [[[0, 560, 480], [1.4, 780, 485], [2.3, 1180, 470]], [[0, 1120, 498], [1.3, 960, 495]]],
			[["fly", 0, .1, Vector2(810, 492), 0], ["hold", 1.35, 0]], [[.2, "prop", "icon", Vector2(900, 200), 4.0, id], [1.4, "fast", 0, 1.0], [1.45, "big", "LOOSE BALL? FLY!", 2.4], [2.5, "mood", 0, "cheer"]])
		&"troll": return tackle(Color("a4d65e"), id, "DOWN FOR LONGER!")
		&"inky":
			var f := who(&"inky")
			return f.merged({"do": f.do + [[.2, "prop", "icon", Vector2(900, 200), 4.0, id], [1.8, "big", "REACHES FURTHER!", 2.2]]}, true)
		&"king": return again(GOLD, id, "BACK SOONER!")
		&"bucket": return guard(blue, id, "SAW IT COMING!")
		&"skull": return shot(GOLD, id, "HARDER SHOTS!")
		&"hound": return film(Color("e8a45c"), 4.8, [["hound", 0], ["king", 1]], [[[0, 700, 480], [1.2, 760, 480], [1.7, 760, 480], [2.7, 1080, 485], [3.0, 1080, 485]], [[0, 1050, 475], [1.1, 800, 475], [2.7, 1130, 470]]],
			[["hold", 0, 0], ["hold", 1.15, 1], ["hold", 2.7, 0]], [[.2, "prop", "icon", Vector2(900, 200), 4.2, id], [1.15, "say", 1, "MINE!"], [1.7, "fast", 0, 1.1], [1.75, "big", "GET IT BACK!", 2.4], [2.65, "act", 0, "tackle"], [2.7, "stun", 1, 4.0], [2.7, "shake", 10], [3.3, "mood", 0, "cheer"]])
		&"moth", &"air_horn":
			var horn := id == &"air_horn"
			return film(Color("ffe08a"), 5.0, [["moth", 0], ["gull", 0], ["troll", 1], ["bucket", 1]], [[[0, 780, 470], [1.7, 930, 470]], still(580, 440), [[0, 880, 492], [1.7, 990, 494]], still(GLOVES.x + 10, GLOVES.y)],
				[["hold", 0, 1], ["fly", .8, 1.0, Vector2(960, 330), 170], ["fly", 1.8, .4, NET, 30]], [[.2, "prop", "icon", Vector2(760, 170), 4.4, id], [.75, "act", 1, "cross"], [1.35, "hop", 0, .9, 120], [1.6, "act", 0, "header"], [1.8, "hot", .5], [2.7 if horn else 1.95, "act", 3, "save"], [2.2, "goal"], [2.2, "shake", 14], [2.2, "big", "HARDER HEADERS, LATE KEEPER!" if horn else "HIGHER THAN THEM!", 2.4], [2.6, "mood", 0, "cheer"], [3.4, "mood", 3, "sulk"]], {"goal": GOAL})
		&"chilli":
			var f := who(&"troll")
			return f.merged({"tone": red, "do": f.do + [[.2, "prop", "icon", Vector2(900, 200), 4.4, id], [2.35, "big", "LASTS LONGER!", 2.2]]}, true)
		&"yeti": return sprint(blue, id, "FASTER IN SNOW AND RAIN!", {"weather": "snow"})
		&"chameleon": return again(Color("c9a6ff"), id, "ABRACADABRA!")
		&"platypus": return guard(teal, id, "HE AIMS WIDER!", "wide")
		&"orange": return sprint(Color("ffa53a"), id, "FASTER AFTER HALF-TIME!")
		&"var_screen": return film(red, 5.0, [["bucket", 0], ["gull", 1]], [still(1090, 470), [[0, 600, 470], [1.1, 690, 470]]], [["hold", 0, 1], ["fly", 1.3, .4, NET, 90]],
			[[.2, "prop", "icon", Vector2(860, 200), 4.6, id], [1.2, "act", 1, "shoot"], [1.5, "act", 0, "save"], [1.7, "goal"], [1.7, "say", 1, "GOAL!"], [1.8, "mood", 1, "cheer"], [2.7, "shake", 16], [2.7, "big", "NO GOAL!", 2.2], [2.8, "mood", 0, "dance"], [2.8, "mood", 1, "sulk"]], {"goal": GOAL})
		&"grandma_scarf": return sprint(red, id, "WARM AND FAST!", {"weather": "snow"})
		&"dented_post": return shot(GOLD, id, "SO CLOSE! NOW FASTER!", "post", [[1.9, "fast", 0, 1.2]])
		&"underdog_collar": return sprint(red, id, "BEHIND? BITE BACK!", {"board": "0 - 1"})
		&"first_aid": return revive(teal, id, "ALL MENDED!", 1)
		&"chewed_die": return item(GOLD, id, "ROLL AGAIN!", "cards")
		&"rabbit_foot": return item(Color("7fe08a"), id, "PLAY IT AGAIN!", "", "cheer", "sulk")
		&"magic_sponge": return revive(GOLD, id, "EVERYBODY UP!", 3)
		&"captain_armband": return sprint(GOLD, id, "12 SECONDS FLAT OUT!")
		&"spare_kit": return film(teal, 4.8, [["king", 0], ["troll", 1], ["cinder", 1], ["moth", 1], ["platypus", 1]],
			[still(620, 480), [[0, 960, 470], [1.6, 960, 470], [2.4, 1420, 470]], [[0, 1130, 490], [1.6, 1130, 490], [2.3, 1450, 490]], [[0, 1400, 470], [2.2, 1400, 470], [3.1, 950, 470]], [[0, 1450, 490], [2.3, 1450, 490], [3.2, 1120, 490]]], [["hold", 0, 0]],
			[[.2, "prop", "icon", Vector2(860, 200), 4.4, id], [0, "mood", 1, "angry"], [0, "mood", 2, "angry"], [1.4, "mood", 1, ""], [1.4, "mood", 2, ""], [1.5, "big", "ANOTHER TEAM, PLEASE!", 2.8], [3.2, "mood", 0, "cheer"]])
		&"snooze_button": return tackle(Color("c9a6ff"), id, "FIVE MORE MINUTES!", [[1.8, "prop", "zzz", 1, 2.9, 0]])
		&"soggy_pretzel": return guard(Color("e8b46a"), id, "SOGGY SHOT!", "soft")
		&"jukebox": return shot(Color("ff7ac0"), id, "DANCE BREAK!", "saved", [[1.9, "prop", "notes", 1, 2.8, 0], [1.9, "mood", 1, "dance"], [2.0, "mood", 0, "dance"]])
		&"egg_timer": return sprint(red, id, "LAST 20 SECONDS!", {"board": "0:20"})
		&"rusty_trophy": return item(Color("d99a5a"), id, "ONE EXTRA AFTER EVERY WIN!", "cards")
		&"golden_boot": return shot(GOLD, id, "MUCH HARDER!", "goal", [[1.68, "shake", 26], [1.68, "stun", 1, 4.0]])
		&"big_clock": return item(red, id, "TIME FLIES!", "clock")
		&"boil_wash":
			var f := sprint(blue, id, "SMALL AND QUICK!")
			return f.merged({"do": f.do + [[.7, "size", 0, .62], [.7, "size", 1, .62], [.7, "size", 2, .62], [.7, "shake", 5]]}, true)
		&"giant_porridge": return shot(red, id, "BIG AND STRONG!", "goal", [[.6, "size", 0, 1.35], [.6, "shake", 8], [1.68, "stun", 1, 4.0]])
		&"photocopier": return item(teal, id, "EVERY UPGRADE COUNTS TWICE!", "cards")
		&"battering_ram": return film(red, 4.6, [["hound", 0], ["troll", 1]], [[[0, 560, 480], [1.0, 640, 480], [2.3, 1160, 480]], still(920, 482)], [["hold", 0, 0]],
			[[.2, "prop", "icon", Vector2(860, 200), 4.2, id], [1.0, "fast", 0, 1.3], [1.7, "stun", 1, 5.0], [1.7, "shake", 18], [1.7, "dust", 1], [1.75, "big", "OUT OF THE WAY!", 2.4], [2.6, "mood", 0, "cheer"]])
		&"boxing_glove": return win_and_shoot(red, id, "CHARGED AT ONCE!")
		&"race_flag":
			var f := sprint(blue, id, "KEEPER HAS IT? GO!")
			return f.merged({"cast": [["hound", 0], ["skull", 0], ["bucket", 0], ["troll", 1]], "path": [f.path[0], f.path[1], [[0, 590, 468], [4.4, 620, 468]], f.path[3]]}, true)
		&"springy_laces", &"through_ball": return pass_and_go(Color("7fe08a"), id, "PASS AND GO!")
		&"disco_ball": return passes(Color("ff7ac0"), id, "DAZZLED!", [[2.0, "prop", "notes", 2, 2.4, 0], [2.6, "stun", 2, 3.0]])
		&"paper_pads": return revive(Color("f3e4c4"), id, "UP TWICE AS FAST!", 1)
		&"lucky_socks": return shot(Color("7fe08a"), id, "FIRST GOAL COUNTS DOUBLE!", "goal", [], {"board": "2 - 0"})
	return item(GOLD, id, String(Relics.find(id).name).to_upper() + "!")

## n of your players lie there, and get up.
static func revive(tone: Color, icon, say: String, n: int) -> Dictionary:
	var do := [[.1, "prop", "icon", Vector2(890, 210), 4.6, icon], [1.7, "big", say, 2.8], [1.7, "shake", 6]]
	for i in 3:
		if i < n:
			do.append([.05, "stun", i, 1.75 + i * .12])
		do.append([2.3 + i * .12, "mood", i, "cheer"])
	return film(tone, 4.8, [["king", 0], ["hound", 0], ["skull", 0]], [still(880, 495), still(660, 455), still(1110, 455)], [["fly", 0, .1, Vector2(990, 495), 0]], do)

static func pass_and_go(tone: Color, icon, say: String) -> Dictionary:
	return film(tone, 4.8, [["hound", 0], ["king", 0], ["troll", 1]],
		[[[0, 580, 485], [1.0, 640, 485], [2.0, 1090, 485], [2.6, 1170, 480]], [[0, 800, 415], [3.0, 860, 415]], [[0, 880, 495], [4.8, 820, 495]]],
		[["hold", 0, 0], ["fly", .9, .4, 1, 14], ["hold", 1.3, 1], ["fly", 1.5, .55, 0, 60], ["hold", 2.05, 0]], [[.2, "prop", "icon", Vector2(900, 180), 4.2, icon], [.85, "act", 0, "pass"], [1.05, "fast", 0, 1.2], [1.1, "big", say, 2.6], [1.45, "act", 1, "pass"], [2.8, "mood", 0, "cheer"]])

static func win_and_shoot(tone: Color, icon, say: String) -> Dictionary:
	return film(tone, 4.8, [["troll", 0], ["gull", 1], ["bucket", 1]], [[[0, 560, 490], [.9, 640, 488], [1.3, 800, 485]], [[0, 1000, 480], [1.3, 830, 484]], still(GLOVES.x, GLOVES.y)],
		[["hold", 0, 1], ["hold", 1.3, 0], ["fly", 1.8, .38, NET, 80]], [[.2, "prop", "icon", Vector2(860, 200), 4.2, icon], [.9, "act", 0, "tackle"], [1.3, "stun", 1, 5.0], [1.3, "shake", 10], [1.72, "act", 0, "shoot"], [1.8, "hot", .5], [1.95, "act", 2, "save"], [2.18, "goal"], [2.18, "shake", 18], [2.2, "big", say, 2.2], [2.5, "mood", 0, "cheer"], [2.6, "mood", 2, "sulk"]], {"goal": GOAL})

static func trick(id: StringName) -> Dictionary:
	var tone: Color = Tricks.color(id)
	var say: String = Tricks.find(id).pop.trim_suffix("!") + "!"
	match id:
		&"bulldozer":
			return tackle(tone, id, say, [[1.6, "fast", 0, 1.3], [1.6, "act", 0, "charge"], [2.0, "stun", 2, 4.0], [2.0, "shake", 14]], {"run": [[0, 580, 490], [1.0, 640, 490], [1.5, 900, 488], [2.0, 1050, 455], [2.5, 1200, 470]]})
		&"pile_on":
			var f := sprint(tone, id, say)
			return f.merged({"path": [f.path[0], f.path[1], f.path[2], [[0, 780, 412]]], "do": f.do + [[.9, "stun", 3, 5.0], [.9, "shake", 14], [.9, "dust", 3], [.7, "act", 0, "tackle"]]}, true)
		&"shockwave":
			return tackle(tone, id, say, [[1.5, "prop", "boom", 1, .6, 0], [1.6, "stun", 2, 4.0], [1.6, "shake", 24]])
		&"bone_rattle":
			var f := who(&"skull")
			return f.merged({"tone": tone, "cast": f.cast + [["gull", 1], ["king", 1]], "path": f.path + [[[0, 700, 425], [2.1, 880, 430]], [[0, 1180, 498], [2.1, 1040, 498]]], "do": f.do + [[1.95, "prop", "boom", Vector2(900, 490), .5, 0], [2.05, "stun", 2, 4.0], [2.1, "stun", 3, 4.0], [2.1, "big", say, 2.2]]}, true)
		&"one_two", &"metronome":
			return passes(tone, id, say, [] if id == &"one_two" else [[1.2, "count", 1], [1.9, "count", 2]])
		&"through_ball": return pass_and_go(tone, id, say)
		&"sweeper":
			return film(tone, 4.8, [["bucket", 0], ["gull", 1], ["hound", 0]], [[[0, 560, 480], [1.0, 580, 480], [2.6, 1060, 480]], [[0, 1000, 495], [1.6, 820, 495], [2.4, 740, 495]], [[0, 760, 415], [2.8, 1150, 415]]], [["hold", 0, 0]],
				[[.2, "prop", "icon", Vector2(860, 190), 4.2, id], [1.0, "fast", 0, 1.6], [1.1, "big", say, 2.6], [1.5, "act", 1, "tackle"], [3.0, "mood", 0, "cheer"]])
		&"long_range":
			return shot(tone, id, say, "goal", [], {"board": "+ 2"})
		&"curler":
			var f := shot(tone, id, say)
			f.ball[1] = ["fly", 1.3, .75, NET, 170, -95]
			for e in f.do:
				if e[0] > 1.6 and e[0] < 3:
					e[0] += .37
			return f
		&"rebound":
			var f := shot(tone, id, say, "saved")
			f.ball = [["hold", 0, 0], ["fly", 1.3, .36, 1, 70], ["fly", 1.68, .5, 0, 130], ["hold", 2.2, 0], ["fly", 2.5, .36, NET, 80]]
			f.do += [[2.42, "act", 0, "shoot"], [2.5, "hot", .4], [2.86, "goal"], [2.86, "shake", 14], [3.1, "mood", 0, "cheer"], [3.1, "mood", 1, "sulk"]]
			return f
		&"tongue_shot":
			return film(tone, 5.0, [["chameleon", 0], ["gull", 1], ["bucket", 1]], [still(640, 485), still(930, 415), still(GLOVES.x, GLOVES.y)], [["hold", 0, 1], ["fly", .8, .6, Vector2(840, 450), 230], ["fly", 1.4, .3, 0, 50], ["hold", 1.7, 0], ["fly", 1.95, .4, NET, 90]],
				[[.2, "prop", "icon", Vector2(860, 170), 4.4, id], [.75, "act", 1, "pass"], [1.0, "act", 0, "skill"], [1.05, "prop", "tongue", 0, .7, 0], [1.95, "hot", .5], [2.1, "act", 2, "save"], [2.35, "goal"], [2.35, "shake", 14], [2.4, "big", say, 2.2], [2.6, "mood", 0, "cheer"], [2.7, "mood", 2, "sulk"]], {"goal": GOAL})
	return sprint(tone, id, say)

# ---------------------------------------------------------------- two teams, and a boss

## The players' tunnel: yours from the left, theirs from the right, captains nose to nose.
static func tunnel(mine: Array, theirs: Array) -> Dictionary:
	var cast := []
	var path := []
	var do := []
	for side in 2:
		var squad: Array = [mine, theirs][side]
		var way := 1 if side == 0 else -1
		for i in squad.size():
			var x: float = 640 - way * (96 + i * 108)
			var y: float = 446 if i % 2 == 0 else 418
			cast.append([String(squad[i]), side])
			path.append([[0, x - way * 620, y], [.2 + i * .12, x - way * 620, y], [1.5 + i * .14, x, y]])
			var at := cast.size() - 1
			do.append([1.9 + i * .14, "mood", at, "angry" if i == 0 else ["ready", "present", "ready", "lazy"][(i - 1) % 4]])
	do += [[2.0, "shake", 7]]
	return {"len": 3.0, "once": true, "tone": GOLD, "place": "tunnel", "zoom": .74, "cast": cast, "path": path, "ball": [], "do": do}

const SPOTS := [[300, 444], [108, 434], [492, 434], [204, 404], [396, 404]] # where a boss and the crew end up
const ON := 2.0 # seconds until the boss is there

## A boss comes on. squad: the leader first. ground: the venue, &"quay" for the final.
static func entrance(squad: Array, ground: StringName) -> Dictionary:
	var lead: StringName = squad[0]
	var cast := []
	var path := []
	var do := [[0, "size", 0, 1.28], [ON, "shake", 26], [ON, "dust", 0], [ON + .5, "mood", 0, "angry"]]
	for i in squad.size():
		cast.append([String(squad[i]), 1, lead])
		var at: Array = SPOTS[i]
		if i > 0: # the crew runs on, two from each side, and makes room
			var way := -1 if i % 2 else 1
			var x := 640 + way * (190 + (i - 1) / 2 * 150)
			path.append([[0, 640 + way * (900 + i * 60), at[1]], [.2, 640 + way * (900 + i * 60), at[1]], [1.4 + i * .1, x, at[1]], [3.7, x, at[1]], [4.5, at[0], at[1]]])
			do.append([1.7 + i * .1, "mood", i, "ready"])
			do.append([3.6, "mood", i, ""])
	var here := Vector2(640, 440)
	var way_in := [[0, 640, 440], [3.7, 640, 440], [4.5, 300, 440]]
	match lead:
		&"spike": # grows out of the sand
			do += [[0, "rise", 0, ON], [.9, "dust", 0], [.9, "shake", 8], [1.4, "shake", 12]]
		&"rocket": # a snail at full speed
			way_in = [[0, 1700, 440], [1.2, 1700, 440], [ON, 640, 440], [3.7, 640, 440], [4.5, 300, 440]]
			do += [[1.2, "fast", 0, .9], [1.2, "act", 0, "charge"], [1.2, "shake", 8]]
		&"wally": # on his belly over the ice
			way_in = [[0, -400, 440], [1.0, -400, 440], [ON, 640, 440], [3.7, 640, 440], [4.5, 300, 440]]
			do += [[1.05, "act", 0, "skill"], [1.0, "fast", 0, 1.0]]
		&"cinder": # thrown out of the volcano
			do += [[0, "drop", 0, ON], [1.1, "shake", 14], [ON, "prop", "boom", 0, .7, 0]]
		&"grim": # a statue falls off the roof
			do += [[0, "drop", 0, ON], [ON, "act", 0, "skill"]]
		&"blorg": # beamed down
			do += [[0, "drop", 0, ON], [.7, "prop", "light", here, 1.8, 0], [ON, "prop", "warp", here, .6, here]]
		&"docker": # a crate comes down, and he is in it
			do += [[0, "rise", 0, ON], [1.2, "prop", "crate", here, .8, 0]]
		_:
			do += [[0, "drop", 0, ON]]
	path.push_front(way_in)
	return {"len": 5.0, "once": true, "tone": TONE.get(lead, GOLD), "place": String(ground), "zoom": .86, "face": 1, "cast": cast, "path": path, "ball": [], "do": do}
