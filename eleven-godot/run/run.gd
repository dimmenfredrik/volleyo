extends RefCounted
## One run: the squad you drafted, the matches so far and every upgrade. Plain data, so it
## can be saved or sent over a network later. A season of six: three matches, the winter
## transfer window, three harder ones ending in the final (see run/opponents.gd). Solo: lose once and the run is over, start again. In a multiplayer season a
## loss is part of the game, since only the table at the end counts. A draw never ends a run.
## Every match that does not end the run is followed by a free upgrade.
const Loadout = preload("res://run/loadout.gd")
const Opponents = preload("res://run/opponents.gd")
const Difficulty = preload("res://run/difficulty.gd")
const Upgrades = preload("res://run/upgrades.gd")
const Stats = preload("res://run/stats.gd")

const LENGTH := 6
const BREAK := 3 # the transfer window comes after this match
const FORMATS := [
	{"name": "First to 3", "pitch": "First to three goals. Level after 3 minutes: next goal wins.", "target": 3},
	{"name": "First to 5", "pitch": "First to five goals. Level after 3 minutes: next goal wins.", "target": 5},
	{"name": "Timed", "pitch": "Two halves of 90 seconds. Most goals wins. Draws happen.", "target": 0},
]
const Draft = preload("res://run/draft.gd")
const Heat = preload("res://run/heat.gd")
const Relics = preload("res://run/relics.gd")
const Weather = preload("res://run/weather.gd")
const Roster = preload("res://characters/roster.gd")

var seed := 0
var squad: Array = []
var style := &"sunday_league"
var mode := 1
var match_no := 1
var solo := true
var format := 0 # index in FORMATS
var heat := 0 # see run/heat.gd
var relics: Array = [] # see run/relics.gd: the captain's first, then one picked after the derby
var relic_done := false
var window_done := false
var village_at := -1 # the match the last village visit came before
var points := 0 # 3 for a win, 1 for a draw: the season table in multiplayer
var raw := {} # Upgrades.key(id, stat) -> raw bonus
var results: Array = [] # [goals for, goals against] per match
var roads := {} # solo only: match number -> "main" or "back", see road_offer()
var foes: Array = [] # the name of the team each of those matches was against

func _init(new_seed := 0, new_squad: Array = [], new_style := &"sunday_league", new_mode := 1, new_format := 0, new_heat := 0):
	seed = new_seed
	squad = new_squad.duplicate()
	style = new_style
	mode = new_mode
	format = new_format
	heat = new_heat
	if not squad.is_empty() and Relics.TABLE.has(squad[0]):
		relics = [squad[0]]

## Goals that win a match, 0 for a timed match.
func target() -> int:
	return FORMATS[format].target

func opponent() -> Dictionary:
	return opponent_for(match_no)

## The team you meet in match n, after any road you picked.
func opponent_for(n: int) -> Dictionary:
	if roads.get(n) == "back":
		return Opponents.back_road(seed, n)
	return Opponents.pick(seed, n)

## Both teams for the next match, upgrades, opponent pool and difficulty applied.
func teams() -> Array:
	var foe := opponent()
	var home := Loadout.build(squad, style, Upgrades.mods(raw) + Relics.mods(relics, weather()))
	var away := Loadout.build(foe.squad, foe.style)
	Difficulty.tune(away.rules, foe.cpu)
	var warm_up: bool = foe.get("pool", "") == "easy"
	Difficulty.apply(mode, home, away, warm_up)
	if not warm_up:
		Heat.apply(heat, home, away)
	var sides := Relics.rules(relics)
	Difficulty.tune(home.rules, sides[0])
	Difficulty.tune(away.rules, sides[1])
	var scarves := Relics.spares(relics, weather())
	if Weather.apply(weather(), home, not scarves.is_empty()) == 0:
		for id in scarves: # nothing to shrug off: a little faster instead
			Difficulty.tune(home.rules, Relics.find(id).spared)
	Weather.apply(weather(), away)
	var hooked := Relics.hooked(relics)
	if not hooked.is_empty(): # see run/relic_hooks.gd
		home.rules["relics"] = hooked
		home.rules["target"] = target()
	if boss():
		away.rules["boss"] = {"seed": seed, "timed": target() == 0}
	return [home, away]

