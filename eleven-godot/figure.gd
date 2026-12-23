extends Node2D
## Cut-out figure: soles at (0,0), about 100 px tall at scale 1. See looks/SPEC.md.
## A pose is a row of channels. Each state writes a pose, and every change of state fades
## from the last shown pose, so nothing snaps. The legs are solved from the foot targets.
const Looks = preload("res://looks/looks.gd")
const Tint = preload("res://run/tint.gd")
const Gear = preload("res://looks/gear.gd")
const SIZE := {"head": Vector2(360, 360), "torso": Vector2(240, 220), "arm": Vector2(120, 130), "hand": Vector2(140, 150), "thigh": Vector2(120, 130), "foot": Vector2(170, 140), "back": Vector2(440, 360)}
const PIVOT := {"head": Vector2(180, 310), "torso": Vector2(120, 180), "arm": Vector2(60, 24), "hand": Vector2(60, 24), "thigh": Vector2(60, 24), "foot": Vector2(60, 24), "back": Vector2(220, 180)}
const FACES := ["head", "blink", "yell", "hurt"]
const FAR := Color(.78, .78, .8)
const GOLD := Color("ffd84a")
const CYCLE := 107.0 # pixels travelled while phase grows by TAU, from the match camera
const TILTED := .77 # how much the camera shortens depth
const FLIERS := [0, 3, 7]
const WINGED := {0: [1.1, 1.5], 7: [.7, 2.3], 20: [1.2, 1.35]} # gull, moth and grim: seconds on foot, then in the air
const HEAVY := [1, 9, 12, 20]
const PACE := [.62, .6, .7, .46, .8, .85, .55, .7, 1.25, .62, .5, .95, .6, .72, .8, .62, .62, 1.3, .27, .45, .44] # strides per metre, against a plain run
const APART := [.06, .5, .5, .05, .5, .5, .22, .5, .5, .5, .5, .5, .5, .04, .4, .5, .06, .5, .4, .5, .08] # how far the far foot is behind

# Lengths are in leg lengths, angles in radians. Negative swings a hanging limb forward.
# HX, HY hips. AIR lifts everything. TILT torso, HEAD on top of it. NU, NL near arm and
# forearm, FU, FL far. NX, NY, NZ near foot from its hip: forward, up, depth. OX.. the far foot.
# SQ squash (+) or stretch (-). SPIN turns around the upright axis.
enum {HX, HY, AIR, TILT, HEAD, NU, NL, FU, FL, NX, NY, NZ, OX, OY, OZ, SQ, SPIN, COUNT}

