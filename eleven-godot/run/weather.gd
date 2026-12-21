extends RefCounted
## Weather for a match: it changes the pitch and the ball a little, and suits some characters
## better than others through their tags. Known a match ahead, so you can pick upgrades for it.
## Rules from PROGRESSION_DESIGN.md section 35: never in the warm-up, 40 % of the other matches,
## never the same twice in a row, and the same for everyone in a lobby.
## No character changes more than 10 % from the weather.
const Draft = preload("res://run/draft.gd")

const CHANCE := .4
const KINDS := [&"rain", &"wind", &"heat", &"snow"]
## roll: how fast a ball on the grass slows (1 normal). slide: how far tackles carry.
## wind: m/s of sideways drift for a ball in the air, flips at half-time. heat: specials recharge slower.
const TABLE := {
	&"rain": {"name": "Rain", "roll": .85, "slide": 1.2,
		"pitch": "The ball rolls further and tackles slide on.",
		"mods": [{"to": {"tag": &"slimy"}, "stat": "speed", "mul": 1.06}, {"to": {"tag": &"hopper"}, "stat": "speed", "mul": 1.06},
			{"to": {"tag": &"hot"}, "stat": "reach", "mul": .9}],
		"likes": [&"slimy", &"hopper"], "hates": [&"hot"]},
	&"wind": {"name": "Wind", "wind": 1.5,
		"pitch": "Balls in the air drift sideways. It turns at half-time.",
		"mods": [{"to": {"tag": &"bird"}, "stat": "duration", "mul": 1.1}, {"to": {"tag": &"flier"}, "stat": "duration", "mul": 1.1},
			{"to": {"tag": &"lightweight"}, "stat": "speed", "mul": .97}],
		"likes": [&"bird", &"flier"], "hates": [&"lightweight"]},
	&"heat": {"name": "Heat",
		"pitch": "Specials take longer to come back.",
		"mods": [{"to": "all", "stat": "cooldown", "mul": 1.1}, {"to": {"tag": &"hot"}, "stat": "reach", "mul": 1.2},
			{"to": {"tag": &"cold"}, "stat": "keeper_reflex", "mul": .95}],
		"likes": [&"hot"], "hates": [&"cold"]},
	&"snow": {"name": "Snow", "roll": 1.15,
		"pitch": "The ball stops sooner in the snow.",
		"mods": [{"to": {"tag": &"cold"}, "stat": "speed", "mul": 1.08}, {"to": {"tag": &"metal"}, "stat": "speed", "mul": .95}],
		"likes": [&"cold"], "hates": [&"metal"]},
}

## The weather of every match of a run, worked out from the seed alone. &"" is clear skies.
static func season(seed: int, length: int) -> Array:
	var dice := Draft.dice(seed, "weather")
	var out := [&""]
	for n in range(2, length + 1):
		var w := &""
		if dice.randf() < CHANCE:
			var options := KINDS.filter(func(k): return k != out[-1])
			w = Draft.pick(options, dice)
		out.append(w)
	return out

static func find(kind: StringName) -> Dictionary:
	return TABLE.get(kind, {})

static func label(kind: StringName) -> String:
	return find(kind).get("name", "Clear")

## Puts the weather into a team's rules and characters. Both teams get the same, unless
## spare: then the team shrugs off every penalty (a "mul" below 1), see Grandma's Scarf in
## run/relics.gd. Gives back how many penalties were shrugged off.
static func apply(kind: StringName, team: Dictionary, spare := false) -> int:
	var w := find(kind)
	var spared := 0
	if w.is_empty():
		return spared
	team.rules = team.rules.duplicate()
	team.rules["weather"] = kind
	var Loadout = load("res://run/loadout.gd")
	var who := []
	for def in team.who:
		var copy = def
		for mod in w.mods:
			if Loadout.applies(mod, def):
				if spare and mod.mul < 1.0:
					spared += 1
					continue
				if copy == def:
					copy = def.duplicate()
				copy.set(mod.stat, copy.get(mod.stat) * mod.mul)
		who.append(copy)
	team.who = who
	return spared
