extends RefCounted
const Pitch = preload("res://pitch.gd")

# Metres on the X/Z plane. Ball elevation is measured from the turf.
const COOLDOWN = [5.0,7.0,6.0,5.0,0.0,5.0,6.0,5.0,7.0,0.0]
const SPEED = [9.0,7.6,8.4,8.6,8.5,8.8,8.2,8.6,8.5,8.5]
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

func reset(team:int):
	p.clear()
	v.clear()
	facing.clear()
	power.clear()
	stun.clear()
	cd.clear()
	tackle_cd.clear()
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
	var spot := p[starter]
	p[starter] = p[0]
	p[0] = spot
	controlled = starter
	claim(starter if team == 0 else 5)
	ball = Vector2.ZERO
	charge = 0
	shot_held = false
	shooting_player = -1
	auto_switch = 0
	event = ""

func forward(i:int) -> Vector2:
	return Vector2.UP if i < 5 else Vector2.DOWN

func inside(margin:float) -> Vector2:
	return Vector2(Pitch.W-margin,Pitch.L-margin)

func enemy(i:int, j:int) -> bool:
	return (i < 5) != (j < 5)

func claim(i:int):
	if i != owner:
		charge = 0
		shooting_player = -1
	owner = i
	last_touch = i
	intended = -1
	shooting = false
	bv = Vector2.ZERO
	vz = 0
	height = 0
	free_time = 0
	held = 0
	shield = 0.23
	if i < 4:
		controlled = i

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
	var best := -INF
	var result := -1
	var dir := aim.normalized() if aim.length() > .25 else forward(i)
	for j in range(10):
		if j == i or enemy(i,j) or j % 5 == 4:
			continue
		var diff := p[j]-p[i]
		var value := dir.dot(diff.normalized()) * 2.5 - absf(diff.length()-12) * .035 - stun[j] * 2
		if value > best:
			best = value
			result = j
	return result

func launch(i:int, a:Dictionary, shot:bool, loft:bool):
	var aim: Vector2 = a.get("move",Vector2.ZERO)
	shooting = shot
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
		var target := Vector2(a.get("placement", x),forward(i).y * Pitch.L)
		bv = ball.direction_to(target) * (28 + strength * 15)
		vz = 3.5 + strength * 6
	else:
		event = "pass"
		var j:int = a.get("target",-1)
		if j < 0 or j >= 10 or j == i or enemy(i,j):
			j = pass_target(i,aim)
		intended = j
		var speed := clampf(20 + ball.distance_to(p[j]) * .54,23,33)
		var dest := (p[j] + v[j] * minf(.48,ball.distance_to(p[j])/speed) * .64).clamp(-inside(1),inside(1))
		if loft:
			var flight := clampf(ball.distance_to(dest) / 21,.86,1.33)
			bv = (dest-ball)/flight
			vz = flight * G * .5
		else:
			bv = ball.direction_to(dest) * speed
		if j < 4:
			controlled = j
			auto_switch = .55
	facing[i] = bv.normalized()
	v[i] *= .75
	charge = 0
	shooting_player = -1

func airborne(i:int) -> bool:
	return ((i == 3 or i == 7) and power[i] > 0) or (i == 0 and power[i] > .13)

func knock(i:int, j:int, duration:float):
	if j % 5 == 4 or airborne(j) or (j == 1 and power[j] > 0):
		return
	stun[j] = duration
	power[j] = 0
	v[j] = p[i].direction_to(p[j]) * 9
	if j == owner:
		claim(i)
	event = "hit"

func tackle(i:int, slide:bool):
	if tackle_cd[i] > 0:
		return
	tackle_cd[i] = 1.12 if slide else .75
	var dir := p[i].direction_to(ball)
	v[i] = dir * (16 if slide else 11)
	if owner < 0 or not enemy(i,owner) or shield > 0:
		return
	var reach := 3.4 if slide else 2.48
	if p[i].distance_to(p[owner]) < reach and (slide or dir.dot(facing[i]) > -.35):
		knock(i,owner,.54 if slide else .32)

func activate(i:int):
	if cd[i] > 0 or i % 5 == 4:
		return
	cd[i] = COOLDOWN[i]
	power[i] = .42
	event = "skill"
	if i == 1:
		power[i] = .70
	elif i == 3 or i == 7:
		power[i] = .68
	elif i == 2 or i == 6:
		var reach := 4.7 if i == 2 else 3.8
		if owner >= 0 and enemy(i,owner) and p[i].distance_to(p[owner]) < reach:
			knock(i,owner,.57)
		elif owner < 0 and p[i].distance_to(ball) < reach and height < 2.1:
			claim(i)
	elif i == 8:
		for j in range(4):
			if p[i].distance_to(p[j]) < 2.6:
				knock(i,j,.5)

