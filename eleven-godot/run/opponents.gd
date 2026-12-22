extends RefCounted
## Who you play in a season of six: a warm-up, a normal team and a derby, then the winter
## transfer window, then two hard teams and the final. The first match of every run draws
## from a gentle pool, so game one is a warm-up and not a fight.
## "short" fits the scoreboard. A pool's "cpu" rules use the same keys as run/difficulty.gd and stack with the mode.
const Draft = preload("res://run/draft.gd")
const Philosophies = preload("res://run/philosophies.gd")

const EASY := [
	{"name": "Pub Legends", "short": "LEGENDS", "squad": [&"moth", &"king", &"inky", &"hound", &"bucket"], "style": &"sunday_league"},
	{"name": "Allotment Rovers", "short": "ROVERS", "squad": [&"hound", &"moth", &"king", &"skull", &"bucket"], "style": &"sunday_league"},
	{"name": "The Dozers", "short": "DOZERS", "squad": [&"troll", &"moth", &"hound", &"inky", &"yeti"], "style": &"counter_punch"},
]
const NORMAL := [
	{"name": "The Heat", "short": "HEAT", "plan": &"hunters", "squad": [&"skull", &"hound", &"moth", &"chilli", &"yeti"], "style": &""},
	{"name": "Granite Town", "short": "GRANITE", "plan": &"doors", "squad": [&"troll", &"troll", &"chilli", &"skull", &"yeti"], "style": &"bruisers"},
	{"name": "Short Passers", "short": "PASSERS", "plan": &"quick", "squad": [&"inky", &"gull", &"moth", &"king", &"bucket"], "style": &"tiki_taka"},
]
const HARD := [
	{"name": "Full Chaos", "short": "CHAOS", "plan": &"hunters", "squad": [&"chilli", &"gull", &"skull", &"troll", &"yeti"], "style": &"gadget_fc"},
	{"name": "The Night Shift", "short": "NIGHT", "plan": &"sharp", "squad": [&"skull", &"hound", &"chilli", &"gull", &"yeti"], "style": &"counter_punch"},
	# The quickest legs in the league, passing it about before you can turn round.
	{"name": "Rush Hour", "short": "RUSH", "plan": &"quick", "squad": [&"gull", &"skull", &"king", &"moth", &"bucket"], "style": &"tiki_taka"},
	# Two trolls and a chilli: every tackle puts you on the grass for a while.
	{"name": "Wrecking Crew", "short": "WRECK", "plan": &"hunters", "squad": [&"troll", &"troll", &"chilli", &"hound", &"yeti"], "style": &"bruisers"},
	# Long tongues and long arms in front of the Yeti. Getting a shot off is the hard part.
	{"name": "Brick Wall United", "short": "WALL", "plan": &"doors", "squad": [&"hound", &"chameleon", &"inky", &"troll", &"yeti"], "style": &"counter_punch"},
]
## The final is always against a boss, who brings a pitch of their own (run/harbour.gd).
const BOSSES := [
	{"name": "Gull Harbour Crew", "short": "HARBOUR", "plan": &"boss", "squad": [&"docker", &"docker", &"docker", &"docker", &"bucket"], "style": &"counter_punch", "boss": true,
		"tricks": ["Seagulls from the docks. They win every high ball.", "They hunt the ball in pairs: pass early, on the ground.", "Their keeper learns your favourite corner. Mix it up.", "It is their quay, and it changes twice."]},
]
## What a team is good at, from match 2 on. You are told before the match, with the way round it.
## The "cpu" rules are for match 5 and the final; GROWS says how much of them there is before that.
const PLANS := {
	&"hunters": {"name": "Hunters", "line": "Two of them go for the ball at once.", "beat": "Pass before they arrive: someone is free.",
		"cpu": {"cpu_press": 2.0, "cpu_wait": .85}},
	&"doors": {"name": "Closed Doors", "line": "They stand in the way of your passes.", "beat": "Run with the ball yourself.",
		"cpu": {"cpu_mark": 2.0, "cpu_wait": .7, "cpu_reflex": 1.15}},
	&"sharp": {"name": "Sharpshooters", "line": "Their shots are hard, and come from further out.", "beat": "Close them down early.",
		"cpu": {"cpu_range": 1.1, "cpu_shot": 1.5, "cpu_think": .85}},
	&"quick": {"name": "One Touch", "line": "The ball never rests with anyone.", "beat": "Wait for the pass and cut it out.",
		"cpu": {"cpu_think": .65}},
	&"boss": {"name": "Ready for you", "line": "They hunt in pairs, and the keeper learns your favourite corner.", "beat": "Pass early, and mix up your shots.",
		"cpu": {"cpu_press": 2.0, "cpu_mark": 1.6, "cpu_watch": 2.0, "cpu_think": .65, "cpu_wait": .8}},
}
const GROWS := {2: .5, 3: .7, 4: .85}

