extends RefCounted
## How a character feels on the stick. Five styles, each a full set of the Handling numbers
## in character_def.gd. Agile styles keep the ball close; stiff ones knock it
## ahead and the body has to catch up. A character in roster.gd picks one with "style",
## and can still override single numbers after it.
##
##            accel   burst   brake   turn    cut     carry   tether  touch   push    stretch soft
## plain      1.0     .40     1.0     1.0     1.0     1.0     .95     1.0     0       rigid   1.0
## glider     1.0     .45     .9      1.35    1.0     1.0     .7      .76     0.0     2.0     .9
## electric   1.15    .35     1.4     2.2     1.6     .94     .85     1.0     .1      1.85    .75
## dancer     1.4     .25     2.0     1.7     1.35    .86     .55     .68     .04     2.0     1.0
## train      1.3     .8      .4      .5      .55     .98     1.05    1.12    .25     1.8     .5
## heavy      .95     .4      .85     .9      .9      .95     1.0     1.05    .2      1.8     .35

const STYLES := {
	&"glider": {"accel": 1.0, "burst": .45, "brake": .9, "turn": 1.35, "cut": 1.0, "carry": 1.0,
		"tether": .7, "touch": .76, "push": 0.0, "stretch": 2.0, "soft": .9},
	&"electric": {"accel": 1.15, "burst": .35, "brake": 1.4, "turn": 2.2, "cut": 1.6, "carry": .94,
		"tether": .85, "touch": 1.0, "push": .1, "stretch": 1.85, "soft": .75},
	&"dancer": {"accel": 1.4, "burst": .25, "brake": 2.0, "turn": 1.7, "cut": 1.35, "carry": .86,
		"tether": .55, "touch": .68, "push": .04, "stretch": 2.0, "soft": 1.0},
	&"train": {"accel": 1.3, "burst": .8, "brake": .4, "turn": .5, "cut": .55, "carry": .98,
		"tether": 1.05, "touch": 1.12, "push": .25, "stretch": 1.8, "soft": .5},
	&"heavy": {"accel": .95, "burst": .4, "brake": .85, "turn": .9, "cut": .9, "carry": .95,
		"tether": 1.0, "touch": 1.05, "push": .2, "stretch": 1.8, "soft": .35},
}

## Names for the menus.
const LABEL := {&"glider": "Glider", &"electric": "Electric", &"dancer": "Dancer",
	&"train": "Freight Train", &"heavy": "Heavy Touch"}

const BLURB := {&"glider": "Keeps the ball close. Weaves at full sprint.",
	&"electric": "Snaps into a new direction from the smallest nudge.",
	&"dancer": "Tiny quick touches. Lethal in tight spaces.",
	&"train": "Unstoppable in a straight line. Hard to stop or turn.",
	&"heavy": "Big touches ahead of you. Keep running onto it."}

static func apply(def, style: StringName):
	if not STYLES.has(style):
		return
	def.style = style
	for key in STYLES[style]:
		def.set(key, STYLES[style][key])
