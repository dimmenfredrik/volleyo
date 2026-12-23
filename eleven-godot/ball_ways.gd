extends RefCounted
## TEST: other ways to run with the ball. way 0 is the game as it is today. Keys 0 to 4 change it during a match.
## [gap in metres in front of the boot, seconds between touches] at a jog and at full sprint.
static var way := int(OS.get_environment("BALL_WAY"))
const NAMES := ["I dag", "Takt", "Lang touch", "Løs ball", "Egen touch", "Ekte rulling", "Fot til fot", "Jag ballen", "Under foten", "Egen kropp", "Egen ting 3"]
const JOG := {1: [.75, .36], 2: [.4, .26], 3: [1.1, .5]}
const RUN := {1: [1.4, .44], 2: [3.0, .74], 3: [2.0, .6]}
const OWN := { # way 4: by handling style
	&"glider": [[.3, .26], [.7, .34]], # close, it rolls along with him
	&"dancer": [[.35, .18], [.6, .22]], # many tiny taps
	&"electric": [[.75, .34], [1.5, .44]],
	&"heavy": [[1.2, .48], [2.1, .6]],
	&"train": [[1.2, .5], [3.0, .74]], # one boot, then he has to catch it
}
const SURE := {&"skull": [[.85, .42], [1.6, .52]]} # heavy like the others, but he keeps it
const SPRINT := Vector2(9.5, 12.0) # m/s: from a jog to a full sprint

## [gap, time] of the next touch for this player at this speed.
static func touch(d, run: float) -> Array:
	var set: Array = SURE.get(d.id,OWN.get(d.style, [JOG[1], RUN[1]])) if way == 4 else [JOG[way], RUN[way]]
	var k := smoothstep(SPRINT.x, SPRINT.y, run)
	return [lerpf(set[0][0], set[1][0], k), lerpf(set[0][1], set[1][1], k)]

static func jitter(d) -> float:
	if way == 4 and SURE.has(d.id):
		return .05
	return .13 if way == 3 else (d.jitter if way == 4 else d.jitter * .4)

## How far a player can reach to hook the ball round when he turns: a loose ball is on its own.
static func hook(d) -> float:
	if way == 3:
		return .9
	if way == 4 and SURE.has(d.id):
		return 1.6
	return {&"glider": 1.7, &"dancer": 1.6, &"electric": 1.5, &"train": 1.1, &"heavy": 1.2}.get(d.style, 1.4) if way == 4 else 1.4

## Ways 5 to 9: the ball never changes speed on its own. Only grass and a body part that reaches it do that,
## and it is the player who runs to the ball, never the other way.
static func real() -> bool:
	return way >= 5
const GRASS := {5: 11.0, 6: 5.0, 7: 9.0, 8: 11.0, 9: 10.0, 10: 10.0} # m/s2
const BEAT := {5: [.52, .74], 6: [.2, .18], 7: [.75, 1.25], 9: [.58, .76], 10: [.4, .9]} # s between touches, jog and sprint
const LONG := {&"dancer": .68, &"glider": .76, &"train": 1.12, &"heavy": 1.05} # way 10: how far each style knocks it
static func beat(run: float, style := &"") -> float:
	return lerpf(BEAT[way][0], BEAT[way][1], smoothstep(SPRINT.x, SPRINT.y, run)) * (LONG.get(style, 1.0) if way == 10 else 1.0)
## Way 10: the ball is a thing of its own. It has a size, it hits bodies, and whoever gets to it first has it.
static func thing() -> bool:
	return way == 10
const BALL := .45 # m, radius
const BODY := .5
const BOUNCE := .45 # share of the speed left after a body
static var boxes := false # draw the hitboxes
## What he moves it with in way 9.
static func tool(d) -> StringName:
	if way != 9:
		return &"boot"
	return {&"gull": &"beak", &"docker": &"beak", &"inky": &"arm", &"skull": &"bone"}.get(d.id, &"boot")
static func reach(d) -> float:
	return {&"beak": 1.7, &"bone": 2.1}.get(tool(d), 1.35)
## Way 10: how far he can put a leg out to take the ball round a turn. The neat ones reach further.
static func stretch(d) -> float:
	return {&"dancer": 2.0, &"glider": 2.0, &"electric": 1.85}.get(d.style, 2.2 if d.id == &"skull" else 1.8)
## The ball stays under a boot, or in a tentacle, all the time.
static func kept(d) -> bool:
	return way == 8 or tool(d) == &"arm"

static func bend() -> float:
	return .3 if way == 3 else 1.0