const ACTS := {
	"shoot": {"len": .52, "face": [.07, .46], "keys": [
		[.0, {HX: -.05, HY: .9, TILT: -.12, NX: -.6, NY: .35, NZ: 0, OX: .12, OY: 0, OZ: 0, NU: -.5, NL: -.6, FU: 1.0, FL: -.5, HEAD: .1, AIR: 0, SQ: .03}],
		[.09, {HX: 0, HY: .86, TILT: -.26, NX: -.85, NY: .62, OX: .1, OY: 0, NU: -.75, NL: -.5, FU: 1.4, FL: -.3, HEAD: .22, AIR: 0, SQ: .05}],
		[.17, {HX: .1, HY: .95, TILT: .12, NX: .55, NY: .1, OX: -.1, OY: 0, NU: .7, NL: -.5, FU: -1.0, FL: -.6, HEAD: -.12, AIR: .02, SQ: -.05}],
		[.26, {HX: .16, HY: 1.0, TILT: -.3, NX: .95, NY: .95, OX: -.2, OY: 0, NU: 1.5, NL: -.3, FU: -1.9, FL: -.3, HEAD: .25, AIR: .14, SQ: -.07}],
		[.38, {HX: .14, HY: .95, TILT: -.12, NX: .75, NY: .55, OX: -.12, OY: 0, NU: 1.1, NL: -.5, FU: -1.4, FL: -.5, HEAD: .1, AIR: .03, SQ: 0}],
		[.52, {HX: .05, HY: .88, TILT: .1, NX: .35, NY: .02, NZ: 0, OX: -.2, OY: 0, OZ: 0, NU: .3, NL: -.7, FU: -.5, FL: -.7, HEAD: 0, AIR: 0, SQ: .05}]]},
	"header": {"len": .42, "face": [.0, .3], "keys": [ # a jump and a nod
		[.0, {HX: 0, HY: .86, TILT: .1, NX: .1, NY: 0, NZ: 0, OX: -.1, OY: 0, OZ: 0, NU: .4, NL: -.9, FU: -.4, FL: -.9, HEAD: -.1, AIR: 0, SQ: .1}],
		[.08, {HY: 1.0, TILT: .18, NX: .05, NY: .3, OX: -.05, OY: .3, NU: 1.2, NL: -.5, FU: -1.2, FL: -.5, HEAD: -.35, AIR: .3, SQ: -.1}],
		[.16, {HY: 1.0, TILT: -.3, NX: .1, NY: .35, OX: -.1, OY: .3, NU: 1.4, NL: -.4, FU: -1.4, FL: -.4, HEAD: .55, AIR: .36, SQ: -.06}],
		[.3, {HY: .95, TILT: -.1, NX: .1, NY: .1, OX: -.1, OY: .1, NU: .8, NL: -.6, FU: -.8, FL: -.6, HEAD: .15, AIR: .1, SQ: 0}],
		[.42, {HX: 0, HY: .9, TILT: .05, NX: .1, NY: 0, NZ: 0, OX: -.1, OY: 0, OZ: 0, NU: .3, NL: -.8, FU: -.3, FL: -.8, HEAD: 0, AIR: 0, SQ: .06}]]},
	"lick": {"len": .36, "face": [.03, .3], "keys": [ # Zazzo leans back, then throws his head and tongue forward
		[.0, {HX: 0, HY: .92, TILT: .05, NX: .1, NY: 0, NZ: 0, OX: -.1, OY: 0, OZ: 0, NU: .2, NL: -.8, FU: -.2, FL: -.8, HEAD: 0, SQ: 0}],
		[.04, {HX: -.06, HY: .9, TILT: .22, NU: -.4, NL: -1.0, FU: .5, FL: -1.0, HEAD: -.25, SQ: .08}],
		[.1, {HX: .08, HY: .95, TILT: -.28, NX: .3, OX: -.25, NU: .9, NL: -.3, FU: -.9, FL: -.3, HEAD: .42, SQ: -.08}],
		[.22, {HX: .08, HY: .94, TILT: -.24, NU: .8, NL: -.3, FU: -.8, FL: -.3, HEAD: .36, SQ: -.04}],
		[.36, {HX: 0, HY: .93, TILT: 0, NX: .1, NY: 0, NZ: 0, OX: -.1, OY: 0, OZ: 0, NU: .2, NL: -.8, FU: -.2, FL: -.8, HEAD: 0, SQ: 0}]]},
	"pass": {"len": .34, "face": [], "keys": [
		[.0, {HX: 0, HY: .93, TILT: .02, NX: -.45, NY: .2, NZ: 0, OX: .08, OY: 0, OZ: 0, NU: -.5, NL: -.6, FU: .7, FL: -.5, HEAD: .08}],
		[.07, {HY: .92, TILT: 0, NX: -.55, NY: .28, OX: .05, NU: -.8, NL: -.5, FU: .9, FL: -.5, HEAD: .12}],
		[.15, {HY: .95, TILT: .06, NX: .5, NY: .07, OX: -.08, NU: .6, NL: -.5, FU: -.7, FL: -.7, HEAD: .02}],
		[.22, {HY: .97, TILT: -.06, NX: .68, NY: .28, OX: -.12, NU: .85, NL: -.5, FU: -1.0, FL: -.6, HEAD: 0}],
		[.34, {HX: .04, HY: .93, TILT: .04, NX: .3, NY: .03, NZ: 0, OX: -.12, OY: 0, OZ: 0, NU: .3, NL: -.6, FU: -.4, FL: -.6, HEAD: 0}]]},
	"cross": {"len": .5, "face": [.1, .4], "keys": [
		[.0, {HX: 0, HY: .9, TILT: -.1, NX: -.6, NY: .3, NZ: 0, OX: .1, OY: 0, OZ: 0, NU: -.5, NL: -.5, FU: 1.2, FL: -.2, HEAD: .1, AIR: 0}],
		[.09, {HY: .85, TILT: -.3, NX: -.75, NY: .5, OX: .16, NU: -.65, NL: -.5, FU: 1.7, FL: -.2, HEAD: .2, AIR: 0}],
		[.17, {HY: .92, TILT: -.3, NX: .6, NY: .15, OX: 0, NU: .4, NL: -.3, FU: -1.2, FL: -.3, HEAD: .12, AIR: 0}],
		[.27, {HY: 1.0, TILT: -.5, NX: .8, NY: 1.15, OX: -.15, NU: 1.6, NL: -.2, FU: -2.2, FL: -.2, HEAD: .35, AIR: .1}],
		[.38, {HY: .95, TILT: -.25, NX: .7, NY: .6, OX: -.1, NU: 1.2, NL: -.4, FU: -1.6, FL: -.4, HEAD: .2, AIR: .02}],
		[.5, {HX: .05, HY: .9, TILT: .05, NX: .3, NY: .02, NZ: 0, OX: -.15, OY: 0, OZ: 0, NU: .3, NL: -.6, FU: -.5, FL: -.6, HEAD: 0, AIR: 0}]]},
	"tackle": {"len": .62, "face": [.05, .45], "keys": [
		[.0, {HX: 0, HY: .7, TILT: -.1, NX: .4, NY: .15, NZ: 0, OX: -.2, OY: 0, OZ: 0, NU: .5, NL: -.5, FU: -.8, FL: -.6, HEAD: .1, SQ: .04}],
		[.1, {HX: -.2, HY: .3, TILT: -.8, NX: .92, NY: .12, OX: .35, OY: 0, NU: 1.7, NL: -.1, FU: -1.6, FL: -.4, HEAD: .5, SQ: .05}],
		[.2, {HX: -.25, HY: .24, TILT: -.95, NX: .97, NY: .08, OX: .45, OY: 0, NU: 1.85, NL: .1, FU: -1.9, FL: -.3, HEAD: .6, SQ: 0}],
		[.42, {HX: -.25, HY: .24, TILT: -.85, NX: .95, NY: .03, OX: .42, OY: 0, NU: 1.8, NL: .1, FU: -1.7, FL: -.5, HEAD: .55, SQ: 0}],
		[.54, {HX: -.1, HY: .5, TILT: .15, NX: .45, NY: 0, OX: -.2, OY: 0, NU: .6, NL: -.5, FU: -.8, FL: -.7, HEAD: .1, SQ: 0}],
		[.62, {HX: 0, HY: .82, TILT: .2, NX: .2, NY: 0, NZ: 0, OX: -.25, OY: 0, OZ: 0, NU: .2, NL: -.8, FU: -.4, FL: -.8, HEAD: -.05, SQ: 0}]]},
	"skill": {"len": .56, "face": [.1, .46], "keys": [
		[.0, {HX: 0, HY: .84, TILT: .12, NX: -.1, NY: 0, NZ: 0, OX: .1, OY: 0, OZ: 0, NU: .1, NL: -1.1, FU: .7, FL: -1.2, HEAD: .05, AIR: 0, SQ: .07, SPIN: 0}],
		[.09, {HY: .8, TILT: .08, NX: -.1, NY: 0, OX: .1, OY: 0, NU: .3, NL: -1.3, FU: .3, FL: -1.6, HEAD: .1, AIR: 0, SQ: .1, SPIN: .05}],
		[.2, {HY: 1.0, TILT: -.05, NX: -.02, NY: 0, OX: .25, OY: .42, NU: 1.6, NL: .1, FU: -1.6, FL: -.1, HEAD: -.05, AIR: .24, SQ: -.1, SPIN: .6}],
		[.34, {HY: 1.0, TILT: -.05, NX: -.02, NY: 0, OX: .3, OY: .45, NU: 1.9, NL: .1, FU: -1.9, FL: -.1, HEAD: 0, AIR: .24, SQ: -.08, SPIN: 1.5}],
		[.44, {HY: .82, TILT: .05, NX: -.25, NY: 0, OX: .3, OY: 0, NU: 1.2, NL: -.3, FU: -1.2, FL: -.3, HEAD: .05, AIR: 0, SQ: .12, SPIN: 1.95}],
		[.56, {HX: 0, HY: .95, TILT: -.08, NX: -.15, NY: 0, NZ: 0, OX: .2, OY: 0, OZ: 0, NU: .8, NL: -.8, FU: -1.0, FL: -.6, HEAD: -.05, AIR: 0, SQ: -.02, SPIN: 2}]]},
	"leap": {"len": .68, "face": [.08, .55], "keys": [
		[.0, {HX: 0, HY: .72, TILT: .25, NX: -.1, NY: 0, NZ: 0, OX: .15, OY: 0, OZ: 0, NU: .9, NL: -.3, FU: .9, FL: -.3, HEAD: -.1, AIR: 0, SQ: .1}],
		[.08, {HY: .75, TILT: .2, NX: -.3, NY: 0, OX: 0, OY: 0, NU: .6, NL: -.2, FU: .6, FL: -.2, HEAD: -.15, AIR: 0, SQ: .08}],
		[.2, {HY: 1.0, TILT: .5, NX: -.55, NY: .25, OX: -.3, OY: .1, NU: 2.2, NL: .2, FU: -2.3, FL: -.2, HEAD: -.4, AIR: .3, SQ: -.12}],
		[.36, {HY: 1.0, TILT: .75, NX: -.75, NY: .55, OX: -.5, OY: .4, NU: 1.5, NL: .1, FU: -1.7, FL: -.1, HEAD: -.6, AIR: .35, SQ: -.05}],
		[.5, {HY: 1.0, TILT: .3, NX: .1, NY: .35, OX: .3, OY: .2, NU: 2.3, NL: .1, FU: -2.3, FL: -.1, HEAD: -.2, AIR: .2, SQ: -.04}],
		[.58, {HY: .72, TILT: .22, NX: -.2, NY: 0, OX: .25, OY: 0, NU: .9, NL: -.3, FU: -.9, FL: -.3, HEAD: 0, AIR: 0, SQ: .13}],
		[.68, {HX: 0, HY: .92, TILT: .1, NX: -.15, NY: 0, NZ: 0, OX: .2, OY: 0, OZ: 0, NU: .5, NL: -.6, FU: -.6, FL: -.6, HEAD: 0, AIR: 0, SQ: -.02}]]},
	"charge": {"len": .7, "face": [.1, .62], "keys": [
		[.0, {TILT: -.2, NU: -2.4, NL: -.6, FU: -2.4, FL: -.6, HEAD: .2, SQ: -.05}],
		[.1, {TILT: -.25, NU: -2.6, NL: -.5, FU: -2.6, FL: -.5, HEAD: .2, SQ: -.06}],
		[.2, {TILT: .55, NU: .9, NL: -1.5, FU: .7, FL: -1.4, HEAD: -.25, SQ: .08}],
		[.58, {TILT: .5, NU: 1.0, NL: -1.4, FU: .8, FL: -1.4, HEAD: -.2, SQ: .05}],
		[.7, {TILT: .1, NU: .3, NL: -.9, FU: -.3, FL: -.9, HEAD: 0, SQ: 0}]]},
	"belly": {"len": .8, "face": [.08, .7], "keys": [ # Wally throws himself on his belly and slides, flippers back
		[.0, {HX: 0, HY: .8, TILT: .3, NX: -.2, NY: 0, NZ: 0, OX: .2, OY: 0, OZ: 0, NU: -.6, NL: -.6, FU: -.6, FL: -.6, HEAD: -.1, AIR: 0, SQ: .1}],
		[.1, {HX: .2, HY: .75, TILT: 1.1, NX: -.7, NY: .3, OX: -.5, OY: .15, NU: -.4, NL: 0, FU: .9, FL: 0, HEAD: -.7, AIR: .2, SQ: -.08}],
		[.2, {HX: .3, HY: .26, TILT: 1.45, NX: -.95, NY: .2, OX: -.85, OY: .06, NU: -.7, NL: -.2, FU: .95, FL: .1, HEAD: -1.1, AIR: 0, SQ: .1}],
		[.66, {HX: .3, HY: .25, TILT: 1.42, NX: -.95, NY: .15, OX: -.85, OY: .04, NU: -.8, NL: -.2, FU: 1.0, FL: .1, HEAD: -1.05, AIR: 0, SQ: .02}],
		[.8, {HX: .05, HY: .8, TILT: .2, NX: -.2, NY: 0, NZ: 0, OX: .2, OY: 0, OZ: 0, NU: .3, NL: -.6, FU: -.3, FL: -.6, HEAD: -.1, AIR: 0, SQ: 0}]]},
	"save": {"len": .95, "face": [.08, .6], "keys": [
		[.0, {HX: 0, HY: .7, TILT: .25, NX: -.2, NY: 0, NZ: 0, OX: .2, OY: 0, OZ: 0, NU: -.6, NL: -.8, FU: -.6, FL: -.8, HEAD: -.1, AIR: 0, SQ: .1}],
		[.07, {HX: .05, HY: .64, TILT: .5, NX: -.35, NY: 0, OX: .05, OY: 0, NU: -1.0, NL: -.5, FU: -1.4, FL: -.6, HEAD: -.25, AIR: 0, SQ: .1}],
		[.19, {HX: .35, HY: .85, TILT: 1.15, NX: -.85, NY: .35, OX: -.55, OY: .1, NU: -1.95, NL: -.1, FU: -2.7, FL: -.1, HEAD: -.75, AIR: .3, SQ: -.1}],
		[.32, {HX: .6, HY: .6, TILT: 1.45, NX: -.95, NY: .6, OX: -.8, OY: .3, NU: -2.2, NL: 0, FU: -3.0, FL: 0, HEAD: -.95, AIR: .24, SQ: -.1}],
		[.44, {HX: .65, HY: .24, TILT: 1.5, NX: -.95, NY: .3, OX: -.85, OY: .05, NU: -2.2, NL: -.1, FU: -2.9, FL: -.2, HEAD: -.9, AIR: 0, SQ: .08}],
		[.64, {HX: .65, HY: .22, TILT: 1.45, NX: -.95, NY: .06, OX: -.85, OY: 0, NU: -2.0, NL: -.3, FU: -2.7, FL: -.4, HEAD: -.6, AIR: 0, SQ: 0}],
		[.8, {HX: .35, HY: .5, TILT: .7, NX: -.5, NY: 0, OX: .25, OY: 0, NU: -.9, NL: -.2, FU: -.6, FL: -.6, HEAD: -.3, AIR: 0, SQ: 0}],
		[.95, {HX: 0, HY: .9, TILT: .1, NX: -.15, NY: 0, NZ: 0, OX: .15, OY: 0, OZ: 0, NU: -.3, NL: -.9, FU: -.3, FL: -.9, HEAD: 0, AIR: 0, SQ: 0}]]},
}

static var tracks := {} # ACTS as [channel, times, values] rows
static var glow: GradientTexture2D

var kind := 0
var team := 0
var look := 0
var side := 1
var velocity := Vector2.ZERO
var stride := 0.0
var active := 0.0
var down := 0.0
var acting := ""
var feeling := ""
var sole_near := Vector2.ZERO # where the boots touch, in this node's space
var sole_far := Vector2.ZERO

var clock := 0.0
var still := 1.0
var go := 0.0
var rush := 0.0
var course := Vector2.RIGHT
var facing := 1.0
var act_time := 0.0
var fell := 0.0
var lying := 0.0 # length of this stun
var forward := false
var mix := 0.0
var mix_len := .1
var blink := 2.0
var glance := 0.0
var glance_to := 0.0
var next_glance := 1.0
var lag := 0.0
var lag_v := 0.0
var heave := 0.0
var heave_v := 0.0
var flap := 0.0
var soft := Vector2.ZERO # the velocity a moment ago
var jelly := 0.0 # rubber: over 0 squashed, under 0 stretched
var jelly_v := 0.0
var drag := 0.0 # the top trailing behind the feet
var drag_v := 0.0
var roll := 0.0
var curl := 0.0
var beat := 0.0
var stomped := false # a heavy foot hit the ground in this step
var rng := RandomNumberGenerator.new()
var cur := PackedFloat32Array()
var from := PackedFloat32Array()

