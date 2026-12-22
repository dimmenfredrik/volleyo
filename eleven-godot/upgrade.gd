extends Node2D
## After every match of a run: pick one of three upgrade cards, then who gets it.
## The cards come from run/upgrades.gd. You always choose the receiver, never the dice.
## Between two acts the same screen is the transfer window:
## sign a new player, take a star card, or send the squad to a training camp.
## The rooms of the season map use it too (see map_screen.gd): the village, the treasure chest,
## the relic for a won tough match, the physio and the mystery tent.
signal done()
signal sound(cue: String) # a cue for sound.gd: rare and boss cards, paying, taking a relic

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
const Venues = preload("res://run/venues.gd")
const Relics = preload("res://run/relics.gd")
const Tricks = preload("res://run/tricks.gd")
const Keys = preload("res://controls.gd")
const Places = preload("res://places.gd")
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
var relic := false # after a boss: pick one of three relics
var treated := false # the physio is done
var room := "" # a room on the map: "chest", "reward", "physio", "tent" or "gate"; "" otherwise
var place := Places.new() # where you are: the scene under the cards
var extra := false # Rusty Trophy: the extra upgrade after a win (run/run.gd extra_offer)
var kitted := 0.0 # seconds since the Spare Kit swapped the next team, for a flash
var sign := 0
var pick := 0
var who := 0
var since := 0.0
var fresh := 0.0
var layer := Node2D.new()

func _ready():
	add_child(place)
	place.sound.connect(func(cue): sound.emit(cue))
	add_child(layer)
	layer.draw.connect(paint)
	visible = false

