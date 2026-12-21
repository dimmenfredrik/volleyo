extends RefCounted
## Relics: one keepsake for each character, like the relics in Slay the Spire. Your captain
## brings theirs to every run. After the derby (match 3) you pick one more out of three, the
## same three for everyone with the same seed. A relic only changes numbers the match already
## knows: character stats (as modifiers, see run/loadout.gd) and team rules (run/difficulty.gd).
## Some care about the weather. Generic relics ("generic": true) belong to no character; the
## event relics among them react to the match itself, see run/relic_hooks.gd.
const Draft = preload("res://run/draft.gd")

const TABLE := {
	&"gull": {"name": "Gull's Feather", "pitch": "Everyone runs 4 % faster. In the wind, 8 %.",
		"mods": [{"stat": "speed", "mul": 1.04}], "wind": [{"stat": "speed", "mul": 1.04}]},
	&"troll": {"name": "Mossy Boulder", "pitch": "Your tackles knock them down 25 % longer.",
		"you": {"tackle_stun": 1.25}},
	&"inky": {"name": "Ink Pot", "pitch": "Snatch, Blast and Tongue reach 15 % further.",
		"mods": [{"stat": "reach", "mul": 1.15}], "who": &"reach"},
	&"king": {"name": "Golden Crown", "pitch": "Every special comes back 15 % sooner.",
		"mods": [{"stat": "cooldown", "mul": .85}]},
	&"bucket": {"name": "Lucky Bucket", "pitch": "Your keeper reads shots 20 % earlier.",
		"mods": [{"stat": "keeper_reflex", "mul": 1.2}], "who": &"keeper"},
	&"skull": {"name": "Pirate Map", "pitch": "Every shot is 8 % harder.",
		"mods": [{"stat": "shot", "mul": 1.08}]},
	&"hound": {"name": "Old Bone", "pitch": "The ball stays closer to the boot.",
		"mods": [{"stat": "tether", "mul": .88}]},
	&"moth": {"name": "Lamp Glow", "pitch": "Win high balls: everyone reaches 30 cm higher.",
		"mods": [{"stat": "air", "add": .3}]},
	&"chilli": {"name": "Hot Sauce", "pitch": "Every special lasts 20 % longer. In the heat, 35 %.",
		"mods": [{"stat": "duration", "mul": 1.2}], "heat": [{"stat": "duration", "mul": 1.125}]},
	&"yeti": {"name": "Snow Globe", "pitch": "In rain and snow your team runs 6 % faster.",
		"rain": [{"stat": "speed", "mul": 1.06}], "snow": [{"stat": "speed", "mul": 1.06}]},
	&"chameleon": {"name": "Magic Wand", "pitch": "Quicker off the mark: 8 % more push-off.",
		"mods": [{"stat": "accel", "mul": 1.08}]},
	&"platypus": {"name": "Spy Shades", "pitch": "You read their shots: they aim 10 % wider.",
		"them": {"cpu_aim": .9}},
	# Generic relics, for anyone. These three have no stat numbers of their own.
	&"orange": {"name": "Half-time Orange", "pitch": "After half-time your team runs 25 % faster.",
		"generic": true, "hook": true, "who": &"all", "when": &"second_half"},
	&"var_screen": {"name": "Broken VAR Screen", "pitch": "Their first goal of every match does not count.",
		"generic": true, "hook": true},
	&"grandma_scarf": {"name": "Grandma's Scarf", "pitch": "Rain and snow never slow your team. Nobody to keep warm? 5 % faster instead.",
		"generic": true, "spare": [&"rain", &"snow"], "spared": {"pace": 1.05},
		"who": &"all", "when": &"spared"},
}

static func find(id: StringName) -> Dictionary:
	return TABLE.get(id, {})

## The modifiers of these relics for a match in this weather (&"" for clear skies).
static func mods(relics: Array, weather := &"") -> Array:
	var out := []
	for id in relics:
		var r := find(id)
		out += r.get("mods", [])
		if weather != &"":
			out += r.get(String(weather), [])
	return out

## Team rules for both sides, home (you) first.
static func rules(relics: Array) -> Array:
	var you := {}
	var them := {}
	for id in relics:
		var r := find(id)
		for k in r.get("you", {}):
			you[k] = you.get(k, 1.0) * r.you[k]
		for k in r.get("them", {}):
			them[k] = them.get(k, 1.0) * r.them[k]
	return [you, them]

## The relics of these that react to the match (see run/relic_hooks.gd).
static func hooked(relics: Array) -> Array:
	return relics.filter(func(id): return find(id).get("hook", false))

## Relics that keep this weather's penalties off your team: [] when none do.
static func spares(relics: Array, weather: StringName) -> Array:
	return relics.filter(func(id): return weather != &"" and weather in find(id).get("spare", []))

## Where the match HUD shows a relic, from "who" (and "when") in TABLE:
## - no "who": a relic for the whole team. Its icon sits in the row under the scoreboard.
## - "who": &"keeper" (slot 4) or &"reach" (players whose special has a reach): it only changes
##   those players, so a small icon sits under each of them, and it is not in the row.
## - "who": &"all": for the whole team (in the row), and while "when" holds also a small icon
##   under every player of yours: &"second_half" (after half-time), &"spared" (the weather is
##   one it keeps off). No "when": always.
static func row(relics: Array) -> Array:
	return relics.filter(func(id): return TABLE.has(id) and find(id).get("who", &"all") == &"all")

## For each of your players (who: their characters, keeper last) the relics to show under them.
static func marks(relics: Array, who: Array, weather: StringName, second_half: bool) -> Array:
	var out := []
	for i in who.size():
		var mine := []
		for id in relics:
			var r := find(id)
			if r.has("who") and picks(r.who, i, who[i]) and holds(r.get("when", &""), r, weather, second_half):
				mine.append(id)
		out.append(mine)
	return out

static func picks(who: StringName, slot: int, def) -> bool:
	match who:
		&"keeper": return slot == 4
		&"reach": return slot != 4 and def.reach > 0
	return true

static func holds(when: StringName, r: Dictionary, weather: StringName, second_half: bool) -> bool:
	match when:
		&"second_half": return second_half
		&"spared": return weather != &"" and weather in r.get("spare", [])
	return true

static func generic() -> Array:
	return TABLE.keys().filter(func(id): return TABLE[id].get("generic", false))

## Three relics you do not have yet, after the derby: up to two of the squad's own keepsakes,
## then at least one generic relic, then anything left.
static func offer(seed: int, squad: Array, have: Array) -> Array:
	var dice := Draft.dice(seed, "relics")
	var out := []
	for id in Draft.shuffled(squad, dice):
		if out.size() < 2 and TABLE.has(id) and not id in have and not id in out:
			out.append(id)
	for id in Draft.shuffled(generic(), dice) + Draft.shuffled(TABLE.keys(), dice):
		if TABLE.has(id) and not id in have and not id in out:
			out.append(id)
	return out.slice(0, 3)