var aloft := false # on the wing, see WINGED
## TEST: footwork. on_ball, ball_at, meet and manner come from main.gd every frame, kick() at every touch.
var on_ball := false
var ball_at := Vector2.ZERO # from his feet, before the scale
var meet := 9.0
var manner := &"electric"
var kicked := 9.0 # seconds since he touched it
var cutting := false
var other := false # the far boot takes this one
var tool := &"boot" # way 9: what he moves the ball with
var sole := false # the boot never leaves the ball
var trap := 0.0 # standing with a foot on the ball
var kick_dir := Vector2.RIGHT
## len: how long the boot follows through, wind: how long it is drawn back before, back and out: how far
## in leg lengths, up: how high it ends, tip: how much the body tips back, arms, low: how deep he sits, both: uses both feet
const FEET := {
	&"dancer": {"len": .13, "wind": .05, "back": .12, "out": .1, "up": .16, "tip": .03, "arms": .35, "low": .07, "both": true},
	&"glider": {"len": .3, "wind": .12, "back": .1, "out": .22, "up": .03, "tip": -.1, "arms": .5, "low": .05, "both": false},
	&"electric": {"len": .17, "wind": .08, "back": .35, "out": .3, "up": .22, "tip": .06, "arms": .4, "low": .04, "both": true},
	&"heavy": {"len": .34, "wind": .15, "back": .6, "out": .4, "up": .5, "tip": .24, "arms": .9, "low": .06, "both": false},
	&"train": {"len": .4, "wind": .18, "back": .8, "out": .55, "up": .72, "tip": .34, "arms": 1.2, "low": .1, "both": false},
}

func kick(turned: bool) -> void:
	kicked = 0
	cutting = turned
	kick_dir = course
	jelly_v += {&"heavy": 1.6, &"train": 2.4, &"dancer": .5}.get(manner, .8)

## The boot is drawn back, meets the ball where it is, follows through, and rests on it when he stands.
func footwork() -> void:
	if tool == &"beak":
		peck()
		return
	if tool == &"bone":
		bone_swing()
		return
	if tool == &"arm":
		return
	var f: Dictionary = FEET.get(manner, FEET[&"electric"])
	var size := leg * k
	var ground := ball_at + Vector2(0, 13)
	var at := Vector2(clampf(ground.x * side / size - .1, -.75, .8), clampf(ground.y / size, -.55, .6))
	var out := Vector2(course.x * side, course.y * TILTED)
	var goal := at
	var up := .05
	var w := 0.0
	var tip := 0.0
	var follow: float = f.len * (1.5 if cutting else 1.0)
	if kicked < follow:
		var u := kicked / follow
		w = 1 - smoothstep(.45, 1, u)
		goal = (at.limit_length(.62) if u > .2 else at) + out * f.out * sin(PI * minf(u * 1.3, 1))
		up += f.up * sin(PI * minf(u * 1.15, 1))
		tip = f.tip * sin(PI * u)
	elif on_ball and go > .5 and meet < f.wind:
		if f.both and kicked < 5 and w == 0 and meet > f.wind - .02:
			other = not other
		var u: float = 1 - meet / f.wind
		w = smoothstep(0, .4, u)
		goal = at.lerp(-out * f.back, sin(PI * minf(u, 1)))
		up += f.back * .4 * sin(PI * u)
		tip = -f.tip * .5 * sin(PI * u)
	if w > 0:
		boot(goal, up, w, other and f.both)
		cur[AIR] *= 1 - w
		cur[TILT] -= tip * (.35 + .65 * absf(out.x)) * w
		cur[HEAD] += (tip * .6 + .08) * w # eyes on the ball
		cur[NU] = lerpf(cur[NU], -.5 - f.arms * .5, w * .6)
		cur[FU] = lerpf(cur[FU], .6 + f.arms * .8, w * .6)
		cur[HY] -= f.low * w
	if cutting and kicked < .34: # round the corner
		turning(sin(PI * kicked / .34))
	if on_ball and manner == &"dancer":
		cur[AIR] *= .45 # short steps with the ball
	if trap > .01:
		resting(at, size)

## Way 9: the beak, a tentacle or a loose bone does the job. swing goes from -1 (drawn back) over 0 (touches) to 1.
func swing() -> Array:
	var wind := .2
	if kicked < .26:
		return [smoothstep(.25, 1, kicked / .26), 1 - smoothstep(.5, 1, kicked / .26)]
	if on_ball and meet < wind and go > .3:
		return [-sin(PI * meet / wind), smoothstep(0, .35, 1 - meet / wind)]
	return [0.0, 0.0]

func peck() -> void:
	var s := swing()
	var w: float = s[1]
	var down_ := 1 - absf(s[0]) # 1 when the beak is on the ball
	if trap > w: # standing: chin on the ball
		w = trap; down_ = .85 + .15 * sin(clock * 5)
	cur[AIR] *= 1 - w
	cur[TILT] = lerpf(cur[TILT], lerpf(-.25, 1.02, down_), w)
	cur[HEAD] = lerpf(cur[HEAD], lerpf(-.2, .35, down_), w)
	cur[HY] = lerpf(cur[HY], lerpf(1.0, .8, down_), w)
	cur[NU] = lerpf(cur[NU], -1.3, w * down_); cur[FU] = lerpf(cur[FU], -1.5, w * down_)

func bone_swing() -> void:
	var s := swing()
	cur[NU] = lerpf(.5, lerpf(-.9, .9, clampf(.5 + s[0] * .5, 0, 1)), s[1])
	cur[NL] = lerpf(-.3, .1, s[1])
	cur[TILT] += .16 + .12 * s[0] * s[1]

## Drawn over him: the arm round the ball, or the bone in his hand.
func draw_tool() -> void:
	if not on_ball or tool == &"boot" or tool == &"beak" or down > 0:
		return
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if tool == &"arm":
		var a: Vector2 = t_torso * Vector2(0, -6)
		var c := ball_at
		var dir_ := (c - a).normalized()
		var side_ := signf(c.x - a.x + .01)
		var pts := PackedVector2Array()
		for i in 9:
			var u := i / 8.0
			pts.append(a.bezier_interpolate(a + Vector2(side_ * 8, 16 + 3 * sin(clock * 6)), c - dir_ * 24 + Vector2(0, 8), c - dir_ * 15, u))
		var turn_ := dir_.angle() + PI
		for i in 15: # once round the ball
			pts.append(c + Vector2.from_angle(turn_ - side_ * i / 14.0 * 4.3) * (14.5 - i * .18) * Vector2(1, .98))
		for coat in [[Looks.LIST[look].colors.ink, 3.2], [Color("e8402f"), 0.0]]:
			for i in pts.size() - 1:
				var wide := lerpf(8.5, 3.2, i / float(pts.size()))
				draw_line(pts[i], pts[i + 1], coat[0], wide + coat[1], true)
				draw_circle(pts[i + 1], (wide + coat[1]) / 2, coat[0], true, -1, true)
		for i in range(10, pts.size() - 2, 2):
			draw_circle(pts[i].lerp(c, .06), 1.3, Color("ffb09a"), true, -1, true)
		return
	var hand: Vector2 = t_hand_n * Vector2(0, 14)
	var s := swing()
	var rest := hand + Vector2(side * 24, 26).limit_length(34)
	var touch_ := ball_at - Vector2(side * 9, -6)
	var tip: Vector2 = rest.lerp(touch_ + Vector2(side * 16, -10) * maxf(0, s[0]) + Vector2(-side * 26, -12) * maxf(0, -s[0]), s[1])
	if trap > 0:
		tip = tip.lerp(ball_at - Vector2(0, 13), trap)
	var dir_ := (tip - hand).normalized()
	var butt := hand - dir_ * 9
	var out_ := dir_.orthogonal() * 3.4
	for coat in [[Looks.LIST[look].colors.ink, 2.6], [Color("f6efd6"), 0.0]]:
		draw_line(butt, tip, coat[0], 5 + coat[1] * 2, true)
		for end in [butt, tip]:
			for up in [-1, 1]:
				draw_circle(end + out_ * up, 4 + coat[1], coat[0], true, -1, true)

func boot(goal: Vector2, up: float, w: float, far: bool) -> void:
	var x := OX if far else NX
	cur[x] = lerpf(cur[x], goal.x, w)
	cur[x + 1] = lerpf(cur[x + 1], up, w)
	cur[x + 2] = lerpf(cur[x + 2], goal.y, w)

## Each manner takes a corner its own way.
func turning(w: float) -> void:
	match manner:
		&"dancer": # a pirouette over the ball
			cur[SPIN] = smoothstep(0, 1, kicked / .34)
			cur[NU] = lerpf(cur[NU], 1.5, w); cur[FU] = lerpf(cur[FU], -1.5, w)
		&"glider": # leans like a skater
			cur[TILT] += .42 * w * signf(course.x * side + .01)
			cur[HY] -= .1 * w
		&"electric": # drops low and snaps round
			cur[HY] -= .24 * w
			cur[TILT] += .3 * w
			cur[SQ] += .12 * w
		&"heavy": # nearly falls over it
			cur[TILT] -= .34 * w
			cur[NU] = lerpf(cur[NU], 2.3 + sin(clock * 34) * .5, w); cur[FU] = lerpf(cur[FU], -2.3 + sin(clock * 34 + 1) * .5, w)
		&"train": # digs in his heels
			cur[TILT] -= .5 * w
			cur[HY] -= .16 * w
			cur[OX] = lerpf(cur[OX], .7, w); cur[OY] = lerpf(cur[OY], 0, w)

