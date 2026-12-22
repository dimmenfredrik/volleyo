extends RefCounted
## Who you play in a season: three acts of four matches, each against teams that belong on the
## act's ground (run/venues.gd) and ending with the boss of that ground. Then, when you think you
## have won, the final on the quay: nothing on the map or the screens tells you about it before. The first match of every run is gentle, a warm-up.
## "short" fits the scoreboard. "cpu" rules use the same keys as run/difficulty.gd and stack with the mode.
const Draft = preload("res://run/draft.gd")
const Philosophies = preload("res://run/philosophies.gd")
const Venues = preload("res://run/venues.gd")

## The teams of each ground, and its boss. Bandit lives on the rooftop and Zorb on the moon: four
## of the six teams there have them, so you always meet one. A run shuffles the six teams once: three are on the
## planned road and three are the tough matches of that act, so nobody turns up twice.
## A boss has a "leader" (the face on the map), "tricks" and a way to "beat" them, and maybe
## "own": what makes them a little stronger or weaker than SEASON says, to keep a pair even.
const GROUNDS := {
	&"dunes": {"teams": [
		{"name": "Caravan Rovers", "short": "CARAVAN", "plan": &"hunters", "squad": [&"hound", &"king", &"chameleon", &"skull", &"bucket"], "style": &"counter_punch"},
		{"name": "The Mirages", "short": "MIRAGES", "plan": &"quick", "squad": [&"platypus", &"moth", &"gull", &"inky", &"bucket"], "style": &"tiki_taka"},
		{"name": "Dust Devils", "short": "DEVILS", "plan": &"sharp", "squad": [&"skull", &"chilli", &"gull", &"hound", &"bucket"], "style": &"gadget_fc"},
		{"name": "Pyramid Builders", "short": "PYRAMID", "plan": &"doors", "squad": [&"troll", &"chameleon", &"skull", &"troll", &"bucket"], "style": &"bruisers"},
		{"name": "Oasis Athletic", "short": "OASIS", "plan": &"quick", "squad": [&"king", &"inky", &"platypus", &"gull", &"bucket"], "style": &"tiki_taka"},
		{"name": "The Sandstorm", "short": "STORM", "plan": &"hunters", "squad": [&"hound", &"chilli", &"moth", &"troll", &"bucket"], "style": &"sunday_league"},
	], "boss": {"name": "Thorn City", "short": "THORNS", "plan": &"doors", "squad": [&"chameleon", &"hound", &"chilli", &"skull", &"spike"], "style": &"counter_punch", "leader": &"spike", "own": {"pace": .95, "cpu_aim": .8},
		"tricks": ["Spike is in goal, and the ball sticks to him.", "There is never a rebound off his spikes.", "The others stand in the way of your passes."],
		"beat": "Spike is slow on his feet. Pull him to one side, then shoot at the other."}},
	&"bog": {"teams": [
		{"name": "Allotment Rovers", "short": "ROVERS", "plan": &"hunters", "squad": [&"hound", &"moth", &"king", &"skull", &"bucket"], "style": &"sunday_league"},
		{"name": "The Croakers", "short": "CROAKERS", "plan": &"quick", "squad": [&"king", &"inky", &"king", &"moth", &"bucket"], "style": &"tiki_taka"},
		{"name": "Mud Wrestlers", "short": "MUD", "plan": &"hunters", "squad": [&"troll", &"hound", &"chilli", &"troll", &"yeti"], "style": &"bruisers"},
		{"name": "Night Fishers", "short": "FISHERS", "plan": &"doors", "squad": [&"inky", &"platypus", &"inky", &"moth", &"bucket"], "style": &"counter_punch"},
		{"name": "Toadstool Town", "short": "TOADS", "plan": &"sharp", "squad": [&"chilli", &"king", &"skull", &"platypus", &"bucket"], "style": &"gadget_fc"},
		{"name": "Wet Socks FC", "short": "SOCKS", "plan": &"doors", "squad": [&"chameleon", &"inky", &"troll", &"gull", &"bucket"], "style": &"sunday_league"},
	], "boss": {"name": "The Slow Coaches", "short": "COACHES", "plan": &"sharp", "squad": [&"rocket", &"inky", &"king", &"troll", &"bucket"], "style": &"counter_punch", "leader": &"rocket",
		"tricks": ["Rocket is the slowest snail in the league.", "Then he lights the rocket: half the pitch in a second.", "Everyone in his way goes flying."],
		"beat": "The rocket only goes straight. Step aside, then take the ball while he crawls."}},
	&"lava": {"teams": [
		{"name": "The Heat", "short": "HEAT", "plan": &"hunters", "squad": [&"skull", &"hound", &"moth", &"chilli", &"yeti"], "style": &"gadget_fc"},
		{"name": "Full Chaos", "short": "CHAOS", "plan": &"hunters", "squad": [&"chilli", &"gull", &"skull", &"troll", &"yeti"], "style": &"gadget_fc"},
		{"name": "Boiling Point", "short": "BOILING", "plan": &"sharp", "squad": [&"chilli", &"king", &"gull", &"chilli", &"bucket"], "style": &"counter_punch"},
		{"name": "Granite Town", "short": "GRANITE", "plan": &"doors", "squad": [&"troll", &"troll", &"chilli", &"skull", &"yeti"], "style": &"bruisers"},
		{"name": "Smoke Signals", "short": "SMOKE", "plan": &"quick", "squad": [&"moth", &"gull", &"chilli", &"king", &"bucket"], "style": &"tiki_taka"},
		{"name": "The Fire Drill", "short": "DRILL", "plan": &"doors", "squad": [&"hound", &"chameleon", &"chilli", &"moth", &"yeti"], "style": &"sunday_league"},
	], "boss": {"name": "The Eruption", "short": "ERUPTION", "plan": &"sharp", "squad": [&"cinder", &"chilli", &"moth", &"gull", &"yeti"], "style": &"gadget_fc", "leader": &"cinder", "own": {"pace": 1.14, "cpu_aim": 1.4, "cpu_reflex": 1.3, "cpu_wait": .85},
		"tricks": ["Cinder is a volcano, and the ball is the lid.", "After a second on the ball, the shot burns through everyone.", "Come too close, and the ground goes off."],
		"beat": "Take the ball before the sparks fly. Far from goal, Cinder boils over by itself."}},
	&"ice": {"teams": [
		{"name": "The Dozers", "short": "DOZERS", "plan": &"hunters", "squad": [&"troll", &"moth", &"hound", &"inky", &"yeti"], "style": &"counter_punch"},
		{"name": "Brick Wall United", "short": "WALL", "plan": &"doors", "squad": [&"hound", &"chameleon", &"inky", &"troll", &"yeti"], "style": &"counter_punch"},
		{"name": "Short Passers", "short": "PASSERS", "plan": &"quick", "squad": [&"inky", &"gull", &"moth", &"king", &"bucket"], "style": &"tiki_taka"},
		{"name": "Ice Road Truckers", "short": "TRUCKERS", "plan": &"sharp", "squad": [&"troll", &"skull", &"platypus", &"hound", &"yeti"], "style": &"bruisers"},
		{"name": "Frozen Assets", "short": "ASSETS", "plan": &"sharp", "squad": [&"chilli", &"hound", &"skull", &"king", &"yeti"], "style": &"gadget_fc"},
		{"name": "Penguin Parade", "short": "PARADE", "plan": &"quick", "squad": [&"platypus", &"gull", &"king", &"moth", &"yeti"], "style": &"sunday_league"},
	], "boss": {"name": "The Avalanche", "short": "SNOW", "plan": &"doors", "squad": [&"wally", &"hound", &"moth", &"gull", &"yeti"], "style": &"sunday_league", "leader": &"wally", "own": {"pace": .92, "cpu_aim": .7, "cpu_reflex": .75},
		"tricks": ["Wally throws himself on his belly and slides.", "Everyone in the way goes over like a skittle.", "Behind him the Yeti keeps goal, at home on the ice."],
		"beat": "He cannot turn on his belly. Step aside, and he lies there while you run."}},
	&"city": {"teams": [
		{"name": "The Night Shift", "short": "NIGHT", "plan": &"sharp", "squad": [&"bandit", &"hound", &"chilli", &"gull", &"yeti"], "style": &"counter_punch"},
		{"name": "Rush Hour", "short": "RUSH", "plan": &"quick", "squad": [&"gull", &"bandit", &"king", &"moth", &"bucket"], "style": &"tiki_taka"},
		{"name": "Wrecking Crew", "short": "WRECK", "plan": &"hunters", "squad": [&"troll", &"troll", &"chilli", &"hound", &"yeti"], "style": &"bruisers"},
		{"name": "Pub Legends", "short": "LEGENDS", "plan": &"doors", "squad": [&"moth", &"king", &"bandit", &"hound", &"bucket"], "style": &"sunday_league"},
		{"name": "Chimney Sweeps", "short": "SWEEPS", "plan": &"doors", "squad": [&"bandit", &"chameleon", &"skull", &"platypus", &"yeti"], "style": &"gadget_fc"},
		{"name": "Fire Escape", "short": "ESCAPE", "plan": &"sharp", "squad": [&"chilli", &"gull", &"hound", &"skull", &"bucket"], "style": &"counter_punch"},
	], "boss": {"name": "The Gargoyles", "short": "GARGOYLE", "plan": &"doors", "squad": [&"grim", &"bandit", &"troll", &"moth", &"yeti"], "style": &"bruisers", "leader": &"grim", "own": {"pace": 1.07, "cpu_aim": 1.25, "cpu_reflex": 1.2},
		"tricks": ["Grim has sat on this roof for 600 years.", "He turns to stone: nobody takes the ball, no shot gets past.", "Run into him then, and you are the one who falls."],
		"beat": "A statue can not run. Pass round him, and shoot while he is stone."}},
	&"moon": {"teams": [
		{"name": "Low Orbit", "short": "ORBIT", "plan": &"quick", "squad": [&"zorb", &"gull", &"platypus", &"king", &"bucket"], "style": &"tiki_taka"},
		{"name": "Dark Side FC", "short": "DARK", "plan": &"hunters", "squad": [&"skull", &"hound", &"zorb", &"skull", &"yeti"], "style": &"counter_punch"},
		{"name": "Mission Control", "short": "CONTROL", "plan": &"doors", "squad": [&"platypus", &"zorb", &"gull", &"platypus", &"bucket"], "style": &"gadget_fc"},
		{"name": "The Big Bangs", "short": "BANGS", "plan": &"sharp", "squad": [&"chilli", &"troll", &"moth", &"chilli", &"yeti"], "style": &"bruisers"},
		{"name": "Lost Luggage", "short": "LUGGAGE", "plan": &"sharp", "squad": [&"zorb", &"chilli", &"hound", &"moth", &"bucket"], "style": &"sunday_league"},
		{"name": "Zero Gravity", "short": "ZERO", "plan": &"quick", "squad": [&"moth", &"gull", &"platypus", &"inky", &"yeti"], "style": &"tiki_taka"},
	], "boss": {"name": "The Mothership", "short": "MOTHER", "plan": &"quick", "squad": [&"blorg", &"zorb", &"platypus", &"moth", &"bucket"], "style": &"tiki_taka", "leader": &"blorg", "own": {"pace": .97, "cpu_aim": .9},
		"tricks": ["Admiral Blorg came a long way for this cup.", "Now he is there. Now he is behind you, with the ball.", "Zorb floats passes over everyone. Watch the green light."],
		"beat": "After a warp he needs six seconds. Go for the ball right then."}},
}
## The final is always against a boss, who brings a pitch of their own (run/harbour.gd).
const BOSSES := [
	{"name": "Gull Harbour Crew", "short": "HARBOUR", "plan": &"boss", "squad": [&"docker", &"gull", &"gull", &"gull", &"bucket"], "style": &"counter_punch", "boss": true, "leader": &"docker",
		"tricks": ["Docker calls the crane. See the ring? Get out of it.", "They hunt the ball in pairs: pass early, on the ground.", "Their keeper learns your favourite corner. Mix it up.", "It is their quay, and it changes twice."]},
]
## What a team is good at, from match 2 on (see pick()). You are told before the match, with the way round it.
## The "cpu" rules are for match 9 on; GROWS says how much of them there is before that.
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
const GROWS := {2: .35, 3: .45, 4: .55, 5: .6, 6: .7, 7: .8, 8: .9}

