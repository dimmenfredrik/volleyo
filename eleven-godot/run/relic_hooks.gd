extends RefCounted
## Relics that react to what happens in a match, the way relics and powers work in Slay the
## Spire 2: every handler has the same hooks, all empty, and fills in only the ones it needs.
## The match calls this dispatcher at a few fixed points (see match.gd: new_match, half_time
## and the goal line). Relics are always the home side's (you).
##
## Online both sides must work out the same match, so a hook reads and changes match state only:
## no dice, no clock, nothing from outside the match. Handlers run in ORDER, never in the order
## you found the relics, so two relics give the same result whichever came first.

## The fixed order: a relic that calls a goal off goes before one that reacts to the goal.
const ORDER := [&"var_screen", &"orange"]
const SAY_TIME := 2.2 # seconds the HUD shows what a relic did

## The base: every hook, empty.
class Hook:
	var used := false # for once-a-match relics; ready again at every new match
	## Kick-off of a new match.
	func before_match(_m) -> void:
		pass
	## The second half starts (or, first to N, someone reaches half the target).
	func after_half_time(_m) -> void:
		pass
	## The ball is over the line for team (0 you, 1 them). false: the goal does not count.
	func goal_counts(_m, _team: int) -> bool:
		return true
	## A goal that counted.
	func after_goal(_m, _team: int) -> void:
		pass

## Half-time Orange: your team runs 25 % faster in the second half.
class HalfTimeOrange extends Hook:
	const PACE := 1.25
	func after_half_time(m) -> void:
		var r: Dictionary = m.rules[0].duplicate()
		r["pace"] = float(r.get("pace", 1.0)) * PACE
		m.rules[0] = r
		m.hooks.say("HALF-TIME ORANGE!", &"orange")

## Broken VAR Screen: their first goal of the match does not count.
class BrokenVar extends Hook:
	func goal_counts(m, team: int) -> bool:
		if team != 1 or used:
			return true
		used = true
		m.hooks.say("VAR: NO GOAL!", &"var_screen")
		return false

static func handler(id: StringName) -> Hook:
	match id:
		&"orange": return HalfTimeOrange.new()
		&"var_screen": return BrokenVar.new()
	return null

var hooks: Array = []
var target := 0 # goals that win, 0 for a timed match
var home := {} # your rules as the match began, so a new match starts clean
var news := "" # what the last relic did, for the HUD; the HUD clears it
var news_time := 0.0
var fired := &"" # the relic that said it, so the HUD can make its icon jump

## rules: your team's rules from Run.teams(), with "relics" and "target" in them.
func _init(rules: Dictionary):
	var ids: Array = rules.get("relics", [])
	target = rules.get("target", 0)
	home = rules
	for id in ORDER:
		if id in ids:
			hooks.append(handler(id))

func say(line: String, id := &"") -> void:
	news = line
	fired = id
	news_time = SAY_TIME

func before_match(m) -> void:
	m.rules[0] = home
	for h in hooks:
		h.used = false
		h.before_match(m)

func half_time(m) -> void:
	for h in hooks:
		h.after_half_time(m)

func goal_counts(m, team: int) -> bool:
	for h in hooks:
		if not h.goal_counts(m, team):
			return false
	return true

## First to N has no half-time: it comes when either side reaches half the target, rounded up
## (2 of 3, 3 of 5). Asked from the score and the match's own second_half, not counted here.
func after_goal(m, team: int) -> void:
	for h in hooks:
		h.after_goal(m, team)
	if target > 0 and not m.second_half and maxi(m.score[0], m.score[1]) * 2 >= target:
		m.half_time()
