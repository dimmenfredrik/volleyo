extends RefCounted
## Relics that react to what happens in a match, the way relics and powers work in Slay the
## Spire 2: every handler has the same hooks, all empty, and fills in only the ones it needs.
## The match calls this dispatcher at a few fixed points (see match.gd: new_match, half_time
## and the goal line). Relics are always the home side's (you).
##
## Online both sides must work out the same match, so a hook reads and changes match state only:
## no dice, no clock, nothing from outside the match. Handlers run in ORDER, never in the order
## you found the relics, so two relics give the same result whichever came first.

## The fixed order: a relic that calls a goal off goes before one that reacts to the goal.
const ORDER := [&"gull", &"hound", &"chameleon", &"dented_post", &"underdog_collar", &"snooze_button", &"soggy_pretzel", &"jukebox", &"egg_timer", &"big_clock",
	&"var_screen", &"orange", &"magic_sponge", &"captain_armband",
	&"battering_ram", &"air_horn", &"boxing_glove", &"race_flag", &"springy_laces", &"disco_ball", &"paper_pads", &"lucky_socks"]
const Relics = preload("res://run/relics.gd")
const Tricks = preload("res://run/tricks.gd")
const Pitch = preload("res://pitch.gd")
const SAY_TIME := 2.2 # seconds the HUD shows what a relic did

## The base: every hook, empty. Tricks (run/tricks.gd) use the same hooks; the ones below the
## line are only asked by tricks so far. Every hook is called for both teams: a trick checks
## that the player is one of yours (slots 0-4) itself.
class Hook:
	var used := false # for once-a-match relics; ready again at every new match
	var id := &"" # tricks: which one
	var level := 1 # tricks: 2 is "Trick II"
	## Kick-off of a new match.
	func before_match(_m) -> void:
		pass
	## The second half starts .
	func after_half_time(_m) -> void:
		pass
	## The ball is over the line for team (0 you, 1 them). false: the goal does not count.
	func goal_counts(_m, _team: int) -> bool:
		return true
	## A goal that counted.
	func after_goal(_m, _team: int) -> void:
		pass
	## Every step of play, dt seconds. For effects that last a while.
	func tick(_m, _dt: float) -> void:
		pass
	## An active relic: you pressed the relic button. false: nothing to do, keep it for later.
	func use(_m) -> bool:
		return false
	# --- asked by tricks ---
	## A pass arrived: from passed to to, a teammate.
	func after_pass(_m, _from: int, _to: int) -> void:
		pass
	## A pass just left the boot (ground or lofted), aimed at teammate to.
	func on_pass(_m, _from: int, _to: int, _loft: bool) -> void:
		pass
	## by knocked who over (a tackle, a special, a ram).
	func after_knock(_m, _by: int, _who: int) -> void:
		pass
	## by won the ball from who with a tackle (slide: a slide tackle).
	func after_tackle(_m, _by: int, _who: int, _slide: bool) -> void:
		pass
	## A shot just left the boot. strength: 0..1, how long it was held.
	func on_shot(_m, _i: int, _strength: float) -> void:
		pass
	## Shot power for this shooter, times.
	func shot_power(_m, _i: int) -> float:
		return 1.0
	## A keeper got to a shot. true: the trick took over, the keeper does nothing more.
	func after_save(_m, _keeper: int, _shooter: int) -> bool:
		return false
	## Your shot came off the post or the bar.
	func after_post(_m) -> void:
		pass
	## How fast the match clock runs, times.
	func hurry(_m) -> float:
		return 1.0
	## How many goals this one is worth.
	func goal_value(_m, _team: int) -> int:
		return 1
	## i and j, opponents, are in touch (closer than 2.1 m).
	func contact(_m, _i: int, _j: int) -> void:
		pass
	## victim slipped on a bone dropped by i.
	func slipped(_m, _i: int, _victim: int) -> void:
		pass
	## A special did something: what is "tongue_ball" (the tongue caught the ball), ...
	func after_skill(_m, _i: int, _what: String) -> void:
		pass
	## Tricks: half as strong again at II.
	func more(x: float) -> float:
		return x * 1.5 if level >= 2 else x

