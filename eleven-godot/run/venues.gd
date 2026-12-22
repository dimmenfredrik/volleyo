extends RefCounted
## The grounds of a season. A season has three acts of four matches, and an act is played on one
## ground from its first match to its boss: one of the two in PAIRS, picked by the seed. The
## final comes after them, on the quay (run/harbour.gd). Every ground has one rule of its own. The rule is the same for both teams, and the pitch is the same from both ends.
const Draft = preload("res://run/draft.gd")
const Weather = preload("res://run/weather.gd")

const HOME := &""
const ACT := 4 # matches in an act, the last one against its boss
## The two grounds each act can be on, gentlest first.
const PAIRS := [[&"dunes", &"bog"], [&"lava", &"ice"], [&"city", &"moon"]]
## roll: how fast a ball on the ground slows (1 normal). hang: gravity (1 normal), so less keeps
## high balls up. bounce: share of the speed the fence gives back (0 leaves it as it was).
## grip: share of the steering that is left. sky: the weather that fits here.
## spots: [centre, radii] of ovals on the ground, and what they do in "spot": pace for
## whoever runs there, roll for the ball, loose: m further away an opponent can take it.
const TABLE := {
	&"dunes": {"name": "Dusty Dunes", "pitch": "Deep sand: the ball stops sooner. Shoot, or lift it.",
		"roll": 1.8, "sky": [&"heat", &"wind"]},
	&"lava": {"name": "Hot Rock", "pitch": "Glowing cracks: you run faster on them, but lose the ball easier.",
		"spots": [[Vector2(-11, -13), Vector2(6.5, 1.7)], [Vector2(11, 13), Vector2(6.5, 1.7)], [Vector2(12.5, -4), Vector2(5.5, 1.6)], [Vector2(-12.5, 4), Vector2(5.5, 1.6)], [Vector2(0, -21), Vector2(4.5, 1.5)], [Vector2(0, 21), Vector2(4.5, 1.5)]],
		"spot": {"pace": 1.2, "loose": .4}, "sky": [&"heat"]},
	&"city": {"name": "Rooftop Nine", "pitch": "A hard court with a springy fence: play the ball off it.",
		"roll": .85, "bounce": .96, "sky": [&"rain", &"wind"]},
	&"moon": {"name": "Crater Park", "pitch": "Hardly any gravity: high balls hang in the air.",
		"hang": .5, "sky": []},
	&"ice": {"name": "Cold Corner", "pitch": "Slippery ice: everyone slides, and turning takes time.",
		"roll": .6, "grip": .5, "sky": [&"snow", &"wind"]},
	&"bog": {"name": "The Bog", "pitch": "Mud holes slow you down and stop the ball. Go round, or over.",
		"spots": [[Vector2(-10.5, -9), Vector2(5, 3)], [Vector2(10.5, 9), Vector2(5, 3)], [Vector2(9, -17), Vector2(4, 2.4)], [Vector2(-9, 17), Vector2(4, 2.4)], [Vector2(15.5, -2), Vector2(3.6, 2.2)], [Vector2(-15.5, 2), Vector2(3.6, 2.2)]],
		"spot": {"pace": .72, "roll": 3.0}, "sky": [&"rain"]},
}

static func find(kind: StringName) -> Dictionary:
	return TABLE.get(kind, {})

static func label(kind: StringName) -> String:
	return find(kind).get("name", "The Village Green")

## The ground of act a (0 is the first), worked out from the seed alone.
static func act_ground(seed: int, a: int) -> StringName:
	return Draft.pick(PAIRS[clampi(a, 0, PAIRS.size() - 1)], Draft.dice(seed, "act%d" % a))

## Where every match of a run is played.
static func season(seed: int, length: int) -> Array:
	var out := []
	for n in length - 1:
		out.append(act_ground(seed, n / ACT))
	out.append(HOME) # the final: the boss brings the quay
	return out

## The weather this ground gets when the season says weather: the same if it fits, else one
## that does. The village has every weather, the moon has none.
static func sky(kind: StringName, weather: StringName) -> StringName:
	if kind == HOME or weather == &"":
		return weather
	var own: Array = find(kind).sky
	if own.is_empty() or weather in own:
		return weather if weather in own else &""
	return own[Weather.KINDS.find(weather) % own.size()]

static func on_spot(spots: Array, at: Vector2) -> bool:
	for s in spots:
		if ((at - s[0]) / s[1]).length() < 1.0:
			return true
	return false