func step(dt:float, input:Dictionary):
	event = ""
	shield = maxf(0,shield-dt)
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
	var active := controlled
	var actions: Array[Dictionary] = []
	for i in range(10):
		stun[i] = maxf(0,stun[i]-dt)
		cd[i] = maxf(0,cd[i]-dt)
		power[i] = maxf(0,power[i]-dt)
		tackle_cd[i] = maxf(0,tackle_cd[i]-dt)
		actions.append(input if i == active else brain.decide(self,i,dt))
	for i in range(10):
		var a := actions[i]
		if stun[i] > 0:
			v[i] = v[i].move_toward(Vector2.ZERO,26*dt)
			p[i] += v[i]*dt
			continue
		var move:Vector2 = a.get("move",Vector2.ZERO)
		if move.length() > .1 and power[i] <= 0:
			facing[i] = move.normalized()
		if a.get("skill",false):
			activate(i)
		var speed:float = SPEED[i] * ((SPRINT_USER if i == active else SPRINT_CPU) if a.get("sprint",false) else 1.0)
		if power[i] > 0 and i != 2:
			move = facing[i]
			speed = 17 if i == 1 else (14 if airborne(i) else 19)
		v[i] = v[i].move_toward(move.limit_length() * speed,dt * 63)
		if owner == i and start_owner == i:
			held += dt
			if i == active:
				if (a.get("pass",false) and not switch) or a.get("cross",false):
					launch(i,a,false,a.get("cross",false))
				elif a.get("release",false) and (shooting_player == i or press):
					launch(i,a,true,false)
				elif shot_held and (shooting_player == i or press):
					shooting_player = i
					charge = minf(1,charge + dt/.72)
			elif a.get("shoot",false):
				launch(i,a,true,false)
			elif a.get("pass",false) or a.get("cross",false) or (i%5 == 4 and held > 1.6):
				launch(i,a,false,a.get("cross",false))
		elif owner != i and i % 5 != 4:
			if i == active and (press or a.get("cross",false)):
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
			if enemy(i,j) and i == 1 and power[i] > 0 and stun[j] <= 0:
				knock(i,j,.6)
			if dist < 1.4:
				var repel := delta.normalized() * (.7-dist*.5)
				p[i] += repel
				p[j] -= repel
		p[i] = p[i].clamp(-inside(.35),inside(.35))
	if owner >= 0:
		if shield <= 0 and owner % 5 != 4 and not airborne(owner) and not (owner == 1 and power[1] > 0):
			for j in range(10):
				if not enemy(j,owner) or stun[j] > 0:
					continue
				var reach := 1.92 if j % 5 == 4 else 1.21
				if p[j].distance_to(ball) < reach and p[j].distance_to(p[owner]) < 2.6:
					claim(j)
					break
		ball = (p[owner]+facing[owner] * .95).clamp(-inside(.15),inside(.15))
		height = .85 if owner % 5 == 4 else 0.0
	else:
		flight(dt)

func flight(dt:float):
	free_time += dt
	if intended >= 0 and free_time < 1.45:
		var dest := p[intended]-ball
		if dest.length() < 6 and dest.dot(bv) > 0:
			bv = bv.lerp(dest.normalized()*bv.length(),minf(1,dt*10))
	ball += bv*dt
	vz -= G*dt
	height += vz*dt
	if height <= 0:
		height = 0
		vz = -vz*.38 if vz < -3 else 0.0
		bv = bv.move_toward(Vector2.ZERO,dt*10)
	if absf(ball.x) >= Pitch.W:
		shooting = false
		ball.x = signf(ball.x)*(Pitch.W-.01)
		bv.x *= -.72
		intended = -1
	if absf(ball.y) >= Pitch.L:
		if absf(ball.x) < 5 and height < 3.7:
			score[0 if ball.y < 0 else 1] += 1
			event = "goal"
			bv = Vector2.ZERO
			return
		ball.y = signf(ball.y)*(Pitch.L-.01)
		shooting = false
		bv.y *= -.74
		intended = -1
	if bv.length() < 4 or free_time > 1.8:
		shooting = false
		intended = -1
	for i in range(10):
		if stun[i] > 0 or (i == last_touch and free_time < .22):
			continue
		var keeper := i%5 == 4
		var reach := 1.50 if keeper else (1.65 if intended == i else .92)
		if shooting and not keeper:
			if not enemy(i,last_touch):
				continue
			reach = .8
		if p[i].distance_to(ball) > reach or height > (3.25 if keeper or airborne(i) else 1.38):
			continue
		if shooting and keeper:
			event = "save"
			if bv.length() > 34 and p[i].distance_to(ball) > .86:
				bv = Vector2(signf(ball.x-p[i].x)*10, forward(i).y * 12)
				vz = 3
				last_touch = i
				free_time = 0
				shooting = false
				return
		claim(i)
		return
