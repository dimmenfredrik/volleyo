extends RefCounted
## A boss dresses the team: everybody wears something of the boss's, in the boss's colours. Only for
## the eyes, nobody plays better for it. The clothes are drawn in tools/figures/oddball_gear.py, and
## a figure puts them on by itself (figure.gd, "gang").
## hue: the shirts. cloth: how strong and how bright, 1 is as drawn. wash: [dark, light, how much]
## for the bodies. spared: [hue, width] of a bright colour the wash leaves alone, like glowing eyes.
const Looks = preload("res://looks/looks.gd")

const SETS := {
	&"spike": {"id": "spike", "hue": .9, "cloth": Vector2(.85, 1.0)}, # the flower of a cactus
	&"rocket": {"id": "rocket", "hue": .77, "cloth": Vector2(.8, 1.0)},
	&"cinder": {"id": "cinder", "hue": .06, "cloth": Vector2(1, 1), "wash": [Color("1c1418"), Color("b9a6a4"), .75], "spared": Vector2(.03, .12)},
	&"wally": {"id": "wally", "hue": .99, "cloth": Vector2(1, 1), "wash": [Color("22406e"), Color("f4fcff"), .5]},
	&"grim": {"id": "grim", "hue": .25, "cloth": Vector2(.7, .75), "wash": [Color("232b38"), Color("b4c2d0"), .9], "spared": Vector2(.12, .05)},
	&"blorg": {"id": "blorg", "hue": .36, "cloth": Vector2(.85, .95), "wash": [Color("06323c"), Color("a8ffe6"), .6], "spared": Vector2(.14, .05)},
	&"docker": {"id": "docker", "hue": .145, "cloth": Vector2(.9, 1.0)}, # hi-vis
}
## The people at the stops of the season map (places.gd). They never play.
const KEEPERS := {
	&"physio": {"id": "physio", "hue": .5, "cloth": Vector2(.12, 1.25)}, # a white coat
	&"seer": {"id": "seer", "hue": .78, "cloth": Vector2(.8, .8)},
	&"training": {"id": "training", "hue": .33, "cloth": Vector2(.8, .9)},
	&"coach": {"id": "coach", "hue": .08, "cloth": Vector2(.6, .75)},
	&"lab": {"id": "lab", "hue": .5, "cloth": Vector2(.12, 1.25)},
	&"market": {"id": "market", "hue": .62, "cloth": Vector2(.5, .6)},
}
const SIZE := {"hat": Vector2(360, 300), "crest": Vector2(360, 300), "pack": Vector2(440, 360)}
const PIVOT := {"hat": Vector2(180, 250), "crest": Vector2(180, 250), "pack": Vector2(220, 180)}
## Where the brim sits on every head: x and y on the head's canvas, size, tilt in degrees.
const BROW := {
	"gull": [166, 92, .95, 0], "troll": [185, 122, 1.2, 0], "inky": [146, 78, 1.1, 6], "king": [180, 82, .9, 0],
	"bucket": [180, 104, 1.1, 0], "skull": [182, 112, 1.2, 0], "hound": [166, 78, .85, 3], "moth": [182, 104, .85, 0],
	"chilli": [178, 84, .98, 0], "yeti": [190, 88, .95, 0], "chameleon": [170, 112, .95, -6], "platypus": [180, 124, .82, 0],
	"bandit": [180, 106, .9, 0], "zorb": [180, 60, .85, 0],
}
const PACK := {"rocket": [-150, -6, .8], "grim": [0, -34, 1.12], "blorg": [0, -20, .8]} # from between the shoulders
const WINGED := ["moth"] # has wings already

## The clothes and colours of this boss's team, {} for a team without.
static func of(boss: StringName) -> Dictionary:
	return SETS.get(boss, KEEPERS.get(boss, {}))

## What "who" puts on: {"hat": [picture, where]}. The boss wears nothing extra.
static func dress(look: int, who: String, boss: StringName, neck: Vector2, back: Vector2) -> Dictionary:
	var out := {}
	if of(boss).is_empty() or who == String(boss) or not BROW.has(who):
		return out
	var b: Array = BROW[who]
	for part in ["hat", "crest", "pack"]:
		var tex := Looks.texture(look, "gear_" + String(boss), part)
		if tex == null or (part == "pack" and who in WINGED):
			continue
		if part == "pack":
			var p: Array = PACK[String(boss)]
			out[part] = [tex, Transform2D(0, Vector2.ONE * p[2], 0, back + Vector2(p[0], p[1]))]
		else: # the head turns around its own pivot
			out[part] = [tex, Transform2D(deg_to_rad(b[3]), Vector2.ONE * b[2], 0, Vector2(b[0] - 180, b[1] - 310))]
	return out
