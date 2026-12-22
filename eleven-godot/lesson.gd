extends Node2D
## A short lesson while you play: one tip at a time over the pitch, ticked off when you do it.
## What it asks for follows the play: with the ball it teaches passing, shooting, crossing and
## the special, without it tackling. The clock stands still and the other team takes it easy
## until you are through. Played once, in the first match, or from the start screen.
signal over()

const Kit = preload("res://hud.gd")
const Keys = preload("res://controls.gd")

## In this order. "ball": true needs the ball, false needs them to have it, null is any time.
## "do" with %s for the button.
const TIPS := [
	{"id": "move", "ball": null, "title": "RUN", "key": "move", "do": "Run with %s."},
	{"id": "sprint", "ball": null, "title": "SPRINT", "key": "dash", "do": "Hold %s while you run to sprint."},
	{"id": "pass", "ball": true, "title": "PASS", "key": "pass", "do": "Run towards a teammate and press %s."},
	{"id": "shoot", "ball": true, "title": "SHOOT", "key": "shoot", "do": "Hold %s and let go when the bar is in the gold."},
	{"id": "run", "ball": true, "title": "SEND A RUNNER", "key": "cross", "do": "Hold %s: a teammate runs into space. Let go to play him in."},
	{"id": "tackle", "ball": false, "title": "TACKLE", "key": "shoot", "do": "Get right up to the one with the ball and press %s."},
	{"id": "skill", "ball": null, "title": "SPECIAL", "key": "skill", "do": "Everyone has a trick of their own. Press %s."},
]
const EASY := .72 # how fast the other team runs meanwhile
const GLOW := 1.1 # s the tick shows before the next tip

var on := false
var pad := false
var look := 0
var done := {}
var tip := -1
var glow := 0.0 # seconds left of the tick
var way := 0.0 # metres run
var dashed := 0.0 # seconds sprinted
var side := 0 # who has the ball, 0 you, 1 them, kept while it is loose
var steady := 0.0
var sent := false
var clock := 0.0
var pace := 1.0 # what their pace was

func start(m):
	on = true
	visible = true
	done = {}
	tip = 0
	glow = 0
	way = 0
	dashed = 0
	side = 0
	steady = 0
	sent = false
	pace = m.rules[1].get("pace", 1.0)
	m.rules[1] = m.rules[1].duplicate()
	m.rules[1].pace = pace * EASY

func stop(m):
	if not on:
		return
	on = false
	visible = false
	m.rules[1] = m.rules[1].duplicate()
	m.rules[1].pace = pace
	over.emit()

## After every step of play. had: who had the ball before it, dash: they hold sprint.
func watch(m, had: int, dash: bool, dt: float):
	if not on:
		return
	clock += dt
	var now := 0 if m.owner >= 0 and m.owner < 5 else (1 if m.owner >= 5 else side)
	steady = steady + dt if now == side else 0.0
	side = now
	var speed: float = m.v[m.controlled].length()
	way += speed * dt
	if dash and speed > 6:
		dashed += dt
	if m.runner >= 0:
		sent = true
	var mine := had >= 0 and had < 4
	if way > 7:
		tick("move")
	if dashed > .7 and done.has("move"):
		tick("sprint")
	if m.event == "pass" and mine and m.vz <= 1:
		tick("pass")
	if m.event == "shoot" and m.last_touch < 5:
		tick("shoot")
	if sent and mine and m.owner < 0:
		tick("run")
		sent = false
	if m.event == "skill" and m.skill_by >= 0 and m.skill_by < 5 and m.skill_by == m.controlled:
		tick("skill")
	if had >= 5 and m.owner >= 0 and m.owner < 4 and m.event == "hit":
		tick("tackle")
	if glow > 0:
		glow -= dt
		if glow <= 0:
			if done.size() == TIPS.size():
				stop(m)
				return
			tip = next()
	elif steady > .5 and not fits(TIPS[tip]):
		tip = next()
	queue_redraw()

func tick(id: String):
	if done.has(id):
		return
	done[id] = true
	if TIPS[tip].id == id:
		glow = GLOW

func fits(t: Dictionary) -> bool:
	return not done.has(t.id) and (t.ball == null or t.ball == (side == 0))

## The first tip left that fits the play, else the first one left.
func next() -> int:
	for k in TIPS.size():
		if fits(TIPS[k]):
			return k
	for k in TIPS.size():
		if not done.has(TIPS[k].id):
			return k
	return TIPS.size() - 1

func _draw():
	if not on:
		return
	var s := Kit.style(look)
	var t: Dictionary = TIPS[tip]
	var good := glow > 0
	var line: String = t.do % ("the left stick" if t.key == "move" and pad else Keys.label(t.key, pad))
	if not good and t.ball != null and not fits(t):
		line = "First win the ball back." if t.ball else "Wait until they have the ball."
	var w := maxf(430, Kit.measure(line, 18) + 60)
	var r := Rect2(640 - w / 2, 544, w, 84)
	Kit.plate(self, r, s.panel, look, 4, Color("7fe08a") if good else Kit.GOLD)
	Kit.cut(self, "GOOD!" if good else t.title, Vector2(640, r.position.y + 24), 24, Color("7fe08a") if good else Kit.GOLD, 0, look, Kit.tint(look, "ink"), sin(minf(1, (GLOW - glow) * 5) * PI) * .3 if good else 0.0)
	Kit.text(self, line, Vector2(640, r.position.y + 53), 18, Kit.PAPER, 0, .05)
	for k in TIPS.size():
		var at := Vector2(640 + (k - (TIPS.size() - 1) / 2.0) * 18, r.end.y - 10)
		draw_circle(at, 5, Color("7fe08a") if done.has(TIPS[k].id) else (Kit.GOLD if k == tip else s.deep))
	Kit.text(self, "Skip: %s, then %s" % ["Menu" if pad else "Esc", Keys.label("shoot", pad)], Vector2(r.end.x - 16, r.end.y - 11), 11, s.glow, 1, 0)