## Standing: a boot on top of the ball.
func resting(at: Vector2, size: float) -> void:
	var top := 23.0 / size
	var roll_ := 0.0
	match manner:
		&"dancer": # tick, tock: never still
			roll_ = .05 * sin(clock * 11); top += .1 * absf(sin(clock * 11))
			cur[SQ] += .05 * sin(clock * 22) * trap
		&"glider":
			roll_ = .1 * sin(clock * 3)
			cur[TILT] += .06 * sin(clock * 3) * trap
		&"electric":
			top += .05 * maxf(0, sin(clock * 16))
		&"heavy":
			cur[TILT] -= .08 * trap
			cur[FU] = lerpf(cur[FU], .75, trap); cur[FL] = lerpf(cur[FL], -1.7, trap)
		&"train":
			cur[TILT] += .16 * trap
			cur[HY] -= .06 * trap
			cur[SQ] += .05 * sin(clock * 9) * trap # out of breath
	boot(Vector2(at.x + roll_, at.y), top, trap, false)
	if go > .3 and sole: # one boot on the ball, the other one pushes, like on a scooter
		var push := fposmod(clock * 2.6, 1.0)
		var out := Vector2(course.x * side, course.y * TILTED)
		var x := lerpf(.35, -.75, push / .55) if push < .55 else lerpf(-.75, .35, (push - .55) / .45)
		cur[OX] = lerpf(cur[OX], out.x * x, trap); cur[OZ] = lerpf(cur[OZ], out.y * x, trap)
		cur[OY] = lerpf(cur[OY], 0.0 if push < .55 else .3 * sin(PI * (push - .55) / .45), trap)
		cur[AIR] *= 1 - trap
		cur[HY] = lerpf(cur[HY], .9 - .07 * sin(TAU * push), trap)
		cur[TILT] = lerpf(cur[TILT], .2 * out.x, trap)

var fly := 0.0 # ...and how far up he is, 0..1
var held := false # has the ball, so his feet stay down; main.gd says when
var tour := 0.0 # seconds since he last took off or landed
var art := {}
var gang := &"" # the boss who dressed this team, see looks/gear.gd
var worn := {} # hat, crest and pack: [picture, where from the head or the hips]
var faces: Array[Texture2D] = []
var face := 0
var k := .18
var leg := 166.0
var shank := 100.0
var shin := 66.0
var cadence := 1.0
var heel_x := -18.0
var toe_x := 58.0
var tip_x := 58.0
var neck: Vector2
var shoulder_near: Vector2
var shoulder_far: Vector2
var hip_near: Vector2
var hip_far: Vector2
var elbow: Vector2
var back_at: Vector2
var back_flap := 1.0

# Solved every step, drawn in _draw.
var t_back: Transform2D
var t_torso: Transform2D
var t_head: Transform2D
var t_thigh_n: Transform2D
var t_thigh_f: Transform2D
var t_foot_n: Transform2D
var t_foot_f: Transform2D
var t_arm_n: Transform2D
var t_arm_f: Transform2D
var t_hand_n: Transform2D
var t_hand_f: Transform2D

func setup(id: int, side_team: int, new_look := 0, boss := &"") -> void:
	kind = id
	gang = boss
	team = side_team
	side = 1 if team == 0 else -1
	material = Tint.material(team, Gear.of(gang), Looks.NAMES[kind] == String(gang))
	facing = side
	rng.seed = id * 77 + 5
	clock = id * 1.37
	blink = rng.randf_range(.5, 4)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if tracks.is_empty():
		for name in ACTS:
			tracks[name] = compile(ACTS[name].keys)
	if cur.is_empty():
		cur.resize(COUNT)
		from.resize(COUNT)
	set_look(new_look)
	mix = 0
	target()
	solve(0)

static func compile(keys: Array) -> Array:
	var rows := []
	for c in COUNT:
		var times := PackedFloat32Array()
		var values := PackedFloat32Array()
		for key in keys:
			if key[1].has(c):
				times.append(key[0])
				values.append(key[1][c])
		if not times.is_empty():
			rows.append([c, times, values])
	return rows

func set_look(new_look: int) -> void:
	look = posmod(new_look, Looks.LIST.size())
	var who: String = Looks.NAMES[kind]
	for part in ["torso", "arm", "hand", "thigh", "foot", "back"]:
		art[part] = Looks.texture(look, who, part)
	faces.clear()
	for part in FACES:
		var tex := Looks.texture(look, who, part)
		faces.append(tex if tex or faces.is_empty() else faces[0])
	k = Looks.unit(look, who)
	var hips: Vector2 = PIVOT.torso
	neck = Looks.joint(look, who, "neck") - hips
	shoulder_near = Looks.joint(look, who, "shoulder_near") - hips
	shoulder_far = Looks.joint(look, who, "shoulder_far") - hips
	hip_near = Looks.joint(look, who, "hip_near") - hips
	hip_far = Looks.joint(look, who, "hip_far") - hips
	elbow = Looks.joint(look, who, "elbow") - PIVOT.arm
	back_at = Looks.joint(look, who, "back_at") - hips
	back_flap = Looks.joint(look, who, "back_flap")
	shin = Looks.joint(look, who, "knee").y - PIVOT.thigh.y
	shank = float(Looks.joint(look, who, "sole")) - PIVOT.foot.y
	leg = shin + shank
	var boot := Looks.ink(look, who, "foot", SIZE.foot)
	heel_x = clampf(boot.position.x - PIVOT.foot.x + 8, -leg * .3, 0)
	tip_x = boot.end.x - PIVOT.foot.x - 8
	toe_x = clampf(tip_x, 10, leg * .6)
	worn = Gear.dress(look, who, gang, neck, (shoulder_near + shoulder_far) / 2)
	cadence = clampf(CYCLE * .32 / (1.2 * leg * k), .85, 1.7)
	queue_redraw()

func pose(motion: Vector2, phase: float, power: float, stun: float) -> void:
	velocity = motion
	if stun > 0 and down <= 0:
		fell = 0
		lying = stun
		forward = motion.x * side > .8
		acting = ""
		jelly_v += 5
		fade(.07)
	elif stun <= 0 and down > 0:
		fade(.16)
	if stun <= 0 and absf(motion.x) > maxf(.8, motion.length() * .22): # no flicker when running up or down
		side = 1 if motion.x > 0 else -1
	if phase != stride:
		still = 0
	stride = phase
	active = power
	down = stun
	lying = maxf(lying, stun)

func act(name: String) -> void:
	if down > 0:
		return
	if name == "skill":
		name = "leap" if kind in FLIERS and kind != 7 else ("charge" if kind in [1, 14] else ("lick" if kind in [10, 17] else ("belly" if kind == 16 else "skill")))
	if not ACTS.has(name):
		return
	acting = name
	act_time = 0
	if name == "tackle":
		jelly_v -= 3
	fade(.07)

## A knock from the ground or a neighbour.
func jolt(amount: float) -> void:
	jelly_v += amount

func mood(name: String) -> void:
	if name != feeling:
		feeling = name
		fade(.22)

func fade(time: float) -> void:
	for i in COUNT:
		from[i] = cur[i]
	from[SPIN] = wrapf(from[SPIN], -.5, .5)
	mix = time
	mix_len = time

func advance(dt: float) -> void:
	dt = minf(dt, .1)
	clock += dt
	kicked += dt
	trap = move_toward(trap, 1.0 if on_ball and (sole or velocity.length() < 1.2) and active <= 0 and ball_at.length() < 46 else 0.0, dt * 6)
	still += dt
	fell += dt
	mix = maxf(0, mix - dt)
	var speed := velocity.length() if still < .12 else 0.0
	go = lerpf(go, clampf(speed / 3, 0, 1), 1 - exp(-13 * dt))
	rush = lerpf(rush, smoothstep(9.3, 11.2, speed), 1 - exp(-8 * dt))
	if speed > .5:
		course = course.lerp(velocity / speed, 1 - exp(-12 * dt))
	if facing != side: # flips in one frame, so the flat drawing never shows its edge
		facing = side
		drag_v -= side * 3
	rubber(dt, velocity if still < .12 else Vector2.ZERO)
	tumble(dt)
	var step_now := fposmod(stride * cadence * PACE[kind] / PI, 1.0)
	stomped = kind in HEAVY and go > .7 and down <= 0 and step_now < beat
	beat = step_now
	if acting != "":
		act_time += dt
		if act_time >= ACTS[acting].len:
			acting = ""
			fade(.15)
	blink -= dt
	if blink < -.12:
		blink = rng.randf_range(1.4, 4.5)
	next_glance -= dt
	if next_glance < 0:
		next_glance = rng.randf_range(.7, 2.6)
		glance_to = [0.0, 0.0, -1.0, 1.0, .6][rng.randi() % 5]
	glance = lerpf(glance, glance_to, 1 - exp(-14 * dt))
	if kind in WINGED:
		tour += dt
		if speed < 5 or held or down > 0 or active > 0 or acting != "" or feeling != "":
			if aloft:
				tour = 0
			aloft = false
		elif tour > WINGED[kind][1 if aloft else 0]:
			aloft = not aloft
			tour = 0
	fly = move_toward(fly, 1.0 if aloft and down <= 0 else 0.0, dt * (3.4 if aloft else 6.0))
	target()
	if mix > 0:
		var w := smoothstep(0, 1, mix / mix_len)
		for i in COUNT:
			cur[i] = lerpf(cur[i], from[i], w)
	solve(dt)
	queue_redraw()

## Stretches when it speeds up, squashes when it stops dead, and wobbles to rest.
func rubber(dt: float, motion: Vector2) -> void:
	var change := motion - soft
	soft = soft.lerp(motion, 1 - exp(-9 * dt))
	var want := clampf((soft.length() - motion.length()) * .032, -.12, .2) - .05 * rush
	var lean := clampf(change.x * .04, -.3, .3)
	var left := dt
	while left > 0:
		var h := minf(left, .017)
		left -= h
		jelly_v += ((want - jelly) * 520 - jelly_v * 17) * h
		jelly += jelly_v * h
		drag_v += ((lean - drag) * 420 - drag_v * 16) * h
		drag += drag_v * h
	jelly = clampf(jelly, -.22, .3)

## Chilli curls up and rolls at full speed, and comes out of it the short way round.
func tumble(dt: float) -> void:
	var on := kind == 8 and soft.length() > 9.1 and acting == "" and feeling == "" and down <= 0 and active <= 0
	curl = move_toward(curl, 1.0 if on else 0.0, dt * 9)
	if on:
		roll = wrapf(roll + velocity.length() * 1.3 * dt, -PI, PI)
	else:
		roll = move_toward(roll, 0, dt * 22)

