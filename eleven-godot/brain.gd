extends RefCounted
const Pitch = preload("res://pitch.gd")

# Keep all steering in pitch space. Multiplying y by forward gives progress
# towards the opposition goal for either team.
const RUN := 9.6
const HUNT := 9.0 # m, how near the second hunter must be at a full "cpu_press" of 2
const LEAN := 1.3 # m a keeper leans to the corner you always pick, at a full "cpu_watch" of 2
var rhythm := 0.0

func decide(m, i: int, dt: float) -> Dictionary:
	var team := 0 if i < 5 else 5
	var forward := -1.0 if team == 0 else 1.0
	var pos: Vector2 = m.p[i]
	var ball: Vector2 = m.seen_ball(i) # Agent Bill's decoy can fool it
	if i == 9:
		rhythm += dt
	if m.owner == i:
		return _on_ball(m, i, team, forward)
	if i == m.runner:
		return _steer(pos, m.run_to, true, .3) # you hold Cross: he runs into space
	if i == team + 4:
		return _keeper(m, i, forward)
	var loose: bool = m.owner < 0
	var possession: int = m.owner if not loose else m.intended
	var attacking := possession >= team and possession < team + 5
	var chaser := _first_responder(m, team) if not attacking else -1
	# A pass or cross in front of goal: finish it first time.
	if loose and i == m.intended and absf(forward * Pitch.L - pos.y) < 17 and m.can_strike(i) and m.dist_to_ball_time(i) < .2:
		var finish := _steer(pos, _meet_ball(m, pos), true, 0.38)
		finish.strike = true
		return finish
	if loose and (i == m.intended or i == chaser):
		return _steer(pos, _meet_ball(m, pos), true, 0.38)
	if m.owner == 9 - team and not m.sweeping(m.owner):
		chaser = -1 # their keeper has it in his hands: nobody can take it, so get back and mark
	if not attacking and (i == chaser or (chaser >= 0 and i == _second(m, team, chaser))):
		# Commit to a challenge only after the ball is under control.
		var gap := pos.distance_to(ball)
		var toward: Vector2 = ball - pos
		var target: Vector2 = ball + (m.v[m.owner] * minf(gap / 23.0, 0.32) if ball == m.ball else Vector2.ZERO)
		var press := _steer(pos, target, gap > 3.2, 0.48)
		if m.held > (0.53 if team == 5 else 0.3) * _knob(m, team, "cpu_wait") and m.height < 1.4 and gap < 2.25 and m.tackle_cd[i] <= 0.0:
			press.tackle = true
			press.move = toward.normalized()
		elif m.who[i].cpu_when_pressing and gap < _pounce(m.who[i]) and m.cd[i] <= 0.0 and m.held > 0.5:
			press.skill = true
		return press
	var dest: Vector2
	if attacking:
		dest = _support(i, team, forward, ball)
	else:
		dest = _cover(m, i, team, forward, ball)
	# Fan out if a teammate enters our lane. Keep the passing triangle open.
	for j in range(team, team + 4):
		if j == i:
			continue
		var apart: Vector2 = pos - m.p[j]
		dest += apart.normalized() * maxf(0.0, 4.5 - apart.length()) * 1.4
	dest.x = clampf(dest.x, 2.0 - Pitch.W, Pitch.W - 2.0)
	dest.y = clampf(dest.y, 3.0 - Pitch.L, Pitch.L - 3.0)
	return _steer(pos, dest, pos.distance_to(dest) > 7.0, 2.0)

func _steer(pos: Vector2, dest: Vector2, sprint: bool, ease: float) -> Dictionary:
	return {"move": ((dest - pos) / ease).limit_length(), "sprint": sprint}

