extends RefCounted
## One run: the squad you drafted, the matches so far and every upgrade. Plain data, so it
## can be saved or sent over a network later. A season of three acts of four matches and a final, each on a ground of
## its own with a boss at the end; the last boss is the final (see run/opponents.gd). After a
## boss comes the transfer window, and a relic if you did not lose. Solo: you
## walk the season map (run/map.gd) and have a few lives (Baby 3, Normal 2, Hardcore 1): a loss
## costs one and the run goes on, at none it is over. In a multiplayer season a loss is part of
## the game, since only the table at the end counts. A draw never ends a run.
## Every match you win or draw is followed by a free upgrade.
const Loadout = preload("res://run/loadout.gd")
const Opponents = preload("res://run/opponents.gd")
const Difficulty = preload("res://run/difficulty.gd")
const Upgrades = preload("res://run/upgrades.gd")
const Stats = preload("res://run/stats.gd")
const Tricks = preload("res://run/tricks.gd")

const LENGTH := 13 # three acts of four, and the final nobody tells you about
const HALF := 60.0 # s, two in a match. Level at the end: overtime, first goal wins
const Draft = preload("res://run/draft.gd")
const Heat = preload("res://run/heat.gd")
const Relics = preload("res://run/relics.gd")
const Weather = preload("res://run/weather.gd")
const Venues = preload("res://run/venues.gd")
const Roster = preload("res://characters/roster.gd")
const Map = preload("res://run/map.gd")
const ACT := Venues.ACT # matches in an act
const LIVES := [3, 2, 1] # Baby, Normal, Hardcore
## A burning tough match (Heat 3 and up, see run/map.gd): sharper still, and worth more.
const BURN := {"pace": 1.04, "cpu_reflex": 1.15, "cpu_aim": 1.1}
## The final is the strongest team of the season, the same however you got there: to beat it
## you have to grow on the way (tough matches pay the best). Solo only.
const BOSS := {"pace": 1.16, "accel": 1.1, "cpu_aim": 1.5, "cpu_reflex": 1.45, "tackle_stun": 1.2}

var seed := 0
var squad: Array = []
var style := &"sunday_league"
var mode := 1
var match_no := 1
var solo := true
var heat := 0 # see run/heat.gd
var relics: Array = [] # see run/relics.gd: the captain's first, then those you pick
var relic_at := 0 # the match you last picked a boss's relic before
var window_at := 0 # the match the last transfer window came before
var village_at := -1 # the match the last village visit came before
var points := 0 # 3 for a win, 1 for a draw: the season table in multiplayer
var raw := {} # Upgrades.key(id, stat) -> raw bonus
var results: Array = [] # [goals for, goals against] per match
var elites := {} # solo only: match number -> "elite" or "burning", a tough match from the map
var at := -1 # solo only: the map node you stand on, -1 before the first floor
var route: Array = [] # the map nodes you went through, in order
var hurt := 0 # lives lost so far
var injuries: Array = [] # [upgrade key, amount] for every curse and trap, for the physio
var pending := "" # "elite" or "burning": a won tough match still owes its relic
var ambush := false # a mystery tent turned the next match into a tough one
var _map := {}
var _map_key := []
var foes: Array = [] # the name of the team each of those matches was against
var taken: Array = [] # [who, stat, rarity] of every upgrade card you took, oldest first (Run.cost)
var rabbit_used := false # Lucky Rabbit's Foot: the one replay of the run is gone
var replaying := false # the next match is a replay of one you lost
var rolled := -1 # Chewed Die: the match whose upgrade cards you rolled again
var extra_at := -1 # Rusty Trophy: the match whose extra upgrade you took
var tough_won := 0 # solo: tough matches won this season (for history and the bot)
var kit := {} # Spare Kit: match number -> the team you swapped in for it
var fresh := &"" # a relic this season just unlocked: it is among the next three you pick from
var tricks := {} # trick -> level, 1 or 2 ("Trick II"), see run/tricks.gd

