extends RefCounted
## What one team takes onto the pitch: five characters with every modifier already applied,
## and the team rules. The match reads this and nothing else, so it never needs to know about
## clubs, captains, philosophies or upgrades. Plain data: it can be sent over a network.
const Roster = preload("res://characters/roster.gd")
const Philosophies = preload("res://run/philosophies.gd")

## ids: five character ids, keeper last. mods: extra modifiers (upgrades, curses, rewards).
static func build(ids: Array, philosophy := &"sunday_league", mods: Array = []) -> Dictionary:
	var all: Array = Philosophies.find(philosophy).mods + mods
	var who := []
	for id in ids:
		var def = Roster.find(id)
		var copy = def
		for mod in all:
			if applies(mod, def):
				if copy == def:
					copy = def.duplicate()
				var value: float = copy.get(mod.stat)
				copy.set(mod.stat, value * mod.mul if mod.has("mul") else value + mod.add)
		who.append(copy)
	return {"who": who, "rules": Philosophies.rules(philosophy), "philosophy": philosophy}

static func applies(mod: Dictionary, def) -> bool:
	var to = mod.get("to", "all")
	if to is String and to == "all":
		return true
	if to is Dictionary and to.has("tag"):
		return StringName(to.tag) in def.tags
	if to is Dictionary and to.has("id"):
		return StringName(to.id) == def.id
	return false