## Magic Sponge (active, once a match): every fallen player of yours gets up at once, specials ready.
class MagicSponge extends Hook:
	func use(m) -> bool:
		if down(m) == 0:
			return false # nobody to help: keep it
		for i in 5:
			m.stun[i] = 0.0
			m.cd[i] = 0.0
		m.hooks.say("MAGIC SPONGE!", &"magic_sponge")
		return true
	static func down(m) -> int:
		return range(5).filter(func(i): return m.stun[i] > 0).size()

## Captain's Armband (active, once a match): the whole team sprints flat out for twelve seconds.
class CaptainArmband extends Hook:
	const PACE := 1.25
	const ACCEL := 1.2
	const TIME := 12.0
	var left := 0.0
	func before_match(_m) -> void:
		left = 0.0
	func use(m) -> bool:
		left = TIME
		var r: Dictionary = m.rules[0].duplicate()
		r["pace"] = float(r.get("pace", 1.0)) * PACE
		r["accel"] = float(r.get("accel", 63.0)) * ACCEL
		m.rules[0] = r
		m.hooks.say("CAPTAIN'S ARMBAND!", &"captain_armband")
		return true
	func tick(m, dt: float) -> void:
		if left <= 0:
			return
		left -= dt
		if left <= 0:
			var r: Dictionary = m.rules[0].duplicate()
			r["pace"] = float(r.get("pace", 1.0)) / PACE
			r["accel"] = float(r.get("accel", 63.0)) / ACCEL
			m.rules[0] = r

## Half-time Orange: your team runs 25 % faster in the second half.
class HalfTimeOrange extends Hook:
	const PACE := 1.04
	func after_half_time(m) -> void:
		var r: Dictionary = m.rules[0].duplicate()
		r["pace"] = float(r.get("pace", 1.0)) * PACE
		m.rules[0] = r
		m.hooks.say("HALF-TIME ORANGE!", &"orange")

## Broken VAR Screen: their first goal of the match does not count.
class BrokenVar extends Hook:
	func goal_counts(m, team: int) -> bool:
		if team != 1 or used:
			return true
		used = true
		m.hooks.say("VAR: NO GOAL!", &"var_screen")
		return false

## Gull's Feather: a loose ball picked up, not a pass that arrived, sends you flying.
class GullFeather extends Hook:
	var loose := false
	func before_match(_m) -> void:
		loose = false
	func tick(m, _dt: float) -> void:
		if loose and m.owner >= 0 and m.owner < 4 and m.ball != Vector2.ZERO:
			m.burst[m.owner] = maxf(m.burst[m.owner], 2.4 if m.weather == &"wind" else 1.2)
			m.burst_k[m.owner] = maxf(m.burst_k[m.owner], 1.3)
			m.hooks.say("GULL'S FEATHER!", &"gull")
		loose = m.owner < 0 and (m.intended < 0 or m.intended >= 5)

## Old Bone: whoever loses the ball is off to fetch it.
class OldBone extends Hook:
	var had := -1
	func before_match(_m) -> void:
		had = -1
	func tick(m, _dt: float) -> void:
		if m.owner >= 5 and had >= 0:
			m.burst[had] = maxf(m.burst[had], 1.2)
			m.burst_k[had] = maxf(m.burst_k[had], 1.12)
			had = -1
		elif m.owner >= 0:
			had = m.owner if m.owner < 4 and m.ball != Vector2.ZERO else -1

## Magic Wand: every second special of your team is ready again at once.
class MagicWand extends Hook:
	const NTH := 2
	var n := 0
	var before := [0.0, 0.0, 0.0, 0.0]
	func before_match(_m) -> void:
		n = 0
		before = [0.0, 0.0, 0.0, 0.0]
	func tick(m, _dt: float) -> void:
		for i in 4:
			if m.cd[i] > before[i]:
				n += 1
				if n % NTH == 0:
					m.cd[i] = 0.0
					m.hooks.say("ABRACADABRA!", &"chameleon")
			before[i] = m.cd[i]