## Writes the pose the figure wants now into cur.
func target() -> void:
	idle()
	habit()
	if go > .01:
		run()
	if fly > 0 and down <= 0:
		flutter()
	face = 1 if blink < 0 else 0
	if rush > .8:
		face = 2 if fposmod(clock, 2.6) < 1.1 else face
	if active > 0 and acting == "":
		special()
	if acting == "" and down <= 0 and active <= 0 and (on_ball or kicked < .5):
		footwork()
	if feeling != "" and down <= 0:
		match feeling:
			"cheer": cheer_mood()
			"sulk": sulk_mood()
			"present": present_mood()
			"dance": dance_mood()
			"angry": angry_mood()
			"ready": ready_mood()
			"lazy": lazy_mood()
	if acting != "":
		for row in tracks[acting]:
			cur[row[0]] = sample(row[1], row[2], act_time)
		var yell: Array = ACTS[acting].face
		face = 2 if yell and act_time > yell[0] and act_time < yell[1] else 0
	if down > 0:
		flat()
		face = 3

static func sample(times: PackedFloat32Array, values: PackedFloat32Array, t: float) -> float:
	var last := times.size() - 1
	if t >= times[last]:
		return values[last]
	var i := 0
	while t >= times[i + 1]:
		i += 1
	var a := maxi(i - 1, 0)
	var b := mini(i + 2, last)
	var span := times[i + 1] - times[i]
	return cubic_interpolate_in_time(values[i], values[i + 1], values[a], values[b], (t - times[i]) / span,
		span, times[a] - times[i] if a < i else -span, times[b] - times[i] if b > i + 1 else span * 2)

func put(hx: float, hy: float, air: float, tilt: float, head: float, nu: float, nl: float, fu: float, fl: float, nx: float, ny: float, ox: float, oy: float, sq: float) -> void:
	cur[HX] = hx; cur[HY] = hy; cur[AIR] = air; cur[TILT] = tilt; cur[HEAD] = head
	cur[NU] = nu; cur[NL] = nl; cur[FU] = fu; cur[FL] = fl
	cur[NX] = nx; cur[NY] = ny; cur[NZ] = 0; cur[OX] = ox; cur[OY] = oy; cur[OZ] = 0
	cur[SQ] = sq; cur[SPIN] = 0

func idle() -> void:
	var b := sin(clock * 2.7)
	var sway := sin(clock * .9)
	put(.02 * sway, 1.0 + .004 * b, 0, .04 + .02 * b, .06 * glance - .02 * b, .2 + .05 * b, -.45 - .05 * b, -.18 - .05 * b, -.5 - .05 * b,
		-.08, 0, .08, 0, -.016 * b)

func run() -> void:
	var pace: float = cadence * PACE[kind]
	var u := fposmod(stride * pace / TAU, 1.0)
	var v := fposmod(u + 1 - APART[kind], 1.0)
	var along := course.x * side
	var depth := course.y
	var reach := lerpf(.56, .62, rush) # half a step on the ground, in leg lengths
	var stance := clampf(2 * reach * leg * k * pace / CYCLE, .08, .5)
	var high := lerpf(.34, .52, rush) * lerpf(1.0, .85, absf(depth))
	var near := foot(u, stance, reach, high)
	var far := foot(v, stance, reach, high)
	var hop := -cos(2 * TAU * (u - stance * .5))
	var swing := cos(TAU * (u - .04))
	var big := lerpf(.75, 1.15, rush) * lerpf(.6, 1.0, absf(along))
	var bend := lerpf(1.25, 1.55, rush)
	var lean := lerpf(.13, .3, rush) * along
	mixed(HX, .04 * along)
	mixed(HY, .87 + .035 * hop)
	mixed(AIR, maxf(0, hop) * lerpf(.05, .1, rush))
	mixed(TILT, lean + .05 * swing * (1 - absf(along)))
	mixed(HEAD, -lean * .55 + .05 * hop + depth * .06)
	mixed(NU, .2 + swing * big * (1.0 if swing > 0 else .62))
	mixed(NL, tucked(.2 + swing * big * (1.0 if swing > 0 else .62), -bend + .45 * maxf(0, -swing)))
	mixed(FU, .2 - swing * big * (1.0 if swing < 0 else .8))
	mixed(FL, -bend + .35 * maxf(0, swing))
	mixed(NX, near.x * along)
	mixed(NY, near.y)
	mixed(NZ, near.x * depth * TILTED)
	mixed(OX, far.x * along)
	mixed(OY, far.y)
	mixed(OZ, far.x * depth * TILTED)
	mixed(SQ, -.03 * hop)
	gait(u, stance, along)
	if curl > 0:
		for spec in [[HY, .6], [TILT, .2], [HEAD, .2], [NX, .1], [OX, .2], [NY, .3], [OY, .25], [NZ, 0.0], [OZ, 0.0], [NU, -.5], [FU, -.6], [FL, -1.4], [SQ, .05], [AIR, 0.0]]:
			cur[spec[0]] = lerpf(cur[spec[0]], spec[1], curl)
		cur[NL] = lerpf(cur[NL], tucked(-.5, -1.4), curl)

