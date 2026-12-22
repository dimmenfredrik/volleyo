extends RefCounted
## The free upgrade after every match: three cards, you pick a card and then who gets it.
## Only stats the match really reads are offered so far (see PROGRESSION_DESIGN.md section 24).
## Rarities come from the run's seed and the round, the same for everyone in a lobby; the
## stats on the cards are drawn per player. Numbers are first guesses for testing.
const Stats = preload("res://run/stats.gd")
const Draft = preload("res://run/draft.gd")
const Roster = preload("res://characters/roster.gd")

const OFFERED: Array[StringName] = [&"speed", &"shot_power", &"cooldown", &"special_power", &"keeping"]
const ODDS := {&"common": 55, &"uncommon": 25, &"rare": 13, &"epic": 6, &"legendary": 1}
const LOOK := {&"common": "COMMON", &"uncommon": "UNCOMMON", &"rare": "RARE", &"epic": "EPIC", &"legendary": "LEGENDARY"}
const BLURB := {
	&"speed": "Runs faster.",
	&"shot_power": "Hits the ball harder.",
	&"cooldown": "Special comes back sooner.",
	&"special_power": "Special lasts longer or reaches further.",
	&"keeping": "Reads shots earlier.",
}

static func rarity(rng: RandomNumberGenerator) -> StringName:
	var roll := rng.randi_range(1, 100)
	for r in ODDS:
		roll -= ODDS[r]
		if roll <= 0:
			return r
	return &"common"

## Three cards for this round. squad: character ids. player: seat in a lobby, 0 when solo.
## least: the lowest rarity a card may have, &"" for none (a won back road gives Rare).
static func offer(seed: int, round: int, squad: Array, player := 0, least := &"") -> Array:
	var shared := Draft.dice(seed, "rarity%d" % round)
	var picks := Draft.dice(seed, "stats%d_%d" % [round, player])
	var stats: Array = []
	for stat in Draft.shuffled(OFFERED, picks):
		for id in squad:
			if Stats.eligible(stat, Roster.find(id)):
				stats.append(stat)
				break
	var out := []
	for k in 3:
		var r := rarity(shared)
		if least != &"" and ODDS.keys().find(r) < ODDS.keys().find(least):
			r = least
		out.append({"stat": stats[k % stats.size()], "rarity": r})
	return out

## The field a stat changes on this character. Special Power means different things per special.
static func field(stat: StringName, def) -> String:
	match stat:
		&"special_power": return "reach" if def.special in [&"snatch", &"blast", &"bone", &"fetch", &"dust", &"pick", &"crate", &"warp"] else "duration"
		&"keeping": return "keeper_reflex"
		&"shot_power": return "shot"
	return Stats.STATS[stat].field

static func key(id: StringName, stat: StringName) -> String:
	return "%s|%s" % [id, stat]

## The number the card talks about, with a unit, for this much raw bonus.
static func shown(stat: StringName, def, raw: float) -> float:
	var base: float = def.get(field(stat, def))
	var v := Stats.value(stat, base, raw)
	return v * 43.0 if stat == &"shot_power" else v # full-power kick in m/s

static func unit(stat: StringName, def) -> String:
	match stat:
		&"speed", &"shot_power": return "m/s"
		&"special_power": return "m" if field(stat, def) == "reach" else "s"
	return "s"

## Loadout modifiers for everything the run has stacked. raw: key(id, stat) -> raw bonus.
static func mods(raw: Dictionary) -> Array:
	var out := []
	for k in raw:
		var parts: PackedStringArray = k.split("|")
		var id := StringName(parts[0])
		var stat := StringName(parts[1])
		var def = Roster.find(id)
		var f := field(stat, def)
		var base: float = def.get(f)
		if base <= 0:
			continue
		out.append({"to": {"id": id}, "stat": f, "mul": Stats.value(stat, base, raw[k]) / base})
	return out
