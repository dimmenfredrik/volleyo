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
		who.append(modded(Roster.find(id), all))
	return {"who": who, "rules": Philosophies.rules(philosophy), "philosophy": philosophy}

## One character with these modifiers, in a fixed order like Slay the Spire: every "add" first,
## then every "mul", then the caps ("max" and "min"). So the order you collected them in never
## changes the result. Gives back def itself when nothing applies.
static func modded(def, mods: Array):
	var stats := {} # stat -> [sum of adds, product of muls, max, min]
	for mod in mods:
		if not applies(mod, def):
			continue
		var s: Array = stats.get(mod.stat, [0.0, 1.0, INF, -INF])
		s[0] += mod.get("add", 0.0)
		s[1] *= mod.get("mul", 1.0)
		s[2] = minf(s[2], mod.get("max", INF))
		s[3] = maxf(s[3], mod.get("min", -INF))
		stats[mod.stat] = s
	if stats.is_empty():
		return def
	var copy = def.duplicate()
	for stat in stats:
		var s: Array = stats[stat]
		var value: float = (float(copy.get(stat)) + s[0]) * s[1]
		copy.set(stat, clampf(value, s[3], s[2]))
	return copy

static func applies(mod: Dictionary, def) -> bool:
	var to = mod.get("to", "all")
	if to is String and to == "all":
		return true
	if to is Dictionary and to.has("tag"):
		return StringName(to.tag) in def.tags
	if to is Dictionary and to.has("id"):
		return StringName(to.id) == def.id
	return false