## How each one gets about, laid over the plain run. u is the share of the stride, near foot
## landing at 0. Everything sideways scales with along, so it also reads up and down the pitch.
func gait(u: float, stance: float, along: float) -> void:
	var p := TAU * u
	var w := sin(p)
	var side_on := absf(along)
	var arc := sin(PI * clampf((u - stance) / (.94 - stance), 0, 1)) # both feet off, for the hoppers
	var land := 1 - arc
	var thud := pow(absf(cos(p)), 6) # each footfall
	match kind:
		0: # gull: hops on both feet and beats its wings
			mixed(AIR, arc * lerpf(.4, .55, rush))
			mixed(SQ, .13 * land * land - .1 * arc)
			mixed(TILT, .16 * along + .07 * cos(p))
			mixed(HEAD, .18 * cos(p) - .1 * along)
			wings(.62 - .5 * cos(p + .5), .1 - .15 * cos(p))
		1: # troll: stomps from side to side
			mixed(TILT, .1 * along + .17 * w)
			mixed(HEAD, -.12 * w)
			mixed(HY, .95 - .12 * thud)
			mixed(SQ, .14 * thud - .05)
			mixed(NY, cur[NY] * 1.35)
			mixed(OY, cur[OY] * 1.35)
			wings(.5 + .3 * w, -.3)
		2: # inky: glides, tentacles trailing in a wave
			mixed(AIR, .07 + .04 * w)
			mixed(TILT, .26 * along + .07 * sin(p - .8))
			mixed(SQ, .1 * w)
			mixed(NX, -.2 * along + .16 * sin(p))
			mixed(OX, -.02 * along + .16 * sin(p + 2))
			mixed(NY, .05 + .04 * w)
			mixed(OY, .05 - .04 * w)
			mixed(NZ, 0)
			mixed(OZ, 0)
			mixed(NU, .65 + .3 * sin(p - 1))
			mixed(NL, .2 + .4 * sin(p - 2))
			mixed(FU, lerpf(-.8, .6, side_on) + .3 * sin(p - 2.4))
			mixed(FL, lerpf(-.2, .3, side_on) + .4 * sin(p - 3.4))
		3: # king: long frog leaps out of a deep crouch
			mixed(AIR, arc * lerpf(.85, 1.15, rush))
			mixed(HY, .72 + .26 * arc)
			mixed(SQ, .2 * land * land - .16 * arc)
			mixed(TILT, along * (.12 + .22 * cos(p * .5)))
			mixed(HEAD, -.12 * along)
			wings(.25 + .85 * arc, -.5 + .5 * arc)
		4: # bucket: a stiff clanking waddle
			mixed(TILT, .05 * along + .2 * w)
			mixed(HEAD, .05 * sin(p * 2))
			mixed(HY, .97)
			wings(.6 + .12 * w, -.1)
		5: # skull: loose bones, everything rattles
			mixed(TILT, -.1 * along + .08 * w)
			mixed(HEAD, .15 * sin(p * 3))
			mixed(NY, cur[NY] * 1.5)
			mixed(OY, cur[OY] * 1.5)
			mixed(NU, .2 + .75 * cos(p))
			mixed(NL, tucked(cur[NU], .45 * sin(p * 2)))
			mixed(FU, -.1 - 1.2 * cos(p))
			mixed(FL, .8 * sin(p * 2 + 1))
		6: # hound: gallops on all fours
			mixed(AIR, arc * lerpf(.5, .65, rush))
			mixed(TILT, .72 * along + .12 * cos(p))
			mixed(HEAD, -.55 * along - .1 * cos(p))
			mixed(HY, .84)
			mixed(SQ, .08 * land - .1 * arc)
			mixed(NU, lerpf(.1, -.55, side_on) + .7 * cos(p + .6))
			mixed(NL, tucked(cur[NU], -.2))
			mixed(FU, lerpf(-.2, -.7, side_on) + .8 * cos(p + .1))
			mixed(FL, -.2)
		7: # moth: on foot it is a nervous tiptoe, wings going all the time. Mostly it flies, see flutter()
			mixed(HY, .93 + .03 * cos(p * 2))
			mixed(AIR, 0)
			mixed(TILT, .16 * along + .06 * sin(clock * 7.3))
			mixed(HEAD, .08 * sin(clock * 5))
			mixed(NX, cur[NX] * .7)
			mixed(OX, cur[OX] * .7)
			mixed(NU, .7)
			mixed(NL, -1.3)
			mixed(FU, .3)
			mixed(FL, -1.2)
		8: # chilli: quick furious steps, shaking with rage. Rolls at full speed, see advance
			mixed(TILT, .26 * along + .03 * sin(clock * 61))
			mixed(HEAD, -.12 * along + .04 * sin(clock * 47))
			mixed(SQ, .04 * sin(p * 2))
		9: # yeti: lopes along with its arms swinging low
			mixed(TILT, .26 * along + .13 * w)
			mixed(HEAD, -.2 * along - .08 * w)
			mixed(SQ, .1 * thud - .04)
			mixed(NU, .1 + .75 * cos(p))
			mixed(NL, tucked(cur[NU], -.15))
			mixed(FU, -.1 - .75 * cos(p))
			mixed(FL, -.15)

		10: # Zazzo: rocks forward and back before every step, as chameleons do, with a mime's hands
			var rock := sin(p * 2)
			mixed(HX, .04 * along + .1 * rock * along)
			mixed(TILT, .1 * along + .2 * rock)
			mixed(HEAD, -.16 * rock)
			mixed(NY, cur[NY] * 1.5)
			mixed(OY, cur[OY] * 1.5)
			mixed(NU, 1.1 + .3 * w)
			mixed(NL, tucked(cur[NU], -1.3 - .35 * rock))
			mixed(FU, .7 - .3 * w)
			mixed(FL, -1.2 + .35 * rock)
		11: # Agent Bill: bent double, arms straight out behind him, the head dead level
			mixed(HY, .78 + .015 * cos(p * 2))
			mixed(AIR, 0)
			mixed(TILT, .62 * along + .1 * (1 - side_on))
			mixed(HEAD, -.6 * along)
			mixed(NU, 1.15 * side_on + .35 + .06 * w)
			mixed(NL, -.05)
			mixed(FU, 1.7 * side_on - .5 - .06 * w)
			mixed(FL, -.05)
			mixed(SQ, .02)
		12: # docker: leans back with an invisible crate in his arms
			mixed(TILT, -.16 * along + .11 * w)
			mixed(HEAD, .14 * along - .1 * w)
			mixed(HY, .93 - .1 * thud)
			mixed(SQ, .13 * thud - .04)
			mixed(NU, .75 - .1 * thud)
			mixed(NL, -1.35 + .16 * thud)
			mixed(FU, .55 - .1 * thud)
			mixed(FL, -1.25 + .16 * thud)
		13: # spike: a cactus does not bend. Hops like a pogo stick and tips over to a new side each time
			var tip := sin(stride * cadence * PACE[kind] * .5)
			mixed(AIR, arc * lerpf(.34, .46, rush))
			mixed(HY, 1.0)
			mixed(TILT, .1 * along + .2 * tip * arc)
			mixed(HEAD, 0)
			mixed(SQ, .1 * land * land - .05 * arc)
			mixed(NX, .02)
			mixed(OX, .1)
			mixed(NY, 0)
			mixed(OY, 0)
			mixed(NZ, 0)
			mixed(OZ, 0)
			mixed(NU, 1.5)
			mixed(NL, 1.45)
			mixed(FU, -1.4)
			mixed(FL, -1.5)
		14: # rocket: never lifts a foot. Crawls in waves, and takes off a little when it is in a hurry
			var wave := sin(p)
			mixed(AIR, .2 * rush + .03 * rush * sin(clock * 40))
			mixed(HY, .9 - .06 * wave)
			mixed(HX, .12 * cos(p) * along)
			mixed(TILT, (.12 + .3 * rush) * along + .08 * cos(p))
			mixed(HEAD, -.14 * cos(p - .8) - .2 * rush * along)
			mixed(SQ, lerpf(.17 * wave, -.1 + .04 * sin(clock * 40), rush))
			mixed(NX, (.12 * cos(p) - .3 * rush) * along - .06)
			mixed(OX, (.12 * cos(p + .7) - .3 * rush) * along + .1)
			mixed(NY, .12 * rush)
			mixed(OY, .08 * rush)
			mixed(NZ, 0)
			mixed(OZ, 0)
			wings(.3 - .7 * rush * side_on, -.2)
		15: # cinder: wrestler's steps, one high knee at a time, and the ground answers
			mixed(TILT, .08 * along - .26 * w)
			mixed(HEAD, .16 * w)
			mixed(HY, .84 - .1 * thud)
			mixed(SQ, .17 * thud - .05 + .015 * sin(clock * 53))
			mixed(NY, cur[NY] * 1.7)
			mixed(OY, cur[OY] * 1.7)
			mixed(NU, 1.0 - .2 * w)
			mixed(NL, tucked(cur[NU], -1.7))
			mixed(FU, -1.0 - .2 * w)
			mixed(FL, 1.7)
		16: # wally: on his belly, pulling himself along with both flippers like a seal in a hurry
			mixed(AIR, arc * lerpf(.16, .26, rush))
			mixed(HY, lerpf(.74, .56, side_on) + .06 * arc)
			mixed(TILT, 1.0 * along + .24 * cos(p) * lerpf(.6, 1.0, side_on))
			mixed(HEAD, -.85 * along - .22 * cos(p - .5))
			mixed(SQ, .15 * land * land - .1 * arc)
			mixed(NX, -.5 * along - .1 + .1 * cos(p))
			mixed(OX, -.42 * along + .1 + .1 * cos(p))
			mixed(NY, .06 + .16 * land)
			mixed(OY, .06 + .16 * land)
			mixed(NZ, 0)
			mixed(OZ, 0)
			mixed(NU, lerpf(.7, -.8, side_on) + .75 * cos(p + .4))
			mixed(NL, .1)
			mixed(FU, lerpf(-.7, -.95, side_on) + .75 * cos(p + .4))
			mixed(FL, .1)
		17: # bandit: tiny quick steps on his toes, hugging what he stole and looking over his shoulder
			var peek := smoothstep(.55, .8, sin(clock * 2.3))
			mixed(HY, .8 + .02 * cos(p * 2))
			mixed(AIR, .02)
			mixed(TILT, .3 * along + .03 * w)
			mixed(HEAD, -.22 * along - .4 * peek)
			mixed(NX, cur[NX] * .55)
			mixed(OX, cur[OX] * .55)
			mixed(NY, cur[NY] * .7)
			mixed(OY, cur[OY] * .7)
			mixed(NU, .75 + .05 * w)
			mixed(NL, -1.75)
			mixed(FU, .3 - .05 * w)
			mixed(FL, -1.6)
		18: # zorb: walks on the moon. Long slow leaps with everything floating
			var hang := pow(absf(cos(p)), .75) # quick off the ground, then he just hangs there
			mixed(AIR, .04 + hang * (.75 if held else 1.65))
			mixed(HY, .84 + .16 * hang)
			mixed(TILT, .12 * along + .26 * sin(p - .6))
			mixed(HEAD, -.1 * sin(p - 1.2))
			mixed(SQ, .22 * pow(absf(w), 8) - .06)
			mixed(NX, .34 * cos(p) * along)
			mixed(OX, -.34 * cos(p) * along)
			mixed(NY, .06 + .16 * maxf(0, w))
			mixed(OY, .06 + .16 * maxf(0, -w))
			mixed(NU, 1.0 + .55 * absf(cos(p - .5)))
			mixed(NL, .3 * sin(p - 1))
			mixed(FU, -1.0 - .55 * absf(cos(p - .9)))
			mixed(FL, -.3 * sin(p - 1.4))
		19: # blorg: floats upright and perfectly still, both arms reaching for you
			var drift := sin(clock * 3.1)
			mixed(AIR, .62 + .12 * drift)
			mixed(HY, 1.0)
			mixed(TILT, (.1 + .1 * rush) * along + .04 * sin(clock * 1.9))
			mixed(HEAD, -.04 * along)
			mixed(SQ, .02 * drift)
			mixed(NX, -.05 - .3 * along + .03 * sin(clock * 4))
			mixed(OX, .07 - .3 * along + .03 * sin(clock * 4 + 1))
			mixed(NY, .02)
			mixed(OY, .05)
			mixed(NZ, 0)
			mixed(OZ, 0)
			mixed(NU, lerpf(.8, -1.3, side_on) + .06 * drift)
			mixed(NL, -.1 + .2 * sin(clock * 5))
			mixed(FU, lerpf(-.8, -1.6, side_on) + .06 * drift)
			mixed(FL, .1 + .2 * sin(clock * 5 + 2))
		20: # grim: bounds along on his knuckles like a gorilla
			mixed(AIR, arc * lerpf(.3, .44, rush))
			mixed(HY, .74 + .1 * arc)
			mixed(TILT, .55 * along + .2 * cos(p))
			mixed(HEAD, -.45 * along - .15 * cos(p))
			mixed(SQ, .12 * land * land - .08 * arc)
			mixed(NU, lerpf(.4, -.25, side_on) + .85 * cos(p + .5))
			mixed(NL, tucked(cur[NU], -.1))
			mixed(FU, lerpf(-.4, -.4, side_on) + .85 * cos(p + .3))
			mixed(FL, -.1)

## What each one does with himself while he waits, laid over the plain idle.
func habit() -> void:
	var still_ := 1 - go
	var c := clock
	var add := {}
	match kind:
		7: # moth: shivers all over, wings and all
			add = {TILT: .06 * sin(c * 5), NU: .7 + .3 * sin(c * 30), FU: -.7 - .3 * sin(c * 30)}
		8: # chilli: taps his foot
			add = {NY: .1 * maxf(0, sin(c * 11)), TILT: .02 * sin(c * 47)}
		10: # Zazzo: rocks
			add = {TILT: .1 * sin(c * 4), HX: .06 * sin(c * 4), NU: .8, NL: -.9 + .2 * sin(c * 4 + 1)}
		11: # Agent Bill: crouched, one hand to his ear
			add = {HY: -.1, TILT: .1, NU: 1.2, NL: -1.6, HEAD: .1 * sin(c * 1.3)}
		12: # docker: arms folded round the crate
			add = {TILT: -.08, NU: .5, NL: -.8, FU: .7, FL: -.7}
		13: # spike: stands there. He is a plant
			add = {NU: 1.3, NL: 1.9, FU: -1.2, FL: -1.0, TILT: .03 * sin(c * 1.2)}
		14: # rocket: swells and sinks
			add = {SQ: .07 * sin(c * 2.2), HY: -.06}
		15: # cinder: rumbles, legs wide
			add = {NX: -.12, OX: .12, HY: -.08, SQ: .025 * sin(c * 53) * maxf(0, sin(c * 1.6)), NU: .6, NL: -.8, FU: -.6, FL: 1.6}
		16: # wally: his belly goes up and down
			add = {SQ: .08 + .06 * sin(c * 2.0), HY: -.12, NU: .2 + .1 * sin(c * 2.0), FU: -.3 - .1 * sin(c * 2.0)}
		17: # bandit: rubs his hands
			add = {HY: -.1, TILT: .12, NU: .55, NL: -1.2 + .14 * sin(c * 14), FU: .5, FL: -1.0 - .14 * sin(c * 14), HEAD: .14 * signf(sin(c * 1.9))}
		18: # zorb: bobs like a balloon on a string
			add = {AIR: .1 + .07 * sin(c * 1.9), TILT: .06 * sin(c * 1.3), NU: .7 + .15 * sin(c * 1.9), FU: -.7 - .15 * sin(c * 1.9)}
		19: # blorg: hangs in the air
			add = {AIR: .4 + .07 * sin(c * 3.1), NU: .9, NL: .5 + .2 * sin(c * 5), FU: -.5, FL: .3 + .2 * sin(c * 5 + 2)}
		20: # grim: on his knuckles, like a statue on a roof
			add = {HY: -.2, TILT: .34, HEAD: -.3, NU: -.3, NL: .35, FU: .1, FL: .4}
	for q in add:
		cur[q] += add[q] * still_