## Dented Post: so close! A save or the woodwork makes the whole team furious.
class DentedPost extends Hook:
	const TIME := 6.0
	var left := 0.0
	func before_match(_m) -> void:
		left = 0.0
	func after_post(m) -> void:
		left = TIME
		m.hooks.say("SO CLOSE! NOW WE ARE ANGRY!", &"dented_post")
	func after_save(m, keeper: int, shooter: int) -> bool:
		if keeper == 9 and shooter < 5:
			after_post(m)
		return false
	func tick(m, dt: float) -> void:
		if left > 0:
			left -= dt
			m.team_pace[0] *= 1.1
	func shot_power(_m, i: int) -> float:
		return 1.2 if left > 0 and i < 5 else 1.0

## Underdog Collar: stronger for as long as you are behind.
class UnderdogCollar extends Hook:
	var on := false
	func before_match(_m) -> void:
		on = false
	func tick(m, _dt: float) -> void:
		var behind: bool = m.score[0] < m.score[1]
		if behind and not on:
			m.hooks.say("UNDERDOGS!", &"underdog_collar")
		on = behind
		if on:
			m.team_pace[0] *= 1.1
	func shot_power(_m, i: int) -> float:
		return 1.15 if on and i < 5 else 1.0

## Snooze Button: whoever you knock over sleeps in.
class SnoozeButton extends Hook:
	func after_knock(m, by: int, who: int) -> void:
		if by < 5 and who >= 5:
			m.stun[who] *= 2.0

## Soggy Pretzel: their first shots of the match are limp.
class SoggyPretzel extends Hook:
	const SHOTS := 3
	var n := 0
	func before_match(_m) -> void:
		n = 0
	func shot_power(_m, i: int) -> float:
		return .6 if i >= 5 and n < SHOTS else 1.0
	func on_shot(m, i: int, _strength: float) -> void:
		if i >= 5 and n < SHOTS:
			n += 1
			m.hooks.say("SOGGY! %d LEFT" % (SHOTS - n) if n < SHOTS else "SOGGY! THE LAST ONE", &"soggy_pretzel")

## Jukebox: a save by their keeper puts a record on, and his team cannot help dancing.
class Jukebox extends Hook:
	const TIME := 1.5
	func after_save(m, keeper: int, shooter: int) -> bool:
		if keeper == 9 and shooter < 5:
			m.dance = TIME
			m.hooks.say("EVERYBODY DANCE!", &"jukebox")
		return false

## Egg Timer: the last stretch of each half, and overtime.
class EggTimer extends Hook:
	const LAST := 20.0
	var on := false
	func before_match(_m) -> void:
		on = false
	func tick(m, dt: float) -> void:
		var now: bool = m.left <= LAST
		if now and not on:
			m.hooks.say("TICK, TOCK!", &"egg_timer")
		on = now
		if on:
			m.team_pace[0] *= 1.12
			for i in 4:
				m.cd[i] = maxf(0, m.cd[i] - dt)

## Impatient Clock: it cannot wait for somebody to win.
class BigClock extends Hook:
	var on := false
	func before_match(_m) -> void:
		on = false
	func tick(m, _dt: float) -> void:
		var now: bool = m.score[0] != m.score[1]
		if now and not on:
			m.hooks.say("THE CLOCK IS IN A HURRY!", &"big_clock")
		on = now
	func hurry(m) -> float:
		return 2.0 if m.score[0] > m.score[1] else (1.25 if m.score[0] < m.score[1] else 1.0)

# --- The relics you unlock with a style (run/unlocks.gd) ---

## Bruisers. Battering Ram: at a sprint with the ball, the first opponent you touch goes down.
class BatteringRam extends Hook:
	const REST := 12.0
	const FAST := 9.0 # m/s
	var wait := 0.0
	func before_match(_m) -> void:
		wait = REST
	func tick(_m, dt: float) -> void:
		wait = maxf(0, wait - dt)
	func contact(m, i: int, j: int) -> void:
		if wait > 0 or i >= 5 or m.owner != i or j == 9 or m.stun[j] > 0 or m.v[i].length() < FAST or m.airborne(j) or m.steady(j):
			return
		wait = REST
		m.knock(i, j, .5)
		m.hooks.say("BATTERING RAM!", &"battering_ram")