func _init(new_seed := 0, new_squad: Array = [], new_style := &"sunday_league", new_mode := 1, new_heat := 0):
	seed = new_seed
	squad = new_squad.duplicate()
	style = new_style
	mode = new_mode
	heat = new_heat
	if not squad.is_empty() and Relics.TABLE.has(squad[0]):
		relics = [squad[0]]
	elif not squad.is_empty():
		relics = [Relics.keepsake(squad[0], seed)]

func opponent() -> Dictionary:
	return opponent_for(match_no)

## The team you meet in match n: the planned one, or a team from the hard pool when you
## walk into a tough match on the map.
func opponent_for(n: int) -> Dictionary:
	if kit.has(n) and kit[n].road == route_key(n):
		return kit[n].team
	if elites.has(n):
		return tough(n, elites[n] == "burning")
	return Opponents.pick(seed, n)

## A tough match: a hard team for match n (see Opponents.back_road), burning ones sharper still.
func tough(n: int, burning := false) -> Dictionary:
	var team := Opponents.back_road(seed, n)
	if burning:
		team.cpu = team.cpu.duplicate()
		for k in BURN:
			team.cpu[k] = team.cpu.get(k, 1.0) * BURN[k]
		team.burning = true
	return team

## Both teams for the next match, upgrades, opponent pool and difficulty applied.
func teams() -> Array:
	var foe := opponent()
	var home := Loadout.build(squad, style, Upgrades.mods(counted()) + Relics.mods(relics, weather()))
	var away := Loadout.build(foe.squad, foe.style)
	Difficulty.tune(away.rules, foe.cpu)
	if mode != Difficulty.Mode.BABY: # Baby Mode meets the plain teams
		Difficulty.tune(away.rules, Opponents.plan_cpu(foe, match_no, Heat.part(heat, "plan")))
	var warm_up: bool = foe.get("pool", "") == "easy"
	Difficulty.apply(mode, home, away, warm_up)
	if not warm_up:
		Heat.apply(heat, home, away)
	var sides := Relics.rules(relics)
	Difficulty.tune(home.rules, sides[0])
	Difficulty.tune(away.rules, sides[1])
	var scarves := Relics.spares(relics, weather())
	if Weather.apply(weather(), home, not scarves.is_empty()) == 0:
		for id in scarves: # nothing to shrug off: a little faster instead
			Difficulty.tune(home.rules, Relics.find(id).spared)
	Weather.apply(weather(), away)
	home.rules["venue"] = venue()
	var hooked := Relics.hooked(relics)
	if not hooked.is_empty(): # see run/relic_hooks.gd
		home.rules["relics"] = hooked
	if not tricks.is_empty(): # yours only, like the relics: the other side never has any
		home.rules["tricks"] = tricks.duplicate()
	if boss() and solo:
		var much := Heat.part(heat, "boss")
		for key in BOSS:
			Difficulty.tune(away.rules, {key: lerpf(1.0, BOSS[key], much)})
	if boss():
		away.rules["boss"] = {"seed": seed + (1 if replaying else 0)}
	return [home, away]

## Every upgrade and injury, as much as it counts (the Photocopier).
func counted() -> Dictionary:
	var x := Relics.copies(relics)
	if x == 1.0:
		return raw
	var out := {}
	for k in raw:
		out[k] = raw[k] * x
	return out

## Which act match n is in, 0 for the first.
func act(n := -1) -> int:
	return ((match_no if n < 0 else n) - 1) / ACT

## A new act begins with the coming match.
func new_act() -> bool:
	return match_no > 1 and (match_no - 1) % ACT == 0

## The coming match is against the boss of an act or the final: who leads them, else &"".
func leader() -> StringName:
	return opponent().get("leader", &"")

## "Match 3 of 12". The final is not counted before you are in it.
static func tally(n: int) -> String:
	return "The final" if n >= LENGTH else "Match %d of %d" % [n, LENGTH - 1]

## The boss of the last act: win and you are in the final, lose and you play them again.
func last_boss() -> bool:
	return match_no == LENGTH - 1

## The next opponent is a boss with a pitch of their own.
func boss() -> bool:
	return opponent().has("boss")