static func plan(team: Dictionary) -> Dictionary:
	return PLANS.get(team.get("plan", &""), {})

## The rules of a team's plan in match match_no. much: how much of it the heat lets them play.
static func plan_cpu(team: Dictionary, match_no: int, much := 1.0) -> Dictionary:
	var out := {}
	var cpu: Dictionary = plan(team).get("cpu", {})
	for key in cpu:
		out[key] = lerpf(1.0, cpu[key], GROWS.get(match_no, 1.0) * much)
	return out

## How good the other team is, match by match. The final's crew is as sharp as the hard teams, with
## Docker, the quay and Run.BOSS on top.
const HARD := {"pace": 1.05, "cpu_wait": .75, "cpu_think": .8, "cpu_reflex": 1.2}
const DERBY := {"pace": 1.02, "cpu_wait": .9, "cpu_think": .9, "cpu_reflex": 1.05}
const SEASON := [
	{"pool": "easy", "cpu": {"pace": .86, "cpu_aim": .55, "cpu_reflex": .6}},
	{"pool": "normal", "cpu": {}},
	{"pool": "normal", "cpu": {}},
	{"pool": "boss", "cpu": {"pace": .97}},
	{"pool": "normal", "cpu": {}},
	{"pool": "normal", "cpu": {}},
	{"pool": "hard", "cpu": DERBY},
	{"pool": "boss", "cpu": HARD},
	{"pool": "hard", "cpu": HARD},
	{"pool": "hard", "cpu": HARD},
	{"pool": "hard", "cpu": HARD},
	{"pool": "boss", "cpu": HARD},
	{"pool": "final", "cpu": {"pace": 1.05, "cpu_lob": 1.4, "cpu_reflex": 1.4, "cpu_wait": .8, "cpu_think": .8}},
]
const TOUGHER := {"pace": 1.03, "cpu_reflex": 1.1, "cpu_wait": .9}