func _meet_ball(m, pos: Vector2) -> Vector2:
	var ball: Vector2 = m.ball
	var vel: Vector2 = m.bv
	if m.owner >= 0 or vel.length_squared() < 0.5:
		return ball
	# Find a point we can reach before a pass flies by.
	var point := ball
	for step in range(1, 10):
		var t := step * 0.09
		point = ball + vel * t * (1.0 - 0.14 * t)
		point.x = clampf(point.x, 0.3 - Pitch.W, Pitch.W - 0.3)
		point.y = clampf(point.y, 0.4 - Pitch.L, Pitch.L - 0.4)
		if pos.distance_to(point) < t * RUN + 0.7:
			break
	return point

func _first_responder(m, team: int) -> int:
	var best := INF
	var who := team
	for j in range(team, team + 4):
		var pos: Vector2 = m.p[j]
		var cost := pos.distance_to(_meet_ball(m, pos)) + float(m.stun[j]) * RUN
		# Don't call off the human's support if they are trailing a runner.
		if j == m.controlled:
			cost += 30.0 if m.owner < 0 and m.free_time > 0.8 else 1.3
		if cost < best:
			best = cost
			who = j
	return who

## The plan "Hunters" (run/opponents.gd): one more player goes for the ball when he is near it.
## -1 for a team without it.
func _second(m, team: int, first: int) -> int:
	var near := HUNT * (_knob(m, team, "cpu_press") - 1.0)
	var who := -1
	if near <= 0.0 or m.owner < 0:
		return who
	for j in range(team, team + 4):
		var gap: float = m.p[j].distance_to(m.ball)
		if j != first and m.stun[j] <= 0 and gap < near:
			near = gap
			who = j
	return who

func _support(i: int, team: int, f: float, ball: Vector2) -> Vector2:
	var depth := ball.y * f
	var wave := sin(rhythm * 1.8 + i) * 1.5
	match i - team:
		0:
			# Striker runs away from the ball-side defender for a cutback.
			var side := -1.0 if ball.x > 0.0 else 1.0
			return Vector2(side * 3.2 * Pitch.KX + wave, f * clampf(depth + 13.0 * Pitch.KY, 1.0, Pitch.L - 5.2))
		1:
			return Vector2(ball.x * 0.37, f * clampf(depth - 10.0 * Pitch.KY, -18.0 * Pitch.KY, 7.0 * Pitch.KY))
		_:
			var wing := -1.0 if i - team == 2 else 1.0
			var far := ball.x * wing < -4.0
			var wide := Pitch.KX * (lerpf(12.3, 6.2, smoothstep(4.0, 21.0, depth / Pitch.KY)) if far else 12.5)
			var ahead := Pitch.KY * (9.0 if far else 5.8)
			return Vector2(wing * wide + wave, f * clampf(depth + ahead + wave, -12.5 * Pitch.KY, 20.0 * Pitch.KY))

func _cover(m, i: int, team: int, f: float, ball: Vector2) -> Vector2:
	var depth := ball.y * f
	var role := i - team
	var opponent := 5 - team
	if role == 1:
		# Screen the centre between their striker and our keeper.
		var striker: Vector2 = m.p[opponent]
		return Vector2(clampf(ball.x * 0.27 + striker.x * 0.47, -5.0 * Pitch.KX, 5.0 * Pitch.KX),
			f * clampf(minf(depth - 6.0, striker.y * f - 1.4), 5.3 - Pitch.L, -3.5 * Pitch.KY))
	if role == 0:
		return Vector2(ball.x * 0.52, f * clampf(depth + 2.0, -9.5 * Pitch.KY, 9.0 * Pitch.KY))
	var wing := -1.0 if role == 2 else 1.0
	var mark: Vector2 = m.p[opponent + role]
	var lane := lerpf(wing * 7.0 * Pitch.KX, mark.x, 0.50) + ball.x * 0.19
	var drop := clampf(minf(depth - 1.8, mark.y * f - 0.4), -20.0 * Pitch.KY, 5.0 * Pitch.KY)
	# The plan "Closed Doors": stand in the way of the pass to him, not just near him.
	var shut := clampf(_knob(m, team, "cpu_mark") - 1.0, 0.0, 1.0)
	var plain := Vector2(lane, drop * f)
	if shut <= 0.0 or depth < -12.0 * Pitch.KY: # near his own goal he guards that first
		return plain
	return plain.lerp(mark.lerp(ball, .2), shut * .6)