## Bruisers. Air Horn: first-time finishes are harder and the keeper is late.
class AirHorn extends Hook:
	func shot_power(m, i: int) -> float:
		return 1.35 if i < 5 and m.finish != "" else 1.0
	func on_shot(m, i: int, _strength: float) -> void:
		if i < 5 and m.finish != "":
			m.reflex_cut = minf(m.reflex_cut, .6)
			m.hooks.say("AIR HORN!", &"air_horn")

## Counter Punch. Boxing Glove: just after you win the ball, a shot needs no charging.
class BoxingGlove extends Hook:
	const TIME := 4.0
	var left := 0.0
	var theirs := false # they had the ball last
	func before_match(_m) -> void:
		left = 0.0
		theirs = false
	func tick(m, dt: float) -> void:
		if m.owner >= 5:
			theirs = true
			left = 0.0
			return
		if m.owner < 0:
			return
		if theirs:
			theirs = false
			if m.ball != Vector2.ZERO: # not a kick-off
				left = TIME
				m.hooks.say("BOXING GLOVE!", &"boxing_glove")
		if left <= 0:
			return
		left -= dt
		if m.owner < 4 and m.shooting_player != m.owner:
			m.charge = 1.0
			m.shooting_player = m.owner
		m.over = 0.0 # and it cannot be held too long
		if left <= 0 and not m.shot_held:
			m.charge = 0.0
			m.shooting_player = -1
	func on_shot(_m, i: int, _strength: float) -> void:
		if i < 5:
			left = 0.0

## Counter Punch. Race Flag: your keeper has it, everybody runs.
class RaceFlag extends Hook:
	const PACE := 1.3
	const TIME := 5.0
	var left := 0.0
	var had := false
	func before_match(_m) -> void:
		left = 0.0
		had = false
	func tick(m, dt: float) -> void:
		var has: bool = m.owner == 4
		if has and not had:
			left = TIME
			m.hooks.say("RACE FLAG!", &"race_flag")
		had = has
		if left > 0:
			left -= dt
			m.team_pace[0] *= PACE

## Tiki-taka. Springy Laces: whoever passes is off at once.
class SpringyLaces extends Hook:
	func on_pass(m, from: int, _to: int, _loft: bool) -> void:
		if from < 4:
			m.burst[from] = 2.0
			m.burst_k[from] = 1.4

## Tiki-taka. Disco Ball: three passes in a row and their keeper falls over at the next shot.
class DiscoBall extends Hook:
	const PASSES := 3
	var n := 0
	func before_match(_m) -> void:
		n = 0
	func tick(m, _dt: float) -> void:
		if m.owner >= 5 or (m.owner >= 0 and m.ball == Vector2.ZERO):
			n = 0
	func after_pass(m, from: int, _to: int) -> void:
		if from >= 5:
			return
		n += 1
		if n == PASSES:
			m.hooks.say("DISCO TIME! SHOOT!", &"disco_ball")
	func on_shot(m, i: int, _strength: float) -> void:
		if i < 5 and n >= PASSES:
			m.stun[9] = 1.1
			m.hooks.say("DAZZLED!", &"disco_ball")
		if i < 5:
			n = 0

## Sunday League. Newspaper Pads: time on the ground runs twice as fast for you.
class PaperPads extends Hook:
	func tick(m, dt: float) -> void:
		for i in 5:
			m.stun[i] = maxf(0, m.stun[i] - dt)

## Sunday League. Lucky Socks: the first goal of the match is worth two.
class LuckySocks extends Hook:
	func goal_value(_m, team: int) -> int:
		return 2 if team == 0 and not used else 1
	func after_goal(m, team: int) -> void:
		if team == 0 and not used:
			used = true
			m.hooks.say("LUCKY SOCKS: COUNTS DOUBLE!", &"lucky_socks")

# --- Tricks (run/tricks.gd). Every one says what it did with m.hooks.trick(): a pop over the
# player, an effect on the pitch and its family's sound (main.gd), and a count for the bot. ---

