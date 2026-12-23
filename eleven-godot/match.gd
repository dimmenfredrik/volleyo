extends RefCounted
const Weather = preload("res://run/weather.gd")
const Venues = preload("res://run/venues.gd")
const Pitch = preload("res://pitch.gd")
const Roster = preload("res://characters/roster.gd")
const Philosophies = preload("res://run/philosophies.gd")
const Harbour = preload("res://run/harbour.gd")
const RelicHooks = preload("res://run/relic_hooks.gd")

# Metres on the X/Z plane. Ball elevation is measured from the turf.
# Who plays in each slot. Slots 0-4 are home, 5-9 away, and 4 and 9 keep goal.
# Everything a character can do is read from its definition, never from the slot number.
var who: Array = Roster.lineup()
# Team rules from each side's philosophy, home first. See run/philosophies.gd.
var rules: Array = [Philosophies.NEUTRAL.duplicate(), Philosophies.NEUTRAL.duplicate()]
var boost := [0.0,0.0] # time left of a speed boost
var spell := [0.0,0.0] # how long the team has had the ball
var chain := [0,0] # completed passes in a row
## Tricks (run/tricks.gd, run/relic_hooks.gd) change these:
var team_pace := [1.0,1.0] # the team runs this much faster right now (Pile-on)
var burst: Array[float] = [] # seconds left of a player's sprint burst (Bulldozer, Through Ball)
var burst_k: Array[float] = [] # ...and how much faster it makes him
var curl := Vector2.ZERO # m/s2 sideways on a curling shot (Curler)
var reflex_cut := 1.0 # the keeper facing a curling shot reads it this much later
var shot_by := -1 # who took the shot now in flight, -1 when none (Long Range)
var shot_from := Vector2.ZERO # where it was taken from
const START = [Vector2(0,0),Vector2(0,15*Pitch.KY),Vector2(-10*Pitch.KX,6*Pitch.KY),Vector2(10*Pitch.KX,6*Pitch.KY),Vector2(0,Pitch.L-2.2)]
# The player you control must be able to run away from a sprinting CPU player.
const SPRINT_USER = 1.35
const SPRINT_CPU = 1.12
const G = 23.0
var brain = preload("res://brain.gd").new()
var p: Array[Vector2] = []
var v: Array[Vector2] = []
var facing: Array[Vector2] = []
var power: Array[float] = []
var stun: Array[float] = []
var cd: Array[float] = []
var tackle_cd: Array[float] = []
var ball := Vector2.ZERO
var bv := Vector2.ZERO
var height := 0.0
var vz := 0.0
var owner := -1
var controlled := 0
## You steer your own keeper while he has the ball. He carries it in his hands inside his box, where
## nobody can take it, and puts it at his feet when he walks out of it or has held it for HANDS s.
const POST := 6.2 # m from the middle: a shot between 5 and this came off the post
const HANDS := 6.0
const REST := 3.0 # s without touching anything before he throws it out by himself
const BOX := Vector2(11,10) # m, half the width and the depth of the box on the pitch
var steered := false # a player is at the controls: the keeper follows them too
var at_feet := false
var resting := 0.0
## A teammate you sent into space by holding Cross: who, where to and for how long.
const TAP := .18 # s, a shorter press is a plain cross
var runner := -1
var run_to := Vector2.ZERO
var run_time := 0.0
var run_on := -1 # he has been played in and runs on to where the ball comes down
var aimed := -1 # who a pass would go to now
var starter := 0 # 0-3, the home player who takes the kick-off and is controlled first
var score := [0,0]
var event := ""
var charge := 0.0
var intended := -1
var last_touch := 0
var held := 0.0
var free_time := 0.0
var shield := 0.0
var shooting := false
var shot_held := false
var auto_switch := 0.0
var shooting_player := -1
var skill_by := -1 # who used the last special
## Tongues that are out, for drawing: player -> [where the tip is, seconds left, "ball", "mate" or "miss"].
var licks := {}
var decoys := {} # player -> [where, seconds left, holding a fake ball]
const DECOY_TIME := 3.0
const SEE_THROUGH := 3.5 # m, opponents this close can tell it is cardboard
const POP_AT := 1.1 # m, an opponent this close tackles the decoy and pops it
## Skull's bones on the grass: [where, seconds left, who dropped it]. The first opponent who steps on one slips.
var bones := []
const BONE_TIME := 12.0
const BONES := 2 # lying at once, for each Skull
const SLIP := .95 # s on the ground
var slip_at := Vector2.ZERO # where the last one went, for the drawing
## Moth's dust: [where, seconds left, who, radius]. Opponents in it are slow and can not tackle.
var dust := []
const DUST_TIME := 4.0
const DUST_PACE := .5
## Docker's crates: a yard of its own with the rules of the quay (run/harbour.gd), on any ground.
## A crate here also knows how long it stays and who ordered it: [where, hits, seconds left, who].
var yard := Harbour.new()
const CRATE_FALL := .75 # s from the ring on the ground until it lands
const CRATE_TIME := 5.0 # s it stays in the way
const CRATE_HIT := 1.8 # m, opponents this close when it lands go down
var warps := [] # Blorg's jumps, for the drawing: [from, to, seconds left, who]
const WARP_TIME := .45
const STATUE := 1.5 # m, how far Grim's stone stops a shot
const FETCH_KICK := 21.0 # m/s, Hound's kick ahead
var pop_at := Vector2.ZERO # where the last decoy was popped, for the drawing
var zip: Array[float] = [] # seconds left of being pulled along a tongue to a teammate
var zip_to: Array[int] = []
const LICK := .3
## First-time finishes: press shoot just before a loose ball reaches you and you hit it on arrival,
## with the foot or, in the air, with the head. No charging. Timing decides how clean it is.
var strike: Array[float] = [] # seconds since shoot was pressed for a strike, -1 when not waiting
var finish := "" # "volley" or "header" for the last first-time shot, for the drawing
const STRIKE_WAIT := .5 # how long a press stays ready
const STRIKE_SWEET := .12 # pressed this long before contact is perfect
const HEAD_TOP := 2.6 # m, highest ball you can head
var last_q := 0.0 # how clean the last first-time strike was, 0..1
## Timing, for the player you control only (the computer has its own knobs, run/difficulty.gd).
## Shots: let go in the gold on the gauge for a perfect one. Before it the shot is only softer.
## Hold on past it and the shot gets wilder: wide, then over.
const FILL := .6 # seconds to a full charge
const GOLD_AT := .8 # the charge where the gold starts
const GOLD_LATE := .1 # seconds of gold after the gauge is full
const WILD := .4 # seconds after the gold until a shot is as wild as it gets
const PERFECT_KICK := 1.12
## Range: from here a shot loses its sting and the keeper sees it coming, whatever upgrades and
## tricks say, so the way to goal is through the defence and not over it.
const FAR := 19.0 # m from goal where it starts
const TOO_FAR := 33.0 # ...and where it is at its weakest
const TIRED := .35 # share of the speed gone by then
## Right in front of goal the keeper has no time to spread himself.
const KEEPER_REACH := 1.5
const KEEPER_CLOSE := .95 # m he covers the moment a shot leaves the boot
const KEEPER_SPREAD := .3 # seconds until he covers all of it
## A second try in the same attack: the first hard shot may bounce back to the shooter, the next
## ones the keeper reaches a little further for, holds, and gets away to a teammate.
const SIEGE := 5.0 # s after a save that the next shot counts as the same attack
const SETTLE := .22 # m more reach for each save in the attack, three at most
const THROW_SAFE := .4 # s after a keeper's throw or kick before an opponent can touch it
const PERFECT_READ := .72 # the keeper sees a perfect shot this much later
var over := 0.0 # seconds the shot was held past a full charge
## Tackles: close in and wait. Right up against them is perfect, a bit far off only pokes the
## ball loose, and one that hits nothing leaves you off balance.
const TACKLE := 2.48 # m, a standing tackle wins the ball from here
const SLIDE := 3.4
const TIGHT := .71 # share of that reach where a tackle is perfect
const POKE := 1.25 # ...and where it still gets a toe on the ball
const TRIP := .55 # seconds off balance after a miss, longer for a slide
var trip: Array[float] = [] # seconds left off balance
## What the timing gave this step: "shot", "tackle", "volley", "header" (all perfect), "poke",
## "early" (a tackle that missed) or "wild". Empty most of the time.
var timing := ""
const HOT := 1.7 # seconds on the ball until Cinder is as hot as it gets
const BOIL := 2.5 # ...and until it boils over
const HOT_SHOT := .45 # how much harder a shot is by then
const FLOAT := 13.0 # m/s along the ground of a ball in Zorb's beam
const SCORCH := .6 # a shot from someone this hot goes straight through everyone but the keeper
var scorching := false
var beamed := false # the loose ball is in it
const TONGUE_WIDTH := .85 # m either side of the aim line
const ZIP_SPEED := 24.0