## The next opponent is a boss with a pitch of their own.
func boss() -> bool:
	return opponent().has("boss")

## The weather for the coming match (&"" for clear skies). Known one match ahead.
## The final is always clear: the boss's pitch is enough to keep an eye on.
func weather(n := -1) -> StringName:
	var all := Weather.season(seed, LENGTH)
	n = match_no if n < 0 else n
	if n >= LENGTH:
		return &""
	return all[n - 1] if n >= 1 and n <= all.size() else &""

## After the final whistle: "next", "lost" (solo only) or "champions" (the season is played out).
func finish(score: Array) -> String:
	results.append(score.duplicate())
	foes.append(opponent().name)
	points += 3 if score[0] > score[1] else (1 if score[0] == score[1] else 0)
	if solo and score[0] < score[1]:
		return "lost"
	if match_no >= LENGTH:
		return "champions"
	return "next"

func offer() -> Array:
	return Upgrades.offer(seed, match_no, squad, 0, &"epic" if boosted() else &"")

## You won the match you took the back road for: the upgrade after it is Epic or better.
func boosted() -> bool:
	return roads.get(match_no) == "back" and not results.is_empty() and results[-1][0] > results[-1][1]

## Solo only: before matches 2, 3 and 5 you pick a road. Not before the window match or the
## final, and never in multiplayer, where everyone must play the same season.
func road_due() -> bool:
	return solo and match_no in [2, 3, 5] and not roads.has(match_no)

## The main road: the planned team. The back road: a team from the hard pool, but win and
## the next upgrade is Epic or better.
func road_offer() -> Array:
	return [
		{"kind": "road", "road": "main", "team": Opponents.pick(seed, match_no)},
		{"kind": "road", "road": "back", "team": Opponents.back_road(seed, match_no)},
	]

func choose_road(road: String):
	roads[match_no] = road

## Gives the card to one of your characters and moves on to the next match.
func take(card: Dictionary, id: StringName):
	add(id, card.stat, card.rarity)
	match_no += 1

## Raw bonus for one stat of one character. sign -1 is a curse.
func add(id: StringName, stat: StringName, rarity: StringName, sign := 1.0):
	var k := Upgrades.key(id, stat)
	raw[k] = raw.get(k, 0.0) + Stats.step_of(stat, rarity) * sign

## --- The village: one activity between matches, from three open stalls ---
const STALLS := {
	&"training": "TRAINING GROUND", &"coach": "THE COACH'S BAR", &"lab": "LABORATORY",
	&"market": "TRANSFER MARKET", &"mystery": "MYSTERY TENT"}
const LUCK := .6 # the mystery tent's chance of a gift

## Before every match but the first, unless the winter window took its place.
func village_due() -> bool:
	return match_no > 1 and match_no <= LENGTH and village_at != match_no and not window_due() and not (match_no == BREAK + 1)