## Chaos. Bulldozer: win the ball with a tackle and charge on, untouchable for a moment.
class Bulldozer extends Hook:
	func after_tackle(m, by: int, _who: int, _slide: bool) -> void:
		if by >= 5:
			return
		m.shield = maxf(m.shield, more(1.0))
		m.burst[by] = more(1.0)
		m.burst_k[by] = 1.3 if level >= 2 else 1.15
		m.hooks.trick(id, by, "ring", m.p[by])

## Chaos. Pile-on: every opponent you knock down, the team runs faster for a while. Stacks.
class PileOn extends Hook:
	const PACE := .1
	const TIME := 2.5
	const MOST := 3
	var stacks: Array = [] # seconds left of each
	func before_match(_m) -> void:
		stacks = []
	func after_knock(m, by: int, who: int) -> void:
		if by >= 5 or who < 5:
			return
		stacks.append(more(TIME))
		if stacks.size() > MOST:
			stacks.pop_front()
		m.hooks.trick(id, by, "ring", m.p[who], stacks.size())
	func tick(m, dt: float) -> void:
		for k in range(stacks.size() - 1, -1, -1):
			stacks[k] -= dt
			if stacks[k] <= 0:
				stacks.remove_at(k)
		m.team_pace[0] *= 1.0 + PACE * stacks.size()

## Chaos. Shockwave: a slide tackle that hits floors the other opponents near the one it hit.
class Shockwave extends Hook:
	func after_tackle(m, by: int, who: int, slide: bool) -> void:
		if by >= 5 or not slide:
			return
		var hit := 0
		for j in range(5, 10):
			if j != who and m.stun[j] <= 0 and m.p[j].distance_to(m.p[who]) < more(2.0):
				m.knock(by, j, .6) # yours: Pile-on counts them too
				hit += 1
		m.hooks.trick(id, by, "ring", m.p[who], hit)

## Chaos, Skull only. Bone-rattle: whoever slips on his bone takes the opponents around with them.
class BoneRattle extends Hook:
	func slipped(m, i: int, victim: int) -> void:
		if i >= 5:
			return
		var hit := 0
		for j in range(5, 9):
			if j != victim and m.stun[j] <= 0 and m.p[j].distance_to(m.p[victim]) < (5.0 if level >= 2 else 3.0):
				m.knock(i, j, .7)
				hit += 1
		m.hooks.trick(id, i, "ring", m.p[victim], hit)

## Tiki-taka. One-two: get the ball straight back from the one you passed to, shot fully charged.
class OneTwo extends Hook:
	var last := [-1, -1, -99.0] # the last pass: from, to, when
	var clock := 0.0
	func before_match(_m) -> void:
		last = [-1, -1, -99.0]
	func tick(_m, dt: float) -> void:
		clock += dt
	func after_pass(m, from: int, to: int) -> void:
		if from >= 5:
			return
		var back: bool = from == last[1] and to == last[0] and clock - last[2] <= more(2.0)
		last = [from, to, clock]
		if back and to < 4:
			m.charge = 1.0
			m.shooting_player = to
			last = [-1, -1, -99.0] # a new one-two needs two new passes
			m.hooks.trick(id, to, "streak", m.p[to])

## Tiki-taka. Metronome: each pass in a row adds shot power until you lose the ball.
class Metronome extends Hook:
	const PER := .03
	const MOST := 5
	func after_pass(m, from: int, to: int) -> void:
		if from < 5:
			m.hooks.trick(id, to, "streak", m.p[to], m.chain[0])
	func shot_power(m, i: int) -> float:
		return 1.0 + more(PER) * mini(m.chain[0], MOST) if i < 5 else 1.0

## Tiki-taka. Through Ball: a pass to a teammate running forward goes into his path, and he sprints.
class ThroughBall extends Hook:
	func on_pass(m, from: int, to: int, loft: bool) -> void:
		if from >= 5 or to >= 4 or loft or m.v[to].dot(m.forward(to)) < 3.0 or (m.p[to] - m.p[from]).dot(m.forward(to)) < 3.0:
			return # only a forward pass to a teammate running forward
		var dest: Vector2 = (m.p[to] + m.v[to] * .8).clamp(-m.inside(1), m.inside(1))
		m.bv = m.ball.direction_to(dest) * m.bv.length()
		m.burst[to] = more(.8) + .3 # counted from the kick: about the time the ball is on its way
		m.burst_k[to] = 1.15 if level >= 2 else 1.08
		m.hooks.trick(id, to, "streak", m.p[to])