func reset(team:int):
	p.clear()
	v.clear()
	facing.clear()
	power.clear()
	stun.clear()
	cd.clear()
	tackle_cd.clear()
	zip.clear()
	strike.clear()
	zip_to.clear()
	licks.clear()
	decoys.clear()
	burst.clear()
	burst_k.clear()
	trip.clear()
	bones.clear()
	dust.clear()
	warps.clear()
	yard.falling.clear()
	yard.crates.clear()
	runner = -1
	run_on = -1
	aimed = -1
	at_feet = false
	resting = 0
	over = 0
	siege = [0.0,0.0]
	saves = [0,0]
	thrown = false
	curl = Vector2.ZERO
	reflex_cut = 1.0
	shot_by = -1
	for i in range(10):
		var start: Vector2 = START[i % 5] * (1 if i < 5 else -1)
		if i % 5 == 0:
			start.y = (1.0 if i == team * 5 else 6.0) * (1 if i < 5 else -1)
		p.append(start)
		v.append(Vector2.ZERO)
		facing.append(forward(i))
		power.append(0)
		stun.append(0)
		cd.append(0)
		tackle_cd.append(0)
		zip.append(0)
		strike.append(-1)
		zip_to.append(-1)
		burst.append(0)
		burst_k.append(1)
		trip.append(0)
	var spot := p[starter]
	p[starter] = p[0]
	p[0] = spot
	controlled = starter
	claim(starter if team == 0 else 5)
	boost = [0.0,0.0]
	spell = [0.0,0.0]
	chain = [0,0]
	ball = Vector2.ZERO
	charge = 0
	shot_held = false
	shooting_player = -1
	auto_switch = 0
	event = ""
	dance = 0.0
	if boss:
		boss.kick_off()

## Puts other characters in the slots. Ten ids, home first. Call before reset.
func line_up(ids: Array):
	who = Roster.lineup(ids)

## Takes two loadouts from run/loadout.gd, home first. Call before reset.
func load_teams(home: Dictionary, away: Dictionary):
	who = home.who + away.who
	rules = [home.rules, away.rules]
	set_weather(home.rules.get("weather", &""))
	set_venue(home.rules.get("venue", &""))
	var b = away.rules.get("boss")
	boss = Harbour.new(b.seed) if b else null
	hooks = RelicHooks.new(home.rules) if home.rules.has("relics") or home.rules.has("tricks") else null

## Your event relics, see run/relic_hooks.gd. null without any (quick matches, tests).
var hooks = null
var siege := [0.0,0.0] # seconds left of an attack that has already been saved once, by side of the keeper
var saves := [0,0] # shots saved in it
var habit := 0.0 # the corner you shoot at most: -1 always left, 1 always right (the keeper of the final reads it)
var second_half := false # for the relics
var left := INF # seconds left of this half: whoever keeps the clock tells the match
var dance := 0.0 # seconds left of the opponents dancing (Jukebox)

## How fast the clock runs right now (Impatient Clock).
func clock_rate() -> float:
	return hooks.hurry(self) if hooks else 1.0

## A new match: no goals, and every relic ready again. Call before reset.
func new_match():
	score = [0,0]
	habit = 0.0
	siege = [0.0,0.0]
	saves = [0,0]
	second_half = false
	left = INF
	if hooks:
		hooks.before_match(self)

## The relic button (player 1 in a solo run only; the computer never presses it). Gives back the
## active relic that fired, &"" when nothing happened. See run/relic_hooks.gd.
func use_relic() -> StringName:
	return hooks.use(self) if hooks else &""

## The second half begins. main.gd calls this at half-time.
func half_time():
	second_half = true
	if hooks:
		hooks.half_time(self)

## The pitch of the final, see run/harbour.gd. null in every other match.
var boss = null
func wet(at:Vector2) -> bool:
	return boss != null and boss.wet(at)

## The weather of this match, see run/weather.gd. Wind blows to the right in the first half.
var weather := &""
var roll := 1.0
var slide_far := 1.0
var wind := 0.0
func set_weather(kind: StringName):
	var w: Dictionary = Weather.find(kind)
	weather = kind
	roll = w.get("roll", 1.0)
	slide_far = w.get("slide", 1.0)
	wind = w.get("wind", 0.0)

## The ground this match is played on, see run/venues.gd.
var venue := &""
var hang := 1.0
var spring := 0.0
var hold := 1.0
var spots := []
var spot := {}
var ground_roll := 1.0
const CARRY_GRIP := .7 # on ice: with less than this, turning alone loses the ball
func set_venue(kind: StringName):
	var g: Dictionary = Venues.find(kind)
	venue = kind
	ground_roll = g.get("roll", 1.0)
	hang = g.get("hang", 1.0)
	spring = g.get("bounce", 0.0)
	hold = g.get("grip", 1.0)
	spots = g.get("spots", [])
	spot = g.get("spot", {})

func on_spot(at:Vector2) -> bool:
	return not spots.is_empty() and Venues.on_spot(spots, at)

## How fast a ball on the ground slows here.
func drag(at:Vector2) -> float:
	var x: float = roll * ground_roll * (boss.roll(at) if boss else 1.0)
	return x * spot.get("roll", 1.0) if on_spot(at) else x

## Share of the steering a player has here.
func grip_at(at:Vector2) -> float:
	return minf(hold, Harbour.GRIP) if wet(at) else hold

func side(i:int) -> int:
	return 0 if i < 5 else 1

## How much faster the team runs right now.
func pace(i:int) -> float:
	var r: Dictionary = rules[side(i)]
	var x: float = r.get("pace",1.0) * team_pace[side(i)]
	return x * r.win_boost.speed if r.has("win_boost") and boost[side(i)] > 0 else x

## How much faster this team's passes and shot charge are right now.
func rhythm(t:int) -> float:
	var r: Dictionary = rules[t]
	var x := 1.0
	if r.has("chain"):
		x += r.chain.per * mini(chain[t], r.chain.max)
	if r.has("slow_possession") and spell[t] > r.slow_possession.after:
		x *= r.slow_possession.pass
	return x

# Arcade running. Players ease up to speed, carry a little momentum when they let go,
# and curve into a new direction instead of snapping to it. A hard reversal plants
# and pushes off, so changing your mind still feels quick.
const EASE_TOP = .4 # share of the push left when nearly at full speed
const COAST = .5 # slowing down without input, as a share of accel
const TURN_SLOW = 13.0 # radians per second at a jog
const TURN_FAST = 7.5 # radians per second at full sprint
const PLANT = 2.2 # radians; a sharper change of direction is a reversal

## h: a CharacterDef (or anything with the Handling numbers). null is the plain feel.
static func glide(cur:Vector2,want:Vector2,accel:float,dt:float,h = null) -> Vector2:
	var burst := EASE_TOP
	var brake := 1.0
	var turn := 1.0
	var cut := 1.0
	if h != null:
		accel *= h.accel
		burst = h.burst
		brake = h.brake
		turn = h.turn
		cut = h.cut
	var s := cur.length()
	var top := want.length()
	if top < .05:
		# Let go: coast to a stop, softer at the end.
		s = maxf(0,s - dt*accel*COAST*brake*(.45 + .55*minf(1,s/6.0)))
		return cur.normalized()*s if s > 0 else Vector2.ZERO
	if s < .6:
		return cur.move_toward(want,dt*accel)
	var dir := cur/s
	var aim := want/top
	var angle := dir.angle_to(aim)
	if absf(angle) > PLANT:
		# Reversal: brake hard along the old line and push off the new way.
		return cur.move_toward(want,dt*accel*1.15*cut)
	var rate := lerpf(TURN_SLOW,TURN_FAST,clampf(s/10.0,0,1))*turn
	var step := clampf(angle,-rate*dt,rate*dt)
	dir = dir.rotated(step)
	# A tight turn bleeds a little speed, more for the stiff ones.
	s *= 1.0 - absf(step)*.12/turn
	if s < top:
		var near := s/top
		s = minf(top,s + dt*accel*(1.0 - (1.0-burst)*near*near))
	else:
		s = maxf(top,s - dt*accel*COAST*brake)
	return dir*s

func speed(i:int) -> float:
	return who[i].speed

func cooldown(i:int) -> float:
	return who[i].cooldown

func forward(i:int) -> Vector2:
	return Vector2.UP if i < 5 else Vector2.DOWN

func inside(margin:float) -> Vector2:
	return Vector2(Pitch.W-margin,Pitch.L-margin)

func enemy(i:int, j:int) -> bool:
	return (i < 5) != (j < 5)