## The weather for the coming match (&"" for clear skies). Known one match ahead.
## The final is always clear: the boss's pitch is enough to keep an eye on.
func weather(n := -1) -> StringName:
	var all := Weather.season(seed, LENGTH)
	n = match_no if n < 0 else n
	if n >= LENGTH:
		return &""
	var w: StringName = all[n - 1] if n >= 1 and n <= all.size() else &""
	return Venues.sky(venue(n), w) # no rain on the moon

## The ground of the coming match, see run/venues.gd.
func venue(n := -1) -> StringName:
	n = match_no if n < 0 else n
	return Venues.season(seed, LENGTH)[n - 1] if n >= 1 and n <= LENGTH else Venues.HOME

## After the final whistle: "next", "life" (solo: lost, but a life is left, on to the map),
## "lost" (solo: no lives left) or "champions" (the season is played out).
func finish(score: Array) -> String:
	results.append(score.duplicate())
	foes.append(opponent().name)
	replaying = false
	points += 3 if score[0] > score[1] else (1 if score[0] == score[1] else 0)
	if no_second_chance() and score[0] < score[1]: # Rusty Trophy: no lives, no replays
		hurt += 1 if solo else 0
		return "lost"
	if solo and score[0] < score[1]:
		hurt += 1
		if lives() <= 0:
			return "lost"
		if match_no >= LENGTH:
			return "lost" # the final has no next floor
		return "life"
	if solo and score[0] > score[1] and elites.has(match_no):
		pending = elites[match_no]
		tough_won += 1
	if solo and score[0] > score[1] and leader() != &"": # beat an act's boss: a lost life comes back
		hurt = maxi(0, hurt - 1)
	if match_no >= LENGTH:
		return "champions"
	return "next"

## The upgrade after a match: three cards. With fewer than Tricks.FEW tricks the last one is
## always a trick (run/tricks.gd), after that only sometimes. A won tough match makes it Trick II.
func offer() -> Array:
	var dice: int = hash([seed, "die"]) if rolled == match_no else seed
	var out := Upgrades.offer(dice, match_no, squad, 0, boosted())
	var trick := Tricks.offer(dice, match_no, squad, tricks, boosted() != &"")
	if not trick.is_empty():
		out[2] = trick
	return out

## Chewed Die: the three cards after this match can still be rolled again.
func die_ready() -> bool:
	return &"chewed_die" in relics and rolled != match_no

func roll() -> bool:
	if not die_ready():
		return false
	rolled = match_no
	return true

## You won a tough match: the upgrade after it is Epic or better, Legendary after a burning one.
## Empty when the last match was not a won tough match.
func boosted() -> StringName:
	if not elites.has(match_no) or results.is_empty() or results[-1][0] <= results[-1][1]:
		return &""
	return &"legendary" if elites[match_no] == "burning" else &"epic"

## A loss with a life left: no upgrade, on to the next floor. The boss of the last act has to be
## beaten, so there you go again.
func skip():
	if not last_boss():
		match_no += 1

## Which way match n is played, for the Spare Kit: "main", or the tough match from the map.
func route_key(n: int) -> String:
	return elites.get(n, "main")

## --- Lives (solo) ---
func lives_max() -> int:
	return maxi(1, LIVES[clampi(mode, 0, LIVES.size() - 1)] + int(Heat.part(heat, "lives")))

func lives() -> int:
	return lives_max() - hurt

## --- The season map (solo only, see run/map.gd) ---
func map() -> Dictionary:
	var key := [seed, heat, LENGTH, ACT]
	if key != _map_key:
		_map = Map.make(seed, heat, LENGTH, ACT)
		_map_key = key
	return _map

func node(id := -2) -> Dictionary:
	id = at if id == -2 else id
	return map().nodes[id] if id >= 0 else {}

## The nodes you may walk to next.
func reachable() -> Array:
	if at < 0:
		return map().rows[0].duplicate()
	return node().next.duplicate()

## You stand on a match you have not played yet.
func match_pending() -> bool:
	return at >= 0 and Map.is_match(node().kind) and node().match == match_no

## Time to pick the next node: solo, and nothing left to do where you stand.
func map_due() -> bool:
	return solo and not match_pending() and not reachable().is_empty()