## Tiki-taka, keeper. Sweeper Keeper: the keeper puts the ball down and dribbles out (brain.gd).
## How far he may go is m.hooks.sweep, metres from his goal line.
class Sweeper extends Hook:
	var out := false
	func before_match(m) -> void:
		m.hooks.sweep = Pitch.L if level >= 2 else 16.0
		m.hooks.sweep_pace = 1.25 if level >= 2 else 1.15
		out = false
	func tick(m, _dt: float) -> void:
		if m.owner != 4:
			out = false
		elif not out and Pitch.L - m.p[4].y > 5.0:
			out = true
			m.hooks.trick(id, 4, "streak", m.p[4])

## Cannon. Long Range: a goal shot from outside the box counts double. At II those shots fly harder.
class LongRange extends Hook:
	const BOX := 15.0 # m from their goal line: further out is "outside the box"
	func line() -> float: # a shot must start further back than this (y; you attack towards -L)
		return BOX - Pitch.L
	func shot_power(m, i: int) -> float:
		return 1.15 if level >= 2 and i < 5 and m.ball.y > line() else 1.0
	func on_shot(m, i: int, _strength: float) -> void:
		if i < 5 and m.ball.y > line():
			m.hooks.trick(id, i, "flame", m.ball, 0, false) # a flame, not counted: only goals count
	func goal_value(m, team: int) -> int:
		if team == 0 and m.shot_by >= 0 and m.shot_by < 5 and m.shot_from.y > line():
			m.hooks.trick(id, m.shot_by, "flame", m.ball)
			return 2
		return 1

## Cannon. Curler: a charged shot starts wide of the post, out of the keeper's reach, and bends back in
## to where it was aimed.
## The keeper reads it later (brain.gd reads m.reflex_cut).
class Curler extends Hook:
	const BEND := 3.4 # m it swerves by the goal line
	const CORNER := 4.2 # m from the middle of the goal
	const PULL := 60.0 # m/s2, the most it can turn
	const ROOM := Vector2(9, 16) # m from goal: no bend closer than x (no time to come back), all of it from y
	func on_shot(m, i: int, strength: float) -> void:
		if i >= 4 or i != m.controlled or strength < .4 or m.bv.y > -5:
			return
		var line := -Pitch.L
		var t: float = (line - m.ball.y) / m.bv.y
		var lands: float = m.ball.x + m.bv.x * t
		var side := signf(lands) if absf(lands) > .3 else (1.0 if m.p[9].x < 0 else -1.0)
		var dist: float = m.ball.distance_to(Vector2(lands, line))
		var near: float = smoothstep(ROOM.x, ROOM.y, dist)
		# It finds the corner better than a straight one
		lands = lerpf(lands, side * maxf(CORNER, absf(lands)), (.8 if level >= 2 else .5) * near * (1.0 - m.far(m.ball, Vector2(lands, line))))
		var bend: float = more(BEND) * near * (1.0 - m.far(m.ball, Vector2(lands, line)))
		var flies: float = dist / m.bv.length()
		bend = minf(bend, .5 * PULL * flies * flies) # a hard shot has less time to come back
		if bend < .3:
			return
		var speed: float = m.bv.length()
		m.bv = m.ball.direction_to(Vector2(lands + side * bend, line)) * speed
		t = absf((line - m.ball.y) / minf(-5.0, m.bv.y))
		m.curl = Vector2(-side * 2.0 * bend / (t * t), 0)
		var late: float = lerpf(.5 if level >= 2 else .62, 1.0, m.far(m.ball, Vector2(lands, line)))
		m.reflex_cut = minf(m.reflex_cut, late) # not on top of a perfect shot
		m.hooks.trick(id, i, "flame", m.ball)

