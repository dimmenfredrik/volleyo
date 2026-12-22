extends RefCounted
## Relics: one keepsake for each character, like the relics in Slay the Spire. Your captain
## brings theirs to every run. After an act's boss you pick one more out of three, the
## same three for everyone with the same seed. A relic only changes numbers the match already
## knows: character stats (as modifiers, see run/loadout.gd) and team rules (run/difficulty.gd).
## Some care about the weather. Generic relics ("generic": true) belong to no character; the
## event relics among them react to the match itself, see run/relic_hooks.gd.
const Draft = preload("res://run/draft.gd")

const TABLE := {
	&"gull": {"name": "Gull's Feather", "pitch": "Pick up a loose ball and fly: 30 % faster for 1.2 s. In the wind, twice as long.",
		"hook": true},
	&"troll": {"name": "Mossy Boulder", "pitch": "Your tackles knock them down 15 % longer.",
		"you": {"tackle_stun": 1.15}},
	&"inky": {"name": "Ink Pot", "pitch": "Snatch, Blast and Tongue reach 35 % further.",
		"mods": [{"stat": "reach", "mul": 1.35}], "who": &"reach"},
	&"king": {"name": "Golden Crown", "pitch": "Every special comes back 30 % sooner.",
		"mods": [{"stat": "cooldown", "mul": .7}]},
	&"bucket": {"name": "Lucky Bucket", "pitch": "Your keeper reads shots 70 % earlier.",
		"mods": [{"stat": "keeper_reflex", "mul": 1.7}], "who": &"keeper"},
	&"skull": {"name": "Pirate Map", "pitch": "Every shot is 8 % harder.",
		"mods": [{"stat": "shot", "mul": 1.08}]},
	&"hound": {"name": "Old Bone", "pitch": "Fetch! Whoever loses the ball runs 12 % faster for 1.2 s to get it back.",
		"hook": true},
	&"moth": {"name": "Lamp Glow", "pitch": "Win high balls: everyone reaches half a metre higher.",
		"mods": [{"stat": "air", "add": .5}]},
	&"chilli": {"name": "Hot Sauce", "pitch": "Every special lasts 20 % longer. In the heat, 35 %.",
		"mods": [{"stat": "duration", "mul": 1.2}], "heat": [{"stat": "duration", "mul": 1.125}]},
	&"yeti": {"name": "Snow Globe", "pitch": "In rain and snow your team runs 6 % faster.",
		"rain": [{"stat": "speed", "mul": 1.06}], "snow": [{"stat": "speed", "mul": 1.06}]},
	&"chameleon": {"name": "Magic Wand", "pitch": "Abracadabra: every second special your team uses is ready again at once.",
		"hook": true},
	&"platypus": {"name": "Spy Shades", "pitch": "You read their shots: they aim 20 % wider.",
		"them": {"cpu_aim": .8}},
	# Generic relics, for anyone. These three have no stat numbers of their own.
	&"orange": {"name": "Half-time Orange", "pitch": "After half-time your team runs 4 % faster.",
		"generic": true, "hook": true, "who": &"all", "when": &"second_half"},
	&"var_screen": {"name": "Broken VAR Screen", "pitch": "Their first goal of every match does not count.",
		"generic": true, "hook": true},
	&"grandma_scarf": {"name": "Grandma's Scarf", "pitch": "Rain and snow never slow your team. Nobody to keep warm? 8 % faster instead.",
		"generic": true, "spare": [&"rain", &"snow"], "spared": {"pace": 1.08},
		"who": &"all", "when": &"spared"},
	&"dented_post": {"name": "Dented Post", "pitch": "So close! A shot saved or off the woodwork: 10 % faster and 20 % harder shots for 6 s.",
		"generic": true, "hook": true},
	&"underdog_collar": {"name": "Underdog Collar", "pitch": "Behind? Your team runs 10 % faster and shoots 15 % harder until you are level.",
		"generic": true, "hook": true},
	&"first_aid": {"name": "First-aid Tin", "pitch": "The physio on the map mends every injury at once, and a massage counts double.",
		"generic": true},
	&"chewed_die": {"name": "Chewed Die", "pitch": "After every match, press the relic button once to roll three new upgrade cards.",
		"generic": true, "active": &"offer"},
	# Rare relics: stronger, and they cost an upgrade you own (see Run.cost). Some are active:
	# "active": &"match" is used once a match with the relic button, &"run" once a run between
	# matches. "short" is the label the HUD shows beside the button.
	&"rabbit_foot": {"name": "Lucky Rabbit's Foot", "pitch": "Lose a match? Play it again. Once per run.",
		"generic": true, "rarity": &"rare"},
	&"magic_sponge": {"name": "Magic Sponge", "pitch": "Once a match, press the relic button: all your fallen players get up, and every special is ready.",
		"generic": true, "rarity": &"rare", "hook": true, "active": &"match", "short": "Get them all up"},
	&"captain_armband": {"name": "Captain's Armband", "pitch": "Once a match, press the relic button: the whole team sprints flat out for 12 seconds.",
		"generic": true, "rarity": &"rare", "hook": true, "active": &"match", "short": "Team sprint, 12 s"},
	&"spare_kit": {"name": "Spare Kit", "pitch": "Once a run, before a match: swap the team you meet for another one of the same pool.",
		"generic": true, "rarity": &"rare", "active": &"run", "short": "Swap the next team"},
	&"snooze_button": {"name": "Snooze Button", "pitch": "Five more minutes: opponents you knock over stay down twice as long.",
		"generic": true, "rarity": &"rare", "hook": true},
	&"soggy_pretzel": {"name": "Soggy Pretzel", "pitch": "Their first three shots of every match are 40 % softer.",
		"generic": true, "rarity": &"rare", "hook": true},
	&"jukebox": {"name": "Jukebox", "pitch": "Their keeper saves your shot? His whole team has to dance for 1.5 s.",
		"generic": true, "rarity": &"rare", "hook": true},
	&"egg_timer": {"name": "Egg Timer", "pitch": "Last 20 s of each half, and overtime: 12 % faster, and specials recharge twice as fast.",
		"generic": true, "rarity": &"rare", "hook": true},
	# Boss relics: very strong, with a catch ("bad", shown in red), and they cost one of your five.
	&"rusty_trophy": {"name": "Rusty Trophy", "pitch": "One extra upgrade after every win.",
		"bad": "Lose once and the run is over. No second chances.", "generic": true, "rarity": &"boss"},
	&"golden_boot": {"name": "Golden Boot", "pitch": "Every shot is 25 % harder.",
		"bad": "Your passes go much wilder.", "generic": true, "rarity": &"boss",
		"mods": [{"stat": "shot", "mul": 1.25}], "you": {"pass_wild": .3}},
	&"big_clock": {"name": "Impatient Clock", "pitch": "The clock runs twice as fast while you lead.",
		"bad": "And a quarter faster while they lead.", "generic": true, "rarity": &"boss", "hook": true},
	&"boil_wash": {"name": "Boil Wash", "pitch": "Your whole team shrinks, and runs 18 % faster.",
		"bad": "Your shots are 8 % softer, and a tackle floors you for longer.", "generic": true, "rarity": &"boss",
		"you": {"pace": 1.18, "shot": .92, "size": .78}, "them": {"tackle_stun": 1.5}},
	&"giant_porridge": {"name": "Giant Porridge", "pitch": "Your team grows: 25 % harder shots, heavier tackles, and it wins high balls.",
		"bad": "You run 3 % slower.", "generic": true, "rarity": &"boss",
		"mods": [{"stat": "air", "add": .4}], "you": {"pace": .97, "shot": 1.25, "tackle_stun": 2.0, "size": 1.25}},
	&"photocopier": {"name": "Photocopier", "pitch": "Every upgrade you own counts double.",
		"bad": "So does every injury, and their shots are 8 % harder.", "generic": true, "rarity": &"boss",
		"copies": 2.0, "them": {"cpu_shot": 1.08}},
	# Relics you unlock by playing, as in Slay the Spire: two for each style. "boss" is the act
	# whose boss opens it when you play that style. Once open, any run can find it.
	&"battering_ram": {"name": "Battering Ram", "pitch": "Every 12 s: sprint with the ball, and the first opponent you run into falls over.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"bruisers", "boss": 1},
	&"air_horn": {"name": "Air Horn", "pitch": "Headers and volleys are 35 % harder, and their keeper reacts late.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"bruisers", "boss": 2},
	&"boxing_glove": {"name": "Boxing Glove", "pitch": "Win the ball: for 4 s your next shot is fully charged at once, and never held too long.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"counter_punch", "boss": 1},
	&"race_flag": {"name": "Race Flag", "pitch": "Every time your keeper gets the ball, the whole team runs 30 % faster for 5 s.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"counter_punch", "boss": 2},
	&"springy_laces": {"name": "Springy Laces", "pitch": "Pass and go: whoever passes the ball runs 40 % faster for 2 s.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"tiki_taka", "boss": 1},
	&"disco_ball": {"name": "Disco Ball", "pitch": "Three passes in a row dazzle their keeper: he falls over at your next shot.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"tiki_taka", "boss": 2},
	&"paper_pads": {"name": "Newspaper Pads", "pitch": "Nobody stays down: your players get up twice as fast.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"sunday_league", "boss": 1},
	&"lucky_socks": {"name": "Lucky Socks", "pitch": "Never washed. Your first goal of every match counts double.",
		"generic": true, "rarity": &"rare", "hook": true, "style": &"sunday_league", "boss": 2},
}

## The unlockable ones you have opened (run/unlocks.gd). Only the real game fills it, so tests
## and the run bot always see the same offers.
static var opened: Array = []

static func locked(id: StringName) -> bool:
	return find(id).has("style") and not id in opened

## The two relics of a style, the first boss's first.
static func of_style(style: StringName) -> Array:
	var out := TABLE.keys().filter(func(id): return TABLE[id].get("style", &"") == style)
	out.sort_custom(func(a, b): return TABLE[a].boss < TABLE[b].boss)
	return out

const TIERS := [&"common", &"rare", &"boss"]

## common, rare or boss.
static func rarity(id: StringName) -> StringName:
	return find(id).get("rarity", &"common")

## The relic among these you use with the relic button in a match, or &"".
static func active(relics: Array) -> StringName:
	for id in relics:
		if find(id).get("active", &"") == &"match":
			return id
	return &""

static func tier(t: StringName) -> Array:
	return TABLE.keys().filter(func(id): return rarity(id) == t and not locked(id))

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

## How much every upgrade counts (the Photocopier).
static func copies(relics: Array) -> float:
	var x := 1.0
	for id in relics:
		x *= find(id).get("copies", 1.0)
	return x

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

## What a captain brings along: their own, or for one from the club a common one for everybody.
static func keepsake(id: StringName, seed: int) -> StringName:
	return id if TABLE.has(id) else Draft.pick(generic().filter(func(r): return rarity(r) == &"common"), Draft.dice(seed, "keepsake"))

static func generic() -> Array:
	return TABLE.keys().filter(func(id): return TABLE[id].get("generic", false))

## Three relics you do not have yet. After a boss (tier &""): one common (one of the squad's
## own keepsakes when there is one, else a generic one), one rare and one boss relic. tier &"rare"
## (or &"common", &"boss"): three of that tier, topped up from the commons when it runs short.
## Same seed, same three.
static func offer(seed: int, squad: Array, have: Array, want := &"") -> Array:
	var dice := Draft.dice(seed, "relics" if want == &"" else "relics_" + String(want))
	var commons := []
	for id in Draft.shuffled(squad, dice):
		if TABLE.has(id) and rarity(id) == &"common":
			commons.append(id)
	commons += Draft.shuffled(generic(), dice) + Draft.shuffled(TABLE.keys(), dice)
	commons = commons.filter(func(id): return rarity(id) == &"common")
	var out := []
	var lists := [commons, Draft.shuffled(tier(&"rare"), dice), Draft.shuffled(tier(&"boss"), dice)]
	if want != &"":
		lists = [Draft.shuffled(tier(want), dice), Draft.shuffled(tier(want), dice), Draft.shuffled(tier(want), dice), commons, commons, commons]
	for list in lists: # one from each list, then fill up
		for id in list:
			if not id in have and not id in out:
				out.append(id)
				break
	for id in commons:
		if out.size() < 3 and not id in have and not id in out:
			out.append(id)
	return out.slice(0, 3)