## The three who have wings and still like to run. A gull's arms are its wings: some quick beats, then
## a glide. The moth jitters about. Grim is made of stone, so two huge beats are all he can manage.
func flutter() -> void:
	var w := smoothstep(0, 1, fly)
	var along := course.x * side * go
	var flat_out := absf(along)
	var want := []
	match kind:
		0:
			var glide := smoothstep(.75, .95, tour)
			var s := sin(clock * 17) * (1 - glide)
			var late := sin(clock * 17 - .9) * (1 - glide)
			want = [[AIR, .95 - .16 * late + .08 * glide], [TILT, .55 * along + .04 * s], [HEAD, -.42 * along],
				[NU, 1.1 + .62 * s + .25 * glide], [NL, .1 + .35 * late], [FU, -1.35 - .8 * s], [FL, -.1 - .45 * late]]
		7:
			var dart := sin(clock * 6.1) + .6 * sin(clock * 9.7)
			want = [[AIR, .68 + .13 * dart], [TILT, .34 * along + .1 * sin(clock * 7.3)], [HEAD, -.25 * along + .08 * sin(clock * 5)],
				[NU, .5 + .15 * dart], [NL, -.9], [FU, -.3 + .15 * dart], [FL, -.9]]
		20:
			var up := sin(stone_beat() - 1.3)
			want = [[AIR, .62 + .3 * up], [TILT, .42 * along - .12 * up], [HEAD, -.36 * along + .1 * up],
				[NU, .45 + .2 * up], [NL, -.5], [FU, -.45 - .2 * up], [FL, .5]]
	want += [[HX, 0.0], [HY, 1.0], [NX, -.08 - .42 * along], [NY, .1 + .22 * flat_out + .04 * sin(clock * 9)], [NZ, 0.0],
		[OX, .1 - .4 * along], [OY, .06 + .3 * flat_out + .04 * sin(clock * 9 - 1)], [OZ, 0.0], [SQ, -.04], [SPIN, 0.0]]
	for spec in want:
		cur[spec[0]] = lerpf(cur[spec[0]], spec[1], w)

func stone_beat() -> float:
	return minf(tour / 1.35, 1.0) * TAU * 2

## Both arms out from the body.
func wings(open: float, bend: float) -> void:
	mixed(NU, open)
	mixed(NL, bend)
	mixed(FU, -open)
	mixed(FL, -bend)

## Opens the near elbow until the fist is below the chin, so it never covers the face.
func tucked(upper: float, fore: float) -> float:
	var room := (neck.y + 38 - shoulder_near.y - elbow.y * cos(upper)) / 82
	return maxf(fore, -acos(clampf(room, -1, 1)) - upper)

func mixed(c: int, value: float) -> void:
	cur[c] = lerpf(cur[c], value, go)

## Foot path for one leg: straight back on the ground, then an arc forward with the same speed at both ends.
static func foot(u: float, stance: float, reach: float, high: float) -> Vector2:
	if u < stance:
		return Vector2(reach * (1 - 2 * u / stance), 0)
	var t := (u - stance) / (1 - stance)
	var slope := -2 * reach * (1 - stance) / stance
	var x := reach * (2 * t * t * (3 - 2 * t) - 1) + slope * t * (1 - t) * (1 - 2 * t)
	return Vector2(x, high * sin(PI * pow(t, .8)))

func special() -> void:
	if kind in FLIERS:
		var w := sin(clock * 26)
		put(0, 1, 0, .45, -.35, 1.75 + .5 * w, .2 + .3 * w, -2.0 - .55 * w, -.2 - .3 * w, -.5, .4, -.3, .25, -.05)
	elif kind == 1:
		cur[TILT] = .5
		cur[HEAD] = -.2
	face = 2

func cheer_mood() -> void:
	var t := fposmod(clock / .62 + kind * .37, 1.0)
	var air := maxf(0, sin((t - .2) / .62 * PI)) if t > .2 and t < .82 else 0.0
	var low := .5 + .5 * cos((t - .01) * TAU)
	var w := sin(clock * 17)
	var legs := 1 - go
	cur[HY] = lerpf(cur[HY], lerpf(1.0, .8, low * low), legs)
	cur[AIR] = lerpf(cur[AIR], air * .42, legs)
	cur[NX] = lerpf(cur[NX], -.12 - .3 * air, legs)
	cur[NY] = lerpf(cur[NY], .3 * air, legs)
	cur[OX] = lerpf(cur[OX], .14 + .12 * air, legs)
	cur[OY] = lerpf(cur[OY], .1 * air, legs)
	cur[SQ] = .1 * low * low - .07 * air
	cur[TILT] = cur[TILT] * .5 - .06 * air
	cur[HEAD] = -.1 + .07 * w * .5
	cur[NU] = 2.45 + .16 * w - .2 * low
	cur[NL] = .2 + .3 * w
	cur[FU] = -2.7 + .16 * w + .3 * low
	cur[FL] = -.2 + .3 * w
	face = 2

func sulk_mood() -> void:
	var b := sin(clock * 1.5)
	cur[TILT] += .2 + .02 * b
	cur[HEAD] = .34 + .05 * sin(clock * 1.1) + .05 * cur[HEAD]
	cur[HY] -= .06 * (1 - go)
	cur[NU] = lerpf(-.14 + .05 * b, cur[NU] * .4, go)
	cur[FU] = lerpf(-.24 - .05 * b, cur[FU] * .4, go)
	cur[NL] = -.12
	cur[FL] = -.12
	face = 1 if fposmod(clock, 3.4) < 2.1 else 0

func present_mood() -> void:
	var b := sin(clock * 2.4)
	var t := fposmod(clock, 5.2)
	var flex := smoothstep(0, .25, t - 3.4) * smoothstep(0, .25, 4.9 - t)
	var pump := sin(clock * 9) * flex
	put(.03 * sin(clock * 1.2), .98 + .01 * b, 0, -.07 + .02 * b, .05 + .07 * sin(clock * 1.2) - .06 * flex,
		.75 + .03 * b, -1.75, lerpf(-.72 - .03 * b, -1.75 + .1 * pump, flex), lerpf(1.6, -2.0 + .25 * pump, flex),
		-.14, 0, .2, 0, -.014 * b - .03 * flex)
	if flex > .4:
		face = 2

## The four below are for the style cards (run/philosophies.gd "mood").
## Tiki-Taka: a disco step, hips one way and an arm in the air the other.
func dance_mood() -> void:
	var t := clock * TAU / 1.05 + kind * .5
	var s := sin(t)
	var beat := absf(cos(t))
	var up := .5 + .5 * s
	put(.2 * s, .86 + .1 * beat, .05 * (1 - beat), -.2 * s, .24 * s,
		lerpf(.35, 2.5, up), lerpf(-1.3, .1, up), lerpf(-2.5, -.35, up), lerpf(-.1, 1.3, up),
		-.2 + .12 * s, .3 * maxf(0, s - .25), .2 + .12 * s, .3 * maxf(0, -s - .25), .05 * (1 - beat))
	face = 2 if fposmod(clock, 4.2) < 2.1 else 0

## Bruisers: stamping on the spot and shaking both fists.
func angry_mood() -> void:
	var t := fposmod(clock / .9 + kind * .21, 1.0)
	var near := maxf(0, sin(t * TAU))
	var far := maxf(0, -sin(t * TAU))
	var land := exp(-8 * fposmod(t * 2, 1.0))
	var shake := sin(clock * 43)
	put(.05 * (far - near), .9 - .07 * land, 0, .12 + .03 * shake, .1 + .05 * sin(clock * 37),
		1.1 + .5 * near + .06 * shake, -2.1, -1.1 - .5 * far - .06 * shake, 2.1,
		-.24, .34 * near, .24, .34 * far, .08 * land)
	face = 2

## Counter Punch: light on the feet, guard up, and a quick one-two.
func ready_mood() -> void:
	var hop := absf(sin(clock * 7 + kind))
	var t := fposmod(clock + kind * .3, 1.7)
	var one := smoothstep(0, .07, t - .9) * smoothstep(0, .12, 1.14 - t)
	var two := smoothstep(0, .07, t - 1.16) * smoothstep(0, .12, 1.42 - t)
	put(.05 * sin(clock * 3.5) + .1 * (one + two), .84 + .04 * hop, .07 * hop, .16 + .12 * two, -.04,
		lerpf(.75, 1.5, one), lerpf(-2.3, 0, one), lerpf(.5, 1.45, two), lerpf(-2.4, 0, two),
		-.26, .03 * hop, .26, .05 * hop, .04 * (1 - hop))
	face = 2 if one + two > .3 else 0

## Sunday League: half asleep, with a big stretch now and then.
func lazy_mood() -> void:
	var b := sin(clock * 1.3 + kind)
	var t := fposmod(clock + kind * 1.7, 6.0)
	var yawn := smoothstep(0, .5, t - 3.6) * smoothstep(0, .5, 5.6 - t)
	put(.04 * b, .95 + .06 * yawn, 0, lerpf(.12 + .03 * b, -.12, yawn), lerpf(.26 + .05 * b, -.3, yawn),
		lerpf(.1 + .04 * b, 2.6, yawn), lerpf(-.1, .3, yawn), lerpf(-.15 - .04 * b, -2.6, yawn), lerpf(-.1, -.3, yawn),
		-.12, 0, .16, 0, .02 * b - .06 * yawn)
	face = 2 if yawn > .5 else (1 if fposmod(clock + kind, 3.0) < 1.6 else 0)