## Walk to node id (one of reachable()). Gives back what stands there.
func enter(id: int) -> StringName:
	assert(id in reachable())
	at = id
	route.append(id)
	var n := node()
	if n.kind == &"elite":
		elites[n.match] = "burning" if n.burning else "elite"
	elif n.kind == &"match" and ambush:
		elites[n.match] = "elite"
		ambush = false
	return n.kind

## The kind of every node on your route, for the history.
func route_kinds() -> Array:
	return route.map(func(id): return String(map().nodes[id].kind))

## Who waits on a match node, as the map shows it before you go.
func foe_at(id: int) -> Dictionary:
	var n := node(id)
	if n.kind == &"elite":
		return tough(n.match, n.burning)
	if elites.has(n.match):
		return opponent_for(n.match)
	return Opponents.pick(seed, n.match)

## --- Rewards ---
## A won tough match owes a relic, given after the upgrade.
func reward_due() -> bool:
	return pending != ""

## A relic found on the map (a chest, a tent): free. A boss's relic and a tough match's
## rare relic go through take_relic(), which pays.
func gain_relic(id: StringName):
	if id != &"" and not id in relics:
		relics.append(id)
	pending = ""

## The treasure chest before a boss: three relics, keep one. Different from the boss's own.
func chest_offer() -> Array:
	return Relics.offer(hash([seed, "chest", at]), squad, relics).map(func(id): return {"kind": "relic", "relic": id, "source": "chest"})

## The physio: treat the worst injury. With nothing to mend, a massage. It never gives a life back.
func physio_offer() -> Array:
	var out := []
	var worst := -1
	for i in injuries.size():
		if worst < 0 or injuries[i][1] > injuries[worst][1]:
			worst = i
	if worst >= 0:
		var parts: PackedStringArray = String(injuries[worst][0]).split("|")
		out.append({"kind": "treat", "injury": worst, "who": StringName(parts[0]), "stat": StringName(parts[1]), "amount": injuries[worst][1]})
	if out.is_empty():
		out.append({"kind": "camp", "stat": &"speed", "rarity": &"rare" if &"first_aid" in relics else &"common", "massage": true})
	return out

func treat(card: Dictionary):
	match card.kind:
		"heal":
			hurt = maxi(0, hurt - 1)
		"treat":
			var hurt_by: Array = injuries[card.injury]
			raw[hurt_by[0]] = raw.get(hurt_by[0], 0.0) + hurt_by[1]
			if is_zero_approx(raw[hurt_by[0]]):
				raw.erase(hurt_by[0])
			injuries.remove_at(card.injury)
			if &"first_aid" in relics and not injuries.is_empty(): # all of them, while we are here
				treat({"kind": "treat", "injury": 0})
		"camp":
			for who in squad.slice(0, squad.size() - 1):
				add(who, card.stat, card.rarity)

## --- The mystery tent: something happens, good or bad. Same for the same seed and node. ---
const TENT := [
	{"event": "gift", "odds": .25, "title": "A FAN'S GIFT", "line": "A fan hands over lucky boots."},
	{"event": "coach", "odds": .18, "title": "AN OLD COACH", "line": "An old coach runs a quick session."},
	{"event": "trap", "odds": .25, "title": "A POTHOLE!", "line": "Someone steps in a hole in the dark."},
	{"event": "ambush", "odds": .2, "title": "AN AMBUSH", "line": "A hard team heard where you are going."},
	{"event": "relic", "odds": .12, "title": "LOST PROPERTY", "line": "Something shiny under a bench."},
]

func tent_event() -> Dictionary:
	var dice := Draft.dice(seed, "tent%d" % at)
	var roll := dice.randf()
	var next_match := &""
	for r in range(node().row + 1, map().plan.size()):
		if Map.is_match(map().plan[r]):
			next_match = map().plan[r]
			break
	var ev: Dictionary = TENT[-1]
	for e in TENT:
		roll -= e.odds
		if roll <= 0:
			ev = e
			break
	if ev.event == "ambush" and next_match != &"match": # never a boss
		ev = TENT[0]
	var out := ev.duplicate()
	out.kind = "tent"
	out.who = squad[dice.randi() % (squad.size() - 1)]
	out.stat = Draft.pick([&"speed", &"shot_power"], dice)
	if ev.event == "relic":
		var found := Relics.offer(hash([seed, "tent", at]), squad, relics)
		if found.is_empty():
			out.merge(TENT[0], true)
		else:
			out.relic = found[0]
	return out