func claim(i:int):
	var t := side(i)
	var passed := -1 # a pass arrived: who passed it
	if enemy(i,last_touch):
		boost[t] = rules[t].win_boost.time if rules[t].has("win_boost") else 0.0
		spell = [0.0,0.0]
		chain = [0,0]
	elif intended == i and i != last_touch:
		chain[t] += 1
		passed = last_touch
	curl = Vector2.ZERO
	reflex_cut = 1.0
	shot_by = -1
	if i != owner:
		charge = 0
		shooting_player = -1
	owner = i
	last_touch = i
	intended = -1
	shooting = false
	beamed = false
	# First touch: a soft one kills the pass dead, a heavy one springs off the boot.
	trapped = false
	dv = facing[i] * bv.length() * (1.0 - who[i].soft) * .35 if i % 5 != 4 else Vector2.ZERO
	if Ways.thing() and i % 5 != 4 and i == controlled and passed >= 0:
		# It rolls on the way you hold the stick, a stride in front of him. No stick: he kills it.
		if wish.length() > .1:
			facing[i] = wish.normalized()
			dv = facing[i] * (maxf(v[i].length() * .8,5.0) + bv.length() * (1.0 - who[i].soft) * .15)
		else:
			dv *= .4
	touch_t = 0
	if ball.distance_to(p[i]) > who[i].tether + TOUCH_AT:
		ball = (p[i] + facing[i] * who[i].tether).clamp(-inside(.15),inside(.15)) # won from a distance (snatch, tongue, a knock)
	bv = Vector2.ZERO
	vz = 0
	height = 0
	free_time = 0
	held = 0
	at_feet = false
	resting = 0
	run_on = -1
	shield = .6 if passed >= 0 and passed % 5 == 4 else 0.23 # time to turn with a keeper's throw
	if i < 4 or (i == 4 and steered):
		controlled = i
	if hooks and passed >= 0:
		hooks.after_pass(self,passed,i)

func select_near(exclude:int):
	var best := INF
	for i in range(4):
		if i == exclude:
			continue
		var cost := p[i].distance_to(ball + bv * .15) + stun[i] * 9.0
		if cost < best:
			best = cost
			controlled = i

func pass_target(i:int, aim:Vector2) -> int:
	var best := INF
	var result := -1
	var dir := aim.normalized() if aim.length() > .25 else (facing[i] if steered else forward(i))
	for j in range(10):
		if j == i or enemy(i,j) or j % 5 == 4:
			continue
		var diff := p[j]-p[i]
		# Where you aim decides, in radians. Being 15 m nearer the best range is worth 7 degrees.
		var cost := absf(dir.angle_to(diff)) + absf(diff.length()-12) * .008 + stun[j] * .8
		if j == aimed:
			cost -= .06 # no flicker between two in the same direction
		if cost < best:
			best = cost
			result = j
	return result

## Sends a teammate into space: up the pitch, where the opponents are furthest away.
func send(j:int):
	runner = j
	var best := -INF
	var f := forward(j).y
	for ahead in [0.0,6.0,11.0]:
		for wide in [-9.0,-5.0,0.0,5.0,9.0]:
			var y := minf(p[j].y * f + ahead,Pitch.L - 6.0)
			var at := Vector2(clampf(p[j].x + wide,3 - Pitch.W,Pitch.W - 3),y * f)
			if at.distance_to(p[j]) < 4:
				continue
			var room := 8.0
			for k in 4:
				room = minf(room,at.distance_to(p[5 + k if j < 5 else k]))
			# Close to goal the middle is worth more than the corner flag.
			var value := room + (y - p[j].y * f) * .3 - absf(at.x) * .25 * smoothstep(10,Pitch.L - 6,y)
			if value > best:
				best = value
				run_to = at

## Where a ball played to a runner should come down: as far as he gets while it is on its way.
func lead(j:int, loft:bool) -> Vector2:
	var dest := p[j]
	var stride: float = who[j].speed * pace(j) * SPRINT_USER * .92
	for k in 3:
		var gap := ball.distance_to(dest)
		var time: float = flight_time(gap,side(j)) if loft else gap / (clampf(20 + gap * .54,23,33) * rules[side(j)].get("short",1.0))
		dest = p[j].move_toward(run_to,stride * time)
	return dest.clamp(-inside(1),inside(1))

func flight_time(gap:float, team:int) -> float:
	return clampf(gap / 21,.86,1.33) * lerpf(1.35,1.0,hang) / rules[team].get("long",1.0)

## How far along the shot gauge you are, 0..1, and where the gold starts and ends on it.
func gauge() -> float:
	return (charge * FILL + over) / (FILL + GOLD_LATE + WILD)

static func gold() -> Vector2:
	return Vector2(GOLD_AT * FILL, FILL + GOLD_LATE) / (FILL + GOLD_LATE + WILD)

## 0 near goal, 1 where a shot is at its weakest.
func far(from:Vector2, target:Vector2) -> float:
	return smoothstep(FAR,TOO_FAR,from.distance_to(target))

## 0 up to the end of the gold, 1 when held as long as it matters.
func wildness() -> float:
	return clampf((over - GOLD_LATE) / WILD,0,1)

func launch(i:int, a:Dictionary, shot:bool, loft:bool):
	var aim: Vector2 = a.get("move",Vector2.ZERO)
	var warm := heat(i)
	shooting = shot
	thrown = not shot and not sweeping(i)
	runner = -1
	run_on = -1
	beamed = false
	scorching = shot and warm >= SCORCH
	finish = ""
	owner = -1
	last_touch = i
	intended = -1
	free_time = 0
	held = 0
	vz = 0
	if shot:
		event = "shoot"
		var strength := charge if i == controlled else .60
		var x := aim.x * 4.3
		if absf(x) < .45:
			var keeper := 9 if i < 5 else 4
			x = -3.65 if p[keeper].x >= 0 else 3.65
		var wild := wildness() if i == controlled else 0.0
		x += (signf(x) * 3.0) * wild # held too long: it drifts wide of where you aimed
		var target := Vector2(a.get("placement", x),forward(i).y * Pitch.L)
		var kick: float = (28 + strength * 15) * who[i].shot * (1 + HOT_SHOT * warm)
		var r: Dictionary = rules[side(i)]
		kick *= r.get("cpu_shot",1.0) * r.get("shot",1.0)
		if r.has("long_shot") and ball.distance_to(target) > r.long_shot.range:
			kick *= r.long_shot.power
		if hooks:
			kick *= hooks.shot_power(self,i)
		var tired := far(ball,target)
		kick *= 1.0 - TIRED * tired
		bv = ball.direction_to(target) * kick
		vz = (3.5 + strength * 6 + 5.0 * wild) * lerpf(1.0,hang,.8) # light air: a flatter shot, or every one flies over
		if i == controlled and strength >= GOLD_AT:
			if wild <= 0:
				timing = "shot"
				bv *= PERFECT_KICK
				reflex_cut = lerpf(PERFECT_READ,1.0,tired)
			elif wild > .3:
				timing = "wild"
		shot_by = i
		shot_from = ball
		if i == controlled:
			habit = lerpf(habit,signf(target.x),.35)
		if hooks:
			hooks.on_shot(self,i,strength)
	else:
		event = "pass"
		var j:int = a.get("target",-1)
		if j < 0 or j >= 10 or j == i or enemy(i,j):
			j = pass_target(i,aim)
		intended = j
		var speed: float = clampf(20 + ball.distance_to(p[j]) * .54,23,33) * rhythm(side(i)) * rules[side(i)].get("short",1.0)
		var dest := (p[j] + v[j] * minf(.48,ball.distance_to(p[j])/speed) * .64).clamp(-inside(1),inside(1))
		if a.get("into_run",false):
			dest = lead(j,loft)
			run_on = j
			run_to = dest
		var wild: float = rules[side(i)].get("pass_wild",0.0)
		if wild > 0: # Golden Boot: passes go astray, by an angle worked out from the match itself
			var roll := fposmod(sin(ball.x * 12.9898 + ball.y * 78.233 + p[j].x * 3.7) * 43758.5453, 1.0) * 2 - 1
			dest = (ball + (dest - ball).rotated(wild * roll)).clamp(-inside(1),inside(1))
		if loft:
			var flight := flight_time(ball.distance_to(dest),side(i))
			bv = (dest-ball)/flight
			vz = flight * G * hang * .5 + 1.2 / flight # arrives at chest height: control it or head it
		else:
			bv = ball.direction_to(dest) * speed
		if hooks:
			hooks.on_pass(self,i,j,loft)
		if j < 4:
			controlled = j
			auto_switch = .55
	facing[i] = bv.normalized()
	v[i] *= .75
	charge = 0
	shooting_player = -1

func airborne(i:int) -> bool:
	return who[i].lift >= 0 and power[i] > who[i].lift

## A special that carries him along (a dash, a charge, a leap) or turns him to stone takes the ball with it:
## no body stops the ball and nobody picks it up. A tackle still can, unless he is steady or in the air.
func swept(i:int) -> bool:
	return Ways.thing() and power[i] > 0 and (who[i].rush > 0 or airborne(i) or stoned(i))

## Cannot be knocked over or robbed while its special runs.
func steady(i:int) -> bool:
	return who[i].steady and power[i] > 0

## How hot a player who boils is, 0..1, from how long they have had the ball.
func heat(i:int) -> float:
	return clampf(held / HOT,0,1) if owner == i and who[i].boils else 0.0

## Too long on the ball: it flies off and Cinder sits down in a cloud of steam.
func boil_over(i:int):
	dv = facing[i].rotated(.6) * 9
	spill(i)
	stun[i] = .9
	event = "boil"