func open(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.offer()
	extra = false
	window = false
	village = false
	relic = false
	room = ""
	start()

## The transfer window: three offers of different kinds.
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
	place.open("village", run, look, {"stalls": cards.map(func(c): return c.stall)})

## After a boss: three relics, keep one. See run/relics.gd.
func open_relics(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.relic_offer()
	open_relic_cards()

## Any three relic cards, e.g. Run.rare_reward() after an elite win or in the mystery tent.
func open_relic_cards(offer := []):
	if not offer.is_empty():
		cards = offer
	window = true
	village = false
	relic = true
	extra = false
	room = ""
	start()
	announce(true)

## Rusty Trophy: one more upgrade card after a win, before anything else.
func open_extra(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.extra_offer()
	window = false
	village = false
	relic = false
	room = ""
	extra = true
	start()

## A treasure chest on the map: three relics, keep one.
func open_chest(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.chest_offer()
	window = true
	village = false
	relic = true
	extra = false
	room = "chest"
	start()
	place.open("chest", run, look)

## After a won tough match: its rare relic (see Run.rare_reward).
func open_reward(new_run, to_look: int):
	run = new_run
	look = to_look
	var offer: Array = run.rare_reward()
	for c in offer:
		c.source = "elite"
	if offer.is_empty(): # every relic is yours already
		run.pending = ""
		offer = run.relic_offer()
	open_relic_cards(offer)
	room = "reward"

## The physio on the map: an injury treated, or a massage. Never a life back.
func open_physio(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = run.physio_offer()
	window = true
	village = false
	relic = false
	room = "physio"
	start()
	place.open("physio", run, look, cards[0])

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
	place.open("tent", run, look, ev)

## A tough match on the map: they come out to have a look at you first.
func open_gate(new_run, to_look: int):
	run = new_run
	look = to_look
	cards = []
	window = true
	village = false
	relic = false
	extra = false
	room = "gate"
	start()
	step = 6
	place.open("gate", run, look)

func start():
	step = 0
	treated = false
	pick = 0
	kitted = 99.0
	since = 0
	fresh = 0
	visible = true
	place.close()
	layer.queue_redraw()

func close():
	visible = false
	place.close()

func card() -> Dictionary:
	return cards[pick]

func can_take(i: int) -> bool:
	if kind() == "trick":
		return true # for the whole team
	if step == 3:
		return i > 0 and i < run.squad.size() - 1 # the captain and the keeper stay
	return Stats.eligible(card().stat, Roster.find(run.squad[i]))

func kind() -> String:
	return card().get("kind", "card")

func finish():
	visible = false
	place.close()
	done.emit()

func first_taker() -> int:
	for i in run.squad.size():
		if can_take(i):
			return i
	return 0

## The scene has something of its own to do with this press: move on, open the chest, treat.
func scene(action: String) -> bool:
	if not room in ["physio", "tent", "chest", "gate"]:
		return false
	if place.busy():
		if action == "ok" and place.clock > .3: # not the press that brought you here
			place.hurry()
		return true
	if place.phase == "wait" and room in ["physio", "chest"]:
		if action == "ok":
			if room == "physio":
				run.treat(card())
				treated = true
			place.act()
		return true
	return false

func handle(action: String) -> bool:
	if not visible:
		return false
	if scene(action):
		return true
	match action:
		"relic": # the relic button: the Chewed Die rolls new cards, the Spare Kit swaps the next team
			if step == 0 and can_roll():
				run.roll()
				cards = run.offer()
				pick = 0
				fresh = 0.0
				sound.emit("pay")
				return true
			if step != 0 or relic or not run.use_kit(coming()):
				return false
			kitted = 0.0
			sound.emit("pay")
		"left", "right":
			var d := 1 if action == "right" else -1
			if step == 0:
				pick = wrapi(pick + d, 0, cards.size())
				place.pick = pick
				announce()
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

## What a relic card costs: nothing when it was found or won on the map, else see run.cost().
func price(c: Dictionary) -> Dictionary:
	if c.get("source", "") in ["chest", "tent", "elite"]:
		return {"kind": "free", "text": "Free: you won it" if c.source == "elite" else "Free: you found it"}
	return run.cost(c.relic)

func confirm():
	if room == "physio":
		if not treated:
			run.treat(card())
		finish()
		return
	match step:
		0:
			match kind():
				"relic":
					if price(card()).kind != "free":
						sound.emit("pay")
					sound.emit("relic_pick")
					if card().get("source", "") in ["chest", "tent", "elite"]:
						run.gain_relic(card().relic) # found or won on the map: free
					else:
						run.take_relic(card().relic) # pays what it costs
					finish()
				"camp":
					if village:
						run.visit(card())
					else:
						run.camp(card())
					finish()
				"transfer":
					step = 2
					sign = 0
				"trick": # for the whole team: nobody to pick
					sound.emit("trick_" + String(Tricks.family(card().trick)))
					run.take(card(), &"")
					finish()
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
			elif extra:
				run.take_extra(card(), run.squad[who])
			else:
				run.take(card(), run.squad[who])
			finish()
		2:
			step = 3
			who = 1
		4, 5, 6:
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
	if GO.has_point(pt) or (place.on() and room != "" and (place.busy() or place.phase == "wait")):
		return handle("ok")
	if step == 6:
		return false
	var rects := card_rects() if step == 0 else (sign_rects() if step == 2 else face_rects())
	for i in rects.size():
		if rects[i].has_point(pt):
			if step == 0:
				if i == pick:
					return handle("ok")
				pick = i
				place.pick = i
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
		kitted += dt
		layer.queue_redraw()

func ink() -> Color:
	return Kit.tint(look, "ink")

func card_rects() -> Array:
	var out := []
	if village and step == 0:
		return range(cards.size()).map(func(i): return place.stall_rect(i))
	if relic and step == 0: # tall relic cards, with room for the cost
		for i in cards.size():
			out.append(Rect2(640 - (cards.size() * 340 - 36) / 2.0 + i * 340, 128, 304, 470))
		return out
	for i in cards.size():
		var left := 640.0 - (cards.size() * 336 - 40) / 2.0 if cards.size() < 3 else 160.0
		out.append(Rect2(left + i * 336, 190, 296, 330))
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
	if place.on(): # a real place behind it: only a shadow for the words, and dimmer behind cards
		if step in [1, 2, 3, 4] or relic:
			layer.draw_rect(Rect2(0, 0, 1280, 720), Color(dark.darkened(.6), (.78 if not relic else .5) if not scene_only() else 0.0))
		layer.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 110), Vector2(0, 110)]), PackedColorArray([Color(0, 0, 0, .55), Color(0, 0, 0, .55), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	else:
		layer.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([dark.darkened(.45), dark.darkened(.45), s.panel, s.panel]))
		layer.draw_rect(Rect2(0, 92, 1280, 4), s.edge.darkened(.3))
	var first: String = {"chest": "TREASURE CHEST", "reward": "A RARE RELIC", "physio": "THE PHYSIO"}.get(room, "ONE MORE UPGRADE" if extra else ("PICK A RELIC" if relic else ("THE VILLAGE" if village else ("TRANSFER WINDOW" if window else "PICK AN UPGRADE"))))
	var titles := [first, "WHO GETS IT?", "SIGN WHO?", "WHO LEAVES?", "THE MYSTERY TENT", "THE MYSTERY TENT", "TOUGH MATCH"]
	Kit.cut(layer, titles[step], Vector2(34, 52), 46 if step > 0 or not window else 40, PAPER, -1, look, ink(), maxf(0, 1 - fresh / .5) * .4)
	paint_progress(s)
	match step:
		0:
			var rects := card_rects()
			if village:
				paint_square(s)
			elif room == "physio":
				paint_care(s)
			for i in cards.size() if not village and room != "physio" and not scene_only() else 0:
				if room == "chest" and place.live: # out of the chest, one after the other
					rects[i].position += (Vector2(640, 560) - rects[i].position) * pow(1 - clampf((place.t - i * .1) / .35, 0, 1), 3)
				if window:
					paint_offer(i, rects[i], s)
				elif cards[i].get("kind", "") == "trick":
					paint_trick(i, rects[i], s)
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
		6:
			paint_gate(s)
	paint_footer(s)

## What happened in a mystery tent on the map (see Run.tent_event).
func paint_tent(s: Dictionary):
	if not place.inside() or not place.opened():
		return
	var ev: Dictionary = card()
	var good: bool = ev.event in ["gift", "coach", "relic"]
	var col := GOLD if good else RED_TEXT
	var r := Rect2(300, 104, 680, 158)
	Kit.plate(layer, r, s.panel, look, 4, GOLD if good else Kit.tint(look, "away"))
	var x := r.get_center().x
	Kit.cut(layer, ev.title, Vector2(x, r.position.y + 32), 35, col, 0, look, ink())
	Kit.text(layer, ev.line, Vector2(x, r.position.y + 73), 16, PAPER, 0, .1)
	var what := ""
	var more := ""
	match ev.event:
		"gift", "trap":
			what = "%s%d %% %s for %s" % ["+" if good else "-", roundi(Stats.step_of(ev.stat, &"rare") * 100), String(Stats.STATS[ev.stat].name).to_lower(), Roster.find(ev.who).display_name]
			more = "" if good else "The physio on the map can treat it."
		"coach":
			what = "+%d %% speed for every outfield player" % roundi(Stats.step_of(&"speed", &"common") * 100)
		"ambush":
			what = "Your next match is against a hard team."
			more = "Win it and a rare relic is yours."
		"relic":
			what = "%s: %s" % [Relics.find(ev.relic).name, Relics.find(ev.relic).pitch]
	var size := 21
	while size > 12 and Kit.measure(what, size) > r.size.x - 60:
		size -= 1
	Kit.text(layer, what, Vector2(x, r.position.y + 106), size, col, 0, .1, 2)
	Kit.text(layer, more, Vector2(x, r.position.y + 134), 14, GOLD if ev.event == "ambush" else s.glow, 0, .1)

## Match k of 5 and who is next.
func paint_progress(s: Dictionary):
	var label := "ACT %d IS NEXT" % (run.act() + 1) if window else Run.tally(run.match_no).to_upper()
	if scene_only():
		return
	if relic:
		var where: String = {"chest": "ON THE MAP", "reward": "FOR THE TOUGH MATCH"}.get(room, "FOR THE BOSS" if run.relic_due() else "A RARE FIND")
		Kit.text(layer, where, Vector2(1246, 40), 18, GOLD, 1, s.slant, 2)
		var have := ", ".join(run.relics.map(func(id): return Relics.find(id).name))
		Kit.text(layer, "Found on the map: free." if room == "chest" else "Common relics are free. A rare one costs an upgrade you have. A boss relic bites back.", Vector2(40, 622), 15, s.glow, -1, .1)
		Kit.text(layer, "You have: %s." % have if have != "" else "", Vector2(40, 645), 13, s.edge, -1, .1)
		return
	if room in ["physio", "tent", "gate"]:
		Kit.text(layer, "ON THE MAP", Vector2(1246, 40), 18, GOLD, 1, s.slant, 2)
		return
	if village:
		label = "BEFORE " + Run.tally(run.match_no).to_upper()
	if extra:
		label = "RUSTY TROPHY"
	Kit.text(layer, label, Vector2(1246, 40), 18, GOLD, 1, s.slant, 2)
	var coming: int = coming()
	paint_kit(s, 562)
	var next: Dictionary = run.opponent_for(coming)
	var warm := " (final)" if coming == Run.LENGTH else (" (boss)" if next.has("leader") else (" (planned, the map may change it)" if run.solo else ""))
	var sky: StringName = run.weather(coming)
	var ground: Dictionary = Venues.find(run.venue(coming))
	var forecast := " · %s" % ground.name if not ground.is_empty() else ""
	forecast += " · %s" % Weather.label(sky) if sky != &"" else ""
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

## A trick card (run/tricks.gd): not a number but a rule. The frame is its family's colour
## (Chaos red-orange, Tiki-taka green, Cannon gold) with the family's mark, the trick's name,
## and the rule in plain words. At the bottom: what it adds to the tricks you have.
func paint_trick(i: int, r: Rect2, s: Dictionary):
	var c: Dictionary = cards[i]
	var id: StringName = c.trick
	var fam: StringName = Tricks.family(id)
	var col := Tricks.color(id)
	var chosen := i == pick and step == 0
	r = Rect2(r.position + Vector2(0, -lift_of(i)), r.size)
	var deep: Color = s.deep.lerp(col, .16)
	Kit.plate(layer, r, deep, look, 5, col)
	Kit.ring(layer, Kit.quad(r.grow(-10), look), Color(col, .5), 2)
	if chosen:
		Kit.ring(layer, Kit.quad(r.grow(9), look), GOLD, 5)
	var lean: float = minf(r.size.y * s.slant, 40.0)
	var top := r.position + Vector2(lean + 14, 14)
	var w := tag(top, Tricks.FAMILIES[fam].name, col, ink())
	var level: int = c.level
	var badge := "TRICK II" if level >= 2 else "TRICK"
	var bw: float = Kit.measure(badge, 13) + 22
	Kit.plate(layer, Rect2(Vector2(r.end.x - bw - 18, top.y), Vector2(bw, 24)), GOLD if level >= 2 else PAPER, look, 2)
	Kit.text(layer, badge, Vector2(r.end.x - bw * .5 - 16, top.y + 12), 13, ink(), 0, .1)
	var mid := Vector2(r.get_center().x - 6, r.position.y + 104)
	var glow := .5 + .5 * sin(since * 3.0 + i)
	layer.draw_circle(mid, 54 + 4 * glow * (1.0 if chosen else 0.0), Color(col, .2 + .12 * glow), true, -1, true)
	layer.draw_circle(mid, 46, Color(s.deep, .9), true, -1, true)
	Kit.glyph(layer, fam, mid, 80, col, ink())
	var who: StringName = Tricks.find(id).get("who", &"")
	if who != &"" and who != &"keeper":
		var face := head(who)
		if face:
			layer.draw_texture_rect(face, Rect2(r.end.x - 86, r.position.y + 54, 68, 68), false)
	var title := Tricks.title(id, level).to_upper()
	var size := minf(28.0, 28.0 * (r.size.x - 40) / Kit.cut_width(title, 28.0, s.cut))
	Kit.cut(layer, title, Vector2(r.get_center().x - 4, r.position.y + 182), size, PAPER, 0, look, ink())
	para(Tricks.rule(id, level), Vector2(r.position.x + 22, r.position.y + 218), r.size.x - 44, 17, PAPER)
	var have: int = run.tricks.get(id, 0)
	var own: int = Tricks.families(run.tricks).get(fam, 0)
	var foot := "New for the whole team."
	if have > 0:
		foot = "You have it: it goes up to II."
	elif own > 0:
		foot = "Goes with your %d %s trick%s." % [own, Tricks.FAMILIES[fam].short, "s" if own > 1 else ""]
	if who == &"keeper":
		foot = "Keeper only. " + ("A new trick." if have == 0 and own == 0 else foot)
	elif who != &"":
		foot = "%s only. %s" % [Roster.find(who).display_name, "A new trick." if have == 0 and own == 0 else foot]
	Kit.text(layer, foot, Vector2(r.position.x + 22, r.end.y - 22), 12, col if own > 0 or have > 0 else s.glow, -1, .1)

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
	if step in [4, 5, 6] or room == "physio" or scene_only():
		items = []
	for item in items:
		at_x += Kit.hint(layer, Vector2(at_x, 691), item[0], item[1], look) + 24
	var label := "Take it" if step in [0, 5, 6] else "Give to %s" % Roster.find(run.squad[who]).display_name
	if step == 0 and relic and not scene_only() and price(card()).kind != "free":
		label = "Pay and take it"
	if step == 0 and kind() == "trick":
		label = "Learn %s" % Tricks.title(card().trick, card().level)
	if step == 4:
		label = "On to the match"
	if step in [4, 5] and run.solo:
		label = "Back to the map"
	if step == 6:
		label = "Kick off"
	if village and step == 0:
		label = {"transfer": "See who is for sale", "camp": "Take it", "mystery": "Step inside"}.get(card().kind, "Pick who gets it")
	if room == "physio":
		label = "Back to the map" if place.phase == "after" else ("Start the massage" if kind() == "camp" else "Fix %s" % Roster.find(card().who).display_name)
	elif room == "chest" and place.phase == "wait":
		label = "Open it"
	if room != "" and place.on() and place.busy():
		label = "Skip"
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
	if c.kind == "relic":
		paint_relic(i, r, s)
		return
	if c.kind == "star":
		paint_card(i, r, s)
		Kit.text(layer, "STAR CARD", Vector2(r.position.x + r.size.x - 20, r.position.y - lift_of(i) + 28), 14, GOLD, 1, s.slant, 2)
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
		Kit.cut(layer, "TRAINING CAMP", Vector2(x, r.position.y + 50), 26, PAPER, -1, look, ink())
		Kit.text(layer, "+%d %% %s" % [roundi(Stats.step_of(c.stat, c.rarity) * 100), "shot power" if c.stat == &"shot_power" else "speed"], Vector2(x, r.position.y + 110), 24, GOLD, -1, s.slant, 2)
		Kit.text(layer, "for every outfield player.", Vector2(x, r.position.y + 156), 16, PAPER, -1, .1)
		Kit.text(layer, "Small, but for everyone.", Vector2(x, r.position.y + 300), 12, s.edge, -1, .1)

## Text wrapped to a width, one line under the other.
func para(s: String, at: Vector2, width: float, size: int, col: Color) -> float:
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
	return y + size + 8

## Rarity colours of relic cards (see run/relics.gd "rarity").
const COMMON := Color("b9b2d6")
const RARE := Color("3fd6c9")
const RARE_DEEP := Color("1d8f9a")
const BOSS := Color("ff4f45")
const RED_TEXT := Color("ffb3ad")
const BONE := Color("f3e4c4")

## The match the Spare Kit and the scouting line are about.
func coming() -> int:
	return run.match_no if window or extra else run.match_no + 1

## A rare or boss relic card turns up: its own sound. On opening, the rarest card on show.
func announce(all := false):
	if not relic or cards.is_empty():
		return
	var tiers: Array = cards.map(func(c): return Relics.rarity(c.relic)) if all else [Relics.rarity(card().relic)]
	if &"boss" in tiers:
		sound.emit("relic_boss")
	elif &"rare" in tiers:
		sound.emit("relic_rare")

## The three cards after a match, and a Chewed Die that has not been thrown yet.
func can_roll() -> bool:
	return not window and not extra and not relic and room == "" and run.die_ready()

## The Spare Kit, while you have it unused: which key swaps the next team. Flashes once it did.
func paint_kit(s: Dictionary, y: float):
	if kitted < 3.0:
		Kit.text(layer, "SPARE KIT: a new team turns up. Next is %s." % run.opponent_for(coming()).name, Vector2(1240, y), 15, GOLD, 1, s.slant, 2)
		return
	var die := can_roll()
	if not die and not run.kit_ready(coming()):
		return
	var key := Keys.label("relic", pad)
	var what := "Chewed Die: roll three new cards" if die else "Spare Kit: swap the next team"
	var w := maxf(28, Kit.measure(key, 15) + 16) + 13 + Kit.measure(what, 17)
	Kit.relic(layer, &"chewed_die" if die else &"spare_kit", Vector2(1240 - w - 26, y), 34, look)
	Kit.hint(layer, Vector2(1240 - w, y), key, what, look, GOLD)

## A relic card, as Slay the Spire shows rarity: common a plain frame, rare a teal frame with a
## gem, boss a red frame with horns and a skull, and its catch in red. The cost sits at the bottom.
func paint_relic(i: int, r: Rect2, s: Dictionary):
	var c: Dictionary = cards[i]
	var info := Relics.find(c.relic)
	var tier := Relics.rarity(c.relic)
	var chosen := i == pick
	r = Rect2(r.position + Vector2(0, -lift_of(i)), r.size)
	var frame_col: Color = {&"rare": RARE, &"boss": BOSS}.get(tier, s.edge)
	var quad: PackedVector2Array = Kit.quad(r, look)
	if tier == &"boss":
		horns(quad)
	Kit.plate(layer, r, s.panel if tier != &"boss" else Color("3a1f4a"), look, 4, frame_col)
	if tier != &"common": # a second thin line inside the frame
		Kit.ring(layer, Kit.quad(r.grow(-9), look), Color(frame_col, .45), 2)
	if chosen:
		Kit.ring(layer, Kit.quad(r.grow(9), look), GOLD, 5)
	var lean: float = minf(r.size.y * s.slant, 40.0)
	var tag_at := r.position + Vector2(lean + 14, 14)
	match tier:
		&"rare":
			tag(tag_at + Vector2(26, 0), "RARE", RARE, ink())
			gem(tag_at + Vector2(10, 12), 11)
		&"boss":
			tag(tag_at + Vector2(24, 0), "BOSS RELIC", BOSS, PAPER)
			skull(tag_at + Vector2(9, 9), 1.15)
		_:
			tag(tag_at, "COMMON", COMMON, ink())
	var mid := r.get_center().x
	var art: Texture2D = Kit.icon(c.relic)
	if art:
		layer.draw_texture_rect(art, Rect2(mid - 8 - 84, r.position.y + 44, 168, 168), false)
	var face: Texture2D = null if info.get("generic", false) else head(c.relic)
	if face:
		layer.draw_texture_rect(face, Rect2(r.end.x - 66, r.position.y + 10, 54, 54), false)
	var y := r.position.y + 232
	var title := String(info.name).to_upper()
	var size := 26.0 if title.length() <= 14 else 20.0
	size = minf(size, size * (r.size.x - 30) / Kit.cut_width(title, size, s.cut))
	Kit.cut(layer, title, Vector2(mid - 10, y), size, GOLD, 0, look, ink())
	var whose := "For anyone" if info.get("generic", false) else "%s's keepsake" % Roster.find(c.relic).display_name
	Kit.text(layer, "A boss relic: strong, with a catch" if tier == &"boss" else whose, Vector2(mid - 10, y + 30), 14, RED_TEXT if tier == &"boss" else s.glow, 0, .1)
	var x := r.position.x + 22
	y = para(info.pitch, Vector2(x, y + 64), r.size.x - 48, 16, PAPER)
	if info.has("bad"):
		para(info.bad, Vector2(x, y), r.size.x - 48, 16, RED_TEXT)
	var strip := Rect2(r.position.x + 12, r.end.y - 92, r.size.x - 30, 50)
	layer.draw_rect(strip, Color(s.deep, .55))
	layer.draw_rect(Rect2(strip.position, Vector2(strip.size.x, 2)), Color(frame_col, .6))
	var tag: Dictionary = price(c)
	Kit.text(layer, "COST", Vector2(strip.position.x + 12, strip.position.y + 16), 12, frame_col if tier != &"common" else s.glow, -1, .1)
	var fit := 15
	while fit > 12 and Kit.measure(tag.text, fit) > strip.size.x - 22:
		fit -= 1
	Kit.text(layer, tag.text, Vector2(strip.position.x + 12, strip.position.y + 36), fit, s.glow if tag.kind == "free" else PAPER, -1, .08)
	var when := "For the whole run."
	match info.get("active", &""):
		&"match": when = "%s in a match. Once per match." % Keys.label("relic", pad)
		&"offer": when = "%s after a match, once each time." % Keys.label("relic", pad)
		&"run": when = "%s between matches. Once per run." % Keys.label("relic", pad)
	Kit.text(layer, when, Vector2(x, r.end.y - 22), 12, s.edge, -1, .1)

## The little rarity tag at the top of a relic card.
func tag(at: Vector2, label: String, col: Color, text_col: Color) -> float:
	var w: float = Kit.measure(label, 13) + 22
	Kit.plate(layer, Rect2(at, Vector2(w, 24)), col, look, 2)
	Kit.text(layer, label, at + Vector2(w * .5 + 2, 12), 13, text_col, 0, .1)
	return w

## A small cut gem: the mark of a rare relic.
func gem(at: Vector2, r: float):
	var pts := PackedVector2Array([at + Vector2(-r, -r * .35), at + Vector2(-r * .5, -r * .8), at + Vector2(r * .5, -r * .8), at + Vector2(r, -r * .35), at + Vector2(0, r)])
	var fat := PackedVector2Array()
	for p in pts:
		fat.append(p + (p - at).normalized() * 4)
	layer.draw_colored_polygon(fat, ink())
	layer.draw_colored_polygon(pts, RARE)
	layer.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], at + Vector2(-r * .2, -r * .35)]), Color("b8fff6"))
	layer.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * .2, -r * .35), pts[1], pts[2], at + Vector2(r * .3, -r * .35)]), Color("e6fffb"))
	layer.draw_colored_polygon(PackedVector2Array([at + Vector2(r * .3, -r * .35), pts[3], pts[4]]), RARE_DEEP)
	layer.draw_colored_polygon(PackedVector2Array([pts[0], at + Vector2(r * .3, -r * .35), pts[4]]), Color("2fb5b0"))

