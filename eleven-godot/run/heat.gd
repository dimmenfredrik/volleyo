extends RefCounted
## Heat: harder levels you unlock by winning, like Ascension in Slay the Spire. Win a run on
## your highest heat (not in Baby Mode) and the next one opens. Each level keeps every rule
## below it and adds one more, so the top is all of them at once. The rules are the same team
## knobs a difficulty turns (see run/difficulty.gd).
const Difficulty = preload("res://run/difficulty.gd")

## The season without heat is meant to be won in the first few tries; the top is meant to take
## many. "plan" is how much of their plan the teams play (PLANS in run/opponents.gd), "boss" how
## much of its extra strength the final has (Run.BOSS), "lives" what it costs you: the newest
## level that has the key decides.
const LEVELS := [
	{"name": "No heat", "pitch": "The season as it comes. A fair start.", "you": {}, "them": {"pace": .945, "cpu_think": 1.15, "cpu_reflex": .92}, "plan": .35, "boss": .65},
	{"name": "Hard tackles", "pitch": "Their tackles keep you down longer.", "you": {}, "them": {"tackle_stun": 1.4}},
	{"name": "Game plans", "pitch": "The teams play their plans for real.", "you": {}, "them": {}, "plan": .7},
	{"name": "Sharp keepers", "pitch": "Their keepers read shots earlier.", "you": {}, "them": {"cpu_reflex": 1.2}},
	{"name": "Quick feet", "pitch": "Every opponent runs a little faster.", "you": {}, "them": {"pace": 1.04, "accel": 1.05}},
	{"name": "A real final", "pitch": "The crew of the final holds nothing back.", "you": {}, "them": {}, "boss": 1.0},
	{"name": "Heavy legs", "pitch": "Your own team runs a little slower.", "you": {"pace": .95}, "them": {}},
	{"name": "No mercy", "pitch": "They aim closer to the posts, and their keepers dive further.", "you": {}, "them": {"cpu_aim": 1.25, "cpu_reflex": 1.15}},
	{"name": "Quick minds", "pitch": "They play their whole plan, and faster.", "you": {}, "them": {"cpu_think": .85}, "plan": 1.0},
	{"name": "Full speed", "pitch": "Every opponent runs faster still.", "you": {}, "them": {"pace": 1.04}},
	{"name": "Last chance", "pitch": "You start the season with one life less.", "you": {}, "them": {}, "lives": -1},
]
const TOP := 10

static var path := "user://progress.cfg"

static func find(level: int) -> Dictionary:
	return LEVELS[clampi(level, 0, TOP)]

## The value of "plan", "boss" or "lives" at this level.
static func part(level: int, key: String) -> float:
	for k in range(clampi(level, 0, TOP), -1, -1):
		if LEVELS[k].has(key):
			return LEVELS[k][key]
	return 0.0

## Every rule up to this level, both teams, home (you) first.
static func apply(level: int, home: Dictionary, away: Dictionary):
	for k in clampi(level, 0, TOP) + 1:
		Difficulty.tune(home.rules, LEVELS[k].you)
		Difficulty.tune(away.rules, LEVELS[k].them)

## The highest heat you may pick with this style: every style climbs its own ladder.
static func unlocked(style: StringName) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return 0
	return clampi(int(cfg.get_value("heat", String(style), 0)), 0, TOP)

## After a run is won: opens the next heat for its style if this was the highest one. Returns
## the new level when one opened, else -1.
static func won(level: int, mode: int, style: StringName) -> int:
	if mode == Difficulty.Mode.BABY or level < unlocked(style) or level >= TOP:
		return -1
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("heat", String(style), level + 1)
	cfg.save(path)
	return level + 1

## Heat was once one ladder for everything. What you had opened goes to the styles you have won
## with, or to all of them when no season in the history says which.
static func share_out(seasons: Array, styles: Array):
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section_key("heat", "unlocked"):
		return
	var level := int(cfg.get_value("heat", "unlocked"))
	var won_with := seasons.filter(func(r): return r.end == "champions").map(func(r): return StringName(r.style))
	for style in styles:
		if style in won_with or won_with.is_empty():
			cfg.set_value("heat", String(style), maxi(level, int(cfg.get_value("heat", String(style), 0))))
	cfg.erase_section_key("heat", "unlocked")
	cfg.save(path)
