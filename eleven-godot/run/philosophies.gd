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
##   pace            running speed of the whole team, times
##   short           speed of passes along the ground, times
##   long            speed of crosses and long balls, times
##   head            power of headers, times
##   shot            power of every shot with the foot, times
## "bars" is what the style card shows, 1 to 5 each, in the order of BARS. "crew" are the figures
## on the card, the first in front, and "mood" is what they do there (figure.gd).
## Character modifiers: {"to": "all" | {"tag": t} | {"id": id}, "stat": name, "mul" or "add": value}

const NEUTRAL := {"accel": 63.0, "tackle_stun": .32}

const BARS := ["Tackles", "Passes", "Long balls", "Shots", "Pace"]

const TABLE := {
	&"sunday_league": {
		"name": "Sunday League",
		"pitch": "Just mates and a ball. One extra reroll in the draft.",
		"cost": "Good at nothing. Bad at nothing.",
		"bars": [3, 3, 3, 3, 3],
		"crew": [&"platypus", &"skull", &"moth"],
		"mood": "lazy",
		"rules": {},
		"mods": [],
		"likes": [],
	},
	&"bruisers": {
		"name": "Bruisers",
		"pitch": "Hard tackles, fast long balls and headers that hurt.",
		"cost": "Slow short passes, softer shots, slow off the mark.",
		"bars": [5, 1, 5, 2, 2],
		"crew": [&"troll", &"chilli", &"yeti"],
		"mood": "angry",
		"rules": {"tackle_stun": .52, "accel": 56.5, "short": .88, "long": 1.2, "head": 1.25, "shot": .97},
		"mods": [],
		"likes": [&"heavy", &"angry"],
	},
	&"counter_punch": {
		"name": "Counter Punch",
		"pitch": "Win the ball and the whole team sprints for 3 s.",
		"cost": "A step slower otherwise. Hold it for 6 s and passes slow down.",
		"bars": [3, 2, 3, 3, 4],
		"crew": [&"hound", &"gull", &"skull"],
		"mood": "ready",
		"rules": {"pace": .97, "win_boost": {"speed": 1.12, "time": 3.0}, "slow_possession": {"after": 6.0, "pass": .85}},
		"mods": [],
		"likes": [&"greedy", &"beast", &"bones"],
	},
	&"tiki_taka": {
		"name": "Tiki-Taka",
		"pitch": "Every pass in a row makes the next pass and shot quicker.",
		"cost": "Weak tackles, and shots from over 20 m lose power.",
		"bars": [1, 5, 2, 3, 3],
		"crew": [&"king", &"inky", &"chameleon"],
		"mood": "dance",
		"rules": {"tackle_stun": .26, "chain": {"per": .04, "max": 5}, "long_shot": {"range": 20.0, "power": .75}},
		"mods": [],
		"likes": [&"sneaky", &"hopper", &"flier"],
	},
	&"gadget_fc": {
		"name": "Gadget FC",
		"pitch": "Specials come back a quarter faster.",
		"cost": "Everyone runs a little slower.",
		"bars": [3, 3, 3, 3, 2],
		"crew": [&"platypus", &"chameleon", &"king"],
		"mood": "present",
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