## Cannon. Rebound: a saved shot comes back to the shooter (every other one; every one at II).
class Rebound extends Hook:
	var saves := 0
	func before_match(_m) -> void:
		saves = 0
	func after_save(m, keeper: int, shooter: int) -> bool:
		if keeper < 5 or shooter >= 4 or m.stun[shooter] > 0:
			return false
		saves += 1
		if level < 2 and saves % 2 == 0:
			return false
		var to: Vector2 = m.p[shooter] + m.v[shooter] * .25
		m.bv = m.ball.direction_to(to) * clampf(m.ball.distance_to(to) * 1.6, 11.0, 24.0)
		m.vz = 2.0
		m.intended = shooter
		m.last_touch = keeper
		m.free_time = 0.0
		m.shooting = false
		m.curl = Vector2.ZERO
		m.hooks.trick(id, shooter, "flame", m.ball)
		return true

## Cannon, Zazzo only. Tongue Shot: a ball his Tongue catches goes straight at goal.
class TongueShot extends Hook:
	func after_skill(m, i: int, what: String) -> void:
		if i >= 4 or what != "tongue_ball" or m.owner != i:
			return
		var goal := Vector2(0, -Pitch.L)
		if level < 2 and m.p[i].distance_to(goal) > 40.0:
			return # at II from anywhere
		m.facing[i] = m.p[i].direction_to(goal) # spat straight at goal, whichever way he faced
		m.charge = 1.0 if level >= 2 else .8
		m.controlled = i
		m.launch(i, {"move": Vector2.ZERO}, true, false)
		m.hooks.trick(id, i, "flame", m.ball)

static func handler(id: StringName) -> Hook:
	match id:
		&"orange": return HalfTimeOrange.new()
		&"gull": return GullFeather.new()
		&"hound": return OldBone.new()
		&"chameleon": return MagicWand.new()
		&"dented_post": return DentedPost.new()
		&"underdog_collar": return UnderdogCollar.new()
		&"snooze_button": return SnoozeButton.new()
		&"soggy_pretzel": return SoggyPretzel.new()
		&"jukebox": return Jukebox.new()
		&"egg_timer": return EggTimer.new()
		&"big_clock": return BigClock.new()
		&"var_screen": return BrokenVar.new()
		&"magic_sponge": return MagicSponge.new()
		&"captain_armband": return CaptainArmband.new()
		&"battering_ram": return BatteringRam.new()
		&"air_horn": return AirHorn.new()
		&"boxing_glove": return BoxingGlove.new()
		&"race_flag": return RaceFlag.new()
		&"springy_laces": return SpringyLaces.new()
		&"disco_ball": return DiscoBall.new()
		&"paper_pads": return PaperPads.new()
		&"lucky_socks": return LuckySocks.new()
		&"bulldozer": return Bulldozer.new()
		&"pile_on": return PileOn.new()
		&"shockwave": return Shockwave.new()
		&"bone_rattle": return BoneRattle.new()
		&"one_two": return OneTwo.new()
		&"metronome": return Metronome.new()
		&"through_ball": return ThroughBall.new()
		&"sweeper": return Sweeper.new()
		&"long_range": return LongRange.new()
		&"curler": return Curler.new()
		&"rebound": return Rebound.new()
		&"tongue_shot": return TongueShot.new()
	return null

var hooks: Array = []
var home := {} # your rules as the match began, so a new match starts clean
var news := "" # what the last relic did, for the HUD; the HUD clears it
var news_time := 0.0
var fired := &"" # the relic that said it, so the HUD can make its icon jump
var ids: Array = [] # the relics, in ORDER, one for each hook; then the tricks
var tricks := {} # trick -> level (run/tricks.gd)
var fx: Array = [] # what tricks did this step, for main.gd: see trick()
var fires := {} # trick or relic -> times it fired, for the bot and the tests
var sweep := 0.0 # Sweeper Keeper: m from his own goal line your keeper may carry the ball by himself
var sweep_pace := 1.0 # ...and how much faster he runs with it

