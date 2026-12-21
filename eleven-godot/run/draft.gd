extends RefCounted
## Captain choice and the squad draft. Pure functions of a seed, so every machine in a lobby,
## and every replay of a run, gets the same offers. See PROGRESSION_DESIGN.md sections 17 and 20.
##
## Multiplayer fairness: the three shared cards of a draft round depend only on the run seed and
## the round, so everyone in a lobby sees the same three. Your captain and characters you already
## picked are swapped for others, and your philosophy adds one card of its own.
const Roster = preload("res://characters/roster.gd")
const Philosophies = preload("res://run/philosophies.gd")

const ROUNDS := 3 # three outfield players besides the captain
const SHARED := 3

enum Method { FAVOURITE, SCOUT, LUCKY }

## What each way of choosing a captain gives. Chances, not power: see section 17.
const REWARD := {
	Method.FAVOURITE: {},
	Method.SCOUT: {"rerolls": 1},
	Method.LUCKY: {"first_village_offers": 4},
}

static func outfield() -> Array:
	var out := []
	for id in Roster.ids():
		if not Roster.find(id).is_keeper():
			out.append(id)
	return out

static func keepers() -> Array:
	var out := []
	for id in Roster.ids():
		if Roster.find(id).is_keeper():
			out.append(id)
	return out

static func dice(seed: int, salt: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, salt])
	return rng

## A stable shuffle, like the one Slay the Spire 2 moved to: every item gets a place from the
## dice and its own name, not from where it sits in the list. Add a new character, card or
## team and the others keep their order, so an old seed still gives the same run. Takes one
## number from rng whatever the list holds, so later rolls on the same dice stay in step.
static func shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var salt := rng.randi()
	var out := list.duplicate()
	var place := {}
	for item in out:
		place[name_of(item)] = hash([salt, name_of(item)])
	out.sort_custom(func(a, b):
		var pa: int = place[name_of(a)]
		var pb: int = place[name_of(b)]
		return pa < pb or (pa == pb and name_of(a) < name_of(b)))
	return out

## One item, picked the same stable way.
static func pick(list: Array, rng: RandomNumberGenerator):
	return shuffled(list, rng)[0]

## What an item is called, for the stable shuffle: its name, not its place in a list.
static func name_of(item) -> String:
	if item is Dictionary:
		return str(item.get("name", item))
	return str(item)

## Scout's Choice: three captains to pick from. Feeling Lucky: the first of them.
static func scout(seed: int, player: int) -> Array:
	return shuffled(outfield(), dice(seed, "captain%d" % player)).slice(0, 3)

static func lucky(seed: int, player: int) -> StringName:
	return scout(seed, player)[0]

## The cards one player sees in one round. taken: the captain and earlier picks.
## Returns up to four ids: the shared three (with swaps) and one for the philosophy.
static func offer(seed: int, player: int, round: int, taken: Array, philosophy := &"sunday_league", reroll := false) -> Array:
	var pool := outfield()
	var base: Array = shuffled(pool, dice(seed, "round%d" % round))
	if reroll:
		base = shuffled(pool, dice(seed, "reroll%d-%d" % [player, round]))
	var cards := []
	for id in base.slice(0, SHARED):
		if not id in taken:
			cards.append(id)
	# Swap out what you already have, the same way for everyone with the same squad.
	for id in base.slice(SHARED):
		if cards.size() >= SHARED:
			break
		if not id in taken and not id in cards:
			cards.append(id)
	var likes: Array = Philosophies.find(philosophy).likes
	if not likes.is_empty():
		var extra := shuffled(pool, dice(seed, "style%d-%d" % [player, round]))
		for id in extra:
			if id in taken or id in cards:
				continue
			for tag in Roster.find(id).tags:
				if tag in likes:
					cards.append(id)
					break
			if cards.size() > SHARED:
				break
	return cards

static func keeper_offer(seed: int) -> Array:
	return shuffled(keepers(), dice(seed, "keeper")).slice(0, 2)

## Captain first, keeper last: the order a loadout and the match expect.
static func squad(captain: StringName, picks: Array, keeper: StringName) -> Array:
	assert(picks.size() == ROUNDS)
	return [captain] + picks + [keeper]