## Two curved horns on the top corners of the card: the mark of a boss relic.
func horns(quad: PackedVector2Array):
	var n := 14
	for side in [-1, 1]:
		var base: Vector2 = (quad[0] if side < 0 else quad[1]) + Vector2(-side * 46, 2)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var spine := PackedVector2Array()
		for k in n + 1:
			var t := float(k) / n
			var c := base + Vector2(side * 30 * t * t, -48 * t + 6 * t * t * t)
			var nrm: Vector2 = Vector2(side * 60 * t, -48 + 18 * t * t).normalized().orthogonal()
			var w := 13.0 * (1.0 - t) + .6
			left.append(c - nrm * w)
			right.append(c + nrm * w)
			spine.append(c)
		var back := right.duplicate()
		right.reverse()
		var horn := left + right
		var mid := base + Vector2(side * 8, -18)
		var fat := PackedVector2Array()
		for p in horn:
			fat.append(p + (p - mid).normalized() * 4)
		layer.draw_colored_polygon(fat, ink())
		layer.draw_colored_polygon(horn, BONE)
		var shade := spine.duplicate() # the inner half of the horn, a shade darker
		var edge: PackedVector2Array = back if side > 0 else left.duplicate()
		edge.reverse()
		shade.append_array(edge)
		layer.draw_colored_polygon(shade, Color("cdb48a"))
		for k in [3, 6, 9]: # ridges
			var t := float(k) / n
			var nrm: Vector2 = Vector2(side * 60 * t, -48 + 18 * t * t).normalized().orthogonal()
			var w := 13.0 * (1.0 - t)
			layer.draw_line(spine[k] + nrm * w, spine[k] - nrm * w, Color(ink(), .7), 2)

