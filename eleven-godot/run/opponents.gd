extends RefCounted
## Who you play in a run. The first match of every run draws from a gentle pool, so game one
## is a warm-up and not a fight. Then normal teams, and from match 5 the hard ones.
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
const POOLS := {
	"easy": {"teams": EASY, "cpu": {"pace": .94, "cpu_wait": 1.6, "cpu_think": 1.35, "cpu_aim": .75, "cpu_reflex": .8}},
	"normal": {"teams": NORMAL, "cpu": {}},
	"hard": {"teams": HARD, "cpu": {"pace": 1.03, "cpu_wait": .8, "cpu_think": .85, "cpu_reflex": 1.15}},
}

static func pool(match_no: int) -> String:
	if match_no <= 1:
		return "easy"
	return "normal" if match_no < 5 else "hard"

## The opponent for match number match_no (1 is the first) of the run with this seed.
## Same seed, same opponents, so friends in a lobby meet the same teams.
static func pick(seed: int, match_no: int) -> Dictionary:
	var name := pool(match_no)
	var teams: Array = POOLS[name].teams
	var dice := Draft.dice(seed, "opponent%d" % match_no)
	var team: Dictionary = teams[dice.randi_range(0, teams.size() - 1)].duplicate()
	if team.style == &"":
		team.style = Philosophies.FIRST[dice.randi_range(0, Philosophies.FIRST.size() - 1)]
	team.pool = name
	team.cpu = POOLS[name].cpu
	return team