func knock(i:int, j:int, duration:float):
	if j % 5 == 4 or airborne(j) or steady(j):
		return
	stun[j] = duration * who[j].light
	power[j] = 0
	v[j] = p[i].direction_to(p[j]) * 9
	if j == owner:
		claim(i)
	event = "hit"
	if hooks:
		hooks.after_knock(self,i,j)

func tackle(i:int, slide:bool):
	if tackle_cd[i] > 0 or trip[i] > 0:
		return
	tackle_cd[i] = 1.12 if slide else .75
	var dir := p[i].direction_to(ball)
	v[i] = dir * (16 * slide_far * (boss.slide(p[i]) if boss else 1.0) if slide else 11.0)
	if owner < 0 or not enemy(i,owner):
		return
	var reach := SLIDE if slide else TACKLE
	var yours := i == controlled
	var gap := p[i].distance_to(p[owner])
	var ahead: bool = slide or dir.dot(facing[i]) > -.35
	if shield > 0 or gap >= reach or not ahead:
		if yours and owner % 5 != 4:
			if shield <= 0 and ahead and gap < reach * POKE and not airborne(owner) and not steady(owner):
				timing = "poke"
				dv = v[owner] * .4 + dir.orthogonal() * (5.0 if dir.cross(facing[i]) <= 0 else -5.0)
				spill(owner)
			elif gap >= reach or not ahead: # not when he only just got the ball
				timing = "early"
				trip[i] = TRIP * (1.5 if slide else 1.0)
		return
	var victim := owner
	if yours and minf(gap,p[i].distance_to(ball)) < reach * TIGHT and victim % 5 != 4 and not airborne(victim) and not steady(victim):
		timing = "tackle"
	knock(i,owner,.54 if slide else rules[side(i)].tackle_stun)
	if timing == "tackle" and owner == i: # clean: away with the ball before anyone reacts
		shield = maxf(shield,.45)
		burst[i] = maxf(burst[i],.7)
		burst_k[i] = maxf(burst_k[i],1.15)
	if hooks and owner == i:
		hooks.after_tackle(self,i,victim,slide)

func activate(i:int):
	var c = who[i]
	if c.special == &"decoy" and decoys.has(i):
		swap(i) # the second press, free while the decoy stands
		return
	if cd[i] > 0 or i % 5 == 4 or c.special == &"":
		return
	cd[i] = c.cooldown
	power[i] = c.duration
	skill_by = i
	event = "skill"
	if c.special == &"snatch":
		if owner >= 0 and enemy(i,owner) and p[i].distance_to(p[owner]) < c.reach:
			knock(i,owner,.57)
		elif owner < 0 and p[i].distance_to(ball) < c.reach and height < 2.1:
			claim(i)
	elif c.special == &"pick":
		var free: bool = owner >= 0 and enemy(i,owner) and owner % 5 != 4 and not airborne(owner) and not steady(owner) and shield <= 0
		if (free and p[i].distance_to(p[owner]) < c.reach) or (owner < 0 and p[i].distance_to(ball) < c.reach and height < 1.4):
			claim(i)
			shield = .45
			burst[i] = .6
			burst_k[i] = 1.2
	elif c.special == &"beam":
		if owner == i:
			beam(i)
	elif c.special == &"tongue":
		tongue(i)
	elif c.special == &"bone":
		var own := bones.filter(func(b): return b[2] == i)
		if own.size() >= BONES:
			bones.erase(own[0])
		bones.append([(p[i] - facing[i] * 1.2).clamp(-inside(.5),inside(.5)), BONE_TIME, i])
	elif c.special == &"dust":
		dust.append([p[i], DUST_TIME, i, c.reach])
	elif c.special == &"crate":
		order(i)
	elif c.special == &"warp":
		warp(i)
	elif c.special == &"stone":
		burst[i] = c.duration + .7 # out of the stone with a jump
		burst_k[i] = 1.25
	elif c.special == &"fetch":
		fetch(i)
	elif c.special == &"decoy":
		decoys[i] = [p[i], DECOY_TIME, owner == i]
	elif c.special == &"blast":
		for j in range(10):
			if enemy(i,j) and j % 5 != 4 and p[i].distance_to(p[j]) < c.reach:
				knock(i,j,.5)

## Zorb lifts the ball over everyone and sets it down at the teammate with the most grass around them.
func beam(i:int):
	var best := -1
	var most := -INF
	for j in range(side(i) * 5,side(i) * 5 + 4):
		var gap := p[i].distance_to(p[j])
		if j == i or stun[j] > 0 or gap < 5:
			continue
		var room := 8.0
		for k in range(10):
			if enemy(i,k) and k % 5 != 4:
				room = minf(room,p[j].distance_to(p[k]))
		var value := room * 1.5 + (p[j]-p[i]).dot(forward(i)) * .5 - maxf(0,gap - 22)
		if value > most:
			most = value
			best = j
	if best < 0:
		return
	launch(i,{"target":best},false,true)
	var time := clampf(ball.distance_to(p[best]) / FLOAT,.9,1.4)
	bv = (p[best] + v[best] * .4 - ball).limit_length(30) / time
	vz = time * G * hang * .5 + 1.0 / time
	beamed = true
	event = "skill"

## Docker calls the crane: a crate falls where the opponent with the ball is heading, else on the
## nearest one, else in front of him.
func order(i:int):
	var mark := -1
	var near: float = who[i].reach
	for j in range(10):
		if not enemy(i,j) or j % 5 == 4 or p[i].distance_to(p[j]) >= near:
			continue
		mark = j
		near = p[i].distance_to(p[j])
		if j == owner:
			break
	var at := p[mark] + v[mark] * .45 if mark >= 0 else p[i] + facing[i] * 4
	yard.falling.append([at.clamp(Vector2(1.5-Pitch.W,7-Pitch.L),Vector2(Pitch.W-1.5,Pitch.L-7)), CRATE_FALL, i])

func unload(dt:float):
	for f in yard.falling.duplicate():
		f[1] -= dt
		if f[1] > 0:
			continue
		yard.falling.erase(f)
		yard.crates.append([f[0], Harbour.HITS, CRATE_TIME, f[2]])
		yard.events.append(["land", f[0]])
		for j in range(10):
			if not enemy(j,f[2]) or j % 5 == 4 or airborne(j) or steady(j) or p[j].distance_to(f[0]) > CRATE_HIT:
				continue
			if j == owner:
				spill(j)
			stun[j] = .75 * who[j].light
			power[j] = 0
			v[j] = f[0].direction_to(p[j]) * 9
			event = "hit"
	for c in yard.crates.duplicate():
		c[2] -= dt
		if c[2] <= 0:
			yard.smash(c)
		else:
			yard.touch(self,c)

## Blorg is gone, and back: ahead with the ball, in the way of whoever has it, or at a loose ball.
func warp(i:int):
	var from := p[i]
	var to: Vector2 = from + facing[i] * who[i].reach
	if owner >= 0 and enemy(i,owner):
		if from.distance_to(p[owner]) > who[i].reach + 1 or owner % 5 == 4:
			cd[i] = 1.0
			return
		to = p[owner] + facing[owner] * 1.7
	elif owner < 0 and from.distance_to(ball) < who[i].reach + 1:
		to = ball - from.direction_to(ball)
	p[i] = to.clamp(Vector2(1-Pitch.W,6-Pitch.L),Vector2(Pitch.W-1,Pitch.L-6))
	v[i] *= .4
	warps.append([from,p[i],WARP_TIME,i])
	event = "swap"
	if owner == i:
		ball = p[i] + facing[i] * who[i].tether
		dv = v[i]
		shield = maxf(shield,.3)

## Grim is a statue right now.
func stoned(i:int) -> bool:
	return power[i] > 0 and who[i].special == &"stone"

## Hound with the ball kicks it far ahead and tears after it. Without it he calls: a loose ball
## rolls to him, and a teammate who has it passes at once.
func fetch(i:int):
	if owner == i:
		var way := facing[i]
		owner = -1
		last_touch = i
		intended = i
		shooting = false
		thrown = false
		free_time = 0
		charge = 0
		shooting_player = -1
		vz = 0
		bv = way * FETCH_KICK
		burst[i] = 1.3
		burst_k[i] = 1.5
	elif owner >= 0 and not enemy(i,owner) and p[i].distance_to(ball) < who[i].reach * 2:
		launch(owner,{"target":i},false,false)
		event = "skill"
	elif owner < 0 and not shooting and height < 2.5 and p[i].distance_to(ball) < who[i].reach:
		bv = ball.direction_to(p[i]) * maxf(bv.length(),18)
		intended = i
		free_time = minf(free_time,.3)
	else:
		cd[i] = 1.0 # nothing to fetch: try again soon

## Is this player in an opponent's cloud of dust?
func dusted(i:int) -> bool:
	for d in dust:
		if enemy(i,d[2]) and p[i].distance_to(d[0]) < d[3]:
			return true
	return false