## rules: your team's rules from Run.teams(), with "relics" and "tricks" in them.
func _init(rules: Dictionary):
	home = rules
	for id in ORDER:
		if id in rules.get("relics", []):
			hooks.append(handler(id))
			ids.append(id)
	tricks = rules.get("tricks", {})
	for id in Tricks.TABLE: # their own fixed order, after the relics
		if tricks.has(id):
			var h := handler(id)
			h.id = id
			h.level = tricks[id]
			hooks.append(h)
			ids.append(id)

## A trick did its thing: a pop over player who ("BULLDOZER!"), an effect on the pitch ("ring",
## "streak" or "flame") at at, and its family's sound. n: a count to show (Pile-on stacks, the
## Metronome's chain). counted false: only the effect, not a real firing (Long Range's flame).
func trick(id: StringName, who: int, kind: String, at: Vector2, n := 0, counted := true) -> void:
	if counted:
		fires[id] = fires.get(id, 0) + 1
	if fx.size() < 16:
		fx.append({"id": id, "family": Tricks.family(id), "who": who, "kind": kind, "at": at, "n": n, "line": Tricks.find(id).pop if counted else ""})

func has_trick(id: StringName) -> bool:
	return tricks.has(id)

func say(line: String, id := &"") -> void:
	fires[id] = fires.get(id, 0) + 1
	news = line
	fired = id
	news_time = SAY_TIME

func before_match(m) -> void:
	m.rules[0] = home
	for h in hooks:
		h.used = false
		h.before_match(m)

func half_time(m) -> void:
	for h in hooks:
		h.after_half_time(m)

func goal_counts(m, team: int) -> bool:
	for h in hooks:
		if not h.goal_counts(m, team):
			return false
	return true

func after_goal(m, team: int) -> void:
	for h in hooks:
		h.after_goal(m, team)

func tick(m, dt: float) -> void:
	fx.clear() # main.gd has read last step's
	m.team_pace = [1.0, 1.0]
	for h in hooks:
		h.tick(m, dt)

func after_pass(m, from: int, to: int) -> void:
	for h in hooks:
		h.after_pass(m, from, to)

func on_pass(m, from: int, to: int, loft: bool) -> void:
	for h in hooks:
		h.on_pass(m, from, to, loft)

func after_knock(m, by: int, who: int) -> void:
	for h in hooks:
		h.after_knock(m, by, who)

func after_tackle(m, by: int, who: int, slide: bool) -> void:
	for h in hooks:
		h.after_tackle(m, by, who, slide)

func on_shot(m, i: int, strength: float) -> void:
	for h in hooks:
		h.on_shot(m, i, strength)

func shot_power(m, i: int) -> float:
	var x := 1.0
	for h in hooks:
		x *= h.shot_power(m, i)
	return x

func after_save(m, keeper: int, shooter: int) -> bool:
	for h in hooks:
		if h.after_save(m, keeper, shooter):
			return true
	return false

## The most any hook says this goal is worth (tricks never add up to more than double).
func goal_value(m, team: int) -> int:
	var n := 1
	for h in hooks:
		n = maxi(n, h.goal_value(m, team))
	return n

func after_post(m) -> void:
	for h in hooks:
		h.after_post(m)

func hurry(m) -> float:
	var x := 1.0
	for h in hooks:
		x *= h.hurry(m)
	return x

func contact(m, i: int, j: int) -> void:
	for h in hooks:
		h.contact(m, i, j)

func slipped(m, i: int, victim: int) -> void:
	for h in hooks:
		h.slipped(m, i, victim)

func after_skill(m, i: int, what: String) -> void:
	for h in hooks:
		h.after_skill(m, i, what)

## The relic you use with the relic button (Relics.active), &"" when there is none.
func active() -> StringName:
	for id in ids:
		if Relics.find(id).get("active", &"") == &"match":
			return id
	return &""

## Still unused this match?
func charged() -> bool:
	var k := ids.find(active())
	return k >= 0 and not hooks[k].used

## The relic button: the active relic does its thing, once a match. Gives back the relic that
## fired, &"" when there was none, it was used already, or it had nothing to do.
func use(m) -> StringName:
	var k := ids.find(active())
	if k < 0 or hooks[k].used or not hooks[k].use(m):
		return &""
	hooks[k].used = true
	return ids[k]
