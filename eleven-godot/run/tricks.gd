extends RefCounted
## Tricks: upgrade cards that change a rule of the match instead of a number, like the cards
## in Slay the Spire that change how you play. Each trick belongs to a family, and tricks of the
## same family work together: Chaos (tackles and knockdowns), Tiki-taka (passing) and Cannon
## (shooting). A few belong to one character and are only offered while they are in the squad.
## What each trick does in the match is a hook in run/relic_hooks.gd, like the event relics.
##
## Take the same trick again and it becomes "Trick II": half as strong again (the "II" line).
## A trick at II is never offered again. Tricks are the home side's only (you), like relics.
const Draft = preload("res://run/draft.gd")
const Roster = preload("res://characters/roster.gd")

const MAX := 2 # Trick II is the top
const FEW := 4 # below this many tricks, every upgrade offer has a trick in it
const SOMETIMES := .4 # with FEW or more: the chance that an offer still has one
const PULL := 2.0 # synergy: each trick you own of a family adds this to that family's weight

const FAMILIES := {
	&"chaos": {"name": "CHAOS", "short": "Chaos", "about": "Tackles and knockdowns", "color": Color("ff6a3d")},
	&"tiki": {"name": "TIKI-TAKA", "short": "Tiki-taka", "about": "Passing", "color": Color("4fd36a")},
	&"cannon": {"name": "CANNON", "short": "Cannon", "about": "Shooting", "color": Color("ffc23a")},
}

## In this order the match asks them (after the relics, see relic_hooks.gd ORDER). "who": only
## offered while this character is in the squad (&"keeper": always, every squad has one).
const TABLE := {
	&"bulldozer": {"name": "Bulldozer", "family": &"chaos", "pop": "BULLDOZER!",
		"rule": "Win the ball with a tackle and charge on: nobody can touch you for 1 s.",
		"rule2": "Win the ball with a tackle and charge on: untouchable and faster for 1.5 s."},
	&"pile_on": {"name": "Pile-on", "family": &"chaos", "pop": "PILE-ON",
		"rule": "Every opponent you knock down: your team runs 10 % faster for 2.5 s. Stacks up to 3.",
		"rule2": "Every opponent you knock down: your team runs 10 % faster for 3.75 s. Stacks up to 3."},
	&"shockwave": {"name": "Shockwave", "family": &"chaos", "pop": "SHOCKWAVE!",
		"rule": "A slide tackle that hits floors every other opponent within 2 m too.",
		"rule2": "A slide tackle that hits floors every other opponent within 3 m too."},
	&"bone_rattle": {"name": "Bone-rattle", "family": &"chaos", "pop": "BONE-RATTLE!", "who": &"skull",
		"rule": "Whoever slips on Skull's bone takes every opponent within 3 m down too.",
		"rule2": "Whoever slips on Skull's bone takes every opponent within 5 m down too."},
	&"one_two": {"name": "One-two", "family": &"tiki", "pop": "ONE-TWO!",
		"rule": "Pass, get it straight back within 2 s: your shot is fully charged at once.",
		"rule2": "Pass, get it straight back within 3 s: your shot is fully charged at once."},
	&"metronome": {"name": "Metronome", "family": &"tiki", "pop": "METRONOME",
		"rule": "Every pass in a row: +3 % shot power, up to 5 passes, until you lose the ball.",
		"rule2": "Every pass in a row: +4.5 % shot power, up to 5 passes, until you lose the ball."},
	&"through_ball": {"name": "Through Ball", "family": &"tiki", "pop": "THROUGH BALL!",
		"rule": "Pass forward to a runner: the ball goes into his path and he gets a burst of pace.",
		"rule2": "Pass forward to a runner: the ball goes into his path and he gets a longer, faster burst."},
	&"sweeper": {"name": "Sweeper Keeper", "family": &"tiki", "pop": "SWEEPER KEEPER!", "who": &"keeper",
		"rule": "Your keeper runs 15 % faster with the ball at his feet, and puts it down at once.",
		"rule2": "Your keeper runs 25 % faster with the ball at his feet, and puts it down at once."},
	&"long_range": {"name": "Long Range", "family": &"cannon", "pop": "DOUBLE GOAL!",
		"rule": "Goals shot from outside the box count double.",
		"rule2": "Goals shot from outside the box count double, and those shots fly 15 % harder."},
	&"curler": {"name": "Curler", "family": &"cannon", "pop": "CURLER!",
		"rule": "Charged shots bend in at the corner, and the keeper reacts later. Not from far out.",
		"rule2": "Charged shots bend right into the corner, and the keeper reacts much later. Not from far out."},
	&"rebound": {"name": "Rebound", "family": &"cannon", "pop": "REBOUND!",
		"rule": "Every other saved shot bounces back to the shooter's feet.",
		"rule2": "Every saved shot bounces back to the shooter's feet."},
	&"tongue_shot": {"name": "Tongue Shot", "family": &"cannon", "pop": "TONGUE SHOT!", "who": &"chameleon",
		"rule": "A ball Zazzo's Tongue catches in their half or near it is spat straight at goal.",
		"rule2": "A ball Zazzo's Tongue catches anywhere is spat at goal, harder."},
}

static func find(id: StringName) -> Dictionary:
	return TABLE.get(id, {})

static func family(id: StringName) -> StringName:
	return find(id).get("family", &"")

static func color(id: StringName) -> Color:
	return FAMILIES.get(family(id), {}).get("color", Color.WHITE)

## The rule as the card says it, at this level.
static func rule(id: StringName, level: int) -> String:
	var t := find(id)
	return t.get("rule2", t.rule) if level >= 2 else t.rule

## "Bulldozer" or "Bulldozer II".
static func title(id: StringName, level: int) -> String:
	return find(id).name + (" II" if level >= 2 else "")

## May this squad use it? Tricks for one character need them in the squad.
static func fits(id: StringName, squad: Array) -> bool:
	var who: StringName = find(id).get("who", &"")
	return who == &"" or who == &"keeper" or who in squad

## How many tricks of each family you own: family -> count.
static func families(have: Dictionary) -> Dictionary:
	var out := {}
	for id in have:
		out[family(id)] = out.get(family(id), 0) + 1
	return out

## The trick card for this round, or {} when this offer has none. have: id -> level.
## strong: a won tough match, the trick comes at II (a new one, or one you own goes up).
## Same seed and round, same trick. A family you own already weighs more (the synergy pull).
static func offer(seed: int, round: int, squad: Array, have: Dictionary, strong := false) -> Dictionary:
	var dice := Draft.dice(seed, "trick%d" % round)
	var roll := dice.randf()
	if have.size() >= FEW and roll >= SOMETIMES and not strong:
		return {}
	var own := families(have)
	var ids: Array = []
	var weights: Array = []
	var total := 0.0
	for id in TABLE:
		if have.get(id, 0) >= MAX or not fits(id, squad):
			continue
		var w: float = 1.0 + PULL * own.get(family(id), 0)
		ids.append(id)
		weights.append(w)
		total += w
	if ids.is_empty():
		return {}
	var at := dice.randf() * total
	var pick: StringName = ids[-1]
	for k in ids.size():
		at -= weights[k]
		if at < 0:
			pick = ids[k]
			break
	var level: int = MAX if strong else mini(MAX, have.get(pick, 0) + 1)
	return {"kind": "trick", "trick": pick, "level": level}