## Knocked over: thrown flat, a small bounce, limp, then up again in the last part of the stun.
func flat() -> void:
	var up := smoothstep(0, 1, 1 - down / minf(.2, lying * .45))
	var drop := smoothstep(0, .12, fell)
	var bump := maxf(0, sin((fell - .12) / .13 * PI)) if fell > .12 and fell < .25 else 0.0
	var air := sin(clampf(fell / .12, 0, 1) * PI) * .16 + bump * .07
	var limp := sin(minf(fell, .6) * 14) * exp(-fell * 5)
	if forward:
		put(-.35 * drop, .24, air, 1.42, .12 + .2 * limp, 1.1 + .5 * limp, .5, -1.5, -.9 + .3 * limp, -.9, .06 + .5 * bump, -.75, .02 + .3 * bump, .08 * bump)
	else:
		put(.4 * drop, .22, air, -1.42, -.12 - .2 * limp, .75 + .4 * limp, -.3, -1.0 - .6 * limp, -.5 - .4 * limp, .93, .04 + .4 * bump, .74, .2 + .3 * bump, .08 * bump)
	if up > 0:
		cur[HX] *= 1 - up
		cur[HY] = lerpf(cur[HY], .8, up * up)
		cur[TILT] = lerpf(cur[TILT], .25, up)
		cur[HEAD] = lerpf(cur[HEAD], .1, up)
		cur[NU] = lerpf(cur[NU], -.2, up)
		cur[NL] = lerpf(cur[NL], -.5, up)
		cur[FU] = lerpf(cur[FU], -.4, up)
		cur[FL] = lerpf(cur[FL], -.5, up)
		cur[NX] = lerpf(cur[NX], -.15, up)
		cur[OX] = lerpf(cur[OX], .15, up)
		cur[NY] *= 1 - up
		cur[OY] *= 1 - up

func solve(dt: float) -> void:
	var total := cur[TILT]
	var rise := (cur[HY] + cur[AIR]) * leg
	if dt <= 0:
		lag = total
		heave = rise
	var left := dt
	while left > 0:
		var h := minf(left, .017)
		left -= h
		lag_v += ((total - lag) * 320 - lag_v * 19) * h
		lag += lag_v * h
		heave_v += ((rise - heave) * 420 - heave_v * 20) * h
		heave += heave_v * h
	var late := clampf(lag - total, -.6, .6)
	var sink := clampf((heave - rise) / leg, -.5, .5) # over 0 when the body has just dropped
	var slim := 1 - .13 * absf(course.y) * go
	var turn := facing * cos(cur[SPIN] * TAU)
	if absf(turn) < .9: # never thin, not even in a spin
		turn = .9 if turn >= 0 else -.9
	var sq := clampf(cur[SQ] + jelly, -.3, .34)
	var root := Transform2D(Vector2(turn * slim * k * (1 + sq * .7), 0), Vector2(0, k * (1 - sq)), Vector2(0, -cur[AIR] * leg * k))
	root = Transform2D(Vector2(1, 0), Vector2(drag, 1), Vector2.ZERO) * root
	if roll != 0:
		var hub := Vector2(0, -46)
		root = Transform2D(0, hub) * Transform2D(roll * signf(turn), Vector2.ZERO) * Transform2D(0, -hub) * root
	var hips := Vector2(cur[HX] * leg, -cur[HY] * leg + hip_near.y * -1)
	t_torso = Transform2D(cur[TILT], hips)
	var long := 1 + clampf(sink * .5, -.1, .12)
	t_head = t_torso * Transform2D(cur[HEAD] + late * .5, Vector2(2 - long, long), 0, neck)
	flap = sin(clock * (24.0 if active > 0 else 5.0) + (clock * 22 if kind == 7 else stride * 2 * cadence * PACE[kind]) * go) * back_flap
	var spread := 1.0
	if kind == 20: # stone wings: folded on foot, thrown wide in the air
		flap = lerpf(flap, sin(stone_beat()) * 2.6, fly)
		spread = 1 + .32 * fly
	elif kind == 7:
		flap *= 1 + .9 * fly
		spread = 1 + .15 * fly
	var lift := clampf(absf(go) * .5 + (1.0 if active > 0 else 0.0) + .25, 0, 1)
	t_back = t_torso * Transform2D(late * .9 - cur[TILT] * .25 * (1 - back_flap) + flap * .05 * lift, Vector2(spread * (1 - .07 * flap * lift), 1 + flap * .16 * lift + sink * .5), flap * .08 * lift, back_at)
	var span_ := 1 + .45 * fly if kind == 0 else 1.0 # a gull opens its wings to fly
	t_arm_n = t_torso * Transform2D(cur[NU] - late * .3, Vector2.ONE * span_, 0, shoulder_near)
	t_hand_n = t_arm_n * Transform2D(cur[NL] - late * .3, elbow)
	t_arm_f = t_torso * Transform2D(cur[FU] - late * .3, Vector2.ONE * span_, 0, shoulder_far)
	t_hand_f = t_arm_f * Transform2D(cur[FL] - late * .3, elbow)
	sole_near = step_to(t_torso * hip_near, Vector2(hips.x + hip_near.x + cur[NX] * leg / slim, 0), cur[NY] * leg, cur[NZ] * leg, true)
	sole_far = step_to(t_torso * hip_far, Vector2(hips.x + hip_far.x + cur[OX] * leg / slim, 0), cur[OY] * leg, cur[OZ] * leg, false)
	sole_near = root * sole_near
	sole_far = root * sole_far
	t_back = root * t_back
	t_torso = root * t_torso
	t_head = root * t_head
	t_thigh_n = root * t_thigh_n
	t_thigh_f = root * t_thigh_f
	t_foot_n = root * t_foot_n
	t_foot_f = root * t_foot_f
	t_arm_n = root * t_arm_n
	t_arm_f = root * t_arm_f
	t_hand_n = root * t_hand_n
	t_hand_f = root * t_hand_f

## Two-bone leg with the knee forward. The boot is part of the shin, so the foot is raised
## until neither heel nor toe is under the ground, and a planted boot rolls from heel to toe.
## Returns the lowest point of the boot.
func step_to(hip: Vector2, goal: Vector2, up: float, depth: float, near: bool) -> Vector2:
	var aim := goal + Vector2(0, depth - up)
	var low := Vector2.ZERO
	var planted := clampf(1 - up / (leg * .12), 0, 1)
	for pass_ in 5:
		var d := aim - hip
		var far := clampf(d.length(), absf(shin - shank) + 2, leg - .5)
		var angle := atan2(-d.x, d.y)
		var open := acos(clampf((shin * shin + far * far - shank * shank) / (2 * shin * far), -1, 1))
		var thigh := Transform2D(angle - open, hip)
		var knee := thigh * Vector2(0, shin)
		var ankle := hip + d.normalized() * far
		var foot_at := Transform2D(atan2(knee.x - ankle.x, ankle.y - knee.y), knee)
		if near:
			t_thigh_n = thigh
			t_foot_n = foot_at
		else:
			t_thigh_f = thigh
			t_foot_f = foot_at
		var heel := foot_at * Vector2(heel_x, shank)
		var toe := foot_at * Vector2(toe_x, shank)
		low = heel if heel.y > toe.y else toe
		if low.y <= depth + .5:
			break
		aim.y -= low.y - depth
		aim.x += (goal.x + (heel_x if heel.y > toe.y else toe_x) - low.x) * .8 * planted
	# A long boot on a short leg still dips its tip. Slide the leg up under the shirt for that.
	var tip := (t_foot_n if near else t_foot_f) * Vector2(tip_x, shank)
	var dip := clampf(tip.y - maxf(depth, low.y), 0, leg * .25)
	if near:
		t_thigh_n.origin.y -= dip
		t_foot_n.origin.y -= dip
	else:
		t_thigh_f.origin.y -= dip
		t_foot_f.origin.y -= dip
	return low

func stamp(part: String, t: Transform2D, shade := Color.WHITE) -> void:
	if art[part]:
		draw_set_transform_matrix(t)
		draw_texture_rect(art[part], Rect2(-PIVOT[part], SIZE[part]), false, shade)

## A piece of the boss's clothes, on the head or on the back.
func wear(part: String, t: Transform2D) -> void:
	if worn.has(part):
		draw_set_transform_matrix(t * worn[part][1])
		draw_texture_rect(worn[part][0], Rect2(-Gear.PIVOT[part], Gear.SIZE[part]), false, Tint.WORN)

func _draw() -> void:
	if active > 0:
		aura()
	wear("pack", t_torso)
	stamp("back", t_back)
	stamp("foot", t_foot_f, FAR)
	stamp("thigh", t_thigh_f, FAR)
	stamp("hand", t_hand_f, FAR)
	stamp("arm", t_arm_f, FAR)
	stamp("foot", t_foot_n)
	stamp("thigh", t_thigh_n)
	stamp("torso", t_torso)
	wear("crest", t_head)
	if faces and faces[face]:
		draw_set_transform_matrix(t_head)
		draw_texture_rect(faces[face], Rect2(-PIVOT.head, SIZE.head), false)
	wear("hat", t_head)
	stamp("hand", t_hand_n)
	stamp("arm", t_arm_n)
	draw_tool()
	if active > 0:
		sparks(Vector2(0, -50), Vector2(44, 48), 5, 7, 5.5)

func aura() -> void:
	if glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(GOLD, .85))
		g.set_color(1, Color(GOLD, 0))
		glow = GradientTexture2D.new()
		glow.gradient = g
		glow.width = 64
		glow.height = 64
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(.5, .5)
		glow.fill_to = Vector2(1, .5)
	var r := 62 + 5 * sin(clock * 22)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(glow, Rect2(-r, -50 - r, r * 2, r * 2), false)

func sparks(at: Vector2, ring: Vector2, count: int, size: float, speed: float) -> void:
	for i in count:
		var a := clock * speed + TAU * i / count
		var t := Transform2D(clock * 3 + i, Vector2.ONE * size / 7, 0, at + Vector2(cos(a), sin(a)) * ring)
		draw_set_transform_matrix(t)
		draw_colored_polygon(STAR, Looks.LIST[look].colors.ink)
		draw_set_transform_matrix(t.scaled_local(Vector2.ONE * .62))
		draw_colored_polygon(STAR, GOLD)

static var STAR := PackedVector2Array([Vector2(0, -7), Vector2(2, -2.4), Vector2(7, -2), Vector2(3.2, 1.2), Vector2(4.4, 6.2), Vector2(0, 3.4), Vector2(-4.4, 6.2), Vector2(-3.2, 1.2), Vector2(-7, -2), Vector2(-2, -2.4)])