static func slot(match_no: int) -> Dictionary:
	return SEASON[clampi(match_no, 1, SEASON.size()) - 1]

## The six teams of the ground match match_no is on, in this run's order: the three on the
## planned road first, then the three tough ones.
static func locals(seed: int, match_no: int) -> Array:
	var act := (match_no - 1) / Venues.ACT
	return Draft.shuffled(GROUNDS[Venues.act_ground(seed, act)].teams, Draft.dice(seed, "teams%d" % act))

## A tough match on the season map (see run/map.gd and Run.tough): another team of the same
## ground, for this match only. Where the planned road is hard already, they are sharper still.
static func back_road(seed: int, match_no: int) -> Dictionary:
	var team: Dictionary = locals(seed, match_no)[Venues.ACT - 1 + (match_no - 1) % Venues.ACT].duplicate()
	team.pool = "back"
	team.cpu = HARD.duplicate()
	if pool(match_no) == "hard":
		for key in TOUGHER:
			team.cpu[key] = team.cpu.get(key, 1.0) * TOUGHER[key]
	return team

## Their most dangerous outfield player, to warn you before the match: the quickest and
## hardest-hitting, with the shortest wait for a special. The first one listed wins a tie.
static func star(team: Dictionary) -> StringName:
	if team.has("leader"):
		return team.leader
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
	return slot(match_no).pool

## The opponent for match number match_no (1 is the first) of the run with this seed.
## Same seed, same opponents, so friends in a lobby meet the same teams.
static func pick(seed: int, match_no: int) -> Dictionary:
	var name := pool(match_no)
	var team: Dictionary
	match name:
		"final": team = BOSSES[0].duplicate()
		"boss": team = GROUNDS[Venues.act_ground(seed, (match_no - 1) / Venues.ACT)].boss.duplicate()
		_: team = locals(seed, match_no)[(match_no - 1) % Venues.ACT].duplicate()
	if name == "easy": # the warm-up: no plan yet
		team.erase("plan")
	team.pool = name
	team.cpu = slot(match_no).cpu.duplicate()
	for key in team.get("own", {}):
		team.cpu[key] = team.cpu.get(key, 1.0) * team.own[key]
	return team