## A little skull: the mark of a boss relic.
func skull(at: Vector2, k: float):
	layer.draw_circle(at, 9 * k + 2.5, ink(), true, -1, true)
	layer.draw_rect(Rect2(at + Vector2(-5.5, 4) * k - Vector2(2.5, 0), Vector2(11 * k + 5, 8 * k + 2.5)), ink())
	layer.draw_circle(at, 9 * k, BONE, true, -1, true)
	layer.draw_rect(Rect2(at + Vector2(-5.5, 4) * k, Vector2(11 * k, 7 * k)), BONE)
	layer.draw_circle(at + Vector2(-3.4, 0) * k, 2.6 * k, ink(), true, -1, true)
	layer.draw_circle(at + Vector2(3.4, 0) * k, 2.6 * k, ink(), true, -1, true)
	for dx in [-2.5, 0.0, 2.5]:
		layer.draw_line(at + Vector2(dx, 7) * k, at + Vector2(dx, 11) * k, ink(), 1.2 * k)

## Nothing but the scene to look at yet: the chest is shut, the tent has not said what it wants.
func scene_only() -> bool:
	return place.on() and room == "chest" and place.phase != "after"

## The physio's note: what is wrong before, what came back after.
func paint_care(s: Dictionary):
	var c: Dictionary = card()
	var fixed: bool = place.phase == "after"
	var r := Rect2(850, 128, 390, 252)
	var x := r.position.x + 36
	Kit.plate(layer, r, s.panel, look, 4, Color("8ee870") if fixed else (GOLD if kind() == "camp" else Kit.tint(look, "away")))
	if kind() == "camp":
		var gain := "+%d %% speed" % roundi(Stats.step_of(c.stat, c.rarity) * 100)
		Kit.cut(layer, "LOOSE AS SPAGHETTI!" if fixed else "NOBODY IS HURT", Vector2(x, r.position.y + 48), 28, PAPER, -1, look, ink())
		Kit.text(layer, gain, Vector2(x, r.position.y + 112), 30, Color("8ee870") if fixed else GOLD, -1, s.slant, 2)
		para("for every outfield player." if fixed else "So it is a massage. For every outfield player, one at a time.", Vector2(x, r.position.y + 156), 310, 17, PAPER)
		return
	var name: String = Roster.find(c.who).display_name
	var what := "%d %% %s" % [roundi(c.amount * 100), String(Stats.STATS[c.stat].name).to_lower()]
	Kit.cut(layer, "GOOD AS NEW!" if fixed else name.to_upper() + " IS HURT", Vector2(x, r.position.y + 48), minf(32, 32 * 320 / Kit.cut_width(name.to_upper() + " IS HURT", 32, s.cut)), PAPER, -1, look, ink(), maxf(0, 1 - place.t / .5) * .4 if fixed else 0.0)
	Kit.text(layer, ("+%s" if fixed else "-%s") % what, Vector2(x, r.position.y + 112), 26, Color("8ee870") if fixed else RED_TEXT, -1, s.slant, 2)
	var left: int = run.injuries.size() - (0 if treated or not fixed else 1)
	para("%s has it back." % name if fixed else "The worst injury in the team. This will hurt a bit.", Vector2(x, r.position.y + 156), 310, 17, PAPER)
	if fixed and left > 0:
		Kit.text(layer, "Still carrying: %d." % left, Vector2(x, r.end.y - 30), 14, s.glow, -1, .1)

