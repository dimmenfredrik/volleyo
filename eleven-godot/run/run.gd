extends RefCounted
## One run: the squad you drafted, the matches so far and every upgrade. Plain data, so it
## can be saved or sent over a network later. Five matches: a warm-up, three normal teams and
## a hard final. Lose twice and the run is over. Every match ends with a free upgrade.
const Loadout = preload("res://run/loadout.gd")
const Opponents = preload("res://run/opponents.gd")
const Difficulty = preload("res://run/difficulty.gd")
const Upgrades = preload("res://run/upgrades.gd")
const Stats = preload("res://run/stats.gd")

const LENGTH := 5
const LIVES := 2

var seed := 0
var squad: Array = []
var style := &"sunday_league"
var mode := 1
var match_no := 1
var lives := LIVES
var raw := {} # Upgrades.key(id, stat) -> raw bonus
var results: Array = [] # [goals for, goals against] per match

func _init(new_seed := 0, new_squad: Array = [], new_style := &"sunday_league", new_mode := 1):
	seed = new_seed
	squad = new_squad
	style = new_style
	mode = new_mode

func opponent() -> Dictionary:
	return Opponents.pick(seed, match_no)

## Both teams for the next match, upgrades, opponent pool and difficulty applied.
func teams() -> Array:
	var foe := opponent()
	var home := Loadout.build(squad, style, Upgrades.mods(raw))
	var away := Loadout.build(foe.squad, foe.style)
	Difficulty.tune(away.rules, foe.cpu)
	Difficulty.apply(mode, home, away)
	return [home, away]

## After the final whistle: "next", "lost" (out of lives) or "champions".
func finish(score: Array) -> String:
	results.append(score.duplicate())
	if score[0] < score[1]:
		lives -= 1
	if lives <= 0:
		return "lost"
	if match_no >= LENGTH:
		return "champions"
	return "next"

func offer() -> Array:
	return Upgrades.offer(seed, match_no, squad)

## Gives the card to one of your characters and moves on to the next match.
func take(card: Dictionary, id: StringName):
	var k := Upgrades.key(id, card.stat)
	raw[k] = raw.get(k, 0.0) + Stats.step_of(card.stat, card.rarity)
	match_no += 1

func bonus(id: StringName, stat: StringName) -> float:
	return raw.get(Upgrades.key(id, stat), 0.0)
