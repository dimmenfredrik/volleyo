extends Node2D
## After every match of a run: pick one of three upgrade cards, then who gets it.
## The cards come from run/upgrades.gd. You always choose the receiver, never the dice.
## Between the two halves of the season the same screen is the winter transfer window:
## sign a new player, take a star card, or send the squad to a training camp.
## The rooms of the season map use it too (see map_screen.gd): the village, the treasure chest,
## the relic for a won tough match, the physio and the mystery tent.
signal done()

const Kit = preload("res://hud.gd")
const Looks = preload("res://looks/looks.gd")
const Roster = preload("res://characters/roster.gd")
const Stats = preload("res://run/stats.gd")
const Upgrades = preload("res://run/upgrades.gd")
const Philosophies = preload("res://run/philosophies.gd")
const Opponents = preload("res://run/opponents.gd")
const Run = preload("res://run/run.gd")
const Tint = preload("res://run/tint.gd")
const Weather = preload("res://run/weather.gd")
const Relics = preload("res://run/relics.gd")
const Keys = preload("res://controls.gd")
const PAPER = Kit.PAPER
const GOLD = Kit.GOLD
const SHADE := {&"common": Color("9aa6b8"), &"uncommon": Color("5fd08a"), &"rare": Color("4da3ff"), &"epic": Color("c27bff"), &"legendary": Color("ffb43a")}
const GO := Rect2(1010, 668, 250, 44)

var look := Looks.CHOSEN
var pad := false
var run
var cards: Array = []
var step := 0 # 0 the card, 1 who gets it, window only: 2 who to sign, 3 who leaves, 4 the village tent's news, 5 the map tent's news
var window := false
var village := false # the village between matches: same screen, three stalls
var relic := false # after the derby: pick one of three relics
var room := "" # a room on the map: "chest", "reward", "physio" or "tent"; "" otherwise
var sign := 0
var pick := 0
var who := 0
var since := 0.0
var fresh := 0.0
var layer := Node2D.new()

func _ready():
	add_child(layer)
	layer.draw.connect(paint)
	visible = false