static func plan(team: Dictionary) -> Dictionary:
	return PLANS.get(team.get("plan", &""), {})

## The rules of a team's plan in match match_no. much: how much of it the heat lets them play.
static func plan_cpu(team: Dictionary, match_no: int, much := 1.0) -> Dictionary:
	var out := {}
	var cpu: Dictionary = plan(team).get("cpu", {})
	for key in cpu:
		out[key] = lerpf(1.0, cpu[key], GROWS.get(match_no, 1.0) * much)
	return out

const POOLS := {
	"easy": {"teams": EASY, "cpu": {"pace": .86, "cpu_aim": .55, "cpu_reflex": .6}},
	"normal": {"teams": NORMAL, "cpu": {}},
	"derby": {"teams": NORMAL, "cpu": {"pace": 1.02, "cpu_wait": .9, "cpu_think": .9, "cpu_reflex": 1.05}},
	"hard": {"teams": HARD, "cpu": {"pace": 1.05, "cpu_wait": .75, "cpu_think": .8, "cpu_reflex": 1.2}},
	# Four of one kind is strong already: the boss gets its edge from the crew and the quay, not from extra pace.
	"final": {"teams": BOSSES, "cpu": {"cpu_lob": 1.4, "cpu_reflex": 1.3}},
}

## A tough match on the season map (see run/map.gd and Run.tough): a team from the hard pool, for this
## match only. Where the main road is hard already, they are sharper still.
static func back_road(seed: int, match_no: int) -> Dictionary:
	var dice := Draft.dice(seed, "back%d" % match_no)
	var team: Dictionary = _in_turn(seed, "hard", "back%d" % match_no).duplicate()
	if team.style == &"":
		team.style = Draft.pick(Philosophies.FIRST, dice)
	team.pool = "back"
	team.cpu = POOLS.hard.cpu.duplicate()
	if pool(match_no) == "hard":
		for key in {"pace": 1.03, "cpu_reflex": 1.1, "cpu_wait": .9}:
			team.cpu[key] = team.cpu.get(key, 1.0) * {"pace": 1.03, "cpu_reflex": 1.1, "cpu_wait": .9}[key]
	return team

## Every slot a pool fills in one run, in order. A run shuffles each pool once and deals the
## teams out down this list, so nobody turns up twice while the pool has a team to spare.
## The derby draws from the normal pool, so it takes the normal pool's second team. The tough
## matches on the map (matches 2, 4 and 5, see run/map.gd) take hard teams after the two planned ones.
const SLOTS := {
	"easy": ["opponent1"],
	"normal": ["opponent2", "opponent3"],
	"hard": ["opponent4", "opponent5", "back2", "back4", "back5"],
	"final": ["opponent6"],
}
const SHARES := {"derby": "normal"}

## The team dealt to this slot of the run: the pool shuffled once with the run's seed, and the
## slot's place in SLOTS. A slot the list does not know, or more slots than teams, wraps round.
static func _in_turn(seed: int, pool_name: String, slot: String) -> Dictionary:
	var shared: String = SHARES.get(pool_name, pool_name)
	var teams: Array = POOLS[pool_name].teams
	var order := Draft.shuffled(teams, Draft.dice(seed, "pool_" + shared))
	var place: int = SLOTS.get(shared, []).find(slot)
	if place < 0:
		place = hash([seed, slot])
	return order[posmod(place, order.size())]

## Their most dangerous outfield player, to warn you before the match: the quickest and
## hardest-hitting, with the shortest wait for a special. The first one listed wins a tie.
static func star(team: Dictionary) -> StringName:
	var Roster = load("res://characters/roster.gd")
	var best := &""
	var most := -INF
	for id in team.squad.slice(0, 4):
		var c = Roster.find(id)
		var threat: float = c.speed / 8.5 + c.shot + c.air * .5 + (2.0 / c.cooldown if c.cooldown > 0 else 0.0)
		if threat > most:
			most = threat
			best = id
	return best

static func pool(match_no: int) -> String:
	match match_no:
		1: return "easy"
		2: return "normal"
		3: return "derby"
		4, 5: return "hard"
	return "final"

## The opponent for match number match_no (1 is the first) of the run with this seed.
## Same seed, same opponents, so friends in a lobby meet the same teams.
static func pick(seed: int, match_no: int) -> Dictionary:
	var name := pool(match_no)
	var dice := Draft.dice(seed, "opponent%d" % match_no)
	var team: Dictionary = _in_turn(seed, name, "opponent%d" % match_no).duplicate()
	if team.style == &"":
		team.style = Draft.pick(Philosophies.FIRST, dice)
	team.pool = name
	team.cpu = POOLS[name].cpu
	return team