## How close the ball has to be before a presser uses the special to win it.
func _pounce(who) -> float:
	match who.special:
		&"blast": return who.reach * .85
		&"charge": return 6.0
		&"dust": return 4.0
		&"crate": return 7.0
		&"warp": return 6.0
		&"stone": return 2.3
	return maxf(3.7, who.reach * .8)

func _keeper(m, i: int, f: float) -> Dictionary:
	var pos: Vector2 = m.p[i]
	var ball: Vector2 = m.ball
	var vel: Vector2 = m.bv
	var target := Vector2(clampf(ball.x * 0.45, -3.75, 3.75), (2.2 - Pitch.L) * f)
	if i == 9 and m.owner >= 0 and m.owner < 5: # he has watched where you shoot
		target.x = clampf(target.x + m.habit * LEAN * (_knob(m, i, "cpu_watch") - 1.0), -3.75, 3.75)
	if m.owner < 0 and vel.y * f < -5.0:
		var t := (target.y - ball.y) / vel.y
		var read: float = m.who[i].keeper_reflex * _knob(m, i, "cpu_reflex") * (m.reflex_cut if i >= 5 else 1.0) # Curler
		if t > 0 and t < read:
			target.x = clampf(ball.x + vel.x * t, -4.75, 4.75)
	elif m.owner < 0 and absf(ball.x) < 5.8 and ball.y * f < 5.2 - Pitch.L:
		target = ball
	return _steer(pos, target, pos.distance_to(target) > 6.0, 0.7) # caught far out: run home

func _lane(m, start: Vector2, end: Vector2, opp: int) -> float:
	var margin := 8.0
	for j in range(opp, opp + 4):
		if m.stun[j] > 0.15:
			continue
		var p: Vector2 = m.p[j] + m.v[j] * 0.12
		margin = minf(margin, p.distance_to(Geometry2D.get_closest_point_to_segment(p, start, end)))
	return margin