func lie_about(dt:float):
	for w in warps:
		w[2] -= dt
	warps = warps.filter(func(w): return w[2] > 0)
	if not yard.falling.is_empty() or not yard.crates.is_empty():
		unload(dt)
	for d in dust:
		d[1] -= dt
	dust = dust.filter(func(d): return d[1] > 0)
	for b in bones:
		b[1] -= dt
		for j in range(10):
			if not enemy(j,b[2]) or j % 5 == 4 or stun[j] > 0 or airborne(j) or steady(j) or p[j].distance_to(b[0]) > who[b[2]].reach:
				continue
			b[1] = 0
			if j == owner:
				spill(j)
			stun[j] = SLIP * who[j].light
			power[j] = 0
			v[j] *= .7
			slip_at = b[0]
			event = "slip"
			if hooks:
				hooks.slipped(self,b[2],j)
			break
	bones = bones.filter(func(b): return b[1] > 0)

## Agent Bill swaps places with his cardboard copy. The ball comes along.
func swap(i:int):
	var at: Vector2 = decoys[i][0]
	decoys.erase(i)
	p[i] = at
	v[i] *= .5
	skill_by = i
	event = "swap"
	if owner == i:
		ball = p[i] + facing[i] * who[i].tether
		dv = v[i]
		shield = maxf(shield, .3) # a moment to get going before anyone reacts

## Where opponent i thinks the ball is. Far from Agent Bill, a decoy holding a fake ball fools them.
func seen_ball(i:int) -> Vector2:
	if owner >= 0 and enemy(i,owner) and decoys.has(owner) and decoys[owner][2] and p[i].distance_to(p[owner]) > SEE_THROUGH:
		return decoys[owner][0]
	return ball

## How far along the aim line a point is, or -1 when the tongue misses it.
func along_tongue(i:int, pt:Vector2) -> float:
	var to := pt - p[i]
	var along := to.dot(facing[i])
	if along <= 0 or along > who[i].reach or absf(to.cross(facing[i])) > TONGUE_WIDTH:
		return -1
	return along

## Zazzo's tongue flicks out along the aim. The ball, loose or at an opponent's feet, is pulled in.
## Missing the ball but catching a teammate yanks Zazzo across to them. Missing everything wastes it.
func tongue(i:int):
	var tip: Vector2 = p[i] + facing[i] * who[i].reach
	var target := ball if owner < 0 else p[owner]
	var ours := owner >= 0 and not enemy(i,owner)
	var hit := along_tongue(i,target) if not ours and (owner >= 0 or height < 2.1) else -1.0
	if hit >= 0 and owner >= 0 and (owner % 5 == 4 or airborne(owner) or steady(owner) or shield > 0):
		hit = -1 # keepers, flyers and the steady keep the ball
	var kind := "miss"
	if hit >= 0:
		kind = "ball"
		tip = target
		if owner >= 0:
			knock(i,owner,.45)
		claim(i)
		licks[i] = [tip, LICK, kind]
		if hooks:
			hooks.after_skill(self,i,"tongue_ball") # Tongue Shot may fire it at goal
		return
	else:
		var best := -1
		var near := INF
		for j in range(10):
			if j == i or enemy(i,j) or j % 5 == 4:
				continue
			var d := along_tongue(i,p[j])
			if d > 1.6 and d < near:
				best = j
				near = d
		if best >= 0:
			tip = p[best]
			kind = "mate"
			zip[i] = near / ZIP_SPEED
			zip_to[i] = best
	licks[i] = [tip, LICK, kind]

## A loose ball is on its way and close enough to finish first time.
func can_strike(i:int) -> bool:
	return owner < 0 and i % 5 != 4 and stun[i] <= 0 and bv.length() > 5 and p[i].distance_to(ball) < 9 and (ball-p[i]).dot(bv) < 0

## Contact: shoot first time. q is 1 for a perfectly timed press and falls to 0 at the edges.
func strike_ball(i:int):
	var age := strike[i]
	strike[i] = -1
	var q := clampf(1 - absf(age - STRIKE_SWEET) / .2, 0, 1)
	var header := height > .7
	last_q = q
	if i == controlled and q >= .7:
		timing = "header" if header else "volley"
	var keeper := 9 if i < 5 else 4
	var look: float = wish.x if Ways.thing() and i == controlled else facing[i].x # he looks at the ball while he runs to it: your stick aims
	var aim := (look if absf(look) > .45 else 0.0) * 4.3
	var x := aim if aim != 0 else (-3.65 if p[keeper].x >= ball.x else 3.65)
	x += clampf((age - STRIKE_SWEET) * 14, -4, 4) # early pulls one way, late the other
	var target := Vector2(x, forward(i).y * Pitch.L)
	var incoming := bv.length()
	owner = -1
	last_touch = i
	intended = -1
	free_time = 0
	held = 0
	shooting = true
	finish = "header" if header else "volley"
	event = "shoot"
	var kick: float
	if header:
		kick = (19 + 9 * q + incoming * .1) * who[i].shot * (1 + .15 * who[i].air) * rules[side(i)].get("head",1.0)
		vz = -1.5 # headed down
	else:
		kick = (27 + 11 * q + incoming * .15) * who[i].shot * rules[side(i)].get("shot",1.0)
		vz = 1.5 + 2.5 * q
	if hooks:
		kick *= hooks.shot_power(self,i)
	bv = ball.direction_to(target) * kick
	shot_by = i
	shot_from = ball
	if hooks:
		hooks.on_shot(self,i,0.0)
	facing[i] = bv.normalized()
	charge = 0
	shooting_player = -1

## Where the ball hit the edge of the pitch this step: [where, speed before, height]. Only for the
## stadium, which breaks things there.
var walls := []
var thrown := false # the loose ball was passed, not parried or lost

