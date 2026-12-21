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
	{"name": "The Heat", "short": "HEAT", "squad": [&"skull", &"hound", &"moth", &"chilli", &"yeti"], "style": &""},
	{"name": "Granite Town", "short": "GRANITE", "squad": [&"troll", &"troll", &"chilli", &"skull", &"yeti"], "style": &"bruisers"},
	{"name": "Short Passers", "short": "PASSERS", "squad": [&"inky", &"gull", &"moth", &"king", &"bucket"], "style": &"tiki_taka"},
]
const HARD := [
	{"name": "Full Chaos", "short": "CHAOS", "squad": [&"chilli", &"gull", &"skull", &"troll", &"yeti"], "style": &"gadget_fc"},
	{"name": "The Night Shift", "short": "NIGHT", "squad": [&"skull", &"hound", &"chilli", &"gull", &"yeti"], "style": &"counter_punch"},
]
## The final is always against a boss, who brings a pitch of their own (run/harbour.gd).
const BOSSES := [
	{"name": "Gull Harbour Crew", "short": "HARBOUR", "squad": [&"docker", &"docker", &"docker", &"docker", &"bucket"], "style": &"counter_punch", "boss": true,
		"tricks": ["Seagulls from the docks. They win every high ball.", "Keep it on the ground, and mark them when they cross.", "It is their quay, and it changes twice."]},
]
const POOLS := {
	"easy": {"teams": EASY, "cpu": {"pace": .94, "cpu_wait": 1.6, "cpu_think": 1.35, "cpu_aim": .75, "cpu_reflex": .8}},
	"normal": {"teams": NORMAL, "cpu": {}},
	"derby": {"teams": NORMAL, "cpu": {"pace": 1.02, "cpu_wait": .9, "cpu_think": .9, "cpu_reflex": 1.05}},
	"hard": {"teams": HARD, "cpu": {"pace": 1.05, "cpu_wait": .75, "cpu_think": .8, "cpu_reflex": 1.2}},
	# Four of one kind is strong already: the boss gets its edge from the crew and the quay, not from extra pace.
	"final": {"teams": BOSSES, "cpu": {"cpu_lob": 1.4, "cpu_reflex": 1.3}},
}

## The back road, in a solo run (see Run.road_offer): a team from the hard pool, for this
## match only. Where the main road is hard already, they are sharper still.
static func back_road(seed: int, match_no: int) -> Dictionary:
	var dice := Draft.dice(seed, "back%d" % match_no)
	var team: Dictionary = Draft.pick(HARD, dice).duplicate()
	if team.style == &"":
		team.style = Draft.pick(Philosophies.FIRST, dice)
	team.pool = "back"
	team.cpu = POOLS.hard.cpu.duplicate()
	if pool(match_no) == "hard":
		for key in {"pace": 1.03, "cpu_reflex": 1.1, "cpu_wait": .9}:
			team.cpu[key] = team.cpu.get(key, 1.0) * {"pace": 1.03, "cpu_reflex": 1.1, "cpu_wait": .9}[key]
	return team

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
	var teams: Array = POOLS[name].teams
	var dice := Draft.dice(seed, "opponent%d" % match_no)
	var team: Dictionary = Draft.pick(teams, dice).duplicate()
	if team.style == &"":
		team.style = Draft.pick(Philosophies.FIRST, dice)
	team.pool = name
	team.cpu = POOLS[name].cpu
	return team