func tent(ev: Dictionary):
	match ev.event:
		"gift": add(ev.who, ev.stat, &"rare")
		"coach":
			for who in squad.slice(0, squad.size() - 1):
				add(who, &"speed", &"common")
		"trap": add(ev.who, ev.stat, &"rare", -1)
		"ambush": ambush = true
		"relic": gain_relic(ev.relic)

## Gives the card to one of your characters and moves on to the next match. A trick is for the
## whole team: id does not matter.
func take(card: Dictionary, id: StringName):
	if card.get("kind", "") == "trick":
		learn(card)
		match_no += 1
		return
	add(id, card.stat, card.rarity)
	taken.append([id, card.stat, card.rarity])
	match_no += 1

## A trick card: a new trick, or one you have goes up to II.
func learn(card: Dictionary):
	tricks[card.trick] = clampi(maxi(card.level, tricks.get(card.trick, 0) + 1), 1, Tricks.MAX)

## Raw bonus for one stat of one character. sign -1 is a curse.
func add(id: StringName, stat: StringName, rarity: StringName, sign := 1.0):
	var k := Upgrades.key(id, stat)
	raw[k] = raw.get(k, 0.0) + Stats.step_of(stat, rarity) * sign
	if sign < 0: # a curse or a trap: the physio can treat it
		injuries.append([k, Stats.step_of(stat, rarity) * -sign])

## --- The village: one activity between matches, from three open stalls ---
const STALLS := {
	&"training": "TRAINING GROUND", &"coach": "THE COACH'S BAR", &"lab": "LABORATORY",
	&"market": "TRANSFER MARKET", &"mystery": "MYSTERY TENT"}
const LUCK := .6 # the mystery tent's chance of a gift

## Three of the five stalls are open, with one offer each. Same for everyone with the same seed.
## training: a Rare card. coach: something small for every outfield player.
## lab: an Epic card with a curse on the same player. market: sign one of three.
## mystery: pick who, then a Legendary card or a curse.
func village_offer() -> Array:
	var dice := Draft.dice(seed, "village%d" % match_no)
	var open: Array = Draft.shuffled(STALLS.keys(), dice).slice(0, 3)
	var basic := [&"speed", &"shot_power"]
	var out := []
	for stall in open:
		var stat: StringName = Draft.pick(Upgrades.OFFERED, dice)
		match stall:
			&"training":
				out.append({"kind": "star", "stall": stall, "stat": stat, "rarity": &"rare"})
			&"coach":
				out.append({"kind": "camp", "stall": stall, "stat": Draft.pick(basic, dice), "rarity": &"common"})
			&"lab":
				var both: Array = Draft.shuffled(basic, dice)
				out.append({"kind": "lab", "stall": stall, "stat": both[0], "rarity": &"epic", "curse": both[1]})
			&"market":
				var free: Array = []
				for id in Draft.shuffled(Draft.outfield(), dice):
					if not id in squad:
						free.append(id)
				out.append({"kind": "transfer", "stall": stall, "players": free.slice(0, 3)})
			&"mystery":
				out.append({"kind": "mystery", "stall": stall, "stat": Draft.pick(basic, dice), "rarity": &"legendary", "gift": dice.randf() < LUCK})
	return out

## Takes a village offer. id: who gets it. out and new_id: the swap at the market.
func visit(card: Dictionary, id := &"", out := -1, new_id := &""):
	match card.kind:
		"star":
			add(id, card.stat, card.rarity)
			taken.append([id, card.stat, card.rarity])
		"camp":
			for who in squad.slice(0, squad.size() - 1):
				add(who, card.stat, card.rarity)
		"lab":
			add(id, card.stat, card.rarity)
			add(id, card.curse, &"rare", -1)
		"transfer":
			sign_up(new_id, out)
		"mystery":
			if card.gift:
				add(id, card.stat, &"legendary")
			else:
				add(id, card.stat, &"rare", -1)
	village_at = match_no

