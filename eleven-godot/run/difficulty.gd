extends RefCounted
## Difficulty for a run: Baby, Normal or Hardcore. A mode only multiplies team rules, so the
## match and the brains never ask which mode is on. Numbers are first guesses for testing.
##
## Rules a mode (or an opponent, see run/opponents.gd) can turn, all plain 1.0 when missing:
##   pace        running speed of the whole team
##   accel       how fast they get going (multiplies the philosophy's value)
##   tackle_stun how long their tackles knock you down (multiplies too)
##   cpu_wait    how long CPU players wait before they tackle (higher = gentler)
##   cpu_think   how long CPU players hold the ball before they pass or shoot (higher = slower)
##   cpu_aim     how close to the post CPU players aim (lower = easier to save)
##   cpu_lob     how gladly CPU players cross instead of passing along the ground (higher = more)
##   cpu_reflex  how far ahead a CPU keeper reads a shot (lower = easier to score)

## The plans of the teams (PLANS in run/opponents.gd) turn these, from 1.0 (off) to 2.0 (all of it):
##   cpu_press   a second player goes for the ball
##   cpu_mark    they stand in the way of your passes
##   cpu_watch   their keeper leans to the corner you shoot at most
##   cpu_range   from how far out they shoot (multiplies the distance)
##   cpu_shot    how hard they shoot (multiplies the speed)

enum Mode { BABY, NORMAL, HARDCORE }

const TABLE := [
	{
		"name": "Baby Mode",
		"pitch": "Try things out. Nobody minds. No achievements.",
		"achievements": false,
		"you": {"pace": 1.08},
		"them": {"pace": .86, "accel": .8, "tackle_stun": .6, "cpu_aim": .55, "cpu_reflex": .55},
	},
	{
		"name": "Normal",
		"pitch": "The game as it is meant to be played.",
		"achievements": true,
		"you": {},
		"them": {"pace": .96, "cpu_aim": .88, "cpu_reflex": .88},
	},
	{
		"name": "Hardcore",
		"pitch": "They read you, close you down and punish every mistake.",
		"achievements": true,
		"you": {},
		"them": {"pace": 1.1, "accel": 1.15, "tackle_stun": 1.3, "cpu_aim": 1.3, "cpu_reflex": 1.5},
	},
]

static func find(mode: int) -> Dictionary:
	return TABLE[clampi(mode, 0, TABLE.size() - 1)]

## Multiplies the rules in place and gives them back.
static func tune(rules: Dictionary, mods: Dictionary) -> Dictionary:
	for key in mods:
		rules[key] = float(rules.get(key, 1.0)) * mods[key]
	return rules

## Both teams' rules after the mode, home (you) first. warm_up: the first match of a run is a
## real warm-up on every mode, so a harder mode only makes it easier, never harder.
static func apply(mode: int, home: Dictionary, away: Dictionary, warm_up := false):
	var m := find(mode)
	tune(home.rules, m.you)
	if not warm_up or mode < Mode.NORMAL:
		tune(away.rules, m.them)
