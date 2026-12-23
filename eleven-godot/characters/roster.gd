extends RefCounted
## Every character in the game, by id. Content, not code: adding one here is enough for the match.
## Numbers are the ones the game has always used. tests/test_select.gd checks them against the match.
const Def = preload("res://characters/character_def.gd")
const Handling = preload("res://characters/handling.gd")

## The line-up of the current prototype. Slot 0-3 and 5-8 play outfield, 4 and 9 in goal.
const DEFAULT_LINEUP: Array[StringName] = [&"gull", &"troll", &"inky", &"king", &"bucket", &"skull", &"hound", &"moth", &"chilli", &"yeti"]
const AIR_RUSH := 14.0 ## m/s while airborne in a special

const TABLE := {
	&"gull": {"style": &"electric", "display_name": "Gull", "speed": 9.0, "special": &"dash", "special_name": "Dash", "cooldown": 5.0, "lift": .13, "sound": &"gull", "tags": [&"bird", &"lightweight", &"greedy"]},
	&"troll": {"style": &"train", "display_name": "Troll", "speed": 7.6, "shake": .07, "special": &"charge", "special_name": "Charge", "cooldown": 7.0, "duration": .70, "rush": 17.0, "rams": true, "steady": true, "tags": [&"heavy", &"stone"]},
	&"inky": {"style": &"glider", "display_name": "Inky", "speed": 8.4, "special": &"snatch", "special_name": "Snatch", "cooldown": 6.0, "rush": 0.0, "reach": 4.7, "tags": [&"slimy", &"sneaky"]},
	&"king": {"style": &"dancer", "display_name": "The King", "speed": 8.6, "special": &"leap", "special_name": "Leap", "cooldown": 5.0, "duration": .68, "lift": 0.0, "tags": [&"hopper", &"royal"]},
	&"bucket": {"display_name": "Bucket", "speed": 8.5, "special_name": "Keeper", "tags": [&"metal", &"keeper"]},
	&"skull": {"style": &"heavy", "stretch": 2.2, "display_name": "Skull", "speed": 8.8, "special": &"bone", "special_name": "Slippery Bone", "cooldown": 4.5, "duration": .2, "rush": 0.0, "reach": 1.4, "cpu_with_ball": &"sometimes", "tags": [&"bones"]},
	&"hound": {"style": &"heavy", "display_name": "Hound", "speed": 8.2, "special": &"fetch", "special_name": "Fetch", "cooldown": 5.0, "duration": .2, "rush": 0.0, "reach": 12.0, "cpu_with_ball": &"sometimes", "tags": [&"beast"]},
	&"moth": {"style": &"electric", "display_name": "Moth", "speed": 8.6, "special": &"dust", "special_name": "Moth Dust", "cooldown": 7.0, "duration": .3, "rush": 0.0, "reach": 4.5, "cpu_with_ball": &"sometimes", "cpu_when_pressing": true, "tags": [&"flier", &"nervous"]},
	&"chilli": {"style": &"train", "display_name": "Chilli", "speed": 8.5, "special": &"blast", "special_name": "Blast", "cooldown": 7.0, "reach": 2.6, "tags": [&"hot", &"angry"]},
	&"chameleon": {"style": &"dancer", "display_name": "Zazzo", "speed": 8.4, "special": &"tongue", "special_name": "Tongue", "cooldown": 6.0, "duration": .3, "rush": 0.0, "reach": 6.0, "cpu_with_ball": &"never", "cpu_when_pressing": true, "tags": [&"reptile", &"sneaky", &"showman"]},
	&"platypus": {"style": &"glider", "display_name": "Agent Bill", "speed": 8.5, "special": &"decoy", "special_name": "Decoy", "cooldown": 7.0, "duration": .2, "rush": 0.0, "cpu_with_ball": &"sometimes", "tags": [&"sneaky", &"spy", &"aquatic"]},
	&"yeti": {"display_name": "Yeti", "speed": 8.5, "special_name": "Keeper", "keeper_reflex": .25, "tags": [&"heavy", &"cold", &"keeper"]},
}

