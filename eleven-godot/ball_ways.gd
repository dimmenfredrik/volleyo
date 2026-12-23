extends RefCounted
## TEST: other ways to run with the ball. way 0 is the game as it is today. Keys 0 to 4 change it during a match.
## [gap in metres in front of the boot, seconds between touches] at a jog and at full sprint.
static var way := int(OS.get_environment("BALL_WAY"))
const NAMES := ["I dag", "Takt", "Lang touch", "Løs ball", "Egen touch"]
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

static func bend() -> float:
	return .3 if way == 3 else 1.0
