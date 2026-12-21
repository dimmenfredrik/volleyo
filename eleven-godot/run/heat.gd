extends RefCounted
## Heat: harder levels you unlock by winning, like Ascension in Slay the Spire. Win a run on
## your highest heat (not in Baby Mode) and the next one opens. Each level keeps every rule
## below it and adds one more, so heat 5 is all five at once. The rules are the same team
## knobs a difficulty turns (see run/difficulty.gd).
const Difficulty = preload("res://run/difficulty.gd")

## Each step is about as big as the others: the run bot loses a few more runs at each one.
const LEVELS := [
	{"name": "No heat", "pitch": "The season as it comes.", "you": {}, "them": {}},
	{"name": "Hard tackles", "pitch": "Their tackles keep you down longer.", "you": {}, "them": {"tackle_stun": 1.4}},
	{"name": "Sharp keepers", "pitch": "Their keepers read shots earlier.", "you": {}, "them": {"cpu_reflex": 1.2}},
	{"name": "Quick feet", "pitch": "Every opponent runs a little faster.", "you": {}, "them": {"pace": 1.03, "accel": 1.05}},
	{"name": "Heavy legs", "pitch": "Your own team runs a little slower.", "you": {"pace": .95}, "them": {}},
	{"name": "No mercy", "pitch": "They aim closer to the posts, and their keepers dive further.", "you": {}, "them": {"cpu_aim": 1.25, "cpu_reflex": 1.15}},
]
const TOP := 5

static var path := "user://progress.cfg"

static func find(level: int) -> Dictionary:
	return LEVELS[clampi(level, 0, TOP)]

## Every rule up to this level, both teams, home (you) first.
static func apply(level: int, home: Dictionary, away: Dictionary):
	for k in range(1, clampi(level, 0, TOP) + 1):
		Difficulty.tune(home.rules, LEVELS[k].you)
		Difficulty.tune(away.rules, LEVELS[k].them)

## The highest heat you may pick.
static func unlocked() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return 0
	return clampi(int(cfg.get_value("heat", "unlocked", 0)), 0, TOP)

## After a run is won: opens the next heat if this was the highest one. Returns the new level
## when one opened, else -1.
static func won(level: int, mode: int) -> int:
	if mode == Difficulty.Mode.BABY or level < unlocked() or level >= TOP:
		return -1
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("heat", "unlocked", level + 1)
	cfg.save(path)
	return level + 1