func step(dt:float, input:Dictionary):
	event = ""
	steered = input.get("steered",false)
	if runner >= 0 and owner != controlled:
		runner = -1
	walls.clear()
	timing = ""
	if charge <= 0:
		over = 0
	touched = -1
	for t in 2:
		boost[t] = maxf(0,boost[t]-dt)
		siege[t] = maxf(0,siege[t]-dt)
		if siege[t] <= 0:
			saves[t] = 0
	if hooks:
		hooks.tick(self,dt)
	if owner >= 0:
		spell[side(owner)] += dt
	shield = maxf(0,shield-dt)
	dance = maxf(0,dance-dt)
	auto_switch = maxf(0,auto_switch-dt)
	var switch:bool = input.get("pass",false) and owner != controlled
	if switch:
		select_near(controlled)
		auto_switch = 1.6
	elif owner >= 5 and auto_switch <= 0 and p[controlled].distance_to(ball) > 10:
		select_near(-1)
		auto_switch = .8
	var press := bool(input.get("shoot",false)) and not shot_held
	shot_held = input.get("shoot",false)
	if shooting_player != owner:
		charge = 0
		shooting_player = -1
	var start_owner := owner
	bumps.clear()
	var active := controlled
	var mine := input
	if owner == 4 and active == 4:
		mine = keep(input,dt)
	elif run_on >= 0 and run_on == active and owner < 0 and intended == run_on:
		mine = input.duplicate() # you have just been played in: he runs on to it, you time the shot
		mine.move = ((run_to - p[active]) / .25).limit_length()
		mine.sprint = true
	wish = input.get("move",Vector2.ZERO)
	if Ways.thing() and owner < 0 and intended == active and run_on != active and not shooting and active % 5 != 4:
		# The pass is on its way to you: his legs meet the ball, and your stick says where the first touch goes.
		mine = input.duplicate()
		var rush: bool = crowded(active) or wish.dot(bv.normalized()) > .6 # nobody near: he jogs to it, so he can turn with it
		var there := meeting(active,rush)
		if strike[active] >= 0 and bv.length() > 4: # winding up for a first-time shot: he lets it come, in its line
			there = Geometry2D.get_closest_point_to_segment_uncapped(p[active],ball,ball + bv)
		mine.move = ((there - p[active]) / .2).limit_length()
		mine.sprint = rush or p[active].distance_to(there) > 5
	var actions: Array[Dictionary] = []
	for i in range(10):
		stun[i] = maxf(0,stun[i]-dt)
		cd[i] = maxf(0,cd[i]-dt)
		if power[i] > 0 and power[i] <= dt and who[i].winded > 0 and owner != i:
			stun[i] = who[i].winded # Wally slid past: now he has to get up
		power[i] = maxf(0,power[i]-dt)
		tackle_cd[i] = maxf(0,tackle_cd[i]-dt)
		burst[i] = maxf(0,burst[i]-dt)
		trip[i] = maxf(0,trip[i]-dt)
		if strike[i] >= 0:
			strike[i] += dt
			if strike[i] > STRIKE_WAIT or owner >= 0:
				strike[i] = -1
		actions.append(mine if i == active else brain.decide(self,i,dt))
	for k in licks.keys():
		licks[k][1] -= dt
		if licks[k][2] == "mate" and zip_to[k] >= 0:
			licks[k][0] = p[zip_to[k]] # stuck to the teammate while Zazzo flies over
		if licks[k][1] <= 0:
			licks.erase(k)
	for k in decoys.keys():
		decoys[k][1] -= dt
		var popped := -1
		for j in range(10):
			if enemy(j,k) and j % 5 != 4 and stun[j] <= 0 and p[j].distance_to(decoys[k][0]) < POP_AT:
				popped = j
				break
		if popped >= 0:
			stun[popped] = .5 # tackled cardboard: confused for a moment
			v[popped] *= .2
			event = "pop"
			pop_at = decoys[k][0]
		if popped >= 0 or decoys[k][1] <= 0:
			decoys.erase(k)
	lie_about(dt)
	for i in range(10):
		var a := actions[i]
		if zip[i] > 0 and stun[i] <= 0:
			zip[i] = maxf(0,zip[i]-dt)
			var to := p[zip_to[i]] - p[i]
			v[i] = to.normalized() * ZIP_SPEED if to.length() > 1.5 else v[i] * .5
			if to.length() <= 1.5:
				zip[i] = 0
			p[i] += v[i]*dt
			continue
		if stun[i] > 0 or (dance > 0 and i in range(5,9)):
			v[i] = v[i].move_toward(Vector2.ZERO,26*dt)
			p[i] += v[i]*dt
			continue
		var move:Vector2 = a.get("move",Vector2.ZERO)
		if i == start_owner:
			resting_legs = move.length() < .1
		if move.length() > .1 and power[i] <= 0:
			facing[i] = move.normalized()
		if a.get("skill",false):
			activate(i)
		var speed:float = who[i].speed * pace(i) * ((SPRINT_USER if i == active else SPRINT_CPU) if a.get("sprint",false) else 1.0)
		if burst[i] > 0:
			speed *= burst_k[i]
		if trip[i] > 0:
			speed *= .4
		var slow := not dust.is_empty() and dusted(i)
		if slow and not airborne(i):
			speed *= DUST_PACE
		if i == 4 and hooks and hooks.sweep > 0 and sweeping(i):
			speed *= hooks.sweep_pace
		if spot.has("pace") and not airborne(i) and on_spot(p[i]):
			speed *= spot.pace
		if power[i] > 0 and who[i].rush > 0:
			move = facing[i]
			speed = Roster.AIR_RUSH if airborne(i) else who[i].rush
		if stoned(i):
			v[i] = v[i].move_toward(Vector2.ZERO,70*dt)
		elif power[i] > 0 and who[i].rush > 0:
			v[i] = v[i].move_toward(move * speed,dt * rules[side(i)].accel)
		else:
			var legs := move
			if owner == i and start_owner == i and Ways.real() and not (i % 5 == 4 and not sweeping(i)):
				legs = run_to_ball(i,move)
				if move.length() < .1 and legs != Vector2.ZERO:
					speed = maxf(speed,v[i].length())
			var steered := glide(v[i],legs.limit_length() * speed * (who[i].carry if owner == i else 1.0),rules[side(i)].accel,dt,who[i])
			var grip := 1.0 if airborne(i) else grip_at(p[i])
			if owner == i and hold < 1.0:
				grip = maxf(grip,CARRY_GRIP)
			v[i] = v[i].lerp(steered,grip) if grip < 1.0 else steered
		if owner == i and start_owner == i:
			held += dt
			if who[i].boils and held > BOIL:
				boil_over(i)
			elif i == active:
				aimed = pass_target(i,move)
				if runner >= 0:
					run_time += dt
					if stun[runner] <= 0 and p[runner].distance_to(run_to) < 1.5:
						send(runner)
				if runner >= 0 and (a.get("pass",false) or not a.get("cross_hold",false)):
					var play := a.duplicate()
					play.target = runner
					play.into_run = run_time > TAP
					launch(i,play,false,not a.get("pass",false))
				elif a.get("cross",false) and a.get("cross_hold",false) and aimed >= 0:
					run_time = 0
					send(aimed)
				elif (a.get("pass",false) and not switch) or a.get("cross",false):
					launch(i,a,false,a.get("cross",false))
				elif a.get("release",false) and (shooting_player == i or press):
					launch(i,a,true,false)
				elif shot_held and (shooting_player == i or press):
					shooting_player = i
					if charge >= 1:
						over += dt
					charge = minf(1,charge + dt/FILL * rhythm(side(i)))
			elif a.get("shoot",false):
				launch(i,a,true,false)
			elif a.get("pass",false) or a.get("cross",false) or (i%5 == 4 and held > (6.0 if sweeping(i) else 1.6)):
				launch(i,a,false,a.get("cross",false))
		elif owner != i and i % 5 != 4 and not slow:
			if (press if i == active else a.get("strike",false)) and can_strike(i):
				if strike[i] < 0:
					strike[i] = 0.0 if i == active else STRIKE_SWEET + .06 - dist_to_ball_time(i) # the computer is a little late
			elif i == active and (press or a.get("cross",false)):
				tackle(i,a.get("cross",false))
			elif i != active and a.get("tackle",false):
				tackle(i,false)
		p[i] += v[i]*dt
	for i in range(10):
		for j in range(i+1,10):
			var delta := p[i]-p[j]
			var dist := delta.length()
			if dist > 2.1 or airborne(i) or airborne(j):
				continue
			if enemy(i,j) and who[i].rams and power[i] > 0 and stun[j] <= 0:
				knock(i,j,.6)
			elif enemy(i,j) and who[j].rams and power[j] > 0 and stun[i] <= 0:
				knock(j,i,.6)
			if hooks and enemy(i,j):
				hooks.contact(self,i,j) # Bone-rattle
			if dist < 1.4:
				var repel := delta.normalized() * (.7-dist*.5)
				p[i] += repel
				p[j] -= repel
		p[i] = p[i].clamp(-inside(.35),inside(.35))
	if owner >= 0:
		var loose: float = spot.get("loose",0.0) if on_spot(ball) else 0.0
		if shield <= 0 and (owner % 5 != 4 or sweeping(owner)) and not airborne(owner) and not steady(owner) and not swept(owner):
			for j in range(10):
				if not enemy(j,owner) or stun[j] > 0 or trip[j] > 0 or (not dust.is_empty() and dusted(j)):
					continue
				var reach := (1.92 if j % 5 == 4 else (Ways.BALL + Ways.BODY + (.1 if j < 5 else -.1) if Ways.thing() else 1.21)) + loose
				if p[j].distance_to(ball) < reach and (p[j].distance_to(ball) < p[owner].distance_to(ball) if Ways.thing() and not trapped else p[j].distance_to(p[owner]) < 2.6):
					claim(j)
					break
		dribble(dt)
		if Ways.thing() and owner >= 0 and not trapped and not swept(owner) and height < .3:
			dv = bump(dv,owner)
	else:
		flight(dt)
		if Ways.thing() and owner < 0 and event != "goal":
			bv = bump(bv,last_touch if free_time < .25 else -1)
	if controlled == 4 and owner != 4: # the ball has left your keeper: back to an outfielder
		select_near(-1)
	if owner != controlled:
		aimed = -1
	if boss and event != "goal":
		boss.step(self,dt)

# Dribbling. The plain feel keeps the ball rigid on the boot. With grip the ball follows the
# foot like on elastic, and with touch the ball is knocked ahead every few tenths of a second
# and rolls on its own until the body catches up: stiff players push it, agile ones carry it.
const DRIBBLE_DRAG := 9.0 # m/s2, a touched ball slowing on the grass
const TOUCH_AT := .75 # m past the tether, ball this close to the body can be touched again
const LOSE_AT := 4.0 # m, a ball this far from the body is loose
const HOOK := 1.2 # m extra reach for a ball left behind when the owner turns back
var dv := Vector2.ZERO # how the owned ball moves between touches
var touch_t := 0.0
var touches := 0
var touched := -1 # who touched the ball this step, for the drawing and sound

func dribble(dt:float):
	var o := owner
	var d = who[o]
	var foot: Vector2 = p[o] + facing[o]*d.tether
	var hands := o % 5 == 4 and not sweeping(o)
	if hands or d.grip <= 0:
		ball = (p[o]+facing[o] * (.95 if hands else d.tether)).clamp(-inside(.15),inside(.15))
		height = .85 if hands else 0.0
		dv = v[o]
		return
	height = 0.0
	touch_t += dt
	if Ways.way > 0:
		knock_on(o,d,dt)
		return
	var run := v[o].length()
	var behind: bool = run > .1 and (ball - p[o]).dot(v[o] / run) < 0 # the body is running past it
	# Turning back onto it, a player reaches a little further to hook the ball round (FIFA-style).
	var near: bool = ball.distance_to(p[o]) < d.tether + TOUCH_AT + (HOOK if behind else 0.0)
	if near and (d.touch <= 0 or run < 2.5) and dv.distance_to(v[o]) < 3.0:
		ball = ball.lerp(foot,1.0 - exp(-d.grip*dt))
		dv = v[o]
	else:
		var slows: float = drag(ball) if ground_roll >= 1.0 else roll # a slick floor does not take the ball off anyone
		dv = dv.move_toward(Vector2.ZERO,DRIBBLE_DRAG*slows*dt)
		ball += dv*dt
		if near and (touch_t >= d.touch or (behind and touch_t >= d.touch * .5)) and run >= 2.5:
			touches += 1
			var wobble: float = (fposmod(sin(touches*12.9898 + o*78.233)*43758.5453,1.0)*2.0 - 1.0)*d.jitter
			dv = (v[o] / run).rotated(wobble) * run * (1.0 + d.push) # along the body's run, not the stick
			ball = ball.lerp(p[o] + v[o] / run * d.tether,.5)
			touch_t = 0
			touched = o
	ball = ball.clamp(-inside(.15),inside(.15))
	if ball.distance_to(p[o]) > LOSE_AT:
		spill(o)