## After a boss you did not lose to, before the transfer window: pick one more relic.
func relic_due() -> bool:
	return new_act() and relic_at != match_no and (results.is_empty() or results[-1][0] >= results[-1][1])

func relic_offer() -> Array:
	var ids := Relics.offer(hash([seed, act()]), squad, relics)
	if fresh != &"" and not fresh in relics and not fresh in ids:
		var same := ids.find_custom(func(id): return Relics.rarity(id) == Relics.rarity(fresh))
		ids[maxi(0, same)] = fresh
	return ids.map(func(id): return {"kind": "relic", "relic": id})

## Takes a relic and pays what it costs (see cost()). Also for relics found elsewhere, like a
## rare_reward() after an elite win or in the mystery tent.
func take_relic(id: StringName):
	if not id in relics:
		pay(cost(id))
		relics.append(id)
	if new_act():
		relic_at = match_no

## The transfer window is open between two acts.
func window_due() -> bool:
	return new_act() and window_at != match_no and match_no < LENGTH

## Three ways to change the squad for the next act. Same for everyone with the same seed.
## transfer: sign one of three new players for someone (never the captain or the keeper).
## star: one Epic or Legendary upgrade. camp: every outfield player gets a little faster.
func window_offer() -> Array:
	var dice := Draft.dice(seed, "window%d" % act())
	var free: Array = []
	for id in Draft.shuffled(Draft.outfield(), dice):
		if not id in squad:
			free.append(id)
	var stat: StringName = Draft.pick(Upgrades.OFFERED, dice)
	return [
		{"kind": "transfer", "players": free.slice(0, 3)},
		{"kind": "star", "stat": stat, "rarity": &"legendary" if dice.randf() < .2 else &"epic"},
		{"kind": "camp", "stat": &"speed", "rarity": &"common"},
	]

## Sign new_id for the player in slot out. Upgrades on the one who leaves go with them.
func transfer(new_id: StringName, out: int):
	sign_up(new_id, out)
	window_at = match_no

func sign_up(new_id: StringName, out: int):
	assert(out > 0 and out < squad.size() - 1)
	var old: StringName = squad[out]
	for k in raw.keys():
		if k.begins_with(String(old) + "|"):
			raw.erase(k)
	squad[out] = new_id

## The star card, given without moving on to the next match.
func star(card: Dictionary, id: StringName):
	var k := Upgrades.key(id, card.stat)
	raw[k] = raw.get(k, 0.0) + Stats.step_of(card.stat, card.rarity)
	taken.append([id, card.stat, card.rarity])
	window_at = match_no

## Training camp: every outfield player gets the camp card.
func camp(card: Dictionary):
	for id in squad.slice(0, squad.size() - 1):
		var k := Upgrades.key(id, card.stat)
		raw[k] = raw.get(k, 0.0) + Stats.step_of(card.stat, card.rarity)
	window_at = match_no

func bonus(id: StringName, stat: StringName) -> float:
	return raw.get(Upgrades.key(id, stat), 0.0)

## --- Rare and boss relics: their price, and what they do between matches (run/relics.gd) ---

## Three rare relics you do not have (topped up with commons), e.g. for an elite win or the
## mystery tent. Same seed and match, same three.
func rare_reward() -> Array:
	return Relics.offer(hash([seed, match_no]), squad, relics, &"rare").map(func(id): return {"kind": "relic", "relic": id})