func _on_ball(m, i: int, team: int, f: float) -> Dictionary:
	var pos: Vector2 = m.p[i]
	var opp := 5 - team
	var keeper := i == team + 4
	var net := Vector2(0, Pitch.L * f)
	var distance := pos.distance_to(net)
	var pressure := 100.0
	var nearest := opp
	for j in range(opp, opp + 4):
		var gap := pos.distance_to(m.p[j])
		if gap < pressure and m.stun[j] <= 0.0:
			nearest = j
			pressure = gap
	var run := (Vector2(0, (Pitch.L - 6.0) * f) - pos).normalized()
	if pressure < 6.2:
		var delta: Vector2 = m.p[nearest] - pos
		if delta.y * f > -0.5:
			var side := 1.0 if delta.x < 0 else -1.0
			run.x += side * (6.2 - pressure) * 0.25
	# A heavy touch got away: run onto the ball before going anywhere else.
	var loose_by: float = m.ball.distance_to(pos) - m.who[i].tether
	if not keeper and loose_by > .6:
		run = run * .35 + (m.ball + m.dv * .15 - pos).normalized()
	if keeper and m.sweeping(i) and m.hooks and m.hooks.sweep > 0:
		# Sweeper Keeper (a trick): carry the ball up the pitch, away from whoever comes, until
		# he is as far out as he may go or someone is close. Then he passes like a keeper.
		var out := absf(pos.y + f * Pitch.L)
		if out < m.hooks.sweep and pressure > 3.2 and m.held < 5.0:
			var up := Vector2(-pos.x * .04, f) + (run - Vector2(0, f)) * .6
			return {"move": up.normalized(), "sprint": true}
	if keeper:
		# Stand still with the ball, unless pushed out wide: then walk it back in front of goal,
		# or a forward leaning on him in the corner can keep him there for ever.
		var home := Vector2(0, (2.2 - Pitch.L) * f)
		run = home - pos if pos.distance_to(home) > 6.0 else Vector2.ZERO
	var action := {"move": run.normalized(), "sprint": not keeper and pressure > 2.4}
	var think := _knob(m, team, "cpu_think")
	if m.held < ((1.6 if m.who[i].sticky else 0.55) if keeper else 0.32) * think:
		return action
	# Cinder keeps the ball while it heats up, unless someone is about to take it.
	var warm: float = m.heat(i)
	if m.who[i].boils and warm < .65 and pressure > 2.8 and distance > 9:
		return action
	var corner := -1.0 if m.p[opp+4].x > 0.0 else 1.0
	var place := corner * (3.15 + sin(rhythm * 5.1 + i) * 2.15) * _knob(m, team, "cpu_aim")
	if not keeper and (distance < 7.5 or (distance < (14 + 5 * warm) * _knob(m, team, "cpu_range") and absf(pos.x) < 8 and
			(warm >= m.SCORCH or _lane(m, pos, Vector2(place,net.y), opp) > 1.25) and m.held > 0.4 * think)):
		action.shoot = true
		action.placement = place
		return action
	if m.who[i].boils and warm >= .65:
		return action # too proud to pass now: get closer and shoot, or boil over
	var best := -INF
	var target := -1
	var lob := false
	for j in range(team, team + 4):
		if i == j or m.stun[j] > 0:
			continue
		var receive: Vector2 = m.p[j] + m.v[j] * 0.22
		var span := pos.distance_to(receive)
		if not keeper and (span < 4.0 or span > 25.0):
			continue
		var open := _lane(m, pos, receive, opp)
		var gain := distance - receive.distance_to(net)
		var rating := gain + minf(open, 4.0) * 1.4 - span * 0.25
		if open < 1.45:
			rating -= 5.0
		if keeper:
			# To whoever has the most room around him, and away from the goal after a siege.
			var room := 9.0
			for o in range(opp, opp + 4):
				room = minf(room, receive.distance_to(m.p[o] + m.v[o] * .5))
			var far_out: float = 21.0 if m.saves[0 if team == 0 else 1] > 0 else 15.0
			rating = minf(4.0,open) * 1.2 + room * 1.6 - absf(far_out - span) * 0.45
		if rating > best:
			best = rating
			target = j
			var gladly := _knob(m, team, "cpu_lob")
			lob = span > 14.0 / gladly and (open < 1.75 * gladly or absf(pos.x) > 10.0 / gladly)
			if keeper and open < 2.6:
				lob = true # over whoever stands in the way
	var threshold := 7.7 if pressure > 4 else 2.5
	if target != -1 and (keeper or (m.held > 0.36 * think and best > threshold) or m.held > 2.45 * think):
		action.target = target
		action["pass"] = not lob
		action.cross = lob
	elif m.decoys.has(i) and pressure < 1.8 and m.decoys[i][0].distance_to(m.p[i]) > 5.0:
		action.skill = true # Agent Bill: cornered, so swap to the copy
	elif pressure < 2.5 and _cpu_skill(m.who[i].cpu_with_ball) and m.cd[i] <= 0.0 and not keeper:
		action.skill = true
	return action

## A difficulty knob from the team's rules, 1.0 when the team has none. See run/difficulty.gd.
func _knob(m, i: int, key: String) -> float:
	return m.rules[0 if i < 5 else 1].get(key, 1.0)

func _cpu_skill(when: StringName) -> bool:
	return when == &"always" or (when == &"sometimes" and cos(rhythm * 1.8) > 0)