## TEST (ball_ways.gd): the ball is really kicked ahead and rolls until the boot reaches it again.
const Ways = preload("res://ball_ways.gd")
var meet := 9.0 # seconds until his boot reaches the ball again
var cut := false # the last touch took the ball round a turn
var touch_len := .4
var brake := 20.0 # m/s2, how the ball slows after the last touch
var trapped := false # a boot rests on the ball
var far_boot := false
var resting_legs := false # no steering from whoever has the ball
var flank := 1.0 # which side of him the ball runs on, up and down the pitch

const CLOSE := 10.3 # m/s: with someone near, your knock at full sprint is no longer than at this speed
var wish := Vector2.ZERO # where you hold the stick, also while he runs to meet a pass

## Where he can reach a pass first. Of the places he reaches almost as soon, the one furthest the way you hold.
func meeting(i:int,rush:bool) -> Vector2:
	var at := ball
	var vel := bv
	var pace_: float = who[i].speed * pace(i) * (SPRINT_USER if rush else .8) * .85
	var best := ball
	var worth := -INF
	var first := INF
	var high := height
	var up := vz
	for k in 30:
		var t := k * .05
		if high <= 1.3 and p[i].distance_to(at) <= pace_ * t + .5:
			first = minf(first,t)
			if t > first + .25:
				break
			var good := (at - p[i]).dot(wish) - (t - first) * bv.length() * .8 # later only if you run along with the pass
			if good > worth:
				worth = good
				best = at
		if first == INF:
			best = at
		at = (at + vel*.05).clamp(-inside(.4),inside(.4))
		up -= G*hang*.05
		high = maxf(0,high + up*.05)
		if high <= 0:
			vel = vel.move_toward(Vector2.ZERO,.5*drag(at))
	return best

## Where his legs go: first to the ball, then where you steer.
func run_to_ball(o:int,move:Vector2) -> Vector2:
	if Ways.kept(who[o]) or trapped:
		return move
	var rel := ball - p[o]
	if move.length() < .1:
		return rel.normalized()
	var way_ := dv.normalized() if dv.length() > 1 else rel.normalized()
	if absf(way_.angle_to(move)) > .5:
		if Ways.thing(): # the nearer the ball, the more he already goes your way
			var to := ((ball + dv*.12) - p[o]).normalized()
			return to.lerp(move,1.0 - smoothstep(Ways.stretch(who[o]) - .3,Ways.stretch(who[o]) + .7,rel.length())).normalized() * move.length()
		return ((ball + dv*.12) - p[o]).normalized() if rel.length() > Ways.reach(who[o]) * .9 else move
	var out := move.normalized().orthogonal()
	return (move + out * clampf((rel - lane(o,move.normalized())).dot(out)*.3,-.3,.3)).limit_length()

## Where the ball should be when he meets it: ahead, and beside him when he runs up or down.
func lane(o:int,dir:Vector2) -> Vector2:
	return dir * who[o].tether + Vector2(flank * .85 * absf(dir.y),0)

## Someone could reach a long knock: the computer keeps it short then. Yours is shortened a little too.
func crowded(o:int) -> bool:
	for j in 10:
		if enemy(o,j) and stun[j] <= 0 and p[j].distance_to(p[o] + facing[o]*2.0) < 5.5:
			return true
	return false

## The ball against every body it can touch. Returns its speed afterwards.
var bumps := [] # where it hit someone this step, for the drawing and sound
func bump(speed_:Vector2,skip:int) -> Vector2:
	if owner < 0 and shooting and scorching: # a burning shot goes through
		return speed_
	for i in 10:
		if i == skip or airborne(i):
			continue
		if owner < 0 and stun[i] <= 0 and (not shooting or i % 5 == 4 or not enemy(i,last_touch)):
			continue # he takes it, or a shot from his own team goes past him
		if height > (.9 if stun[i] > 0 else 2.0):
			continue
		var off: Vector2 = ball - p[i]
		var size: float = Ways.BALL + Ways.BODY
		if off.length() >= size:
			continue
		var n := off.normalized() if off.length() > .01 else -speed_.normalized()
		ball = (p[i] + n*size).clamp(-inside(.15),inside(.15))
		var into: float = (speed_ - v[i]).dot(n)
		if into >= 0:
			continue
		var most := maxf(speed_.length(),v[i].length() + 2.0) # a body gives the ball no more than it had
		speed_ = (speed_ - n * into * (1.0 + Ways.BOUNCE)).limit_length(most)
		if into < -2:
			bumps.append([ball - n*Ways.BALL,-into])
		if owner < 0:
			shooting = false
			intended = -1
			curl = Vector2.ZERO
			last_touch = i
			free_time = 0.0
			vz = maxf(vz,minf(4.0,-into*.12))
	return speed_

func real_ball(o:int,d,dt:float):
	var run := v[o].length()
	var dir := facing[o]
	var grass: float = Ways.GRASS[Ways.way] * clampf(drag(ball),.6,1.5)
	if absf(dir.x) > .5:
		flank = signf(dir.x)
	var rel := ball - p[o]
	meet = 9.0
	if trapped: # it is under his boot, so it went where he went
		rel += v[o]*dt
		ball = p[o] + rel
	if swept(o): # the special has it: in front of him all the way
		trapped = false
		ball = p[o] + (rel + v[o]*dt).move_toward(dir * maxf(d.tether,.8),18.0*dt)
		dv = dir * minf(run,who[o].speed * SPRINT_USER) # when it is over, the ball runs on as fast as he does
		if touch_t > .13 and not airborne(o) and not stoned(o):
			touch_t = 0
			touched = o
			cut = false
		ball = ball.clamp(-inside(.15),inside(.15))
		return
	if Ways.kept(d): # the sole drags it round him, no faster than a leg can
		var goal := lane(o,dir)
		goal *= .95 / maxf(.3,who[o].tether)
		var was := rel
		rel = rel.move_toward(goal,(6.0 + run*.35)*dt)
		ball = p[o] + rel
		dv = v[o] + (rel - was)/dt
		trapped = true
		return
	if trapped:
		if run > 1.5 and touch_t > .1 and v[o].dot(dir) > 0:
			trapped = false
		else:
			ball = p[o] + rel.move_toward(dir * .8,2.5*dt)
			dv = v[o]
			return
	dv = dv.move_toward(Vector2.ZERO,grass*dt)
	ball += dv*dt
	rel = ball - p[o]
	var ahead := rel.dot(dir)
	var near: bool = rel.length() < Ways.reach(d) + .25
	var going := v[o].length() > .5 and resting_legs
	var turned: bool = dv.length() > 1 and absf(dv.angle_to(dir)) > .5
	if going: # you let go of the stick: the boot comes down on it
		if near:
			trapped = true
			touch_t = 0
			touched = o
			cut = false
		return
	var due: bool = touch_t >= touch_len if Ways.way == 6 else ahead <= d.tether
	if turned and Ways.thing(): # he puts a leg out to take it round with him
		near = rel.length() < Ways.stretch(d)
	if near and touch_t > (.07 if turned and Ways.thing() else .12) and (due or turned):
		var t := Ways.beat(run if not Ways.thing() or not crowded(o) else (minf(run,CLOSE) if o == controlled else 0.0),d.style) * ((1.5 if Ways.way == 6 else (.55 if Ways.thing() else .75)) if turned else 1.0)
		touches += 1
		far_boot = not far_boot
		var spot_ := lane(o,dir)
		if Ways.way == 6: # from one boot to the other
			spot_ += dir.orthogonal() * (.5 if far_boot else -.5)
		var ran := maxf(run,4.0)
		var to: Vector2 = (dir*ran + v[o])*.5*t + spot_ - rel
		dv = to/t + to.normalized()*grass*t*.5
		if turned: # a soft one out of a corner
			dv = dv.limit_length(ran + (3.5 if Ways.thing() else 1.5))
			if Ways.thing(): # and it leaves the boot the way you turned
				dv = dv.lerp(dir * minf(dv.length(),ran),.3)
		elif Ways.thing(): # never harder than the knock he meant
			dv = dv.limit_length(ran + grass*t*.5 + 2.0)
		touch_t = 0
		touched = o
		touch_len = t
		cut = turned
	elif run > 1:
		var gain := dv.dot(dir) - run
		meet = maxf(0,(gain + sqrt(maxf(0,gain*gain + 2*grass*(ahead - d.tether)))) / grass) if Ways.way != 6 else maxf(0,touch_len - touch_t)
	ball = ball.clamp(-inside(.15),inside(.15))
	if ball.distance_to(p[o]) > (5.5 if Ways.thing() else 7.0):
		spill(o)

