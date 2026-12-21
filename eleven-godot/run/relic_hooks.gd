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
const ORDER := [&"var_screen", &"orange", &"magic_sponge", &"captain_armband"]
const Relics = preload("res://run/relics.gd")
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
	## Every step of play, dt seconds. For effects that last a while.
	func tick(_m, _dt: float) -> void:
		pass
	## An active relic: you pressed the relic button. false: nothing to do, keep it for later.
	func use(_m) -> bool:
		return false

## Magic Sponge (active, once a match): every fallen player of yours gets up at once.
class MagicSponge extends Hook:
	func use(m) -> bool:
		if down(m) == 0:
			return false # nobody to help: keep it
		for i in 5:
			m.stun[i] = 0.0
		m.hooks.say("MAGIC SPONGE!", &"magic_sponge")
		return true
	static func down(m) -> int:
		return range(5).filter(func(i): return m.stun[i] > 0).size()

## Captain's Armband (active, once a match): the whole team sprints flat out for ten seconds.
class CaptainArmband extends Hook:
	const PACE := 1.25
	const ACCEL := 1.2
	const TIME := 10.0
	var left := 0.0
	func before_match(_m) -> void:
		left = 0.0
	func use(m) -> bool:
		left = TIME
		var r: Dictionary = m.rules[0].duplicate()
		r["pace"] = float(r.get("pace", 1.0)) * PACE
		r["accel"] = float(r.get("accel", 63.0)) * ACCEL
		m.rules[0] = r
		m.hooks.say("CAPTAIN'S ARMBAND!", &"captain_armband")
		return true
	func tick(m, dt: float) -> void:
		if left <= 0:
			return
		left -= dt
		if left <= 0:
			var r: Dictionary = m.rules[0].duplicate()
			r["pace"] = float(r.get("pace", 1.0)) / PACE
			r["accel"] = float(r.get("accel", 63.0)) / ACCEL
			m.rules[0] = r

## Half-time Orange: your team runs 25 % faster in the second half.
class HalfTimeOrange extends Hook:
	const PACE := 1.04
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
		&"magic_sponge": return MagicSponge.new()
		&"captain_armband": return CaptainArmband.new()
	return null

var hooks: Array = []
var target := 0 # goals that win, 0 for a timed match
var home := {} # your rules as the match began, so a new match starts clean
var news := "" # what the last relic did, for the HUD; the HUD clears it
var news_time := 0.0
var fired := &"" # the relic that said it, so the HUD can make its icon jump
var ids: Array = [] # the relics, in ORDER, one for each hook

## rules: your team's rules from Run.teams(), with "relics" and "target" in them.
func _init(rules: Dictionary):
	target = rules.get("target", 0)
	home = rules
	for id in ORDER:
		if id in rules.get("relics", []):
			hooks.append(handler(id))
			ids.append(id)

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

func tick(m, dt: float) -> void:
	for h in hooks:
		h.tick(m, dt)

## The relic you use with the relic button (Relics.active), &"" when there is none.
func active() -> StringName:
	for id in ids:
		if Relics.find(id).get("active", &"") == &"match":
			return id
	return &""

## Still unused this match?
func charged() -> bool:
	var k := ids.find(active())
	return k >= 0 and not hooks[k].used

## The relic button: the active relic does its thing, once a match. Gives back the relic that
## fired, &"" when there was none, it was used already, or it had nothing to do.
func use(m) -> StringName:
	var k := ids.find(active())
	if k < 0 or hooks[k].used or not hooks[k].use(m):
		return &""
	hooks[k].used = true
	return ids[k]
