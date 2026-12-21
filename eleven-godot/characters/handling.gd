extends RefCounted
## How a character feels on the stick. Five styles, each a full set of the Handling numbers
## in character_def.gd. Agile styles move as one unit with the ball; stiff ones push it
## ahead and the body has to catch up. A character in roster.gd picks one with "style",
## and can still override single numbers after it.
##
##            accel burst brake turn  cut  carry tether touch push  grip soft  jitter
## plain       1.0   .40  1.0  1.0  1.0  1.0   .95    0    0     rigid 1.0   0
## glider      1.0   .45   .9  1.35 1.0  1.0   .70    0    0     30   .90   0
## electric    1.15  .35  1.4  2.2  1.6   .94  .85   .20  .10   20   .75  .03
## dancer      1.4   .25  2.0  1.7  1.35  .86  .55   .11  .04   26   1.0  .02
## train       1.3   .80   .4   .5   .55  .98 1.05   .40  .25    9   .50  .05
## heavy        .95  .40   .85  .9   .9   .95 1.00   .32  .20   12   .35  .12

const STYLES := {
	&"glider": {"accel": 1.0, "burst": .45, "brake": .9, "turn": 1.35, "cut": 1.0, "carry": 1.0,
		"tether": .7, "touch": 0.0, "push": 0.0, "grip": 30.0, "soft": .9, "jitter": 0.0},
	&"electric": {"accel": 1.15, "burst": .35, "brake": 1.4, "turn": 2.2, "cut": 1.6, "carry": .94,
		"tether": .85, "touch": .2, "push": .1, "grip": 20.0, "soft": .75, "jitter": .03},
	&"dancer": {"accel": 1.4, "burst": .25, "brake": 2.0, "turn": 1.7, "cut": 1.35, "carry": .86,
		"tether": .55, "touch": .11, "push": .04, "grip": 26.0, "soft": 1.0, "jitter": .02},
	&"train": {"accel": 1.3, "burst": .8, "brake": .4, "turn": .5, "cut": .55, "carry": .98,
		"tether": 1.05, "touch": .4, "push": .25, "grip": 9.0, "soft": .5, "jitter": .05},
	&"heavy": {"accel": .95, "burst": .4, "brake": .85, "turn": .9, "cut": .9, "carry": .95,
		"tether": 1.0, "touch": .32, "push": .2, "grip": 12.0, "soft": .35, "jitter": .12},
}

## Names for the menus.
const LABEL := {&"glider": "Glider", &"electric": "Electric", &"dancer": "Dancer",
	&"train": "Freight Train", &"heavy": "Heavy Touch"}

const BLURB := {&"glider": "Ball tied to the boot. Weaves at full sprint.",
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