func knock_on(o:int,d,dt:float):
	if Ways.real():
		real_ball(o,d,dt)
		return
	var run := v[o].length()
	meet = 9.0
	if run < 2.5: # standing: a foot goes out and rolls it in
		var gap := p[o].distance_to(ball)
		if gap < d.tether + 4.2:
			dv = dv.lerp((p[o] + facing[o] * d.tether - ball) * 9.0 + v[o],1.0 - exp(-14*dt))
		else:
			dv = dv.move_toward(Vector2.ZERO,brake*dt)
		ball += dv*dt
	else:
		var dir: Vector2 = facing[o] if absf(facing[o].angle_to(v[o])) < 2.2 else v[o] / run # where he is going, a moment before he goes there
		var rel := ball - p[o]
		if rel.length() < d.tether + 3.2: # in reach it bends a little back in front of him
			var out := dir.orthogonal()
			dv -= out * (rel.dot(out) * 16.0 + (dv - v[o]).dot(out) * 5.0) * Ways.bend() * dt
		dv = dv.move_toward(Vector2.ZERO,brake*dt)
		ball += dv*dt
		rel = ball - p[o]
		var ahead := rel.dot(dir)
		var turned: bool = absf(dir.angle_to(dv)) > .5 if dv.length() > 1 else false
		var met: bool = ahead <= d.tether and rel.length() < d.tether + TOUCH_AT + (Ways.hook(d) - .75 if ahead < 0 else 0.0)
		if touch_t > .07 and (met or (turned and rel.length() < d.tether + Ways.hook(d) - .3)):
			var t: Array = Ways.touch(d,0.0 if turned else run) # a short one out of a corner
			touches += 1
			var wobble: float = (fposmod(sin(touches*12.9898 + o*78.233)*43758.5453,1.0)*2.0 - 1.0)*Ways.jitter(d)
			# Where the boot is when he meets the ball again, and a kick that gets it there after a gap.
			var to: Vector2 = p[o] + (dir*run + v[o])*.5*t[1] + dir.rotated(wobble)*d.tether - ball
			brake = 8.0*t[0]/(t[1]*t[1])
			dv = to/t[1] + to.normalized()*brake*t[1]*.5
			brake *= clampf(drag(ball),.75,1.35) # sand stops it sooner, ice later
			touch_t = 0
			touched = o
			touch_len = t[1]
			cut = turned or ahead < -.1
		else:
			var gain := dv.dot(dir) - run
			meet = maxf(0,(gain + sqrt(maxf(0,gain*gain + 2*brake*(ahead - d.tether)))) / brake)
	ball = ball.clamp(-inside(.15),inside(.15))
	if ball.distance_to(p[o]) > (LOSE_AT if Ways.way == 3 else 5.4):
		spill(o)

## Sweeper Keeper (a trick, run/tricks.gd): your keeper has the ball at his feet, not in his hands,
## so he can dribble out and be tackled like anyone.
func sweeping(i:int) -> bool:
	return i == 4 and owner == 4 and (at_feet or (hooks != null and hooks.sweep > 0))

## What your keeper does with the ball while you steer him.
func keep(input:Dictionary, dt:float) -> Dictionary:
	if not at_feet and (held > HANDS or absf(p[4].x) > BOX.x or p[4].y < Pitch.L - BOX.y):
		at_feet = true
	if held < .25: # a button meant for the moment before he caught it
		var calm := input.duplicate()
		for key in ["pass","cross","shoot","release"]:
			calm[key] = false
		return calm
	var idle:bool = input.get("move",Vector2.ZERO).length() < .1 and runner < 0
	for key in ["pass","cross","shoot","release"]:
		idle = idle and not input.get(key,false)
	resting = resting + dt if idle else 0.0
	if resting > REST and not sweeping(4):
		return brain.decide(self,4,dt)
	return input

## The ball got away from its owner and is loose. The owner has to chase it.
static var spills := [0,0]
func spill(o:int):
	spills[side(o)] += 1
	owner = -1
	bv = dv
	vz = 0
	last_touch = o
	intended = -1
	free_time = 0
	shooting = false
	charge = 0
	shooting_player = -1
	event = "spill"

## Seconds until a loose ball reaches this player, roughly.
func dist_to_ball_time(i:int) -> float:
	return p[i].distance_to(ball) / maxf(bv.length(), 1)

func flight(dt:float):
	free_time += dt
	if shooting and curl != Vector2.ZERO:
		bv += curl*dt # Curler: bends away from where the keeper went
	if intended >= 0 and free_time < 1.45:
		var dest := p[intended]-ball
		if dest.length() < 6 and dest.dot(bv) > 0:
			bv = bv.lerp(dest.normalized()*bv.length(),minf(1,dt*(2.5 if Ways.thing() else 10.0)))
	ball += bv*dt
	if height > 0:
		ball.x += wind*dt # the wind takes balls in the air
	vz -= G*hang*dt
	height += vz*dt
	if height <= 0:
		height = 0
		vz = -vz*lerpf(.66,.38,hang) if vz < -3*hang else 0.0
		bv = bv.move_toward(Vector2.ZERO,dt*10*drag(ball))
	if absf(ball.x) >= Pitch.W:
		walls.append([ball,bv,height])
		shooting = false
		ball.x = signf(ball.x)*(Pitch.W-.01)
		bv.x *= -maxf(.72,spring)
		intended = -1
	if absf(ball.y) >= Pitch.L:
		if absf(ball.x) < 5 and height < 3.7:
			var team := 0 if ball.y < 0 else 1
			if hooks and not hooks.goal_counts(self, team):
				event = "whistle" # called off: the keeper of that goal has the ball
				claim(9 if team == 0 else 4)
				return
			score[team] += hooks.goal_value(self, team) if hooks else 1
			event = "goal"
			bv = Vector2.ZERO
			if hooks:
				hooks.after_goal(self, team)
			return
		walls.append([ball,bv,height])
		if hooks and shooting and ball.y < 0 and last_touch < 5 and (absf(ball.x) < POST if height < 3.7 else absf(ball.x) < 5 and height < 4.7):
			hooks.after_post(self)
		ball.y = signf(ball.y)*(Pitch.L-.01)
		shooting = false
		bv.y *= -maxf(.74,spring)
		intended = -1
	if bv.length() < 4 or free_time > 1.8:
		shooting = false
		intended = -1
	if not shooting:
		curl = Vector2.ZERO
		reflex_cut = 1.0
	for i in range(10):
		if stun[i] > 0 or (i == last_touch and free_time < .22):
			continue
		if last_touch % 5 == 4 and not shooting and free_time < THROW_SAFE and enemy(i,last_touch) and thrown:
			continue # nobody stands in front of a keeper and takes his throw
		if beamed and vz > 0 and enemy(i,last_touch):
			continue # on its way up in the beam
		var keeper := i%5 == 4
		var reach := KEEPER_REACH if keeper else (1.65 if intended == i else .92)
		if shooting and keeper and enemy(i,last_touch):
			reach = lerpf(KEEPER_CLOSE,KEEPER_REACH,minf(1,free_time/KEEPER_SPREAD)) + SETTLE * mini(3,saves[side(i)])
		if shooting and not keeper:
			if not enemy(i,last_touch) or scorching:
				continue
			if Ways.thing() and not stoned(i):
				continue # it hits him and bounces off, see bump
			reach = STATUE if stoned(i) else .8
		var top := 3.25 if keeper or airborne(i) else (HEAD_TOP if strike[i] >= 0 else 1.38)
		if strike[i] >= 0 and not keeper:
			reach = maxf(reach, 1.8 if height > .5 else 1.3)
		if stoned(i):
			top = HEAD_TOP
		if who[i].air > 0 and not keeper and height > .7 and not shooting: # wins high balls
			reach += .4 * who[i].air
			top += who[i].air
		if p[i].distance_to(ball) > reach or height > top:
			continue
		if strike[i] >= 0 and not keeper:
			strike_ball(i)
			return
		if shooting and keeper:
			event = "save"
			if hooks and enemy(i,last_touch) and hooks.after_save(self,i,last_touch):
				return # Rebound: back to the shooter
			var again: bool = saves[side(i)] > 0
			if enemy(i,last_touch):
				saves[side(i)] += 1
				siege[side(i)] = SIEGE
			if not again and not who[i].sticky and bv.length() > 34 and p[i].distance_to(ball) > .86:
				bv = Vector2(signf(ball.x-p[i].x)*10, forward(i).y * 12)
				vz = 3
				last_touch = i
				free_time = 0
				shooting = false
				thrown = false
				return
		claim(i)
		return
