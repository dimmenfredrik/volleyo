extends RefCounted
## Football philosophies: the starting deck of a run. A philosophy is team rules plus
## modifiers on characters, the same kind of data upgrades will use. Numbers are first guesses
## for testing, see PROGRESSION_DESIGN.md section 18. Text shown in the game is English.
##
## Team rules the match understands (match.gd, NEUTRAL lists every key and its plain value):
##   accel           how fast players reach their running speed (m/s per second)
##   tackle_stun     seconds a standing tackle knocks the ball carrier down
##   win_boost       {"speed": x, "time": s}: whole team faster after winning the ball
##   slow_possession {"after": s, "pass": x}: passes slower after holding the ball long
##   chain           {"per": x, "max": n}: each completed pass in a row speeds passes and shot charge
##   long_shot       {"range": m, "power": x}: shots from farther out lose power
## Character modifiers: {"to": "all" | {"tag": t} | {"id": id}, "stat": name, "mul" or "add": value}

const NEUTRAL := {"accel": 63.0, "tackle_stun": .32}

const TABLE := {
	&"sunday_league": {
		"name": "Sunday League",
		"pitch": "No tricks. Just football.",
		"cost": "",
		"rules": {},
		"mods": [],
		"likes": [],
	},
	&"bruisers": {
		"name": "Bruisers",
		"pitch": "Tackles knock people down for longer.",
		"cost": "Slower off the mark.",
		"rules": {"tackle_stun": .45, "accel": 53.5},
		"mods": [],
		"likes": [&"heavy", &"angry"],
	},
	&"counter_punch": {
		"name": "Counter Punch",
		"pitch": "The whole team speeds up for 3 s after winning the ball.",
		"cost": "Passes slow down after 8 s on the ball.",
		"rules": {"win_boost": {"speed": 1.15, "time": 3.0}, "slow_possession": {"after": 8.0, "pass": .9}},
		"mods": [],
		"likes": [&"greedy", &"beast", &"bones"],
	},
	&"tiki_taka": {
		"name": "Tiki-Taka",
		"pitch": "Every pass in a row makes the next pass and shot quicker.",
		"cost": "Shots from over 20 m lose a quarter of their power.",
		"rules": {"chain": {"per": .04, "max": 5}, "long_shot": {"range": 20.0, "power": .75}},
		"mods": [],
		"likes": [&"sneaky", &"hopper", &"flier"],
	},
	&"gadget_fc": {
		"name": "Gadget FC",
		"pitch": "Specials come back a quarter faster.",
		"cost": "Everyone runs a little slower.",
		"rules": {},
		"mods": [{"to": "all", "stat": "cooldown", "mul": .75}, {"to": "all", "stat": "speed", "mul": .95}],
		"likes": [],
	},
}

## The four in the first test. The rest wait until these are proven.
const FIRST := [&"sunday_league", &"bruisers", &"counter_punch", &"tiki_taka"]

static func find(id: StringName) -> Dictionary:
	assert(TABLE.has(id), "Unknown philosophy %s" % id)
	return TABLE[id]

## Every rule key with this philosophy's value, or the plain one.
static func rules(id: StringName) -> Dictionary:
	var out := NEUTRAL.duplicate(true)
	out.merge(find(id).rules, true)
	return out