## Opponents, the bosses and the locals of act 3: not in the draft, the village or the transfer window
## until you have signed them by winning a season (run/club.gd).
const BOSSES := {
	&"docker": {"style": &"heavy", "display_name": "Docker", "speed": 8.0, "air": .9, "shake": .06, "special": &"crate", "special_name": "Special Delivery", "cooldown": 7.0, "duration": .2, "rush": 0.0, "reach": 10.0, "cpu_with_ball": &"sometimes", "cpu_when_pressing": true, "tags": [&"bird", &"harbour", &"heavy"]},
	&"spike": {"display_name": "Spike", "speed": 6.6, "special_name": "Keeper", "keeper_reflex": .7, "sticky": true, "tags": [&"plant", &"keeper"]},
	&"rocket": {"style": &"train", "display_name": "Rocket", "speed": 6.9, "special": &"charge", "special_name": "Rocket", "cooldown": 6.0, "duration": .95, "rush": 22.0, "rams": true, "steady": true, "cpu_with_ball": &"always", "tags": [&"slimy", &"heavy"]},
	&"cinder": {"style": &"heavy", "display_name": "Cinder", "speed": 7.9, "special": &"blast", "special_name": "Eruption", "cooldown": 7.0, "reach": 3.2, "boils": true, "cpu_with_ball": &"never", "cpu_when_pressing": true, "tags": [&"hot", &"stone", &"angry"]},
	&"wally": {"style": &"heavy", "display_name": "Wally", "speed": 7.4, "special": &"charge", "special_name": "Belly Slide", "cooldown": 6.0, "duration": .75, "rush": 19.0, "rams": true, "steady": true, "winded": .7, "cpu_with_ball": &"never", "cpu_when_pressing": true, "tags": [&"heavy", &"cold", &"aquatic"]},
	&"bandit": {"style": &"electric", "display_name": "Bandit", "speed": 9.0, "shot": .95, "special": &"pick", "special_name": "Pickpocket", "cooldown": 4.5, "duration": .25, "rush": 0.0, "reach": 3.8, "light": 1.7, "cpu_with_ball": &"never", "cpu_when_pressing": true, "tags": [&"beast", &"sneaky", &"greedy"]},
	&"zorb": {"style": &"glider", "display_name": "Zorb", "speed": 8.2, "shot": .8, "special": &"beam", "special_name": "Tractor Beam", "cooldown": 5.0, "duration": .3, "rush": 0.0, "cpu_with_ball": &"always", "tags": [&"space", &"spy"]},
	&"blorg": {"style": &"glider", "display_name": "Blorg", "speed": 8.4, "special": &"warp", "special_name": "Warp", "cooldown": 5.5, "duration": .2, "rush": 0.0, "reach": 7.0, "cpu_with_ball": &"always", "cpu_when_pressing": true, "tags": [&"space", &"slimy", &"royal"]},
	&"grim": {"style": &"heavy", "display_name": "Grim", "speed": 7.9, "special": &"stone", "special_name": "Stone Form", "cooldown": 6.0, "duration": .9, "rush": 0.0, "rams": true, "steady": true, "cpu_with_ball": &"always", "cpu_when_pressing": true, "tags": [&"stone", &"heavy", &"flier"]},
}

static var _cache := {}

static var signed: Array[StringName] = [] # the ones in your club

static func ids() -> Array:
	return TABLE.keys() + signed

static func find(id: StringName) -> Def:
	if not _cache.has(id):
		var row: Dictionary = TABLE.get(id, BOSSES.get(id, {}))
		assert(not row.is_empty(), "Unknown character %s" % id)
		var d := Def.new()
		d.id = id
		d.art = String(id)
		d.art_team = 0 if DEFAULT_LINEUP.find(id) < 5 else 1
		Handling.apply(d, row.get("style", &""))
		for key in row:
			if key == "tags":
				d.tags.assign(row[key])
			else:
				d.set(key, row[key])
		_cache[id] = d
	return _cache[id]

static func lineup(names: Array = DEFAULT_LINEUP) -> Array:
	var out := []
	for id in names:
		out.append(find(id))
	return out
