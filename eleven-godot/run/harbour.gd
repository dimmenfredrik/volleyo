extends RefCounted
## The final's own pitch: the quay of Gull Harbour Crew. Rules only, nothing is drawn here
## (see harbour_view.gd). The match owns one of these in `boss`, or null in every other match.
##
## Three phases. In "first to" formats the pitch turns after every second goal, in Timed every
## 60 seconds. LOW tide: bollards on the touchlines. HIGH tide: two slippery puddles.
## CRANE: crates drop near the ball. Everything dangerous is shown before it can touch anyone.
const Pitch = preload("res://pitch.gd")
const Draft = preload("res://run/draft.gd")
const Weather = preload("res://run/weather.gd")

enum { LOW, HIGH, CRANE }
const PHASES := [
	{"name": "LOW TIDE", "line": "Bollards on the touchlines. The ball bounces off."},
	{"name": "HIGH TIDE", "line": "Two puddles. Everything slides in them."},
	{"name": "CRANE DROP", "line": "Crates land near the ball, in the yellow rings."},
]
const GOALS := 2 # goals per phase
const TIME := 60.0 # seconds per phase in a timed match
const BANNER := 3.0 # s the name of a new phase is shown
const RISE := 2.0 # s for the puddles to fill. They only slide when full

const PUDDLES := [[Vector2(-10, -9), Vector2(4.4, 3.2)], [Vector2(10, 9), Vector2(4.4, 3.2)]]
const GRIP := .4 # share of the steering that is left in a puddle
const PUDDLE_ROLL := .4 # on top of what rain does to the ball

const BOLLARD := .55 # m, radius
const BOLLARD_Y := [-24.0, -12.0, 0.0, 12.0, 24.0]

const CRATE := .95 # m, radius
const CRATE_TOP := 1.7 # m, balls above this fly over
const CAP := 3 # crates on the pitch, the one in the air included
const WARNING := 1.5 # s the ringed shadow grows before the crate lands
const FIRST := 3.0 # s from kick-off to the first crate
const EVERY := Vector2(6, 8) # s between crates
const HITS := 2 # balls it takes to break one
const HARD := 6.0 # m/s, a softer touch does not count as a hit

var timed := false
var dice: RandomNumberGenerator
var phase := LOW
var clock := 0.0 # s played
var banner := BANNER # s left of the name of the phase
var rise := 0.0 # how full the puddles are, 0..1
var wait := FIRST
var falling := [] # [where, seconds until it lands]
var crates := [] # [where, hits left]
var events := [] # [what, where] since the last frame, for sound and drawing: "turn", "land", "hit", "smash"

func _init(seed := 0, is_timed := false):
	timed = is_timed
	dice = Draft.dice(seed, "harbour")

## Before every kick-off: the quay is cleared, and maybe the pitch turns.
func kick_off(goals: int):
	falling.clear()
	crates.clear()
	wait = FIRST
	if not timed:
		turn(goals / GOALS)

func turn(to: int):
	to = mini(to, CRANE)
	if to <= phase:
		return
	phase = to
	banner = BANNER
	wait = FIRST
	events.append(["turn", Vector2.ZERO])

## Runs during the 3-2-1 too, so the tide is in when the ball rolls.
func tick(dt: float):
	banner = maxf(0, banner - dt)
	rise = move_toward(rise, 1.0 if phase == HIGH else 0.0, dt / RISE)

## How deep in a puddle a spot is: below 1 is in it.
static func depth(puddle: Array, at: Vector2) -> float:
	return ((at - puddle[0]) / puddle[1]).length()

func wet(at: Vector2) -> bool:
	if phase != HIGH or rise < 1:
		return false
	for puddle in PUDDLES:
		if depth(puddle, at) < 1:
			return true
	return false

func roll(at: Vector2) -> float:
	return Weather.TABLE[&"rain"].roll * PUDDLE_ROLL if wet(at) else 1.0

func slide(at: Vector2) -> float:
	return Weather.TABLE[&"rain"].slide if wet(at) else 1.0

func step(m, dt: float):
	clock += dt
	tick(dt)
	if timed:
		turn(int(clock / TIME))
	if m.owner < 0:
		for y in BOLLARD_Y:
			for x in [-Pitch.W, Pitch.W]:
				bounce(m, Vector2(x, y), BOLLARD, 1.1)
	if phase == CRANE:
		crane(m, dt)
	for crate in crates.duplicate():
		touch(m, crate)

func crane(m, dt: float):
	for f in falling.duplicate():
		f[1] -= dt
		if f[1] <= 0:
			falling.erase(f)
			crates.append([f[0], HITS])
			events.append(["land", f[0]])
	wait -= dt
	if wait > 0 or falling.size() + crates.size() >= CAP:
		return
	var at := spot(m)
	if at == Vector2.INF:
		wait = .5
		return
	falling.append([at, WARNING])
	wait = dice.randf_range(EVERY.x, EVERY.y)

## Near the ball, but never on a player, on another crate or in front of a goal.
func spot(m) -> Vector2:
	for n in 24:
		var at: Vector2 = m.ball + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(4, 8)
		if absf(at.x) > Pitch.W - 3 or absf(at.y) > Pitch.L - 12:
			continue
		if m.p.any(func(q): return q.distance_to(at) < 2.5):
			continue
		if (falling + crates).any(func(c): return c[0].distance_to(at) < 4):
			continue
		return at
	return Vector2.INF

## Pushes a loose, low ball out of something round. Returns how hard it hit, 0 for no contact.
func bounce(m, at: Vector2, radius: float, top: float) -> float:
	var off: Vector2 = m.ball - at
	var reach := radius + .25
	if off.length() >= reach or m.height > top:
		return 0.0
	var n := off.normalized() if off.length() > .01 else Vector2(-signf(at.x) if at.x != 0 else 1.0, 0)
	m.ball = at + n * reach
	var hard: float = -m.bv.dot(n)
	if hard <= 0:
		return 0.0
	m.bv = m.bv.bounce(n) * .65
	m.shooting = false
	m.intended = -1
	return hard

func touch(m, crate: Array):
	var at: Vector2 = crate[0]
	for i in 10:
		var off: Vector2 = m.p[i] - at
		var reach := CRATE + .55
		if off.length() >= reach or m.airborne(i):
			continue
		if m.tackle_cd[i] > .5 or (m.who[i].rams and m.power[i] > 0): # just tackled, or charging
			smash(crate)
			return
		var n := off.normalized() if off.length() > .01 else Vector2.RIGHT
		m.p[i] = at + n * reach
		var into: float = -m.v[i].dot(n)
		if into > 0:
			m.v[i] += n * into
			# Running straight into it: slip round the side instead of standing still.
			var round := n.orthogonal()
			m.v[i] += round * (1.0 if m.v[i].dot(round) >= 0 else -1.0) * into * .35
	if m.owner >= 0:
		var off: Vector2 = m.ball - at
		if off.length() < CRATE + .25 and m.height < CRATE_TOP:
			m.ball = at + (off.normalized() if off.length() > .01 else Vector2.RIGHT) * (CRATE + .25)
	elif bounce(m, at, CRATE, CRATE_TOP) > HARD:
		crate[1] -= 1
		if crate[1] <= 0:
			smash(crate)
		else:
			events.append(["hit", at])

func smash(crate: Array):
	crates.erase(crate)
	events.append(["smash", crate[0]])