## Three of the five stalls are open, with one offer each. Same for everyone with the same seed.
## training: a Rare card. coach: something small for every outfield player.
## lab: an Epic card with a curse on the same player. market: sign one of three.
## mystery: pick who, then a Legendary card or a curse.
func village_offer() -> Array:
	var dice := Draft.dice(seed, "village%d" % match_no)
	var open: Array = Draft.shuffled(STALLS.keys(), dice).slice(0, 3)
	var basic := [&"speed", &"shot_power"]
	var out := []
	for stall in open:
		var stat: StringName = Draft.pick(Upgrades.OFFERED, dice)
		match stall:
			&"training":
				out.append({"kind": "star", "stall": stall, "stat": stat, "rarity": &"rare"})
			&"coach":
				out.append({"kind": "camp", "stall": stall, "stat": Draft.pick(basic, dice), "rarity": &"common"})
			&"lab":
				var both: Array = Draft.shuffled(basic, dice)
				out.append({"kind": "lab", "stall": stall, "stat": both[0], "rarity": &"epic", "curse": both[1]})
			&"market":
				var free: Array = []
				for id in Draft.shuffled(Draft.outfield(), dice):
					if not id in squad:
						free.append(id)
				out.append({"kind": "transfer", "stall": stall, "players": free.slice(0, 3)})
			&"mystery":
				out.append({"kind": "mystery", "stall": stall, "stat": Draft.pick(basic, dice), "rarity": &"legendary", "gift": dice.randf() < LUCK})
	return out

## Takes a village offer. id: who gets it. out and new_id: the swap at the market.
func visit(card: Dictionary, id := &"", out := -1, new_id := &""):
	match card.kind:
		"star":
			add(id, card.stat, card.rarity)
		"camp":
			for who in squad.slice(0, squad.size() - 1):
				add(who, card.stat, card.rarity)
		"lab":
			add(id, card.stat, card.rarity)
			add(id, card.curse, &"rare", -1)
		"transfer":
			sign_up(new_id, out)
		"mystery":
			if card.gift:
				add(id, card.stat, &"legendary")
			else:
				add(id, card.stat, &"rare", -1)
	village_at = match_no

## After the derby, before the winter window: pick one more relic.
func relic_due() -> bool:
	return match_no == BREAK + 1 and not relic_done

func relic_offer() -> Array:
	return Relics.offer(seed, squad, relics).map(func(id): return {"kind": "relic", "relic": id})

func take_relic(id: StringName):
	if not id in relics:
		relics.append(id)
	relic_done = true

## The winter transfer window is open between the two halves of the season.
func window_due() -> bool:
	return match_no == BREAK + 1 and not window_done

## Three ways to change the squad for the second half. Same for everyone with the same seed.
## transfer: sign one of three new players for someone (never the captain or the keeper).
## star: one Epic or Legendary upgrade. camp: every outfield player gets a little faster.
func window_offer() -> Array:
	var dice := Draft.dice(seed, "window")
	var free: Array = []
	for id in Draft.shuffled(Draft.outfield(), dice):
		if not id in squad:
			free.append(id)
	var stat: StringName = Draft.pick(Upgrades.OFFERED, dice)
	return [
		{"kind": "transfer", "players": free.slice(0, 3)},
		{"kind": "star", "stat": stat, "rarity": &"legendary" if dice.randf() < .2 else &"epic"},
		{"kind": "camp", "stat": &"speed", "rarity": &"common"},
	]

## Sign new_id for the player in slot out. Upgrades on the one who leaves go with them.
func transfer(new_id: StringName, out: int):
	sign_up(new_id, out)
	window_done = true

func sign_up(new_id: StringName, out: int):
	assert(out > 0 and out < squad.size() - 1)
	var old: StringName = squad[out]
	for k in raw.keys():
		if k.begins_with(String(old) + "|"):
			raw.erase(k)
	squad[out] = new_id

## The star card, given without moving on to the next match.
func star(card: Dictionary, id: StringName):
	var k := Upgrades.key(id, card.stat)
	raw[k] = raw.get(k, 0.0) + Stats.step_of(card.stat, card.rarity)
	window_done = true

## Training camp: every outfield player gets the camp card.
func camp(card: Dictionary):
	for id in squad.slice(0, squad.size() - 1):
		var k := Upgrades.key(id, card.stat)
		raw[k] = raw.get(k, 0.0) + Stats.step_of(card.stat, card.rarity)
	window_done = true

func bonus(id: StringName, stat: StringName) -> float:
	return raw.get(Upgrades.key(id, stat), 0.0)