func open(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.offer()
	window = false
	village = false
	relic = false
	room = ""
	start()

## The winter transfer window: three offers of different kinds.
func open_window(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.window_offer()
	window = true
	village = false
	relic = false
	room = ""
	start()

## The village: three open stalls, take one thing.
func open_village(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.village_offer()
	window = true
	village = true
	relic = false
	room = ""
	start()

## After the derby: three relics, keep one. See run/relics.gd.
func open_relics(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.relic_offer()
	window = true
	village = false
	relic = true
	room = ""
	start()

## A treasure chest on the map: three relics, keep one.
func open_chest(new_run, to_look: int):
	open_relics(new_run, to_look)
	cards = run.chest_offer()
	room = "chest"

## After a won tough match: its rare relic (see Run.rare_reward).
func open_reward(new_run, to_look: int):
	open_relics(new_run, to_look)
	room = "reward"
	var id: StringName = run.rare_reward()
	cards = [{"kind": "relic", "relic": id, "source": "elite"}]
	if id == &"": # every relic is yours already
		run.gain_relic(&"")
		finish.call_deferred()

## The physio on the map: a life back, an injury treated, or a massage.
func open_physio(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.physio_offer()
	window = true
	village = false
	relic = false
	room = "physio"
	start()

## A mystery tent on the map: what happened, on one card. It has happened already.
func open_tent(new_run, to_look: int, ev: Dictionary):
	run = new_run
	look = to_look
	run.tent(ev)
	cards = [ev]
	window = true
	village = false
	relic = false
	room = "tent"
	start()
	step = 5

func start():
	step = 0
	pick = 0
	since = 0
	fresh = 0
	visible = true
	layer.queue_redraw()

func close():
	visible = false

func card() -> Dictionary:
	return cards[pick]

func can_take(i: int) -> bool:
	if step == 3:
		return i > 0 and i < run.squad.size() - 1 # the captain and the keeper stay
	return Stats.eligible(card().stat, Roster.find(run.squad[i]))

func kind() -> String:
	return card().get("kind", "card")

func finish():
	visible = false
	done.emit()

func first_taker() -> int:
	for i in run.squad.size():
		if can_take(i):
			return i
	return 0

func handle(action: String) -> bool:
	if not visible:
		return false
	match action:
		"left", "right":
			var d := 1 if action == "right" else -1
			if step == 0:
				pick = wrapi(pick + d, 0, cards.size())
			elif step == 2:
				sign = wrapi(sign + d, 0, card().players.size())
			else:
				for k in run.squad.size():
					who = wrapi(who + d, 0, run.squad.size())
					if can_take(who):
						break
			fresh = 0
		"ok":
			confirm()
			fresh = 0
		"back":
			match step:
				1, 2: step = 0
				3: step = 2
				_: return false
			fresh = 0
		_:
			return false
	layer.queue_redraw()
	return true

func confirm():
	match step:
		0:
			match kind():
				"relic":
					if card().get("source", "") == "":
						run.take_relic(card().relic)
					else:
						run.gain_relic(card().relic)
					finish()
				"heal", "treat":
					run.treat(card())
					finish()
				"camp":
					if room == "physio":
						run.treat(card())
					elif village:
						run.visit(card())
					else:
						run.camp(card())
					finish()
				"transfer":
					step = 2
					sign = 0
				_:
					step = 1
					who = first_taker()
		1:
			if not can_take(who):
				return # the cursor can rest on someone who may not have this card: never give it
			if village:
				run.visit(card(), run.squad[who])
				if kind() == "mystery":
					step = 4 # show what was in the tent
					return
			elif window:
				run.star(card(), run.squad[who])
			else:
				run.take(card(), run.squad[who])
			finish()
		2:
			step = 3
			who = 1
		4, 5:
			finish()
		3:
			if not can_take(who):
				return # the captain and the keeper never leave
			if village:
				run.visit(card(), &"", who, card().players[sign])
			else:
				run.transfer(card().players[sign], who)
			finish()

func click(pt: Vector2) -> bool:
	if GO.has_point(pt):
		return handle("ok")
	var rects := card_rects() if step == 0 else (sign_rects() if step == 2 else face_rects())
	for i in rects.size():
		if rects[i].has_point(pt):
			if step == 0:
				if i == pick:
					return handle("ok")
				pick = i
			elif step == 2:
				if i == sign:
					return handle("ok")
				sign = i
			elif can_take(i):
				if i == who:
					return handle("ok")
				who = i
			fresh = 0
			layer.queue_redraw()
			return true
	return false

func _process(dt):
	if visible:
		since += dt
		fresh += dt
		layer.queue_redraw()

func ink() -> Color:
	return Kit.tint(look, "ink")

func card_rects() -> Array:
	var out := []
	for i in cards.size():
		var left := 640.0 - (cards.size() * 336 - 40) / 2.0 if cards.size() < 3 else 160.0
		out.append(Rect2(left + i * 336, 222 if village else 190, 296, 330))
	return out

func face_rects() -> Array:
	var out := []
	for i in run.squad.size():
		out.append(Rect2(120 + i * 214, 300, 186, 230))
	return out

func sign_rects() -> Array:
	var out := []
	for i in card().players.size():
		out.append(Rect2(200 + i * 300, 190, 260, 330))
	return out

func head(id: StringName) -> Texture2D:
	return Tint.picture(Looks.texture(look, Roster.find(id).art, "head"), 0)

func number(v: float, unit: String) -> String:
	return ("%.2f %s" if unit == "s" and v < 10 else "%.1f %s") % [v, unit]

func paint():
	var s := Kit.style(look)
	var dark: Color = s.deep
	layer.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), s.panel, s.panel]))
	layer.draw_rect(Rect2(0, 92, 1280, 4), s.edge.darkened(.3))
	var first: String = {"chest": "TREASURE CHEST", "reward": "A RARE RELIC", "physio": "THE PHYSIO"}.get(room, "PICK A RELIC" if relic else ("THE VILLAGE" if village else ("WINTER TRANSFER WINDOW" if window else "PICK AN UPGRADE")))
	var titles := [first, "WHO GETS IT?", "SIGN WHO?", "WHO LEAVES?", "THE MYSTERY TENT", "THE MYSTERY TENT"]
	Kit.cut(layer, titles[step], Vector2(34, 52), 46 if step > 0 or not window else 40, PAPER, -1, look, ink(), maxf(0, 1 - fresh / .5) * .4)
	paint_progress(s)
	match step:
		0:
			var rects := card_rects()
			for i in cards.size():
				if window:
					paint_offer(i, rects[i], s)
				else:
					paint_card(i, rects[i], s)
		1, 3:
			if step == 1 and kind() == "mystery":
				Kit.plate(layer, Rect2(40, 120, 260, 150), s.panel, look, 4, GOLD)
				Kit.cut(layer, "?", Vector2(150, 200), 90, GOLD, 0, look, ink())
			elif step == 1:
				paint_card(pick, Rect2(40, 120, 260, 150), s, true)
			else:
				var new_id: StringName = card().players[sign]
				Kit.text(layer, "In: %s" % Roster.find(new_id).display_name, Vector2(44, 150), 22, GOLD, -1, s.slant, 2)
				Kit.text(layer, "Upgrades leave with the player who goes.", Vector2(44, 186), 15, s.glow, -1, .1)
			var rects := face_rects()
			for i in run.squad.size():
				paint_face(i, rects[i], s)
		4:
			var c := card()
			var id: StringName = run.squad[who]
			var r := Rect2(390, 170, 500, 380)
			Kit.plate(layer, r, s.panel, look, 4, GOLD if c.gift else Kit.tint(look, "away"))
			var face := head(id)
			if face:
				layer.draw_texture_rect(face, Rect2(r.get_center().x - 110, r.position.y + 10, 220, 220), false)
			Kit.cut(layer, "A GIFT!" if c.gift else "CURSED!", Vector2(r.get_center().x, r.position.y + 262), 44, GOLD if c.gift else Color("ffb3ad"), 0, look, ink())
			var amount := Stats.step_of(c.stat, &"legendary" if c.gift else &"rare")
			var what := "%s%d %% %s for %s" % ["+" if c.gift else "-", roundi(amount * 100), String(Stats.STATS[c.stat].name).to_lower(), Roster.find(id).display_name]
			Kit.text(layer, what, Vector2(r.get_center().x, r.position.y + 322), 20, PAPER, 0, .1)
		2:
			var rects := sign_rects()
			for i in card().players.size():
				paint_signing(i, rects[i], s)
		5:
			paint_tent(s)
	paint_footer(s)

## What happened in a mystery tent on the map (see Run.tent_event).
func paint_tent(s: Dictionary):
	var ev: Dictionary = card()
	var good: bool = ev.event in ["gift", "coach", "relic"]
	var r := Rect2(370, 140, 540, 420)
	Kit.plate(layer, r, s.panel, look, 4, GOLD if good else Kit.tint(look, "away"))
	var x := r.get_center().x
	Kit.cut(layer, ev.title, Vector2(x, r.position.y + 48), 38, GOLD if good else Color("ffb3ad"), 0, look, ink(), maxf(0, 1 - fresh / .5) * .4)
	Kit.text(layer, ev.line, Vector2(x, r.position.y + 96), 18, PAPER, 0, .1)
	var what := ""
	match ev.event:
		"gift", "trap":
			var face := head(ev.who)
			if face:
				layer.draw_texture_rect(face, Rect2(x - 100, r.position.y + 112, 200, 200), false)
			var rarity := &"rare"
			what = "%s%d %% %s for %s" % ["+" if good else "-", roundi(Stats.step_of(ev.stat, rarity) * 100), String(Stats.STATS[ev.stat].name).to_lower(), Roster.find(ev.who).display_name]
			if not good:
				Kit.text(layer, "The physio on the map can treat it.", Vector2(x, r.end.y - 34), 14, s.glow, 0, .1)
		"coach":
			for k in run.squad.size() - 1:
				var face := head(run.squad[k])
				if face:
					layer.draw_texture_rect(face, Rect2(x - 230 + k * 116, r.position.y + 150, 116, 116), false)
			what = "+%d %% speed for every outfield player" % roundi(Stats.step_of(&"speed", &"common") * 100)
		"ambush":
			Kit.cut(layer, "!", Vector2(x, r.position.y + 210), 120, Color("ffb3ad"), 0, look, ink())
			what = "Your next match is against a hard team."
			Kit.text(layer, "Win it and a rare relic is yours.", Vector2(x, r.end.y - 34), 14, GOLD, 0, .1)
		"relic":
			var art: Texture2D = Kit.icon(ev.relic)
			if art:
				layer.draw_texture_rect(art, Rect2(x - 90, r.position.y + 118, 180, 180), false)
			what = "%s: %s" % [Relics.find(ev.relic).name, Relics.find(ev.relic).pitch]
	Kit.text(layer, what, Vector2(x, r.position.y + 338), 19 if what.length() < 46 else 15, GOLD if good else Color("ffb3ad"), 0, .1, 2)

## Match k of 5 and who is next.
func paint_progress(s: Dictionary):
	var label := "HALF-TIME OF THE SEASON" if window else "MATCH %d OF %d" % [run.match_no, Run.LENGTH]
	if relic:
		var where: String = {"chest": "ON THE MAP", "reward": "FOR THE TOUGH MATCH"}.get(room, "AFTER THE DERBY")
		Kit.text(layer, where, Vector2(1246, 40), 18, GOLD, 1, s.slant, 2)
		Kit.text(layer, "A relic lasts the whole run. You have: %s." % ", ".join(run.relics.map(func(id): return Relics.find(id).name)), Vector2(40, 612), 15, s.glow, -1, .1)
		return
	if room in ["physio", "tent"]:
		Kit.text(layer, "ON THE MAP", Vector2(1246, 40), 18, GOLD, 1, s.slant, 2)
		if room == "physio":
			Kit.text(layer, "Lives: %d of %d. Injuries: %d." % [run.lives(), run.lives_max(), run.injuries.size()], Vector2(40, 612), 15, s.glow, -1, .1)
		return
	if village:
		label = "BEFORE MATCH %d OF %d" % [run.match_no, Run.LENGTH]
	Kit.text(layer, label, Vector2(1246, 40), 18, GOLD, 1, s.slant, 2)
	var coming: int = run.match_no if window else run.match_no + 1
	var next: Dictionary = run.opponent_for(coming)
	var warm := " (final)" if coming == Run.LENGTH else (" (derby)" if coming == Run.BREAK else (" (planned, the map may change it)" if run.solo else ""))
	var sky: StringName = run.weather(coming)
	var forecast := " · %s" % Weather.label(sky) if sky != &"" else ""
	Kit.text(layer, "Next%s: %s · %s%s" % [warm, next.name, Philosophies.find(next.style).name, forecast], Vector2(40, 588), 16, s.glow, -1, .1)
	# Scouting, as Slay the Spire shows what the enemy means to do: their style and their danger man.
	var star = Roster.find(Opponents.star(next))
	Kit.text(layer, "%s Watch out for %s (%s)." % [Philosophies.find(next.style).pitch, star.display_name, star.special_name], Vector2(40, 612), 14, PAPER, -1, .1)
	if sky != &"":
		var w: Dictionary = Weather.find(sky)
		Kit.text(layer, w.pitch, Vector2(40, 636), 13, PAPER, -1, .1)

func paint_card(i: int, r: Rect2, s: Dictionary, small := false):
	var c: Dictionary = cards[i]
	var chosen := i == pick and step == 0
	var lift := -14.0 * minf(1, fresh / .12) if chosen else 0.0
	r = Rect2(r.position + Vector2(0, lift), r.size)
	var col: Color = SHADE[c.rarity]
	Kit.plate(layer, r, s.panel, look, 4, GOLD if chosen else col)
	if chosen:
		Kit.ring(layer, Kit.quad(r.grow(7), look), GOLD, 5)
	var stat: Dictionary = Stats.STATS[c.stat]
	var x := r.position.x + 20
	Kit.text(layer, Upgrades.LOOK[c.rarity], Vector2(x, r.position.y + 28), 14 if small else 16, col, -1, s.slant, 2)
	var title := String(stat.name).to_upper()
	var size := 22.0 if small else 28.0
	size = minf(size, size * (r.size.x - 44) / Kit.cut_width(title, size, Kit.style(look).cut))
	Kit.cut(layer, title, Vector2(x, r.position.y + (66 if small else 84)), size, PAPER, -1, look, ink())
	var step_of := Stats.step_of(c.stat, c.rarity)
	Kit.text(layer, ("-%d %% cooldown" if stat.get("haste", false) else "+%d %%") % roundi(step_of * 100), Vector2(x, r.position.y + (104 if small else 140)), 18 if small else 24, GOLD, -1, s.slant, 2)
	if small:
		return
	Kit.text(layer, Upgrades.BLURB[c.stat], Vector2(x, r.position.y + 186), 16, PAPER, -1, .1)
	var hint := "Keepers only" if stat.who == "keeper" else ("Players with a special" if stat.who == "special" else "Outfield players")
	Kit.text(layer, hint, Vector2(x, r.position.y + 214), 14, s.glow, -1, .1)
	Kit.text(layer, "Less from each extra one", Vector2(x, r.position.y + 300), 12, s.edge, -1, .1)

func paint_face(i: int, r: Rect2, s: Dictionary):
	var id: StringName = run.squad[i]
	var def = Roster.find(id)
	var ok := can_take(i)
	var chosen := ok and i == who
	var lift := -12.0 * minf(1, fresh / .12) if chosen else 0.0
	r = Rect2(r.position + Vector2(0, lift), r.size)
	Kit.plate(layer, r, s.panel if ok else s.deep, look, 3, GOLD if chosen else s.edge)
	var face := head(id)
	if face:
		layer.draw_texture_rect(face, Rect2(r.position.x + 18, r.position.y + 4, 150, 150), false, Color(1, 1, 1, 1 if ok else .35))
	Kit.cut(layer, def.display_name.to_upper(), Vector2(r.get_center().x, r.position.y + 178), 20, PAPER if ok else s.edge, 0, look, ink())
	if not ok:
		var why := "Can't use it"
		if step == 3:
			why = "Captain stays" if i == 0 else "Keeper stays"
		Kit.text(layer, why, Vector2(r.get_center().x, r.position.y + 210), 13, s.edge, 0, .1)
		return
	if step == 3:
		Kit.text(layer, "Leaves" if chosen else "", Vector2(r.get_center().x, r.position.y + 210), 14, GOLD, 0, .1)
		return
	var c := card()
	var now := Upgrades.shown(c.stat, def, run.bonus(id, c.stat))
	var then := Upgrades.shown(c.stat, def, run.bonus(id, c.stat) + Stats.step_of(c.stat, c.rarity))
	var unit := Upgrades.unit(c.stat, def)
	Kit.text(layer, "%s → %s" % [number(now, unit), number(then, unit)], Vector2(r.get_center().x, r.position.y + 210), 14, GOLD if chosen else PAPER, 0, .1)

func paint_footer(s: Dictionary):
	layer.draw_rect(Rect2(0, 660, 1340, 60), s.deep)
	layer.draw_rect(Rect2(0, 660, 1340, 3), s.edge)
	var at_x := 30.0
	var items := [[Keys.pair("move_left", "move_right", pad), "Browse"]]
	if step > 0:
		items.append([Keys.label("shoot",pad), "Back"])
	if step in [4, 5]:
		items = []
	for item in items:
		at_x += Kit.hint(layer, Vector2(at_x, 691), item[0], item[1], look) + 24
	var label := "Take it" if step == 0 else "Give to %s" % Roster.find(run.squad[who]).display_name
	if step == 4:
		label = "On to the match"
	if step in [4, 5] and run.solo:
		label = "Back to the map"
	if step == 2:
		label = "Sign %s" % Roster.find(card().players[sign]).display_name
	elif step == 3:
		label = "Swap for %s" % Roster.find(run.squad[who]).display_name
	var key := "A" if pad else "Enter"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(label, 17) + 40
	Kit.plate(layer, Rect2(1250 - w, GO.position.y + 2, w, 40), Kit.tint(look, "home").darkened(.2 + .1 * sin(since * 4)), look, 3, PAPER)
	Kit.hint(layer, Vector2(1250 - w + 18, 691), key, label, look)

## A window offer: a transfer, a star card or a training camp.
func paint_offer(i: int, r: Rect2, s: Dictionary):
	var c: Dictionary = cards[i]
	if c.kind in ["heal", "treat"]:
		paint_care(i, r, s)
		return
	if c.kind == "relic":
		paint_relic(i, r, s)
		return
	if village:
		paint_stall(i, r, s)
	if c.kind in ["star", "lab"]:
		paint_card(i, r, s)
		if not village:
			Kit.text(layer, "STAR CARD", Vector2(r.position.x + r.size.x - 20, r.position.y - lift_of(i) + 28), 14, GOLD, 1, s.slant, 2)
		if c.kind == "lab":
			var y := r.position.y - lift_of(i) + 250
			Kit.text(layer, "BUT", Vector2(r.position.x + 20, y), 14, Kit.tint(look, "away"), -1, s.slant, 2)
			Kit.text(layer, "-%d %% %s" % [roundi(Stats.step_of(c.curse, &"rare") * 100), String(Stats.STATS[c.curse].name).to_lower()], Vector2(r.position.x + 60, y), 18, Color("ffb3ad"), -1, s.slant, 2)
			Kit.text(layer, "for the same player", Vector2(r.position.x + 20, y + 26), 14, PAPER, -1, .1)
		return
	if c.kind == "mystery":
		var chosen := i == pick
		r = Rect2(r.position + Vector2(0, -lift_of(i)), r.size)
		Kit.plate(layer, r, s.panel, look, 4, GOLD if chosen else s.edge)
		if chosen:
			Kit.ring(layer, Kit.quad(r.grow(7), look), GOLD, 5)
		Kit.cut(layer, "?", r.get_center() + Vector2(-20, -10), 130, GOLD, 0, look, ink())
		var x := r.position.x + 20
		Kit.text(layer, "Pick who. Then find out:", Vector2(x, r.position.y + 236), 15, PAPER, -1, .1)
		Kit.text(layer, "a Legendary card, or a curse.", Vector2(x, r.position.y + 260), 15, PAPER, -1, .1)
		Kit.text(layer, "Fortune favours you, slightly.", Vector2(x, r.position.y + 300), 12, s.edge, -1, .1)
		return
	var chosen := i == pick
	r = Rect2(r.position + Vector2(0, -lift_of(i)), r.size)
	Kit.plate(layer, r, s.panel, look, 4, GOLD if chosen else s.edge)
	if chosen:
		Kit.ring(layer, Kit.quad(r.grow(7), look), GOLD, 5)
	var x := r.position.x + 20
	if c.kind == "transfer":
		Kit.cut(layer, "TRANSFER", Vector2(x, r.position.y + 50), 28, PAPER, -1, look, ink())
		Kit.text(layer, "Sign one of these:", Vector2(x, r.position.y + 90), 15, PAPER, -1, .1)
		for k in c.players.size():
			var face := head(c.players[k])
			if face:
				layer.draw_texture_rect(face, Rect2(x - 6 + k * 86, r.position.y + 104, 96, 96), false)
		Kit.text(layer, "for anyone but the captain", Vector2(x, r.position.y + 230), 15, PAPER, -1, .1)
		Kit.text(layer, "and the keeper.", Vector2(x, r.position.y + 252), 15, PAPER, -1, .1)
		Kit.text(layer, "Their upgrades leave with them.", Vector2(x, r.position.y + 300), 12, s.edge, -1, .1)
	else:
		Kit.cut(layer, "MASSAGE" if c.get("massage", false) else ("TEAM TALK" if village else "TRAINING CAMP"), Vector2(x, r.position.y + 50), 26, PAPER, -1, look, ink())
		Kit.text(layer, "+%d %% %s" % [roundi(Stats.step_of(c.stat, c.rarity) * 100), "shot power" if c.stat == &"shot_power" else "speed"], Vector2(x, r.position.y + 110), 24, GOLD, -1, s.slant, 2)
		Kit.text(layer, "for every outfield player.", Vector2(x, r.position.y + 156), 16, PAPER, -1, .1)
		Kit.text(layer, "Small, but for everyone.", Vector2(x, r.position.y + 300), 12, s.edge, -1, .1)

## Text wrapped to a width, one line under the other.
func para(s: String, at: Vector2, width: float, size: int, col: Color):
	var line := ""
	var y := at.y
	for word in s.split(" "):
		var next := word if line == "" else line + " " + word
		if Kit.measure(next, size) > width and line != "":
			Kit.text(layer, line, Vector2(at.x, y), size, col, -1, .08)
			y += size + 8
			line = word
		else:
			line = next
	if line != "":
		Kit.text(layer, line, Vector2(at.x, y), size, col, -1, .08)

## A relic: whose keepsake it is, and what it does for the whole run.
func paint_relic(i: int, r: Rect2, s: Dictionary):
	var c: Dictionary = cards[i]
	var info := Relics.find(c.relic)
	var chosen := i == pick
	r = Rect2(r.position + Vector2(0, -lift_of(i)), r.size)
	Kit.plate(layer, r, s.panel, look, 4, GOLD if chosen else s.edge)
	if chosen:
		Kit.ring(layer, Kit.quad(r.grow(7), look), GOLD, 5)
	# The relic itself, big; whose keepsake it is, as a small face in the corner.
	var art: Texture2D = Kit.icon(c.relic)
	if art:
		layer.draw_texture_rect(art, Rect2(r.get_center().x - 80, r.position.y + 6, 160, 160), false)
	var face: Texture2D = null if info.get("generic", false) else head(c.relic)
	if face:
		layer.draw_texture_rect(face, Rect2(r.end.x - 66, r.position.y + 10, 54, 54), false)
	var x := r.position.x + 20
	Kit.cut(layer, String(info.name).to_upper(), Vector2(r.get_center().x, r.position.y + 186), 26 if String(info.name).length() <= 14 else 20, GOLD, 0, look, ink())
	Kit.text(layer, "For anyone" if info.get("generic", false) else "%s's keepsake" % Roster.find(c.relic).display_name, Vector2(r.get_center().x, r.position.y + 216), 14, s.glow, 0, .1)
	para(info.pitch, Vector2(x, r.position.y + 250), r.size.x - 40, 16, PAPER)
	Kit.text(layer, "For the whole run.", Vector2(x, r.position.y + 312), 12, s.edge, -1, .1)

## The physio: a life back, or an injury treated.
func paint_care(i: int, r: Rect2, s: Dictionary):
	var c: Dictionary = cards[i]
	var chosen := i == pick
	r = Rect2(r.position + Vector2(0, -lift_of(i)), r.size)
	Kit.plate(layer, r, s.panel, look, 4, GOLD if chosen else s.edge)
	if chosen:
		Kit.ring(layer, Kit.quad(r.grow(7), look), GOLD, 5)
	var x := r.position.x + 20
	if c.kind == "heal":
		Kit.cut(layer, "REST", Vector2(x, r.position.y + 50), 30, PAPER, -1, look, ink())
		Kit.heart(layer, r.get_center() + Vector2(0, -30), 96, Kit.tint(look, "away"), ink())
		Kit.text(layer, "Get one life back.", Vector2(x, r.position.y + 236), 17, GOLD, -1, s.slant, 2)
		Kit.text(layer, "Lives now: %d of %d." % [run.lives(), run.lives_max()], Vector2(x, r.position.y + 266), 15, PAPER, -1, .1)
	else:
		Kit.cut(layer, "TREATMENT", Vector2(x, r.position.y + 50), 28, PAPER, -1, look, ink())
		var face := head(c.who)
		if face:
			layer.draw_texture_rect(face, Rect2(r.get_center().x - 70, r.position.y + 74, 140, 140), false)
		Kit.text(layer, "%s: +%d %% %s back" % [Roster.find(c.who).display_name, roundi(c.amount * 100), String(Stats.STATS[c.stat].name).to_lower()], Vector2(x, r.position.y + 236), 16, GOLD, -1, s.slant, 2)
		Kit.text(layer, "Takes away the worst curse or trap.", Vector2(x, r.position.y + 266), 14, PAPER, -1, .1)
	Kit.text(layer, "Pick one.", Vector2(x, r.position.y + 304), 12, s.edge, -1, .1)

## A striped awning and a sign over each open stall.
func paint_stall(i: int, r: Rect2, s: Dictionary):
	var c: Dictionary = cards[i]
	var top := r.position.y - 74
	var cols := [Kit.tint(look, "home"), PAPER] if i != 1 else [Kit.tint(look, "away"), PAPER]
	var stripes := 7
	var w := (r.size.x + 24) / stripes
	for k in stripes:
		var x0 := r.position.x - 12 + k * w
		var pts := PackedVector2Array([Vector2(x0 + 6, top), Vector2(x0 + w + 6, top), Vector2(x0 + w, top + 46), Vector2(x0, top + 46)])
		layer.draw_colored_polygon(pts, cols[k % 2])
		layer.draw_circle(Vector2(x0 + w / 2, top + 46), w / 2, cols[k % 2], true, -1, true)
	Kit.ring(layer, PackedVector2Array([Vector2(r.position.x - 6, top), Vector2(r.end.x + 18, top), Vector2(r.end.x + 12, top + 46), Vector2(r.position.x - 12, top + 46)]), ink(), 3)
	Kit.plate(layer, Rect2(r.position.x + 20, top - 30, r.size.x - 40, 34), s.deep, look, 3, GOLD if i == pick else s.edge)
	Kit.text(layer, Run.STALLS[c.stall], Vector2(r.get_center().x, top - 13), 15, GOLD if i == pick else PAPER, 0, s.slant, 2)
	for x in [r.position.x - 4, r.end.x + 4]: # the poles
		layer.draw_rect(Rect2(x - 4, top + 40, 8, r.size.y + 80), s.edge.darkened(.4))

func lift_of(i: int) -> float:
	return 14.0 * minf(1, fresh / .12) if i == pick and step == 0 else 0.0

## One of the three players you can sign.
func paint_signing(i: int, r: Rect2, s: Dictionary):
	var id: StringName = card().players[i]
	var def = Roster.find(id)
	var chosen := i == sign
	var lift := -14.0 * minf(1, fresh / .12) if chosen else 0.0
	r = Rect2(r.position + Vector2(0, lift), r.size)
	Kit.plate(layer, r, s.panel, look, 4, GOLD if chosen else s.edge)
	if chosen:
		Kit.ring(layer, Kit.quad(r.grow(7), look), GOLD, 5)
	var face := head(id)
	if face:
		layer.draw_texture_rect(face, Rect2(r.position.x + 30, r.position.y + 8, 200, 200), false)
	Kit.cut(layer, def.display_name.to_upper(), Vector2(r.get_center().x, r.position.y + 236), 26, PAPER, 0, look, ink())
	Kit.text(layer, def.special_name.to_upper(), Vector2(r.get_center().x, r.position.y + 272), 16, GOLD, 0, s.slant, 2)
	Kit.text(layer, "%.1f m/s" % def.speed, Vector2(r.get_center().x, r.position.y + 300), 14, PAPER, 0, .1)
