extends RefCounted
## Run upgrades and how much they are really worth. One rule for every stat:
## the raw bonus is the sum of everything stacked on it (post-match upgrades, items), and
## the effective bonus follows it fully up to a knee, then grows with the logarithm of the rest.
## No ceiling: the 20th upgrade still does something. Only a few technical clamps exist
## (no negative cooldowns, no speeds the physics cannot take). See PROGRESSION_DESIGN.md part 3.
##
## Order for a finished number: base -> soft(raw upgrades) -> philosophy and club multipliers
## -> temporary in-match effects -> technical clamp.

const RARITY := {
	&"common": 1.0, &"uncommon": 1.5, &"rare": 2.0, &"epic": 3.0, &"legendary": 4.0,
}

## step: raw bonus of one Common upgrade. knee and room shape the curve (all in shares of base).
## field: what it changes on a CharacterDef. haste: shortens a time instead of raising a number.
## who: "all", "outfield" (has a special or runs the pitch), "special", "keeper".
const STATS := {
	&"speed": {"name": "Movement Speed", "field": "speed", "step": .05, "knee": .15, "room": .35, "who": "outfield", "most": 1.6},
	&"acceleration": {"name": "Acceleration", "field": "accel", "step": .08, "knee": .24, "room": .5, "who": "outfield", "most": 2.0},
	&"shot_power": {"name": "Shot Power", "field": "shot", "step": .06, "knee": .18, "room": .4, "who": "outfield", "most": 1.8},
	&"strength": {"name": "Strength", "field": "strength", "step": .08, "knee": .24, "room": .5, "who": "all", "most": 2.5},
	&"control": {"name": "Ball Control", "field": "control", "step": .08, "knee": .24, "room": .5, "who": "outfield", "most": 2.5},
	&"passing": {"name": "Passing", "field": "passing", "step": .05, "knee": .15, "room": .35, "who": "all", "most": 1.6},
	&"cooldown": {"name": "Special Cooldown", "field": "cooldown", "step": .10, "knee": .30, "room": .6, "who": "special", "haste": true, "least": 1.5},
	&"special_power": {"name": "Special Power", "field": "power", "step": .07, "knee": .21, "room": .45, "who": "special", "most": 2.0},
	&"keeping": {"name": "Goalkeeping", "field": "keeping", "step": .07, "knee": .21, "room": .45, "who": "keeper", "most": 2.0},
}

## The curve. raw and the result are shares of base: .25 is +25 %.
static func soft(raw: float, knee: float, room: float) -> float:
	if raw <= knee:
		return raw
	return knee + room * log(1.0 + (raw - knee) / room)

static func effective(stat: StringName, raw: float) -> float:
	var s: Dictionary = STATS[stat]
	return soft(raw, s.knee, s.room)

## The finished number for a base value with this much raw bonus and an outside multiplier.
static func value(stat: StringName, base: float, raw: float, outside := 1.0) -> float:
	var s: Dictionary = STATS[stat]
	var bonus := effective(stat, raw)
	if s.get("haste", false):
		return maxf(base / (1.0 + bonus) / outside, minf(base, s.least)) if base > 0 else 0.0
	return minf(base * (1.0 + bonus) * outside, base * s.most)

static func step_of(stat: StringName, rarity: StringName) -> float:
	return STATS[stat].step * RARITY[rarity]

## What the card shows before you confirm: the number now and after the upgrade.
static func preview(stat: StringName, base: float, raw: float, rarity: StringName, outside := 1.0) -> Vector2:
	return Vector2(value(stat, base, raw, outside), value(stat, base, raw + step_of(stat, rarity), outside))

## Who may receive an upgrade of this stat.
static func eligible(stat: StringName, def) -> bool:
	match STATS[stat].who:
		"keeper": return def.is_keeper()
		"special": return not def.is_keeper()
		"outfield": return not def.is_keeper()
	return true