## What a relic costs, without money. common: nothing. rare: the last upgrade card you took that
## you still have ("Give up: Gull's Movement Speed upgrade"), free when you have none. boss: one
## of your three middle players leaves for a free player from the pool, picked by the seed.
## {"kind": "free" | "upgrade" | "swap", "text": what the card says, and what pay() needs}.
func cost(id: StringName) -> Dictionary:
	match Relics.rarity(id):
		&"rare":
			var last := last_upgrade()
			if last.is_empty():
				return {"kind": "free", "text": "Free: you have no upgrades yet"}
			var who: String = Roster.find(last[0]).display_name
			return {"kind": "upgrade", "up": last, "text": "Give up: %s's %s upgrade" % [who, Stats.STATS[last[1]].name]}
		&"boss":
			var dice := Draft.dice(seed, "boss_cost%d" % match_no)
			var out: int = 1 + dice.randi() % (squad.size() - 2)
			var free: Array = Draft.outfield().filter(func(c): return not c in squad)
			var new_id: StringName = Draft.pick(free, dice)
			return {"kind": "swap", "out": out, "in": new_id,
				"text": "%s leaves, %s joins" % [Roster.find(squad[out]).display_name, Roster.find(new_id).display_name]}
	return {"kind": "free", "text": "Free"}

## The newest upgrade card you took that is still on the squad: [who, stat, rarity], or [].
func last_upgrade() -> Array:
	for k in range(taken.size() - 1, -1, -1):
		var t: Array = taken[k]
		if t[0] in squad and bonus(t[0], t[1]) >= Stats.step_of(t[1], t[2]) - .0001:
			return t
	return []

func pay(price: Dictionary):
	match price.get("kind", "free"):
		"upgrade":
			var t: Array = price.up
			add(t[0], t[1], t[2], -1)
			if absf(bonus(t[0], t[1])) < .0001:
				raw.erase(Upgrades.key(t[0], t[1]))
			taken.erase(t)
		"swap":
			sign_up(price.in, price.out)

## Lucky Rabbit's Foot: you lost, and the foot can still play the match again.
func replay_due() -> bool:
	return &"rabbit_foot" in relics and not rabbit_used and not no_second_chance() \
		and not results.is_empty() and results[-1][0] < results[-1][1]

## The lost match never happened: the same team, the same weather, again (the final's quay rolls
## new dice). Call it right after finish() gave "lost".
func replay():
	results.pop_back()
	foes.pop_back()
	rabbit_used = true
	replaying = true
	if solo and hurt > 0: # the loss never happened, so neither did the life it cost
		hurt -= 1

## After a loss: replays the match when the foot allows it. true: play the same match again.
## Lives, or anything else that saves a run, should ask no_second_chance() first.
func second_chance() -> bool:
	if not replay_due():
		return false
	replay()
	return true

## Rusty Trophy: a loss ends the run at once, whatever would have saved it.
func no_second_chance() -> bool:
	return &"rusty_trophy" in relics

## Rusty Trophy: one more upgrade after a win, once per match.
func extra_due() -> bool:
	return &"rusty_trophy" in relics and not results.is_empty() and results[-1][0] > results[-1][1] \
		and extra_at != results.size()

func extra_offer() -> Array:
	return Upgrades.offer(hash([seed, "trophy"]), results.size(), squad, 0)

## The extra card: given without moving on to the next match.
func take_extra(card: Dictionary, id: StringName):
	add(id, card.stat, card.rarity)
	taken.append([id, card.stat, card.rarity])
	extra_at = results.size()

## Spare Kit: still unused, and the team in match n can be swapped.
func kit_ready(n: int) -> bool:
	return &"spare_kit" in relics and kit.is_empty() and n <= LENGTH and not swap_for(n).is_empty()

## Another team of the same ground for match n, never one you met already or one on your
## planned road: {} if none (a boss never swaps).
func swap_for(n: int) -> Dictionary:
	var now := opponent_for(n)
	if now.has("leader"):
		return {}
	var planned := range(1, LENGTH + 1).map(func(k): return Opponents.pick(seed, k).name)
	var others: Array = Opponents.locals(seed, n).filter(func(t): return t.name != now.name and not t.name in foes and not t.name in planned)
	if others.is_empty():
		return {}
	var team: Dictionary = Draft.pick(others, Draft.dice(seed, "kit%d" % n)).duplicate()
	team.pool = now.pool
	team.cpu = now.cpu
	return team

## Uses the Spare Kit on match n. false when it can't.
func use_kit(n: int) -> bool:
	if not kit_ready(n):
		return false
	kit[n] = {"road": route_key(n), "team": swap_for(n)}
	return true