## The village: a sign over each stall, and on the wall below what the one you stand at sells.
func paint_square(s: Dictionary):
	for i in cards.size():
		var here := i == pick
		var sign_at := Rect2(place.stall_x(i) - 128, 104, 256, 36)
		Kit.plate(layer, sign_at, s.deep, look, 3, GOLD if here else s.edge)
		Kit.text(layer, Run.STALLS[cards[i].stall], sign_at.get_center(), 17, GOLD if here else s.glow, 0, s.slant, 2)
	var c: Dictionary = card()
	var r := Rect2(40, 474, 1196, 80)
	Kit.plate(layer, r, s.panel, look, 4, GOLD)
	var x := r.position.x + 30
	var y := r.position.y
	match c.kind:
		"transfer":
			Kit.cut(layer, "SIGN ONE OF THESE", Vector2(x, y + 25), 24, PAPER, -1, look, ink())
			Kit.text(layer, "For anyone but the captain and the keeper. Their upgrades leave with them.", Vector2(x, y + 61), 15, PAPER, -1, .1)
			for k in c.players.size():
				var face := head(c.players[k])
				if face:
					layer.draw_texture_rect(face, Rect2(r.end.x - 330 + k * 100, y - 14, 98, 98), false)
		"mystery":
			Kit.cut(layer, "WHAT IS IN THERE?", Vector2(x, y + 25), 24, PAPER, -1, look, ink())
			Kit.text(layer, "Pick who goes in. They come out with a legendary card, or a curse. Fortune favours you, slightly.", Vector2(x, y + 61), 15, PAPER, -1, .1)
		"camp":
			Kit.cut(layer, "TEAM TALK", Vector2(x, y + 25), 24, PAPER, -1, look, ink())
			Kit.text(layer, "For every outfield player. Small, but for everyone.", Vector2(x, y + 61), 15, PAPER, -1, .1)
		"lab":
			Kit.cut(layer, "DRINK THIS", Vector2(x, y + 25), 24, PAPER, -1, look, ink())
			Kit.text(layer, "For one player. There is a side effect, for the same player.", Vector2(x, y + 61), 15, PAPER, -1, .1)
			Kit.text(layer, "-%d %% %s" % [roundi(Stats.step_of(c.curse, &"rare") * 100), String(Stats.STATS[c.curse].name).to_lower()], Vector2(r.end.x - 34, y + 57), 19, RED_TEXT, 1, s.slant, 2)
		_:
			Kit.cut(layer, "EXTRA TRAINING", Vector2(x, y + 25), 24, PAPER, -1, look, ink())
			Kit.text(layer, "For one player. %s" % Upgrades.BLURB[c.stat], Vector2(x, y + 61), 15, PAPER, -1, .1)
	if c.kind in ["star", "camp", "lab"]:
		var stat: Dictionary = Stats.STATS[c.stat]
		var gain := ("-%d %% cooldown" if stat.get("haste", false) else "+%d %% " + String(stat.name).to_lower()) % roundi(Stats.step_of(c.stat, c.rarity) * 100)
		Kit.text(layer, gain, Vector2(r.end.x - 34, y + (27 if c.kind == "lab" else 40)), 26, SHADE[c.rarity] if c.rarity != &"common" else GOLD, 1, s.slant, 2)

## Who came out of the tunnel, and why it is worth it.
func paint_gate(s: Dictionary):
	var foe: Dictionary = run.opponent()
	var r := Rect2(40, 112, 500, 158)
	Kit.plate(layer, r, s.panel, look, 4, Kit.tint(look, "away"))
	var name: String = foe.name.to_upper()
	Kit.cut(layer, name, Vector2(76, 156), minf(38, 38 * 420 / Kit.cut_width(name, 38, s.cut)), PAPER, -1, look, ink(), maxf(0, 1 - fresh / .5) * .4)
	Kit.text(layer, Philosophies.find(foe.style).name + (". And they are on fire." if foe.get("burning", false) else ""), Vector2(76, 200), 18, s.glow, -1, .1)
	Kit.text(layer, "Win it and a rare relic is yours.", Vector2(72, 238), 18, GOLD, -1, s.slant, 2)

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
